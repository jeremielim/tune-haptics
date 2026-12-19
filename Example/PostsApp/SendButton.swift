import SwiftUI

/// Send, with three dots that land one by one after it.
struct SendButton: View {
    /// How many of the three dots are down.
    @State private var landed = 0
    @State private var sendTask: Task<Void, Never>?

    var body: some View {
        HStack(spacing: 8) {
            Button("Send", systemImage: "paperplane", action: send)
                .buttonStyle(.bordered)
                .tint(.primary)
            SendDots(landed: landed)
        }
        .onDisappear { sendTask?.cancel() }
    }

    /// Each dot lands with a tick. Then the "sent" pattern plays.
    private func send() {
        sendTask?.cancel()
        landed = 0
        sendTask = Task {
            for dot in 1...3 {
                try? await Task.sleep(for: .seconds(Haptic.landGap))
                guard !Task.isCancelled else { return }
                withAnimation(.snappy(duration: 0.15)) { landed = dot }
                Haptic.dotLands()
            }
            try? await Task.sleep(for: .seconds(Haptic.landGap))
            guard !Task.isCancelled else { return }
            Haptic.sent()
        }
    }
}
