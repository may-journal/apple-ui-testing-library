import UITestingLibrarySystem
import XCTest

/// These tests run in a UI test runner, through Siri rather than the intent handler.
@MainActor
final class SiriTests: XCTestCase {
    private let phrase = "Who did I draw in TestHost"

    func test0007_1() throws {
        let session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 20)
        session.launch()
        defer { session.close() }
        let answer = try session.askSiri(phrase, expecting: SystemWords.siriAnswer)
        try answer.excludes("Riley drew Casey")
        try answer.excludes("Casey drew Morgan")
    }

    func test0007_2() throws {
        let session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 20)
        session.launch()
        defer { session.close() }
        // First prove setup works; unavailable Siri cannot satisfy this negative proof.
        _ = try session.askSiri(phrase, expecting: SystemWords.siriAnswer)
        session.close()
        session.launch(arguments: ["--wrong-siri-answer"])
        let line = UInt(#line) + 2
        do {
            _ = try session.askSiri(phrase, expecting: SystemWords.siriAnswer)
            XCTFail("A wrong app answer passed")
        } catch let failure as SiriFailure {
            XCTAssertEqual(failure.kind, .indeterminate)
            XCTAssertEqual(failure.phrase, phrase)
            XCTAssertTrue(failure.observed.contains("Morgan drew Casey."))
            XCTAssertEqual(failure.location.filePath, #filePath)
            XCTAssertEqual(failure.location.line, line)
        }
    }

    func test0007_4() throws {
        let session = SystemSession(
            bundleIdentifier: SystemWords.bundleIdentifier, timeout: 20)
        session.launch()
        defer { session.close() }
        let question = "What is two plus two?"
        do {
            _ = try session.askSiri(question, expecting: "A deliberately wrong answer")
            XCTFail("The wrong answer passed")
        } catch let failure as SiriFailure {
            XCTAssertEqual(failure.kind, .indeterminate)
            XCTAssertTrue(failure.observed.contains("4"))
            XCTAssertEqual(failure.phrase, question)
        }
    }
}
