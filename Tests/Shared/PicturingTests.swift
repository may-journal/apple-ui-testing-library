import CoreGraphics
import Testing
import UITestingLibrary
import UITestingLibraryPictures

@testable import TestHost

/// Requirement 0015: a named moment leaves a picture, and a file that matches it.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct Picturing {
        private let shutter = Shutter(deadline: .seconds(20))

        @Test func test0015_1() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { RedButtonScreen() }
            try await User(screen).taps(.button(Words.save))
            try await shutter.moment("saved-item", step: "1.1")
            #expect(script.has("0015.1-saved-item.png"))
            let moment = try script.moment("0015.1-saved-item")
            #expect(moment.requirement == "0015.1")
            #expect(moment.moment == "saved-item")
            #expect(moment.step == "1.1")
            try screen.close()
        }

        @Test func test0015_2() async throws {
            let resumes = CaptureScript.pausesRun()
            defer { resumes() }
            var steps = 0
            let shutter = Shutter { steps += 1 }
            let screen = try Screen.render { RedButtonScreen() }
            try await User(screen).sees(.button(Words.save))
            let started = ContinuousClock.now
            for _ in 1...100 { try await shutter.moment("open") }
            #expect(ContinuousClock.now - started < .milliseconds(100))
            #expect(steps == 0)
            try screen.close()
        }

        @Test func test0015_3() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let resting = try Screen.render { SettlingScreen() }
            try await shutter.moment("resting")
            #expect(try script.picture("0015.3-resting").isRed(at: CGPoint(x: 0.5, y: 0.8)))
            #expect(try script.moment("0015.3-resting").parts.map(\.label) == [Words.loaded])
            try resting.close()
            let restless = try Screen.render { RestlessScreen() }
            let failure = await #expect(throws: Failure.self) {
                try await Shutter(deadline: .seconds(2)).moment("restless")
            }
            #expect(
                failure?.message
                    == "The screen never held still for the picture 0015.3-restless")
            #expect(!script.has("0015.3-restless.png"))
            try restless.close()
        }

        @Test func test0015_4() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let paint = Paint()
            let shutter = Shutter(deadline: .seconds(20)) { paint.isRed = true }
            let screen = try Screen.render { PaintedScreen(paint: paint) }
            try await shutter.moment("painted")
            #expect(try script.picture("0015.4-painted").isRed(at: CGPoint(x: 0.5, y: 0.8)))
            try screen.close()
        }

        @Test func test0015_5() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { EchoScreen() }
            let user = User(screen)
            try await user.types(Words.oatMilk)
            try await user.presses("s")
            try await user.taps(.button(Words.add))
            try await shutter.moment("typed")
            try await user.taps(.button("Oat milks"))
            // The picture left the field as it was, so the test types on.
            try await user.types(Words.price)
            try await shutter.moment("echoed")
            let first = "0015.5-typed"
            let typed = try script.moment(first)
            #expect(typed.after == nil)
            #expect(typed.taps.map(\.action).joined(separator: ", ") == "type, press, tap")
            #expect(typed.taps.map(\.label) == [nil, nil, Words.add])
            #expect(typed.parts.map(\.label).contains(Words.add))
            let echoed = try script.moment("0015.5-echoed")
            #expect(echoed.after == first)
            #expect(echoed.taps.first == .init(action: "tap", label: nil, role: "button"))
            for title in [first, "0015.5-echoed"] {
                #expect(!(try script.words(title).contains(Words.oatMilk)))
            }
            try screen.close()
        }

        @Test func test0015_6() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { RedButtonScreen() }
            try await shutter.moment("open")
            let part = try #require(
                try script.moment("0015.6-open").parts.first { $0.label == Words.save })
            #expect(part.role == "button")
            let picture = try script.picture("0015.6-open")
            let corners = [
                (part.left, part.top, 0.01, 0.01),
                (part.left + part.width, part.top, -0.01, 0.01),
                (part.left, part.top + part.height, 0.01, -0.01),
                (part.left + part.width, part.top + part.height, -0.01, -0.01),
            ]
            for (across, down, inward, below) in corners {
                let inside = CGPoint(x: across + inward, y: down + below)
                let outside = CGPoint(x: across - inward, y: down - below)
                #expect(try picture.isRed(at: inside), "inside \(inside)")
                #expect(try !picture.isRed(at: outside), "outside \(outside)")
            }
            try screen.close()
        }

        @Test func test0015_7() async throws {
            for (look, label) in [
                (Words.light, Words.lightAppearance), (Words.dark, Words.darkAppearance),
            ] {
                let script = try CaptureScript(look: look, window: CGSize(width: 700, height: 500))
                defer { script.ends() }
                let screen = try Screen.render { RoomScreen() }
                #expect(screen.window.size.isRegularWidth)
                try await shutter.moment(look)
                let title = "0015.7-\(look)"
                let labels = try script.moment(title).parts.map(\.label)
                #expect(labels.contains(label))
                let image = try script.picture(title).image
                #if os(macOS)
                #expect(abs(Double(image.width) / Double(image.height) - 1.4) < 0.01)
                #else
                #expect(image.width > 0)
                #expect(labels.contains("700 by 500"))
                #endif
                try screen.close()
            }
        }

        @Test func test0015_8() async throws {
            let script = try CaptureScript()
            defer { script.ends() }
            let screen = try Screen.render { RedButtonScreen() }
            try await shutter.frame(1)
            #expect(script.has("1.png"))
            #expect(!script.has("1.json"))
            #expect(script.has("1.taken"))
            try screen.close()
        }
    }
}
