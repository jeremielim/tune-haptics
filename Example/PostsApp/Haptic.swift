import TuneHaptics
import UIKit

/// The app's haptics, in one place. Each one asks the tuner first. In a Debug build the
/// tuner plays its newest values. In a Release build the tuner says no, and the app's own
/// code plays.
@MainActor
enum Haptic {
    /// A custom pattern, in `like.ahap`.
    static func like() {
        if TuneHaptics.play("like") { return }
        HapticPlayer.shared.play("like")
    }

    /// A custom pattern, in `sent.ahap`.
    static func sent() {
        if TuneHaptics.play("sent") { return }
        HapticPlayer.shared.play("sent")
    }

    /// A system haptic from UIKit: one tick for each dot that lands.
    static func dotLands() {
        if TuneHaptics.playSystem("dotLands") { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)
    }

    /// A number: the time between two dots, in seconds.
    static var landGap: Double {
        TuneHaptics.number("landGap", 0.1)
    }
}
