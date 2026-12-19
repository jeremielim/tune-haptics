import SwiftUI

struct NotesView: View {
    @State private var savedCount = 0

    var body: some View {
        VStack {
            Text("Notes saved: \(savedCount)")
            Button("Save note") { savedCount += 1 }
        }
        .sensoryFeedback(.success, trigger: savedCount)
    }
}
