#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

extension CaptureScript {
    /// What the app was showing as the script took a picture.
    @MainActor
    struct Shot {
        /// Whether a field was being edited.
        var isEditing = false
        var hidesCursor = false
        /// Whether the front panel, such as an alert, draws dark.
        var isDark = false
        #if canImport(UIKit)
        var keyboard: UIView?
        var keyboardBar: UIView?
        var hidesStatusBar = false

        static func current() -> Shot {
            var shot = Shot()
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            shot.hidesStatusBar = scenes.first?.statusBarManager?.isStatusBarHidden == true
            let windows = scenes.flatMap(\.windows).filter { !$0.isHidden }
            var page = windows.lazy.compactMap(\.rootViewController?.presentedViewController).first
            page = page ?? windows.last?.rootViewController
            shot.isDark = page?.traitCollection.userInterfaceStyle == .dark
            guard let field = windows.lazy.compactMap(field(in:)).first else { return shot }
            shot.isEditing = true
            shot.hidesCursor = field.tintColor.cgColor.alpha == 0
            shot.keyboard = field.inputView
            shot.keyboardBar = field.inputAccessoryView
            return shot
        }

        private static func field(in view: UIView) -> UITextField? {
            if let field = view as? UITextField, field.isFirstResponder { return field }
            return view.subviews.lazy.compactMap(field(in:)).first
        }
        #else
        static func current(_ window: NSWindow?) -> Shot {
            var shot = Shot()
            let front = window?.attachedSheet ?? window
            shot.isDark =
                front?.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            guard let editor = front?.firstResponder as? NSTextView else { return shot }
            shot.isEditing = true
            shot.hidesCursor = editor.insertionPointColor.alphaComponent == 0
            return shot
        }
        #endif
    }
}
