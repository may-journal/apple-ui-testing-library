import CoreGraphics
import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0014: a pan recognizer hears a drag by touch on an iOS Simulator, and by the
/// pointer on a Mac. A hover and a pinch still refuse on a Simulator.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct Touching {
        @Test func test0014_1() async throws {
            let screen = try Screen.render { PanScreen() }
            let user = User(screen)
            try await user.drags(.text(Words.card), by: CGVector(dx: 120, dy: 40), speed: .slow)
            try await user.sees(.text("States: began, changed, ended"))
            try await user.sees(.text("Moved 120, 40"))
            try await user.sees(.text("Let go still"))
            try screen.close()
        }

        @Test func test0014_2() async throws {
            let screen = try Screen.render { PanScreen() }
            let user = User(screen)
            try await user.drags(.text(Words.card), by: CGVector(dx: -60, dy: 0), speed: .flick)
            try await user.sees(.text("States: began, changed, ended"))
            try await user.sees(.text("Moved -60, 0"))
            #if targetEnvironment(simulator)
            // A touch carries its own time, so the pan reads the flick's speed. A Mac stamps
            // each pointer event as it arrives, and its pan reads no speed at the release.
            try await user.sees(.text("Let go moving fast"))
            #endif
            try screen.close()
        }

        @Test func test0014_3() async throws {
            #if targetEnvironment(simulator)
            let hover: String? =
                "Hovering over text \"Card\" needs a pointer, which only a Mac sends in process; "
                + "run the iOS app on a Mac"
            let pinch: String? =
                "Pinching text \"Map\" needs a trackpad's events, which only a Mac sends in "
                + "process; run the iOS app on a Mac"
            #else
            let (hover, pinch): (String?, String?) = (nil, nil)
            #endif
            let hovering = try Screen.render { HoverScreen() }
            #expect(await refusal { try await User(hovering).hovers(.text(Words.card)) } == hover)
            try hovering.close()
            let pinching = try Screen.render { PinchScreen() }
            #expect(
                await refusal { try await User(pinching).pinches(.in, .text(Words.map)) } == pinch)
            try pinching.close()
        }

        /// The message an act fails with, or nil when it succeeds.
        private func refusal(_ act: () async throws -> Void) async -> String? {
            do {
                try await act()
                return nil
            } catch {
                return (error as? Failure)?.message ?? "\(error)"
            }
        }
    }
}
