#if canImport(UIKit)
import UIKit

/// Reads and drives the menu a control opens, as VoiceOver does once it moves into the
/// menu. A tap opens the menu through the control's context menu interaction, and a tap
/// on an item runs it and closes the menu.
extension Backend {
    /// Remembers the control's menu interaction for the next read, then runs its primary action,
    /// as a navigation bar's menu button answers no activation. A disabled control opens nothing,
    /// and the result says whether the menu opened.
    static func opensMenu(under object: NSObject, in window: UIWindow) -> Bool {
        guard let control = menuControl(under: object, in: window) else { return false }
        OpenMenu.shared.opening(control.contextMenuInteraction)
        guard control.showsMenuAsPrimaryAction else { return false }
        control.performPrimaryAction()
        return true
    }

    /// Taps the menu control under the element with a finger, on an iOS Simulator, when
    /// nothing else answered its press. Whether each touch reached the app.
    static func tapsMenuControl(under object: NSObject, in window: UIWindow) -> Bool {
        guard let control = menuControl(under: object, in: window) else { return false }
        let point = window.convert(object.pressPoint, from: nil)
        let down = 0.05
        Finger.startGesture(lasting: down)
        guard let finger = Finger(at: point, in: window, time: 0),
            finger.lift(at: point, time: down)
        else { return false }
        OpenMenu.shared.opening(control.contextMenuInteraction)
        return true
    }

    /// The enabled control with a menu under the element, if any.
    private static func menuControl(under object: NSObject, in window: UIWindow) -> UIControl? {
        var view = window.hitTest(window.convert(object.pressPoint, from: nil), with: nil)
        while let current = view, !(current is UIControl) { view = current.superview }
        guard let control = view as? UIControl, control.isEnabled,
            control.isContextMenuInteractionEnabled
        else { return nil }
        return control
    }

    /// The items of the open menu, in order, or nil when no menu is open.
    static func menuNodes() -> [Node]? {
        guard let menu = OpenMenu.shared.shown() else { return nil }
        return items(of: menu).map { item in
            Node(object: item, isOnScreen: true) {
                Element(
                    label: item.title, roles: [.button],
                    isEnabled: (item as? UIMenuLeaf)?.attributes.contains(.disabled) != true)
            }
        }
    }

    /// The items a person sees as one list, with those of each inline section and of each
    /// placeholder that has them.
    private static func items(of menu: UIMenu) -> [UIMenuElement] { items(from: menu.children) }

    private static func items(from elements: [UIMenuElement]) -> [UIMenuElement] {
        elements.flatMap { element -> [UIMenuElement] in
            if let section = element as? UIMenu, section.options.contains(.displayInline) {
                return items(of: section)
            }
            guard let late = element as? UIDeferredMenuElement,
                let found = LateItems.shared.items(of: late)
            else { return [element] }
            return items(from: found.filter { $0 !== element })
        }
    }

    /// Runs the menu item and closes its menu, or opens the item's submenu in its place; whether
    /// the object was an enabled item.
    static func choosesMenuItem(_ object: NSObject) -> Bool {
        if let submenu = object as? UIMenu {
            OpenMenu.shared.opens(submenu)
            return true
        }
        guard let leaf = object as? UIMenuLeaf, !leaf.attributes.contains(.disabled) else {
            return false
        }
        leaf.performWithSender(nil, target: nil)
        closeMenu()
        return true
    }

    /// Goes back out of the open menu, as a person's escape does; whether a menu was open.
    /// Its items answer no escape, so the menu itself closes.
    static func goBackOutOfMenu() -> Bool {
        guard OpenMenu.shared.shown() != nil else { return false }
        closeMenu()
        return true
    }

    /// Whether a cancelled Mac menu is still unwinding. The Mac ignores a tap on a menu button
    /// that comes before the cancelled menu's tracking ends, so every act settles after it.
    static var isMenuClosing: Bool { OpenMenu.shared.isClosing }

    /// Opens `menu` as a hold opens a context menu, without drawing it. Its items become
    /// what a read holds until an item runs or the menu closes.
    static func holdMenu(_ menu: UIMenu) {
        OpenMenu.shared.hold(menu)
    }

    /// Closes the open menu, if any, without choosing an item.
    static func closeMenu() {
        OpenMenu.shared.close()
    }
}

extension NSObject {
    /// Where a press lands: the activation point, or the frame's middle while SwiftUI has yet
    /// to work the point out.
    var pressPoint: CGPoint {
        let point = accessibilityActivationPoint
        guard !point.x.isFinite || !point.y.isFinite else { return point }
        return CGPoint(x: accessibilityFrame.midX, y: accessibilityFrame.midY)
    }
}

/// The menu a tapped control opened, kept until it closes because asking again on a Mac
/// can close it. A Mac tracks the menu in its own run loop mode, so closing it cancels
/// that tracking by name.
@MainActor
private final class OpenMenu: NSObject {
    static let shared = OpenMenu()
    private var interaction: UIContextMenuInteraction?
    private var menu: UIMenu?
    private var native: NSObject?
    /// The Mac menu this cancelled, until its tracking ends. Only a menu cancelled here
    /// counts, so another menu in the app never holds an act.
    private var cancelled: NSObject?
    /// A context menu a hold opened without drawing it.
    private var held: UIMenu?

    override private init() {
        super.init()
        let center = NotificationCenter.default
        center.addObserver(
            self, selector: #selector(began(_:)),
            name: Notification.Name("NSMenuDidBeginTrackingNotification"), object: nil)
        center.addObserver(
            self, selector: #selector(ended(_:)),
            name: Notification.Name("NSMenuDidEndTrackingNotification"), object: nil)
    }

    func opening(_ interaction: UIContextMenuInteraction?) {
        LateItems.shared.forget()
        self.interaction = interaction
        menu = nil
    }

    /// Shows `submenu` in place of the menu it opened from.
    func opens(_ submenu: UIMenu) {
        if held == nil { menu = submenu } else { held = submenu }
    }

    func hold(_ menu: UIMenu) {
        close()
        held = menu
    }

    /// The open menu, asking UIKit only until it answers. A control taken off screen takes
    /// its menu with it.
    func shown() -> UIMenu? {
        if let held { return held }
        if interaction?.view?.window == nil { (interaction, menu) = (nil, nil) }
        if menu == nil {
            interaction?.updateVisibleMenu { visible in
                menu = visible
                return visible
            }
        }
        return menu
    }

    var isClosing: Bool { cancelled != nil }

    func close() {
        LateItems.shared.forget()
        held = nil
        interaction?.dismissMenu()
        (interaction, menu) = (nil, nil)
        if let native { cancelled = native }
        native?.perform(NSSelectorFromString("cancelTracking"))
        native = nil
    }

    /// A Mac menu that begins after its menu was closed is cancelled at once.
    @objc private func began(_ note: Notification) {
        native = note.object as? NSObject
        if interaction == nil { close() }
    }

    @objc private func ended(_ note: Notification) {
        let object = note.object as? NSObject
        if native != nil, native === object { (interaction, menu, native) = (nil, nil, nil) }
        if cancelled === object { cancelled = nil }
    }
}
#endif
