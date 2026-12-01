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
            waitForText: "Mirno mesto za bebin ritam."
        ) { app in
            attachScreenshot(of: app, named: "01-onboarding-light.png")
        }
        try launchScenario(
            "onboarding-dark",
            extraArgs: ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"],
            waitForText: "Mirno mesto za bebin ritam."
        ) { app in
            attachScreenshot(of: app, named: "01-onboarding-dark.png")
        }

        // 02. Home Empty & 3-Day Gap (Light)
        try launchScenario("home-empty-light", waitForText: "Poslednji zapisi") { app in
            attachScreenshot(of: app, named: "02-home-empty-light.png")
        }
        try launchScenario("home-3day-gap-light", waitForText: "Poslednji zapisi") { app in
            attachScreenshot(of: app, named: "02-home-3day-gap-light.png")
        }

        // 03. Home Populated Light & Dark
        try launchScenario("home-populated-light", waitForText: "Poslednji zapisi") { app in
            attachScreenshot(of: app, named: "03-home-populated-light.png")
        }
        try launchScenario("home-populated-dark", waitForText: "Poslednji zapisi") { app in
            attachScreenshot(of: app, named: "03-home-populated-dark.png")
        }

        // 04. Home Active Sleep & Feed Timers (Dark)
        try launchScenario("home-active-timers-dark", waitForText: "Spava") { app in
            attachScreenshot(of: app, named: "04-home-active-sleep-and-feed-dark.png")
        }

        // 05. Home AX5 Accessibility Dynamic Type (Light)
        try launchScenario(
            "home-populated-light",
            extraArgs: [
                "-UIPreferredContentSizeCategoryName",
                "UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge",
            ],
            waitForText: "Poslednji zapisi"
        ) { app in
            attachScreenshot(of: app, named: "05-home-ax5-accessibility-light.png")
        }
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
            feedButton.tap()
            XCTAssertTrue(app.buttons["feed.sheet.saveNursing"].waitForExistence(timeout: 5))
            attachScreenshot(of: app, named: "06-feed-sheet-quick-and-timer-dark.png")
        }

        // 07. Home Saved Undo Banner ("Hranjenje je sačuvano · Poništi")
        try launchScenario("home-saved-undo", waitForText: "Hranjenje je sačuvano") { app in
            XCTAssertTrue(app.buttons["Poništi"].exists)
            attachScreenshot(of: app, named: "07-home-saved-undo-and-error-states.png")
        }

        // 08. Ritam 24-Hour Concentric Radial Clock & Charts (Light & Dark)
        try launchScenario("ritam-light", waitForText: "24-časovni sat ritma") { app in
            attachScreenshot(of: app, named: "08-ritam-clock-and-charts-light.png")
        }
        try launchScenario("ritam-dark", waitForText: "24-časovni sat ritma") { app in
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
            let viewsMenu = app.buttons["Pregledi"]
            XCTAssertTrue(viewsMenu.waitForExistence(timeout: 3))
            viewsMenu.tap()
            let postcardButton = app.buttons["Dnevna razglednica"]
            XCTAssertTrue(postcardButton.waitForExistence(timeout: 3))
            postcardButton.tap()
            XCTAssertTrue(
                app.descendants(matching: .any)
                    .matching(NSPredicate(format: "label CONTAINS %@", "Pregled poruke za poslednja 24 sata"))
                    .firstMatch
                    .waitForExistence(timeout: 3)
            )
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
