import CoreGraphics
import Testing
import UITestingLibrary
import UITestingLibraryPictures

@testable import TestHost

/// Requirement 0016: a moment on a busy screen leaves a clean picture and a right file.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct BusyPicturing {
        private let shutter = Shutter(deadline: .seconds(20))

        @Test func test0016_2() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { LateFieldScreen() }
            try await shutter.moment("late")
            let shot = try #require(script.shots["0016.2-late"])
            #expect(shot.isEditing)
            #expect(shot.hidesCursor)
            try screen.close()
        }

        @Test func test0016_3() async throws {
            let script = try CaptureScript(look: Words.dark)
            defer { script.ends() }
            let sheet = try Screen.render { PanelsScreen() }
            try await User(sheet).taps(.button(Words.details))
            try await shutter.moment("sheet")
            #expect(
                try script.moment("0016.3-sheet").parts.map(\.label) == [Words.darkAppearance])
            try sheet.close()
            let alert = try Screen.render { PanelsScreen() }
            try await User(alert).taps(.button(Words.delete))
            try await shutter.moment("alert")
            #expect(try #require(script.shots["0016.3-alert"]).isDark)
            try alert.close()
        }

        @Test(arguments: [Words.add, Words.details])
        func test0016_4(_ label: String) async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { CaseScreen(label: label) }
            try await User(screen).taps(.button(label))
            try await shutter.moment(label.lowercased())
            let moment = try script.moment("0016.4-\(label.lowercased())")
            #expect(moment.after == nil)
            #expect(moment.taps.map(\.label) == [label])
            try screen.close()
        }

        @Test func test0016_5() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { RedButtonScreen() }
            try await shutter.moment("first")
            let first = try script.words("0016.5-first")
            try await User(screen).taps(.button(Words.save))
            let failure = await #expect(throws: Failure.self) {
                try await shutter.moment("first")
            }
            #expect(failure?.message == "This run already has a picture named 0016.5-first")
            #expect(try script.words("0016.5-first") == first)
            try screen.close()
        }

        @Test func test0016_6() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { FadingScreen() }
            try await shutter.moment("faded")
            #expect(try script.moment("0016.6-faded").parts.map(\.label) == [Words.loaded])
            try screen.close()
        }

        @Test func test0016_8() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { ShortListScreen() }
            try await shutter.moment("list")
            #expect(
                try script.moment("0016.8-list").parts.map(\.label)
                    == ["Row 1", "Row 2", "Row 3", Words.details])
            try screen.close()
        }
    }
}
