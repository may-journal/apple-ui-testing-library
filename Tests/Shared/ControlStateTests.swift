import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0006: reading and acting on control state.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct ControlState {
        @Test func test0006_1() async throws {
            let screen = try Screen.render { RequiredItemScreen() }
            let button = try await User(screen).sees(.button(Words.save))
            #expect(!button.isEnabled)
            try screen.close()
        }

        @Test func test0006_2() async throws {
            let screen = try Screen.render { RequiredItemScreen() }
            let user = User(screen)
            var failure: Failure?
            do {
                try await user.taps(.button(Words.save))
            } catch let caught as Failure {
                failure = caught
            }
            #expect(failure?.message.contains(Words.disabled) == true)
            #expect(failure?.description.contains("\"Save\" (button disabled)") == true)
            try await user.sees(.text(Words.notSaved))
            try screen.close()
        }

        @Test func test0006_3() async throws {
            let screen = try Screen.render { RequiredItemScreen() }
            let user = User(screen)
            try await user.types(Words.milk)
            let button = try await user.sees(.button(Words.save))
            #expect(button.isEnabled)
            try await user.taps(.button(Words.save))
            try await user.sees(.text(Words.saved))
            try screen.close()
        }

        @Test func test0006_5() async throws {
            let screen = try Screen.render { DisabledNoteActionScreen() }
            let user = User(screen)
            let note = try await user.sees(.button(Words.note))
            #expect(!note.isEnabled)
            #expect(note.actions.contains(Words.archive))

            var failure: Failure?
            do {
                try await user.chooses(Words.archive, on: .button(Words.note))
            } catch let caught as Failure {
                failure = caught
            }
            #expect(failure?.message.contains(Words.disabled) == true)
            #expect(failure?.description.contains("\"Note\" (button disabled)") == true)
            try await user.sees(.text("Not archived"))
            try screen.close()
        }
    }
}
