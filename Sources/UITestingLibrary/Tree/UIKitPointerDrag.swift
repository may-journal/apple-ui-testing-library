#if canImport(UIKit)
import UIKit

/// Drags an element by a distance as a Mac's mouse or a Simulator's finger does. Each press,
/// move and release is made in process (ADR 0011, 0012).
extension Backend {
    /// Presses the middle of the element, moves by `offset` at `speed` and lets go. A slow
    /// drag ends on a still move, and a flick lets go mid-move.
    static func drag(
        _ node: Node, by offset: CGVector, _ speed: DragSpeed, in window: HostWindow
    ) async -> MoveOutcome {
        guard let mac = MacWindow.current else {
            return await touchDrag(node, by: offset, speed, in: window.window)
        }
        let frame = node.element.frame
        func point(_ progress: CGFloat) -> CGPoint {
            mac.point(
                for: frame.offsetBy(dx: offset.dx * progress, dy: offset.dy * progress),
                in: window.window)
        }
        guard mac.press(.leftDown, at: point(0)) else { return .unheard }
        await Task.yield()
        var heard = true
        for move in speed.moves {
            heard = mac.press(.dragged, at: point(move.progress)) && heard
            await Task.yield()
        }
        heard = mac.press(.leftUp, at: point(1)) && heard
        await Task.yield()
        return heard ? .moved : .unheard
    }

    /// Puts a finger on the element's middle, moves it by `offset` at `speed`, and lifts it.
    /// Each move carries its time, so a recognizer reads the speed without a wait.
    private static func touchDrag(
        _ node: Node, by offset: CGVector, _ speed: DragSpeed, in window: UIWindow
    ) async -> MoveOutcome {
        let frame = node.element.frame
        func point(_ progress: CGFloat) -> CGPoint {
            window.convert(
                CGPoint(x: frame.midX + offset.dx * progress, y: frame.midY + offset.dy * progress),
                from: nil)
        }
        let moves = speed.moves
        let end = moves.last?.time ?? 0
        Finger.startGesture(lasting: end)
        guard TouchCalls.shared != nil else { return .noPointer }
        guard window.hitTest(point(0), with: nil) != nil,
            let finger = Finger(at: point(0), in: window, time: 0)
        else { return .unheard }
        await Task.yield()
        var (reached, heard): (CGFloat, Bool) = (0, true)
        for move in moves {
            let sent =
                move.progress == reached
                ? finger.rest(time: move.time)
                : finger.move(to: point(move.progress), time: move.time)
            (reached, heard) = (move.progress, sent && heard)
            await Task.yield()
        }
        heard = finger.lift(at: point(1), time: end) && heard
        await Task.yield()
        return heard ? .moved : .unheard
    }

    /// Whether a swipe the list could not open must fail rather than flick. UIKit's swipe
    /// controller opens any list row it finds, so a swipe it cannot open always flicks.
    static func refusesSwipe(_ node: Node, in window: HostWindow) -> Bool {
        false
    }
}

extension MacWindow {
    /// Hands a press, move or release at `point` straight to the scene's input view, as a
    /// key window does. The window is never key, so it would keep a lone press for itself.
    func press(_ type: Mouse, at point: CGPoint) -> Bool {
        guard let view = trackingArea?.value(forKey: "owner") as? NSObject,
            let event = mouse(type, at: point, clicks: 1)
        else { return false }
        let selector =
            switch type {
            case .leftDown: "mouseDown:"
            case .dragged: "mouseDragged:"
            default: "mouseUp:"
            }
        view.perform(NSSelectorFromString(selector), with: event)
        return true
    }
}

#endif
