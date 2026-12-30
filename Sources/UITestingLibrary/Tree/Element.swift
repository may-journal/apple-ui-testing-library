import CoreGraphics

/// A value read from one accessibility element, which queries and reports share and
/// `User.sees` returns:
///
/// ```swift
/// let save = try await user.sees(.button("Save"))
/// #expect(save.has(.button))
/// #expect(!save.isEnabled)
/// ```
public struct Element: Sendable, Equatable, CustomStringConvertible {
    /// What VoiceOver says first.
    public let label: String
    /// What VoiceOver says after the label, if anything.
    public let value: String?
    /// The identifier a test may fall back to.
    public let identifier: String?
    /// The roles its traits give it.
    public let roles: Set<Role>
    /// The names of the custom actions it offers.
    public let actions: [String]
    /// Where it is drawn, in the window's coordinates.
    public let frame: CGRect
    /// Whether its middle is inside the window.
    public let isOnScreen: Bool
    /// Whether the control allows interaction. To check that required input enables a
    /// control, read it again after the input:
    ///
    /// ```swift
    /// try await user.types("Milk")
    /// #expect(try await user.sees(.button("Save")).isEnabled)
    /// ```
    public let isEnabled: Bool

    public init(
        label: String, value: String? = nil, identifier: String? = nil, roles: Set<Role> = [],
        actions: [String] = [], frame: CGRect = .zero, isOnScreen: Bool = true,
        isEnabled: Bool = true
    ) {
        self.label = label
        self.value = value
        self.identifier = identifier
        self.roles = roles
        self.actions = actions
        self.frame = frame
        self.isOnScreen = isOnScreen
        self.isEnabled = isEnabled
    }

    /// What VoiceOver says: the label, then the value.
    public var spoken: String {
        [label, value ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    /// Whether VoiceOver gives it this role.
    public func has(_ role: Role) -> Bool { roles.contains(role) }

    /// The one role that names it best, or nil when it has none.
    package var mainRole: Role? { Role.bestFirst.first(where: roles.contains) }

    /// Whether a tap does something here (ADR 0002).
    public var isActionable: Bool { !roles.isDisjoint(with: Role.actionable) }

    public var description: String {
        let named = (roles.map(\.rawValue).sorted() + (isEnabled ? [] : ["disabled"]))
            .joined(separator: " ")
        return named.isEmpty ? "\"\(spoken)\"" : "\"\(spoken)\" (\(named))"
    }
}

/// One element as read, with the object that acts for it. An element drawn off screen is
/// read only once something asks for it, since no look or act matches it.
@MainActor
package final class Node {
    let object: AnyObject
    /// Whether its middle is inside the window, known before anything else is read.
    package let isOnScreen: Bool
    private let read: () -> Element

    /// What the element says and offers, read now when it is on screen.
    package private(set) lazy var element = read()

    init(object: AnyObject, isOnScreen: Bool, read: @escaping () -> Element) {
        self.object = object
        self.isOnScreen = isOnScreen
        self.read = read
        if isOnScreen { _ = element }
    }
}
