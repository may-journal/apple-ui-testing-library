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

    init(_ action: String, _ element: Element) {
        self.init(
            action: action, label: element.label.isEmpty ? nil : element.label,
            role: element.mainRole?.rawValue)
    }

    /// An act on no one element, such as a scroll. `label` is never typed text.
    init(_ action: String, label: String? = nil) {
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
        self.init("press", label: name.map { (held + [$0]).joined(separator: "-") })
    }
}

/// What users did in this process, in order, while a capture run is in progress.
@MainActor
package enum ActLog {
    private static var acts: [Act] = []
    /// How many acts were done before the app last opened.
    private static var opened = 0

    /// Keeps `act` in a capture run, and does nothing in any other.
    static func note(_ act: Act) {
        guard CaptureRun.current != nil else { return }
        acts.append(act)
    }

    /// Marks that the app opened, as a render does.
    static func opens() { opened = acts.count }

    /// Takes the acts since the last picture, or with `sinceOpening` since the app last opened,
    /// and starts again from here.
    package static func takes(sinceOpening: Bool) -> [Act] {
        defer { (acts, opened) = ([], 0) }
        return sinceOpening ? Array(acts.dropFirst(opened)) : acts
    }
}
