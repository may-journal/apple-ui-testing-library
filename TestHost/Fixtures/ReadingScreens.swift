import SwiftUI

/// A heading, a line, and a button, in reading order.
struct GroceriesScreen: View {
    var body: some View {
        VStack {
            Text(Words.groceries).accessibilityAddTraits(.isHeader)
            Text(Words.milk)
            Button(Words.add) {}
        }
    }
}

/// A base with a button that covers it with a sheet.
struct SheetScreen: View {
    @State private var showsDetails = false

    var body: some View {
        VStack {
            Text("Base")
            Button("Show details") { showsDetails = true }
        }
        .sheet(isPresented: $showsDetails) {
            Text(Words.details)
        }
    }
}

/// Two tabs, one of which VoiceOver calls selected.
struct TabsScreen: View {
    var body: some View {
        HStack {
            Text("Day")
            Text(Words.week).accessibilityAddTraits(.isSelected)
        }
    }
}

/// Numbered rows in a scroll view, by default far more than fit on a screen.
struct RowsScreen: View {
    var count = 40

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(1...count, id: \.self) { number in
                    Text("Row \(number)").frame(height: 80)
                }
            }
        }
    }
}

/// A scroll view that stays empty until its delay passes, then fills with 40 rows.
struct LateRowsScreen: View {
    let delay: Duration
    @State private var count = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { number in
                    Text("Row \(number + 1)").frame(height: 80)
                }
            }
        }
        .task {
            try? await Task.sleep(for: delay)
            count = 40
        }
    }
}
