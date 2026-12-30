import UITestingLibrary
import UITestingLibrarySystem
import XCTest

/// Requirement 0008: system sharing, read from the destination's received bytes. A system
/// session also proves 0005.6 and 0006.4.
@MainActor
final class SharingTests: XCTestCase {
    private var session: SystemSession!

    override func tearDown() async throws {
        session?.close()
        session = nil
        try await super.tearDown()
    }

    func share(_ mutation: String? = nil) throws -> SharedDelivery {
        session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 10)
        session.launch(arguments: [SystemWords.systemSharing] + (mutation.map { [$0] } ?? []))
        try session.taps(.button(SystemWords.shareAlex))
        try session.taps(.button(SystemWords.shareCard))
        return try session.receivesShare()
    }

    func test0008_1() throws {
        let delivery = try share()
        XCTAssertEqual(delivery.messages, [SystemWords.alexCard])
        XCTAssertEqual(delivery.images.count, 1)
        XCTAssertGreaterThan(delivery.images[0].count, 100)
        try session.dismissShare()
        _ = try session.sees(.button(SystemWords.shareAlex))
    }

    func test0008_2() throws {
        let delivery = try share()
        try delivery.check(
            message: SystemWords.alexCard, containing: ["Alex", SystemWords.taylor],
            excluding: [SystemWords.morgan])
    }

    func test0008_3() throws {
        let delivery = try share("--wrong-image")
        XCTAssertEqual(delivery.messages, [SystemWords.alexCard])
        XCTAssertThrowsError(
            try delivery.check(
                message: SystemWords.alexCard, containing: [SystemWords.taylor],
                excluding: [SystemWords.morgan])
        ) {
            XCTAssertTrue(String(describing: $0).contains("Missing: [\"Taylor\"]"))
        }
    }

    func test0008_4() throws {
        let delivery = try share("--wrong-message")
        XCTAssertEqual(delivery.messages, [SystemWords.morganCard])
        XCTAssertTrue(try delivery.visibleText().joined().contains(SystemWords.taylor))
        XCTAssertThrowsError(
            try delivery.check(
                message: SystemWords.alexCard, containing: [SystemWords.taylor],
                excluding: [SystemWords.morgan])
        ) {
            XCTAssertTrue(
                String(describing: $0).contains(SystemWords.morganCard), String(describing: $0))
        }
    }

    func test0008_5() throws {
        let delivery = try share("--extra-match")
        XCTAssertThrowsError(
            try delivery.check(
                message: SystemWords.alexCard, containing: [SystemWords.taylor],
                excluding: [SystemWords.morgan])
        ) {
            XCTAssertTrue(String(describing: $0).contains("Unexpected: [\"Morgan\"]"))
        }
    }

    func test0005_6() throws {
        session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 1)
        session.launch(arguments: [SystemWords.systemSharing])
        let line: UInt = 123
        XCTAssertThrowsError(
            try session.sees(.button("Absent destination"), file: StaticWords.testFile, line: line)
        ) {
            guard let failure = $0 as? Failure else { return XCTFail("Expected Failure") }
            XCTAssertEqual(failure.location.filePath, SystemWords.testFile)
            XCTAssertEqual(failure.location.line, line)
            XCTAssertTrue(failure.description.contains(SystemWords.shareAlex))
        }
    }

    func test0008_7() throws {
        session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 10)
        session.launch(arguments: [SystemWords.systemSharing])
        try session.taps(.button(SystemWords.shareAlex))
        try session.taps(.button(SystemWords.shareCard))
        try session.dismissShare(.button("Close"))
        _ = try session.sees(.button(SystemWords.shareAlex))
    }

    func test0008_8() throws {
        session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 10)
        session.launch(arguments: [SystemWords.systemSharing, "--scroll-share"])
        try session.scrolls(.down)
        try session.scrolls(.down)
        try session.scrolls(.down)
        try session.taps(.button(SystemWords.shareAlex))
        _ = try session.sees(.button(SystemWords.shareCard))
    }

    func test0006_4() throws {
        session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 10)
        session.launch(arguments: [SystemWords.systemSharing, "--disabled-share"])
        _ = try session.sees(.button(SystemWords.shareAlex))
        let button = try XCTUnwrap(session.elements().first { $0.label == SystemWords.shareAlex })
        XCTAssertFalse(button.isEnabled)
        XCTAssertThrowsError(try session.taps(.button(SystemWords.shareAlex))) {
            XCTAssertTrue(String(describing: $0).contains("the control is disabled"))
        }
        XCTAssertFalse(session.reads().contains(SystemWords.shareCard))
    }

    func test0008_9() throws {
        let missing = try share("--missing-image")
        XCTAssertTrue(missing.images.isEmpty)
        try checkFailure(missing, containing: "Missing image")
        session.close()
        let malformed = try share("--malformed-image")
        XCTAssertEqual(malformed.images, [Data("broken image".utf8)])
        try checkFailure(malformed, containing: "Cannot read shared image")
    }

    private func checkFailure(_ delivery: SharedDelivery, containing message: String) throws {
        XCTAssertThrowsError(
            try delivery.check(
                message: SystemWords.alexCard, containing: [SystemWords.taylor], excluding: [],
                file: StaticWords.testFile, line: 123)
        ) {
            guard let failure = $0 as? Failure else {
                return XCTFail("Expected located Failure: \($0)")
            }
            XCTAssertEqual(failure.location.filePath, SystemWords.testFile)
            XCTAssertEqual(failure.location.line, 123)
            XCTAssertTrue(failure.description.contains(message), failure.description)
            XCTAssertTrue(failure.description.contains(SystemWords.alexCard), failure.description)
        }
    }
}
