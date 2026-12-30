import SwiftUI

/// An Add menu holding Import and Scan, and a line saying which ran.
struct MenuScreen: View {
    @State private var chosen = Words.nothingChosen

    var body: some View {
        VStack {
            Menu(Words.add) {
                Button(Words.importing) { chosen = Words.imported }
                Button(Words.scan) { chosen = "Scanned" }
            }
            Text(chosen)
        }
    }
}

/// A navigation stack with an Add menu in its content, a More menu in its bar, and a
/// line saying which item ran.
struct BarMenuScreen: View {
    @State private var chosen = Words.nothingChosen

    var body: some View {
        NavigationStack {
            VStack {
                Menu(Words.add) {
                    Button(Words.importing) { chosen = Words.imported }
                    Button(Words.scan) { chosen = "Scanned" }
                }
                Text(chosen)
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu(Words.more) {
                        Button(Words.export) { chosen = Words.exported }
                        Button("Print") { chosen = "Printed" }
                    }
                }
            }
        }
    }
}

/// A "…" Options menu choosing Detailed or Simple, under a line drawn in that choice, so
/// each choice redraws the view.
struct RedrawnMenuScreen: View {
    @State private var simple = false

    var body: some View {
        VStack {
            Text(simple ? "Simple row" : "Detailed row")
            Menu {
                Button("Detailed") { simple = false }
                Button("Simple") { simple = true }
            } label: {
                Image(systemName: "ellipsis")
            }
            .accessibilityLabel(Words.options)
        }
    }
}

/// A form that scrolls under a bar with a Refresh button.
struct BarFormScreen: View {
    var body: some View {
        NavigationStack {
            Form { Text("Page") }
                .toolbar { Button("Refresh") {} }
        }
    }
}
