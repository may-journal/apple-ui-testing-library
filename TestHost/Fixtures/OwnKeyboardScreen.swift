#if canImport(UIKit)
import SwiftUI

/// A page that shows the UIKit field a test gives it, with whatever keyboard that has.
struct OwnKeyboardScreen: UIViewRepresentable {
    let field: UITextField

    func makeUIView(context: Context) -> UITextField { field }

    func updateUIView(_ field: UITextField, context: Context) {}
}
#endif
