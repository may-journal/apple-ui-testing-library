#if canImport(UIKit)
import UIKit

/// Drives UIKit elements through what VoiceOver offers: activation, custom actions, the
/// keyboard, a three-finger scroll, and the two-finger scrub that goes back.
extension Backend {
    /// Opens the menu of the control under the element, activates the element, or presses
    /// the control under it, such as a Back button. Returns whether anything happened.
    static func activate(_ node: Node, in window: HostWindow) -> Bool {
        guard node.element.isEnabled else { return false }
        guard let object = node.object as? NSObject else { return false }
        if object is UIMenuElement { return choosesMenuItem(object) }
        if opensMenu(under: object, in: window.window) { return true }
        return object.accessibilityActivate()
            || pressesAlertButton(object)
            || pressesControl(under: object, in: window.window)
            || tapsMenuControl(under: object, in: window.window)
    }

    /// Presses the alert button the element shows, as a click on the Mac's native alert
    /// does. A disabled button presses nothing, as for a person.
    private static func pressesAlertButton(_ object: NSObject) -> Bool {
        var responder = object as? UIResponder
        while let current = responder, !(current is UIAlertController) { responder = current.next }
        let dismiss = NSSelectorFromString("_dismissWithAction:")
        guard let alert = responder as? UIAlertController, alert.responds(to: dismiss),
            let action = alert.actions.first(where: {
                $0.isEnabled && $0.title == object.accessibilityLabel
            })
        else { return false }
        alert.perform(dismiss, with: action)
        return true
    }

    private static func pressesControl(under object: NSObject, in window: UIWindow) -> Bool {
        let point = window.convert(object.pressPoint, from: nil)
        var view = window.hitTest(point, with: nil)
        while let current = view, !(current is UIControl) { view = current.superview }
        guard let control = view as? UIControl, control.isEnabled, !control.allTargets.isEmpty
        else { return false }
        // UIKit makes a button's tap its primary action too, so that is sent only if it was not.
        var ranPrimary = false
        let primary = UIAction { _ in ranPrimary = true }
        control.addAction(primary, for: .primaryActionTriggered)
        control.sendActions(for: .touchUpInside)
        control.removeAction(primary, for: .primaryActionTriggered)
        if !ranPrimary { control.sendActions(for: .primaryActionTriggered) }
        return true
    }

    /// Runs the custom action named `name` on the element; whether it was offered.
    static func perform(_ name: String, on node: Node) -> Bool {
        guard let object = node.object as? NSObject,
            let action = object.accessibilityCustomActions?.first(where: { $0.name == name })
        else { return false }
        if let handler = action.actionHandler {
            return handler(action)
        }
        guard let target = action.target as? NSObject else { return false }
        _ = target.perform(action.selector, with: action)
        return true
    }

    /// Types on the keyboard into the field being edited; whether one was.
    static func type(_ text: String, in window: HostWindow) -> Bool {
        guard let field = editing(in: window.window) else { return false }
        field.insertText(text)
        return true
    }

    /// The field being edited in the view, if any.
    static func editing(in view: UIView) -> UIKeyInput? {
        if view.isFirstResponder, let input = view as? UIKeyInput { return input }
        return view.subviews.lazy.compactMap(editing(in:)).first
    }

    /// Scrolls the page in front, the one taller than its view, by most of a screen.
    static func scroll(_ direction: ScrollDirection, nodes: [Node], in window: HostWindow)
        -> ScrollOutcome
    {
        // The page in front comes last: a sheet's after the screen it covers.
        let shown = nodes.filter(\.element.isOnScreen).reversed()
        let pages = shown.lazy.flatMap { pages(holding: $0.object as? NSObject) }
        guard let page = pages.first(where: Self.isTaller) else {
            return pages.contains { _ in true } ? .fits : .noPage
        }
        let inset = page.adjustedContentInset
        let (top, step) = (-inset.top, page.bounds.height * 0.8)
        let bottom = max(top, page.contentSize.height - page.bounds.height + inset.bottom)
        var offset = page.contentOffset
        offset.y = direction == .down ? min(bottom, offset.y + step) : max(top, offset.y - step)
        page.setContentOffset(offset, animated: false)
        return .scrolled
    }

    /// Whether the page's content, with its insets, is taller than its view.
    private static func isTaller(_ page: UIScrollView) -> Bool {
        let inset = page.adjustedContentInset
        return page.contentSize.height + inset.top + inset.bottom > page.bounds.height
    }

    /// The scroll views holding the element, nearest first.
    static func pages(holding object: NSObject?) -> [UIScrollView] {
        var container = object
        while let next = container, !(next is UIView) { container = next.accessibilityParent }
        var view = container as? UIView
        var pages: [UIScrollView] = []
        while let current = view {
            if let page = current as? UIScrollView { pages.append(page) }
            view = current.superview
        }
        return pages
    }

    /// Goes back as VoiceOver's scrub does: an element answers it, or a view holding it; whether
    /// one did. The front element is asked first, and may be a bar's button outside the page.
    static func goBack(from nodes: [Node], in window: HostWindow) -> Bool {
        if goBackOutOfMenu() { return true }
        var asked: Set<ObjectIdentifier> = []
        for node in nodes.reversed() where node.isOnScreen {
            var next = node.object as? NSObject
            while let current = next, asked.insert(ObjectIdentifier(current)).inserted {
                if current.accessibilityPerformEscape() { return true }
                next = (current as? UIView)?.superview ?? current.accessibilityParent
            }
        }
        // No view of an iPhone Duo folded shut answers for a stack, whose Back still goes back.
        let back = nodes.last { node in
            let traits = (node.object as? NSObject)?.accessibilityTraits
            return node.isOnScreen && traits?.contains(backButton) == true
        }
        return back.map { activate($0, in: window) } ?? false
    }
}
#endif
