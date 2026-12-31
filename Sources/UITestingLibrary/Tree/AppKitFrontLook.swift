#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

/// Draws a test's window as the front window of the app in front, for a picture. AppKit and
/// SwiftUI name these parts only at run time, and one that is gone leaves its look as it was.
@MainActor
enum FrontLook {
    /// The window or sheet that looks in front.
    private static weak var front: NSWindow?

    /// Makes the deepest sheet of `window`, or the window itself, look in front, and gives the
    /// window the bar its page asks for.
    static func moves(to window: HeadlessWindow) {
        answersForSheets
        let hidesBar = hidesBarBackground(window)
        if window.titlebarAppearsTransparent != hidesBar {
            window.titlebarAppearsTransparent = hidesBar
        }
        let now = Backend.frontWindow(of: window)
        guard now !== front else { return }
        let before = front
        front = now
        window.looksInFront = true
        before?.resignKey()
        now.becomeKey()
        now.becomeMain()
    }

    /// Whether `window` is one posed for a picture, or a sheet over it. AppKit draws the window
    /// under a sheet as active too.
    private static func isPosed(_ window: NSWindow) -> Bool {
        var root = window
        while let parent = root.sheetParent { root = parent }
        return (root as? HeadlessWindow)?.looksInFront == true
    }

    /// Has a posed window and its sheets answer that they are active and key, once a process. A
    /// sheet's class is SwiftUI's or AppKit's own, so no subclass can answer for it.
    private static let answersForSheets: Void = {
        let names = [
            "_hasActiveAppearance", "_hasActiveAppearanceIgnoringKeyFocus", "isKeyWindow",
        ]
        for name in names {
            let selector = NSSelectorFromString(name)
            guard let method = class_getInstanceMethod(NSWindow.self, selector) else { continue }
            typealias Getter = @convention(c) (NSWindow, Selector) -> Bool
            let original = unsafeBitCast(method_getImplementation(method), to: Getter.self)
            let answer: @convention(block) (NSWindow) -> Bool = { window in
                MainActor.assumeIsolated { isPosed(window) } || original(window, selector)
            }
            method_setImplementation(method, imp_implementationWithBlock(answer))
        }
    }()

    /// Whether the page hides its bar's background. SwiftUI keeps the wish and carries it out only
    /// in windows of its own scenes.
    private static func hidesBarBackground(_ window: NSWindow) -> Bool {
        let path = ["delegate", "some", "barAppearanceBridge", "some", "barConfigurations"]
        var found: Any? = window.contentView
        for name in path { found = found.flatMap { child(name, of: $0) } }
        guard let bars = found else { return false }
        return Mirror(reflecting: bars).children.contains { bar in
            guard let role = child("key", of: bar.value), "\(role)" == "windowToolbar" else {
                return false
            }
            let wish = child("value", of: bar.value).flatMap {
                child("backgroundVisibility", of: $0)
            }
            return wish.flatMap { child("role", of: $0) }.map { "\($0)" } == "hidden"
        }
    }

    /// The stored property `name` of the value, or of a class it inherits from.
    private static func child(_ name: String, of value: Any) -> Any? {
        var mirror: Mirror? = Mirror(reflecting: value)
        while let current = mirror {
            if let found = current.children.first(where: { $0.label == name }) {
                return found.value
            }
            mirror = current.superclassMirror
        }
        return nil
    }
}

extension Backend {
    /// The window AppKit sends the keys to, whether or not the app is in front. AppKit names it
    /// only at run time, and `makeKey()` does nothing on a window that already says it is key.
    static var keyHolder: NSWindow? {
        get {
            let getter = NSSelectorFromString("_keyWindow")
            guard NSApp.responds(to: getter) else { return nil }
            return NSApp.perform(getter)?.takeUnretainedValue() as? NSWindow
        }
        set {
            let setter = NSSelectorFromString("_setKeyWindow:")
            if NSApp.responds(to: setter) { NSApp.perform(setter, with: newValue) }
        }
    }
}
#endif
