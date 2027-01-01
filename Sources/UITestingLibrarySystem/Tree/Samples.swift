#if os(iOS)
import Foundation
import UITestingLibrary

/// A photo a test gives Apple's Photos, such as one its own app's tests show too.
public struct SamplePhoto: Sendable {
    /// The picture's file, which Photos must be able to read.
    public let file: URL
    /// When it was taken, which also orders the library. Without one, the file says.
    public let taken: Date?

    public init(_ file: URL, taken: Date? = nil) {
        self.file = file
        self.taken = taken
    }

    /// How Photos names it in the library, by the minute it was taken, or nil without one:
    ///
    /// ```swift
    /// try photos.taps(try XCTUnwrap(ferry.query))  // the image "Photo, June 15, 2025, 10:06 AM"
    /// ```
    public var query: Query? {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US")
        // Photos puts a narrow space that does not break before AM and PM.
        format.dateFormat = "MMMM dd, yyyy, h:mm\u{202F}a"
        return taken.map { .role(.image, "Photo, \(format.string(from: $0))") }
    }
}

/// A list a test gives Apple's Reminders, which shows the reminders in this order. Reminders puts
/// the lists in an order of its own, which differs each time they are loaded.
public struct SampleList: Sendable {
    public let name: String
    public let reminders: [String]

    public init(_ name: String, _ reminders: [String]) {
        self.name = name
        self.reminders = reminders
    }
}
#endif
