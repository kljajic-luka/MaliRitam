import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-L2 (`FD #32`, Q11): correcting one bottle. The amount comes first with presets and fine steps,
/// Save is always in view, and the usual amount never follows a correction. Case IDs FL_L2_2..5.
@MainActor
final class FirstLightBottleEditUITests: XCTestCase {
    /// 10:30 in Belgrade by day and 03:12 at night, the times of the D01 study.
    private static let dayClock = ["-UITestClockISO", "2026-11-27T09:30:00Z", "-UITestTimeZone", "Europe/Belgrade"]
    private static let nightClock = ["-UITestClockISO", "2026-11-27T02:12:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// FL_L2_2: 120 to 95 in two taps and Save, on the same entry, with no buttons after it and the pad still on 120.
    func testCorrectsTheSameEntryAndKeepsTheUsualAmount() {
        launch("home-bottle")
        logAndOpen(edit: "Izmeni")
        XCTAssertEqual(amount.value as? String, "120 ml")
        XCTAssertTrue(save("Sačuvaj").isHittable, "Save is in view without scrolling")
        attach("FL_L2_2 start Day · sr")

        app.buttons["90 ml"].tap()
        app.buttons["bottle.amount.more"].tap()
        XCTAssertEqual(amount.value as? String, "95 ml")
        XCTAssertTrue(app.staticTexts["Bilo je 120 ml. Sledeća flašica ostaje 120 ml."].exists)
        attach("FL_L2_2 changed Day · sr")

        save("Sačuvaj").tap()
        XCTAssertTrue(pill("Izmena je sačuvana"))
        XCTAssertFalse(app.buttons["Poništi"].exists || app.buttons["Izmeni"].exists, "no buttons after an edit")
        XCTAssertEqual(app.buttons["home.action.feed"].value as? String, "120 ml", "the usual amount stays")
        XCTAssertTrue(hero.label.contains("95 ml"), hero.label)
        attach("FL_L2_2 saved Day · sr")

        app.buttons["primary.tab.history"].tap()
        XCTAssertTrue(rows(containing: "95 ml").firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows(containing: "95 ml").count, 1)
        XCTAssertEqual(rows(containing: "120 ml").count, 1, "only the older bottle still reads 120")
        rows(containing: "95 ml").firstMatch.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        XCTAssertEqual(amount.value as? String, "95 ml", "the entry reopens on the corrected amount")
        XCTAssertTrue(row("note").isHittable, "Save never covers the rows")
        attach("FL_L2_2 reopened from Zapisi Day · sr")
    }

    /// FL_L2_3: a refused save shows its reason and keeps every typed value; the corrected note then saves.
    func testRefusedSaveKeepsTheDraft() {
        launch("home-bottle")
        logAndOpen(edit: "Izmeni")
        app.buttons["bottle.amount.less"].tap()
        XCTAssertEqual(amount.value as? String, "115 ml")
        row("note").tap()
        let note = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertLessThanOrEqual(note.frame.maxY, save("Sačuvaj").frame.minY, "an opened row is never under Save")
        note.tap()
        note.typeText(String(repeating: "a", count: 161))
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertLessThanOrEqual(note.frame.maxY, save("Sačuvaj").frame.minY, "the typed lines stay above Save")
        attach("FL_L2_3 typing Day · sr")
        save("Sačuvaj").tap()
        let reason = app.staticTexts["Beleška može imati najviše 160 znakova."].firstMatch
        XCTAssertTrue(reason.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        // Home shows the same message behind the sheet, so take the one a finger can reach.
        let close = app.buttons.matching(identifier: "Zatvori").allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(close, "the sheet scrolls to the reason")
        XCTAssertEqual(amount.value as? String, "115 ml", "the amount stays")
        attach("FL_L2_3 refused Day · sr")
        close?.tap()

        row("note").tap()
        row("note").tap()  // Opening it again brings the field above Save at every text size.
        Thread.sleep(forTimeInterval: 0.6)
        note.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.85)).tap()  // The cursor goes to the end.
        note.typeText(XCUIKeyboardKey.delete.rawValue)
        save("Sačuvaj").tap()
        XCTAssertTrue(pill("Izmena je sačuvana"))
        XCTAssertTrue(hero.label.contains("115 ml"), hero.label)
    }

    /// FL_L2_4: no amount is saved as no amount, and the time row holds the full control with the older date.
    func testNoAmountAndTheTimeRow() {
        launch("home-bottle-dark-en", Self.nightClock)
        logAndOpen(edit: "Edit")
        app.buttons["bottle.amount.none"].tap()
        XCTAssertEqual(amount.value as? String, "No ml")
        XCTAssertTrue(app.staticTexts["It was 120 ml. The next bottle stays 120 ml."].exists)

        XCTAssertEqual(row("time").value as? String, "03:12, Collapsed")
        row("time").tap()
        let slider = app.descendants(matching: .any)["Earlier time scrubber"].firstMatch
        slider.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5)).tap()
        XCTAssertEqual(row("time").value as? String, "Yesterday · 15:22, Expanded", "the slider works inside the row")
        let halfHour = app.buttons["-30m"]
        XCTAssertTrue(halfHour.waitForExistence(timeout: 3))
        halfHour.tap()
        XCTAssertEqual(row("time").value as? String, "02:42, Expanded")
        attach("FL_L2_4 time open Night · en")
        app.buttons["Older date & time…"].tap()
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 3))

        save("Save").tap()
        XCTAssertTrue(pill("Change saved"))
        XCTAssertFalse(hero.label.contains(" ml"), hero.label)
        XCTAssertEqual(app.buttons["home.action.feed"].value as? String, "120 ml", "the usual amount stays")
    }

    /// FL_L2_5: the same control in ounces, at night in English. Also run at AX5, where Save stays in view.
    func testOuncesAndLargeText() {
        launch("home-bottle-dark-en-oz", Self.nightClock)
        logAndOpen(edit: "Edit")
        XCTAssertEqual(amount.value as? String, "4.1 oz")
        XCTAssertTrue(save("Save").isHittable, "Save is in view at every text size")
        attach("FL_L2_5 start Night · en oz")
        app.buttons["bottle.amount.more"].tap()
        XCTAssertEqual(amount.value as? String, "4.6 oz")
        attach("FL_L2_5 changed Night · en oz")
        app.buttons["bottle.amount.less"].tap()
        XCTAssertEqual(amount.value as? String, "4.1 oz")
        XCTAssertFalse(app.staticTexts["It was 4.1 oz. The next bottle stays 4.1 oz."].exists, "back means unchanged")
        app.buttons["bottle.amount.more"].tap()
        save("Save").tap()
        XCTAssertTrue(pill("Change saved"))
        XCTAssertEqual(app.buttons["home.action.feed"].value as? String, "4.1 oz", "the usual amount stays")
    }

    // MARK: - Helpers

    private var amount: XCUIElement { app.descendants(matching: .any)["bottle.amount.value"].firstMatch }
    private var hero: XCUIElement { app.descendants(matching: .any)["home.hero"].firstMatch }
    private func row(_ name: String) -> XCUIElement { app.buttons["bottle.row.\(name)"] }
    private func save(_ title: String) -> XCUIElement { app.buttons[title] }

    private func rows(containing text: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS ':'", text))
    }

    private func launch(_ scenario: String, _ clock: [String] = dayClock) {
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + clock
        app.launch()
    }

    /// One tap on the pad logs the usual bottle, then the pill opens it.
    private func logAndOpen(edit title: String) {
        let pad = app.buttons["home.action.feed"]
        XCTAssertTrue(pad.waitForExistence(timeout: 12))
        pad.tap()
        let edit = app.buttons[title]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
    }

    private func pill(_ label: String) -> Bool {
        let title = app.staticTexts["undo.pill.title"]
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: title)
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
