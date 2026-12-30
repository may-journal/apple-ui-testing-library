import Testing
import UIKit
import UITestingLibrary
import UITestingLibraryPictures

@testable import TestHost

/// Requirement 0016 on iOS: the keyboard and the status bar, which only iOS draws.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct PhonePicturing {
        private let shutter = Shutter(deadline: .seconds(20))

        @Test func test0016_1() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let (pad, bar) = (UIView(), UIView())
            let field = UITextField()
            (field.inputView, field.inputAccessoryView) = (pad, bar)
            let screen = try Screen.render { OwnKeyboardScreen(field: field) }
            let user = User(screen)
            field.becomeFirstResponder()
            try await user.types(Words.milk)
            try await shutter.moment("typing")
            let shot = try #require(script.shots["0016.1-typing"])
            #expect(shot.keyboard !== pad)
            #expect(shot.keyboardBar == nil)
            #expect(field.inputView === pad)
            #expect(field.inputAccessoryView === bar)
            #expect(field.isFirstResponder)
            try screen.close()
        }

        @Test func test0016_7() async throws {
            let script = try CaptureScript(window: CGSize(width: 700, height: 500))
            defer { script.ends() }
            let screen = try Screen.render { RedButtonScreen() }
            try await shutter.moment("wide")
            #expect(try #require(script.shots["0016.7-wide"]).hidesStatusBar)
            #expect(!CaptureScript.Shot.current().hidesStatusBar)
            try screen.close()
        }
    }
}
