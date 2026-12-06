import Foundation

#if canImport(XCTest)
import XCTest

@MainActor
final class PR2PolishUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testEmptyEscapeRoutesAndCheckupDisabledState() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()

        let skip = app.buttons["onboarding.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 12))
        skip.tap()

        // 1. Zapisi all-empty escape route -> Početna
        app.buttons["primary.tab.history"].tap()
        let goHomeFromZapisi = app.buttons["Otvori Početnu"].firstMatch
        XCTAssertTrue(goHomeFromZapisi.waitForExistence(timeout: 5))
        goHomeFromZapisi.tap()
        XCTAssertTrue(app.buttons["home.action.feed"].waitForExistence(timeout: 5))

        // 2. Ritam all-empty escape route -> Početna
        app.buttons["primary.tab.rhythm"].tap()
        let goHomeFromRitam = app.buttons["Otvori Početnu"].firstMatch
        XCTAssertTrue(goHomeFromRitam.waitForExistence(timeout: 5))
        goHomeFromRitam.tap()
        XCTAssertTrue(app.buttons["home.action.feed"].waitForExistence(timeout: 5))

        // 3. Empty Za smenu shows Zatvori escape instead of empty share/copy buttons
        openMenuItem("Za smenu", in: app)
        XCTAssertFalse(app.buttons["Podeli tekst za smenu"].exists)
        let closeButtons = app.buttons.matching(identifier: "Zatvori")
        XCTAssertTrue(closeButtons.firstMatch.waitForExistence(timeout: 5))
        closeButtons.element(boundBy: closeButtons.count - 1).tap()

        // 4. Empty Za pregled disables CSV export and shows Zatvori escape
        openMenuItem("Za pregled", in: app)
        let exportButton = app.buttons["Pripremi CSV za pregled"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5))
        XCTAssertFalse(exportButton.isEnabled)
        let closeCheckup = app.buttons.matching(identifier: "Zatvori")
        XCTAssertGreaterThanOrEqual(closeCheckup.count, 2)
        closeCheckup.element(boundBy: closeCheckup.count - 1).tap()
    }

    func testZapisiFilterTapResetsToAllAndRitamReturnAndNightSwitcher() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData",
            "-UITestSeedScenario",
            "home-populated-dark",
            "-UITestClockISO",
            "2026-12-04T22:17:00Z",
            "-UITestTimeZone",
            "Europe/Belgrade",
        ]
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))

        // 1. Ritam night-calm window switcher and past-day return pill
        app.buttons["primary.tab.rhythm"].tap()
        let tonightPill = app.buttons["ritam.window.tonight"]
        let todayPill = app.buttons["ritam.window.today"]
        XCTAssertTrue(tonightPill.waitForExistence(timeout: 5))
        XCTAssertTrue(todayPill.exists)
        todayPill.tap()
        XCTAssertTrue(todayPill.isSelected)
        tonightPill.tap()
        XCTAssertTrue(tonightPill.isSelected)

        let dayOne = app.buttons["ritam.day.1"]
        XCTAssertTrue(dayOne.waitForExistence(timeout: 5))
        dayOne.tap()
        let resetPill = app.buttons["ritam.resetToday"]
        XCTAssertTrue(resetPill.waitForExistence(timeout: 5))
        resetPill.tap()
        XCTAssertTrue(tonightPill.waitForExistence(timeout: 5))

        // 2. Zapisi tapping already-selected non-All filter chip resets to Sve
        app.buttons["primary.tab.history"].tap()
        let sleepFilter = app.buttons["zapisi.filter.sleep"]
        let allFilter = app.buttons["zapisi.filter.all"]
        XCTAssertTrue(sleepFilter.waitForExistence(timeout: 5))
        sleepFilter.tap()
        XCTAssertTrue(sleepFilter.isSelected)
        sleepFilter.tap()
        XCTAssertTrue(allFilter.isSelected)
    }

    private func openMenuItem(_ title: String, in app: XCUIApplication) {
        let menuButton = app.buttons["home.header.menu"].firstMatch
        XCTAssertTrue(menuButton.waitForExistence(timeout: 5))
        menuButton.tap()
        let item = app.buttons[title].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
    }
}
#endif
