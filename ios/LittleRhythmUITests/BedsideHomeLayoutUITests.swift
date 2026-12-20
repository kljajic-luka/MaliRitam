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
    private static let ax5 = [
        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge",
    ]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// FL_H2_1: ordinary Day shows hero, Danas and the `Poslednji zapisi` heading peeking above 76 pt pads;
    /// a pad tap still opens its sheet in this PR.
    func testDayFirstScreenAnchorsHeroDanasAndPeekAbove76ptPads() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock)
        let danas = element(app, "home.danas")
        XCTAssertTrue(danas.waitForExistence(timeout: 12))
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
        XCTAssertTrue(app.buttons["diaper.sheet.wet"].waitForExistence(timeout: 5), "pad still opens its sheet")
    }

    /// FL_H2_2: Night look + Night Calm shows the bare Home; `Prikaži sve` reveals, `Sakrij` hides, and leaving Home,
    /// going to the background or relaunching collapses it again (never stored).
    func testNightShowEverythingRevealsAndCollapsesWithoutPersistence() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock)
        let link = app.buttons["home.night.showAll"]
        XCTAssertTrue(link.waitForExistence(timeout: 12))
        XCTAssertTrue(element(app, "home.hero").exists)
        XCTAssertFalse(element(app, "home.danas").exists, "bare Night Home hides Danas")
        XCTAssertFalse(app.buttons["home.recent.allEntries"].exists, "bare Night Home hides the entries")
        XCTAssertEqual(link.label, "Prikaži sve")
        XCTAssertGreaterThanOrEqual(link.frame.height, 44)
        for pad in padButtons(app) { XCTAssertTrue(pad.isHittable, pad.identifier) }
        XCTAssertLessThan(element(app, "home.hero").frame.maxY, link.frame.minY, "link sits under the hero")
        attach(app, "FL_H2_2 Night 03:17 · bare")

        reveal(app)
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

    /// Dark look by day keeps the full Home (the night rule needs Night Calm hours too).
    func testDarkLookByDayKeepsFullHome() throws {
        let app = launch(scenario: "home-populated-dark", Self.dayClock)
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 12))
        XCTAssertFalse(app.buttons["home.night.showAll"].exists)
        XCTAssertTrue(app.staticTexts["Poslednji zapisi"].firstMatch.exists)
        attach(app, "Dark look 14:20 · full Home")
    }

    /// FL_H2_3: Serbian at AX5 scrolls naturally with no clipped action and no target under 44 pt.
    func testSerbianAX5DayScrollsWithoutClippedActions() throws {
        let app = launch(scenario: "home-populated-light", Self.dayClock + Self.ax5)
        XCTAssertTrue(app.buttons["home.action.feed"].waitForExistence(timeout: 12))
        assertPadsReachable(app)
        attach(app, "FL_H2_3 AX5 Day · sr")

        let allEntries = app.buttons["home.recent.allEntries"]
        for _ in 0..<8 where !(allEntries.exists && allEntries.isHittable) { app.swipeUp() }
        XCTAssertTrue(allEntries.isHittable, "Svi zapisi reachable by scrolling: \(allEntries.frame)")
        XCTAssertGreaterThanOrEqual(allEntries.frame.height, 44)
        assertPadsReachable(app)
    }

    /// FL_H2_3 at night: the link keeps a 44 pt target and still reveals at AX5.
    func testSerbianAX5NightLinkKeepsTargetAndReveals() throws {
        let app = launch(scenario: "home-populated-dark", Self.nightClock + Self.ax5)
        let link = app.buttons["home.night.showAll"]
        XCTAssertTrue(link.waitForExistence(timeout: 12))
        if !link.isHittable { app.swipeUp() }
        XCTAssertTrue(link.isHittable, "\(link.frame)")
        XCTAssertGreaterThanOrEqual(link.frame.height, 44)
        XCTAssertGreaterThanOrEqual(link.frame.width, 44)
        assertPadsReachable(app)
        attach(app, "FL_H2_3 AX5 Night · sr")
        link.tap()
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 5))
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
