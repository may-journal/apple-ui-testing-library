import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0004: waiting on a condition, never a fixed time.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct Waiting {
        @Test func test0004_1() async throws {
            let screen = try Screen.render { DelayedScreen(delay: .milliseconds(400)) }
            let started = ContinuousClock.now
            try await User(screen, deadline: .seconds(3)).sees(.text(Words.loaded))
            #expect(ContinuousClock.now - started < .seconds(3))
            try screen.close()
        }

        @Test func test0004_2() async throws {
            let screen = try Screen.render { Message(text: "Shown") }
            let started = ContinuousClock.now
            await #expect(throws: Failure.self) {
                try await User(screen, deadline: .milliseconds(300)).sees(.text("Never"))
            }
            let elapsed = ContinuousClock.now - started
            #expect(elapsed >= .milliseconds(300) && elapsed < .seconds(2))
            try screen.close()
        }

        @Test func test0004_3() async throws {
            let screen = try Screen.render { DelayedScreen(delay: .milliseconds(400)) }
            let user = User(screen, deadline: .seconds(3))
            try await user.sees(.text(Words.loading))
            try await user.doesNotSee(.text(Words.loading))
            try screen.close()
        }

        @Test func test0004_4() async throws {
            let screen = try Screen.render { ReloadScreen() }
            let user = User(screen)
            try await user.sees(.text(Words.before))
            try await user.taps(.button("Reload"))
            let read = await user.reads().map(\.spoken)
            #expect(read.contains("After"))
            #expect(!read.contains(Words.before))
            try screen.close()
        }

        @Test func test0004_5() async throws {
            let screen = try Screen.render { LongScreen() }
            let user = User(screen)
            let started = ContinuousClock.now
            for count in 1...10 {
                try await user.taps(.button(Words.count))
                try await user.sees(.text("Count: \(count)"))
                try await user.chooses(Words.archive, on: .text("Row 1.\(count)"))
                try await user.doesNotSee(.text("Row 1.\(count)"))
            }
            #expect(ContinuousClock.now - started < .milliseconds(1500))
            #expect(await user.reads().map(\.spoken).contains("Count: 10"))
            try screen.close()
        }

        @Test func test0004_6() async throws {
            let screen = try Screen.render { Message(text: "Fits the screen") }
            let started = ContinuousClock.now
            await #expect(throws: Failure.self) {
                try await User(screen, deadline: .seconds(5)).scrolls(.down)
            }
            #expect(ContinuousClock.now - started < .seconds(2))
            try screen.close()
        }

        @Test func test0004_7() async throws {
            let screen = try Screen.render { RowsScreen(count: 3) }
            let user = User(screen, deadline: .seconds(5))
            try await user.sees(.text("Row 3"))
            let started = ContinuousClock.now
            let failure = await #expect(throws: Failure.self) {
                try await user.scrolls(.down)
            }
            #expect(failure?.message == "The page fits the screen, so nothing scrolls")
            #expect(ContinuousClock.now - started < .seconds(2))
            try screen.close()
        }

        @Test func test0004_8() async throws {
            let screen = try Screen.render { LateRowsScreen(delay: .milliseconds(150)) }
            let user = User(screen, deadline: .seconds(5))
            try await user.scrolls(.down)
            try await user.sees(.text(Words.row12))
            try screen.close()
        }
    }
}
