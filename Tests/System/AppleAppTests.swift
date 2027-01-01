import UITestingLibrary
import UITestingLibrarySystem
import XCTest

/// Requirement 0019: Apple's own apps, on a simulator, over the samples a test gives them.
@MainActor
final class AppleAppTests: XCTestCase {
    private let trip = SampleList("Trip", ["Tent", "Map", "Oat milk"])
    private let garden = SampleList("Garden", ["Seeds"])

    func test0019_1() async throws {
        let script = try SystemCaptureScript()
        defer { script.ends() }
        let samples = try [UIColor.red, .blue, .green].enumerated().map { day, color in
            try sample(color, day: day)
        }
        let photos = try await SystemSession.photos(samples)
        defer { photos.close() }
        try await photos.moment("library")
        let parts = try script.moment("0019.1-library").parts.filter { $0.role == "image" }
        XCTAssertEqual(parts.map { Query.role(.image, $0.label) }, samples.compactMap(\.query))
        let picture = try script.picture("0019.1-library")
        XCTAssertEqual(try parts.map { try picture.isRed(at: $0.middle) }, [true, false, false])
    }

    func test0019_2() async throws {
        // What one test loaded is gone for the next.
        for lists in [[garden, trip], [], [trip]] {
            let reminders = try await SystemSession.reminders(lists)
            defer { reminders.close() }
            let shown = reminders.reads().filter { $0.contains(" reminder") }
                .filter { !$0.starts(with: /Today|Scheduled|All/) }
            XCTAssertEqual(shown.count, lists.count, "\(shown)")
            for list in lists { XCTAssertEqual(shown.filter { $0.contains(list.name) }.count, 1) }
        }
    }

    func test0019_3() async throws {
        let script = try SystemCaptureScript()
        defer { script.ends() }
        let reminders = try await SystemSession.reminders([trip])
        defer { reminders.close() }
        try await reminders.moment("lists")
        try await reminders.step("Open the trip") { try reminders.taps(.text(trip.name)) }
        try await reminders.moment("trip", step: "1.2")
        let moment = try script.moment("0019.3-trip")
        XCTAssertEqual(moment.requirement, "0019.3")
        XCTAssertEqual(moment.moment, "trip")
        XCTAssertEqual(moment.step, "1.2")
        XCTAssertEqual(moment.after, "0019.3-lists")
        let taps = moment.taps.map { [$0.action, $0.label, $0.role].compactMap(\.self) }
        XCTAssertEqual(taps.map { $0.joined(separator: " ") }, ["tap \(trip.name) text"])
        let rows = moment.parts.filter { $0.label.hasSuffix(", Incomplete") }
        XCTAssertEqual(rows.map(\.label), trip.reminders.map { "\($0), Incomplete" })
        XCTAssertEqual(rows.map(\.top), rows.map(\.top).sorted())
        XCTAssertNotNil(try script.picture("0019.3-trip"))
        try await reminders.step("Write a reminder") { try reminders.taps(.button("New Reminder")) }
        do {
            try await reminders.moment("writing")
            XCTFail("A picture was taken of a blinking cursor")
        } catch let failure as Failure {
            XCTAssertTrue(failure.message.starts(with: "End editing"), failure.message)
        }
    }

    func test0019_4() async throws {
        for (look, isDark) in [(SystemWords.light, false), (SystemWords.dark, true)] {
            let script = try SystemCaptureScript(look: look)
            defer { script.ends() }
            let reminders = try await SystemSession.reminders([trip])
            defer { reminders.close() }
            try await reminders.moment(look)
            let empty = try script.picture("0019.4-\(look)").color(at: CGPoint(x: 0.5, y: 0.7))
            XCTAssertEqual(empty.allSatisfy { $0 < 0.2 }, isDark, "\(look): \(empty)")
            XCTAssertEqual(empty.allSatisfy { $0 > 0.8 }, !isDark, "\(look): \(empty)")
        }
    }

    func test0019_5() async throws {
        let reminders = try await SystemSession.reminders([trip], timeout: 15)
        defer { reminders.close() }
        do {
            try await reminders.step("Open the map") { try reminders.taps(.button("Map view")) }
            XCTFail("A control Apple's app lacks was tapped")
        } catch let failure as Failure {
            XCTAssertEqual(
                failure.message,
                "Step \"Open the map\" stopped: Expected one button \"Map view\"; found 0")
            XCTAssertEqual(failure.location.filePath, #filePath)
            XCTAssertTrue(failure.description.contains(trip.name), failure.description)
        }
        let missing = SamplePhoto(.temporaryDirectory.appending(path: "missing.png"))
        do {
            _ = try await SystemSession.photos([missing])
            XCTFail("A missing photo was loaded")
        } catch let failure as Failure {
            let step = "Step \"Load the sample photos\" stopped"
            XCTAssertTrue(failure.message.starts(with: step), failure.message)
            XCTAssertEqual(failure.location.filePath, #filePath)
        }
    }

    func test0019_6() async throws {
        let resumes = SystemCaptureScript.pausesRun()
        defer { resumes() }
        let photos = SystemSession(bundleIdentifier: "com.apple.mobileslideshow")
        let started = ContinuousClock.now
        for _ in 1...100 { try await photos.moment("library") }
        XCTAssertLessThan(ContinuousClock.now - started, .milliseconds(100))
    }

    /// A photo of one color, taken on its own day of June 2025.
    private func sample(_ color: UIColor, day: Int) throws -> SamplePhoto {
        let size = CGSize(width: 300, height: 300)
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        try UIGraphicsImageRenderer(size: size).pngData { drawing in
            color.setFill()
            drawing.fill(CGRect(origin: .zero, size: size))
        }.write(to: file)
        let june = DateComponents(year: 2025, month: 6, day: 15 + day, hour: 10, minute: 6)
        return SamplePhoto(file, taken: try XCTUnwrap(Calendar.current.date(from: june)))
    }
}
