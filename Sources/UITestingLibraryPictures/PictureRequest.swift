import Foundation
import UITestingLibrary

/// One picture a test asks for in a capture run, from its name to the script's answer.
@MainActor
package struct PictureRequest {
    /// The pictures this run has, so that none is lost to another of its name.
    private static var taken: Set<URL> = []
    /// How many times one picture is asked for, when the screen changes as it is taken.
    private static let tries = 3
    /// The name of the picture's file, and the requirement in it, or nothing for a bare frame.
    package let title, requirement: String
    private let folder: URL
    private let wait: Wait
    private let fails: @MainActor (String) -> Failure

    private var picture: URL { folder.appending(path: title) }

    /// The picture of the moment `name` in the requirement test named `test`. `fails` makes each
    /// failure, with the screen it happened on.
    package init(
        _ name: String, test: String, in run: CaptureRun, wait: Wait,
        fails: @escaping @MainActor (String) -> Failure
    ) throws {
        guard name.wholeMatch(of: /[a-z0-9]+(-[a-z0-9]+)*/) != nil else {
            throw fails(
                "Cannot name a picture \"\(name)\": use small letters, digits and hyphens")
        }
        guard let requirement = Moment.requirement(of: test) else {
            throw fails(
                "Cannot name a picture by \(test): it is no requirement test, such as test0102_1")
        }
        try self.init(
            title: "\(requirement)-\(name)", requirement: requirement, in: run, wait: wait,
            fails: fails)
    }

    /// The picture called `title`, which no other in this run may be.
    init(
        title: String, requirement: String = "", in run: CaptureRun, wait: Wait,
        fails: @escaping @MainActor (String) -> Failure
    ) throws {
        (self.title, self.requirement, folder) = (title, requirement, run.folder)
        (self.wait, self.fails) = (wait, fails)
        guard !Self.taken.contains(picture) else {
            throw fails("This run already has a picture named \(title)")
        }
    }

    /// Asks the script for the picture once `drawing` holds still, and again if it changed as it
    /// was shot. `follows` returns whether the pose had to change, which starts the wait again.
    package func takes(
        _ words: String, moment: (@MainActor () throws -> Moment)?,
        follows: @MainActor () -> Bool = { false }, drawing: @MainActor () -> Data
    ) async throws {
        // A Mac app's container lets no script make the folder, so the app does.
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var stillness = Stillness()
        for _ in 1...Self.tries {
            let isStill = await wait.until {
                // A field that comes to be edited late is posed too, and the second starts again.
                if follows() { stillness.restarts() }
                return stillness.holds(drawing())
            }
            guard isStill else { break }
            if let moment {
                let file = folder.appending(path: "\(title).json")
                try moment().data.write(to: file, options: .atomic)
            }
            try await asks(words)
            if !follows(), stillness.holds(drawing()) {
                Self.taken.insert(picture)
                return
            }
            stillness.restarts()
        }
        throw fails("The screen never held still for the picture \(title)")
    }

    /// Leaves a `.wants` file for the script, and waits for its `.taken`.
    private func asks(_ words: String) async throws {
        let taken = folder.appending(path: "\(title).taken")
        // An earlier try of the same test may have left its answer.
        try? FileManager.default.removeItem(at: taken)
        try Data(words.utf8)
            .write(to: folder.appending(path: "\(title).wants"), options: .atomic)
        let path = taken.path(percentEncoded: false)
        guard await wait.until({ FileManager.default.fileExists(atPath: path) }) else {
            throw fails("The capture script never took the picture \(title)")
        }
    }
}
