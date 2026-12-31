#if canImport(UIKit)
import UIKit

/// The items a menu's placeholders stand for, such as a full bar's More on a Mac, which reads
/// "Loading…" until something asks. UIKit names these parts only at run time, so a placeholder
/// that answers none of them stays as it is.
@MainActor
final class LateItems {
    static let shared = LateItems()
    /// The placeholders asked while the menu is open.
    private var asked: Set<UIDeferredMenuElement> = []
    /// The items that came for each.
    private var came: [UIDeferredMenuElement: [UIMenuElement]] = [:]

    private typealias Answer = @convention(block) ([UIMenuElement]) -> Void
    private typealias Maker = @convention(block) (@escaping Answer) -> Void

    /// The items `placeholder` stands for, asking for them once; nil until they come.
    func items(of placeholder: UIDeferredMenuElement) -> [UIMenuElement]? {
        if value("fulfilled", of: placeholder) as? Bool == true {
            return value("fulfilledElements", of: placeholder) as? [UIMenuElement]
        }
        guard asked.insert(placeholder).inserted else { return came[placeholder] }
        guard let wrapper = value("elementProvider", of: placeholder) as? NSObject,
            let maker = value("_providerBlock", of: wrapper) as AnyObject?
        else { return nil }
        let asks = unsafeBitCast(maker, to: Maker.self)
        asks { [weak self] items in
            // A menu closed before its items came forgot the placeholder.
            guard let self, asked.contains(placeholder) else { return }
            came[placeholder] = items
        }
        return came[placeholder]
    }

    /// Forgets every answer, since a menu asks again each time it opens.
    func forget() { (asked, came) = ([], [:]) }

    private func value(_ key: String, of object: NSObject) -> Any? {
        guard object.responds(to: NSSelectorFromString(key)) else { return nil }
        return object.value(forKey: key)
    }
}
#endif
