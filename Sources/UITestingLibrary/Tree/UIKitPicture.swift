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
    private static func place(of frame: CGRect, in window: HostWindow) -> CGRect {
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

    /// The text in the field being edited, if one is.
    static func editedText(in window: HostWindow) -> String? {
        let field = editing(in: window.window)
        return (field as? UITextField)?.text ?? (field as? UITextView)?.text
    }

    /// Where the element sits in the picture, in shares of its sides, as far as the scroll views
    /// it is in show it.
    package static func place(of node: Node, in window: HostWindow) -> CGRect {
        let shown = pages(holding: node.object as? NSObject).reduce(node.element.frame) {
            $0.intersection($1.convert($1.bounds, to: window.window))
        }
        return shown.isEmpty ? .null : place(of: shown, in: window)
    }
}

/// The screen held ready for a picture, without the keyboard, the cursor or the status bar of an
/// iPad, which holds the date. The field being edited stays so, and the test can type on after.
@MainActor
package final class Pose {
    private let window: HostWindow
    private let cover: UIWindow?
    private var field: UIView?
    private var undo: @MainActor () -> Void = {}

    package init(_ window: HostWindow) {
        self.window = window
        cover = window.size.isRegularWidth ? Self.hidesStatusBar(over: window.window) : nil
        follows()
    }

    /// Poses a field that has come to be edited since, and hides a cursor whose color came back.
    /// Returns whether it changed anything.
    @discardableResult
    package func follows() -> Bool {
        guard let now = Backend.editing(in: window.window) as? UIView else { return false }
        if now !== field {
            undo()
            field = now
            let (tint, givesBack) = (now.tintColor, (now as? KeyboardField)?.hidesKeyboard())
            undo = {
                now.tintColor = tint
                givesBack?()
            }
        }
        guard now.tintColor.cgColor.alpha > 0 else { return false }
        now.tintColor = .clear
        return true
    }

    /// Puts back all the pose hid.
    package func ends() {
        undo()
        cover?.isHidden = true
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

/// A field whose keyboard, and the bars over it, can be swapped.
@MainActor
protocol KeyboardField: UIView, UITextInputTraits {
    var inputView: UIView? { get set }
    var inputAccessoryView: UIView? { get set }
    var autocorrectionType: UITextAutocorrectionType { get set }
}

extension UITextField: KeyboardField {}
extension UITextView: KeyboardField {}

extension KeyboardField {
    /// Gives the field an empty keyboard with no bars, and returns what gives its own back. An
    /// iPad floats a bar of suggestions and shortcuts even over an empty keyboard.
    func hidesKeyboard() -> @MainActor () -> Void {
        let (keyboard, bar, corrects) = (inputView, inputAccessoryView, autocorrectionType)
        let shortcuts = inputAssistantItem
        let (leading, trailing) = (
            shortcuts.leadingBarButtonGroups, shortcuts.trailingBarButtonGroups
        )
        (inputView, inputAccessoryView, autocorrectionType) = (UIView(), nil, .no)
        (shortcuts.leadingBarButtonGroups, shortcuts.trailingBarButtonGroups) = ([], [])
        reloadInputViews()
        return {
            (self.inputView, self.inputAccessoryView) = (keyboard, bar)
            self.autocorrectionType = corrects
            shortcuts.leadingBarButtonGroups = leading
            shortcuts.trailingBarButtonGroups = trailing
            self.reloadInputViews()
        }
    }
}

/// A clear page with no status bar.
private final class NoStatusBar: UIViewController {
    override var prefersStatusBarHidden: Bool { true }
}
#endif
