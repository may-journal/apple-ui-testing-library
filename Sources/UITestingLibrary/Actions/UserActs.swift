/// Acts a person does on screen, each through a VoiceOver entry point (ADR 0001). Each act
/// finds its element first and waits for the screen to settle after.
///
/// ```swift
/// try await user.taps(.button("Save"))
/// try await user.types("Milk")
/// try await user.chooses("Archive", on: .text("Note"))
/// try await user.scrolls(.down)
/// try await user.goesBack()
/// ```
extension User {
    /// Taps the one actionable element `query` finds, failing on a disabled control with its
    /// state in the message. A tap that opens a menu, or a menu inside it (0017.4), leaves only
    /// its items to read until one is tapped (0003.7):
    ///
    /// ```swift
    /// try await user.taps(.button("Add"))
    /// try await user.taps(.button("Import"))  // runs the item, and the menu closes
    /// ```
    public func taps(
        _ query: Query,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.taps) {
            let node = try await actionable(query, SourceLocation(file: file, line: line))
            guard Backend.activate(node, in: screen.window) else {
                throw failure(
                    "Tapping \(query) did nothing. A control that opens system UI needs a "
                        + "SystemSession; see its doc comment",
                    SourceLocation(file: file, line: line))
            }
            await finishes(Act("tap", node.element))
        }
    }

    /// Chooses the custom action named `action` on the element `query` finds, as a hold does.
    public func chooses(
        _ action: String, on query: Query,
        file: StaticString = #filePath, line: UInt = #line
    )
        async throws
    {
        try await Timing.measure(.chooses) {
            guard let node = await find(query) else {
                throw failure(
                    "Expected to hold \(query), and \(found(query))",
                    SourceLocation(file: file, line: line))
            }
            guard node.element.isEnabled else {
                throw failure(
                    "Cannot choose \"\(action)\" on \(query): the control is disabled",
                    SourceLocation(file: file, line: line))
            }
            let offered = node.element.actions
            guard offered.contains(action) else {
                throw failure(
                    "\(query) offers \(offered), not \"\(action)\"",
                    SourceLocation(file: file, line: line))
            }
            guard Backend.perform(action, on: node) else {
                throw failure(
                    "Choosing \"\(action)\" on \(query) did nothing",
                    SourceLocation(file: file, line: line))
            }
            await finishes(Act("choose", label: action))
        }
    }

    /// Types `text` on the keyboard, into the field being edited. On the Mac, SwiftUI drops a
    /// focus set in `onAppear`, so the app sets it one main-queue turn later.
    public func types(
        _ text: String,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.types) {
            notesTyped(text)
            try await editsField(Act("type"), types: true, SourceLocation(file: file, line: line)) {
                Backend.type(text, in: screen.window)
            }
        }
    }

    /// Scrolls the page in front by most of a screen, as a three-finger swipe does. With
    /// nothing to scroll it fails once the screen stays the same for a quarter second.
    public func scrolls(
        _ direction: ScrollDirection,
        file: StaticString = #filePath, line: UInt = #line
    )
        async throws
    {
        try await Timing.measure(.scrolls) {
            let end = ContinuousClock.now + wait.deadline
            var before: [Element]?
            var quietSince = ContinuousClock.now
            while true {
                let settled = await wait.settle(screen)
                let outcome = Backend.scroll(direction, nodes: settled.nodes, in: screen.window)
                if outcome == .scrolled { break }
                let now = ContinuousClock.now
                if settled.elements != before { (before, quietSince) = (settled.elements, now) }
                // A screen that stays the same for a quiet spell has nothing more loading.
                if now - quietSince >= Wait.quiet || now >= end {
                    throw failure(
                        outcome == .fits
                            ? "The page fits the screen, so nothing scrolls"
                            : "Nothing on screen scrolls",
                        SourceLocation(file: file, line: line))
                }
                try? await Task.sleep(for: Wait.pause)
            }
            await finishes(Act("scroll \(direction)"))
        }
    }

    /// Goes back a screen, as VoiceOver's two-finger scrub does, passing only once what is read
    /// on screen changes. With a menu open, it closes the menu without choosing (0003.8).
    public func goesBack(
        file: StaticString = #filePath, line: UInt = #line
    ) async throws {
        try await Timing.measure(.goesBack) {
            let before = await wait.settle(screen).elements
            let answered = await wait.until {
                Backend.goBack(from: AccessibilityTree.current(screen).nodes, in: screen.window)
            }
            // SwiftUI's Mac nodes answer cancel even with nothing to close, so going back
            // counts only once the settled screen changes.
            var changed = false
            if answered {
                changed = await wait.until {
                    AccessibilityTree.read(screen).elements != before
                }
            }
            guard changed else {
                throw failure("Nothing on screen went back", SourceLocation(file: file, line: line))
            }
            await finishes(Act("go back"))
        }
    }

    /// Runs `edit` once a field is being edited, then finishes `act`.
    func editsField(
        _ act: Act, types: Bool = false, _ location: SourceLocation,
        _ edit: @MainActor () -> Bool
    ) async throws {
        guard await wait.until(edit) else {
            throw failure("No field is being edited", location)
        }
        await finishes(act, types: types)
    }

    /// The one actionable element `query` finds, waiting for it.
    private func actionable(_ query: Query, _ location: SourceLocation) async throws -> Node {
        guard let node = await find(query) else {
            throw failure(
                "Nothing tappable has the label \(query): \(found(query))",
                location)
        }
        guard node.element.isActionable else {
            throw failure(
                "Nothing tappable has the label \(query): \(node.element) is not actionable",
                location)
        }
        guard node.element.isEnabled else {
            throw failure("Cannot tap \(query): the control is disabled", location)
        }
        return node
    }
}
