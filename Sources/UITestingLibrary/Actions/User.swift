/// A person using the app. Every look and act goes through a `User`, waits up to its
/// deadline, and fails with what VoiceOver reads (ADR 0003).
@MainActor
public struct User {
    /// The screen this user looks at and acts on.
    public let screen: Screen
    /// How long each look or act may take.
    public let wait: Wait

    /// A user of `screen` whose every look and act polls up to `deadline`:
    ///
    /// ```swift
    /// let user = User(screen, deadline: .seconds(3))
    /// try await user.sees(.text("Loaded"))
    /// try await user.doesNotSee(.text("Loading"))
    /// ```
    public init(_ screen: Screen, deadline: Duration = .seconds(5)) {
        self.screen = screen
        wait = Wait(deadline: deadline)
    }

    /// Reads the screen once it settles: every element on screen, in VoiceOver's order.
    ///
    /// ```swift
    /// #expect(await user.reads().map(\.spoken).contains("Milk"))
    /// ```
    public func reads() async -> [Element] {
        await Timing.measure(.reads) { await wait.settle(screen).onScreen }
    }

    /// A failure carrying `message` and what VoiceOver reads now.
    func failure(_ message: String, _ location: SourceLocation) -> Failure {
        Failure(
            message, report: ScreenReport(AccessibilityTree.read(screen)),
            location: location)
    }

    /// Polls until `query` finds exactly one element on screen; the node, or nil at the deadline.
    func find(_ query: Query) async -> Node? {
        var match = Match.none
        _ = await wait.until {
            match = Match(query, in: AccessibilityTree.current(screen))
            return match.node != nil
        }
        return match.node
    }

    /// Notes `act` for a capture run, then waits for the screen to settle. An act that `types`
    /// also notes what its field then holds, so no file shows it.
    func finishes(_ act: Act, types: Bool = false) async {
        let isCapturing = CaptureRun.current != nil
        if isCapturing { screen.story.acts.append(act) }
        _ = await wait.settle(screen)
        if isCapturing, types, let text = Backend.editedText(in: screen.window) {
            TypedWords.note(text)
        }
    }

    /// Notes `text` a test is about to type, for a capture run.
    func notesTyped(_ text: String) {
        if CaptureRun.current != nil { TypedWords.note(text) }
    }
}
