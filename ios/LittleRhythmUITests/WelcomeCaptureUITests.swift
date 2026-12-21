import Foundation

#if canImport(XCTest)
import XCTest

/// The import doorway and the first one-tap bottle, straight from the empty Home (`FD #32` FL-D2).
@MainActor
final class WelcomeCaptureUITests: XCTestCase {
    func testImportLinkAndFirstBottleFromTheEmptyHome() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "home-empty-formula"]
        app.launch()
        let importLink = app.buttons["home.empty.import"]
        XCTAssertTrue(importLink.waitForExistence(timeout: 12))
        let feedPad = app.buttons["home.action.feed"]
        XCTAssertTrue(feedPad.isHittable)

        if !importLink.isHittable || importLink.frame.maxY > feedPad.frame.minY { app.swipeUp() }
        importLink.tap()
        let importer = app.navigationBars["Uvoz iz CSV datoteke"]
        XCTAssertTrue(importer.waitForExistence(timeout: 5))
        importer.buttons["Zatvori"].tap()
        XCTAssertTrue(app.staticTexts["home.empty.title"].waitForExistence(timeout: 5))

        // Formula: one tap saves the usual bottle the pad shows, with no sheet and no tray (`ADR-042`).
        feedPad.tap()
        XCTAssertTrue(app.staticTexts["Flašica, 90 ml"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["feed.sheet.quickBottle"].exists)
        XCTAssertFalse(app.buttons["home.tray.feed.left"].exists)
        XCTAssertTrue(feedPad.isHittable)
    }
}
#endif
