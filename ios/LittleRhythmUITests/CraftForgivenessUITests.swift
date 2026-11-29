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

    private func skipOnboarding(in app: XCUIApplication) {
        let nextButton = app.buttons["onboarding.next"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 12))
        nextButton.tap()
        let skipButton = app.buttons["onboarding.skip"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 5))
        skipButton.tap()
    }

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
#endif
