import CoreHaptics
import SwiftUI

/// Sends a chat message. The haptic plays when the message is in the thread.
struct SendButton: View {
    let send: () async -> Bool
    @State private var isSent = false

    var body: some View {
        Button(isSent ? "Sent" : "Send") {
            Task {
                isSent = await send()
                if isSent { HapticPlayer.shared.play("MessageSent") }
            }
        }
    }
}

@MainActor
final class HapticPlayer {
    static let shared = HapticPlayer()
    private var engine: CHHapticEngine?

    func play(_ name: String) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              UserDefaults.standard.object(forKey: "customHapticsEnabled") as? Bool ?? true,
              let url = Bundle.main.url(forResource: name, withExtension: "ahap") else { return }
        if engine == nil { engine = try? CHHapticEngine() }
        try? engine?.start()
        try? engine?.playPattern(from: url)
    }
}
