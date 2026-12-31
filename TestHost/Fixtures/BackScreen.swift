#if canImport(UIKit)
import SwiftUI

/// How often a person went back, over a Back like the system's own.
struct BackScreen: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Text("Went back: \(count)")
            SystemBack { count += 1 }.frame(width: 60, height: 44)
        }
    }
}

/// A Back that says what it is by a trait UIKit keeps private, as the system's own does on some
/// devices.
private struct SystemBack: UIViewRepresentable {
    /// Hears each press of the Back.
    let hears: () -> Void

    func makeUIView(context: Context) -> UIView { BackView(hears: hears) }

    func updateUIView(_ view: UIView, context: Context) {}

    private final class BackView: UIView {
        private let hears: () -> Void

        init(hears: @escaping () -> Void) {
            self.hears = hears
            super.init(frame: .zero)
            isAccessibilityElement = true
            accessibilityLabel = Words.back
            accessibilityTraits = UIAccessibilityTraits(rawValue: 1 << 27)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("Made in code") }

        override func accessibilityActivate() -> Bool {
            hears()
            return true
        }
    }
}
#endif
