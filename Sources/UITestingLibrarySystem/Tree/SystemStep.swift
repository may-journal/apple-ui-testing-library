import Foundation
import UITestingLibrary

extension SystemSession {
    /// Does one named step of a task, so that a failure says which one stopped. Apple can move or
    /// rename a control of its own apps in any release:
    ///
    /// ```swift
    /// try await photos.step("Open the album") { try photos.taps(.button("Collections")) }
    /// // Step "Open the album" stopped: Expected one button "Collections"; found 0
    /// ```
    public func step<Result>(
        _ name: String, file: StaticString = #filePath, line: UInt = #line,
        _ work: @MainActor () async throws -> Result
    ) async throws -> Result {
        try await step(name, SourceLocation(file: file, line: line), work)
    }

    func step<Result>(
        _ name: String, _ location: SourceLocation, _ work: @MainActor () async throws -> Result
    ) async throws -> Result {
        let stopped = "Step \"\(name)\" stopped:"
        do { return try await work() } catch let failure as Failure {
            throw Failure(
                "\(stopped) \(failure.message)", report: failure.report,
                location: failure.location)
        } catch {
            throw failure("\(stopped) \(error)", location)
        }
    }
}
