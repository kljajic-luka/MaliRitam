import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-L3 (`FD #32`, Q11): holding the feeding pad opens one new bottle, amount first, with the control of
/// the edit sheet. The pad's one tap stays as it is. Case IDs FL_L3_1..7.
@MainActor
final class FirstLightNewBottleUITests: XCTestCase {
    /// 10:30 in Belgrade by day and 03:12 at night, the times of the D01 study.
    private static let dayClock = ["-UITestClockISO", "2026-11-27T09:30:00Z", "-UITestTimeZone", "Europe/Belgrade"]
    private static let nightClock = ["-UITestClockISO", "2026-11-27T02:12:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    private static let largestText = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]

    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// FL_L3_1: 95 ml in two taps and Save. The line names the next bottle, the pad follows it, and Undo takes it back.
    func testNewBottleSetsTheNextOneAndUndoTakesItBack() {
        launch("home-bottle")
        openNewBottle()
        XCTAssertEqual(amount.value as? String, "120 ml", "it opens on the usual amount")
        XCTAssertTrue(save.isHittable, "Save is in view without scrolling")
        XCTAssertFalse(line("Sledeća flašica").exists, "nothing to say about the usual amount")
        attach("FL_L3_1 start Day · sr")

        app.buttons["90 ml"].tap()
        app.buttons["bottle.amount.more"].tap()
        XCTAssertEqual(amount.value as? String, "95 ml")
        XCTAssertTrue(app.staticTexts["Sledeća flašica biće 95 ml."].exists)
        XCTAssertFalse(line("Bilo je").exists, "nothing was saved before")
        attach("FL_L3_1 changed Day · sr")

        save.tap()
        XCTAssertTrue(pill("Flašica, 95 ml"))
        app.buttons["Poništi"].tap()
        XCTAssertTrue(padAmount("120 ml"), "Undo brings the usual amount back")

        openNewBottle()
        app.buttons["bottle.amount.less"].tap()
        save.tap()
        XCTAssertTrue(pill("Flašica, 115 ml"))
        XCTAssertTrue(padAmount("115 ml"), "a kept bottle sets the usual amount, as before")
        attach("FL_L3_1 saved Day · sr")
    }

    /// FL_L3_2: a refused save shows its reason, keeps every value and changes nothing on Home.
    func testRefusedSaveKeepsTheDraft() {
        launch("home-bottle")
        openNewBottle()
        app.buttons["bottle.amount.less"].tap()
        let note = typeTooLongNote()
        XCTAssertFalse(app.buttons["Gotovo"].exists, "nothing may lie on Save above the keyboard")
        XCTAssertLessThanOrEqual(note.frame.maxY, save.frame.minY, "the typed lines stay above Save")
        attach("FL_L3_2 typing Day · sr")
        save.tap()
        XCTAssertTrue(
            app.staticTexts["Beleška može imati najviše 160 znakova."].firstMatch.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        let close = reachableReason
        XCTAssertNotNil(close, "the sheet scrolls to the reason")
        XCTAssertEqual(amount.value as? String, "115 ml", "the amount stays")
        XCTAssertEqual((note.value as? String)?.count, 161, "the note stays")
        attach("FL_L3_2 refused Day · sr")

        close?.tap()
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
        XCTAssertTrue(padAmount("120 ml"), "nothing was saved")
        XCTAssertFalse(hero.label.contains("115 ml"), hero.label)
    }

    /// FL_L3_7: at the largest text the reason leaves the screen, and the same reason a second time is seen again.
    func testRepeatedReasonIsSeenAgain() {
        launch("home-bottle", Self.dayClock + Self.largestText)
        openNewBottle()
        let note = typeTooLongNote()
        XCTAssertLessThanOrEqual(note.frame.maxY, save.frame.minY, "the typed lines stay above Save")
        attach("FL_L3_7 typing Day · sr")
        save.tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertNotNil(reachableReason, "the first reason is in view")
        for _ in 0..<8 where reachableReason != nil { app.swipeUp() }
        XCTAssertNil(reachableReason, "scrolled away before the second Save")
        save.tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertNotNil(reachableReason, "the same reason is in view again")
        attach("FL_L3_7 refused twice Day · sr")
    }

    /// FL_L3_3: no amount is saved as no amount and leaves the usual one alone; the picked time is the saved time.
    func testNoAmountAtAnEarlierTime() {
        launch("home-bottle-dark-en", Self.nightClock)
        openNewBottle()
        app.buttons["bottle.amount.none"].tap()
        XCTAssertEqual(amount.value as? String, "No ml")
        XCTAssertFalse(line("The next bottle").exists)
        attach("FL_L3_3 no amount Night · en")

        XCTAssertEqual(row("time").value as? String, "03:12, Collapsed")
        row("time").tap()
        app.buttons["-30m"].tap()
        XCTAssertEqual(row("time").value as? String, "02:42, Expanded", "an open row says so to VoiceOver")
        XCTAssertFalse(row("time").isSelected)
        attach("FL_L3_3 time open Night · en")
        save.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))
        XCTAssertTrue(padAmount("120 ml"), "no amount never becomes the usual one")
        app.buttons["primary.tab.history"].tap()
        let entry = app.buttons.matching(NSPredicate(format: "label CONTAINS '02:42'")).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        XCTAssertFalse(entry.label.contains(" ml"), entry.label)
    }

    /// FL_L3_4: ounces come back to the same amount. Also run at AX5, where Save stays in view.
    func testOuncesAndLargeText() {
        launch("home-bottle-dark-en-oz", Self.nightClock)
        openNewBottle()
        XCTAssertEqual(amount.value as? String, "4.1 oz")
        XCTAssertTrue(save.isHittable, "Save is in view at every text size")
        attach("FL_L3_4 start Night · en oz")
        app.buttons["bottle.amount.more"].tap()
        XCTAssertEqual(amount.value as? String, "4.6 oz")
        XCTAssertTrue(app.staticTexts["The next bottle will be 4.6 oz."].exists)
        attach("FL_L3_4 changed Night · en oz")
        app.buttons["bottle.amount.less"].tap()
        XCTAssertEqual(amount.value as? String, "4.1 oz")
        XCTAssertFalse(line("The next bottle").exists)

        save.tap()
        XCTAssertTrue(pill("Bottle, 4.1 oz"))
    }

    /// FL_L3_5: with timers in the sheet the same control sits in the details, under the bottle.
    func testMixedFeedingGetsTheControlInTheDetails() {
        launch("home-populated-light")
        let pad = app.buttons["home.action.feed"]
        XCTAssertTrue(pad.waitForExistence(timeout: 12))
        pad.press(forDuration: 1.5)
        XCTAssertTrue(app.buttons["feed.sheet.recordNow"].waitForExistence(timeout: 5), "the timers stay")
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Više detalja'")).firstMatch
            .tap()
        app.buttons["Flašica"].tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        for _ in 0..<4 where !app.buttons["180 ml"].isHittable { app.swipeUp() }
        app.buttons["180 ml"].tap()
        XCTAssertTrue(app.staticTexts["Sledeća flašica biće 180 ml."].exists)
        attach("FL_L3_5 details Day · sr")
        for _ in 0..<4 where !save.isHittable { app.swipeUp() }
        save.tap()
        XCTAssertTrue(pill("Flašica, 180 ml"))
    }

    /// FL_L3_6: at AX5 `Adaptirana formula` makes the row value two lines, and the chosen button must stay above Save.
    /// In the new bottle and in the edit sheet.
    func testChosenContentsStayAboveSave() {
        launch("home-bottle")
        openNewBottle()
        chooseFormula(above: save)
        attach("FL_L3_6 new Day · sr")
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(amount.waitForNonExistence(timeout: 5))

        app.buttons["home.action.feed"].tap()
        let edit = app.buttons["Izmeni"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        chooseFormula(above: app.buttons["Sačuvaj"])
        attach("FL_L3_6 edit Day · sr")
    }

    private func chooseFormula(above save: XCUIElement) {
        for _ in 0..<5 where row("contents").frame.maxY > save.frame.minY { app.swipeUp() }
        XCTAssertEqual(row("contents").value as? String, "Bez unosa, Skupljeno")
        row("contents").tap()
        let formula = app.buttons["Adaptirana formula"]
        XCTAssertTrue(formula.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        formula.tap()
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(row("contents").value as? String, "Adaptirana formula, Prošireno")
        XCTAssertLessThanOrEqual(formula.frame.maxY, save.frame.minY, "the chosen button never slides under Save")
    }

    // MARK: - Helpers

    private var amount: XCUIElement { app.descendants(matching: .any)["bottle.amount.value"].firstMatch }
    private var hero: XCUIElement { app.descendants(matching: .any)["home.hero"].firstMatch }
    private var save: XCUIElement { app.buttons["feed.sheet.saveDetails"] }
    private func row(_ name: String) -> XCUIElement { app.buttons["bottle.row.\(name)"] }
    private func line(_ start: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    private func launch(_ scenario: String, _ clock: [String] = dayClock) {
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + clock
        app.launch()
    }

    private func openNewBottle() {
        let pad = app.buttons["home.action.feed"]
        XCTAssertTrue(pad.waitForExistence(timeout: 12))
        pad.press(forDuration: 1.5)
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
    }

    private func typeTooLongNote() -> XCUIElement {
        for _ in 0..<5 where !row("note").isHittable || row("note").frame.maxY > save.frame.minY { app.swipeUp() }
        row("note").tap()
        let note = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        note.tap()
        note.typeText(String(repeating: "a", count: 161))
        Thread.sleep(forTimeInterval: 0.6)
        return note
    }

    /// Home shows the same message behind the sheet, so take the one a finger can reach.
    private var reachableReason: XCUIElement? {
        app.buttons.matching(identifier: "Zatvori").allElementsBoundByIndex.first { $0.isHittable }
    }

    private func pill(_ label: String) -> Bool { wait("label == %@", label, app.staticTexts["undo.pill.title"]) }
    private func padAmount(_ text: String) -> Bool { wait("value == %@", text, app.buttons["home.action.feed"]) }

    private func wait(_ format: String, _ text: String, _ element: XCUIElement) -> Bool {
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate(format: format, text), object: element)
        return XCTWaiter().wait(for: [matches], timeout: 6) == .completed
    }

    private func attach(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
