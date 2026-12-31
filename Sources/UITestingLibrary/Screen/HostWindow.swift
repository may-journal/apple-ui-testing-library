import SwiftUI

/// The key window the host app lends to a test: a `UIWindow` on iOS, an `NSWindow` on
/// macOS (ADR 0006). Nothing in it animates, and on a Mac it draws off every display, so
/// a test never shows or takes focus (ADR 0011).
@MainActor
public final class HostWindow {
    /// The size the root view is laid out at, in points.
    public let size: ScreenSize

    /// Whether no display shows any part of the window. A Mac running the tests keeps it off
    /// every display; an iPhone or iPad has only the one it shows on.
    public var isOffScreen: Bool { Backend.isOffScreen(self) }

    #if canImport(UIKit)
    let window: UIWindow

    init<Content: View>(size: ScreenSize, look: Look, content: Content) throws {
        self.size = size
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first else { throw HostWindowError.noScene }
        Backend.moveOffScreen(scene)
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size.points)
        UIView.setAnimationsEnabled(false)
        let host = UIHostingController(
            rootView: content.transaction { $0.disablesAnimations = true })
        host.traitOverrides.horizontalSizeClass = size.isRegularWidth ? .regular : .compact
        host.traitOverrides.verticalSizeClass = .regular
        if let textSize = look.textSize {
            host.traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(textSize)
        }
        if let appearance = look.appearance {
            host.traitOverrides.userInterfaceStyle = UIUserInterfaceStyle(appearance)
            // A sheet or an alert takes its look from the window, not from the page under it.
            if CaptureRun.current != nil {
                window.overrideUserInterfaceStyle = UIUserInterfaceStyle(appearance)
            }
        }
        window.rootViewController = host
        // Key within the scene only; the scene's Mac window stays off every display.
        window.makeKeyAndVisible()
    }

    /// Hides the window and drops its root.
    func close() {
        Backend.closeMenu()
        Backend.endPointer()
        window.endEditing(true)
        window.isHidden = true
        window.rootViewController = nil
    }
    #else
    let window: HeadlessWindow
    /// The app's own window whose keys a sheet would take for good.
    private weak var keyHolder = Backend.keyHolder

    init<Content: View>(size: ScreenSize, look: Look, content: Content) throws {
        self.size = size
        window = HeadlessWindow(
            contentRect: CGRect(origin: Backend.offScreenOrigin, size: size.points),
            styleMask: Backend.windowStyle, backing: .buffered, defer: false)
        // A page that names itself changes this, as it does in a window of the app's own.
        if CaptureRun.current != nil { window.title = Backend.appName }
        let host = HeadlessHostingView(
            rootView: content.transaction { $0.disablesAnimations = true }
                .transformEnvironment(\.dynamicTypeSize) { $0 = look.textSize ?? $0 })
        window.appearance = look.appearance.flatMap {
            NSAppearance(named: $0 == .dark ? .darkAqua : .aqua)
        }
        // The window keeps the test's size; the hosting view never resizes it to fit.
        host.sizingOptions = []
        window.contentView = host
        // A window that kept its own size is not the one a capture run asked for.
        if let asked = CaptureRun.current?.window,
            Backend.contentSize(inWindow: asked) == size.points
        {
            window.frameSize = asked
        } else {
            window.contentMinSize = size.points
            window.contentMaxSize = size.points
        }
        window.setFrameOrigin(Backend.offScreenOrigin)
        // Ordered in, so it lays out and answers accessibility, but behind the app's other
        // windows, off every display, and never activating the app.
        window.orderBack(nil)
        window.contentView?.layoutSubtreeIfNeeded()
    }

    /// Ends any sheet, then closes the window and drops its root.
    func close() {
        Backend.closeMenu()
        Backend.endPointer()
        if let sheet = window.attachedSheet { window.endSheet(sheet) }
        window.contentView = nil
        window.orderOut(nil)
        if Backend.keyHolder !== keyHolder { Backend.keyHolder = keyHolder }
    }
    #endif
}

#if canImport(AppKit) && !canImport(UIKit)
/// A hosting view a test drives without the window server, taking the first click and
/// keeping a drag in process (ADR 0011).
private final class HeadlessHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func beginDraggingSession(
        with items: [NSDraggingItem], event: NSEvent, source: any NSDraggingSource
    ) -> NSDraggingSession {
        Backend.keepDrag(items, from: source)
        // AppKit names no initializer for a session; this one is never driven.
        return unsafeDowncast(
            (NSDraggingSession.self as NSObject.Type).init(), to: NSDraggingSession.self)
    }

    @available(macOS 27, *)
    override func beginDraggingSession(
        items: [NSDraggingItem], gesture: NSGestureRecognizer, source: any NSDraggingSource
    ) -> NSDraggingSession? {
        Backend.keepDrag(items, from: source)
        return nil
    }
}

/// A window that keeps the test's content size, stays off every display, and counts as
/// key. SwiftUI would fit it to its content, which would clip a toolbar's items into an
/// overflow menu.
final class HeadlessWindow: NSWindow {
    private var contentSize: CGSize?
    /// The size of the whole window, bars included, when a capture run asks for one.
    var frameSize: CGSize?
    /// Where the window stands while a picture of it is taken, or nil to stay off every display.
    var posedOrigin: CGPoint?

    override init(
        contentRect: NSRect, styleMask style: NSWindow.StyleMask,
        backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool
    ) {
        super.init(
            contentRect: contentRect, styleMask: style, backing: backingStoreType, defer: flag)
        contentSize = contentRect.size
    }

    /// Key and main as a person's front window is, so controls, fields and drags answer
    /// as they do there.
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }

    /// AppKit asks this as a menu closes, taking this for the window that had the keys. The app's
    /// own window keeps them, since no window gets them back once this one closes.
    override func makeKey() {}

    /// Whether the window draws as the front one of the app in front, as it does for a picture.
    var looksInFront = false

    /// AppKit asks this for the close, minimize and zoom buttons, which keep their colors under a
    /// sheet.
    @objc(_hasActiveAppearanceForStandardWindowButton:)
    private func hasActiveButton(_ button: UInt) -> Bool { looksInFront }

    /// AppKit pulls a window back onto a display; this one stays where it was placed.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    /// Any frame keeps the content size and its place off every display. A title bar
    /// that grows a toolbar still grows.
    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        guard let contentSize else { return super.setFrame(frameRect, display: flag) }
        var fixed = frameRect
        fixed.size =
            frameSize
            ?? self.frameRect(forContentRect: CGRect(origin: .zero, size: contentSize)).size
        fixed.origin = posedOrigin ?? Backend.offScreenOrigin
        super.setFrame(fixed, display: flag)
    }
}
#endif

/// Why a window could not be made.
enum HostWindowError: Error {
    /// The host app has no window scene to lend.
    case noScene
}
