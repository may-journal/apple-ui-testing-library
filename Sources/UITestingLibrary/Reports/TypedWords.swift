import Foundation

/// The words a test put in a field, line by line, kept in memory in a capture run only. A
/// picture's file leaves them out where the app shows them again.
@MainActor
package struct TypedWords {
    private var lines: Set<String> = []
    /// The words no picture has claimed yet, and those the last picture's test typed.
    private static var pending = TypedWords()
    private static var claimed = (test: "", words: TypedWords())

    static func note(_ text: String) {
        let lines = text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        pending.lines.formUnion(lines.filter { !$0.isEmpty })
    }

    /// The words the test named `test` typed. Words typed since another test's last picture count
    /// too, since they may be this test's.
    package static func typed(by test: String) -> TypedWords {
        if claimed.test != test { claimed = (test, TypedWords()) }
        claimed.words.lines.formUnion(pending.lines)
        pending = TypedWords()
        return claimed.words
    }

    /// Whether `label` shows any of the words, whatever their case, as words of their own.
    package func show(in label: String) -> Bool {
        lines.contains { line in
            var rest = label.startIndex..<label.endIndex
            while let found = label.range(of: line, options: .caseInsensitive, range: rest) {
                let before = label[..<found.lowerBound].last
                let after = label[found.upperBound...].first
                if !Self.isLetter(before) && !Self.isLetter(after) { return true }
                rest = label.index(after: found.lowerBound)..<label.endIndex
            }
            return false
        }
    }

    private static func isLetter(_ character: Character?) -> Bool {
        character.map { $0.isLetter || $0.isNumber } ?? false
    }
}

extension Key {
    /// Whether the key adds or removes a character, rather than moving or submitting.
    var changesText: Bool {
        if case .character = self { return true }
        return self == .delete
    }
}
