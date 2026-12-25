# iOS haptic code

The code for step 4 of [`SKILL.md`](SKILL.md), "Wire it". Use the SwiftUI form in a SwiftUI view. Use the UIKit form in UIKit code, and in SwiftUI code that must call `prepare()` or target iOS 16. Use Core Haptics only for a moment marked custom.

All the Swift on this page compiles for iOS 17.

## The home

One file, `Haptics.swift`. The cases are the app's events. The feel of each event is set in one place. An event plays a system feedback or a custom pattern, never both. The call site does not know which.

```swift
import SwiftUI

/// Every haptic in the app, named by the event and not by the feel.
enum Haptic {
    case uploadFinished
    case uploadFailed
    case volumeStepped
    case tileSnapped
    case messageSent

    /// The system feedback for the event. Nil for an event marked custom.
    var feedback: SensoryFeedback? {
        switch self {
        case .uploadFinished: .success
        case .uploadFailed: .error
        case .volumeStepped: .selection
        case .tileSnapped: .impact(weight: .medium)
        case .messageSent: nil
        }
    }

    /// The `.ahap` file for an event marked custom. Nil for all other events.
    /// Custom reason: the send sound has a two-beat rhythm that one system feedback cannot follow.
    var patternName: String? {
        switch self {
        case .messageSent: "MessageSent"
        default: nil
        }
    }
}

extension View {
    /// Plays `haptic` each time `trigger` changes.
    func haptic<T: Equatable>(_ haptic: Haptic, trigger: T) -> some View {
        self.haptic(trigger: trigger) { _ in haptic }
    }

    /// Plays the haptic that `choose` returns for the new value, or none.
    func haptic<T: Equatable>(trigger: T, _ choose: @escaping (T) -> Haptic?) -> some View {
        sensoryFeedback(trigger: trigger) { _, new in choose(new)?.feedback }
            .onChange(of: trigger) { _, new in
                if let name = choose(new)?.patternName {
                    PatternPlayer.shared.play(name)
                }
            }
    }
}
```

## SwiftUI

The trigger is the state that changes on the frame of contact. For an outcome, that is the state that draws the result, not the state of the button.

```swift
enum UploadState: Equatable { case idle, sending, done, failed }

struct UploadStatus: View {
    @State private var upload = UploadState.idle
    @State private var volume = 5

    var body: some View {
        VStack {
            // The visible twin: the icon says the same thing as the haptic.
            Image(systemName: upload == .done ? "checkmark.circle.fill" : "arrow.up.circle")
            Text(volume, format: .number)
        }
        // One modifier for both outcomes. `sending` and `idle` play nothing.
        .haptic(trigger: upload) { new in
            switch new {
            case .done: .uploadFinished
            case .failed: .uploadFailed
            case .idle, .sending: nil
            }
        }
        // A value that moves in steps: one tick for each step.
        .haptic(.volumeStepped, trigger: volume)
    }
}
```

When an animation carries the thing to its place, the state changes at the start of the animation and contact comes at its end. Fire from the animation's completion, so the haptic lands with the tile:

```swift
struct TileSlot: View {
    @State private var isInSlot = false
    @State private var landed = 0

    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .offset(y: isInSlot ? -220 : 0)
            .onTapGesture {
                withAnimation(.spring(duration: 0.4), completionCriteria: .logicallyComplete) {
                    isInSlot = true
                } completion: {
                    landed += 1   // contact: the tile is in its slot
                }
            }
            .haptic(.tileSnapped, trigger: landed)
    }
}
```

A moment that happens many times a minute takes a lower intensity:

```swift
let frequentTick = SensoryFeedback.impact(weight: .light, intensity: 0.5)
```

## UIKit

Keep the generator alive, call `prepare()` when the interaction starts, and play at contact. A generator made and fired in the same line is not prepared, so the feel comes late.

```swift
import UIKit

@MainActor
final class TileHaptics {
    private let impact = UIImpactFeedbackGenerator(style: .medium)
    private let outcome = UINotificationFeedbackGenerator()

    /// Call at touch-down or at drag start.
    func interactionBegan() {
        impact.prepare()
    }

    /// Call on the frame where the tile meets its slot.
    func tileSnapped() {
        impact.impactOccurred()
    }

    /// Call when the result is drawn.
    func finished(ok: Bool) {
        outcome.notificationOccurred(ok ? .success : .error)
    }
}
```

In a UIKit project, the home is one type like this one, with one method for each event.

## Core Haptics

One player for all custom patterns. It does nothing on hardware with no haptics, it obeys the app's own setting, and it builds a new engine after the system stops the old one.

```swift
import CoreHaptics

@MainActor
final class PatternPlayer {
    static let shared = PatternPlayer()

    /// The app's own setting. Bind a `Toggle` in Settings to the same key.
    static let settingKey = "customHapticsEnabled"

    private var engine: CHHapticEngine?
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    private var enabled: Bool {
        UserDefaults.standard.object(forKey: Self.settingKey) as? Bool ?? true
    }

    /// Call when the screen with the moment shows, so the first play is not late.
    func prepare() {
        guard supported, enabled else { return }
        _ = try? startedEngine()
    }

    /// Plays `name.ahap` from the app bundle. Call at contact.
    func play(_ name: String) {
        guard supported, enabled,
              let url = Bundle.main.url(forResource: name, withExtension: "ahap") else { return }
        // A haptic is an extra. A failure here must not reach the person.
        try? startedEngine().playPattern(from: url)
    }

    /// A player for a pattern that the app changes while it plays. Nil when haptics are off or not supported.
    func livePlayer(for pattern: CHHapticPattern) -> CHHapticAdvancedPatternPlayer? {
        guard supported, enabled else { return nil }
        return try? startedEngine().makeAdvancedPlayer(with: pattern)
    }

    private func startedEngine() throws -> CHHapticEngine {
        if let engine {
            try engine.start()
            return engine
        }
        let engine = try CHHapticEngine()
        engine.isAutoShutdownEnabled = true
        // The system stops or resets the engine when the app leaves the screen
        // or another app takes the audio. Drop it and build a new one next time.
        engine.resetHandler = { [weak self] in
            Task { @MainActor in self?.engine = nil }
        }
        engine.stoppedHandler = { [weak self] _ in
            Task { @MainActor in self?.engine = nil }
        }
        try engine.start()
        self.engine = engine
        return engine
    }
}
```

To add a custom pattern, add the event to the home, return `nil` from `feedback` and return the file name from `patternName`. The `.haptic` modifier then plays the pattern through this player, and plays no system feedback for that event. Give the event a custom pattern only for one of the reasons in "When a moment goes custom" in [`shared/rules.md`](shared/rules.md). Write the reason in a comment.

## A feel that follows the finger

For a moment that is custom because its strength changes with the drag. One quiet hold plays for the whole drag, and the drag changes its strength. For ticks, use the home and a step count as the trigger: `.haptic(.grainPassed, trigger: Int(offset / 12))`.

Take the sharpness from the surface ("The four dials" in [`shared/materials.md`](shared/materials.md)). Keep the feels in the home file, next to `Haptic`, so the person tunes the numbers in one place.

```swift
/// A hold whose strength follows a drag. Silent while the finger rests.
@MainActor
final class FingerFeel {
    /// Meant to feel like a rubber band that gets tight.
    static let cardStretch = FingerFeel(top: 0.4, sharpness: 0.2)

    private let top: Float
    private let sharpness: Float
    private var player: CHHapticAdvancedPatternPlayer?
    private var rest: Task<Void, Never>?

    /// `top` is the strongest it gets. Keep it at 0.4 or less.
    init(top: Float, sharpness: Float) {
        self.top = top
        self.sharpness = sharpness
    }

    /// Call at drag start. It plays nothing that a person feels until `moved`.
    func began() {
        ended()
        let hold = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: top),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: 0, duration: 30)
        guard let pattern = try? CHHapticPattern(events: [hold], parameters: [Self.strength(0)]),
              let player = PatternPlayer.shared.livePlayer(for: pattern) else { return }
        player.loopEnabled = true   // a drag can last longer than the hold
        try? player.start(atTime: CHHapticTimeImmediate)
        self.player = player
    }

    /// Call for each move. `amount` is 0 to 1: how far, or how fast.
    func moved(_ amount: Double) {
        guard let player else { return }
        let amount = Float(min(1, max(0, amount)))
        try? player.sendParameters([Self.strength(amount)], atTime: CHHapticTimeImmediate)
        // A finger that rests sends no moves, so the feel must stop itself.
        rest?.cancel()
        rest = Task { [weak self] in
            try? await Task.sleep(for: .seconds(0.1))
            guard !Task.isCancelled else { return }
            try? self?.player?.sendParameters([Self.strength(0)], atTime: CHHapticTimeImmediate)
        }
    }

    /// Call when the drag ends or is canceled, and when the view goes away.
    func ended() {
        rest?.cancel()
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
    }

    /// Multiplies the hold's own intensity, so 1 is `top` and 0 is silent.
    private static func strength(_ value: Float) -> CHHapticDynamicParameter {
        CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: value, relativeTime: 0)
    }
}
```

`@GestureState` goes back to its first value when a drag ends and also when the system cancels it. `onEnded` runs only for the first, so start and stop the feel from the state:

```swift
struct StretchCard: View {
    @GestureState private var pull: CGFloat?

    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .scaleEffect(y: 1 + min(200, max(0, pull ?? 0)) / 800, anchor: .top)   // the visible twin
            .gesture(DragGesture().updating($pull) { value, pull, _ in pull = value.translation.height })
            .onChange(of: pull) { old, new in
                if old == nil { FingerFeel.cardStretch.began() }
                if let new { FingerFeel.cardStretch.moved(new / 200) } else { FingerFeel.cardStretch.ended() }
            }
            .onDisappear { FingerFeel.cardStretch.ended() }
    }
}
```

In UIKit, call `began`, `moved` and `ended` from the states of the gesture recognizer. `.cancelled` and `.failed` also call `ended`.

## Sound in the pattern

Add the sound file to the app target with the `.ahap` file. The `design-haptic-pattern` skill puts the sound in the pattern.

## Screens that record

iOS mutes haptics while the app records audio. Play the "start" haptic before the app activates its record session and starts to record, and play the "stop" haptic after the recording ends. `AVAudioSession.setAllowHapticsAndSystemSoundsDuringRecording(true)` turns the mute off, and then the motor is in the recording. Leave it off unless the person asks for it and knows that.
