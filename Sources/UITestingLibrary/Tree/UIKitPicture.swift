#if canImport(UIKit)
import UIKit

/// What a picture of the screen needs from UIKit: its size, its drawing, and a steady pose.
extension Backend {
    /// The whole screen of the device the app runs on, or nil on a Mac, which has no such screen.
    static var deviceSize: CGSize? {
        ProcessInfo.processInfo.isiOSAppOnMac ? nil : scene?.screen.bounds.size
    }

    private static var scene: UIWindowScene? {
        UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first
    }

    /// The room an app has in a window of `size`, which on iOS is all of it.
    static func contentSize(inWindow size: CGSize) -> CGSize { size }

    /// The text a request for a picture holds. A capture script shoots the whole simulator, so
    /// it needs to know nothing.
    package static func request(for window: HostWindow) -> String { "" }

    /// The size of the picture a script takes, in points.
    private static func pictureSize(_ window: HostWindow) -> CGSize {
        deviceSize ?? window.window.bounds.size
    }

    /// Where `frame`, as an element read it, sits in the picture, in shares of its sides.
    package static func place(of frame: CGRect, in window: HostWindow) -> CGRect {
        let size = pictureSize(window)
        let drawn = window.window.convert(frame, to: nil)
        return CGRect(
            x: drawn.minX / size.width, y: drawn.minY / size.height,
            width: drawn.width / size.width, height: drawn.height / size.height)
    }

    /// The color levels of every window the app shows, as drawn now.
    package static func drawing(of window: HostWindow) -> Data {
        guard let scene = window.window.windowScene else { return Data() }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: pictureSize(window), format: format)
        let image = renderer.image { _ in
            for shown in scene.windows.sorted(by: { $0.windowLevel < $1.windowLevel }) {
                shown.drawHierarchy(in: shown.frame, afterScreenUpdates: false)
            }
        }
        return image.cgImage?.dataProvider?.data as Data? ?? Data()
    }

    /// Readies the screen for a picture, and returns what puts it back. It hides
    /// the keyboard, the cursor and an iPad's status bar, which holds the date.
    package static func pose(_ window: HostWindow) -> @MainActor () -> Void {
        let field = editing(in: window.window) as? UIView
        setsKeyboard(UIView(), of: field)
        let tint = field?.tintColor
        field?.tintColor = .clear
        let cover = window.size.isRegularWidth ? hidesStatusBar(over: window.window) : nil
        return {
            setsKeyboard(nil, of: field)
            field?.tintColor = tint
            cover?.isHidden = true
        }
    }

    /// Swaps the keyboard for `keyboard`, or back with nil. The field stays the one being edited,
    /// so the test can type on after its picture.
    private static func setsKeyboard(_ keyboard: UIView?, of field: UIView?) {
        if let field = field as? UITextField { field.inputView = keyboard }
        if let field = field as? UITextView { field.inputView = keyboard }
        field?.reloadInputViews()
    }

    /// Shows a clear window over the app whose page has no status bar.
    private static func hidesStatusBar(over window: UIWindow) -> UIWindow? {
        guard let scene = window.windowScene else { return nil }
        let cover = UIWindow(windowScene: scene)
        cover.rootViewController = NoStatusBar()
        cover.windowLevel = .normal + 1
        cover.isUserInteractionEnabled = false
        cover.isHidden = false
        return cover
    }
}

/// A clear page with no status bar.
private final class NoStatusBar: UIViewController {
    override var prefersStatusBarHidden: Bool { true }
}
#endif
