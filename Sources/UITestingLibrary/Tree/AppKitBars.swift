#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

/// Presses what a window's bar and a segmented picker hold. AppKit answers false for each though
/// the press ran, so these ask what a press really did.
extension Backend {
    /// Presses the button inside a bar's item, which answers truly for the element AppKit wraps
    /// it in; nil when the element wraps none. Pressing both would run the action twice.
    static func pressesBarItem(_ object: AnyObject, in window: NSWindow) -> Bool? {
        guard let wrapper = object as? NSView,
            let item = window.toolbar?.items.first(where: {
                $0.view?.isDescendant(of: wrapper) == true
            }),
            let button = item.view.flatMap(button(in:))
        else { return nil }
        return button.accessibilityPerformPress?() == true
    }

    /// The first button in the element.
    private static func button(in object: AnyObject) -> AnyObject? {
        if object.accessibilityRole?() == .button { return object }
        return (object.accessibilityChildren?() ?? []).lazy
            .compactMap { button(in: $0 as AnyObject) }.first
    }

    /// Presses the part of a segmented control the element stands for, and tells whether it is then
    /// the one picked. The result is nil when the element is no such part.
    static func picksSegment(_ object: AnyObject) -> Bool? {
        guard let cell = object.accessibilityParent?() as? NSSegmentedCell else { return nil }
        let pressed = object.accessibilityPerformPress?() == true
        return pressed || cell.trackingMode != .selectOne || isPicked(object)
    }
}
#endif
