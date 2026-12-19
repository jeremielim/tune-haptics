import CoreHaptics
import SwiftUI

@MainActor
final class PurchaseBuzz {
    private let engine = try! CHHapticEngine()

    /// Plays when a purchase is complete.
    func play() {
        let buzz = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
            ],
            relativeTime: 0,
            duration: 1.2
        )
        try? engine.start()
        let player = try? engine.makePlayer(with: CHHapticPattern(events: [buzz], parameters: []))
        try? player?.start(atTime: 0)
    }
}

struct StoreScreen: View {
    @State private var purchased = false
    private let buzz = PurchaseBuzz()

    var body: some View {
        VStack {
            if purchased { Label("Thanks for your purchase", systemImage: "bag.fill") }
            Button("Buy") {
                purchased = true
                buzz.play()
            }
        }
    }
}
