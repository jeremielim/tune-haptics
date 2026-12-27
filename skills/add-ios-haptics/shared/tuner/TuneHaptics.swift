// TuneHaptics.swift
//
// Feel and polish haptics inside your own app, on your iPhone. Debug builds only.
// It needs an iOS 17 or later deployment target.
//
// Two ways to get it:
//   - The Swift package TuneHaptics: add it in Xcode, then `import TuneHaptics`. It stays
//     in the app. A Release build has its calls, and they do nothing.
//   - The haptic skills in the same repo (add-ios-haptics, design-haptic-pattern): your
//     coding AI copies this one file into the app, fills the block between
//     `tune-haptics:start` and `tune-haptics:end`, and deletes the file when you finish.
//     The steps are in shared/tuner/tuner.md.
//
// Send each haptic through the tuner where the app plays it:
//   - `.tuneHaptics(…) { name in … }` on the root view shows the tuner, with the app's own
//     button for each haptic at the top. It also says what to tune (package only):
//     `ahap:` the app's `.ahap` files, `system:` system haptics, `numbers:` numbers
//   - a custom pattern:  `TuneHaptics.play("like")`                            → Pad and Timeline
//   - a system haptic:   `TuneHaptics.playSystem("tick")`, or
//                        `.tuneHapticsFeedback("tick", .selection, trigger:)` → the nine system haptics
//   - a number in code:  `TuneHaptics.number("gap", 0.1)`                      → a slider
// Change a haptic by feel, then tap Save. Save keeps the haptic you see, on the iPhone, in
// `Documents/tune-haptics.json`. Two ways bring it into your code:
//   - `Tools/save-ahap.sh` copies that file off the iPhone and writes each `.ahap` file
//     in your project. No AI.
//   - Your coding AI copies that file off the iPhone and writes the values into your code.
//
// One file on purpose, so it is easy to add and easy to delete.

import CoreHaptics
import os
import SwiftUI

// MARK: - The calls your app uses

/// `nonisolated`: an app with the main actor as its default isolation can still call these
/// from another actor. A Release build has these calls and the three small types that say
/// what to tune (`TunerEvent`, `TunerSystemHaptic`, `TunerNumber`), and nothing more of the tuner.
public nonisolated enum TuneHaptics {
    /// Plays the custom pattern with this name, with the newest values from the tuner.
    /// Returns false for a name the tuner does not have, so the app plays its own.
    /// Call it from any thread. A Release build always gets false.
    @discardableResult
    public static func play(_ name: String) -> Bool {
        #if DEBUG
        guard TunerStore.shared.haptics[name] != nil else { return false }
        onMain { TunerModel.shared.play(name) }
        return true
        #else
        return false
        #endif
    }

    /// Plays the system haptic picked for this name. Returns false for a name the tuner
    /// does not have, so the app plays its own. Call it from any thread. A Release build
    /// always gets false.
    @discardableResult
    public static func playSystem(_ name: String) -> Bool {
        #if DEBUG
        guard TunerStore.shared.pick(named: name) != nil else { return false }
        onMain { TunerModel.shared.playSystem(name) }
        return true
        #else
        return false
        #endif
    }

    /// The system haptic picked for this name, for SwiftUI's `sensoryFeedback`. Call it
    /// when the feedback fires (in the trigger closure), not in `body`. Nil for a name
    /// the tuner does not have, and in a Release build.
    public static func feedback(_ name: String) -> SensoryFeedback? {
        #if DEBUG
        guard let pick = TunerStore.shared.pick(named: name) else { return nil }
        Task { @MainActor in TunerModel.shared.appPlayed(.system(name)) }
        return pick.sensoryFeedback
        #else
        return nil
        #endif
    }

    /// A number from the app's code (a gap, a delay, a strength), with the newest value
    /// from the tuner. `fallback` for a name the tuner does not have, and in a Release build.
    public static func number(_ name: String, _ fallback: Double) -> Double {
        #if DEBUG
        return TunerStore.shared.number(named: name) ?? fallback
        #else
        return fallback
        #endif
    }

    /// Says what to tune, for an app that uses the Swift package. Call it before the app
    /// plays its first haptic: in the `App`'s `init`, or through `.tuneHaptics(…)` on the
    /// root view. A Release build does nothing with it.
    /// - Parameters:
    ///   - ahap: The app's `.ahap` files, by name with no `.ahap`. The tuner starts from
    ///     the taps and holds in each file.
    ///   - patterns: Custom patterns the app writes in Swift code, with their taps and holds.
    ///   - system: System haptics: which one, and how strong for an impact.
    ///   - numbers: Numbers in the app's code, each with the range its slider covers.
    public static func configure(
        ahap: [String] = [], patterns: [String: [TunerEvent]] = [:],
        system: [String: TunerSystemHaptic] = [:], numbers: [TunerNumber] = []
    ) {
        #if DEBUG
        TunerSetup.add(TunerSetup(start: patterns, system: system, numbers: numbers, ahap: ahap))
        #endif
    }

    #if DEBUG
    /// At once on the main thread, so a haptic is not late. From another thread, as soon
    /// as the main thread is free.
    private static func onMain(_ work: @escaping @MainActor @Sendable () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated { work() }
        } else {
            Task { @MainActor in work() }
        }
    }

    /// Where Save puts the values, inside the app's data container.
    static let savedPath = "Documents/tune-haptics.json"

    /// What to tune, with the values it starts from, when this file is in the app itself.
    /// The coding AI writes this block from the app's code. The rest of the file stays as
    /// it is. Every name is used once. An app that uses the Swift package leaves it empty
    /// and gives the same three lists to `.tuneHaptics(…)`, or to `configure`. For example:
    ///
    ///     start:   ["like": [.tap(at: 0.00, intensity: 0.60, sharpness: 0.30),
    ///                        .hold(at: 0.28, duration: 0.08, intensity: 0.50, sharpness: 0.20)]]
    ///     system:  ["bookmark": .selection, "dotLands": .impact(.light, intensity: 0.5)]
    ///     numbers: [TunerNumber("landGap", 0.1, in: 0.02...0.4, title: "Time between ticks",
    ///                           unit: "s", under: "dotLands")]
    // tune-haptics:start
    /// Custom patterns: taps and holds.
    static let start: [String: [TunerEvent]] = [:]
    /// System haptics: which one, and how strong for an impact.
    static let system: [String: TunerSystemHaptic] = [:]
    /// Numbers in the app's code, each with the range its slider covers. The slider sits
    /// under its haptic. `order` is what the app plays, with the number between each two.
    static let numbers: [TunerNumber] = []
    // tune-haptics:end
    #endif
}

public extension View {
    /// Shows the tuner over the app in Debug builds. Release builds get the app alone.
    /// With no argument, use it inside a sheet: it shows the buttons the root view gave.
    /// The arguments say what to tune, as in `TuneHaptics.configure`.
    func tuneHaptics(
        ahap: [String] = [], patterns: [String: [TunerEvent]] = [:],
        system: [String: TunerSystemHaptic] = [:], numbers: [TunerNumber] = []
    ) -> some View {
        #if DEBUG
        TuneHaptics.configure(ahap: ahap, patterns: patterns, system: system, numbers: numbers)
        return modifier(TunerHost(button: nil))
        #else
        return self
        #endif
    }

    /// The tuner with the app's own button for each haptic. `button` gets the haptic's name
    /// and returns the real button, live, with sample data. Return `EmptyView()` for a
    /// haptic with no button: the tuner shows its graph there.
    /// The other arguments say what to tune, as in `TuneHaptics.configure`.
    func tuneHaptics<Content: View>(
        ahap: [String] = [], patterns: [String: [TunerEvent]] = [:],
        system: [String: TunerSystemHaptic] = [:], numbers: [TunerNumber] = [],
        @ViewBuilder button: @escaping @MainActor (_ name: String) -> Content
    ) -> some View {
        #if DEBUG
        TuneHaptics.configure(ahap: ahap, patterns: patterns, system: system, numbers: numbers)
        return modifier(TunerHost(button: { AnyView(button($0)) }))
        #else
        return self
        #endif
    }

    /// `sensoryFeedback` with the system haptic the tuner picked for this name.
    /// `fallback` is the app's own feedback, for a name the tuner does not have.
    func tuneHapticsFeedback<T: Equatable>(_ name: String, _ fallback: SensoryFeedback, trigger: T) -> some View {
        sensoryFeedback(trigger: trigger) { _, _ in
            TuneHaptics.feedback(name) ?? fallback
        }
    }
}

// MARK: - What to tune

/// One tap or hold. Times are in seconds, strength and sharpness go from 0 to 1.
public nonisolated struct TunerEvent: Codable, Equatable, Identifiable, Sendable {
    enum Kind: String, Codable, Sendable {
        case tap, hold
    }

    public var id = UUID()
    var kind: Kind
    var time: Double
    var duration: Double = 0
    var intensity: Double
    var sharpness: Double

    var end: Double { time + duration }

    private enum CodingKeys: String, CodingKey {
        case kind, time, duration, intensity, sharpness
    }

    public static func tap(at time: Double, intensity: Double, sharpness: Double) -> TunerEvent {
        TunerEvent(kind: .tap, time: time, intensity: intensity, sharpness: sharpness)
    }

    /// The same feel: the same taps and holds, whatever their order and ids. A file keeps
    /// three digits after the point.
    static func isSame(_ one: [TunerEvent]?, _ other: [TunerEvent]?) -> Bool {
        guard let one, let other else { return one == nil && other == nil }
        return shape(one) == shape(other)
    }

    private static func shape(_ events: [TunerEvent]) -> [[Double]] {
        events.sorted { $0.time < $1.time }.map { event in
            [event.kind == .tap ? 0 : 1]
                + [event.time, event.duration, event.intensity, event.sharpness].map { ($0 * 1000).rounded() }
        }
    }

    public static func hold(at time: Double, duration: Double, intensity: Double, sharpness: Double) -> TunerEvent {
        TunerEvent(kind: .hold, time: time, duration: duration, intensity: intensity, sharpness: sharpness)
    }
}

/// One system haptic: which one, and how strong for an impact.
public nonisolated struct TunerSystemHaptic: Codable, Equatable, Sendable {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case success, warning, error, selection
        case impactLight, impactMedium, impactHeavy, impactSoft, impactRigid
    }

    public enum Impact: Sendable {
        case light, medium, heavy, soft, rigid
    }

    var kind: Kind
    /// From 0 to 1. Only an impact uses it.
    var intensity: Double = 1

    public static let success = TunerSystemHaptic(kind: .success)
    public static let warning = TunerSystemHaptic(kind: .warning)
    public static let error = TunerSystemHaptic(kind: .error)
    public static let selection = TunerSystemHaptic(kind: .selection)

    public static func impact(_ impact: Impact, intensity: Double = 1) -> TunerSystemHaptic {
        let kind: Kind = switch impact {
        case .light: .impactLight
        case .medium: .impactMedium
        case .heavy: .impactHeavy
        case .soft: .impactSoft
        case .rigid: .impactRigid
        }
        return TunerSystemHaptic(kind: kind, intensity: intensity)
    }
}

/// One number from the app's code, and the range its slider covers.
public nonisolated struct TunerNumber: Sendable {
    let name: String
    let value: Double
    let range: ClosedRange<Double>
    /// The slider's steps. Give 1 for a whole number, such as a count.
    let step: Double
    /// The slider's name in plain words. With none, the name in the code.
    let title: String
    /// After the value, such as "s".
    let unit: String
    /// The haptic whose sheet has the slider. With none, every haptic has it.
    let haptic: String?
    /// What the app plays, in order, with this number between each two.
    let order: [String]

    /// With no `step`, the slider is fine for a short range and coarse for a long one.
    /// A range shorter than 0.1 gets ten steps or more, however small its values are.
    public init(
        _ name: String, _ value: Double, in range: ClosedRange<Double>, step: Double? = nil,
        title: String? = nil, unit: String = "", under haptic: String? = nil, order: [String] = []
    ) {
        self.title = title ?? name
        self.unit = unit
        self.haptic = haptic
        self.order = order
        self.name = name
        self.value = value
        self.range = range
        let span = range.upperBound - range.lowerBound
        self.step = if let step, step > 0 { step }
            else if span >= 100 { 1 }
            else if span >= 10 { 0.1 }
            else if span >= 0.1 { 0.01 }
            else if span > 0 { pow(10, log10(span).rounded(.down) - 1) }
            else { 0.001 }
    }

    /// How many digits after the point show every step.
    var digits: Int {
        step < 1 ? max(3, Int((-log10(step)).rounded(.up))) : 3
    }
}

// The rest of the file is the tuner itself. A Release build has none of it.
#if DEBUG

// MARK: - Values

nonisolated extension TunerSystemHaptic {
    var sensoryFeedback: SensoryFeedback {
        switch kind {
        case .success: .success
        case .warning: .warning
        case .error: .error
        case .selection: .selection
        case .impactLight: .impact(weight: .light, intensity: intensity)
        case .impactMedium: .impact(weight: .medium, intensity: intensity)
        case .impactHeavy: .impact(weight: .heavy, intensity: intensity)
        case .impactSoft: .impact(flexibility: .soft, intensity: intensity)
        case .impactRigid: .impact(flexibility: .rigid, intensity: intensity)
        }
    }

    /// Plays it now, for the tuner's own buttons and for `TuneHaptics.playSystem`.
    /// Then it gets ready for the next time, so that one is not late.
    @MainActor func perform() {
        switch kind {
        case .success: TunerGenerators.notification.notificationOccurred(.success)
        case .warning: TunerGenerators.notification.notificationOccurred(.warning)
        case .error: TunerGenerators.notification.notificationOccurred(.error)
        case .selection: TunerGenerators.selection.selectionChanged()
        case .impactLight, .impactMedium, .impactHeavy, .impactSoft, .impactRigid:
            TunerGenerators.impact(impactStyle).impactOccurred(intensity: intensity)
        }
        prepare()
    }

    /// Wakes the motor for this haptic.
    @MainActor func prepare() {
        switch kind {
        case .success, .warning, .error: TunerGenerators.notification.prepare()
        case .selection: TunerGenerators.selection.prepare()
        case .impactLight, .impactMedium, .impactHeavy, .impactSoft, .impactRigid:
            TunerGenerators.impact(impactStyle).prepare()
        }
    }

    private var impactStyle: UIImpactFeedbackGenerator.FeedbackStyle {
        switch kind {
        case .impactMedium: .medium
        case .impactHeavy: .heavy
        case .impactSoft: .soft
        case .impactRigid: .rigid
        case .impactLight, .success, .warning, .error, .selection: .light
        }
    }

    /// The same feel: a strength counts only for an impact.
    func isSame(as other: TunerSystemHaptic?) -> Bool {
        guard let other, kind == other.kind else { return false }
        return !kind.isImpact || intensity == other.intensity
    }
}

/// One generator of each kind, kept for the whole run. A new generator for each play
/// is not ready, and it plays late.
@MainActor
enum TunerGenerators {
    static let notification = UINotificationFeedbackGenerator()
    static let selection = UISelectionFeedbackGenerator()
    private static var impacts: [UIImpactFeedbackGenerator.FeedbackStyle: UIImpactFeedbackGenerator] = [:]

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) -> UIImpactFeedbackGenerator {
        if let generator = impacts[style] { return generator }
        let generator = UIImpactFeedbackGenerator(style: style)
        impacts[style] = generator
        return generator
    }
}

nonisolated extension TunerSystemHaptic.Kind {
    var title: String {
        switch self {
        case .success: "Success"
        case .warning: "Warning"
        case .error: "Error"
        case .selection: "Selection"
        case .impactLight: "Light"
        case .impactMedium: "Medium"
        case .impactHeavy: "Heavy"
        case .impactSoft: "Soft"
        case .impactRigid: "Rigid"
        }
    }

    var isImpact: Bool {
        switch self {
        case .success, .warning, .error, .selection: false
        case .impactLight, .impactMedium, .impactHeavy, .impactSoft, .impactRigid: true
        }
    }

    /// A small picture of the feel, for the pill and the graphs. iOS does not publish the
    /// real values.
    func sketch(intensity: Double) -> [TunerEvent] {
        let strengths: [Double] = switch self {
        case .success: [0.6, 1]
        case .warning: [1, 0.6]
        case .error: [0.7, 0.7, 1, 0.5]
        case .selection: [0.4]
        case .impactLight, .impactMedium, .impactHeavy, .impactSoft, .impactRigid: [intensity]
        }
        return strengths.enumerated().map { index, strength in
            .tap(at: Double(index) * 0.1, intensity: strength, sharpness: 0.5)
        }
    }
}

/// What the tuner holds, with the values it starts from: the block in this file, what the
/// app gave to `configure`, and the taps and holds of the app's `.ahap` files.
nonisolated struct TunerSetup: Sendable {
    var start: [String: [TunerEvent]] = [:]
    var system: [String: TunerSystemHaptic] = [:]
    var numbers: [TunerNumber] = []
    /// The patterns that come from an `.ahap` file in the app, by name.
    var ahap: [String] = []

    private struct Waiting: Sendable {
        var setup = TunerSetup()
        /// The tuner has started. What comes now is too late.
        var isFixed = false
    }

    private static let waiting = OSAllocatedUnfairLock(initialState: Waiting())
    private static let log = Logger(subsystem: "TuneHaptics", category: "setup")

    /// Fixed at the tuner's first use: the app can play a haptic from any thread from then on.
    static let current: TunerSetup = {
        var setup = TunerSetup(start: TuneHaptics.start, system: TuneHaptics.system, numbers: TuneHaptics.numbers)
        let given = waiting.withLock { waiting in
            waiting.isFixed = true
            return waiting.setup
        }
        setup.merge(given)
        // only the files that are there
        setup.ahap = []
        for name in given.ahap {
            if let events = TunerAhap.events(named: name) {
                setup.start[name] = events
                setup.ahap.append(name)
            } else {
                log.warning("TuneHaptics: no \(name, privacy: .public).ahap with haptic events in the app. Check the name, and that the file is in the app target.")
            }
        }
        return setup
    }()

    /// The app says what to tune. Each call adds to the calls before it.
    static func add(_ more: TunerSetup) {
        let isLate = waiting.withLock { waiting in
            guard !waiting.isFixed else { return true }
            waiting.setup.merge(more)
            return false
        }
        // a view's body runs many times: the same names again are fine
        guard isLate, !current.has(more) else { return }
        log.warning("TuneHaptics: the tuner got its haptics after it started, so the new ones are not in it. Call configure in the App's init, or give them to .tuneHaptics on the root view.")
    }

    private mutating func merge(_ more: TunerSetup) {
        start.merge(more.start) { _, new in new }
        system.merge(more.system) { _, new in new }
        for number in more.numbers {
            if let index = numbers.firstIndex(where: { $0.name == number.name }) {
                numbers[index] = number
            } else {
                numbers.append(number)
            }
        }
        for name in more.ahap where !ahap.contains(name) { ahap.append(name) }
    }

    var startValues: TunerValues {
        TunerValues(
            haptics: start, system: system,
            numbers: Dictionary(numbers.map { ($0.name, $0.value) }) { first, _ in first }
        )
    }

    /// The names whose values are not the values in the app's code.
    func changedNames(in values: TunerValues) -> [String] {
        var names = values.haptics.filter { !TunerEvent.isSame($0.value, start[$0.key]) }.map(\.key)
        names += values.system.filter { !$0.value.isSame(as: system[$0.key]) }.map(\.key)
        names += numbers.filter { values.numbers[$0.name] ?? $0.value != $0.value }.map(\.name)
        return names.sorted()
    }

    private func has(_ more: TunerSetup) -> Bool {
        (more.start.keys + more.ahap).allSatisfy { start[$0] != nil }
            && more.system.keys.allSatisfy { system[$0] != nil }
            && more.numbers.allSatisfy { number in numbers.contains { $0.name == number.name } }
    }
}

/// Reads the taps and holds of an `.ahap` file. Sounds, parameter curves and dynamic
/// parameters stay in the file: the tuner does not play them.
nonisolated enum TunerAhap {
    static func events(named name: String, in bundle: Bundle = .main) -> [TunerEvent]? {
        guard let url = bundle.url(forResource: name, withExtension: "ahap"),
              let data = try? Data(contentsOf: url) else { return nil }
        return events(in: data)
    }

    /// Nil for a file that is not an AHAP pattern, or that has no tap and no hold.
    static func events(in data: Data) -> [TunerEvent]? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let pattern = root["Pattern"] as? [[String: Any]] else { return nil }
        var events: [TunerEvent] = []
        for entry in pattern {
            guard let event = entry["Event"] as? [String: Any] else { continue }
            let time = number(event["Time"]) ?? 0
            // a value the event does not set
            var intensity = 1.0
            var sharpness = 0.5
            for parameter in event["EventParameters"] as? [[String: Any]] ?? [] {
                guard let value = number(parameter["ParameterValue"]) else { continue }
                switch parameter["ParameterID"] as? String {
                case "HapticIntensity": intensity = value
                case "HapticSharpness": sharpness = value
                default: break
                }
            }
            switch event["EventType"] as? String {
            case "HapticTransient":
                events.append(.tap(at: time, intensity: intensity, sharpness: sharpness))
            case "HapticContinuous":
                let duration = number(event["EventDuration"]) ?? 0
                events.append(.hold(at: time, duration: duration, intensity: intensity, sharpness: sharpness))
            default:
                break
            }
        }
        return events.isEmpty ? nil : events.sorted { $0.time < $1.time }
    }

    private static func number(_ value: Any?) -> Double? {
        (value as? NSNumber)?.doubleValue
    }
}

/// One haptic in the tuner.
nonisolated enum TunerItem: Hashable {
    case pattern(String)
    case system(String)

    var name: String {
        switch self {
        case .pattern(let name), .system(let name): name
        }
    }
}

/// The values of every haptic and number, by name.
nonisolated struct TunerValues: Codable, Sendable {
    var haptics: [String: [TunerEvent]] = [:]
    var system: [String: TunerSystemHaptic] = [:]
    var numbers: [String: Double] = [:]

    var names: [String] { Array(haptics.keys) + system.keys + numbers.keys }
}

/// The file on the iPhone. The coding AI reads `saved`.
nonisolated struct TunerFile: Codable {
    /// The haptics the person tapped Save on, as they were at that tap.
    struct Saved: Codable {
        /// The last tap on Save.
        var at: Date
        /// When Save kept each name. A Save keeps one haptic, so the others keep their own
        /// time: a script must not write an old one again over newer work.
        var times: [String: Date]
        /// The names whose saved values are not the values in the app's code.
        var changed: [String]
        var values: TunerValues
    }

    var app: String
    /// The values the app had in its code. After a new build, only a haptic whose code did
    /// not change keeps its tuning (`TunerRestored`).
    var start: TunerValues
    /// The last time the tuner wrote the file. It writes after every change.
    var wroteAt: Date
    /// Not there before the first Save.
    var saved: Saved?
    /// The newest values, so a stop or a new build keeps the tuning.
    var draft: TunerValues
    /// The names with a change that is not saved yet.
    var unsaved: [String]
    /// The patterns that come from an `.ahap` file in the app. `save-ahap.sh` writes these
    /// into the files of the same name in the project.
    var ahap: [String]?

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        // with parts of a second: two Saves can be less than a second apart
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.formatted(dateStyle))
        }
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            try dateStyle.parse(decoder.singleValueContainer().decode(String.self))
        }
        return decoder
    }()

    private static let dateStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
}

/// What the tuner starts with: the values in the app's code, and the tuning in the file that
/// still fits them. Each name is on its own, so a new value in the code for one haptic does
/// not drop the tuning of the others.
nonisolated struct TunerRestored: Sendable {
    var values: TunerValues
    var saved: TunerFile.Saved?
    /// Something in the file is old now, so the file must be written again.
    var isFileOld = false

    init(_ file: TunerFile?, into setup: TunerSetup) {
        values = setup.startValues
        guard let file else { return }
        var kept = file.saved

        /// The tuning stays when the code has the same value as before, or the value that Save
        /// kept. The second is a Save that is in the code now, so it is not waiting any more.
        func restore(_ name: String, isSame: Bool, isSavedOne: Bool, keep: () -> Void, dropSaved: () -> Void) {
            if isSame || isSavedOne { keep() }
            guard !isSame else { return }
            isFileOld = true
            dropSaved()
            kept?.times[name] = nil
        }

        for (name, start) in setup.start {
            guard let draft = file.draft.haptics[name] else { continue }
            restore(
                name,
                isSame: TunerEvent.isSame(start, file.start.haptics[name]),
                isSavedOne: TunerEvent.isSame(start, file.saved?.values.haptics[name]),
                keep: { values.haptics[name] = draft },
                dropSaved: { kept?.values.haptics[name] = nil }
            )
        }
        for (name, start) in setup.system {
            guard let draft = file.draft.system[name] else { continue }
            restore(
                name,
                isSame: start.isSame(as: file.start.system[name]),
                isSavedOne: start.isSame(as: file.saved?.values.system[name]),
                keep: { values.system[name] = draft },
                dropSaved: { kept?.values.system[name] = nil }
            )
        }
        for spec in setup.numbers {
            guard let draft = file.draft.numbers[spec.name] else { continue }
            restore(
                spec.name,
                isSame: spec.value == file.start.numbers[spec.name],
                isSavedOne: spec.value == file.saved?.values.numbers[spec.name],
                // the slider can have a new range
                keep: { values.numbers[spec.name] = min(max(draft, spec.range.lowerBound), spec.range.upperBound) },
                dropSaved: { kept?.values.numbers[spec.name] = nil }
            )
        }

        // a name the app does not tune any more
        if var saved = kept {
            saved.values.haptics = saved.values.haptics.filter { setup.start[$0.key] != nil }
            saved.values.system = saved.values.system.filter { setup.system[$0.key] != nil }
            saved.values.numbers = saved.values.numbers.filter { number in setup.numbers.contains { $0.name == number.key } }
            let names = Set(saved.values.names)
            if names != Set(saved.times.keys) { isFileOld = true }
            saved.times = saved.times.filter { names.contains($0.key) }
            saved.changed = setup.changedNames(in: saved.values)
            self.saved = names.isEmpty ? nil : saved
        }
    }
}

/// The text that Copy prompt gives a coding AI: what to change, and the values.
nonisolated enum TunerPrompt {
    static func text(for values: TunerValues, in setup: TunerSetup) -> String {
        let changed = Set(setup.changedNames(in: values))
        let only = TunerValues(
            haptics: values.haptics.filter { changed.contains($0.key) }.mapValues { $0.sorted { $0.time < $1.time } },
            system: values.system.filter { changed.contains($0.key) },
            numbers: values.numbers.filter { changed.contains($0.key) }
        )
        guard !changed.isEmpty, let data = try? TunerFile.encoder.encode(only) else { return "" }

        var steps: [String] = []
        for name in only.haptics.keys.sorted() {
            steps.append(setup.ahap.contains(name)
                ? "`\(name)`: a custom pattern. Change `\(name).ahap`."
                : "`\(name)`: a custom pattern. Change its events in the Swift code.")
        }
        for name in only.system.keys.sorted() {
            steps.append("`\(name)`: a system haptic. Change the app's own feedback call.")
        }
        for name in only.numbers.keys.sorted() {
            steps.append("`\(name)`: a number. Change the constant, and the fallback in `TuneHaptics.number(\"\(name)\", …)`.")
        }

        var rules = ["Use each value exactly. Change nothing else."]
        if !only.haptics.isEmpty {
            rules.append("In `haptics`, a `tap` is a transient event (`HapticTransient`) and a `hold` is a continuous event (`HapticContinuous`, with `duration`). Times are in seconds. Replace the old taps and holds with this list. Keep sounds, parameter curves and Metadata.")
        }
        if !only.system.isEmpty {
            rules.append("In `system`, `impactLight`, `impactMedium` and `impactHeavy` are impact weights, and `impactSoft` and `impactRigid` are impact flexibilities. Only an impact uses `intensity`.")
        }
        rules.append("Keep the `TuneHaptics` calls. If `.tuneHaptics(…)` or `TuneHaptics.configure(…)` lists one of these values, change it there too.")

        return """
        Write these haptic values into my iOS app's code. I tuned them by feel on my iPhone with TuneHaptics.

        \(steps.map { "- " + $0 }.joined(separator: "\n"))

        ```json
        \(String(decoding: data, as: UTF8.self))
        ```

        \(rules.map { "- " + $0 }.joined(separator: "\n"))
        """
    }
}

/// The picks and the numbers the app reads, safe from any thread. It also loads the file,
/// and keeps the tuning that still fits the app's code.
nonisolated final class TunerStore: Sendable {
    static let shared = TunerStore()

    private struct Live: Sendable {
        var system: [String: TunerSystemHaptic]
        var numbers: [String: Double]
    }

    /// The patterns as loaded. The model owns them from then on.
    let haptics: [String: [TunerEvent]]
    /// What Save kept, as loaded.
    let saved: TunerFile.Saved?
    let isFileOld: Bool
    private let live: OSAllocatedUnfairLock<Live>

    static var fileURL: URL {
        URL.documentsDirectory.appending(path: "tune-haptics.json")
    }

    init() {
        // "-tuner-fresh" starts from the start values, for tests
        let isFresh = ProcessInfo.processInfo.arguments.contains("-tuner-fresh")
        let data = isFresh ? nil : try? Data(contentsOf: Self.fileURL)
        let file = data.flatMap { try? TunerFile.decoder.decode(TunerFile.self, from: $0) }
        let restored = TunerRestored(file, into: .current)
        haptics = restored.values.haptics
        saved = restored.saved
        isFileOld = restored.isFileOld
        live = OSAllocatedUnfairLock(initialState: Live(system: restored.values.system, numbers: restored.values.numbers))
    }

    var picks: [String: TunerSystemHaptic] { live.withLock { $0.system } }
    var numbers: [String: Double] { live.withLock { $0.numbers } }

    func pick(named name: String) -> TunerSystemHaptic? { live.withLock { $0.system[name] } }
    func number(named name: String) -> Double? { live.withLock { $0.numbers[name] } }

    func setPick(_ pick: TunerSystemHaptic, named name: String) { live.withLock { $0.system[name] = pick } }
    func setNumber(_ value: Double, named name: String) { live.withLock { $0.numbers[name] = value } }
}

/// The two ways to change a custom pattern, as in hapcha. A system haptic has no tabs.
nonisolated enum TunerMode: String, CaseIterable, Identifiable {
    case pad = "Pad"
    case timeline = "Timeline"

    var id: Self { self }
}

/// Recording on the pad: 3 · 2 · 1, then the take.
nonisolated enum TunerPhase: Equatable {
    case idle
    case countingIn(Int)
    case recording
}

/// Which value a timeline lane changes.
nonisolated enum TunerValue {
    case intensity, sharpness

    var title: String {
        switch self {
        case .intensity: "Strength"
        case .sharpness: "Sharpness"
        }
    }
}

// MARK: - Model

@MainActor @Observable
final class TunerModel {
    static let shared = TunerModel()

    var haptics: [String: [TunerEvent]]
    var system: [String: TunerSystemHaptic]
    var numbers: [String: Double]
    let specs = TunerSetup.current.numbers
    /// The haptic in the tuner. While the tuner is closed, it follows the last haptic the
    /// app played. While it is open, it stays on the one the person works on.
    private(set) var item: TunerItem?
    var isOpen = false
    var selection: TunerEvent.ID?
    /// What Save kept, and when. The coding AI takes these values.
    private(set) var saved: TunerFile.Saved?
    /// Just after Save, the Save button says so.
    private(set) var showsSaved = false
    /// The app's own button for a haptic, from the root view.
    var button: (@MainActor (String) -> AnyView)?
    /// When the haptic last started, for the playhead.
    var playedAt: Date?
    /// The time the graphs show. It changes only between drags, so a mark never jumps.
    private(set) var span: Double = 0.6
    var saveError: String?

    var mode = TunerMode.pad
    private(set) var phase = TunerPhase.idle
    /// The take so far, with its times on the touches' own clock. It replaces the haptic when
    /// recording stops.
    private(set) var take: [TunerEvent] = []
    /// The haptic before the last take or Delete, for Undo.
    private(set) var undoEvents: [TunerEvent]?

    /// The buzz starts this long after the finger lands.
    static let buzzDelay: TimeInterval = 0.06
    /// A press held longer than this is a hold. Soon after the buzz starts, so what you feel
    /// is what the take keeps, and longer than a slow tap.
    static let holdThreshold: TimeInterval = 0.15
    private static let countInStep: TimeInterval = 0.6
    /// The take stops by itself this long after the last finger lifts.
    static let autoStop: TimeInterval = 1.5

    @ObservationIgnored private var countTask: Task<Void, Never>?
    @ObservationIgnored private var autoStopTask: Task<Void, Never>?
    @ObservationIgnored private var autosaveTask: Task<Void, Never>?
    @ObservationIgnored private var showsSavedTask: Task<Void, Never>?
    /// When the file was last written.
    @ObservationIgnored private var wroteAt = Date.distantPast
    /// A drag changes a value on every frame. The file gets it this often at most.
    private static let writeGap: TimeInterval = 0.1
    /// The buzz under a finger held on the pad.
    @ObservationIgnored private var livePlayer: CHHapticPatternPlayer?

    let canPlay = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    @ObservationIgnored private var engine: CHHapticEngine?
    @ObservationIgnored private var player: CHHapticPatternPlayer?

    init() {
        let store = TunerStore.shared
        haptics = store.haptics
        system = store.picks
        numbers = store.numbers
        saved = store.saved
        item = items.first
        fitSpan()

        // a new build has new values in its code: the scripts must not read the old file
        if store.isFileOld { write() }

        // for screenshots and tests: open the sheet, show one haptic or tab, save at launch
        let arguments = ProcessInfo.processInfo.arguments
        isOpen = arguments.contains("-tuner-open")
        if let name = Self.value(after: "-tuner-show", in: arguments),
           let item = items.first(where: { $0.name == name }) {
            select(item)
        }
        if let name = Self.value(after: "-tuner-mode", in: arguments),
           let mode = TunerMode(rawValue: name.capitalized) {
            self.mode = mode
        }
        if arguments.contains("-tuner-save") { save() }
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    // MARK: Which haptic

    /// Every haptic in the tuner: the patterns, then the system haptics.
    var items: [TunerItem] {
        haptics.keys.sorted().map(TunerItem.pattern) + system.keys.sorted().map(TunerItem.system)
    }

    /// The custom pattern in the tuner. Empty while the tuner shows a system haptic.
    var name: String {
        if case .pattern(let name) = item { name } else { "" }
    }

    /// The system haptic in the tuner.
    var pick: TunerSystemHaptic? {
        if case .system(let name) = item { system[name] } else { nil }
    }

    /// The numbers in this haptic's sheet. With no haptic in the tuner, all of them.
    var shownSpecs: [TunerNumber] {
        guard let item else { return specs }
        return specs.filter { $0.haptic == nil || $0.haptic == item.name }
    }

    /// The bars that stand for a haptic, in the pill and the graphs.
    func sketch(named name: String) -> [TunerEvent] {
        if let events = haptics[name] { return events.sorted { $0.time < $1.time } }
        return system[name].map { $0.kind.sketch(intensity: $0.intensity) } ?? []
    }

    func select(_ item: TunerItem) {
        guard phase == .idle else { return }
        self.item = item
        endSavedNote()
        selection = nil
        undoEvents = nil
        fitSpan()
        pick?.prepare()
    }

    /// The app played this haptic. The closed tuner follows it.
    func appPlayed(_ item: TunerItem) {
        if !isOpen, self.item != item { select(item) }
        if self.item == item, case .system = item { bump() }
    }

    /// Lets the closed tuner's pill show that a system haptic played.
    private func bump() {
        let stamp = Date.now
        playedAt = stamp
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            if playedAt == stamp { playedAt = nil }
        }
    }

    /// The haptic is not the one in the app's code any more. Reset brings that one back.
    func isChanged(_ item: TunerItem) -> Bool {
        switch item {
        case .pattern(let name): !TunerEvent.isSame(haptics[name], TunerSetup.current.start[name])
        case .system(let name): system[name]?.isSame(as: TunerSetup.current.system[name]) != true
        }
    }

    /// The haptic, or a number in its sheet, has a change that Save did not keep yet.
    func isUnsaved(_ item: TunerItem) -> Bool {
        let isSame = switch item {
        case .pattern(let name):
            TunerEvent.isSame(haptics[name], saved?.values.haptics[name] ?? TunerSetup.current.start[name])
        case .system(let name):
            system[name]?.isSame(as: saved?.values.system[name] ?? TunerSetup.current.system[name]) == true
        }
        return !isSame || specs.contains { $0.haptic == item.name && isUnsaved($0) }
    }

    private func isUnsaved(_ spec: TunerNumber) -> Bool {
        numbers[spec.name] != saved?.values.numbers[spec.name] ?? spec.value
    }

    /// Back to the values the app has in its code.
    func reset(_ item: TunerItem) {
        switch item {
        case .pattern(let name):
            haptics[name] = TunerSetup.current.start[name]
        case .system(let name):
            guard let pick = TunerSetup.current.system[name] else { return }
            system[name] = pick
            TunerStore.shared.setPick(pick, named: name)
        }
        selection = nil
        undoEvents = nil
        didChange()
        fitSpan()
    }

    // MARK: System haptics and numbers

    func setPick(_ change: (inout TunerSystemHaptic) -> Void) {
        guard case .system(let name) = item, var pick = system[name] else { return }
        change(&pick)
        system[name] = pick
        TunerStore.shared.setPick(pick, named: name)
        didChange()
    }

    @discardableResult
    func playSystem(_ name: String) -> Bool {
        guard let pick = system[name] else { return false }
        appPlayed(.system(name))
        pick.perform()
        return true
    }

    func setNumber(_ name: String, to value: Double) {
        numbers[name] = value
        TunerStore.shared.setNumber(value, named: name)
        didChange()
    }

    /// The Play button: the haptic in the tuner.
    func playItem() {
        switch item {
        case .pattern:
            playCurrent()
        case .system(let name):
            system[name]?.perform()
            bump()
        case nil:
            break
        }
    }

    var events: [TunerEvent] {
        (haptics[name] ?? []).sorted { $0.time < $1.time }
    }

    var length: Double {
        events.map(\.end).max() ?? 0
    }

    var selected: TunerEvent? {
        events.first { $0.id == selection }
    }

    /// "Tap 2" or "Hold 1", counted in time order.
    func label(for event: TunerEvent) -> String {
        let same = events.filter { $0.kind == event.kind }
        let number = (same.firstIndex { $0.id == event.id } ?? 0) + 1
        return event.kind == .tap ? "Tap \(number)" : "Hold \(number)"
    }

    func update(_ id: TunerEvent.ID, _ change: (inout TunerEvent) -> Void) {
        guard var list = haptics[name], let index = list.firstIndex(where: { $0.id == id }) else { return }
        let before = list[index]
        change(&list[index])
        // at a limit, nothing changes: Undo stays
        guard list[index] != before else { return }
        haptics[name] = list
        didChange()
        undoEvents = nil
    }

    func addTap(at time: Double, intensity: Double) {
        guard case .pattern = item else { return }
        let tap = TunerEvent.tap(at: time.tunerRounded(to: 0.01), intensity: intensity.tunerRounded(to: 0.01), sharpness: 0.5)
        haptics[name, default: []].append(tap)
        selection = tap.id
        didChange()
        undoEvents = nil
        playCurrent()
    }

    func delete(_ id: TunerEvent.ID) {
        undoEvents = haptics[name]
        haptics[name]?.removeAll { $0.id == id }
        selection = nil
        didChange()
        fitSpan()
    }

    /// The time of three boxes on the timeline: 0.1, 0.2, 0.5 or 1 s.
    private(set) var tick: Double = 0.1

    /// A whole number of ticks, so the grid ends on a line.
    /// Call when a drag ends.
    func fitSpan() {
        let needed = max(0.6, length + 0.15)
        tick = [0.1, 0.2, 0.5, 1].first { needed / $0 <= 7 } ?? 2
        span = (needed / tick).rounded(.up) * tick
    }

    // MARK: Play

    @discardableResult
    func play(_ name: String) -> Bool {
        guard let events = haptics[name] else { return false }
        appPlayed(.pattern(name))
        if item == .pattern(name) {
            playCurrent()
        } else if phase == .idle {
            // the open tuner shows another haptic: the app still gets this one
            start(events)
        }
        return true
    }

    func playCurrent() {
        // a take is under way: the app's button and Play wait
        guard phase == .idle else { return }
        let stamp = Date.now
        playedAt = stamp
        // the last mark's outline goes first
        let wait = length + 0.3
        Task {
            try? await Task.sleep(for: .seconds(wait))
            if playedAt == stamp { playedAt = nil }
        }
        start(events)
    }

    private func start(_ events: [TunerEvent]) {
        guard canPlay, !events.isEmpty else { return }
        do {
            let engine = try runningEngine()
            try? player?.stop(atTime: CHHapticTimeImmediate)
            let pattern = try CHHapticPattern(events: events.map(\.hapticEvent), parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            self.player = player
        } catch {
            engine = nil
        }
    }

    private func runningEngine() throws -> CHHapticEngine {
        if let engine {
            try engine.start()
            return engine
        }
        let engine = try CHHapticEngine()
        // these run on the engine's own queue
        engine.resetHandler = { @Sendable [weak self] in
            Task { @MainActor in self?.engine = nil }
        }
        engine.stoppedHandler = { @Sendable [weak self] _ in
            Task { @MainActor in self?.engine = nil }
        }
        try engine.start()
        self.engine = engine
        return engine
    }

    private func stopPlayback() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        playedAt = nil
    }

    private func playOnce(_ event: CHHapticEvent) -> CHHapticPatternPlayer? {
        guard canPlay else { return nil }
        do {
            let engine = try runningEngine()
            let player = try engine.makePlayer(with: CHHapticPattern(events: [event], parameters: []))
            try player.start(atTime: CHHapticTimeImmediate)
            return player
        } catch {
            engine = nil
            return nil
        }
    }

    private func playTap(intensity: Double, sharpness: Double) {
        _ = playOnce(TunerEvent.tap(at: 0, intensity: intensity, sharpness: sharpness).hapticEvent)
    }

    // MARK: Record (Pad)

    /// Record: 3 · 2 · 1 with a tick each beat, then the take. Stop, or lift your finger
    /// and wait, and the take replaces the haptic. Undo brings the old one back.
    func toggleRecording() {
        switch phase {
        case .idle: beginCountIn()
        case .countingIn: cancelCountIn()
        case .recording: finishTake()
        }
    }

    private func beginCountIn() {
        stopPlayback()
        selection = nil
        countTask = Task { [weak self] in
            for beat in [3, 2, 1] {
                guard let self, !Task.isCancelled else { return }
                self.phase = .countingIn(beat)
                self.playTap(intensity: 0.6, sharpness: 0.8)
                try? await Task.sleep(for: .seconds(Self.countInStep))
            }
            guard let self, !Task.isCancelled else { return }
            self.take = []
            self.phase = .recording
        }
    }

    func open() {
        // the keyboard would cover the sheet
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        isOpen = true
    }

    func close() {
        endRecording()
        endSavedNote()
        isOpen = false
    }

    /// The tuner's sheet goes away: Close, or the app's sheet it was in closes. A count-in stops and a
    /// take ends, as with Stop, so the app's haptics play again.
    func endRecording() {
        switch phase {
        case .idle: break
        case .countingIn: cancelCountIn()
        case .recording: finishTake()
        }
    }

    private func cancelCountIn() {
        countTask?.cancel()
        countTask = nil
        phase = .idle
    }

    /// The take starts at its first touch: a UI haptic plays the moment the app asks.
    private func finishTake() {
        autoStopTask?.cancel()
        phase = .idle
        defer { take = [] }
        guard let first = take.map(\.time).min() else { return }
        undoEvents = haptics[name] ?? []
        haptics[name] = take.map { event in
            var event = event
            event.time = (event.time - first).tunerRounded(to: 0.01)
            return event
        }
        didChange()
        fitSpan()
        playCurrent()
    }

    func undo() {
        guard let undoEvents else { return }
        haptics[name] = undoEvents
        self.undoEvents = nil
        selection = nil
        didChange()
        fitSpan()
    }

    /// A finger lands on the pad: feel it at once, recording or not.
    func padDown(intensity: Double, sharpness: Double) {
        autoStopTask?.cancel()
        playTap(intensity: intensity, sharpness: sharpness)
    }

    /// The finger stays: a long buzz until it lifts.
    func padHoldBegan(intensity: Double, sharpness: Double) {
        let hold = TunerEvent.hold(at: 0, duration: 30, intensity: intensity, sharpness: sharpness)
        livePlayer = playOnce(hold.hapticEvent)
    }

    /// The finger lifts. In a take, the touch becomes a tap or a hold. Both times are from the
    /// touch, not from `Date.now`: SwiftUI tells of a finger that lands later than of one that
    /// lifts, so a press would look too short. The two clocks do not start at the same moment.
    func padUp(startedAt: Date, endedAt: Date, intensity: Double, sharpness: Double) {
        try? livePlayer?.stop(atTime: CHHapticTimeImmediate)
        livePlayer = nil
        guard phase == .recording else { return }
        let held = endedAt.timeIntervalSince(startedAt)
        let isHold = held >= Self.holdThreshold
        take.append(TunerEvent(
            kind: isHold ? .hold : .tap,
            time: startedAt.timeIntervalSinceReferenceDate,
            duration: isHold ? min(held, 30).tunerRounded(to: 0.01) : 0,
            intensity: intensity.tunerRounded(to: 0.01),
            sharpness: sharpness.tunerRounded(to: 0.01)
        ))
        autoStopTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.autoStop))
            guard !Task.isCancelled, self?.phase == .recording else { return }
            self?.finishTake()
        }
    }

    // MARK: Save

    /// Save: keeps the haptic in the tuner and the numbers in its sheet, as they are now.
    /// The others keep their changes, not saved. The sheet stays open, to tune the next one.
    func save() {
        guard phase == .idle, !showsSaved else { return }
        autosaveTask?.cancel()
        autosaveTask = nil
        let before = saved
        let now = Date.now
        let values = valuesToKeep
        var times = saved?.times ?? [:]
        for name in [item?.name].compactMap(\.self) + shownSpecs.map(\.name) { times[name] = now }
        saved = TunerFile.Saved(at: now, times: times, changed: TunerSetup.current.changedNames(in: values), values: values)
        guard write() else {
            saved = before
            return
        }
        showsSaved = true
        AccessibilityNotification.Announcement("Saved").post()
        showsSavedTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.showsSaved = false
        }
    }

    /// What Save kept, with the haptic in the tuner and the numbers in its sheet as they are now.
    private var valuesToKeep: TunerValues {
        var values = saved?.values ?? TunerValues()
        switch item {
        case .pattern(let name): values.haptics[name] = events
        case .system(let name): values.system[name] = system[name]
        case nil: break
        }
        for spec in shownSpecs { values.numbers[spec.name] = numbers[spec.name] }
        return values
    }

    /// The haptic in the tuner, or a number in its sheet, has a change to save. Or Save can
    /// give the haptic a new time.
    var canSave: Bool {
        phase == .idle && (item.map { isUnsaved($0) } == true || shownSpecs.contains { isUnsaved($0) } || canSaveAgain)
    }

    /// `save-ahap.sh` does not write over a file that changed after the Save, and asks for a
    /// new Save. So a saved pattern from an `.ahap` file can be saved again with no change.
    private var canSaveAgain: Bool {
        guard case .pattern(let name) = item else { return false }
        return TunerSetup.current.ahap.contains(name) && saved?.times[name] != nil
    }

    /// There is something for a coding AI to write.
    var canCopyPrompt: Bool {
        phase == .idle && !TunerSetup.current.changedNames(in: valuesToKeep).isEmpty
    }

    /// Copy prompt: the same values as a tap on Save now, with what to do with them. For a
    /// coding AI that can't reach the iPhone.
    func copyPrompt() {
        guard canCopyPrompt else { return }
        UIPasteboard.general.string = TunerPrompt.text(for: valuesToKeep, in: .current)
        AccessibilityNotification.Announcement("Copied").post()
    }

    /// The button says Save again: the time is up, or there is something new to save.
    private func endSavedNote() {
        showsSavedTask?.cancel()
        showsSavedTask = nil
        if showsSaved { showsSaved = false }
    }

    /// A value changed. The file gets it at once, so a stop or a new build from Xcode keeps
    /// the tuning. In a drag, the file gets it every `writeGap`, and `flush` writes the last one.
    private func didChange() {
        endSavedNote()
        guard autosaveTask == nil else { return }
        let wait = Self.writeGap - Date.now.timeIntervalSince(wroteAt)
        guard wait > 0 else {
            write()
            return
        }
        autosaveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            self?.flush()
        }
    }

    /// A drag ended: the file gets its last values now.
    func flush() {
        guard autosaveTask != nil else { return }
        autosaveTask?.cancel()
        autosaveTask = nil
        write()
    }

    @discardableResult
    private func write() -> Bool {
        wroteAt = .now
        do {
            try fileData().write(to: TunerStore.fileURL, options: .atomic)
            saveError = nil
            return true
        } catch {
            saveError = "Could not save: \(error.localizedDescription)"
            return false
        }
    }

    private func fileData() throws -> Data {
        let unsaved = items.filter(isUnsaved).map(\.name) + specs.filter(isUnsaved).map(\.name)
        let file = TunerFile(
            app: Bundle.main.bundleIdentifier ?? "",
            start: TunerSetup.current.startValues,
            wroteAt: .now,
            saved: saved,
            draft: TunerValues(
                haptics: haptics.mapValues { $0.sorted { $0.time < $1.time } },
                system: system,
                numbers: numbers
            ),
            unsaved: unsaved.sorted(),
            ahap: TunerSetup.current.ahap.sorted()
        )
        return try TunerFile.encoder.encode(file)
    }
}

nonisolated extension TunerEvent {
    var hapticEvent: CHHapticEvent {
        CHHapticEvent(
            eventType: kind == .tap ? .hapticTransient : .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(sharpness)),
            ],
            relativeTime: time,
            duration: kind == .hold ? duration : 0
        )
    }

    func value(_ which: TunerValue) -> Double {
        which == .intensity ? intensity : sharpness
    }

    mutating func setValue(_ which: TunerValue, to value: Double) {
        let value = min(max(value, 0), 1).tunerRounded(to: 0.01)
        switch which {
        case .intensity: intensity = value
        case .sharpness: sharpness = value
        }
    }
}

nonisolated extension Double {
    /// The nearest whole number of steps. The name is long on purpose: an app can have its
    /// own `rounded(to:)`.
    func tunerRounded(to step: Double) -> Double {
        let steps = (1 / step).rounded()
        // `0.83`, not `0.8300000000000001`: divide by a whole number, so the JSON stays
        // clean. Only for a step that goes into 1 a whole number of times (0.01, 0.25).
        if step < 1, abs(steps * step - 1) < 1e-9 { return (self * steps).rounded() / steps }
        let value = (self / step).rounded() * step
        // another small step, such as 0.3: take the noise off the last digits
        return step < 1 ? (value * 1e9).rounded() / 1e9 : value
    }
}

// MARK: - Look (graphs only, no hapcha brand)

enum TunerStyle {
    static let tap = Color.blue
    static let hold = Color.orange
    /// The pad's and the timeline's grid, as in hapcha: thin lines in a firmer frame.
    static let gridLine = Color.gray.opacity(0.2)
    static let gridBorder = Color.gray.opacity(0.5)
    static let gridFill = Color.gray.opacity(0.06)
    static let gridBorderWidth: CGFloat = 1
    /// The sheet's edge, and the gray of its round buttons.
    static let edge = Color(UIColor { $0.userInterfaceStyle == .dark ? .systemGray3 : .systemGray4 })
    /// The sheet is over the app, so in dark mode it is lighter than a black app.
    static let sheet = raised(.systemBackground)
    static let controls = raised(.secondarySystemBackground)
    /// Every value: next to a slider and over a graph.
    static let valueFont = Font.subheadline.monospaced()
    /// Text that is not the main thing. Darker than `.secondary`, which has less than 4.5:1 here.
    static let quiet = Color.primary.opacity(0.68)
    /// Red text and icons. The system's red is too pale on a light color.
    static let warning = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemRed : UIColor(red: 0.77, green: 0, blue: 0.1, alpha: 1)
    })
    /// The sheet's gap to the screen's edges.
    static let margin: CGFloat = 6
    static let pillHeight: CGFloat = 44
    static let pillMaxWidth: CGFloat = 280
    static let sheetShape = UnevenRoundedRectangle(
        topLeadingRadius: 40, bottomLeadingRadius: 48, bottomTrailingRadius: 48, topTrailingRadius: 40,
        style: .continuous
    )

    static func color(_ kind: TunerEvent.Kind) -> Color {
        kind == .tap ? tap : hold
    }

    /// The system's color for a surface that is over another one.
    private static func raised(_ color: UIColor) -> Color {
        Color(UIColor { traits in
            color.resolvedColor(with: traits.modifyingTraits { $0.userInterfaceLevel = .elevated })
        })
    }
}

extension View {
    /// Liquid Glass where the iPhone has it, and a blurred pill before iOS 26.
    @ViewBuilder
    func tunerGlass() -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26, *) {
            glassEffect(.regular.interactive(), in: .capsule)
        } else {
            tunerBlur()
        }
        #else
        tunerBlur()
        #endif
    }

    private func tunerBlur() -> some View {
        background(.regularMaterial, in: .capsule)
            .overlay { Capsule().strokeBorder(TunerStyle.edge, lineWidth: 1) }
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
    }
}

nonisolated extension Double {
    /// How many digits after the point this number needs, up to `most`.
    func tunerDigits(upTo most: Int) -> Int {
        (0..<most).first { abs(self - (self * pow(10, Double($0))).rounded() / pow(10, Double($0))) < pow(10, -Double(most)) / 2 } ?? most
    }

    /// "0.115 s": the number, then its unit when it has one.
    func tunerText(digits: ClosedRange<Int>, unit: String) -> String {
        let number = formatted(.number.precision(.fractionLength(digits)))
        return unit.isEmpty ? number : "\(number) \(unit)"
    }
}

/// hapcha's pad label: footnote semibold, uppercase, +5% tracking, 24 pt tall.
struct TunerLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .tracking(0.65)
            .textCase(.uppercase)
            .lineLimit(1)
            .foregroundStyle(TunerStyle.quiet)
            .frame(height: 24)
    }
}

/// What to do in a graph with no marks.
struct TunerHint: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(TunerStyle.quiet)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
    }
}

/// `ForEach`, with its rows made here, on the main actor. In an animation, SwiftUI can ask a
/// `ForEach` for a row on its own render thread. A closure that belongs to the main actor
/// stops the app there, so the one `ForEach` gets only hands over a row that is ready.
@MainActor
func tunerRows<Items: RandomAccessCollection, ID: Hashable, Row: View>(
    _ items: Items, id: KeyPath<Items.Element, ID>, @ViewBuilder row: (Items.Element) -> Row
) -> some View {
    ForEach(items.map { TunerRow(id: $0[keyPath: id], view: row($0)) }) { @Sendable in $0.view }
}

nonisolated struct TunerRow<ID: Hashable, Content>: Identifiable {
    let id: ID
    let view: Content
}

/// A grid in a firm frame, with square corners.
struct TunerGrid: View {
    let columns: Int
    let rows: Int

    var body: some View {
        Canvas { context, size in
            var lines = Path()
            for column in 1..<columns {
                let x = size.width * Double(column) / Double(columns)
                lines.move(to: CGPoint(x: x, y: 0))
                lines.addLine(to: CGPoint(x: x, y: size.height))
            }
            for row in 1..<rows {
                let y = size.height * Double(row) / Double(rows)
                lines.move(to: CGPoint(x: 0, y: y))
                lines.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(TunerStyle.gridFill))
            context.stroke(lines, with: .color(TunerStyle.gridLine), lineWidth: 1)
            let half = TunerStyle.gridBorderWidth / 2
            context.stroke(
                Path(CGRect(origin: .zero, size: size).insetBy(dx: half, dy: half)),
                with: .color(TunerStyle.gridBorder),
                lineWidth: TunerStyle.gridBorderWidth
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One look for every round icon button.
struct TunerCircleButton: View {
    let title: String
    let symbol: String
    var size: CGFloat = 48
    var fill = AnyShapeStyle(TunerStyle.edge)
    var ink = AnyShapeStyle(.primary)
    /// Moves the symbol toward its point, so a play triangle looks centered.
    var nudge: CGFloat = 0
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(size < 48 ? .headline : .title3)
                .offset(x: nudge)
                .foregroundStyle(ink)
                .frame(width: size, height: size)
                .background(fill, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(TunerPressStyle())
    }
}

/// A small press on every button in the sheet.
struct TunerPressStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(!isEnabled ? 0.3 : configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// A picture of a haptic: one bar for a tap, a wide one for a hold, with even gaps. It shows
/// the order and the strength. The Timeline shows the real times.
struct TunerMiniGraph: View {
    let events: [TunerEvent]

    var body: some View {
        Canvas { context, size in
            let units = events.reduce(-1) { $0 + ($1.kind == .tap ? 2 : 3) }
            guard units > 0 else {
                // an empty haptic: a gray line where the bars stand
                let line = CGRect(x: size.width * 0.15, y: size.height - 2, width: size.width * 0.7, height: 2)
                context.fill(Path(line), with: .color(TunerStyle.gridBorder))
                return
            }
            let unit = min(size.width / Double(units), size.height * 0.15)
            var x = (size.width - unit * Double(units)) / 2
            for event in events {
                let width = event.kind == .tap ? unit : unit * 2
                let height = max(2, event.intensity * size.height)
                let bar = CGRect(x: x, y: size.height - height, width: width, height: height)
                context.fill(Path(bar), with: .color(TunerStyle.color(event.kind)))
                x += width + unit
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Over the app

/// The app, with the tuner over it.
struct TunerHost: ViewModifier {
    /// The app's own button for a haptic. Nil in a sheet: the root view gave them.
    let button: (@MainActor (String) -> AnyView)?

    func body(content: Content) -> some View {
        content
            // room under the app's lists, so the pill does not cover the last row
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Color.clear
                    .frame(height: TunerStyle.pillHeight + 8)
                    .allowsHitTesting(false)
            }
            .overlay { TunerOverlay(model: .shared) }
            .onAppear {
                if let button { TunerModel.shared.button = button }
            }
    }
}

/// The pill, or the sheet it grows into.
struct TunerOverlay: View {
    let model: TunerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pillWidth: CGFloat = 96
    /// How far the app's tab bar reaches up from the bottom of the screen.
    @State private var barHeight: CGFloat = 0
    /// How far the finger pulled the sheet down. It stays when the sheet closes, so the sheet
    /// goes on from there into the pill.
    @State private var pull: CGFloat = 0
    /// How fast the finger threw the sheet, in sheets per second.
    @State private var throwSpeed: Double = 0

    var body: some View {
        GeometryReader { proxy in
            let safeBottom = proxy.safeAreaInsets.bottom
            // above the app's tab bar, never on it
            let pillGap = barHeight > 0 ? max(barHeight, safeBottom) + 8 : safeBottom + 8
            ZStack(alignment: .bottom) {
                // Under the sheet, and there at once: the sheet grows out of it and lands on it.
                if !model.isOpen {
                    TunerPill(model: model)
                        .padding(.bottom, pillGap - safeBottom)
                        .transition(reduceMotion ? .opacity : .identity)
                }

                // in its own stack: the morph needs the sheet's frame with no margin
                ZStack(alignment: .bottom) {
                    if model.isOpen {
                        TunerSheet(model: model, onPull: follow, onRelease: release)
                            .frame(maxWidth: 440)
                            .transition(TunerMorph(
                                model: model,
                                pill: CGSize(width: pillWidth, height: TunerStyle.pillHeight),
                                gap: pillGap - TunerStyle.margin,
                                pull: pull,
                                isFade: reduceMotion
                            ))
                    }
                }
                .padding(.horizontal, TunerStyle.margin)
                .padding(.top, 8)
                .padding(.bottom, TunerStyle.margin - safeBottom)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
            .animation(motion, value: model.isOpen)
            .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: barHeight)
        }
        // the pill's width for the haptic in the sheet, so the sheet knows where it lands
        .background {
            TunerPillLabel(model: model)
                .frame(maxWidth: TunerStyle.pillMaxWidth)
                .fixedSize()
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: {
                    pillWidth = min($0, TunerStyle.pillMaxWidth)
                }
                .hidden()
        }
        .onChange(of: model.isOpen) {
            guard model.isOpen else { return }
            throwSpeed = 0
            withAnimation(motion) { pull = 0 }
        }
        // a developer tool with fixed graphs: text grows, but not past the buttons
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .task { await followTabBar() }
    }

    /// It opens with a little life, and closes faster with none.
    private var motion: Animation {
        if reduceMotion { return .easeOut(duration: 0.2) }
        if model.isOpen { return .spring(duration: 0.4, bounce: 0.12) }
        let close = Spring(duration: 0.3, bounce: 0)
        return throwSpeed > 0 ? .interpolatingSpring(close, initialVelocity: throwSpeed) : .spring(close)
    }

    private func follow(_ distance: CGFloat) {
        pull = distance
    }

    /// The finger lifts: the sheet goes on down into the pill, or back up to its place.
    private func release(_ closes: Bool, _ speed: Double) {
        if closes {
            throwSpeed = speed
            model.close()
        } else {
            withAnimation(reduceMotion ? motion : .snappy) { pull = 0 }
        }
    }

    /// SwiftUI does not say where the app's tab bar is, and it can come and go. So look at
    /// it a few times a second while the tuner is there.
    private func followTabBar() async {
        while !Task.isCancelled {
            let height = TunerTabBar.height
            if height != barHeight { barHeight = height }
            try? await Task.sleep(for: .seconds(0.3))
        }
    }
}

/// Finds the app's tab bar on the screen.
@MainActor
enum TunerTabBar {
    /// From its top to the bottom of the screen. 0 with no tab bar at the bottom, and 0 when
    /// a sheet of the app covers it.
    static var height: CGFloat {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow), let root = window.rootViewController,
              root.presentedViewController == nil, let bar = find(in: root.view) else { return 0 }
        let frame = bar.convert(bar.bounds, to: window)
        // a hidden bar slides below the screen; on an iPad the bar is at the top
        guard frame.minY < window.bounds.maxY - 8, frame.midY > window.bounds.midY else { return 0 }
        return window.bounds.maxY - frame.minY
    }

    private static func find(in view: UIView) -> UITabBar? {
        guard !view.isHidden, view.alpha > 0.01 else { return nil }
        if let bar = view as? UITabBar { return bar }
        for child in view.subviews {
            if let bar = find(in: child) { return bar }
        }
        return nil
    }
}

/// The sheet grows out of the pill, and goes back into it.
struct TunerMorph: Transition {
    let model: TunerModel
    let pill: CGSize
    /// From the sheet's bottom edge up to the pill's.
    let gap: CGFloat
    let pull: CGFloat
    /// Reduce Motion: the sheet fades in its place.
    let isFade: Bool

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .modifier(TunerMorphEffect(
                model: model,
                shape: TunerMorphShape(progress: isFade || phase.isIdentity ? 1 : 0, pill: pill, gap: gap),
                pull: pull
            ))
            .opacity(isFade && !phase.isIdentity ? 0 : 1)
            // a tap on the pill opens the sheet again, also while it closes
            .allowsHitTesting(phase.isIdentity)
    }
}

/// The sheet at one moment between the pill and its full size. One number moves all of it, so
/// nothing is early or late, and it can turn around halfway.
struct TunerMorphEffect: ViewModifier, Animatable {
    let model: TunerModel
    var shape: TunerMorphShape
    var pull: CGFloat

    nonisolated var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(shape.progress, pull) }
        set {
            shape.progress = newValue.first
            pull = newValue.second
        }
    }

    func body(content: Content) -> some View {
        let progress = shape.progress
        content
            .environment(\.tunerHasLanded, progress > 0.98)
            // the sheet's top rides on the shape's top edge, and fits in its width
            .visualEffect { [shape] view, proxy in
                let frame = shape.frame(in: proxy.size)
                return view
                    .scaleEffect(min(1, frame.width / max(1, proxy.size.width)), anchor: .top)
                    .offset(y: frame.minY)
            }
            .opacity(shape.ramp(0.1, 0.6))
            .overlay {
                shape.stroke(TunerStyle.edge, lineWidth: 2)
                    .opacity(shape.ramp(0, 0.25))
                    .allowsHitTesting(false)
            }
            // the clip keeps the inner half of the line
            .clipShape(shape)
            .background {
                // from the pill's blur to the sheet's solid color
                shape.fill(.regularMaterial)
                shape.fill(TunerStyle.sheet.shadow(.drop(color: .black.opacity(0.16), radius: 20)))
                    .opacity(shape.ramp(0, 0.25))
            }
            .overlay {
                if progress <= 0.98 {
                    TunerFlyingName(model: model, shape: shape)
                }
            }
            .offset(y: pull * min(1, max(0, progress)))
    }
}

/// The pill's name on its way to the sheet's title, and back.
struct TunerFlyingName: View {
    let model: TunerModel
    let shape: TunerMorphShape

    /// The pill's text size next to the title's.
    private static let small: CGFloat = 15 / 17

    var body: some View {
        GeometryReader { proxy in
            let frame = shape.frame(in: proxy.size)
            let progress = min(1, max(0, shape.progress))
            let hasItem = model.item != nil
            // in the pill, the graph pushes the name to the right. In the title, the two
            // small arrows push it to the left.
            let x = mix(16, hasItem ? -TunerItemMenu.arrowsWidth / 2 - 2 : 0, progress)
            let y = mix(shape.pill.height / 2, TunerToolbar.middle, progress)
            // a long name gets as short as the title before the buttons show, so it is never
            // over them. The buttons are smaller while the sheet is narrow.
            let arrows = hasItem ? TunerItemMenu.arrowsWidth + 4 : 0
            let room = mix(
                (TunerStyle.pillMaxWidth - 64) / Self.small,
                max(0, (proxy.size.width - TunerToolbar.aroundName) * min(1, frame.width / max(1, proxy.size.width)) - arrows),
                shape.ramp(0, 0.2)
            )
            Text(model.item?.name ?? "Values")
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.middle)
                .overlay(alignment: .leading) {
                    TunerPillSymbol(model: model)
                        .scaleEffect(1 / Self.small)
                        .offset(x: -32 / Self.small)
                        .opacity(1 - shape.ramp(0, 0.3))
                }
                .frame(maxWidth: room)
                .fixedSize()
                .scaleEffect(mix(Self.small, 1, progress))
                .position(x: frame.midX + x, y: frame.minY + y)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func mix(_ from: CGFloat, _ to: CGFloat, _ progress: CGFloat) -> CGFloat {
        from + (to - from) * progress
    }
}

extension EnvironmentValues {
    /// The sheet has its full size, so its own title can take over from the flying name.
    var tunerHasLanded: Bool {
        get { self[TunerHasLandedKey.self] }
        set { self[TunerHasLandedKey.self] = newValue }
    }
}

nonisolated struct TunerHasLandedKey: EnvironmentKey {
    static let defaultValue = true
}

/// The pill's shape at 0, the sheet's at 1.
nonisolated struct TunerMorphShape: Shape {
    var progress: CGFloat
    let pill: CGSize
    let gap: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    /// Where the shape is, in a sheet of this size.
    func frame(in size: CGSize) -> CGRect {
        let up = max(0, progress)
        // wide first, then tall: the sheet's buttons have room sooner
        let across = progress < 1 ? 1 - (1 - up) * (1 - up) : progress
        let width = pill.width + (size.width - pill.width) * across
        let height = pill.height + (size.height - pill.height) * up
        return CGRect(x: (size.width - width) / 2, y: size.height - gap * (1 - up) - height, width: width, height: height)
    }

    /// 0 up to `start`, 1 from `end`, and even between them.
    func ramp(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
        min(1, max(0, (progress - start) / (end - start)))
    }

    func path(in rect: CGRect) -> Path {
        let frame = frame(in: rect.size).offsetBy(dx: rect.minX, dy: rect.minY)
        let round = min(1, max(0, progress))
        let top = pill.height / 2 + (40 - pill.height / 2) * round
        let bottom = pill.height / 2 + (48 - pill.height / 2) * round
        return UnevenRoundedRectangle(
            topLeadingRadius: top, bottomLeadingRadius: bottom, bottomTrailingRadius: bottom, topTrailingRadius: top,
            style: .continuous
        ).path(in: frame)
    }
}

/// The closed tuner: the last haptic the app played. It bumps when that one plays.
struct TunerPill: View {
    let model: TunerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: model.open) {
            TunerPillLabel(model: model)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .tunerGlass()
        .frame(maxWidth: TunerStyle.pillMaxWidth)
        // with Reduce Motion, it fades and does not grow
        .scaleEffect(model.playedAt == nil || reduceMotion ? 1 : 1.08)
        .opacity(model.playedAt != nil && reduceMotion ? 0.6 : 1)
        .animation(.snappy(duration: 0.2), value: model.playedAt == nil)
        .animation(.snappy(duration: 0.2), value: model.item)
        .accessibilityLabel("Tune \(model.item?.name ?? "values")")
    }
}

/// What the pill says, with the room around it.
struct TunerPillLabel: View {
    let model: TunerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                TunerPillSymbol(model: model)
                Text(model.item?.name ?? "Values")
            }
            .id(model.item)
            .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(.blurReplace))
        }
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
        .truncationMode(.middle)
        .padding(.horizontal, 16)
        .frame(height: TunerStyle.pillHeight)
    }
}

/// The haptic's small graph. With no haptic in the tuner, two sliders.
struct TunerPillSymbol: View {
    let model: TunerModel

    var body: some View {
        Group {
            if let item = model.item {
                TunerMiniGraph(events: model.sketch(named: item.name))
            } else {
                Image(systemName: "slider.horizontal.3")
            }
        }
        .frame(width: 24, height: 20)
    }
}

// MARK: - Sheet

/// One sheet over the app, laid out as hapcha's editor: a toolbar, the app's own button,
/// and the controls below. The app behind it stays live.
/// `TunerMorph` draws its shape, its edge and its shadow.
struct TunerSheet: View {
    let model: TunerModel
    /// The finger pulls the sheet down this far.
    let onPull: (CGFloat) -> Void
    /// The finger lifts: if the sheet closes, and how fast it was, in sheets per second.
    let onRelease: (_ closes: Bool, _ speed: Double) -> Void
    @State private var height: CGFloat = 1
    private static let pullStart: CGFloat = 8

    var body: some View {
        VStack(spacing: 0) {
            TunerToolbar(model: model)
                .gesture(pullDown)
            // on a short screen, such as an iPhone on its side, this part scrolls
            ViewThatFits(in: .vertical) {
                content
                ScrollView { content }
                    // a take needs every touch on the pad
                    .scrollDisabled(model.phase != .idle)
            }
        }
        .contentShape(TunerStyle.sheetShape)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .accessibilityAction(.escape) { model.close() }
        // a sheet of the app with the tuner in it can close with no tap on Close
        .onDisappear { model.endRecording() }
    }

    private var content: some View {
        VStack(spacing: 0) {
            TunerStage(model: model, name: model.item?.name)
                .id(model.item)
                .frame(minHeight: 88, idealHeight: 88, maxHeight: 160)
            TunerControls(model: model)
                // straight at the top: only the sheet has round corners, and it clips this
                .background { Rectangle().fill(TunerStyle.controls) }
                // on a small screen the button above gets smaller first
                .layoutPriority(1)
        }
    }

    private var pullDown: some Gesture {
        DragGesture(minimumDistance: Self.pullStart, coordinateSpace: .global)
            // from where the drag starts, so the sheet does not jump to the finger
            .onChanged { onPull(max(0, $0.translation.height - Self.pullStart)) }
            .onEnded { drag in
                let speed = min(8, max(0, drag.velocity.height / max(1, height)))
                onRelease(drag.predictedEndTranslation.height > 160, speed)
            }
    }
}

/// Close and Copy prompt, the haptic's name, Save.
struct TunerToolbar: View {
    let model: TunerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// From the sheet's top edge to the middle of the name.
    static let middle: CGFloat = 16 + 44 / 2
    /// Two round buttons with their gap. Each side has this much or more, so a long name gets
    /// shorter, and Save does not.
    static let side: CGFloat = 44 + 8 + 44
    /// From one side of the name to the other: the edges, the sides and the gaps.
    static let aroundName: CGFloat = (16 + side + 8) * 2

    var body: some View {
        // equal sides keep the name in the middle
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                TunerCircleButton(title: "Close", symbol: "chevron.down", size: 44, action: model.close)
                TunerCopyButton(model: model)
            }
            .frame(minWidth: Self.side, maxWidth: .infinity, alignment: .leading)
            TunerItemMenu(model: model)
                .layoutPriority(1)
            Button(action: model.save) {
                ZStack {
                    // the wider word sets the width, so the button does not change size
                    Text("Saved").hidden()
                    Text(model.showsSaved ? "Saved" : "Save")
                        .id(model.showsSaved)
                        .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(.blurReplace))
                }
                .animation(.snappy(duration: 0.2), value: model.showsSaved)
                .font(.headline)
                .foregroundStyle(.background)
                .padding(.horizontal, 20)
                .frame(height: 44)
                .background(.primary, in: .capsule)
                .contentShape(.capsule)
                .fixedSize()
            }
            .buttonStyle(TunerPressStyle())
            // pale: nothing to save. "Saved" stays dark while it shows.
            .disabled(!model.canSave && !model.showsSaved)
            .frame(minWidth: Self.side, maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .contentShape(.rect)
        .overlay(alignment: .top) {
            Capsule()
                .fill(TunerStyle.edge)
                .frame(width: 60, height: 4)
                .padding(.top, 6)
                .accessibilityHidden(true)
        }
    }
}

/// Copies a prompt for a coding AI, with the tuned values. A check mark says it is copied.
struct TunerCopyButton: View {
    let model: TunerModel
    /// Goes up with each copy, and starts the check mark's time again.
    @State private var copies = 0
    @State private var isCopied = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TunerCircleButton(title: isCopied ? "Copied" : "Copy prompt", symbol: isCopied ? "checkmark" : "doc.on.doc", size: 44, action: copy)
            .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
            .animation(.snappy(duration: 0.2), value: isCopied)
            .disabled(!model.canCopyPrompt)
            .task(id: copies) {
                guard copies > 0 else { return }
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                isCopied = false
            }
    }

    private func copy() {
        model.copyPrompt()
        isCopied = true
        copies += 1
    }
}

/// The haptic in the tuner, and a menu to change to another one. A dot marks a haptic with
/// a change that is not saved yet.
struct TunerItemMenu: View {
    let model: TunerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.tunerHasLanded) private var hasLanded
    static let arrowsWidth: CGFloat = 12

    var body: some View {
        if let current = model.item {
            Menu {
                section("Patterns", model.items.filter { if case .pattern = $0 { true } else { false } })
                section("System", model.items.filter { if case .system = $0 { true } else { false } })
                if model.isChanged(current) {
                    Section {
                        Button("Reset \(current.name)", systemImage: "arrow.counterclockwise", role: .destructive) {
                            model.reset(current)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(current.name)
                        .font(.headline)
                        .lineLimit(1)
                        // two long names can start the same
                        .truncationMode(.middle)
                        // the name from the pill is on its way
                        .opacity(hasLanded ? 1 : 0)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TunerStyle.quiet)
                        .frame(width: Self.arrowsWidth)
                        // as pale as the name during a take
                        .opacity(hasLanded ? (model.phase == .idle ? 1 : 0.3) : 0)
                        .animation(hasLanded ? .easeOut(duration: 0.15) : nil, value: hasLanded)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            // the same order when it opens up as when it opens down
            .menuOrder(.fixed)
            .tint(.primary)
            .disabled(model.phase != .idle)
            .accessibilityIdentifier("tuner.haptic")
        } else {
            Text("Values")
                .font(.headline)
                .opacity(hasLanded ? 1 : 0)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [TunerItem]) -> some View {
        if !items.isEmpty {
            Section(title) {
                tunerRows(items, id: \.self) { item in
                    let name = model.isUnsaved(item) ? "\(item.name) •" : item.name
                    Button {
                        // the sheet grows or shrinks to the other haptic's controls
                        withAnimation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0)) { model.select(item) }
                    } label: {
                        if item == model.item {
                            Label(name, systemImage: "checkmark")
                        } else {
                            Text(name)
                        }
                    }
                }
            }
        }
    }
}

/// The app's own button, live and up to twice its size. A tap does what it does in the app.
/// A haptic with no button shows its graph: a tap plays it.
struct TunerStage: View {
    let model: TunerModel
    let name: String?
    @Environment(\.displayScale) private var displayScale
    /// The button's own size. Zero: the app gave no button for this haptic.
    @State private var buttonSize = CGSize.zero
    /// The button has had time to show. Before that, the graph waits.
    @State private var isMeasured = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if let name {
                    if let button = model.button {
                        button(name)
                            .onGeometryChange(for: CGSize.self) { $0.size } action: { buttonSize = $0 }
                            // enough pixels, so it is sharp at the bigger size
                            .environment(\.displayScale, displayScale * max(1, scale(in: proxy.size)))
                            .scaleEffect(scale(in: proxy.size))
                            .accessibilityIdentifier("tuner.button")
                    }
                    if isMeasured, buttonSize == .zero {
                        Button("Play \(name)", action: model.playItem)
                            .buttonStyle(TunerGraphStyle(events: model.sketch(named: name)))
                            .accessibilityLabel("Play \(name)")
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        // during a take, the pad has the fingers
        .opacity(model.phase == .idle ? 1 : 0.3)
        .allowsHitTesting(model.phase == .idle)
        .overlay(alignment: .bottom) { TunerNotes(model: model) }
        .task {
            try? await Task.sleep(for: .seconds(0.05))
            isMeasured = true
        }
    }

    private func scale(in stage: CGSize) -> CGFloat {
        guard buttonSize.width > 0, buttonSize.height > 0 else { return 1 }
        return min(2, (stage.width - 48) / buttonSize.width, (stage.height - 48) / buttonSize.height)
    }
}

/// The haptic's graph as a button.
struct TunerGraphStyle: ButtonStyle {
    let events: [TunerEvent]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        TunerMiniGraph(events: events)
            .frame(width: 96, height: 64)
            .padding(16)
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// What can go wrong, under the button.
struct TunerNotes: View {
    let model: TunerModel

    var body: some View {
        if let error = model.saveError {
            note(error)
                .foregroundStyle(TunerStyle.warning)
        } else if !model.canPlay {
            note("No haptics on this device")
                .foregroundStyle(TunerStyle.quiet)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
            .allowsHitTesting(false)
    }
}

// MARK: - Controls

/// The lower part of the sheet: what you can change.
struct TunerControls: View {
    @Bindable var model: TunerModel

    var body: some View {
        VStack(spacing: 24) {
            switch model.item {
            case .pattern:
                Picker("Mode", selection: $model.mode) {
                    tunerRows(TunerMode.allCases, id: \.id) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .fixedSize(horizontal: false, vertical: true)
                .disabled(model.phase != .idle)

                switch model.mode {
                case .pad:
                    TunerPad(model: model)
                        // as tall as the Timeline's graphs, so the sheet stays still
                        .frame(height: 236)
                    TunerRecordBar(model: model)
                case .timeline:
                    TunerTimeline(model: model)
                }
            case .system:
                TunerSystemPicker(model: model)
            case nil:
                if model.specs.isEmpty {
                    Text("Nothing to tune. Say what to tune in .tuneHaptics(…), or fill the block in TuneHaptics.swift.")
                        .font(.subheadline)
                        .foregroundStyle(TunerStyle.quiet)
                }
            }

            tunerRows(model.shownSpecs, id: \.name) { spec in
                TunerNumberRow(model: model, spec: spec)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 32)
    }
}

/// Pick a system haptic and feel it. The row scrolls sideways. Only an impact has a
/// strength: iOS sets it for the other four.
struct TunerSystemPicker: View {
    let model: TunerModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let kinds: [TunerSystemHaptic.Kind] = [
        .impactLight, .impactMedium, .impactHeavy, .impactSoft, .impactRigid,
        .success, .warning, .error, .selection,
    ]

    var body: some View {
        if let pick = model.pick {
            VStack(spacing: 24) {
                ScrollViewReader { scroller in
                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            tunerRows(Self.kinds, id: \.self) { kind in
                                option(kind, isOn: kind == pick.kind)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .contentMargins(.horizontal, 24, for: .scrollContent)
                    .frame(height: 48)
                    // from edge to edge of the sheet
                    .padding(.horizontal, -24)
                    .onAppear { scroller.scrollTo(pick.kind, anchor: .center) }
                    .onChange(of: model.item) {
                        if let kind = model.pick?.kind { scroller.scrollTo(kind, anchor: .center) }
                    }
                    .onChange(of: pick.kind) {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { scroller.scrollTo(pick.kind, anchor: .center) }
                    }
                }
                // always there, so the row above stays under the finger
                TunerSliderRow(
                    title: "Strength", value: pick.intensity, range: 0...1,
                    note: pick.kind.isImpact ? nil : "Set by iOS"
                ) { value in
                    model.setPick { $0.intensity = value }
                } onRelease: {
                    model.flush()
                    model.playItem()
                }
                .disabled(!pick.kind.isImpact)
            }
            .animation(.snappy(duration: 0.25), value: pick.kind.isImpact)
        }
    }

    private func option(_ kind: TunerSystemHaptic.Kind, isOn: Bool) -> some View {
        Button {
            model.setPick { $0.kind = kind }
            model.playItem()
        } label: {
            Text(kind.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 20)
                .frame(height: 48)
                .foregroundStyle(isOn ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                .background(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(TunerStyle.sheet), in: .capsule)
                .overlay {
                    if !isOn { Capsule().strokeBorder(TunerStyle.edge, lineWidth: 1) }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(TunerPressStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A number from the app's code, under its haptic. When it is the gap between haptics, the
/// strip above it shows what the app plays, in order.
struct TunerNumberRow: View {
    let model: TunerModel
    let spec: TunerNumber

    private var value: Double { model.numbers[spec.name] ?? spec.value }

    /// The same number of digits for every step and for the start value.
    private var digits: ClosedRange<Int> {
        max(spec.step.tunerDigits(upTo: spec.digits), spec.value.tunerDigits(upTo: spec.digits))...spec.digits
    }

    var body: some View {
        VStack(spacing: 16) {
            if !spec.order.isEmpty {
                TunerOrderStrip(model: model, order: spec.order, gap: value.tunerText(digits: digits, unit: spec.unit))
            }
            TunerSliderRow(
                title: spec.title,
                value: value,
                range: spec.range,
                step: spec.step,
                digits: digits,
                unit: spec.unit,
                start: spec.value
            ) { value in
                model.setNumber(spec.name, to: value)
            } onRelease: {
                model.flush()
            }
        }
    }
}

/// Several haptics in a row, with the wait between each two. The ones that are not in the
/// tuner now are pale.
struct TunerOrderStrip: View {
    let model: TunerModel
    let order: [String]
    let gap: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            strip
            ScrollView(.horizontal) { strip }
                .scrollIndicators(.hidden)
        }
        .accessibilityElement()
        .accessibilityLabel("The app plays \(order.formatted(.list(type: .and))), \(gap) apart")
    }

    private var strip: some View {
        HStack(alignment: .top, spacing: 0) {
            tunerRows(order.indices, id: \.self) { index in
                if index > 0 { wait }
                haptic(order[index])
            }
        }
    }

    private func haptic(_ name: String) -> some View {
        VStack(spacing: 4) {
            TunerMiniGraph(events: model.sketch(named: name))
                .frame(width: 24, height: 36)
                .padding(.top, 12)
                .frame(width: 40, height: 48)
                .background(TunerStyle.sheet)
                .border(.primary, width: 1)
                .opacity(name == model.item?.name ? 1 : 0.4)
            Text(name)
                .font(.caption2)
                .foregroundStyle(name == model.item?.name ? AnyShapeStyle(.primary) : AnyShapeStyle(TunerStyle.quiet))
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: 64)
                .fixedSize()
        }
        .frame(width: 44)
    }

    private var wait: some View {
        VStack(spacing: 4) {
            Text(gap)
                .font(.caption2.monospaced())
                .fixedSize()
            TunerWaitArrow()
                .stroke(TunerStyle.quiet, lineWidth: 1)
                .frame(height: 8)
        }
        .foregroundStyle(TunerStyle.quiet)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: 48)
    }
}

/// An arrow with two heads, as wide as its place.
nonisolated struct TunerWaitArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        for (tip, back) in [(rect.minX, 4.0), (rect.maxX, -4.0)] {
            path.move(to: CGPoint(x: tip + back, y: rect.minY))
            path.addLine(to: CGPoint(x: tip, y: rect.midY))
            path.addLine(to: CGPoint(x: tip + back, y: rect.maxY))
        }
        return path
    }
}

/// A name, its value and a slider. Reset shows when the value is not the start value.
struct TunerSliderRow: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    /// The fewest and the most digits after the point in the value's text.
    let digits: ClosedRange<Int>
    /// After the value, such as "s".
    let unit: String
    let start: Double?
    /// Shows in place of the value, when the slider has no use now.
    let note: String?
    let onChange: (Double) -> Void
    let onRelease: () -> Void
    /// The slider's own place. It moves freely, and `value` gets it in whole steps.
    @State private var draft: Double

    init(
        title: String,
        value: Double,
        range: ClosedRange<Double>,
        step: Double = 0.01,
        digits: ClosedRange<Int> = 2...3,
        unit: String = "",
        start: Double? = nil,
        note: String? = nil,
        onChange: @escaping (Double) -> Void,
        onRelease: @escaping () -> Void = {}
    ) {
        self.title = title
        self.value = value
        self.range = range
        self.step = step
        self.digits = digits
        self.unit = unit
        self.start = start
        self.note = note
        self.onChange = onChange
        self.onRelease = onRelease
        _draft = State(initialValue: value)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                TunerLabel(title: title)
                Spacer()
                if let start, start != value {
                    Button("Reset \(title)", systemImage: "arrow.counterclockwise") {
                        onChange(start)
                    }
                    .labelStyle(.iconOnly)
                    .tint(.primary)
                    .frame(minWidth: 44, minHeight: 24)
                    .contentShape(.rect)
                }
                ZStack(alignment: .trailing) {
                    // the ends of the range set the width, so Reset does not move in a drag
                    Text(range.lowerBound.tunerText(digits: digits, unit: unit)).hidden()
                    Text(range.upperBound.tunerText(digits: digits, unit: unit)).hidden()
                    if let note {
                        Text(note).font(.subheadline)
                    } else {
                        Text(value.tunerText(digits: digits, unit: unit))
                    }
                }
                .font(TunerStyle.valueFont)
                .foregroundStyle(TunerStyle.quiet)
            }
            .frame(minHeight: 24)
            Slider(value: $draft, in: range) {
                Text(title)
            } onEditingChanged: { isEditing in
                if !isEditing { onRelease() }
            }
            .tint(.blue)
            .opacity(note == nil ? 1 : 0.4)
            .accessibilityIdentifier("tuner.slider.\(title)")
        }
        .onChange(of: draft) {
            // the draft only follows the value (a reset): keep the value as it is
            guard draft != value else { return }
            let stepped = min(max(draft.tunerRounded(to: step), range.lowerBound), range.upperBound)
            if stepped != value { onChange(stepped) }
        }
        .onChange(of: value) {
            // a reset from outside moves the slider
            if draft.tunerRounded(to: step) != value { draft = value }
        }
    }
}

// MARK: - Pad

/// The pad, as in hapcha: up is stronger, right is crisper. A touch plays at once.
/// The dots are the haptic's taps (small) and holds (big); they light up as they play.
struct TunerPad: View {
    let model: TunerModel

    private struct Touch {
        var startedAt: Date
        var location: CGPoint
        var intensity: Double
        var sharpness: Double
        /// Held long enough: it is a hold now.
        var isHold = false
    }

    @State private var touch: Touch?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var holdTask: Task<Void, Never>?

    /// The gutters hold the labels, as in hapcha: STRONG / WEAK above and below,
    /// ROUND / CRISP on the sides.
    private static let gutter = EdgeInsets(top: 24, leading: 24, bottom: 24, trailing: 24)

    var body: some View {
        GeometryReader { proxy in
            let plot = CGRect(
                x: Self.gutter.leading,
                y: Self.gutter.top,
                width: proxy.size.width - Self.gutter.leading - Self.gutter.trailing,
                height: proxy.size.height - Self.gutter.top - Self.gutter.bottom
            )
            ZStack(alignment: .topLeading) {
                TunerGrid(columns: 10, rows: 10)
                    .frame(width: plot.width, height: plot.height)
                    .overlay {
                        if model.phase == .recording {
                            Rectangle()
                                .stroke(.red, lineWidth: 2)
                        } else if model.phase == .idle, model.events.isEmpty, touch == nil {
                            TunerHint(text: "Tap Record, then tap here")
                        }
                    }
                    .offset(x: plot.minX, y: plot.minY)
                labels
                TunerPadDots(model: model, plot: plot)
                if let touch {
                    // it grows past the finger and turns orange the moment it is a hold
                    Circle()
                        .stroke(touch.isHold ? AnyShapeStyle(TunerStyle.hold) : AnyShapeStyle(.primary),
                                lineWidth: touch.isHold ? 4 : 2)
                        .frame(width: touch.isHold ? 72 : 44, height: touch.isHold ? 72 : 44)
                        .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: touch.isHold)
                        .position(touch.location)
                        .allowsHitTesting(false)
                }
                countIn
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(.rect)
            .gesture(touchGesture(in: plot))
        }
        .accessibilityElement()
        .accessibilityLabel("Pad")
        .accessibilityIdentifier("tuner.pad")
        .accessibilityHint("Touch higher for a stronger tap, farther right for a crisper one. Keep your finger down to make a hold.")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    private func values(at point: CGPoint, in plot: CGRect) -> (intensity: Double, sharpness: Double) {
        let sharpness = (point.x - plot.minX) / plot.width
        let intensity = (plot.maxY - point.y) / plot.height
        return (min(max(intensity, 0.05), 1), min(max(sharpness, 0), 1))
    }

    /// Values come from where the finger lands, as a tap does in hapcha.
    private func touchGesture(in plot: CGRect) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { drag in
                guard touch == nil else { return }
                let (intensity, sharpness) = values(at: drag.startLocation, in: plot)
                touch = Touch(startedAt: drag.time, location: drag.startLocation, intensity: intensity, sharpness: sharpness)
                model.padDown(intensity: intensity, sharpness: sharpness)
                holdTask = Task {
                    try? await Task.sleep(for: .seconds(TunerModel.buzzDelay))
                    guard !Task.isCancelled else { return }
                    model.padHoldBegan(intensity: intensity, sharpness: sharpness)
                    try? await Task.sleep(for: .seconds(TunerModel.holdThreshold - TunerModel.buzzDelay))
                    guard !Task.isCancelled else { return }
                    touch?.isHold = true
                }
            }
            .onEnded { drag in
                holdTask?.cancel()
                holdTask = nil
                if let touch {
                    model.padUp(
                        startedAt: touch.startedAt, endedAt: drag.time,
                        intensity: touch.intensity, sharpness: touch.sharpness
                    )
                }
                touch = nil
            }
    }

    private var labels: some View {
        ZStack {
            VStack(spacing: 0) {
                TunerLabel(title: "Strong")
                Spacer()
                TunerLabel(title: "Weak")
            }
            HStack(spacing: 0) {
                TunerLabel(title: "Round")
                    .fixedSize()
                    .rotationEffect(.degrees(-90))
                    .frame(width: Self.gutter.leading)
                Spacer()
                TunerLabel(title: "Crisp")
                    .fixedSize()
                    .rotationEffect(.degrees(90))
                    .frame(width: Self.gutter.trailing)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var countIn: some View {
        Group {
            if case .countingIn(let beat) = model.phase {
                Text("\(beat)")
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .contentTransition(reduceMotion ? .opacity : .numericText(countsDown: true))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.snappy, value: model.phase)
        .allowsHitTesting(false)
    }
}

/// The haptic's dots on the pad, with a dotted line from each one to the next, as in hapcha.
/// During a take, the take's dots. While the haptic plays, the line fills in at its speed, a
/// tap presses in, and an outline goes around a hold until it lets go.
struct TunerPadDots: View {
    let model: TunerModel
    let plot: CGRect
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let line = StrokeStyle(lineWidth: 4, lineCap: .round, dash: [0, 10])

    var body: some View {
        let marks = (model.phase == .idle ? model.events : model.take).sorted { $0.time < $1.time }
        TimelineView(.animation(paused: model.playedAt == nil)) { context in
            let now = model.playedAt.map { context.date.timeIntervalSince($0) }
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    drawLine(through: marks, at: now, in: context)
                }
                tunerRows(marks, id: \.id) { mark in
                    let size = TunerPadPlayback.diameter(of: mark)
                    Circle()
                        .fill(TunerStyle.color(mark.kind))
                        .stroke(TunerStyle.sheet, lineWidth: 2)
                        .frame(width: size, height: size)
                        .scaleEffect(press(of: mark, at: now))
                        .position(point(of: mark))
                }
                Canvas { context, _ in
                    guard let now else { return }
                    for mark in marks { drawOutline(of: mark, at: now, in: context) }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func point(of mark: TunerEvent) -> CGPoint {
        CGPoint(x: plot.minX + mark.sharpness * plot.width, y: plot.maxY - mark.intensity * plot.height)
    }

    private func press(of mark: TunerEvent, at now: Double?) -> CGFloat {
        guard let now, mark.kind == .tap, !reduceMotion else { return 1 }
        return TunerPadPlayback.press(age: now - mark.time)
    }

    private func drawLine(through marks: [TunerEvent], at now: Double?, in context: GraphicsContext) {
        guard var last = marks.first else { return }
        // a hold keeps the line until it lets go
        var leaves = last.end
        for mark in marks.dropFirst() {
            let lands = max(mark.time, leaves)
            var hop = Path()
            hop.move(to: point(of: last))
            hop.addLine(to: point(of: mark))
            context.stroke(hop, with: .style(.primary.opacity(0.28)), style: Self.line)
            if let now, now > leaves {
                let passed = lands > leaves ? min(1, (now - leaves) / (lands - leaves)) : 1
                context.stroke(hop.trimmedPath(from: 0, to: passed), with: .style(.primary), style: Self.line)
            }
            last = mark
            leaves = max(lands, mark.end)
        }
    }

    private func drawOutline(of mark: TunerEvent, at now: Double, in context: GraphicsContext) {
        guard let outline = TunerPadPlayback.outline(of: mark, age: now - mark.time) else { return }
        let size = TunerPadPlayback.diameter(of: mark) * press(of: mark, at: now)
        var ring = Path()
        ring.addArc(
            center: point(of: mark), radius: (size + outline.width) / 2,
            startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * outline.progress), clockwise: false
        )
        context.stroke(ring, with: .style(.primary.opacity(outline.opacity)), lineWidth: outline.width)
    }
}

/// How a mark on the pad looks, by how long ago it started to play. The times are hapcha's.
nonisolated enum TunerPadPlayback {
    private static let pressIn = 0.05
    private static let pressBack = 0.15
    /// How long a tap's outline stays whole.
    private static let tapBeat = 0.15
    private static let fade = 0.12

    static func diameter(of mark: TunerEvent) -> CGFloat {
        mark.kind == .tap ? 16 : 24
    }

    /// A tap's dot presses in fast, then springs back. 1 at rest.
    static func press(age: Double) -> CGFloat {
        guard age >= 0, age < pressIn + pressBack else { return 1 }
        let depth = age < pressIn ? age / pressIn : 1 - (age - pressIn) / pressBack
        return 1 - 0.15 * depth
    }

    /// A hold's outline closes when the hold lets go. A tap's is whole at once. Then it fades.
    static func outline(of mark: TunerEvent, age: Double) -> (progress: Double, width: CGFloat, opacity: Double)? {
        let length = mark.kind == .tap ? tapBeat : mark.duration
        guard age >= 0, age < length + fade else { return nil }
        let progress = mark.kind == .tap || age >= length ? 1 : age / length
        return (progress, 4, min(1, 1 - (age - length) / fade))
    }
}

/// Record or Stop, Undo after a take, and Play.
struct TunerRecordBar: View {
    let model: TunerModel

    var body: some View {
        HStack(spacing: 12) {
            TunerCircleButton(
                title: title,
                symbol: symbol,
                fill: model.phase == .idle ? AnyShapeStyle(.red) : AnyShapeStyle(.primary),
                ink: model.phase == .idle ? AnyShapeStyle(.white) : AnyShapeStyle(.background),
                action: model.toggleRecording
            )
            if model.phase == .idle, model.undoEvents != nil {
                TunerCircleButton(title: "Undo", symbol: "arrow.uturn.backward", action: model.undo)
            }
            Spacer()
            TunerPlayButton(model: model)
        }
    }

    private var title: String {
        switch model.phase {
        case .idle: "Record"
        case .countingIn: "Cancel"
        case .recording: "Stop"
        }
    }

    private var symbol: String {
        switch model.phase {
        case .idle: "record.circle"
        case .countingIn: "xmark"
        case .recording: "stop.fill"
        }
    }
}

struct TunerPlayButton: View {
    let model: TunerModel

    var body: some View {
        TunerCircleButton(title: "Play", symbol: "play.fill", nudge: 1, action: model.playItem)
            .disabled(model.phase != .idle)
    }
}

// MARK: - Timeline

/// Strength and sharpness over time, with the picked mark's values.
struct TunerTimeline: View {
    let model: TunerModel

    var body: some View {
        VStack(spacing: 0) {
            lane(.intensity)
                .padding(.bottom, 12)
            lane(.sharpness)
                // room for a dot at 0
                .padding(.bottom, 24)
            HStack(spacing: 12) {
                if let event = model.selected {
                    TunerCircleButton(
                        title: "Delete", symbol: "trash",
                        fill: AnyShapeStyle(.red.opacity(0.14)), ink: AnyShapeStyle(TunerStyle.warning)
                    ) {
                        model.delete(event.id)
                    }
                }
                Spacer()
                // not where Delete was, so a second tap there does not undo
                if model.undoEvents != nil {
                    TunerCircleButton(title: "Undo", symbol: "arrow.uturn.backward", action: model.undo)
                }
                TunerPlayButton(model: model)
            }
        }
    }

    private func lane(_ value: TunerValue) -> some View {
        // 8 pt: room for a dot at full value
        VStack(spacing: 8) {
            HStack {
                TunerLabel(title: value.title)
                Spacer()
                if let event = model.selected {
                    Text(event.value(value).tunerText(digits: 2...2, unit: ""))
                        .font(TunerStyle.valueFont)
                        .foregroundStyle(TunerStyle.quiet)
                }
            }
            // the same with and without a value, so the graph stays still
            .frame(height: 24)
            TunerLane(model: model, value: value)
                .frame(height: 80)
        }
    }
}

/// The boxes of a lane's grid, all the same size: three for each tick of time, five for the
/// value. Full value is the top edge. One column before 0 s is free, so a dot at 0 s is not
/// cut off.
nonisolated struct TunerLaneCells {
    let width: CGFloat
    let columns: Int
    /// Where the marks are: from 0 s to the span, and from 0 to full value.
    let plot: CGSize

    static let rows = 5

    init(size: CGSize, span: Double, tick: Double) {
        columns = Int((span / tick).rounded()) * 3 + 1
        width = size.width / CGFloat(columns)
        plot = CGSize(width: max(1, size.width - width), height: max(1, size.height))
    }
}

/// One lane of the timeline: strength or sharpness over time. Drag a mark to change it.
struct TunerLane: View {
    let model: TunerModel
    let value: TunerValue
    /// The mark as it was when the drag started.
    @State private var dragStart: TunerEvent?
    /// The finger moved far enough to be a drag. A touch alone only picks the mark.
    @State private var dragMoved = false

    /// Half a dot. A dot at full value or at 0 goes over the edge by this much, as on the pad.
    private static let dotRoom: CGFloat = 12
    /// A finger can take a hold's length handle from this far past the bar.
    private static let handleReach: CGFloat = 10

    var body: some View {
        GeometryReader { proxy in
            let cells = TunerLaneCells(size: proxy.size, span: model.span, tick: model.tick)
            let size = cells.plot
            ZStack(alignment: .topLeading) {
                // its own layer: around the marks, it makes a single mark as wide as the lane
                // for VoiceOver
                Color.clear
                    .contentShape(Rectangle().inset(by: -Self.dotRoom))
                    .onTapGesture(count: 2) { location in
                        guard value == .intensity else { return }
                        let time = min(max(0, location.x / size.width), 1) * model.span
                        model.addTap(at: time, intensity: min(max(0, 1 - location.y / size.height), 1))
                    }
                    .accessibilityHidden(true)
                tunerRows(model.events, id: \.id) { event in
                    mark(event, in: size)
                }
                TunerPlayhead(model: model, size: size)
            }
            .frame(width: size.width, height: size.height)
            .offset(x: cells.width)
        }
        .background {
            TunerLaneGrid(span: model.span, tick: model.tick)
        }
        .overlay {
            if value == .intensity, model.events.isEmpty {
                TunerHint(text: "Double-tap to add a tap")
                    // VoiceOver's way to add one: there is no place to point at
                    .accessibilityLabel("Add a tap")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction {
                        model.addTap(at: 0, intensity: 0.5)
                        AccessibilityNotification.Announcement("Added").post()
                    }
            }
        }
    }

    @ViewBuilder
    private func mark(_ event: TunerEvent, in size: CGSize) -> some View {
        let x = event.time / model.span * size.width
        let height = max(4, event.value(value) * size.height)
        let isSelected = model.selection == event.id
        let color = TunerStyle.color(event.kind)

        Group {
            if event.kind == .tap {
                describe(
                    ZStack(alignment: .top) {
                        Rectangle()
                            .fill(color)
                            .frame(width: 4, height: height)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                        handle(isSelected: isSelected)
                            .offset(y: size.height - height - Self.dotRoom)
                    }
                    .frame(width: 32, height: size.height)
                    .padding(.vertical, Self.dotRoom)
                    .contentShape(.rect),
                    as: event
                )
                .position(x: x, y: size.height / 2)
            } else {
                let width = max(8, event.duration / model.span * size.width)
                describe(
                    ZStack(alignment: .topTrailing) {
                        Rectangle()
                            .fill(color)
                            .frame(width: width, height: height)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                            .overlay(alignment: .bottom) {
                                if isSelected {
                                    Rectangle()
                                        .stroke(.primary, lineWidth: 2)
                                        .frame(width: width, height: height)
                                }
                            }
                        lengthHandle(event, barWidth: width, in: size)
                            .offset(x: Self.handleReach, y: size.height - height / 2 - 22)
                    }
                    .frame(width: width, height: size.height)
                    .contentShape(.rect),
                    as: event
                )
                .position(x: x + width / 2, y: size.height / 2)
            }
        }
        .gesture(moveGesture(event, in: size))
    }

    /// What VoiceOver says and does for a mark. Before `.position`, which makes a view as big
    /// as the lane.
    private func describe(_ mark: some View, as event: TunerEvent) -> some View {
        mark
            .accessibilityElement()
            .accessibilityLabel(model.label(for: event))
            .accessibilityValue("\(value.title) \(event.value(value).formatted(.percent.precision(.fractionLength(0))))")
            .accessibilityAddTraits(model.selection == event.id ? .isSelected : [])
            .accessibilityAdjustableAction { direction in
                model.update(event.id) { mark in
                    mark.setValue(value, to: mark.value(value) + (direction == .increment ? 0.05 : -0.05))
                }
            }
            .accessibilityAction { model.selection = event.id }
            .accessibilityAction(named: "Earlier") { move(event, by: -0.02) }
            .accessibilityAction(named: "Later") { move(event, by: 0.02) }
            .accessibilityAction(named: "Delete") {
                model.delete(event.id)
                AccessibilityNotification.Announcement("Deleted").post()
            }
    }

    /// VoiceOver's way to drag a mark sideways. It says the new time.
    private func move(_ event: TunerEvent, by change: Double) {
        let time = max(0, event.time + change).tunerRounded(to: 0.01)
        model.update(event.id) { $0.time = time }
        model.fitSpan()
        model.playCurrent()
        AccessibilityNotification.Announcement(time.tunerText(digits: 2...2, unit: "s")).post()
    }

    /// The same dot as on the pad. The picked one has a ring.
    private func handle(isSelected: Bool) -> some View {
        Circle()
            .fill(TunerStyle.tap)
            .stroke(TunerStyle.sheet, lineWidth: 2)
            .frame(width: 16, height: 16)
            .frame(width: 24, height: 24)
            .overlay {
                if isSelected {
                    Circle().strokeBorder(.primary, lineWidth: 2)
                }
            }
    }

    /// The right edge of a hold: drag to change how long it lasts.
    private func lengthHandle(_ event: TunerEvent, barWidth: CGFloat, in size: CGSize) -> some View {
        Capsule()
            .fill(.background)
            // inside the bar, also when the hold is weak
            .frame(width: 4, height: max(0, min(16, event.value(value) * size.height - 4)))
            .padding(.trailing, 4 + Self.handleReach)
            // at most half of a short bar, so the other half still moves the hold
            .frame(width: min(22, barWidth / 2) + Self.handleReach, height: 44, alignment: .trailing)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        if dragStart == nil {
                            dragStart = event
                            model.selection = event.id
                        }
                        guard let start = dragStart, isDrag(drag) else { return }
                        let change = drag.translation.width / size.width * model.span
                        model.update(event.id) { mark in
                            mark.duration = min(max(0.02, start.duration + change), model.span - mark.time).tunerRounded(to: 0.01)
                        }
                    }
                    .onEnded { _ in
                        endDrag()
                    }
            )
            .accessibilityHidden(true)
    }

    private func moveGesture(_ event: TunerEvent, in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { drag in
                if dragStart == nil {
                    dragStart = event
                    model.selection = event.id
                }
                guard let start = dragStart, isDrag(drag) else { return }
                let timeChange = drag.translation.width / size.width * model.span
                let valueChange = -drag.translation.height / size.height
                model.update(event.id) { mark in
                    mark.time = min(max(0, start.time + timeChange), model.span - mark.duration).tunerRounded(to: 0.01)
                    mark.setValue(value, to: start.value(value) + valueChange)
                }
            }
            .onEnded { _ in
                endDrag()
            }
    }

    private func isDrag(_ drag: DragGesture.Value) -> Bool {
        if !dragMoved, hypot(drag.translation.width, drag.translation.height) > 2 { dragMoved = true }
        return dragMoved
    }

    private func endDrag() {
        dragStart = nil
        if dragMoved { model.fitSpan() }
        dragMoved = false
        model.flush()
        model.playCurrent()
    }
}

/// The lane's frame and its boxes.
struct TunerLaneGrid: View {
    let span: Double
    let tick: Double

    var body: some View {
        GeometryReader { proxy in
            TunerGrid(
                columns: TunerLaneCells(size: proxy.size, span: span, tick: tick).columns,
                rows: TunerLaneCells.rows
            )
        }
    }
}

/// A red line that runs across the lane while the haptic plays.
struct TunerPlayhead: View {
    let model: TunerModel
    let size: CGSize

    var body: some View {
        TimelineView(.animation(paused: model.playedAt == nil)) { context in
            if let start = model.playedAt {
                let time = context.date.timeIntervalSince(start)
                if time >= 0, time <= model.length + 0.05 {
                    Rectangle()
                        .fill(.red)
                        .frame(width: 2, height: size.height)
                        .offset(x: time / model.span * size.width)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#endif
