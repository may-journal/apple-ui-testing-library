import SwiftUI

/// A red button away from the middle, on a page the color of the look.
struct RedButtonScreen: View {
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading) {
            Button {
                saved = true
            } label: {
                Text(Words.save).frame(width: 120, height: 60).background(
                    Color(red: 1, green: 0, blue: 0))
            }
            .buttonStyle(.plain)
            .padding(.leading, 40)
            .padding(.top, 120)
            Text(saved ? Words.saved : Words.notSaved).padding()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color(white: 1))
    }
}

/// A page that turns red once it has loaded, having changed shade all the while.
struct SettlingScreen: View {
    @State private var step = 0
    private let last = 12

    var body: some View {
        Text(step == last ? Words.loaded : Words.loading)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: step == last ? 1 : Double(step) / 20, green: 0, blue: 0))
            .task {
                while step < last {
                    try? await Task.sleep(for: .milliseconds(100))
                    step += 1
                }
            }
    }
}

/// A page that changes shade for as long as it is open.
struct RestlessScreen: View {
    @State private var step = 0

    var body: some View {
        Text(Words.loading)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(white: step.isMultiple(of: 2) ? 0.2 : 0.8))
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(100))
                    step += 1
                }
            }
    }
}

/// A setting a test's own step turns on, as an app stops its animations.
@MainActor @Observable
final class Paint {
    var isRed = false
}

/// A page that is red once `paint` says so.
struct PaintedScreen: View {
    let paint: Paint

    var body: some View {
        Text(Words.card)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(paint.isRed ? Color(red: 1, green: 0, blue: 0) : Color(white: 1))
    }
}

/// A page whose shade changes by one level at a time until it has loaded.
struct FadingScreen: View {
    @State private var step = 0
    private let last = 50

    var body: some View {
        Text(step == last ? Words.loaded : Words.loading)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(white: 0.4 + Double(step) / 255))
            .task {
                while step < last {
                    try? await Task.sleep(for: .milliseconds(50))
                    step += 1
                }
            }
    }
}

/// A list a person adds words to, which shows each back as a row they can tap.
struct EchoScreen: View {
    @State private var item = ""
    @State private var items: [String] = []
    @FocusState private var editing: Bool

    var body: some View {
        VStack {
            TextField(Words.item, text: $item).focused($editing)
            Button(Words.add) {
                items.append(item)
                item = ""
            }
            ForEach(items, id: \.self) { item in
                Button(item) {}
                Text("Added \(item) today")
            }
        }
        .onAppear { DispatchQueue.main.async { editing = true } }
    }
}

/// A field that starts being edited well after its page first shows.
struct LateFieldScreen: View {
    @State private var item = ""
    @FocusState private var editing: Bool

    var body: some View {
        TextField(Words.item, text: $item).focused($editing).task {
            try? await Task.sleep(for: .milliseconds(500))
            editing = true
        }
    }
}

/// A page that opens a sheet or an alert, each of which follows the look.
struct PanelsScreen: View {
    @State private var showsSheet = false
    @State private var showsAlert = false

    var body: some View {
        VStack {
            Button(Words.details) { showsSheet = true }
            Button(Words.delete) { showsAlert = true }
        }
        .sheet(isPresented: $showsSheet) { AppearanceScreen().padding(80) }
        .alert(Words.deletesDraft, isPresented: $showsAlert) { Button(Words.done) {} }
    }
}

/// A list too short for its rows, with a line under it.
struct ShortListScreen: View {
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(1...6, id: \.self) { number in
                        Text("Row \(number)").frame(height: 60)
                    }
                }
            }
            .frame(height: 180)
            Text(Words.details)
            Spacer()
        }
    }
}

/// The room a page has, in points, with the look it has.
struct RoomScreen: View {
    var body: some View {
        GeometryReader { room in
            Text("\(Int(room.size.width)) by \(Int(room.size.height))")
        }
        .ignoresSafeArea()
        .overlay { AppearanceScreen() }
    }
}

/// A page with one button, named by the case that shows it.
struct CaseScreen: View {
    let label: String

    var body: some View { Button(label) {} }
}
