import AppKit
import Testing
import UITestingLibrary
import UITestingLibraryPictures

@testable import TestHost

/// Requirement 0018: a picture shows the window as the front one of the app in front.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct MacPicturing {
        private static let size = CGSize(width: 800, height: 500)

        @Test func test0018_1() async throws {
            let script = try CaptureScript(window: Self.size)
            defer { script.ends() }
            let shutter = Shutter(deadline: .seconds(20))
            let screen = try Screen.render { FrontWindowScreen() }
            let user = User(screen)
            try await shutter.moment("page")
            #expect(try script.moment("0018.1-page").parts.map(\.label).contains(Words.inFront))
            let page = try script.picture("0018.1-page")
            // The page is red up to the window's top edge, and the minimize button is yellow.
            #expect(try page.isRed(at: CGPoint(x: 0.6, y: 0.01)))
            let button = try page.color(at: CGPoint(x: 0.061, y: 0.052))
            #expect(button[0] > 0.8 && button[1] > 0.5 && button[2] < 0.5, "\(button)")
            try await user.taps(.button(Words.details))
            try await shutter.moment("sheet")
            let sheet = try script.moment("0018.1-sheet").parts.map(\.label)
            #expect(sheet == [Words.inFront, Words.done])
            try await user.taps(.button(Words.done))
            try await shutter.moment("again")
            #expect(try script.moment("0018.1-again").parts.map(\.label).contains(Words.inFront))
            #expect(!NSApp.isActive)
            try screen.close()
        }

        @Test func test0018_4() async throws {
            // The script makes no folder, as none can inside a sandboxed app's container.
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { FrontWindowScreen() }
            try await Shutter(deadline: .seconds(20)).moment("page")
            #expect(script.has("0018.4-page.png"))
            try screen.close()
        }

        @Test func test0018_5() async throws {
            let script = try CaptureScript(window: Self.size)
            defer { script.ends() }
            let small = CGSize(width: 300, height: 200)
            let screen = try Screen.render(
                size: ScreenSize(points: small, isRegularWidth: false), keepsSize: true
            ) { FrontWindowScreen() }
            try await Shutter(deadline: .seconds(20)).moment("small")
            #expect(screen.window.size.points == small)
            let picture = try script.picture("0018.5-small").image
            #expect(picture.width * 2 == picture.height * 3)
            try screen.close()
        }
    }
}
