import Foundation

#if canImport(XCTest)
import XCTest

@MainActor
final class WelcomeCaptureUITests: XCTestCase {
    func testWelcomeImportLinkAndBottleChoiceOnSkip() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "onboarding-light"]
        app.launch()
        let privacy = app.staticTexts["onboarding.backupPrivacy"]
        let start = app.buttons["onboarding.start"]
        XCTAssertTrue(privacy.waitForExistence(timeout: 12))
        XCTAssertTrue(start.isHittable)
        XCTAssertLessThan(privacy.frame.maxY, start.frame.minY)

        app.buttons["onboarding.importHistory"].tap()
        let importer = app.navigationBars["Uvoz iz CSV datoteke"]
        XCTAssertTrue(importer.waitForExistence(timeout: 5))
        importer.buttons["Zatvori"].tap()
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 5))

        let bottle = app.buttons["onboarding.feeding.formula"]
        XCTAssertTrue(bottle.waitForExistence(timeout: 5))
        XCTAssertFalse(bottle.isSelected)
        if !bottle.isHittable || bottle.frame.maxY > start.frame.minY { app.swipeUp() }
        bottle.tap()
        XCTAssertTrue(bottle.isSelected)
        app.buttons["onboarding.skip"].tap()

        let feedPad = app.buttons["home.action.feed"]
        XCTAssertTrue(feedPad.waitForExistence(timeout: 5))
        XCTAssertTrue(feedPad.isHittable)
        feedPad.tap()
        let quickBottle = app.buttons["feed.sheet.quickBottle"]
        XCTAssertTrue(quickBottle.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["feed.sheet.quickNursing"].exists)
        quickBottle.tap()
        XCTAssertTrue(app.staticTexts["Hranjenje je sačuvano"].waitForExistence(timeout: 5))
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"), object: quickBottle)
        XCTAssertEqual(XCTWaiter.wait(for: [dismissed], timeout: 5), .completed)
        XCTAssertTrue(feedPad.isHittable)
    }
}
#endif
