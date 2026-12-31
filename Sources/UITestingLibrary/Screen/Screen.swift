import SwiftUI

/// A root view drawn in a key window of the app hosting the test target; rendering another
/// closes it (ADR 0005). Suites that render run serialized on the main actor, and closing
/// runs the canary (ADR 0004):
///
/// ```yaml
/// # project.yml for XcodeGen. In a checked-in Xcode project, add the same URL with
/// # File > Add Package Dependencies, Up to Next Major Version from 1.0.0. Both work for
/// # iOS and macOS apps.
/// packages:
///   UITestingLibrary:
///     url: https://github.com/may-journal/apple-ui-testing-library
///     majorVersion: 1
/// targets:
///   AppTests:
///     type: bundle.unit-test
///     dependencies:
///       - package: UITestingLibrary
/// ```
///
/// ```swift
/// import UITestingLibrary
///
/// @Suite(.serialized)
/// struct UITests {
///     @MainActor @Suite struct Saving {
///         @Test func savesMilk() async throws {
///             let screen = try Screen.render { AppRoot() }
///             let user = User(screen)
///             // look and act here
///             try screen.close()
///         }
///     }
/// }
/// ```
@MainActor
public final class Screen {
    /// The window the root view is drawn in.
    public let window: HostWindow
    /// Whether any read of this screen found an element.
    public internal(set) var canary = Canary.readNothing
    /// What the test did here, which a capture run keeps.
    package var story = Story()
    /// The screen open now, if any.
    public private(set) static var open: Screen?
    /// Whether the open screen outlived its test, which failed before it could close it: no user or
    /// test holds it any more.
    static var isAbandoned: Bool { isKnownUniquelyReferenced(&open) }

    private init(window: HostWindow) {
        self.window = window
    }

    /// Draws `content` as the app's root at `size`, such as `.pad`, and `look`, closing any screen
    /// still open. A capture run picks both, but `keepsSize` leaves a Mac's Settings window alone.
    public static func render<Content: View>(
        size: ScreenSize = .phone, look: Look = .system, keepsSize: Bool = false,
        file: StaticString = #filePath, line: UInt = #line,
        @ViewBuilder content: () -> Content
    ) throws -> Screen {
        open?.window.close()
        open = nil
        let run = CaptureRun.current
        do {
            let screen = try Timing.measure(.render) {
                Screen(
                    window:
                        try HostWindow(
                            size: run?.size(for: size, keepsSize: keepsSize) ?? size,
                            look: run?.look(for: look) ?? look, content: content()))
            }
            open = screen
            return screen
        } catch {
            throw Failure(
                "The host app has no window scene to draw in",
                report: ScreenReport(onScreen: [], offScreen: []),
                location: SourceLocation(file: file, line: line))
        }
    }

    /// Hides the window and releases the root, then fails if nothing was ever read, since an
    /// empty read proved nothing. It also closes a menu left open.
    public func close(
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        window.close()
        if Screen.open === self { Screen.open = nil }
        try Canary.check(self, location: SourceLocation(file: file, line: line))
    }
}
