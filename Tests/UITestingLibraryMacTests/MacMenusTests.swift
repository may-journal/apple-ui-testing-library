import AppKit
import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0018: a failed test's menu closes, so the test run ends.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct MacMenus {
        @Test func test0018_2() async throws {
            var isClosed = false
            let watch = NotificationCenter.default.addObserver(
                forName: NSMenu.didEndTrackingNotification, object: nil, queue: nil
            ) { _ in MainActor.assumeIsolated { isClosed = true } }
            defer { NotificationCenter.default.removeObserver(watch) }
            await #expect(throws: Failure.self) { try await failsWithMenuOpen() }
            let end = ContinuousClock.now + .seconds(3)
            while !isClosed, ContinuousClock.now < end {
                try await Task.sleep(for: .milliseconds(50))
            }
            #expect(isClosed)
            // Only a menu left by a failed test closes, so one in use stays open meanwhile.
            let screen = try Screen.render { BarMenuScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.more))
            try await Task.sleep(for: .seconds(1))
            try await user.taps(.button(Words.export))
            try await user.sees(.text(Words.exported))
            try screen.close()
        }

        /// Opens a menu, then fails before its screen closes, as a broken test does.
        private func failsWithMenuOpen() async throws {
            let screen = try Screen.render { BarMenuScreen() }
            let user = User(screen, deadline: .milliseconds(200))
            try await user.taps(.button(Words.more))
            try await user.taps(.button(Words.delete))
            try screen.close()
        }
    }
}
