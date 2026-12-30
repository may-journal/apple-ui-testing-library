/// Keys and the clipboard, named as user-event's `keyboard`, `tab`, `clear`, `copy`, `cut`
/// and `paste` are. Each acts in the field being edited and waits for the screen to
/// settle (ADR 0010, ADR 0011).
///
/// ```swift
/// try await user.presses(.enter)                    // keyboard("{Enter}")
/// try await user.presses(.enter, with: [.command])  // a Cmd-Return shortcut
/// try await user.tabs(backward: true)               // tab({shift: true})
/// try await user.clears(.role(.textField, "Note"))  // clear(element)
/// try await user.selectsAll(in: .role(.textField, "Note"))
/// try await user.copies()
/// try await user.tabs()
/// try await user.pastes()
/// ```
extension User {
    /// Presses `key` with `modifiers` held, as user-event's `keyboard("{Meta>}3{/Meta}")`
    /// does: `presses("3", with: [.command])`. A shortcut that answers the key runs first,
    /// even with no field being edited, and otherwise the field hears the key.
    public func presses(
        _ key: Key, with modifiers: Set<Modifier> = [],
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.presses) {
            let pressed = await wait.until {
                Backend.press(
                    key, with: modifiers, nodes: AccessibilityTree.current(screen).nodes,
                    in: screen.window)
            }
            guard pressed else {
                throw failure(
                    "No field is being edited, and no shortcut answers \(key)",
                    SourceLocation(file: file, line: line))
            }
            await finishes(Act(key, with: modifiers), types: key.changesText)
        }
    }

    /// Moves focus from the field being edited to the next field, or with `backward` to the
    /// previous one, as user-event's `tab()` does.
    public func tabs(
        backward: Bool = false,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.tabs) {
            try await editsField(Act("tab"), SourceLocation(file: file, line: line)) {
                Backend.press(
                    .tab, with: backward ? [.shift] : [],
                    nodes: AccessibilityTree.current(screen).nodes, in: screen.window)
            }
        }
    }

    /// Edits the field `query` finds and deletes every character in it, as user-event's
    /// `clear(element)` does.
    public func clears(
        _ query: Query,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.clears) {
            let location = SourceLocation(file: file, line: line)
            let field = try await startsEditing(query, "clear", location)
            try await editsField(Act("clear", field), location) {
                Backend.clearField(in: screen.window)
            }
        }
    }

    /// Edits the field `query` finds and selects all it holds, as Command-A does.
    public func selectsAll(
        in query: Query,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.selectsAll) {
            let location = SourceLocation(file: file, line: line)
            let field = try await startsEditing(query, "select all in", location)
            try await editsField(Act("select all", field), location) {
                Backend.edit(.selectAll, in: screen.window)
            }
        }
    }

    /// Copies the selection in the field being edited, as user-event's `copy()` does. The
    /// clipboard holds it until the screen closes, which puts back what it held before.
    public func copies(
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.copies) {
            try await editsField(Act("copy"), SourceLocation(file: file, line: line)) {
                Backend.edit(.copy, in: screen.window)
            }
        }
    }

    /// Cuts the selection from the field being edited, as user-event's `cut()` does.
    public func cuts(
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.cuts) {
            try await editsField(Act("cut"), types: true, SourceLocation(file: file, line: line)) {
                Backend.edit(.cut, in: screen.window)
            }
        }
    }

    /// Pastes into the field being edited, as user-event's `paste()` does: what the clipboard
    /// holds, or `text` put on it first, as `paste(text)` does.
    public func pastes(
        _ text: String? = nil,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.pastes) {
            if let text {
                notesTyped(text)
                Backend.putOnClipboard(text)
            }
            try await editsField(Act("paste"), types: true, SourceLocation(file: file, line: line))
            {
                Backend.edit(.paste, in: screen.window)
            }
        }
    }

    /// Finds the field `query` names and makes it the one being edited, as a tap does. It
    /// returns that field, or fails with `verb` in the message.
    private func startsEditing(_ query: Query, _ verb: String, _ location: SourceLocation)
        async throws -> Element
    {
        guard let node = await find(query) else {
            throw failure("Expected to \(verb) \(query), and \(found(query))", location)
        }
        guard node.element.isEnabled else {
            throw failure("Cannot \(verb) \(query): the field is disabled", location)
        }
        guard await wait.until({ Backend.edit(node, in: screen.window) }) else {
            throw failure("Cannot \(verb) \(query): it takes no text", location)
        }
        return node.element
    }
}
