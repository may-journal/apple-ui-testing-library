import CoreGraphics
import Foundation
import ImageIO
import Testing

/// The variables a capture script sets for the tests it runs.
enum CaptureVariable {
    static let shutter = "SCREENSHOT_SHUTTER"
    static let look = "SCREENSHOT_LOOK"
}

/// A capture run's folder, read as a map's builder reads it.
@MainActor
protocol PictureFolder {
    var folder: URL { get }
}

extension PictureFolder {
    /// The file beside a picture, as its own words.
    func words(_ title: String) throws -> String {
        try String(contentsOf: folder.appending(path: "\(title).json"), encoding: .utf8)
    }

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

    /// Where its middle sits.
    var middle: CGPoint { CGPoint(x: left + width / 2, y: top + height / 2) }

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
