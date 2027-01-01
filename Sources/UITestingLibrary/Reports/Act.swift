/// One act a user did, kept in a capture run only, for a map of the app. It holds labels, and
/// never a value or the words a test typed.
package struct Act: Codable, Sendable, Equatable {
    /// What the user did, in the words a person uses, such as `tap` or `swipe left`.
    package let action: String
    /// The label of what it was done to, if that has one.
    package let label: String?
    /// The role of what it was done to, if that has one.
    package let role: String?

    private init(action: String, label: String?, role: String?) {
        self.action = action
        self.label = label
        self.role = role
    }

    package init(_ action: String, _ element: Element) {
        self.init(
            action: action, label: element.label.isEmpty ? nil : element.label,
            role: element.mainRole?.rawValue)
    }

    /// A tap on `element`, in a hosted test or a system one.
    package static func tap(_ element: Element) -> Act { Act("tap", element) }

    /// The act with its label left out if that shows any of the `typed` words. A key is named by
    /// what it is, never by what was typed.
    @MainActor package func hiding(_ typed: TypedWords) -> Act {
        guard let label, action != Self.press, typed.show(in: label) else { return self }
        return Act(action: action, label: nil, role: role)
    }

    private static let press = "press"

    /// An act on no one element, such as a scroll. `label` is never typed text.
    package init(_ action: String, label: String? = nil) {
        self.init(action: action, label: label, role: nil)
    }

    /// A press of `key`, unnamed when it types a character, since that is typed text. Command or
    /// Control makes a character a shortcut, which is named.
    init(_ key: Key, with modifiers: Set<Modifier>) {
        var name: String? = "\(key)"
        if case .character(let character) = key {
            name = modifiers.isDisjoint(with: [.command, .control]) ? nil : "\(character)"
        }
        let held = Modifier.allCases.filter(modifiers.contains).map { "\($0)" }
        self.init(Self.press, label: name.map { (held + [$0]).joined(separator: "-") })
    }
}

/// What a test did on one screen, kept in a capture run only. A new screen starts it again, as
/// opening the app does.
package struct Story {
    /// The acts since the last picture, in order.
    package var acts: [Act] = []
    /// The last picture of the screen, if any.
    package var picture: String?

    /// A story that begins at `picture`, or as the screen opens.
    package init(picture: String? = nil) { self.picture = picture }
}
