// swift-tools-version: 6.2
// UITestingLibrary is the core product;
// the opt-in products below add system UI tests, a share destination and pictures.
import PackageDescription

let core = "UITestingLibrary"
let system = "UITestingLibrarySystem"
let shareDestination = "UITestingLibraryShareDestination"
let pictures = "UITestingLibraryPictures"

let package = Package(
    name: "UITestingLibrary",
    // iOS 26 and macOS 26 and later, in Swift 6 with complete strict concurrency,
    // built with Xcode 27.
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: core, targets: [core]),
        // Runs in an iOS UI-test target through XCTest, with the same Query and Failure types.
        .library(name: system, targets: [system]),
        // Adds a local activity to test builds, which exports delivered images
        // and messages.
        .library(name: shareDestination, targets: [shareDestination]),
        // Asks a capture script for a picture at a moment a hosted test names.
        .library(name: pictures, targets: [pictures])
    ],
    targets: [
        .target(name: core),
        .target(name: system, dependencies: [.target(name: core), .target(name: pictures)]),
        .target(name: shareDestination),
        .target(name: pictures, dependencies: [.target(name: core)])
    ],
    swiftLanguageModes: [.v6]
)
