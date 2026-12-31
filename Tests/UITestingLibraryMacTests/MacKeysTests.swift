import AppKit
import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0017 on the Mac: a menu in the tested screen never takes the app's keys.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct MacKeys {
        @Test func test0017_5() async throws {
            let own = ListeningWindow.opens()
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

        @Test func test0018_3() async throws {
            let own = ListeningWindow.opens()
            defer { own.close() }
            // A sheet takes the keys only in an app in front, which no test run may make this one.
            let isActive: @convention(block) (NSApplication) -> Bool = { _ in true }
            let front: @convention(block) (NSApplication) -> NSWindow? = { [weak own] _ in own }
            let undoes = try [
                answers(#selector(getter: NSApplication.isActive), isActive),
                answers(#selector(getter: NSApplication.keyWindow), front),
                answers(#selector(getter: NSApplication.mainWindow), front),
            ]
            defer { for undo in undoes { undo() } }
            own.saysItIsKey = true
            let screen = try Screen.render { FrontWindowScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.details))
            try await user.taps(.button(Words.done))
            try screen.close()
            try pressesArrow()
            #expect(own.heard == 1)
        }

        /// Has the app answer `getter` with `block` until the closure returned is called.
        private func answers(_ getter: Selector, _ block: Any) throws -> () -> Void {
            let method = try #require(class_getInstanceMethod(NSApplication.self, getter))
            let before = method_setImplementation(method, imp_implementationWithBlock(block))
            return { method_setImplementation(method, before) }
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
    /// Whether it says it is key whatever AppKit thinks, as an app's own tests may have it do.
    var saysItIsKey = false

    override var isKeyWindow: Bool { saysItIsKey || super.isKeyWindow }

    /// One off every display, which the keys go to.
    static func opens() -> ListeningWindow {
        let window = ListeningWindow(
            contentRect: CGRect(x: -20_000, y: -20_000, width: 200, height: 200),
            styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.orderBack(nil)
        window.makeKey()
        return window
    }

    override func keyDown(with event: NSEvent) { heard += 1 }
}
