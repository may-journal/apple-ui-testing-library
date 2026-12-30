import CoreGraphics
import Testing
import UIKit
import UITestingLibrary

@testable import TestHost

/// Requirement 0012 on iOS: a drag after the app's window took another size, which only an
/// iOS app on a Mac does.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct Resizing {
        @Test func test0012_3() async throws {
            let screen = try Screen.render { DragByScreen() }
            try await dragsInNarrowerWindow(User(screen))
            try screen.close()
        }

        @Test func test0012_4() async throws {
            weak var page: UIViewController?
            do {
                let toolbar = try Screen.render { BarFormScreen() }
                try await User(toolbar).sees(.button("Refresh"))
                page = try scene().keyWindow?.rootViewController
                try #require(page != nil)
                try toolbar.close()
            }

            let screen = try Screen.render { DragByScreen() }
            // The bar's hover area outlives the page, so the page has to be gone first.
            try await waits("The closed page stays") { page == nil }
            try await dragsInNarrowerWindow(User(screen))
            try screen.close()
        }

        /// Drags the card in a window 200 points narrower, then gives the window its size back.
        private func dragsInNarrowerWindow(_ user: User) async throws {
            let scene = try scene()
            let limits = try #require(scene.sizeRestrictions)
            let (least, most) = (limits.minimumSize, limits.maximumSize)
            defer { (limits.minimumSize, limits.maximumSize) = (least, most) }
            let own = scene.coordinateSpace.bounds.size
            do {
                try await resizes(scene, to: CGSize(width: own.width - 200, height: own.height))
                try await user.drags(
                    .text(Words.card), by: CGVector(dx: 120, dy: 40), speed: .slow)
                try await user.sees(.text("Dragged 120, 40"))
            } catch {
                try? await resizes(scene, to: own)
                throw error
            }
            try await resizes(scene, to: own)
        }

        /// The scene the app draws its one window in.
        private func scene() throws -> UIWindowScene {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            return try #require(scenes.first)
        }

        /// Holds the window at `size` until it is that wide, give or take what the Mac rounds off.
        private func resizes(_ scene: UIWindowScene, to size: CGSize) async throws {
            scene.sizeRestrictions?.minimumSize = size
            scene.sizeRestrictions?.maximumSize = size
            try await waits("The window kept its size") {
                abs(scene.coordinateSpace.bounds.width - size.width) < 4
            }
        }

        /// Looks again until `isMet`, and fails with `message` after five seconds.
        private func waits(_ message: Comment, until isMet: () -> Bool) async throws {
            let deadline = ContinuousClock.now + .seconds(5)
            while !isMet() {
                try #require(ContinuousClock.now < deadline, message)
                try await Task.sleep(for: .milliseconds(10))
            }
        }
    }
}
