#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

/// Reads and drives the menu a control opens, as VoiceOver does once it moves into the
/// menu. A press opens the menu, and while it is open a press on an item runs it and
/// closes the menu.
extension Backend {
    /// The items of the open menu, in order, or nil when no menu is open.
    static func menuNodes() -> [Node]? {
        OpenMenu.watch()
        guard let menu = OpenMenu.shared.menu else { return nil }
        return menu.items.filter { !$0.isHidden && !$0.isSeparatorItem }.map { item in
            Node(object: item, isOnScreen: true) {
                Element(label: item.title, roles: [.button], isEnabled: item.isEnabled)
            }
        }
    }

    /// Runs the menu item and closes its menu, or opens the item's submenu in its place; whether
    /// the object was an enabled item.
    static func choosesMenuItem(_ object: AnyObject) -> Bool {
        guard let item = object as? NSMenuItem, item.isEnabled, let menu = item.menu else {
            return false
        }
        if let submenu = item.submenu {
            holdMenu(submenu)
            return true
        }
        menu.performActionForItem(at: menu.index(of: item))
        closeMenu()
        return true
    }

    /// Goes back out of the open menu, as a person's escape does; whether a menu was open.
    /// Its items answer no cancel, so the menu itself closes.
    static func goBackOutOfMenu() -> Bool {
        OpenMenu.watch()
        guard OpenMenu.shared.menu != nil else { return false }
        closeMenu()
        return true
    }

    /// Whether a cancelled menu is still unwinding. AppKit ignores a press that comes before
    /// the cancelled menu's tracking ends, so every act settles after it.
    static var isMenuClosing: Bool {
        OpenMenu.shared.menu == nil && OpenMenu.shared.tracking != nil
    }

    /// Opens `menu` as a hold opens a context menu, without drawing it. Its items become
    /// what a read holds until an item runs or the menu closes.
    static func holdMenu(_ menu: NSMenu) {
        OpenMenu.watch()
        menu.update()
        OpenMenu.shared.menu = menu
    }

    /// Closes the open menu, if any, without choosing an item.
    static func closeMenu() {
        // AppKit tracks the menu a submenu opened from.
        (OpenMenu.shared.tracking ?? OpenMenu.shared.menu)?.cancelTracking()
        OpenMenu.shared.menu = nil
    }
}

/// The menu tracking now, told by AppKit's begin and end notifications.
@MainActor
private final class OpenMenu: NSObject {
    static let shared = OpenMenu()
    private static var watching = false
    var menu: NSMenu?
    /// The menu AppKit tracks, which outlasts `menu` while a cancelled menu unwinds.
    var tracking: NSMenu?
    /// Looks for an abandoned menu while one is tracked, since AppKit waits in it for good and the
    /// test run would never end.
    private var lookout: Timer?

    static func watch() {
        guard !watching else { return }
        watching = true
        let center = NotificationCenter.default
        center.addObserver(
            shared, selector: #selector(began(_:)), name: NSMenu.didBeginTrackingNotification,
            object: nil)
        center.addObserver(
            shared, selector: #selector(ended(_:)), name: NSMenu.didEndTrackingNotification,
            object: nil)
    }

    /// A menu that begins once its screen closed is cancelled at once, so the app can quit.
    @objc private func began(_ note: Notification) {
        menu = note.object as? NSMenu
        tracking = menu
        if Screen.open == nil { Backend.closeMenu() }
        lookout?.invalidate()
        let timer = Timer(timeInterval: 0.25, repeats: true) { _ in
            MainActor.assumeIsolated { if Screen.isAbandoned { Backend.closeMenu() } }
        }
        // A tracked menu runs the loop in a mode of its own, which the common modes hold.
        RunLoop.main.add(timer, forMode: .common)
        lookout = timer
    }

    @objc private func ended(_ note: Notification) {
        let ended = note.object as? NSMenu
        if menu === ended || tracking === ended { menu = nil }
        if tracking === ended {
            tracking = nil
            lookout?.invalidate()
        }
    }
}
#endif
