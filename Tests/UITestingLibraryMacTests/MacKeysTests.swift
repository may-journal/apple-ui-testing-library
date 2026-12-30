import AppKit
import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0017 on the Mac: a menu in the tested screen never takes the app's keys.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct MacKeys {
        @Test func test0017_5() async throws {
            let own = ListeningWindow(
                contentRect: CGRect(x: -20_000, y: -20_000, width: 200, height: 200),
                styleMask: [.titled], backing: .buffered, defer: false)
            own.isReleasedWhenClosed = false
            own.orderBack(nil)
            own.makeKey()
            defer { own.close() }
            try pressesArrow()
            #expect(own.heard == 1)
            let screen = try Screen.render { BarMenuScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.more))
            try await user.sees(.button(Words.export))
            // A key closes the menu here as a person's does, and AppKit then gives the keys back.
            NSApp.postEvent(try key(53), atStart: false)
            try await user.doesNotSee(.button(Words.export))
            try await user.sees(.button(Words.more))
            try pressesArrow()
            #expect(own.heard == 2)
            try screen.close()
            try pressesArrow()
            #expect(own.heard == 3)
        }

        /// Presses the right arrow as the keyboard does, for the app to send where its keys go.
        private func pressesArrow() throws {
            NSApp.sendEvent(try key(124))
        }

        private func key(_ code: CGKeyCode) throws -> NSEvent {
            let press = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true)
            press?.timestamp = UInt64(ProcessInfo.processInfo.systemUptime * 1_000_000_000)
            return try #require(press.flatMap(NSEvent.init(cgEvent:)))
        }
    }
}

/// A window of the app's own that counts the keys it hears.
private final class ListeningWindow: NSWindow {
    private(set) var heard = 0

    override func keyDown(with event: NSEvent) { heard += 1 }
}
