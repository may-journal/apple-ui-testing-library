// swift-tools-version: 6.2
// UITestingLibrary is the core product;
// the two opt-in products below add system UI tests and a share destination.
import PackageDescription

let package = Package(
    name: "UITestingLibrary",
    // iOS 26 and macOS 26 and later, in Swift 6 with complete strict concurrency,
    // built with Xcode 27.
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "UITestingLibrary", targets: ["UITestingLibrary"]),
        // Runs in an iOS UI-test target through XCTest, with the same Query and Failure types.
        .library(name: "UITestingLibrarySystem", targets: ["UITestingLibrarySystem"]),
        // Adds a local activity to test builds, which exports delivered images
        // and messages.
        .library(name: "UITestingLibraryShareDestination", targets: ["UITestingLibraryShareDestination"])
    ],
    targets: [
        .target(name: "UITestingLibrary"),
        .target(name: "UITestingLibrarySystem", dependencies: ["UITestingLibrary"]),
        .target(name: "UITestingLibraryShareDestination")
    ],
    swiftLanguageModes: [.v6]
)
