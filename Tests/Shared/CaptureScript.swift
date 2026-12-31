import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// A capture run in this process, which answers each `.wants` file with a picture of what the
/// app draws. With `SCREENSHOT_SHUTTER` already set, it leaves the answering to the real script.
@MainActor
final class CaptureScript {
    private static let shutter = "SCREENSHOT_SHUTTER"
    private static let look = "SCREENSHOT_LOOK"
    private static let window = "SCREENSHOT_WINDOW"
    private static let given = ProcessInfo.processInfo.environment[shutter]
    /// The variables as they were, which a real capture run set for every test.
    private let before = ProcessInfo.processInfo.environment
    /// Where the pictures go. The library makes it, as no script can inside a Mac app's container.
    let folder: URL
    /// The name and the words of each request, in order.
    private(set) var requests: [String: String] = [:]
    /// What the app was showing at each picture.
    private(set) var shots: [String: Shot] = [:]
    private var answering: Task<Void, Never>?

    init(look: String? = nil, window: CGSize? = nil) throws {
        folder =
            Self.given.map { URL(filePath: $0, directoryHint: .isDirectory) }
            ?? .temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        setenv(Self.shutter, folder.path(percentEncoded: false), 1)
        if let look { setenv(Self.look, look, 1) }
        if let window {
            setenv(Self.window, "\(Int(window.width))x\(Int(window.height))", 1)
        }
        answering = Task { await answers() }
    }

    /// Makes this a normal run until the closure returned is called.
    static func pausesRun() -> () -> Void {
        unsetenv(shutter)
        return { if let given { setenv(shutter, given, 1) } }
    }

    /// Ends the capture run this started, so the next test is as it was.
    func ends() {
        answering?.cancel()
        for name in [Self.shutter, Self.look, Self.window] {
            if let value = before[name] { setenv(name, value, 1) } else { unsetenv(name) }
        }
        if Self.given == nil { try? FileManager.default.removeItem(at: folder) }
    }

    private func answers() async {
        while !Task.isCancelled {
            for wants in files().filter({ $0.pathExtension == "wants" }) {
                let title = wants.deletingPathExtension()
                let words = (try? String(contentsOf: wants, encoding: .utf8)) ?? ""
                requests[title.lastPathComponent] = words
                #if canImport(UIKit)
                shots[title.lastPathComponent] = .current()
                #else
                shots[title.lastPathComponent] = .current(
                    Int(words).flatMap { NSApp.window(withWindowNumber: $0) })
                #endif
                // The real script shoots, and this only looks on.
                guard Self.given == nil else { continue }
                shoots(words, to: title.appendingPathExtension("png"))
                try? FileManager.default.moveItem(
                    at: wants, to: title.appendingPathExtension("taken"))
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    private func files() -> [URL] {
        (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil)) ?? []
    }

    private func shoots(_ words: String, to file: URL) {
        let data = NSMutableData()
        guard let picture = Self.picture(words),
            let writer = CGImageDestinationCreateWithData(
                data, UTType.png.identifier as NSString, 1, nil)
        else { return }
        CGImageDestinationAddImage(writer, picture, nil)
        CGImageDestinationFinalize(writer)
        try? (data as Data).write(to: file)
    }

    #if canImport(UIKit)
    /// The whole screen, as a script shoots a simulator.
    private static func picture(_ words: String) -> CGImage? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first, let front = scene.windows.last else { return nil }
        let isOnMac = ProcessInfo.processInfo.isiOSAppOnMac
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = isOnMac ? front.bounds.size : scene.screen.bounds.size
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for window in scene.windows.sorted(by: { $0.windowLevel < $1.windowLevel }) {
                window.drawHierarchy(in: window.frame, afterScreenUpdates: false)
            }
        }.cgImage
    }
    #else
    /// The window whose number the request holds, bars included.
    private static func picture(_ words: String) -> CGImage? {
        guard let number = Int(words), let window = NSApp.window(withWindowNumber: number),
            let view = window.contentView?.superview,
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
        else { return nil }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return bitmap.cgImage
    }
    #endif

    /// Whether the folder holds a file of this name.
    func has(_ name: String) -> Bool { files().contains { $0.lastPathComponent == name } }

    /// The file beside a picture, as its own words.
    func words(_ title: String) throws -> String {
        try String(contentsOf: folder.appending(path: "\(title).json"), encoding: .utf8)
    }

    /// The file beside a picture, read as a map's builder does.
    func moment(_ title: String) throws -> SavedMoment {
        try JSONDecoder().decode(SavedMoment.self, from: Data(words(title).utf8))
    }

    func picture(_ title: String) throws -> Picture {
        let data = try Data(contentsOf: folder.appending(path: "\(title).png"))
        let source = try #require(CGImageSourceCreateWithData(data as NSData, nil))
        return Picture(image: try #require(CGImageSourceCreateImageAtIndex(source, 0, nil)))
    }
}

/// The file beside a picture.
struct SavedMoment: Decodable {
    struct Tap: Decodable, Equatable {
        let action: String
        var label: String?
        var role: String?
    }

    let requirement: String
    let moment: String
    let step: String?
    let after: String?
    let taps: [Tap]
    let parts: [SavedPart]
}

/// Where a named part sits, in shares of the picture's sides.
struct SavedPart: Decodable {
    let label: String
    let role: String?
    let left, top, width, height: Double

    enum CodingKeys: String, CodingKey {
        case label, role, width, height
        case left = "x"
        case top = "y"
    }
}

/// A picture a script took, read by shares of its sides.
struct Picture {
    let image: CGImage

    /// The red, green and blue at a point, each from 0 to 1.
    func color(at point: CGPoint) throws -> [Double] {
        let spot = CGRect(
            x: Int(point.x * Double(image.width)), y: Int(point.y * Double(image.height)), width: 1,
            height: 1)
        let pixel = try #require(image.cropping(to: spot))
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        var levels = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &levels, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        try #require(context).draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return levels.prefix(3).map { Double($0) / 255 }
    }

    /// Whether the point is red, and not white, black or a shade between.
    func isRed(at point: CGPoint) throws -> Bool {
        let color = try color(at: point)
        return color[0] > 0.8 && color[1] < 0.3 && color[2] < 0.3
    }
}
