import SwiftUI

/// The text size and appearance a person chose, set in the root's environment as on a
/// device; nil keeps the system's (0001.9). A Mac draws text at one size whatever the
/// setting, so text that overflows a phone fits there:
///
/// ```swift
/// let screen = try Screen.render(look: Look(textSize: .accessibility3, appearance: .dark)) {
///     AppRoot()
/// }
/// ```
public struct Look: Sendable, Equatable {
    /// The text size, as a person sets it in Display & Text Size.
    public let textSize: DynamicTypeSize?
    /// The appearance, light or dark.
    public let appearance: ColorScheme?

    public init(textSize: DynamicTypeSize? = nil, appearance: ColorScheme? = nil) {
        self.textSize = textSize
        self.appearance = appearance
    }

    /// The system's text size and appearance.
    public static let system = Look()
}
