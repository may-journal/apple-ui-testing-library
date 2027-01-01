import Foundation
import UITestingLibrary

/// Asks a capture script for a picture at a moment a test names. Outside a capture run it
/// returns at once and does nothing.
///
/// ```swift
/// import UITestingLibraryPictures
///
/// // Once, in the test target. The step runs just before each picture.
/// @MainActor let shutter = Shutter { Motion.isStill = true }
///
/// // Then one line in any requirement test, which saves 0102.1-open.png and 0102.1-open.json.
/// @Test func test0102_1() async throws {
///     let screen = try Screen.render { AppRoot() }
///     try await User(screen).taps(.button("Ferry at dusk"))
///     try await shutter.moment("open", step: "1.1")
///     try screen.close()
/// }
/// ```
///
/// ```sh
/// SCREENSHOT_SHUTTER=<folder>  # starts a capture run, whose files go in the folder
/// SCREENSHOT_WINDOW=951x669    # the window Screen.render draws at, else the whole device
/// SCREENSHOT_LOOK=dark         # the look it draws in, else light
/// ```
@MainActor
public struct Shutter {
    private let wait: Wait
    private let before: @MainActor () async throws -> Void

    /// A shutter that runs `before` just before each picture, such as to stop the app's
    /// animations. The screen must hold still within `deadline`, and so must the script answer.
    public init(
        deadline: Duration = .seconds(60),
        before: @escaping @MainActor () async throws -> Void = {}
    ) {
        wait = Wait(deadline: deadline)
        self.before = before
    }

    /// Takes a picture of the open screen, named by the test's requirement and `name`. A file
    /// beside it holds what the test did since the last one, and where each named part sits:
    ///
    /// ```swift
    /// try await shutter.moment("open")               // 0102.1-open in test0102_1, once a run
    /// try await shutter.moment("open", step: "1.1")  // shows GIVEN 1, WHEN 1
    /// try await shutter.moment("open", test: test)   // in a helper, with the test's #function
    /// try await shutter.moment("menu")               // an open menu gives no parts, and a hold's
    ///                                                // menu on a Mac is not drawn
    /// ```
    public func moment(
        _ name: String, step: String? = nil, test: String = #function,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        guard let run = CaptureRun.current else { return }
        let location = SourceLocation(file: file, line: line)
        let request = try PictureRequest(name, test: test, in: run, wait: wait) {
            failure($0, location)
        }
        try await poses(request, location) { screen in
            Moment(requirement: request.requirement, name: name, step: step, screen: screen)
        }
        Screen.open?.story = Story(picture: request.title)
    }

    /// Takes a picture of the open screen named by a bare `number`, such as `1.png`, for a
    /// capture script that counts its frames. It leaves no file beside the picture.
    public func frame(
        _ number: Int, file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        guard let run = CaptureRun.current else { return }
        let location = SourceLocation(file: file, line: line)
        let request = try PictureRequest(title: "\(number)", in: run, wait: wait) {
            failure($0, location)
        }
        try await poses(request, location)
    }

    /// Runs the app's own step, poses the open screen for its picture, and then ends the pose.
    private func poses(
        _ request: PictureRequest, _ location: SourceLocation,
        moment: (@MainActor (Screen) -> Moment)? = nil
    ) async throws {
        guard let screen = Screen.open else {
            throw failure("No screen is open for the picture \(request.title)", location)
        }
        try await before()
        _ = await wait.settle(screen)
        let pose = Pose(screen.window)
        defer { pose.ends() }
        try await request.takes(
            Backend.request(for: screen.window),
            moment: moment.map { read in { @MainActor in read(screen) } },
            follows: { pose.follows() },
            drawing: { Backend.drawing(of: screen.window) })
    }

    private func failure(_ message: String, _ location: SourceLocation) -> Failure {
        let report =
            Screen.open.map { ScreenReport(AccessibilityTree.read($0)) }
            ?? ScreenReport(onScreen: [], offScreen: [])
        return Failure(message, report: report, location: location)
    }
}
