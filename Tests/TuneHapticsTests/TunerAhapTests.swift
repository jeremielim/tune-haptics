import Foundation
import Testing
@testable import TuneHaptics

/// The tuner starts from the taps and holds of an `.ahap` file.
struct TunerAhapTests {
    @Test func readsTapsAndHoldsInTimeOrder() throws {
        let ahap = """
        {"Version": 1.0, "Metadata": {"Project": "Posts"}, "Pattern": [
          {"Event": {"Time": 0.28, "EventType": "HapticContinuous", "EventDuration": 0.08,
            "EventParameters": [{"ParameterID": "HapticIntensity", "ParameterValue": 0.5},
                                {"ParameterID": "HapticSharpness", "ParameterValue": 0.2}]}},
          {"Event": {"Time": 0, "EventType": "HapticTransient",
            "EventParameters": [{"ParameterID": "HapticIntensity", "ParameterValue": 0.6},
                                {"ParameterID": "HapticSharpness", "ParameterValue": 0.3}]}}
        ]}
        """
        let events = try #require(TunerAhap.events(in: Data(ahap.utf8)))
        #expect(events.map(\.kind) == [.tap, .hold])
        #expect(events.map(\.time) == [0, 0.28])
        #expect(events.map(\.duration) == [0, 0.08])
        #expect(events.map(\.intensity) == [0.6, 0.5])
        #expect(events.map(\.sharpness) == [0.3, 0.2])
    }

    @Test func leavesOutSoundsAndCurves() throws {
        let ahap = """
        {"Pattern": [
          {"Event": {"Time": 0, "EventType": "AudioCustom", "EventWaveformPath": "sent.wav"}},
          {"ParameterCurve": {"ParameterID": "HapticIntensityControl", "Time": 0,
            "ParameterCurveControlPoints": [{"Time": 0, "ParameterValue": 1}]}},
          {"Event": {"Time": 0.1, "EventType": "HapticTransient"}}
        ]}
        """
        let events = try #require(TunerAhap.events(in: Data(ahap.utf8)))
        #expect(events.count == 1)
        // a value the event does not set
        #expect(events[0].intensity == 1)
        #expect(events[0].sharpness == 0.5)
    }

    @Test func aFileWithNoHapticIsNotAPattern() {
        #expect(TunerAhap.events(in: Data("{\"Pattern\": []}".utf8)) == nil)
        #expect(TunerAhap.events(in: Data("not JSON".utf8)) == nil)
    }
}
