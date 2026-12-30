import Testing
import UIKit
import UITestingLibrary
import UITestingLibraryPictures

@testable import TestHost

extension UITestingLibraryTests {
    @MainActor
    @Suite struct FullBar {
        @Test func test0017_3() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { FullBarScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.more))
            let last = try #require(FullBarScreen.places.last)
            try await user.taps(.button(last))
            try await user.sees(.text("Ran \(last)"))
            try await Shutter(deadline: .seconds(20)).moment("ran")
            #expect(try script.moment("0017.3-ran").taps.map(\.label) == [Words.more, last])
            try screen.close()
        }
    }
}
