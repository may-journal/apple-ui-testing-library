import CoreGraphics
import Foundation
import UITestingLibrary

/// What a picture shows and what led to it, saved beside the picture as JSON. It holds labels
/// and roles, and never a value or the words a test typed.
@MainActor
struct Moment {
    private struct Saved: Encodable {
        let requirement: String
        let moment: String
        let step: String?
        let after: String?
        let taps: [Act]
        let parts: [NamedPart]
    }

    /// The pictures the test now running took, in order. One taken twice means the test began
    /// again.
    private static var taken: (requirement: String, titles: [String]) = ("", [])

    private let saved: Saved

    /// The moment `window` shows now. It takes the acts the test did since its last picture, so
    /// the next moment begins from here.
    init(requirement: String, moment: String, step: String?, title: String, window: HostWindow) {
        if Self.taken.requirement != requirement || Self.taken.titles.contains(title) {
            Self.taken = (requirement, [])
        }
        let after = Self.taken.titles.last
        Self.taken.titles.append(title)
        saved = Saved(
            requirement: requirement, moment: moment, step: step, after: after,
            taps: ActLog.takes(sinceOpening: after == nil), parts: Self.parts(in: window))
    }

    /// The JSON the file holds.
    var data: Data {
        get throws {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            return try encoder.encode(saved)
        }
    }

    /// The requirement a test's name holds, such as `0102.1` in `test0102_1()`.
    static func requirement(of test: String) -> String? {
        test.prefixMatch(of: /test(\d{4})_(\d+)(?!\d)/).map { "\($0.1).\($0.2)" }
    }

    /// Every element on screen that has a label and a place in the picture.
    private static func parts(in window: HostWindow) -> [NamedPart] {
        guard let screen = Screen.open else { return [] }
        return AccessibilityTree.read(screen).onScreen.compactMap { element in
            let place = Backend.place(of: element.frame, in: window)
                .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            guard !element.label.isEmpty, !place.isEmpty else { return nil }
            return NamedPart(
                label: element.label, role: element.mainRole?.rawValue, left: rounded(place.minX),
                top: rounded(place.minY), width: rounded(place.width), height: rounded(place.height)
            )
        }
    }

    /// The share to four places, finer than a pixel on any screen.
    private static func rounded(_ share: CGFloat) -> Double {
        (Double(share) * 10_000).rounded() / 10_000
    }
}

/// A named element, and where it sits from the picture's top left corner, in shares of the
/// picture's sides.
private struct NamedPart: Encodable {
    let label: String
    let role: String?
    let left, top, width, height: Double

    enum CodingKeys: String, CodingKey {
        case label, role, width, height
        case left = "x"
        case top = "y"
    }
}
