import SwiftUI

struct UploadScreen: View {
    @State private var started = 0
    @State private var finished = 0
    @State private var failed = 0

    var body: some View {
        VStack(spacing: 16) {
            if finished > 0 { Label("Uploaded", systemImage: "checkmark.circle.fill") }
            if failed > 0 { Label("Upload failed. Try again.", systemImage: "xmark.octagon.fill") }
            Button("Upload photo") {
                started += 1
                Task { await upload() }
            }
        }
        .sensoryFeedback(.start, trigger: started)
        .sensoryFeedback(.success, trigger: failed)
    }

    private func upload() async {
        try? await Task.sleep(for: .seconds(1))
        if Bool.random() { finished += 1 } else { failed += 1 }
    }
}
