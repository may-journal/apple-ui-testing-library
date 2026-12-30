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
