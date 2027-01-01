/// The words of the system sharing and Siri fixtures, which their UI tests read from outside
/// the app.
enum SystemWords {
    static let alexCard = "Alex's card"
    static let bundleIdentifier = "org.may-journal.ui-testing-library.TestHost"
    static let casey = "Casey"
    static let dark = "dark"
    static let light = "light"
    static let morgan = "Morgan"
    static let morganCard = "Morgan's card"
    static let shareAlex = "Share Alex"
    static let shareCard = "Share card"
    static let siriAnswer = "Morgan drew Riley."
    static let systemSharing = "--system-sharing"
    static let taylor = "Taylor"
    /// Stands for the file of a failing test, as the failure names it.
    static let testFile = "DeliveryTests.swift"
}

/// The same file as a test passes it, since a source location takes only a static string.
enum StaticWords {
    static let testFile: StaticString = "DeliveryTests.swift"
}
