import SwiftUI

/// A page counting the taps on the Next button in its bar.
struct BarButtonScreen: View {
    @State private var count = 0

    var body: some View {
        NavigationStack {
            Text("Count: \(count)")
                .toolbar { ToolbarItem { Button(Words.next) { count += 1 } } }
        }
    }
}

/// A page naming the part picked in its bar's segmented picker.
struct BarPickerScreen: View {
    @State private var picked = Words.week

    var body: some View {
        NavigationStack {
            Text("Showing \(picked)")
                .toolbar {
                    ToolbarItem {
                        Picker("Span", selection: $picked) {
                            Text(Words.week).tag(Words.week)
                            Text(Words.month).tag(Words.month)
                        }
                        .pickerStyle(.segmented)
                    }
                }
        }
    }
}

/// A page with more bar buttons than a phone's width holds, and a line saying which ran.
struct FullBarScreen: View {
    static let places = (1...8).map { "Long place \($0)" }
    @State private var chosen = Words.nothingChosen

    var body: some View {
        NavigationStack {
            Text(chosen)
                .toolbar {
                    ForEach(Self.places, id: \.self) { place in
                        ToolbarItem { Button(place) { chosen = "Ran \(place)" } }
                    }
                }
        }
    }
}

/// A bar's More menu whose Filter opens a menu of its own, and a line saying what it chose.
struct SubmenuScreen: View {
    @State private var chosen = Words.nothingChosen

    var body: some View {
        NavigationStack {
            Text(chosen)
                .toolbar {
                    ToolbarItem {
                        Menu(Words.more) {
                            Button(Words.export) { chosen = Words.exported }
                            Menu(Words.filter) {
                                Button(Words.starred) { chosen = "Only starred" }
                                Button("Unread") { chosen = "Only unread" }
                            }
                        }
                    }
                }
        }
    }
}

/// A stack whose front page opens a detail page, each with buttons in its bars.
struct BarStackScreen: View {
    var body: some View {
        NavigationStack {
            NavigationLink(Words.details) {
                Text(Words.detailPage)
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) { Button(Words.save) {} }
                        #if os(iOS)
                        ToolbarItem(placement: .bottomBar) { Button(Words.share) {} }
                        #endif
                    }
            }
            .toolbar { ToolbarItem { Button(Words.add) {} } }
        }
    }
}
