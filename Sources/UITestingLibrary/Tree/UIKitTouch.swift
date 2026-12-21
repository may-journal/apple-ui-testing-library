#if canImport(UIKit)
import ObjectiveC
import UIKit

/// One finger on the test's window on an iOS Simulator, which the window hit-tests and its
/// recognizers hear as a real finger. Its calls go by name, so a rename fails the gesture,
/// never passes it (ADR 0012).
@MainActor
struct Finger {
    private let window: UIWindow
    private let touch: UITouch
    private let calls: TouchCalls
    /// The gesture container under the finger inside its view, as a SwiftUI view holds one.
    /// Its recognizers hear the finger as the view's own do.
    private let container: NSObject?

    /// Puts a finger down at `point`, `time` seconds into its gesture, as the `tapCount`th tap
    /// in a row. Nil where no touch reaches the app in process, as on a Mac or a device.
    init?(at point: CGPoint, in window: UIWindow, tapCount: Int = 1, time: TimeInterval) {
        guard let calls = TouchCalls.shared else { return nil }
        self.window = window
        self.calls = calls
        touch = UITouch()
        touch.perform(NSSelectorFromString("setWindow:"), with: window)
        calls.setLocation(touch, point, reset: true)
        let event = calls.touchesEvent()
        let view = window.hitTest(point, with: event)
        touch.perform(NSSelectorFromString("setView:"), with: view)
        container = view.flatMap {
            calls.container(in: $0, at: $0.convert(point, from: window), event)
        }
        calls.setFlag(touch, "_setIsTapToClick:", false)
        calls.setFlag(touch, "_setIsFirstTouchForView:", true)
        calls.setCount(touch, "setTapCount:", tapCount)
        calls.setCount(touch, "_setPathIndex:", 1)
        calls.setCount(touch, "_setPathIdentity:", 2)
        calls.setTime(touch, Self.origin + time, "setInitialTouchTimestamp:")
        guard send(.began, at: point, time: time) else { return nil }
    }

    /// Moves the finger to `point`, `time` seconds after its gesture began; whether it was sent.
    func move(to point: CGPoint, time: TimeInterval) -> Bool {
        calls.setLocation(touch, point, reset: false)
        return send(.moved, at: point, time: time)
    }

    /// Holds the finger still where it is, `time` seconds after its gesture began, as a
    /// slow drag rests before it lets go.
    func rest(time: TimeInterval) -> Bool {
        send(.stationary, at: touch.location(in: window), time: time)
    }

    /// Lifts the finger at `point`, `time` seconds after its gesture began; whether it was sent.
    func lift(at point: CGPoint, time: TimeInterval) -> Bool {
        calls.setLocation(touch, point, reset: false)
        return send(.ended, at: point, time: time)
    }

    /// Stamps the touch with its phase, time and digitizer event, then sends it through the
    /// app, which hands it to the window. Whether the event under it could be made.
    private func send(_ phase: UITouch.Phase, at point: CGPoint, time: TimeInterval) -> Bool {
        let stamp = Self.origin + time
        calls.setCount(touch, "setPhase:", phase.rawValue)
        calls.setTime(touch, stamp)
        guard let hid = calls.handEvent(at: point, phase: phase, time: stamp),
            let event = calls.touchesEvent()
        else { return false }
        touch.perform(NSSelectorFromString("_setHidEvent:"), with: hid)
        event.perform(NSSelectorFromString("_clearTouches"))
        event.perform(NSSelectorFromString("_setHIDEvent:"), with: hid)
        calls.addTouch(touch, to: event)
        if phase == .began, let container {
            event.perform(
                NSSelectorFromString("_addGestureRecognizersFromContainer:toTouch:"),
                with: container, with: touch)
        }
        UIApplication.shared.sendEvent(event)
        return true
    }

    /// The uptime a gesture's times count from. Each gesture starts after the last one
    /// ended, so the times a recognizer reads only ever grow.
    private static var origin: TimeInterval = 0

    /// Starts a gesture's clock now, or just after the last gesture's end, whichever is later.
    /// `length` is how many seconds of touch time the gesture spans.
    static func startGesture(lasting length: TimeInterval) {
        origin = max(ProcessInfo.processInfo.systemUptime, origin + lastLength + 0.01)
        lastLength = length
    }

    private static var lastLength: TimeInterval = 0
}
#endif
