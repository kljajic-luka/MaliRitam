import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-H5 part 2 (`FD #32`, `ADR-043`): the open Home. The readout sits above the hedgehog with no
/// card, Danas is one quiet line, the pill rests above `Poslednji zapisi`, and two running timers are stopped by
/// the pads alone. Case IDs FL_H5_2 and FL_H5_3. A missing card surface and the look are judged in the pairs.
@MainActor
final class FirstLightOpenHomeUITests: XCTestCase {
    /// 14:20 in Belgrade (Day, outside Night Calm, no morning bubble).
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]
    /// 03:17 in Belgrade (inside Night Calm).
    private static let nightClock = ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - FL_H5_2 Stable time and free text

    /// FL_H5_2: the readout is centred above the quiet line and keeps its place through a save, an Undo,
    /// a second save and a cancelled edit.
    func testReadoutKeepsItsPlaceThroughSaveEditAndUndo() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        let hero = element(app, "home.hero")
        XCTAssertTrue(hero.waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        let start = hero.frame
        XCTAssertEqual(start.midX, app.windows.firstMatch.frame.midX, accuracy: 1, "centred on the scene")
        XCTAssertLessThan(start.maxY, element(app, "home.danas").frame.minY, "the totals sit below the hero")

        saveDiaper(app, "wet")
        XCTAssertTrue(pill(app).waitForExistence(timeout: 5))
        assertSamePlace(hero, start, "after a diaper save")
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForAbsence(pill(app)))
        assertSamePlace(hero, start, "after Undo")

        saveBottle(app)
        XCTAssertTrue(pill(app).waitForExistence(timeout: 5))
        assertSamePlace(hero, start, "after a bottle save")
        app.buttons["Izmeni"].tap()
        let editTitle = app.navigationBars["Izmeni zapis"]
        XCTAssertTrue(editTitle.waitForExistence(timeout: 5))
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(editTitle))
        assertSamePlace(hero, start, "after a cancelled edit")
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForAbsence(pill(app)))
        assertSamePlace(hero, start, "after the second Undo")
        attach(app, "FL_H5_2 stable readout · sr")
    }

    /// FL_H5_2: on the first screen the pill rests between the totals and the `Poslednji zapisi` heading,
    /// so it covers neither, and its buttons stay reachable above the pads.
    func testPillRestsAboveTheListHeadingAndCoversNoText() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        let danas = element(app, "home.danas")
        XCTAssertTrue(danas.waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        let heading = app.staticTexts["Poslednji zapisi"].firstMatch
        XCTAssertTrue(heading.exists)
        XCTAssertLessThan(heading.frame.maxY, app.buttons["home.action.feed"].frame.minY, "the heading peeks")

        saveDiaper(app, "wet")
        XCTAssertTrue(pill(app).waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.8)
        for name in ["Izmeni", "Poništi"] {
            let button = app.buttons[name]
            XCTAssertTrue(button.isHittable, name)
            XCTAssertLessThanOrEqual(button.frame.maxY, heading.frame.minY, "\(name) \(button.frame) \(heading.frame)")
            XCTAssertGreaterThanOrEqual(button.frame.minY, danas.frame.maxY, "\(name) \(button.frame) \(danas.frame)")
        }
        XCTAssertLessThanOrEqual(pill(app).frame.maxY, heading.frame.minY)
        attach(app, "FL_H5_2 pill above the heading · sr")
    }

    /// FL_H5_2: the empty Home uses the same open frame and keeps the pads reachable.
    func testEmptyHomeIsOpenAndCentred() throws {
        let app = launch(scenario: "home-empty-light", Self.dayClock)
        let message = app.staticTexts["Ovde je mirno dok ne stigne prvi zapis."]
        XCTAssertTrue(message.waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        XCTAssertEqual(message.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 1)
        XCTAssertFalse(element(app, "home.danas").exists, "no totals before the first entry")
        for pad in padButtons(app) { XCTAssertTrue(pad.isHittable, pad.identifier) }
        attach(app, "FL_H5_2 empty · sr")
    }

    // MARK: - FL_H5_3 Timers, night

    /// FL_H5_3 (Q4): with two timers the surface has no stop buttons, the side switch and both `•••` menus stay
    /// reachable, and each pad ends only its own timer.
    func testTwoTimersAreStoppedByThePadsAloneAndKeepTheirControls() {
        let app = launch(scenario: "home-active-timers-dark", Self.nightClock)
        let feedPad = app.buttons["home.action.feed"]
        XCTAssertTrue(feedPad.waitForExistence(timeout: 12))
        XCTAssertFalse(app.buttons["home.timer.feed.save"].exists, "no second stop for nursing")
        XCTAssertFalse(app.buttons["home.timer.sleep.stop"].exists, "no second stop for sleep")
        let controls = [
            "home.timer.feed.side.left", "home.timer.feed.side.right", "home.timer.feed.more",
            "home.timer.sleep.more",
        ].map { app.buttons[$0] }
        for control in controls {
            XCTAssertTrue(control.isHittable, control.identifier)
            XCTAssertGreaterThanOrEqual(control.frame.height, 43.9, "\(control.identifier) \(control.frame)")
            XCTAssertGreaterThanOrEqual(control.frame.width, 43.9, "\(control.identifier) \(control.frame)")
            XCTAssertLessThanOrEqual(control.frame.maxY, feedPad.frame.minY, "\(control.identifier) above the pads")
        }
        attach(app, "FL_H5_3 two timers · sr")

        XCTAssertEqual(app.buttons["home.action.sleep"].label, "Završi san")
        app.buttons["home.action.sleep"].tap()
        XCTAssertTrue(waitForAbsence(app.buttons["home.timer.sleep.more"]), "the sleep pad ends the sleep")
        XCTAssertTrue(app.buttons["home.timer.feed.side.left"].exists, "nursing keeps running")
        XCTAssertEqual(feedPad.label, "Završi podoj")
        XCTAssertTrue(app.buttons["home.timer.feed.save"].waitForExistence(timeout: 5), "one timer keeps its stop")
    }

    /// FL_H5_3: the bare Night Home stays bare, with the readout centred and `Prikaži sve` under it.
    func testBareNightHomeKeepsOnlyTheHeroTheLinkAndThePads() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock)
        let hero = element(app, "home.hero")
        XCTAssertTrue(hero.waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        XCTAssertEqual(hero.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 1)
        let link = app.buttons["home.night.showAll"]
        XCTAssertTrue(link.isHittable)
        XCTAssertGreaterThan(link.frame.minY, hero.frame.maxY, "Prikaži sve stays under the hero")
        XCTAssertFalse(element(app, "home.danas").exists, "bare night shows no totals")
        attach(app, "FL_H5_3 bare night · sr")
    }

    // MARK: - Helpers

    private func assertSamePlace(_ hero: XCUIElement, _ start: CGRect, _ when: String) {
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(hero.frame.minY, start.minY, accuracy: 0.5, when)
        XCTAssertEqual(hero.frame.midX, start.midX, accuracy: 0.5, when)
    }

    private func launch(scenario: String, _ extraArgs: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + extraArgs
        app.launch()
        return app
    }

    private func saveDiaper(_ app: XCUIApplication, _ choice: String) {
        app.buttons["home.action.diaper"].tap()
        let button = app.buttons["home.tray.diaper.\(choice)"]
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.tap()
    }

    private func saveBottle(_ app: XCUIApplication) {
        app.buttons["home.action.feed"].tap()
        let bottle = app.buttons["home.tray.feed.bottle"]
        XCTAssertTrue(bottle.waitForExistence(timeout: 3))
        bottle.tap()
    }

    private func pill(_ app: XCUIApplication) -> XCUIElement { app.staticTexts["undo.pill.title"] }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func padButtons(_ app: XCUIApplication) -> [XCUIElement] {
        ["home.action.feed", "home.action.diaper", "home.action.sleep"].map { app.buttons[$0] }
    }

    /// The default-size layout checks do not apply at accessibility sizes, where the pads stack.
    private func skipIfPadsStacked(_ app: XCUIApplication) throws {
        let stacked = app.buttons["home.action.feed"].frame.maxY <= app.buttons["home.action.diaper"].frame.minY
        try XCTSkipIf(stacked, "Default text size only")
    }

    private func waitForAbsence(_ element: XCUIElement, timeout: TimeInterval = 6) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
