import Testing
import UITestingLibrary

@testable import TestHost

/// Requirement 0003: doing what a person does, through what VoiceOver offers.
extension UITestingLibraryTests {
    @MainActor
    @Suite struct Acting {
        @Test func test0003_1() async throws {
            let screen = try Screen.render { CounterScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.count))
            try await user.sees(.text("Count: 1"))
            try screen.close()
        }

        @Test func test0003_2() async throws {
            let screen = try Screen.render { NoteScreen() }
            let user = User(screen)
            try await user.chooses(Words.archive, on: .text(Words.note))
            try await user.sees(.text(Words.archived))
            try screen.close()
        }

        @Test func test0003_3() async throws {
            let screen = try Screen.render { FieldScreen() }
            let user = User(screen)
            try await user.types(Words.milk)
            try await user.sees(.text(Words.typedMilk))
            try screen.close()
        }

        @Test func test0003_4() async throws {
            let screen = try Screen.render { RowsScreen() }
            let user = User(screen)
            try await user.doesNotSee(.text(Words.row12))
            try await user.scrolls(.down)
            try await user.sees(.text(Words.row12))
            try screen.close()
        }

        @Test func test0003_5() async throws {
            let screen = try Screen.render { StackScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.details))
            try await user.sees(.text(Words.detailPage))
            try await user.goesBack()
            try await user.sees(.text("Front page"))
            try screen.close()
        }

        @Test func test0003_6() async throws {
            let screen = try Screen.render { DeleteScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.delete))
            #expect(await user.reads().map(\.spoken).contains(Words.deletesDraft))
            try await user.sees(.text(Words.deletesDraft))
            try await user.taps(.button("Delete draft"))
            try await user.sees(.text("Draft deleted"))
            try await user.taps(.button(Words.done))
            try await user.sees(.text(Words.deleted))
            try screen.close()
        }

        @Test func test0003_7() async throws {
            let screen = try Screen.render { MenuScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.add))
            try await user.sees(.button(Words.importing))
            let read = await user.reads().map(\.spoken)
            #expect(read == [Words.importing, Words.scan])
            try await user.taps(.button(Words.importing))
            try await user.sees(.text(Words.imported))
            try screen.close()

            let bar = try Screen.render { BarMenuScreen() }
            let barUser = User(bar)
            try await barUser.taps(.button(Words.add))
            try await barUser.sees(.button(Words.importing))
            #expect(await barUser.reads().map(\.spoken) == [Words.importing, Words.scan])
            try await barUser.taps(.button(Words.importing))
            try await barUser.sees(.text(Words.imported))
            try await barUser.taps(.button(Words.more))
            try await barUser.sees(.button(Words.export))
            #expect(await barUser.reads().map(\.spoken) == [Words.export, "Print"])
            try await barUser.taps(.button(Words.export))
            try await barUser.sees(.text(Words.exported))
            try bar.close()

            let redrawn = try Screen.render { RedrawnMenuScreen() }
            let redrawnUser = User(redrawn)
            try await redrawnUser.taps(.button(Words.options))
            try await redrawnUser.taps(.button("Simple"))
            try await redrawnUser.sees(.text("Simple row"))
            try await redrawnUser.taps(.button(Words.options))
            try await redrawnUser.taps(.button("Detailed"))
            try await redrawnUser.sees(.text("Detailed row"))
            try redrawn.close()
        }

        @Test func test0003_8() async throws {
            let screen = try Screen.render { MenuScreen() }
            let user = User(screen)
            try await user.taps(.button(Words.add))
            try await user.sees(.button(Words.importing))
            try await user.goesBack()
            try await user.doesNotSee(.button(Words.importing))
            try await user.sees(.button(Words.add))
            try screen.close()
        }
    }
}
