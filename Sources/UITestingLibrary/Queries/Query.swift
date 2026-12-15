/// How a test names an element, ranked as a person finds it, after Testing Library by Kent
/// Dodds and team (ADR 0002). Pick the first kind that fits; a look or act needs exactly
/// one match on screen:
///
/// ```swift
/// try await user.sees(.button("Save"))
/// try await user.sees(.role(.heading, "Groceries"))
/// try await user.sees(.text("Milk"))
/// try await user.sees(.identifier("add-bottom"))
/// ```
public enum Query: Sendable, Equatable, CustomStringConvertible {
    /// A role and its exact label, which comes first.
    case role(Role, String)
    /// What VoiceOver says, the label, the value, or both, which comes next.
    case text(String)
    /// An accessibility identifier, which is the last resort.
    case identifier(String)

    /// A button with this exact label.
    public static func button(_ label: String) -> Query { .role(.button, label) }

    /// Whether the element is what this query names.
    public func matches(_ element: Element) -> Bool {
        switch self {
        case .role(let role, let label):
            return element.has(role) && element.label == label
        case .text(let text):
            return [element.label, element.value, element.spoken].contains(text)
        case .identifier(let identifier):
            return element.identifier == identifier
        }
    }

    public var description: String {
        switch self {
        case .role(let role, let label): return "\(role.rawValue) \"\(label)\""
        case .text(let text): return "text \"\(text)\""
        case .identifier(let identifier): return "identifier \"\(identifier)\""
        }
    }
}
