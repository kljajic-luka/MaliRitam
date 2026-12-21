import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-H5 part 1 (`FD #32`, `ADR-043`): the feeding pad is about 1.58 times as wide as the other two,
/// in every feeding mode, by day, at night and while timers run. Order, the 76 pt height and the AX stack stay.
/// Case ID FL_H5_1. Text fit is judged in the side-by-side pairs: XCUITest cannot see a scaled or clipped label.
@MainActor
final class FirstLightWidePadUITests: XCTestCase {
    /// 14:20 in Belgrade (Day, outside Night Calm).
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]
    /// 03:17 in Belgrade (inside Night Calm).
    private static let nightClock = ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// FL_H5_1 Day: mixed feeding, the wide pad keeps its width while its tray is open.
    func testDayFeedingPadIsWideAndKeepsItsWidthWithTheTrayOpen() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        try assertWideRow(app)
        attach(app, "FL_H5_1 Day · sr")

        let before = padButtons(app).map(\.frame)
        app.buttons["home.action.feed"].tap()
        XCTAssertTrue(element(app, "home.tray.feed").waitForExistence(timeout: 5), "a pad tap stays on Home")
        // The open pad keeps its pressed look (slightly smaller around its centre); the row itself does not move.
        let after = padButtons(app).map(\.frame)
        XCTAssertEqual(after[0].midX, before[0].midX, accuracy: 0.5)
        XCTAssertEqual(after[1], before[1])
        XCTAssertEqual(after[2], before[2])
        attach(app, "FL_H5_1 Day tray · sr")
    }

    /// FL_H5_1 Night: the bare Night Home uses the same row.
    func testNightFeedingPadIsWide() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock)
        try assertWideRow(app)
        XCTAssertTrue(app.buttons["home.night.showAll"].exists, "the bare Night Home stays")
        attach(app, "FL_H5_1 Night · sr")
    }

    /// FL_H5_1 timers: with both timers running the pads read `Završi podoj` and `Završi san`, the longest
    /// Serbian labels, and the row keeps its widths.
    func testRunningTimersKeepTheWideRowWithTheLongestLabels() throws {
        let app = launch(scenario: "home-active-timers-dark", Self.nightClock)
        try assertWideRow(app)
        XCTAssertEqual(app.buttons["home.action.feed"].label, "Završi podoj")
        XCTAssertEqual(app.buttons["home.action.sleep"].label, "Završi san")
        attach(app, "FL_H5_1 two timers · sr")
    }

    /// FL_H5_1 large text: from AX1 the pads stack at full width, as before.
    func testAccessibilitySizesStackThePadsAtFullWidth() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        let pads = padButtons(app)
        XCTAssertTrue(pads[0].waitForExistence(timeout: 12))
        try XCTSkipUnless(
            padsAreStacked(app),
            "Needs an accessibility text size: xcrun simctl ui <device> content_size accessibility-medium")
        for pad in pads {
            XCTAssertEqual(pad.frame.width, pads[0].frame.width, accuracy: 0.5, "\(pad.identifier) \(pad.frame)")
            XCTAssertGreaterThanOrEqual(pad.frame.height, 76, "\(pad.identifier) \(pad.frame)")
        }
        XCTAssertLessThan(pads[0].frame.minY, pads[1].frame.minY, "feeding first")
        XCTAssertLessThan(pads[1].frame.minY, pads[2].frame.minY, "then diaper, then sleep")
        attach(app, "FL_H5_1 stacked · sr")
    }

    // MARK: - Helpers

    /// Feeding first and 1.58 times as wide, the other two equal, 8 pt gaps, one height of at least 76 pt.
    private func assertWideRow(_ app: XCUIApplication) throws {
        let pads = padButtons(app)
        XCTAssertTrue(pads[0].waitForExistence(timeout: 12))
        try XCTSkipIf(padsAreStacked(app), "Default text size only; the stack has its own test")
        let frames = pads.map(\.frame)
        let note = frames.map { "\($0)" }.joined(separator: " ")
        XCTAssertEqual(frames[0].width / frames[1].width, 1.58, accuracy: 0.02, note)
        XCTAssertEqual(frames[1].width, frames[2].width, accuracy: 0.5, note)
        XCTAssertEqual(frames[1].minX - frames[0].maxX, 8, accuracy: 0.5, note)
        XCTAssertEqual(frames[2].minX - frames[1].maxX, 8, accuracy: 0.5, note)
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(frames[0].minX, 20, accuracy: 0.5, note)
        XCTAssertEqual(window.maxX - frames[2].maxX, 20, accuracy: 0.5, note)
        for (pad, frame) in zip(pads, frames) {
            XCTAssertTrue(pad.isHittable, "\(pad.identifier) \(frame)")
            XCTAssertGreaterThanOrEqual(frame.height, 76, "\(pad.identifier) \(frame)")
            XCTAssertEqual(frame.height, frames[0].height, accuracy: 0.5, note)
            XCTAssertEqual(frame.minY, frames[0].minY, accuracy: 0.5, note)
        }
    }

    private func launch(scenario: String, _ extraArgs: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + extraArgs
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// App order: Hranjenje, Pelena, Spavanje.
    private func padButtons(_ app: XCUIApplication) -> [XCUIElement] {
        ["home.action.feed", "home.action.diaper", "home.action.sleep"].map { app.buttons[$0] }
    }

    private func padsAreStacked(_ app: XCUIApplication) -> Bool {
        app.buttons["home.action.feed"].frame.maxY <= app.buttons["home.action.diaper"].frame.minY
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
