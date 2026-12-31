#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

/// What a picture of the window needs from AppKit: its size, its drawing, and a steady pose.
extension Backend {
    /// Nil, since a Mac app's window is not the size of the Mac's screen.
    static let deviceSize: CGSize? = nil

    /// How the window is made. A capture run makes it as SwiftUI makes an app's own, with three
    /// buttons and the page under the bar.
    static var windowStyle: NSWindow.StyleMask {
        guard CaptureRun.current != nil else { return .titled }
        return [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
    }

    /// What the Mac calls the app, which SwiftUI titles its windows with.
    static var appName: String {
        let names = ["CFBundleDisplayName", "CFBundleName"]
        return names.lazy.compactMap { Bundle.main.object(forInfoDictionaryKey: $0) as? String }
            .first ?? ProcessInfo.processInfo.processName
    }

    /// The room an app has in a window of `size`, below its title bar.
    static func contentSize(inWindow size: CGSize) -> CGSize {
        NSWindow.contentRect(
            forFrameRect: CGRect(origin: .zero, size: size), styleMask: windowStyle
        ).size
    }

    /// The text a request for a picture holds: the number of the window to shoot.
    package static func request(for window: HostWindow) -> String {
        "\(window.window.windowNumber)"
    }

    /// Where `frame`, as an element read it, sits in the picture of the whole window, in shares
    /// of its sides. AppKit counts up from the bottom, and a sheet has a window of its own.
    private static func place(of frame: CGRect, in window: HostWindow) -> CGRect {
        let whole = window.window.frame
        let drawn = frontWindow(of: window.window).convertToScreen(frame)
        return CGRect(
            x: (drawn.minX - whole.minX) / whole.width, y: (whole.maxY - drawn.maxY) / whole.height,
            width: drawn.width / whole.width, height: drawn.height / whole.height)
    }

    /// The color levels of the window, its bars and any sheet, as drawn now.
    package static func drawing(of window: HostWindow) -> Data {
        var drawing = Data()
        var shown: NSWindow? = window.window
        while let current = shown {
            drawing += levels(of: current)
            shown = current.attachedSheet
        }
        return drawing
    }

    private static func levels(of window: NSWindow) -> Data {
        guard let view = window.contentView?.superview ?? window.contentView,
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(view.bounds.width),
                pixelsHigh: Int(view.bounds.height), bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
                bitsPerPixel: 0)
        else { return Data() }
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap.bitmapData.map { Data(bytes: $0, count: bitmap.bytesPerPlane) } ?? Data()
    }

    /// The text in the field being edited, if one is.
    static func editedText(in window: HostWindow) -> String? {
        (frontWindow(of: window.window).firstResponder as? NSTextView)?.string
    }

    /// Where the element sits in the picture, in shares of its sides, as far as the scroll views
    /// it is in show it.
    package static func place(of node: Node, in window: HostWindow) -> CGRect {
        let front = frontWindow(of: window.window)
        var shown = node.element.frame
        var holder = node.object.accessibilityParent?() as AnyObject?
        while let current = holder, !(current is NSWindow) {
            if current.accessibilityRole?() == .scrollArea {
                shown = shown.intersection(
                    front.convertFromScreen(current.accessibilityFrame?() ?? .zero))
            }
            holder = current.accessibilityParent?() as AnyObject?
        }
        return shown.isEmpty ? .null : place(of: shown, in: window)
    }
}

/// The window held ready for a picture, on the first display behind every other, without a
/// blinking cursor. A script cannot shoot a window that no display shows.
@MainActor
package final class Pose {
    private let window: HeadlessWindow
    private let level: NSWindow.Level
    private var editor: NSTextView?
    private var cursor: NSColor?

    package init(_ window: HostWindow) {
        let shown = window.window
        self.window = shown
        level = shown.level
        shown.level = NSWindow.Level(rawValue: NSWindow.Level.normal.rawValue - 1)
        if let display = NSScreen.screens.first?.frame {
            shown.posedOrigin = CGPoint(x: display.minX, y: display.maxY - shown.frame.height)
        }
        shown.setFrame(shown.frame, display: true)
        shown.orderBack(nil)
        follows()
    }

    /// Hides the cursor of a field that has come to be edited since; whether there was one.
    @discardableResult
    package func follows() -> Bool {
        FrontLook.moves(to: window)
        let front = Backend.frontWindow(of: window)
        guard let now = front.firstResponder as? NSTextView, now !== editor else { return false }
        givesCursorBack()
        (editor, cursor) = (now, now.insertionPointColor)
        now.insertionPointColor = .clear
        return true
    }

    /// Puts back all the pose changed.
    package func ends() {
        givesCursorBack()
        window.posedOrigin = nil
        window.level = level
        window.setFrame(window.frame, display: false)
    }

    private func givesCursorBack() {
        editor?.insertionPointColor = cursor
    }
}
#endif
