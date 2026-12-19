import SwiftUI

struct NotesScreen: View {
    @State private var saved = 0

    var body: some View {
        VStack {
            if saved > 0 { Label("Saved", systemImage: "checkmark") }
            Button("Save note") { saved += 1 }
        }
        .sensoryFeedback(.success, trigger: saved)
    }
}

struct EditorScreen: View {
    @State private var text = ""
    @State private var saved = 0

    var body: some View {
        VStack {
            TextEditor(text: $text)
            if saved > 0 { Label("Saved", systemImage: "checkmark") }
            Button("Save document") { saved += 1 }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: saved)
    }
}
