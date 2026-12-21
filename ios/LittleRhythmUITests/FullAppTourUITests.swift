import Foundation

#if canImport(XCTest)
import XCTest

/// Slow, lenient "show me everything" tour for Simulator video (Product Owner walkthrough).
///
/// Broad sightseeing steps tolerate unavailable controls. The Zapisi filter sequence must complete.
/// All data is synthetic seeded demo data.
/// Screens are attached as `tour-NN-name` PNGs so `ios-screenshots` can export them next to the video.
@MainActor
final class FullAppTourUITests: XCTestCase {
    private var step = 0

    override func setUpWithError() throws {
        continueAfterFailure = true
        step = 0
    }

    /// Home: theme toggle, scroll, every capture sheet (feed, sleep, diaper), recent entries.
    func testTourHomeAndCaptureSheets() {
        let app = launch(scenario: "home-populated-light")
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))
        snap(app, "home-light")
        tapIfPresent(app.buttons["home.theme.toggle"])
        snap(app, "home-night")
        tapIfPresent(app.buttons["home.theme.toggle"])
        scrollThrough(app, name: "home-scroll", swipes: 3)

        let pads = [("home.action.feed", "feed"), ("home.action.sleep", "sleep"), ("home.action.diaper", "diaper")]
        for (pad, name) in pads where holdIfPresent(app.buttons[pad]) {
            snap(app, "capture-\(name)-sheet")
            scrollThrough(app, name: "capture-\(name)-more", swipes: 1)
            dismissSheet(app)
        }
        if tapIfPresent(app.buttons["home.recent.allEntries"]) { snap(app, "home-all-entries") }
    }

    /// Header menu: shift handoff, checkup, postcard, settings (scrolled end to end), feedback.
    func testTourMenusAndSettings() {
        let app = launch(scenario: "home-populated-light")
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))

        for (item, name) in [("Za smenu", "handoff"), ("Za pregled", "checkup"), ("Dnevna razglednica", "postcard")] {
            if openHeaderMenu(app), tapIfPresent(app.buttons[item]) {
                snap(app, "menu-\(name)")
                scrollThrough(app, name: "menu-\(name)-more", swipes: 1)
                dismissSheet(app)
            }
        }
        if openHeaderMenu(app), tapIfPresent(app.buttons["Podešavanja"]) {
            snap(app, "settings-top")
            scrollThrough(app, name: "settings-scroll", swipes: 6)
            if tapIfPresent(app.buttons["settings.feedback.row"]) {
                snap(app, "settings-feedback")
                dismissSheet(app)
            }
            dismissSheet(app)
        }
    }

    /// Ritam (clock, day strip, share), Nauka (cards, decoder, article), Zapisi (filters, row menu, care).
    func testTourRitamNaukaZapisi() {
        let app = launch(scenario: "home-populated-light")
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))

        tapIfPresent(app.buttons["primary.tab.rhythm"])
        snap(app, "ritam-today")
        for day in 1...3 where tapIfPresent(app.buttons["ritam.day.\(day)"]) { snap(app, "ritam-day-\(day)") }
        scrollThrough(app, name: "ritam-scroll", swipes: 2)
        if tapIfPresent(app.buttons["ritam.share"]) {
            snap(app, "ritam-share")
            dismissSheet(app)
        }

        tapIfPresent(app.buttons["primary.tab.science"])
        snap(app, "nauka-top")
        scrollThrough(app, name: "nauka-scroll", swipes: 4)
        if tapIfPresent(app.descendants(matching: .any)["nauka.article.fenton"].firstMatch) {
            snap(app, "nauka-article")
            scrollThrough(app, name: "nauka-article-scroll", swipes: 3)
            let back = app.navigationBars.buttons.firstMatch
            if back.exists { back.tap() }
        }

        tapIfPresent(app.buttons["primary.tab.history"])
        snap(app, "zapisi-all")
        let filters = app.scrollViews["zapisi.filters"]
        XCTAssertTrue(filters.waitForExistence(timeout: 5))
        for slug in ["sleep", "feed", "diaper", "tummyTime", "care", "all"] {
            selectHistoryFilter(slug, in: filters, app: app)
        }
        if tapIfPresent(app.buttons["zapisi.row.menu"].firstMatch), tapIfPresent(app.buttons["Izmeni"].firstMatch) {
            snap(app, "zapisi-edit-entry")
            dismissSheet(app)
        }
    }

    func testTourDayTwoRitam() {
        for theme in ["light", "dark"] {
            let app = launch(scenario: "ritam-day-two-\(theme)")
            let summary = app.descendants(matching: .any)["ritam.clock.centerSummary"].firstMatch
            XCTAssertTrue(summary.waitForExistence(timeout: 12))
            snap(app, "ritam-day-two-\(theme)")
            app.terminate()
        }
    }

    /// Private `Dnevna nega` (Vitamin D template) on the care-seeded scenario.
    func testTourPrivateCareLog() {
        let app = launch(scenario: "zapisi-care-light")
        let manage = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Upravljaj negom")).firstMatch
        XCTAssertTrue(manage.waitForExistence(timeout: 12))
        snap(app, "care-zapisi")
        manage.tap()
        snap(app, "care-manage")
        if tapIfPresent(app.buttons["Vitamin D"]) { snap(app, "care-template") }
        dismissSheet(app)
    }

    /// Welcome flow, empty states and night mode without seeded data.
    func testTourOnboardingAndEmptyStates() {
        let app = launch(scenario: "onboarding-light")
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        snap(app, "onboarding-welcome")
        tapIfPresent(app.buttons["onboarding.birthDateToggle"])
        snap(app, "onboarding-birthdate")
        tapIfPresent(app.buttons["onboarding.skip"])
        snap(app, "home-empty")
        tapIfPresent(app.buttons["primary.tab.rhythm"])
        snap(app, "ritam-empty")
        tapIfPresent(app.buttons["primary.tab.science"])
        snap(app, "nauka-empty-data")
        tapIfPresent(app.buttons["primary.tab.history"])
        snap(app, "zapisi-empty")
    }

    // MARK: - Helpers

    private func launch(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario,
            "-UITestClockISO", "2026-12-04T17:00:00Z", "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        return app
    }

    @discardableResult
    /// Holding a pad opens its full sheet (`ADR-042`). The app asks for 0.5 s; on a busy Mac a hold of 0.8 s was
    /// once taken for a tap, so the UI proof tests hold for 1.5 s.
    private func holdIfPresent(_ element: XCUIElement, timeout: TimeInterval = 4) -> Bool {
        guard element.waitForExistence(timeout: timeout), element.isHittable else { return false }
        element.press(forDuration: 1.5)
        pause(1.0)
        return true
    }

    private func tapIfPresent(_ element: XCUIElement, timeout: TimeInterval = 4) -> Bool {
        guard element.waitForExistence(timeout: timeout), element.isHittable else { return false }
        element.tap()
        pause(1.0)
        return true
    }

    private func selectHistoryFilter(_ slug: String, in filters: XCUIElement, app: XCUIApplication) {
        let chip = app.buttons["zapisi.filter.\(slug)"]
        guard chip.waitForExistence(timeout: 5) else {
            XCTFail("Zapisi filter \(slug) did not appear")
            return
        }
        // Exists is true even when Care's auto-centering has moved Sve outside the viewport.
        for _ in 0..<4 where !filterIsVisible(chip, in: filters) {
            if chip.frame.minX < filters.frame.minX {
                filters.swipeRight()
            } else {
                filters.swipeLeft()
            }
        }
        guard filterIsVisible(chip, in: filters) else {
            XCTFail("Could not scroll to Zapisi filter \(slug)")
            return
        }
        chip.tap()
        XCTAssertTrue(chip.isSelected, "Zapisi did not select \(slug)")
        snap(app, "zapisi-filter-\(slug)")
    }

    private func filterIsVisible(_ chip: XCUIElement, in filters: XCUIElement) -> Bool {
        // XCTest can fail while looking up hittability for an off-screen chip.
        let frame = chip.frame
        return !frame.isEmpty && filters.frame.contains(frame)
    }

    private func openHeaderMenu(_ app: XCUIApplication) -> Bool {
        tapIfPresent(app.buttons["home.header.menu"])
    }

    private func dismissSheet(_ app: XCUIApplication) {
        for label in ["Zatvori", "Otkaži", "Nazad"] {
            let button = app.buttons[label].firstMatch
            if button.exists {
                button.tap()
                pause(0.8)
                return
            }
        }
        app.swipeDown(velocity: .fast)
        pause(0.8)
    }

    private func scrollThrough(_ app: XCUIApplication, name: String, swipes: Int) {
        for index in 1...max(swipes, 1) {
            app.swipeUp()
            pause(0.8)
            snap(app, "\(name)-\(index)")
        }
        for _ in 1...max(swipes, 1) { app.swipeDown(velocity: .fast) }
        pause(0.6)
    }

    private func snap(_ app: XCUIApplication, _ name: String) {
        pause(1.2)
        step += 1
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = String(format: "tour-%02d-%@", step, name)
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func pause(_ seconds: TimeInterval) {
        let timer = expectation(description: "tour pause")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { timer.fulfill() }
        wait(for: [timer], timeout: seconds + 1.0)
    }
}
#endif
