import Foundation

#if canImport(XCTest)
import XCTest

/// How long a pill may live (bedside spec §5): it waits behind its sheet, but a start pill never outlives its first
/// minute and never waits in the background. Real clock: the timers run.
extension BedsideMomentPillUITests {
    /// The pill keeps waiting behind its own sheet when the app is left and reopened, then leaves by itself.
    func testPillWaitsBehindItsSheetAcrossAnAppSwitch() {
        let app = launch(scenario: "home-populated-light", clock: [])
        XCTAssertTrue(app.buttons["home.action.diaper"].waitForExistence(timeout: 12))
        saveDiaper(app, "wet")
        XCTAssertTrue(waitForPill(app, "Pelena, mokra"))
        app.buttons["Izmeni"].tap()
        let editTitle = app.navigationBars["Izmeni zapis"]
        XCTAssertTrue(editTitle.waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(editTitle.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 5)
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(editTitle))
        XCTAssertTrue(app.buttons["Poništi"].exists, "the way back survives the app switch")
        XCTAssertTrue(waitForAbsence(pill(app), timeout: 8), "then the pill leaves by itself")
    }

    /// A start pill lives one minute, also behind its sheet, so nothing is left to tap while the sheet slides away.
    func testStartPillIsGoneAfterAMinuteBehindItsSheet() {
        let app = launch(scenario: "home-populated-light")
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 12))
        startNursing(app, "left")
        XCTAssertTrue(waitForPill(app, "Dojenje, leva"))
        app.buttons["Izmeni"].tap()
        XCTAssertTrue(app.buttons["feed.sheet.saveNursing"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 10)
        XCTAssertTrue(pill(app).exists, "the pill waits behind the sheet")
        Thread.sleep(forTimeInterval: 52)
        XCTAssertFalse(pill(app).exists, "a minute later it is gone before the sheet closes")
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(app.buttons["feed.sheet.saveNursing"]))
        XCTAssertFalse(app.buttons["Poništi"].exists)
        XCTAssertEqual(feed.label, "Završi podoj", "the feed keeps running")
    }

    /// A start pill never waits in the background: hours later its Poništi would wipe a long sleep.
    func testStartPillClosesInTheBackgroundAndTheTimerStays() {
        let app = launch(scenario: "home-populated-light")
        let sleep = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleep.waitForExistence(timeout: 12))
        sleep.tap()
        XCTAssertTrue(waitForPillPrefix(app, "Spavanje, od "))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(waitForLabel(sleep, "Završi san"), "the sleep keeps running")
        XCTAssertFalse(app.buttons["Poništi"].exists, "nothing is left to undo by accident")
    }
}
#endif
