import Foundation

#if canImport(XCTest)
import XCTest

/// One-tap bedside Home PR 2 (`FD #30`, `ADR-042`, bedside spec §3): 76 pt pads, the Day first screen with the calm
/// space, and the bare Night Home with `Prikaži sve` / `Sakrij` (screen state only). Case IDs FL_H2_1..3.
@MainActor
final class BedsideHomeLayoutUITests: XCTestCase {
    /// 14:20 in Belgrade (Day, outside Night Calm).
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]
    /// 03:17 in Belgrade (inside Night Calm).
    private static let nightClock = ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// FL_H2_1: ordinary Day shows hero, Danas and the `Poslednji zapisi` heading peeking above 76 pt pads;
    /// a pad tap opens the tray above them, never a sheet (PR 3).
    func testDayFirstScreenAnchorsHeroDanasAndPeekAbove76ptPads() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        let danas = element(app, "home.danas")
        XCTAssertTrue(danas.waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        XCTAssertTrue(element(app, "home.hero").exists)
        XCTAssertFalse(app.buttons["home.night.showAll"].exists, "Day never shows the night link")

        let pads = padButtons(app)
        for pad in pads {
            XCTAssertTrue(pad.isHittable, "\(pad.identifier) \(pad.frame)")
            XCTAssertGreaterThanOrEqual(pad.frame.height, 76, "\(pad.identifier) \(pad.frame)")
        }
        let padTop = pads.map(\.frame.minY).min() ?? 0
        XCTAssertLessThan(danas.frame.maxY, padTop, "Danas fits the first screen")

        let heading = app.staticTexts["Poslednji zapisi"].firstMatch
        XCTAssertTrue(heading.exists)
        XCTAssertGreaterThan(heading.frame.minY, danas.frame.maxY + 40, "calm space between Danas and the entries")
        XCTAssertLessThan(heading.frame.maxY, padTop, "heading peeks above the pads")
        XCTAssertGreaterThan(heading.frame.minY, padTop - 120, "heading sits just above the pads")
        attach(app, "FL_H2_1 Day 14:20 · sr")

        app.buttons["home.action.diaper"].tap()
        XCTAssertTrue(app.buttons["home.tray.diaper.wet"].waitForExistence(timeout: 5), "a pad tap stays on Home")
        XCTAssertFalse(app.buttons["diaper.sheet.wet"].exists, "no sheet on tap (ADR-042)")
    }

    /// FL_H2_2: Night look + Night Calm shows the bare Home; `Prikaži sve` reveals, `Sakrij` hides, and leaving Home,
    /// going to the background or relaunching collapses it again (never stored).
    func testNightShowEverythingRevealsAndCollapsesWithoutPersistence() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock)
        let link = app.buttons["home.night.showAll"]
        XCTAssertTrue(link.waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        XCTAssertTrue(element(app, "home.hero").exists)
        XCTAssertFalse(element(app, "home.danas").exists, "bare Night Home hides Danas")
        XCTAssertFalse(app.buttons["home.recent.allEntries"].exists, "bare Night Home hides the entries")
        XCTAssertEqual(link.label, "Prikaži sve")
        XCTAssertGreaterThanOrEqual(link.frame.height, 44)
        for pad in padButtons(app) { XCTAssertTrue(pad.isHittable, pad.identifier) }
        XCTAssertLessThan(element(app, "home.hero").frame.maxY, link.frame.minY, "link sits under the hero")
        XCTAssertEqual(link.value as? String, "Skupljeno", "VoiceOver hears the state (H4)")
        attach(app, "FL_H2_2 Night 03:17 · bare")

        reveal(app)
        XCTAssertEqual(link.value as? String, "Prošireno")
        attach(app, "FL_H2_2 Night 03:17 · Prikaži sve")
        link.tap()
        XCTAssertTrue(waitForAbsence(element(app, "home.danas")), "Sakrij hides Danas again")
        XCTAssertEqual(link.label, "Prikaži sve")

        reveal(app)
        app.buttons["primary.tab.rhythm"].tap()
        app.buttons["primary.tab.home"].tap()
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, "home.danas").exists, "leaving Home collapses")

        reveal(app)
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 8))
        XCTAssertTrue(waitForAbsence(element(app, "home.danas")), "background collapses")

        reveal(app)
        app.terminate()
        app.launchArguments = Self.nightClock
        app.launch()
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 12))
        XCTAssertFalse(element(app, "home.danas").exists, "relaunch starts bare: nothing stored")
    }

    /// H2 review carry: when the night rule turns off while the content is revealed (the sun toggle at 03:17),
    /// the reveal resets, so turning Night back on starts bare again.
    func testNightRevealCollapsesWhenTheSunToggleEndsTheNightRule() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock)
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        reveal(app)

        let toggle = app.buttons["home.theme.toggle"]
        toggle.tap()
        XCTAssertTrue(waitForAbsence(app.buttons["home.night.showAll"]), "Day look ends the bare night")
        XCTAssertTrue(element(app, "home.danas").exists, "the full Home shows by day look")

        toggle.tap()
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["home.night.showAll"].label, "Prikaži sve")
        XCTAssertTrue(waitForAbsence(element(app, "home.danas")), "the reveal reset with the rule")
    }

    /// Dark look by day keeps the full Home (the night rule needs Night Calm hours too).
    func testDarkLookByDayKeepsFullHome() throws {
        let app = launch(scenario: "home-populated-dark", Self.dayClock)
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 12))
        try skipIfPadsStacked(app)
        XCTAssertFalse(app.buttons["home.night.showAll"].exists)
        XCTAssertTrue(app.staticTexts["Poslednji zapisi"].firstMatch.exists)
        attach(app, "Dark look 14:20 · full Home")
    }

    /// FL_H2_3: Serbian at AX5 scrolls naturally with no clipped action and no target under 44 pt.
    /// Needs genuine AX5 (`xcrun simctl ui <device> content_size accessibility-extra-extra-extra-large`),
    /// as in the Codemagic R9 AX5 pass; at other sizes it skips rather than pass vacuously.
    func testSerbianAX5DayScrollsWithoutClippedActions() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        XCTAssertTrue(app.buttons["home.action.feed"].waitForExistence(timeout: 12))
        try skipUnlessGenuineAX5(app)
        assertPadsReachable(app)
        attach(app, "FL_H2_3 AX5 Day · sr")

        let allEntries = app.buttons["home.recent.allEntries"]
        scrollIntoView(allEntries, in: app)
        XCTAssertTrue(isVisibleAbovePads(allEntries, in: app), "Svi zapisi reachable by scrolling: \(allEntries.frame)")
        XCTAssertGreaterThanOrEqual(allEntries.frame.height, 44)
        assertPadsReachable(app)
    }

    /// FL_H2_3 at night: the link keeps a 44 pt target and still reveals at AX5.
    func testSerbianAX5NightLinkKeepsTargetAndReveals() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock)
        let link = app.buttons["home.night.showAll"]
        XCTAssertTrue(link.waitForExistence(timeout: 12))
        try skipUnlessGenuineAX5(app)
        scrollIntoView(link, in: app)
        XCTAssertTrue(isVisibleAbovePads(link, in: app), "night link reachable by scrolling: \(link.frame)")
        XCTAssertGreaterThanOrEqual(link.frame.height, 44)
        XCTAssertGreaterThanOrEqual(link.frame.width, 44)
        assertPadsReachable(app)
        attach(app, "FL_H2_3 AX5 Night · sr")
        link.tap()
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 5))
    }

    /// At AX5 the header's words fill the room above the pads. Its buttons stay beside the name on the first line,
    /// where neither the pads nor the confirmation reach them.
    func testSerbianAX5HeaderButtonsStayBesideTheName() throws {
        let looks = [("home-active-timers-dark", Self.nightClock), ("home-populated-light", Self.dayClock)]
        for (scenario, clock) in looks {
            let app = launch(scenario: scenario, clock)
            XCTAssertTrue(app.buttons["home.action.feed"].waitForExistence(timeout: 12))
            try skipUnlessGenuineAX5(app)
            attach(app, "AX5 header buttons · \(scenario)")
            let name = app.staticTexts["Sunce"].firstMatch
            XCTAssertTrue(name.exists)
            for identifier in ["home.theme.toggle", "home.header.menu"] {
                let button = app.buttons[identifier]
                XCTAssertTrue(isVisibleAbovePads(button, in: app), "\(identifier) \(button.frame)")
                XCTAssertLessThan(button.frame.midY, name.frame.maxY, "\(identifier) is beside the name")
            }
        }
    }

    // MARK: - Helpers

    private func launch(scenario: String, _ extraArgs: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + extraArgs
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func padButtons(_ app: XCUIApplication) -> [XCUIElement] {
        ["home.action.feed", "home.action.diaper", "home.action.sleep"].map { app.buttons[$0] }
    }

    private func assertPadsReachable(_ app: XCUIApplication) {
        for pad in padButtons(app) {
            XCTAssertTrue(pad.isHittable, "\(pad.identifier) \(pad.frame)")
            XCTAssertGreaterThanOrEqual(pad.frame.height, 76, "\(pad.identifier) \(pad.frame)")
            XCTAssertGreaterThanOrEqual(pad.frame.width, 44, "\(pad.identifier) \(pad.frame)")
        }
    }

    /// At AX3+ the pads stack vertically; side by side means the simulator is not at AX5.
    private func skipUnlessGenuineAX5(_ app: XCUIApplication) throws {
        try XCTSkipUnless(
            padsAreStacked(app),
            "Needs genuine AX5: xcrun simctl ui <device> content_size accessibility-extra-extra-extra-large")
    }

    /// The default-size layout checks do not apply at AX3+ (spec §3), where the pads stack.
    private func skipIfPadsStacked(_ app: XCUIApplication) throws {
        try XCTSkipIf(padsAreStacked(app), "Default text size only; AX sizes are covered by the AX5 tests")
    }

    private func padsAreStacked(_ app: XCUIApplication) -> Bool {
        app.buttons["home.action.feed"].frame.maxY <= app.buttons["home.action.diaper"].frame.minY
    }

    /// XCUITest can call an element hittable while the pinned pads cover it, so check it clears the pads.
    private func isVisibleAbovePads(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let padTop = app.buttons["home.action.feed"].frame.minY
        return element.exists && element.isHittable && element.frame.maxY <= padTop && element.frame.minY >= 0
    }

    /// Flicks up until the element shows above the pads. At AX5 one flick is taller than that gap, so it can jump past
    /// the element when a label gets longer; then short drags without momentum bring it back.
    private func scrollIntoView(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<20 where !isVisibleAbovePads(element, in: app) {
            if element.exists, element.frame.minY < 0 {
                let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.14))
                let lower = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
                top.press(forDuration: 0.05, thenDragTo: lower, withVelocity: .default, thenHoldForDuration: 0.2)
            } else {
                scrollContentUp(app)
            }
        }
    }

    /// Drags inside the visible content above the pinned pads; at AX5 a centred swipe lands on the pads instead.
    private func scrollContentUp(_ app: XCUIApplication) {
        let window = app.windows.firstMatch.frame
        let padTop = app.buttons["home.action.feed"].frame.minY
        let startY = max(0.12, min(0.8, (padTop - 24) / window.height))
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: startY))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)))
    }

    private func reveal(_ app: XCUIApplication) {
        let link = app.buttons["home.night.showAll"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 5), "Prikaži sve reveals Danas")
        XCTAssertEqual(link.label, "Sakrij")
    }

    private func waitForAbsence(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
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
