#if os(iOS)
import UITestingLibrary
import UITestingLibraryPictures
import XCTest

extension SystemSession {
    /// Takes a picture of the app at a moment a test names, as `Shutter` does in a hosted test.
    /// The picture and the file beside it have the same names and the same form, and a normal
    /// run does nothing:
    ///
    /// ```swift
    /// func test0102_1() async throws {
    ///     let reminders = try await SystemSession.reminders([trip])
    ///     defer { reminders.close() }
    ///     try await reminders.moment("lists")               // 0102.1-lists, once a run
    ///     try reminders.taps(.text("Trip"))
    ///     try await reminders.moment("open", step: "1.1")   // shows GIVEN 1, WHEN 1
    /// }
    /// ```
    public func moment(
        _ name: String, step: String? = nil, test: String = #function,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        guard let run = CaptureRun.current else { return }
        let request = try PictureRequest(
            name, test: test, in: run, wait: Wait(deadline: .seconds(60))
        ) { self.failure($0, file: file, line: line) }
        let focus = NSPredicate(format: "hasKeyboardFocus == true")
        guard !application.descendants(matching: .any).matching(focus).firstMatch.exists else {
            throw self.failure(
                "End editing before the picture \(request.title), since the cursor never rests",
                file: file, line: line)
        }
        // A capture script shoots the whole simulator, so the request needs no words.
        try await request.takes(
            "",
            moment: {
                Moment(
                    requirement: request.requirement, name: name, step: step, story: self.story,
                    parts: try self.parts())
            }, drawing: Self.drawing)
        story = Story(picture: request.title)
    }

    /// Every element with a label whose middle is on screen, read at once so that none can go
    /// while the rest are read.
    private func parts() throws -> [NamedPart] {
        let screen = CGRect(origin: .zero, size: XCUIScreen.main.screenshot().image.size)
        var parts: [NamedPart] = []
        func reads(_ item: any XCUIElementSnapshot) {
            let (place, role) = (item.frame, Self.roles[item.elementType])
            if Self.isPart(item), screen.contains(CGPoint(x: place.midX, y: place.midY)) {
                let share = CGRect(
                    x: place.minX / screen.width, y: place.minY / screen.height,
                    width: place.width / screen.width, height: place.height / screen.height)
                NamedPart(read(item, isOnScreen: true), at: share).map { parts.append($0) }
            }
            // A person meets a button as one thing, not as the icon and the words in it.
            if role != .button { item.children.forEach(reads) }
        }
        reads(try application.snapshot())
        return parts
    }

    /// Whether a person would name the item: a control, a text, a row, or what holds no such part.
    private static func isPart(_ item: any XCUIElementSnapshot) -> Bool {
        let type = item.elementType
        if [.application, .window, .scrollBar, .toolbar, .tabBar].contains(type) { return false }
        return roles[type] != nil || type == .cell || !holdsLabel(item)
    }

    private static func holdsLabel(_ item: any XCUIElementSnapshot) -> Bool {
        item.children.contains { !$0.label.isEmpty || holdsLabel($0) }
    }

    /// The color levels of the screen, at one dot a point.
    private static func drawing() -> Data {
        let image = XCUIScreen.main.screenshot().image
        let (width, height) = (Int(image.size.width), Int(image.size.height))
        var levels = Data(count: width * height * 4)
        let isDrawn = levels.withUnsafeMutableBytes { bytes in
            let context = CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            guard let context, let picture = image.cgImage else { return false }
            context.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        // No drawing is ever still.
        return isDrawn ? levels : Data()
    }
}
#endif
