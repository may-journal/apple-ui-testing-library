/// A failed look or act, thrown so the test fails at once with its message, test line and
/// what VoiceOver read. Fix the query or the screen it names:
///
/// ```
/// Expected to see text "Eggs", and nothing on screen matches (GroceryTests.swift:12)
/// On screen:
///   "Groceries" (heading)
///   "Milk"
///   "Add" (button)
/// Drawn off screen:
///   (nothing)
/// ```
public struct Failure: Error, CustomStringConvertible {
    public let message: String
    public let report: ScreenReport
    public let location: SourceLocation

    public init(_ message: String, report: ScreenReport, location: SourceLocation) {
        self.message = message
        self.report = report
        self.location = location
    }

    public var description: String { "\(message) (\(location))\n\(report)" }
}
