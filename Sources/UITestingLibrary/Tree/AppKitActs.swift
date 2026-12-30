#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

/// Drives AppKit elements through what VoiceOver offers: press, custom actions, the
/// keyboard, scrolling, and cancel to go back.
extension Backend {
    /// Presses the element; whether it answered. An alert's button closes the alert yet
    /// answers false, so a press that closes the front window counts too.
    static func activate(_ node: Node, in window: HostWindow) -> Bool {
        guard node.element.isEnabled else { return false }
        if node.object is NSMenuItem { return choosesMenuItem(node.object) }
        if let isPicked = picksSegment(node.object) { return isPicked }
        let front = frontWindow(of: window.window)
        if let isPressed = pressesBarItem(node.object, in: front) { return isPressed }
        let pressed = node.object.accessibilityPerformPress?() ?? false
        return pressed || frontWindow(of: window.window) !== front
    }

    /// Runs the custom action named `name` on the element; whether it was offered.
    static func perform(_ name: String, on node: Node) -> Bool {
        let actions = node.object.accessibilityCustomActions?() ?? []
        guard let action = actions.first(where: { $0.name == name }) else { return false }
        if let handler = action.handler { return handler() }
        guard let target = action.target, let selector = action.selector else { return false }
        _ = target.perform(selector)
        return true
    }

    /// Types into the field being edited; whether one was.
    static func type(_ text: String, in window: HostWindow) -> Bool {
        guard let field = frontWindow(of: window.window).firstResponder as? NSTextInputClient else {
            return false
        }
        field.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
        return true
    }

    /// Scrolls the first shown scroll view whose content, with its insets, is taller than its
    /// clip view, by most of its height.
    static func scroll(_ direction: ScrollDirection, nodes: [Node], in window: HostWindow)
        -> ScrollOutcome
    {
        guard let root = frontWindow(of: window.window).contentView else { return .noPage }
        let pages = scrollViews(in: root).filter {
            !$0.isHiddenOrHasHiddenAncestor && !$0.visibleRect.isEmpty
        }
        guard
            let page = pages.first(where: {
                let insets = $0.contentInsets
                let content = ($0.documentView?.frame.height ?? 0) + insets.top + insets.bottom
                return content > $0.contentView.bounds.height
            })
        else { return pages.isEmpty ? .noPage : .fits }
        let height = page.contentView.bounds.height
        let step = height * 0.8
        var origin = page.contentView.bounds.origin
        let bottom = max(0, (page.documentView?.frame.height ?? 0) - height)
        origin.y = direction == .down ? min(bottom, origin.y + step) : max(0, origin.y - step)
        page.contentView.scroll(to: origin)
        page.reflectScrolledClipView(page.contentView)
        return .scrolled
    }

    /// Every scroll view in the view, outermost first.
    private static func scrollViews(in view: NSView) -> [NSScrollView] {
        ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap(scrollViews(in:))
    }

    /// Cancels from the front element, or a view holding it; whether one answered.
    static func goBack(from nodes: [Node], in window: HostWindow) -> Bool {
        if goBackOutOfMenu() { return true }
        var next: AnyObject? = nodes.last(where: \.element.isOnScreen)?.object
        while let current = next {
            if current.accessibilityPerformCancel?() == true { return true }
            next = (current as? NSView)?.superview ?? current.accessibilityParent?() as AnyObject?
        }
        return false
    }
}
#endif
