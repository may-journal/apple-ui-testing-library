import SwiftUI

/// A red page that runs under its bar, with a sidebar. Its bar opens a sheet, and the page and the
/// sheet each say whether they draw as a front window does.
struct FrontWindowScreen: View {
    @State private var showsSheet = false

    var body: some View {
        NavigationSplitView {
            List { Text(Words.groceries) }
        } detail: {
            Color(red: 1, green: 0, blue: 0)
                .ignoresSafeArea()
                .overlay { PlaceLine() }
                .toolbar {
                    ToolbarItem { Button(Words.details) { showsSheet = true } }
                    ToolbarItem(placement: .primaryAction) {
                        Button(Words.share, systemImage: "square.and.arrow.up") {}
                    }
                }
        }
        #if os(macOS)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        #endif
        .sheet(isPresented: $showsSheet) {
            VStack {
                PlaceLine()
                Button(Words.done) { showsSheet = false }.buttonStyle(.borderedProminent)
            }
            .padding(60)
        }
    }
}

/// Whether what holds it draws as a front window does.
private struct PlaceLine: View {
    @Environment(\.appearsActive) private var isActive

    var body: some View { Text(isActive ? Words.inFront : "At the back") }
}
