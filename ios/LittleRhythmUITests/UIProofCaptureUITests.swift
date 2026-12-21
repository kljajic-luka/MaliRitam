import Foundation

#if canImport(XCTest)
import XCTest

/// The stills of the "UI proof" job (`scripts/ci/ui_proof.sh`): every tab, the pads tray and the feed sheet, by day
/// and at night, on synthetic data with a frozen clock. The script runs it on a 375 pt Simulator, once at the
/// standard text size and once at AX5, so the size comes from the Simulator and never from this file.
@MainActor
final class UIProofCaptureUITests: XCTestCase {
    private struct Look {
        let name: String
        let scenario: String
        let clock: String
    }

    /// 14:20 in Belgrade.
    private static let day = Look(name: "Day", scenario: "home-populated-light", clock: "2026-11-27T13:20:00Z")
    /// 03:17 in Belgrade, inside Night Calm: Home is the bare Night Home.
    private static let night = Look(name: "Night", scenario: "home-populated-dark", clock: "2026-11-27T02:17:00Z")

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testDaySurfaces() { captureSurfaces(Self.day) }

    func testNightSurfaces() { captureSurfaces(Self.night) }

    private func captureSurfaces(_ look: Look) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", look.scenario,
            "-UITestClockISO", look.clock, "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()

        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 20), "Home did not open")
        for pad in ["feed", "diaper", "sleep"] {
            XCTAssertTrue(app.buttons["home.action.\(pad)"].isHittable, "The \(pad) pad must be reachable")
        }
        still(app, "Home \(look.name)")

        for (tab, name, landmark) in [
            ("rhythm", "Ritam", "ritam.day.0"),
            ("science", "Nauka", "nauka.article.fenton"),
            ("history", "Zapisi", "zapisi.filter.all"),
        ] {
            app.buttons["primary.tab.\(tab)"].tap()
            let mark = app.descendants(matching: .any)[landmark].firstMatch
            XCTAssertTrue(mark.waitForExistence(timeout: 10), "\(name) did not open")
            still(app, "\(name) \(look.name)")
        }

        app.buttons["primary.tab.home"].tap()
        let diaper = app.buttons["home.action.diaper"]
        XCTAssertTrue(diaper.waitForExistence(timeout: 10))
        diaper.tap()
        // At the largest text sizes a tray that does not fit opens the full sheet instead (`ADR-042`).
        let choice = app.buttons.matching(
            NSPredicate(format: "identifier IN %@", ["home.tray.diaper.wet", "diaper.sheet.wet"])
        ).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 10), "The diaper pad offered no choice")
        still(app, "Home diaper choices \(look.name)")
    }

    /// Stills are taken after animations settle (`premium-ui` visual gate: at least 1.2 s).
    private func still(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 1.3)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Proof \(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
