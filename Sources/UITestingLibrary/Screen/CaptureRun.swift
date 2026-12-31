import SwiftUI

/// A run that takes pictures, which a capture script starts by naming a folder in
/// `SCREENSHOT_SHUTTER`. In any other run there is none, so nothing is recorded or drawn
/// differently.
@MainActor
package struct CaptureRun {
    /// The folder the test and the capture script leave each other files in.
    package let folder: URL
    /// The window `SCREENSHOT_WINDOW` asks for, such as `951x669`, in points.
    let window: CGSize?
    /// Dark when `SCREENSHOT_LOOK` is `dark`, and light otherwise.
    private let appearance: ColorScheme

    /// The run in progress, or nil in a normal test run.
    package static var current: CaptureRun? {
        guard let folder = variable("SCREENSHOT_SHUTTER"), !folder.isEmpty else { return nil }
        return CaptureRun(folder: URL(filePath: folder, directoryHint: .isDirectory))
    }

    private init(folder: URL) {
        self.folder = folder
        let sides = (Self.variable("SCREENSHOT_WINDOW") ?? "").split(separator: "x")
            .compactMap { Double($0) }
        window = sides.count == 2 ? CGSize(width: sides[0], height: sides[1]) : nil
        appearance = Self.variable("SCREENSHOT_LOOK") == "dark" ? .dark : .light
    }

    /// One variable, read without copying the whole environment.
    private static func variable(_ name: String) -> String? {
        getenv(name).map { String(cString: $0) }
    }

    /// The size a root is drawn at: the window asked for, else the device's own screen. A Mac
    /// with no window asked for keeps the test's size, and so does a small window of its own.
    func size(for size: ScreenSize, keepsSize: Bool) -> ScreenSize {
        if keepsSize, Backend.deviceSize == nil { return size }
        guard let points = window.map(Backend.contentSize(inWindow:)) ?? Backend.deviceSize else {
            return size
        }
        return ScreenSize(points: points, isRegularWidth: points.width >= 600)
    }

    /// The look a root is drawn in. A test that sets its own appearance keeps it.
    func look(for look: Look) -> Look {
        Look(textSize: look.textSize, appearance: look.appearance ?? appearance)
    }
}
