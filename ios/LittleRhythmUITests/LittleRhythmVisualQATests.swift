import Foundation

#if canImport(XCTest)
import XCTest

/// Automated Visual & Screenshot QA Harness (`SYNTHETIC SIMULATOR CAPTURE`).
/// Launches deterministic `-UITestSeedScenario <name>` states and attaches labeled PNGs
/// for all 11 visual QA matrix scenarios defined in `05-ENGINEERING-QA-CICD-AND-OPERATIONS.md` §3 Layer 3.
@MainActor
final class LittleRhythmVisualQATests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testGenerateVisualQAScreenshotMatrix() throws {
        try captureOnboardingAndHomeScenarios()
        try captureTabAndUtilityScenarios()
    }

    private func captureOnboardingAndHomeScenarios() throws {
        // 01. Onboarding Light & Dark
        try launchScenario(
            "onboarding-light",
            extraArgs: ["-UITestClockISO", "2026-11-27T11:00:00Z", "-UITestTimeZone", "Europe/Belgrade"],
            waitForText: "Miran prostor za ritam tvoje bebe."
        ) { app in
            attachScreenshot(of: app, named: "01-onboarding-light.png")
        }
        try launchScenario(
            "onboarding-dark",
            extraArgs: ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"],
            waitForText: "Miran prostor za ritam tvoje bebe."
        ) { app in
            attachScreenshot(of: app, named: "01-onboarding-dark.png")
        }

        // 02. Home Empty & 3-Day Gap (Light)
        try launchScenario("home-empty-light", waitForText: "Ovde je mirno dok ne stigne prvi zapis.") { app in
            attachScreenshot(of: app, named: "02-home-empty-light.png")
        }
        try launchScenario("home-3day-gap-light", waitForText: "Poslednji zapisi") { app in
            attachScreenshot(of: app, named: "02-home-3day-gap-light.png")
        }

        // 03. Home Populated Light & Dark
        try launchScenario("home-populated-light", waitForText: "Poslednji zapisi") { app in
            attachScreenshot(of: app, named: "03-home-populated-light.png")
        }
        // Pinned to 14:20 Belgrade: a dark Home inside Night Calm is the bare Night Home (`ADR-042`), so wall time
        // must not decide which layout this capture shows.
        try launchScenario(
            "home-populated-dark",
            extraArgs: ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"],
            waitForText: "Poslednji zapisi"
        ) { app in
            attachScreenshot(of: app, named: "03-home-populated-dark.png")
        }
        try launchScenario(
            "home-populated-dark",
            extraArgs: ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"],
            waitForText: "Prikaži sve"
        ) { app in
            attachScreenshot(of: app, named: "03-home-night-bare.png")
        }

        // 04. Home Active Sleep & Feed Timers (Dark)
        try launchScenario("home-active-timers-dark", waitForText: "Spava") { app in
            attachScreenshot(of: app, named: "04-home-active-sleep-and-feed-dark.png")
        }

        // 05. Home AX5 Dynamic Type is captured at genuine AX5 (via `simctl ui content_size`)
        // in `R9AccessibilityUITests` (`07-ax5-sr-day` and `08-ax5-en-night`).
    }

    private func captureTabAndUtilityScenarios() throws {
        // 06. Feed Sheet Quick & Live Dual-Side Timer (Dark)
        try launchScenario("home-active-timers-dark", waitForText: "Dojenje") { app in
            let feedButton = app.buttons["home.action.feed"]
            XCTAssertTrue(feedButton.waitForExistence(timeout: 3))
            let window = app.windows.firstMatch
            let tabBarMinY = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : window.frame.maxY
            var attempts = 0
            while (!feedButton.isHittable || feedButton.frame.maxY > tabBarMinY - 12) && attempts < 3 {
                let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.40))
                start.press(forDuration: 0.05, thenDragTo: end)
                attempts += 1
            }
            feedButton.press(forDuration: 0.8)  // A tap would end the feed (Završi podoj); holding opens its sheet.
            XCTAssertTrue(app.buttons["feed.sheet.saveNursing"].waitForExistence(timeout: 5))
            attachScreenshot(of: app, named: "06-feed-sheet-quick-and-timer-dark.png")
        }

        // 07. Home pill after a save ("Hranjenje · 10 min · Izmeni · Poništi")
        try launchScenario("home-saved-undo", waitForText: "Hranjenje, 10 min") { app in
            XCTAssertTrue(app.buttons["Poništi"].exists)
            attachScreenshot(of: app, named: "07-home-saved-undo-and-error-states.png")
        }

        // 08. Ritam 24-Hour Concentric Radial Clock & Charts (Light & Dark)
        // Wait >= 0.8 s so the 0.55–0.60 s ring draw-in (spec §4) finishes before capture.
        try launchScenario("ritam-light", waitForText: "24-časovni sat ritma") { app in
            Thread.sleep(forTimeInterval: 0.9)
            attachScreenshot(of: app, named: "08-ritam-clock-and-charts-light.png")
        }
        try launchScenario("ritam-dark", waitForText: "24-časovni sat ritma") { app in
            Thread.sleep(forTimeInterval: 0.9)
            attachScreenshot(of: app, named: "08-ritam-clock-dark.png")
        }

        // 09. Nauka Blumberg Decoder & Research Cards (Light)
        try launchScenario("nauka-light", waitForText: "Da li je ovo normalno?") { app in
            attachScreenshot(of: app, named: "09-nauka-decoder-and-cards-light.png")
        }

        // 10. Zapisi Day-Grouped History & Private Dnevna nega (Light)
        try launchScenario("zapisi-care-light", waitForText: "Upravljaj negom") { app in
            attachScreenshot(of: app, named: "10-zapisi-day-grouped-and-care-light.png")
        }

        // 11. Shift Handoff / Checkup / Family Postcard (Light)
        try launchScenario("home-populated-light", waitForText: "Poslednji zapisi") { app in
            let viewsMenu = app.buttons["home.header.menu"]
            XCTAssertTrue(viewsMenu.waitForExistence(timeout: 3))
            viewsMenu.tap()
            let postcardButton = app.buttons["Dnevna razglednica"]
            XCTAssertTrue(postcardButton.waitForExistence(timeout: 3))
            postcardButton.tap()
            XCTAssertTrue(app.buttons["postcard.action.shareImage"].waitForExistence(timeout: 5))
            attachScreenshot(of: app, named: "11-handoff-checkup-postcard-light.png")
        }
    }

    private func launchScenario(
        _ scenario: String,
        extraArgs: [String] = [],
        waitForText: String,
        action: (XCUIApplication) throws -> Void
    ) throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + extraArgs
        app.launch()
        let target = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", waitForText))
            .firstMatch
        XCTAssertTrue(
            target.waitForExistence(timeout: 12),
            "Expected '\(waitForText)' in scenario \(scenario)"
        )
        try action(app)
        app.terminate()
    }

    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
