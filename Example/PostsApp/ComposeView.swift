import TuneHaptics
import SwiftUI

/// A sheet in the developer's app. A sheet hides the tuner under it, so the sheet's content
/// has `.tuneHaptics()` too.
struct ComposeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        NavigationStack {
            TextField("What is new?", text: $text, axis: .vertical)
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .top)
                .navigationTitle("New post")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Post") {
                            Haptic.sent()
                            dismiss()
                        }
                    }
                }
        }
        .tuneHaptics() // a sheet hides the root view's tuner, so the sheet shows it too
    }
}

#Preview {
    ComposeView()
}
