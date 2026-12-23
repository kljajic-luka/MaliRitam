import Foundation

#if canImport(XCTest)
import XCTest

/// Undo of a new bottle also takes back the usual amount it set (`FD #30`). The formula pad shows that amount.
extension BedsideMomentPillUITests {
    /// 14:20 in Belgrade, frozen: these tests run no timer.
    private static let frozenDay = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    func testUndoOfANewBottleRestoresTheUsualAmount() {
        let app = launch(scenario: "home-empty-formula", clock: Self.frozenDay)
        XCTAssertTrue(waitForPadAmount(app, "90 ml"), "nothing logged yet: the pad offers the default")

        logBottle(app, "150 ml")
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForPadAmount(app, "90 ml"), "no usual amount before, none after Undo")

        logBottle(app, "120 ml")
        XCTAssertTrue(waitForPadAmount(app, "120 ml"), "a kept bottle sets the usual amount")

        logBottle(app, "180 ml")
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForPadAmount(app, "120 ml"), "Undo brings back the amount from before")

        saveDiaper(app, "wet")
        XCTAssertTrue(waitForPill(app, "Pelena, mokra"))
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForAbsence(pill(app)))
        XCTAssertTrue(waitForPadAmount(app, "120 ml"), "Undo of another log leaves it alone")
    }

    /// An edit, and a delete with its Vrati, never change the usual amount.
    func testEditAndDeleteLeaveTheUsualAmountAlone() {
        let app = launch(scenario: "home-empty-formula", clock: Self.frozenDay)
        logBottle(app, "150 ml")
        app.buttons["Izmeni"].tap()
        XCTAssertTrue(app.navigationBars["Izmeni zapis"].waitForExistence(timeout: 5))
        let amount = app.buttons["120 ml"]
        reach(amount, in: app)
        amount.tap()
        let save = app.buttons["Sačuvaj"]
        reach(save, in: app)
        save.tap()
        XCTAssertTrue(waitForPill(app, "Izmena je sačuvana"))
        XCTAssertTrue(waitForPadAmount(app, "150 ml"), "an edit leaves it alone")

        app.buttons["primary.tab.history"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "120 ml")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeLeft()
        app.buttons["Obriši"].firstMatch.tap()
        let restore = app.buttons["Vrati"].firstMatch
        XCTAssertTrue(restore.waitForExistence(timeout: 5))
        restore.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the bottle is back")
        app.buttons["primary.tab.home"].tap()
        XCTAssertTrue(waitForPadAmount(app, "150 ml"), "a delete and its Undo leave it alone")
    }

    /// Saves a bottle with this amount through the detailed entry and waits for its pill.
    private func logBottle(_ app: XCUIApplication, _ amount: String) {
        let pad = app.buttons["home.action.feed"]
        XCTAssertTrue(pad.waitForExistence(timeout: 12))
        pad.press(forDuration: 1.5)
        let details = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Više detalja")).firstMatch
        XCTAssertTrue(details.waitForExistence(timeout: 5))
        details.tap()
        let choice = app.buttons[amount]
        XCTAssertTrue(choice.waitForExistence(timeout: 5))
        reach(choice, in: app)
        choice.tap()
        let save = app.buttons["feed.sheet.saveDetails"]
        reach(save, in: app)
        save.tap()
        XCTAssertTrue(waitForPill(app, "Flašica, \(amount)"))
    }

    private func waitForPadAmount(_ app: XCUIApplication, _ amount: String) -> Bool {
        let shown = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", amount), object: app.buttons["home.action.feed"])
        return XCTWaiter().wait(for: [shown], timeout: 12) == .completed
    }
}
#endif
