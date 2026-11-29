#if canImport(XCTest)
import XCTest

@MainActor
final class SettingsAndFeedbackUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSettingsNoteToMakerDeviceFooterAndAnonymousSummaryPreview() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "home-populated-light"]
        app.launch()

        let settingsButton = app.buttons["Podešavanja"].firstMatch
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 8))
        settingsButton.tap()

        let feedbackRow = app.buttons["settings.feedback.row"].firstMatch
        XCTAssertTrue(feedbackRow.waitForExistence(timeout: 5))
        feedbackRow.tap()

        let deviceFooterSwitch = app.switches["feedback.deviceFooter.toggle"].firstMatch
        for _ in 0..<4 where !(deviceFooterSwitch.exists && deviceFooterSwitch.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(deviceFooterSwitch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["feedback.deviceFooter.preview"].exists)
        deviceFooterSwitch.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertTrue(app.descendants(matching: .any)["feedback.deviceFooter.preview"].waitForExistence(timeout: 5))

        let feedbackClose = app.buttons["Zatvori"].firstMatch
        XCTAssertTrue(feedbackClose.waitForExistence(timeout: 5))
        feedbackClose.tap()

        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        let summaryRow = app.buttons["settings.anonymousSummary.row"].firstMatch
        for _ in 0..<8 where !(summaryRow.exists && summaryRow.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(summaryRow.waitForExistence(timeout: 5))
        summaryRow.tap()

        let summaryPreview = app.descendants(matching: .any)["settings.anonymousSummary.preview"].firstMatch
        XCTAssertTrue(summaryPreview.waitForExistence(timeout: 5))
        let copyButton = app.buttons["settings.anonymousSummary.copyButton"].firstMatch
        XCTAssertTrue(copyButton.waitForExistence(timeout: 5))
    }
}
#endif
