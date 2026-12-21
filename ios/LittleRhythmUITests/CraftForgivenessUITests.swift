import Foundation

#if canImport(XCTest)
import XCTest

/// Focused XCUITest coverage for 3-step onboarding, Settings CSV import doorway, and 3 a.m. bedside selectors.
@MainActor
final class CraftForgivenessUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testWelcomeFeedHintAndSettingsImportCSV() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()

        XCTAssertTrue(app.buttons["onboarding.importHistory"].exists)
        let skipButton = app.buttons["onboarding.skip"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 5))
        skipButton.tap()

        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["home.feedPadHint.dismiss"].exists)

        let headerMenu = app.buttons["home.header.menu"]
        XCTAssertTrue(headerMenu.waitForExistence(timeout: 5))
        headerMenu.tap()

        let settingsButton = app.buttons["Podešavanja"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        let settingsCSVButton = app.buttons["settings.importCSV"]
        for _ in 0..<5 where !settingsCSVButton.exists {
            app.swipeUp()
        }
        XCTAssertTrue(settingsCSVButton.waitForExistence(timeout: 5))
    }

    func testBedsidePadsFeedSheetAndNursingSidesIntact() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()

        skipOnboarding(in: app)

        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))
        let feedPad = app.buttons["home.action.feed"]
        XCTAssertTrue(feedPad.exists)
        XCTAssertTrue(app.buttons["home.action.diaper"].exists)
        XCTAssertTrue(app.buttons["home.action.sleep"].exists)

        feedPad.press(forDuration: 1.5)  // Holding a pad opens its full sheet (ADR-042).
        XCTAssertTrue(app.buttons["feed.sheet.recordNow"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["feed.timer.start.left"].exists)
        XCTAssertTrue(app.buttons["feed.timer.start.right"].exists)

        let moreDetails = elementStartingWith(in: app, prefix: "Više detalja")
        XCTAssertTrue(moreDetails.waitForExistence(timeout: 5))
        moreDetails.tap()
        XCTAssertTrue(elementContaining(in: app, text: "Unesi ranije vreme").waitForExistence(timeout: 5))
    }

    func testEarlierFeedConfirmsWithoutChangingLatestFeedAndUndoPreservesLatest() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData",
            "-UITestSeedScenario", "home-populated-light",
            "-UITestClockISO", "2026-11-28T13:38:00Z",
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))
        XCTAssertTrue(elementContaining(in: app, text: "Od hranjenja · 25 min").waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "14:13").exists)

        app.buttons["home.action.feed"].press(forDuration: 1.5)
        let moreDetails = elementStartingWith(in: app, prefix: "Više detalja")
        XCTAssertTrue(moreDetails.waitForExistence(timeout: 5))
        moreDetails.tap()
        let earlierToggle = elementContaining(in: app, text: "Unesi ranije vreme")
        XCTAssertTrue(earlierToggle.waitForExistence(timeout: 5))
        earlierToggle.tap()

        let thirtyMinAgoChip = app.buttons["-30m"]
        XCTAssertTrue(thirtyMinAgoChip.waitForExistence(timeout: 5))
        thirtyMinAgoChip.tap()

        let saveButton = app.buttons["feed.sheet.saveDetails"]
        for _ in 0..<4 where !saveButton.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()

        let feedSavedBanner = app.staticTexts["Hranjenje je sačuvano"]
        XCTAssertTrue(feedSavedBanner.waitForExistence(timeout: 5))
        let undoButton = app.buttons["Poništi"]
        XCTAssertTrue(undoButton.exists)
        XCTAssertTrue(elementContaining(in: app, text: "14:08").waitForExistence(timeout: 3))
        XCTAssertTrue(elementContaining(in: app, text: "Od hranjenja · 25 min").exists)
        XCTAssertTrue(elementContaining(in: app, text: "2 hranjenja danas").exists)

        undoButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        waitUntilAbsent(feedSavedBanner)

        XCTAssertFalse(elementContaining(in: app, text: "14:08").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Od hranjenja · 25 min").exists)
        XCTAssertTrue(elementContaining(in: app, text: "1 hranjenje danas").exists)
        XCTAssertTrue(elementContaining(in: app, text: "14:13").exists)
    }

    func testCancelledFeedAndRapidFeedDiaperSequencesFollowLatestWithoutFeedMultiplier() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "home-populated-light"]
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))

        app.buttons["home.action.feed"].press(forDuration: 1.5)
        let recordNow = app.buttons["feed.sheet.recordNow"]
        XCTAssertTrue(recordNow.waitForExistence(timeout: 5))
        app.buttons["Otkaži"].firstMatch.tap()
        waitUntilAbsent(recordNow)

        XCTAssertFalse(app.staticTexts["Hranjenje je sačuvano"].exists)
        XCTAssertFalse(app.buttons["Poništi"].exists)

        app.buttons["home.action.feed"].press(forDuration: 1.5)
        XCTAssertTrue(recordNow.waitForExistence(timeout: 5))
        recordNow.tap()
        XCTAssertTrue(app.staticTexts["Hranjenje je sačuvano"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["×2"].exists)

        app.buttons["home.action.diaper"].press(forDuration: 1.5)
        let wetButton = app.buttons["diaper.sheet.wet"]
        XCTAssertTrue(wetButton.waitForExistence(timeout: 5))
        if !wetButton.isHittable { app.swipeUp() }
        wetButton.tap()
        XCTAssertTrue(app.staticTexts["Pelena, mokra"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["×2"].exists, "a named result stands for one entry (ADR-042)")
        XCTAssertFalse(app.staticTexts["Hranjenje je sačuvano"].exists)

        app.buttons["home.action.feed"].press(forDuration: 1.5)
        let moreDetails = elementStartingWith(in: app, prefix: "Više detalja")
        XCTAssertTrue(moreDetails.waitForExistence(timeout: 5))
        moreDetails.tap()
        let breastChip = app.buttons["Dojenje"]
        XCTAssertTrue(breastChip.waitForExistence(timeout: 5))
        breastChip.tap()
        let saveButton = app.buttons["feed.sheet.saveDetails"]
        for _ in 0..<4 where !saveButton.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()

        let feedSavedBanner = app.staticTexts["Hranjenje je sačuvano"]
        XCTAssertTrue(feedSavedBanner.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Pelena, mokra"].exists)
        XCTAssertFalse(app.staticTexts["×2"].exists)
        XCTAssertFalse(app.staticTexts["×3"].exists)

        let undoButton = app.buttons["Poništi"]
        XCTAssertTrue(undoButton.exists)
        undoButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        waitUntilAbsent(feedSavedBanner)
        XCTAssertTrue(elementContaining(in: app, text: "Mokra pelena").waitForExistence(timeout: 5))
    }

    private func skipOnboarding(in app: XCUIApplication) {
        let skipButton = app.buttons["onboarding.skip"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 5))
        skipButton.tap()
    }

    private func waitUntilAbsent(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let predicate = NSPredicate(format: "exists == false")
        expectation(for: predicate, evaluatedWith: element)
        waitForExpectations(timeout: timeout)
    }

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func elementStartingWith(in app: XCUIApplication, prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }
}
#endif
