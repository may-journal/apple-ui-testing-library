import Testing
import UITestingLibrary
import UITestingLibraryPictures

@testable import TestHost

/// Requirement 0017: a tap on what a bar holds runs it once, and a capture run notes it once.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct BarTapping {
        private let shutter = Shutter(deadline: .seconds(20))

        @Test func test0017_1() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { BarButtonScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.next))
            try await user.sees(.text("Count: 1"))
            try await shutter.moment("next")
            #expect(try script.moment("0017.1-next").taps.map(\.label) == [Words.next])
            try screen.close()
        }

        @Test func test0017_2() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { BarPickerScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.month))
            try await user.sees(.text("Showing Month"))
            #expect(try await user.sees(.button(Words.month)).has(.selected))
            #expect(try await !user.sees(.button(Words.week)).has(.selected))
            try await shutter.moment("month")
            #expect(try script.moment("0017.2-month").taps.map(\.label) == [Words.month])
            try screen.close()
        }

        @Test func test0017_4() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { SubmenuScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.more))
            try await user.taps(.button(Words.filter))
            #expect(await user.reads().map(\.label) == [Words.starred, "Unread"])
            try await user.taps(.button(Words.starred))
            try await user.sees(.text("Only starred"))
            try await shutter.moment("starred")
            #expect(
                try script.moment("0017.4-starred").taps.map(\.label)
                    == [Words.more, Words.filter, Words.starred])
            try screen.close()
        }

        @Test func test0017_6() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { BarStackScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.details))
            try await user.sees(.text(Words.detailPage))
            try await user.goesBack()
            try await user.sees(.button(Words.add))
            try await user.doesNotSee(.text(Words.detailPage))
            try await shutter.moment("front")
            let acts = try script.moment("0017.6-front").taps
            #expect(acts.count == 2 && acts.last?.action == "go back")
            try screen.close()
        }
    }
}
