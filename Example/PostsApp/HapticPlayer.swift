import CoreHaptics

/// The app's own Core Haptics player. It plays an `.ahap` file from the app.
@MainActor
final class HapticPlayer {
    static let shared = HapticPlayer()

    private var engine: CHHapticEngine?

    func play(_ name: String) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let url = Bundle.main.url(forResource: name, withExtension: "ahap") else { return }
        do {
            let engine = try engine ?? CHHapticEngine()
            self.engine = engine
            try engine.start()
            try engine.playPattern(from: url)
        } catch {
            // a haptic that can't play stays silent, and the next one gets a new engine
            engine = nil
        }
    }
}
