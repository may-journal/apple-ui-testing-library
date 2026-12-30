import CoreGraphics
import Foundation
import UITestingLibrary

/// What a picture shows and what led to it, saved beside the picture as JSON. It holds labels
/// and roles, and never a value or the words this test typed, even where the app shows them.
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

    private let saved: Saved

    /// The moment `screen` shows now, with what the test did there since its last picture.
    init(requirement: String, name: String, step: String?, screen: Screen) {
        let typed = TypedWords.typed(by: requirement)
        saved = Saved(
            requirement: requirement, moment: name, step: step, after: screen.story.picture,
            taps: screen.story.acts.map { $0.hiding(typed) },
            parts: Self.parts(of: screen, hiding: typed))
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

    /// Every element on screen that has a label and a place in the picture, but for one that shows
    /// what the test typed.
    private static func parts(of screen: Screen, hiding typed: TypedWords) -> [NamedPart] {
        AccessibilityTree.read(screen).nodes.filter(\.isOnScreen).compactMap { node in
            let place = Backend.place(of: node, in: screen.window)
                .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
            let label = node.element.label
            guard !label.isEmpty, !place.isEmpty, !typed.show(in: label) else { return nil }
            return NamedPart(
                label: label, role: node.element.mainRole?.rawValue, left: rounded(place.minX),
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
