import XCTest

final class TunerRecordTests: XCTestCase {
    /// A take on the pad: Record, one tap and one hold, auto-stop, Save.
    @MainActor
    func testRecordATakeThenSave() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh"]
        app.launch()

        app.buttons["Record"].tap()
        XCTAssertTrue(app.buttons["Cancel"].exists, "count-in shows Cancel")
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 3), "the take starts after 3 · 2 · 1")
        attach(app, "1 recording")

        let pad = app.descendants(matching: .any)["tuner.pad"]
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.2)).tap()
        pad.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.7)).press(forDuration: 0.2)

        // the take stops by itself 1.5 s after the last touch
        XCTAssertTrue(app.buttons["Record"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["Undo"].exists)
        attach(app, "2 after the take")

        app.buttons["Timeline"].tap()
        XCTAssertFalse(app.buttons["Delete"].exists, "no mark is picked")
        app.descendants(matching: .any)["Tap 1"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.descendants(matching: .any)["Hold 1"].firstMatch.exists, "a short press is a hold")
        XCTAssertFalse(app.descendants(matching: .any)["Tap 2"].firstMatch.exists)
        XCTAssertGreaterThan(
            app.descendants(matching: .any)["Hold 1"].firstMatch.frame.minX,
            app.descendants(matching: .any)["Tap 1"].firstMatch.frame.maxX, "the take keeps the rhythm"
        )
        attach(app, "3 timeline")

        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 2), "the button says Saved")
        attach(app, "8 saved")
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 4), "then it says Save again")
        XCTAssertTrue(app.buttons["Save"].isEnabled, "a pattern from a file can be saved again: save-ahap.sh can ask for it")
        XCTAssertTrue(app.buttons["Close"].exists, "the sheet stays open")
    }

    /// Several haptics: the pill follows the app, the sheet shows the app's own button, and a
    /// number sits under its haptic.
    @MainActor
    func testSystemHapticAndNumber() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-fresh"]
        app.launch()

        // the closed tuner follows the haptic the app played last
        app.buttons["Bookmark"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Remove bookmark"].waitForExistence(timeout: 2))
        let pill = app.buttons["Tune bookmark"]
        XCTAssertTrue(pill.waitForExistence(timeout: 2), "the pill shows the system haptic the app played")
        pill.tap()

        XCTAssertTrue(app.buttons["Selection"].waitForExistence(timeout: 2), "a system haptic shows the nine to pick from")
        XCTAssertFalse(app.buttons["Record"].exists, "no pad for a system haptic")
        XCTAssertTrue(app.buttons["Selection"].isSelected)
        XCTAssertFalse(app.sliders["tuner.slider.Strength"].isEnabled, "iOS sets the strength of this one")
        XCTAssertFalse(app.buttons["Save"].isEnabled, "nothing to save yet")

        app.buttons["Error"].tap()
        XCTAssertTrue(app.buttons["Error"].isSelected)
        XCTAssertTrue(app.buttons["Save"].isEnabled)
        attach(app, "5 system")

        app.buttons["tuner.haptic"].tap()
        XCTAssertTrue(app.buttons["bookmark •"].waitForExistence(timeout: 2), "a dot: changed and not saved")
        attach(app, "4 haptic menu")
        app.buttons["dotLands"].tap()
        XCTAssertTrue(app.buttons["Light"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Light"].isSelected)
        let rowTop = app.buttons["Medium"].frame.minY
        app.buttons["Medium"].tap()
        app.buttons["Success"].tap()
        XCTAssertFalse(app.sliders["tuner.slider.Strength"].isEnabled)
        XCTAssertEqual(app.buttons["Success"].frame.minY, rowTop, accuracy: 0.5, "the row stays under the finger")
        app.buttons["Medium"].tap()
        app.sliders["tuner.slider.Strength"].adjust(toNormalizedSliderPosition: 0.9)

        app.sliders["tuner.slider.Time between ticks"].adjust(toNormalizedSliderPosition: 0.8)
        XCTAssertTrue(app.buttons["Reset Time between ticks"].waitForExistence(timeout: 2), "a changed number can go back")
        attach(app, "6 impact and number")

        app.buttons["Save"].tap()

        // Save kept the haptic in the sheet, and only that one
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 2))
        app.buttons["tuner.haptic"].tap()
        XCTAssertTrue(app.buttons["bookmark •"].waitForExistence(timeout: 2), "bookmark still waits for Save")
        XCTAssertFalse(app.buttons["dotLands •"].exists, "dotLands is saved")
    }

    /// The app's own button in the sheet is live. A haptic with no button has its graph.
    @MainActor
    func testTheButtonInTheSheetIsLive() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh"]
        app.launch()

        let sheetButton = app.buttons.matching(identifier: "tuner.button").firstMatch
        XCTAssertTrue(sheetButton.waitForExistence(timeout: 3))
        XCTAssertEqual(sheetButton.label, "Like")
        sheetButton.tap()
        XCTAssertEqual(sheetButton.label, "Unlike", "a tap does what it does in the app")
        attach(app, "10 live button")

        app.buttons["tuner.haptic"].tap()
        app.buttons["sent"].tap()
        XCTAssertTrue(app.buttons["Play sent"].waitForExistence(timeout: 2), "no button of its own: the graph plays it")
        app.buttons["Play sent"].tap()

        // the sheet closes with a pull on its top edge
        let name = app.buttons["tuner.haptic"]
        name.coordinate(withNormalizedOffset: CGVector(dx: 1.6, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.95)),
                   withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(app.buttons["Tune sent"].waitForExistence(timeout: 3))
    }

    /// Close in the count-in: the take must not go on behind the closed tuner.
    @MainActor
    func testCloseStopsTheCountIn() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh"]
        app.launch()

        app.buttons["Record"].tap()
        XCTAssertTrue(app.buttons["Cancel"].exists)
        app.buttons["Close"].tap()

        // longer than the count-in: a take that went on would show Stop
        let pill = app.buttons["Tune like"]
        XCTAssertTrue(pill.waitForExistence(timeout: 2))
        sleep(3)
        pill.tap()
        XCTAssertTrue(app.buttons["Record"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.buttons["Stop"].exists)
    }

    /// A sheet with the tuner in it closes in the count-in, with no tap on Close: the take
    /// must not go on in the tuner under the sheet.
    @MainActor
    func testASheetThatClosesStopsTheCountIn() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh"]
        app.launch()

        app.buttons["New post"].tap()
        let title = app.navigationBars["New post"]
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        app.buttons["Record"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Cancel"].firstMatch.exists, "the count-in runs in the sheet's tuner")
        attach(app, "9 sheet count-in")

        // swipe the sheet away
        title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)),
                   withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(title.waitForNonExistence(timeout: 3), "the sheet is away")

        // longer than the count-in: a take that went on would show Stop
        sleep(3)
        XCTAssertTrue(app.buttons["Record"].exists)
        XCTAssertFalse(app.buttons["Stop"].exists)
    }

    /// A change with no Save stays through a new launch, as after a stop or a new build from
    /// Xcode. No wait before the stop: the file has the change when the finger lifts.
    @MainActor
    func testAChangeStaysWithoutSave() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh", "-tuner-show", "dotLands"]
        app.launch()
        app.sliders["tuner.slider.Time between ticks"].adjust(toNormalizedSliderPosition: 0.8)
        app.terminate()

        app.launchArguments = ["-tuner-open", "-tuner-show", "dotLands"]
        app.launch()
        let reset = app.buttons["Reset Time between ticks"]
        XCTAssertTrue(reset.waitForExistence(timeout: 2), "the changed number came back")
        reset.tap()
        XCTAssertFalse(reset.waitForExistence(timeout: 1), "Reset brings the start value back")
    }

    /// Copy prompt waits for a change, then says it copied.
    @MainActor
    func testCopyPrompt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh", "-tuner-show", "dotLands"]
        app.launch()
        let copy = app.buttons["Copy prompt"]
        XCTAssertTrue(copy.waitForExistence(timeout: 2))
        XCTAssertFalse(copy.isEnabled, "nothing to copy yet")
        app.sliders["tuner.slider.Time between ticks"].adjust(toNormalizedSliderPosition: 0.8)
        XCTAssertTrue(copy.isEnabled)
        attach(app, "copy prompt")
        copy.tap()
        XCTAssertTrue(app.buttons["Copied"].waitForExistence(timeout: 2))
        XCTAssertTrue(copy.waitForExistence(timeout: 4), "then it says Copy prompt again")
    }

    /// Full value is the top edge of a lane, and the whole dot there can be dragged.
    @MainActor
    func testFullValueIsTheTopOfTheLane() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh"]
        app.launch()
        app.buttons["Timeline"].tap()

        let strength = app.descendants(matching: .any).matching(NSPredicate(format: "value BEGINSWITH 'Strength'"))
        for index in 0..<strength.count {
            let mark = strength.element(boundBy: index)
            // on a tap's stem; over a hold's bar, as the length handle takes most of a short bar
            let isTap = mark.label.hasPrefix("Tap")
            let start = mark.coordinate(withNormalizedOffset: CGVector(dx: isTap ? 0.5 : 0.15, dy: isTap ? 0.6 : 0.2))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -120)))
            XCTAssertEqual(mark.value as? String, "Strength 100%")
        }
        attach(app, "11 full value")

        // from the part of the dot that is over the frame
        let tap = strength.matching(NSPredicate(format: "label BEGINSWITH 'Tap'")).firstMatch
        let dot = tap.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 5))
        dot.press(forDuration: 0.1, thenDragTo: dot.withOffset(CGVector(dx: 0, dy: 40)))
        XCTAssertNotEqual(tap.value as? String, "Strength 100%", "the top half of the dot can be dragged")
    }

    /// Delete can go back. With no marks left, the graphs say what to do. The sheet has the
    /// same height in both tabs.
    @MainActor
    func testDeleteHasUndoAndAnEmptyHapticHasAHint() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh", "-tuner-show", "sent"]
        app.launch()
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 2))
        let top = save.frame.minY
        app.buttons["Timeline"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Tap 2"].firstMatch.waitForExistence(timeout: 2))
        XCTAssertEqual(save.frame.minY, top, accuracy: 0.5, "the sheet does not jump")

        let hint = app.buttons["Add a tap"]
        XCTAssertFalse(hint.exists)
        for _ in 0..<2 {
            app.descendants(matching: .any)["Tap 1"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 2))
            app.buttons["Delete"].tap()
        }
        XCTAssertTrue(hint.waitForExistence(timeout: 2), "an empty haptic says how to add a tap")
        attach(app, "13 empty timeline")
        hint.doubleTap()
        XCTAssertTrue(app.descendants(matching: .any)["Tap 1"].firstMatch.waitForExistence(timeout: 2), "a double-tap adds a tap")
        app.buttons["Delete"].tap()
        XCTAssertTrue(hint.waitForExistence(timeout: 2))

        app.buttons["Undo"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["Tap 1"].firstMatch.waitForExistence(timeout: 2), "Undo brings the mark back")
        XCTAssertFalse(hint.exists)
        XCTAssertFalse(app.buttons["Undo"].exists)
    }

    /// Both graphs have the handle for a hold's length.
    @MainActor
    func testAHoldsLengthChangesFromBothGraphs() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-tuner-open", "-tuner-fresh"]
        app.launch()
        app.buttons["Timeline"].tap()

        for value in ["Strength", "Sharpness"] {
            let hold = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label == 'Hold 1' AND value BEGINSWITH %@", value)).firstMatch
            XCTAssertTrue(hold.waitForExistence(timeout: 2))
            let before = hold.frame.width
            // the middle of the bar: 80 pt is full value
            let level = value == "Strength" ? 0.5 : 0.2
            let handle = hold.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1))
                .withOffset(CGVector(dx: -14, dy: -80 * level / 2))
            handle.press(forDuration: 0.1, thenDragTo: handle.withOffset(CGVector(dx: 60, dy: 0)))
            // a longer haptic makes the graph zoom out, so the bar grows less than the drag
            XCTAssertGreaterThan(hold.frame.width, before + 4, "\(value) changes the length")
        }
        attach(app, "12 hold length")
    }

    @MainActor
    private func attach(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
