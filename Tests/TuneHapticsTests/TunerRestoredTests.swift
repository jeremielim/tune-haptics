import Foundation
import Testing
@testable import TuneHaptics

/// A new build keeps the tuning of each haptic whose code did not change.
struct TunerRestoredTests {
    private static func tap(_ intensity: Double) -> [TunerEvent] {
        [.tap(at: 0, intensity: intensity, sharpness: 0.5)]
    }

    private static let setup = TunerSetup(
        start: ["like": tap(0.6), "sent": tap(0.5)],
        system: ["bookmark": .selection],
        numbers: [TunerNumber("landGap", 0.1, in: 0.02...0.4)],
        ahap: ["like", "sent"]
    )

    /// `like` is saved. `sent`, `bookmark` and `landGap` are changed, with no Save.
    private static func file(likeDraft: [TunerEvent] = tap(0.55)) -> TunerFile {
        let now = Date(timeIntervalSince1970: 1_000)
        return TunerFile(
            app: "com.example.app", start: setup.startValues, wroteAt: now,
            saved: .init(at: now, times: ["like": now], changed: ["like"], values: TunerValues(haptics: ["like": tap(0.55)])),
            draft: TunerValues(haptics: ["like": likeDraft, "sent": tap(0.9)], system: ["bookmark": .success], numbers: ["landGap": 0.3]),
            unsaved: ["bookmark", "landGap", "sent"], ahap: ["like", "sent"]
        )
    }

    @Test func theSameCodeKeepsEverything() {
        let restored = TunerRestored(Self.file(), into: Self.setup)
        #expect(TunerEvent.isSame(restored.values.haptics["like"], Self.tap(0.55)))
        #expect(restored.saved?.changed == ["like"])
        #expect(!restored.isFileOld)
    }

    /// The script wrote `like.ahap` and the app was built again.
    @Test func aSaveInTheCodeKeepsTheOtherChanges() {
        var setup = Self.setup
        setup.start["like"] = Self.tap(0.55)
        let restored = TunerRestored(Self.file(), into: setup)
        #expect(TunerEvent.isSame(restored.values.haptics["sent"], Self.tap(0.9)))
        #expect(restored.values.system["bookmark"] == .success)
        #expect(restored.values.numbers["landGap"] == 0.3)
        // the Save is in the code, so it does not wait any more
        #expect(restored.saved == nil)
        #expect(restored.isFileOld)
    }

    @Test func aChangeAfterTheSaveStaysToo() {
        var setup = Self.setup
        setup.start["like"] = Self.tap(0.55)
        let restored = TunerRestored(Self.file(likeDraft: Self.tap(0.7)), into: setup)
        #expect(TunerEvent.isSame(restored.values.haptics["like"], Self.tap(0.7)))
    }

    /// The person changed `like.ahap` by hand: the code wins, for that haptic only.
    @Test func aNewValueInTheCodeWins() {
        var setup = Self.setup
        setup.start["like"] = Self.tap(0.83)
        let restored = TunerRestored(Self.file(), into: setup)
        #expect(TunerEvent.isSame(restored.values.haptics["like"], Self.tap(0.83)))
        #expect(TunerEvent.isSame(restored.values.haptics["sent"], Self.tap(0.9)))
        #expect(restored.saved == nil)
    }

    @Test func aNewHapticKeepsTheOthers() {
        var setup = Self.setup
        setup.system["error"] = .error
        let restored = TunerRestored(Self.file(), into: setup)
        #expect(TunerEvent.isSame(restored.values.haptics["sent"], Self.tap(0.9)))
        #expect(restored.values.system["error"] == .error)
        #expect(restored.saved?.changed == ["like"])
    }

    @Test func aNumberStaysInItsNewRange() {
        var setup = Self.setup
        setup.numbers = [TunerNumber("landGap", 0.1, in: 0.02...0.2)]
        #expect(TunerRestored(Self.file(), into: setup).values.numbers["landGap"] == 0.2)
    }

    /// Two Saves in one second have two times in the file.
    @Test func theFileKeepsPartsOfASecond() throws {
        var file = Self.file()
        file.saved?.at = Date(timeIntervalSince1970: 1_000.25)
        let data = try TunerFile.encoder.encode(file)
        #expect(String(decoding: data, as: UTF8.self).contains("1970-01-01T00:16:40.250Z"))
        let back = try TunerFile.decoder.decode(TunerFile.self, from: data)
        #expect(abs(try #require(back.saved).at.timeIntervalSince1970 - 1_000.25) < 0.001)
    }
}

/// Copy prompt: text that a coding AI can act on.
struct TunerPromptTests {
    private let setup = TunerSetup(
        start: ["like": [.tap(at: 0, intensity: 0.6, sharpness: 0.3)], "knock": [.tap(at: 0, intensity: 1, sharpness: 1)]],
        system: ["bookmark": .selection],
        numbers: [TunerNumber("landGap", 0.1, in: 0.02...0.4)],
        ahap: ["like"]
    )

    @Test func itHasOnlyWhatChanged() throws {
        let values = TunerValues(
            haptics: ["like": [.tap(at: 0, intensity: 0.55, sharpness: 0.3)], "knock": setup.start["knock"] ?? []],
            system: ["bookmark": .selection], numbers: ["landGap": 0.13]
        )
        let text = TunerPrompt.text(for: values, in: setup)
        #expect(text.contains("Change `like.ahap`"))
        #expect(text.contains("`landGap`: a number"))
        #expect(text.contains("0.55"))
        #expect(text.contains("0.13"))
        #expect(!text.contains("knock"))
        #expect(!text.contains("bookmark"))
        // the values are JSON
        let json = try #require(text.split(separator: "```json\n").last?.split(separator: "\n```").first)
        let back = try TunerFile.decoder.decode(TunerValues.self, from: Data(json.utf8))
        #expect(back.numbers == ["landGap": 0.13])
    }

    @Test func withNoChangeThereIsNoPrompt() {
        #expect(TunerPrompt.text(for: setup.startValues, in: setup).isEmpty)
    }
}
