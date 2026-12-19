import SwiftUI

struct DraftView: View {
    @State private var text = ""
    @State private var savedCount = 0

    var body: some View {
        VStack {
            TextEditor(text: $text)
            Button("Save draft") { savedCount += 1 }
            if savedCount > 0 { Label("Draft saved", systemImage: "checkmark") }
        }
        .padding()
        .sensoryFeedback(.impact(weight: .medium), trigger: savedCount)
    }
}
