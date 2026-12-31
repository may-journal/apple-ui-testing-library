import SwiftUI

/// A required item enables saving only once the person enters it.
struct RequiredItemScreen: View {
    @State private var item = ""
    @State private var saved = false
    @FocusState private var editing: Bool

    var body: some View {
        VStack {
            TextField(Words.item, text: $item).focused($editing)
            Button(Words.save) { saved = true }.disabled(item.isEmpty)
            Text(saved ? Words.saved : Words.notSaved)
        }
        .onAppear { DispatchQueue.main.async { editing = true } }
    }
}

/// Plain text and a button that share one label.
struct SharedLabelScreen: View {
    @State private var saved = false

    var body: some View {
        VStack {
            Text(Words.save)
            Button(Words.save) { saved = true }
            if saved { Text(Words.saved) }
        }
    }
}

/// Two buttons with one label, told apart by identifier only.
struct TwinButtonsScreen: View {
    @State private var added = ""

    var body: some View {
        VStack {
            Button(Words.add) { added = "Top added" }.accessibilityIdentifier("add-top")
            Button(Words.add) { added = "Bottom added" }.accessibilityIdentifier("add-bottom")
            Text(added)
        }
    }
}

/// A button that counts its taps.
struct CounterScreen: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Button(Words.count) { count += 1 }
            Text("Count: \(count)")
        }
    }
}

/// A note offering two custom actions, as a hold would.
struct NoteScreen: View {
    @State private var archived = false

    var body: some View {
        VStack {
            Text(Words.note)
                .accessibilityAction(named: Words.archive) { archived = true }
                .accessibilityAction(named: "Pin") {}
            if archived { Text(Words.archived) }
        }
    }
}

/// A disabled button still advertises an accessibility action, but a person cannot run it.
struct DisabledNoteActionScreen: View {
    @State private var archived = false

    var body: some View {
        VStack {
            Button(Words.note) {}
                .accessibilityAction(named: Words.archive) { archived = true }
                .disabled(true)
            Text(archived ? Words.archived : "Not archived")
        }
    }
}

/// A field already being edited, echoing what is typed.
struct FieldScreen: View {
    @State private var item = ""
    @FocusState private var editing: Bool

    var body: some View {
        VStack {
            TextField(Words.item, text: $item).focused($editing)
            Text("Typed: \(item)")
        }
        // SwiftUI on the Mac drops a focus set as the field first appears, so the focus
        // waits one turn of the main queue.
        .onAppear { DispatchQueue.main.async { editing = true } }
    }
}

/// A front page with a link that pushes a detail page.
struct StackScreen: View {
    var body: some View {
        NavigationStack {
            VStack {
                Text("Front page")
                NavigationLink(Words.details) { Text(Words.detailPage) }
            }
        }
    }
}

/// A draft a person deletes through a confirmation dialog, then is told so in an alert.
struct DeleteScreen: View {
    @State private var confirms = false
    @State private var tells = false
    @State private var deleted = false

    var body: some View {
        VStack {
            Text(deleted ? Words.deleted : "Draft")
            Button(Words.delete) { confirms = true }
        }
        .confirmationDialog(Words.deletesDraft, isPresented: $confirms, titleVisibility: .visible) {
            Button("Delete draft", role: .destructive) { tells = true }
        }
        .alert("Draft deleted", isPresented: $tells) {
            Button(Words.done) { deleted = true }
        }
    }
}
