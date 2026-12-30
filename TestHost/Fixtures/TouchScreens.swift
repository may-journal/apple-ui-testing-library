#if canImport(UIKit)
import SwiftUI
import UIKit

/// A UIKit card that a pan recognizer hears. Lines below name its states, the finger's move,
/// and whether the finger was still or moving fast when it let go.
struct PanScreen: View {
    @State private var report = PanReport()

    var body: some View {
        VStack(spacing: 40) {
            PanCard(report: $report)
                .frame(width: 200, height: 200)
            Text("States: \(report.states.joined(separator: ", "))")
            Text("Moved \(report.distance)")
            Text(report.release)
        }
    }
}

/// What the pan recognizer heard.
struct PanReport {
    var states: [String] = []
    var distance = "0, 0"
    var release = "Not let go"
}

/// A view labeled Card whose pan recognizer reports to `report`.
private struct PanCard: UIViewRepresentable {
    @Binding var report: PanReport

    func makeUIView(context: Context) -> UIView {
        let card = UIView()
        card.backgroundColor = .systemBlue
        card.isAccessibilityElement = true
        card.accessibilityLabel = Words.card
        let pan = UIPanGestureRecognizer(
            target: context.coordinator, action: #selector(Coordinator.panned(_:)))
        pan.delegate = context.coordinator
        card.addGestureRecognizer(pan)
        return card
    }

    func updateUIView(_ card: UIView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(report: $report) }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        private let report: Binding<PanReport>
        /// Where the finger went down. The recognizer begins only once the finger passes its
        /// threshold, so its own translation leaves out the first few points.
        private var start = CGPoint.zero

        private static let names: [UIGestureRecognizer.State: String] = [
            .began: "began", .changed: "changed", .ended: "ended", .cancelled: "cancelled",
            .failed: "failed",
        ]

        init(report: Binding<PanReport>) { self.report = report }

        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch
        ) -> Bool {
            start = touch.location(in: nil)
            return true
        }

        @objc func panned(_ pan: UIPanGestureRecognizer) {
            let name = Self.names[pan.state] ?? "possible"
            if report.wrappedValue.states.last != name { report.wrappedValue.states.append(name) }
            let now = pan.location(in: nil)
            let moved = CGPoint(x: now.x - start.x, y: now.y - start.y)
            report.wrappedValue.distance =
                "\(Int(moved.x.rounded())), \(Int(moved.y.rounded()))"
            guard pan.state == .ended else { return }
            let speed = pan.velocity(in: pan.view)
            report.wrappedValue.release =
                hypot(speed.x, speed.y) > 1000 ? "Let go moving fast" : "Let go still"
        }
    }
}
#endif
