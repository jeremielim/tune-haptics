import SwiftUI
import Testing
@testable import TuneHaptics

/// Undo after Delete stays until something changes.
@MainActor
struct TunerUndoTests {
    @Test func aMoveThatChangesNothingKeepsUndo() throws {
        TuneHaptics.configure(patterns: ["undoTest": [
            .tap(at: 0, intensity: 1, sharpness: 0.5), .tap(at: 0.2, intensity: 1, sharpness: 0.5),
        ]])
        let model = TunerModel()
        // the file of an earlier run can have other values
        model.select(.pattern("undoTest"))
        model.reset(.pattern("undoTest"))
        try #require(model.events.count == 2)

        model.delete(model.events[1].id)
        let first = model.events[0].id
        model.update(first) { $0.time = 0 }
        #expect(model.undoEvents != nil, "the mark is at 0 s already")
        model.update(first) { $0.time = 0.1 }
        #expect(model.undoEvents == nil)
    }
}
