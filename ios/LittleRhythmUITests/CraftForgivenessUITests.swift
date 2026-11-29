import Foundation

#if canImport(XCTest)
import XCTest

/// Focused XCUITest coverage for 2-step onboarding, Settings CSV import doorway, and 3 a.m. bedside selectors.
@MainActor
final class CraftForgivenessUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTwoStepOnboardingFeedHintAndSettingsImportCSV() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()

        let nextButton = app.buttons["onboarding.next"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 12))
        nextButton.tap()

        XCTAssertFalse(app.buttons["onboarding.importCSV"].exists)
        let skipButton = app.buttons["onboarding.skip"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 5))
        skipButton.tap()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.waitForExistence(timeout: 5))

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

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 5))
        let feedPad = app.buttons["home.action.feed"]
        XCTAssertTrue(feedPad.exists)
        XCTAssertTrue(app.buttons["home.action.diaper"].exists)
        XCTAssertTrue(app.buttons["home.action.sleep"].exists)

        feedPad.tap()
        XCTAssertTrue(app.buttons["Zabeleži sada"].waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Unesi ranije vreme").exists)

        let timerSegment = app.buttons["Tajmer dojenja"]
        XCTAssertTrue(timerSegment.waitForExistence(timeout: 5))
        timerSegment.tap()
        XCTAssertTrue(elementContaining(in: app, text: "Leva strana").waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Desna strana").waitForExistence(timeout: 5))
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
        XCTAssertTrue(elementContaining(in: app, text: "Poslednji podoj · pre 25 min").waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "14:13").exists)

        app.buttons["home.action.feed"].tap()
        let earlierToggle = elementContaining(in: app, text: "Unesi ranije vreme")
        XCTAssertTrue(earlierToggle.waitForExistence(timeout: 5))
        earlierToggle.tap()

        let thirtyMinAgoChip = app.buttons["-30m"]
        XCTAssertTrue(thirtyMinAgoChip.waitForExistence(timeout: 5))
        thirtyMinAgoChip.tap()

        let saveButton = app.buttons["Sačuvaj"].firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()
        waitUntilAbsent(saveButton)

        let feedSavedBanner = app.staticTexts["Hranjenje je sačuvano"]
        XCTAssertTrue(feedSavedBanner.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "14:08").waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Poslednji podoj · pre 25 min").exists)
        XCTAssertTrue(elementContaining(in: app, text: "2 podoja danas").exists)

        let undoButton = app.buttons["Poništi"]
        XCTAssertTrue(undoButton.waitForExistence(timeout: 5))
        undoButton.tap()
        waitUntilAbsent(feedSavedBanner)

        XCTAssertFalse(elementContaining(in: app, text: "14:08").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Poslednji podoj · pre 25 min").exists)
        XCTAssertTrue(elementContaining(in: app, text: "1 podoj danas").exists)
        XCTAssertTrue(elementContaining(in: app, text: "14:13").exists)
    }

    func testCancelledFeedAndRapidFeedDiaperSequencesFollowLatestWithoutFeedMultiplier() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "home-populated-light"]
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))

        app.buttons["home.action.feed"].tap()
        let recordNow = app.buttons["Zabeleži sada"]
        XCTAssertTrue(recordNow.waitForExistence(timeout: 5))
        app.buttons["Otkaži"].firstMatch.tap()
        waitUntilAbsent(recordNow)

        XCTAssertFalse(app.staticTexts["Hranjenje je sačuvano"].exists)
        XCTAssertFalse(app.buttons["Poništi"].exists)

        app.buttons["home.action.feed"].tap()
        XCTAssertTrue(recordNow.waitForExistence(timeout: 5))
        recordNow.tap()
        waitUntilAbsent(recordNow)
        XCTAssertTrue(app.staticTexts["Hranjenje je sačuvano"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["×2"].exists)

        app.buttons["home.action.diaper"].tap()
        let wetButton = app.buttons["Mokra"]
        XCTAssertTrue(wetButton.waitForExistence(timeout: 5))
        wetButton.tap()
        waitUntilAbsent(wetButton)
        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["×2"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Hranjenje je sačuvano"].exists)

        app.buttons["home.action.feed"].tap()
        let breastChip = app.buttons["Dojenje"]
        XCTAssertTrue(breastChip.waitForExistence(timeout: 5))
        breastChip.tap()
        let saveButton = app.buttons["Sačuvaj"].firstMatch
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()
        waitUntilAbsent(saveButton)

        let feedSavedBanner = app.staticTexts["Hranjenje je sačuvano"]
        XCTAssertTrue(feedSavedBanner.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Sačuvano"].exists)
        XCTAssertFalse(app.staticTexts["×2"].exists)
        XCTAssertFalse(app.staticTexts["×3"].exists)

        app.buttons["Poništi"].tap()
        waitUntilAbsent(feedSavedBanner)
        XCTAssertTrue(elementContaining(in: app, text: "Mokra pelena").waitForExistence(timeout: 5))
    }

    private func skipOnboarding(in app: XCUIApplication) {
        let nextButton = app.buttons["onboarding.next"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 12))
        nextButton.tap()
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
}
#endif
