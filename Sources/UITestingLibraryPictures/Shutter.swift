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
    /// The pictures this run has, so that none is lost to another of its name.
    private static var taken: Set<URL> = []
    /// How many times one picture is asked for, when the screen changes as it is taken.
    private static let tries = 3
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
        guard name.wholeMatch(of: /[a-z0-9]+(-[a-z0-9]+)*/) != nil else {
            throw failure(
                "Cannot name a picture \"\(name)\": use small letters, digits and hyphens", location
            )
        }
        guard let requirement = Moment.requirement(of: test) else {
            throw failure(
                "Cannot name a picture by \(test): it is no requirement test, such as test0102_1",
                location)
        }
        let title = "\(requirement)-\(name)"
        try await poses(title, in: run.folder, location) { screen in
            let moment = Moment(requirement: requirement, name: name, step: step, screen: screen)
            try moment.data.write(to: run.folder.appending(path: "\(title).json"), options: .atomic)
            try await asks(for: title, of: screen.window, in: run.folder, location)
        }
        Screen.open?.story = Story(picture: title)
    }

    /// Takes a picture of the open screen named by a bare `number`, such as `1.png`, for a
    /// capture script that counts its frames. It leaves no file beside the picture.
    public func frame(
        _ number: Int, file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        guard let run = CaptureRun.current else { return }
        let location = SourceLocation(file: file, line: line)
        try await poses("\(number)", in: run.folder, location) { screen in
            try await asks(for: "\(number)", of: screen.window, in: run.folder, location)
        }
    }

    /// Runs the app's own step and poses the open screen. Runs `shoot` once it is
    /// still, and then ends the pose.
    private func poses(
        _ title: String, in folder: URL, _ location: SourceLocation,
        _ shoot: @MainActor (Screen) async throws -> Void
    ) async throws {
        let picture = folder.appending(path: title)
        guard !Self.taken.contains(picture) else {
            throw failure("This run already has a picture named \(title)", location)
        }
        guard let screen = Screen.open else {
            throw failure("No screen is open for the picture \(title)", location)
        }
        // A Mac app's container lets no script make the folder, so the app does.
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try await before()
        _ = await wait.settle(screen)
        let pose = Pose(screen.window)
        defer { pose.ends() }
        guard try await shootsStill(screen, pose, shoot) else {
            throw failure("The screen never held still for the picture \(title)", location)
        }
        Self.taken.insert(picture)
    }

    /// Runs `shoot` once the screen is still, and again if it changed as it was shot. Returns
    /// whether the picture shows a still screen.
    private func shootsStill(
        _ screen: Screen, _ pose: Pose, _ shoot: @MainActor (Screen) async throws -> Void
    ) async throws -> Bool {
        var stillness = Stillness()
        for _ in 1...Self.tries {
            let isStill = await wait.until {
                // A field that comes to be edited late is posed too, and the second starts again.
                if pose.follows() { stillness.restarts() }
                return stillness.holds(Backend.drawing(of: screen.window))
            }
            guard isStill else { return false }
            try await shoot(screen)
            if !pose.follows(), stillness.holds(Backend.drawing(of: screen.window)) { return true }
            stillness.restarts()
        }
        return false
    }

    /// Leaves a `.wants` file for the script, and waits for its `.taken`.
    private func asks(
        for title: String, of window: HostWindow, in folder: URL, _ location: SourceLocation
    ) async throws {
        let taken = folder.appending(path: "\(title).taken")
        // An earlier try of the same test may have left its answer.
        try? FileManager.default.removeItem(at: taken)
        try Data(Backend.request(for: window).utf8)
            .write(to: folder.appending(path: "\(title).wants"), options: .atomic)
        let path = taken.path(percentEncoded: false)
        guard await wait.until({ FileManager.default.fileExists(atPath: path) }) else {
            throw failure("The capture script never took the picture \(title)", location)
        }
    }

    private func failure(_ message: String, _ location: SourceLocation) -> Failure {
        let report =
            Screen.open.map { ScreenReport(AccessibilityTree.read($0)) }
            ?? ScreenReport(onScreen: [], offScreen: [])
        return Failure(message, report: report, location: location)
    }
}
