import UITestingLibrary
import XCTest

/// A capture run in a UI test, which answers each `.wants` file with a picture of the whole
/// simulator. With `SCREENSHOT_SHUTTER` already set, it leaves the answering to the real script.
@MainActor
final class SystemCaptureScript: PictureFolder {
    private static let shutter = CaptureVariable.shutter
    private static let look = CaptureVariable.look
    private static let given = ProcessInfo.processInfo.environment[shutter]
    private let lookBefore = ProcessInfo.processInfo.environment[look]
    let folder: URL
    private var isOver = false

    init(look: String? = nil) throws {
        folder =
            Self.given.map { URL(filePath: $0, directoryHint: .isDirectory) }
            ?? .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        setenv(Self.shutter, folder.path(percentEncoded: false), 1)
        if let look { setenv(Self.look, look, 1) }
        guard Self.given == nil else { return }
        Task { [folder] in
            while !isOver {
                try await Task.sleep(for: .milliseconds(20))
                let files = try? FileManager.default.contentsOfDirectory(
                    at: folder, includingPropertiesForKeys: nil)
                for wants in files ?? [] where wants.pathExtension == "wants" {
                    let title = wants.deletingPathExtension()
                    try XCUIScreen.main.screenshot().pngRepresentation
                        .write(to: title.appendingPathExtension("png"))
                    try FileManager.default.moveItem(
                        at: wants, to: title.appendingPathExtension("taken"))
                }
            }
        }
    }

    /// Makes this a normal run until the closure returned is called.
    static func pausesRun() -> () -> Void {
        unsetenv(shutter)
        return { if let given { setenv(shutter, given, 1) } }
    }

    /// Ends the capture run this started, so the next test is as it was.
    func ends() {
        isOver = true
        // XCTest reports the last error thrown, even a dropped one, as the test's own.
        // Cancelling the task, or removing a folder that is missing, would throw one.
        if let lookBefore { setenv(Self.look, lookBefore, 1) } else { unsetenv(Self.look) }
        guard Self.given == nil else { return }
        unsetenv(Self.shutter)
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        try? FileManager.default.removeItem(at: folder)
    }
}
