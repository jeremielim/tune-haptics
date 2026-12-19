import TuneHaptics
import SwiftUI

/// The developer's own app. It uses the TuneHaptics Swift package: `.tuneHaptics` says what
/// to tune, and shows the tuner in Debug builds.
@main
struct PostsApp: App {
    var body: some Scene {
        WindowGroup {
            FeedView()
                .tuneHaptics(
                    ahap: ["like", "sent"],
                    system: ["bookmark": .selection, "dotLands": .impact(.light, intensity: 0.5)],
                    numbers: [
                        TunerNumber("landGap", 0.1, in: 0.02...0.4, title: "Time between ticks", unit: "s",
                                    under: "dotLands", order: ["dotLands", "dotLands", "dotLands", "sent"]),
                    ]
                ) { TuneHapticsButtons(name: $0) }
        }
    }
}
