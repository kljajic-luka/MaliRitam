import Foundation

#if canImport(XCTest)
import XCTest

/// AX5 Dynamic Type and Night-mode accessibility audits for Zajedno UI flows (Spec §5).
@MainActor
final class ZajednoAccessibilityUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testZajednoAX5SerbianDayAudit() throws {
        var auditFailures: [String] = []
        let app = launchApp(
            scenario: "home-populated-light",
            zajednoMode: "hug",
            contentSizeCategory: "UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge"
        )

        let hugBanner = app.descendants(matching: .any)["zajedno.hug.received"].firstMatch
        XCTAssertTrue(hugBanner.waitForExistence(timeout: 12))
        try runAudit(app, screen: "zajedno.home.hug.ax5.day", failures: &auditFailures)

        let sendHug = app.buttons["zajedno.hug.send"]
        scrollTo(sendHug, in: app)
        XCTAssertTrue(sendHug.isHittable)

        openZajednoDetail(in: app, screen: "zajedno.settings.ax5.day", failures: &auditFailures)

        XCTAssertTrue(app.textFields["zajedno.displayName.field"].waitForExistence(timeout: 5))
        let stopButton = app.buttons["zajedno.stopSharing.button"]
        scrollTo(stopButton, in: app)
        try runAudit(app, screen: "zajedno.detail.sharing.ax5.day", failures: &auditFailures)

        XCTAssertTrue(auditFailures.isEmpty, auditFailures.joined(separator: "\n"))
    }

    func testZajednoNightConflictAndUnavailableAudit() throws {
        var auditFailures: [String] = []
        let conflictApp = launchApp(scenario: "home-populated-dark", zajednoMode: "conflict")
        XCTAssertTrue(conflictApp.descendants(matching: .any)["zajedno.timerConflict.banner"].firstMatch.exists)
        try runAudit(conflictApp, screen: "zajedno.home.conflict.night", failures: &auditFailures)
        conflictApp.terminate()

        let unavailableApp = launchApp(scenario: "home-populated-dark", zajednoMode: "unavailable")
        openZajednoDetail(in: unavailableApp, screen: "zajedno.settings.night", failures: &auditFailures)
        XCTAssertTrue(
            unavailableApp.descendants(matching: .any)["zajedno.unavailable.card"].firstMatch.waitForExistence(
                timeout: 5
            )
        )
        try runAudit(unavailableApp, screen: "zajedno.detail.unavailable.night", failures: &auditFailures)

        XCTAssertTrue(auditFailures.isEmpty, auditFailures.joined(separator: "\n"))
    }

    private func launchApp(
        scenario: String,
        zajednoMode: String,
        contentSizeCategory: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        var args = [
            "-UITestResetLocalData",
            "-UITestSeedScenario", scenario,
            "-UITestZajednoMode", zajednoMode,
            "-UITestClockISO", "2026-11-30T10:00:00Z",
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        if let contentSizeCategory {
            args.append(contentsOf: ["-UIPreferredContentSizeCategoryName", contentSizeCategory])
        }
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))
        return app
    }

    private func openZajednoDetail(in app: XCUIApplication, screen: String, failures: inout [String]) {
        let headerMenu = app.buttons["home.header.menu"]
        XCTAssertTrue(headerMenu.waitForExistence(timeout: 5))
        headerMenu.tap()

        let settingsButton = app.buttons["Podešavanja"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        let zajednoRow = app.descendants(matching: .any)["settings.zajedno.row"].firstMatch
        scrollTo(zajednoRow, in: app)
        if let auditFailures = try? captureAudit(app, screen: screen) {
            failures.append(contentsOf: auditFailures)
        }
        zajednoRow.tap()
    }

    private func runAudit(_ app: XCUIApplication, screen: String, failures: inout [String]) throws {
        var found: [String] = []
        try AccessibilityAuditSupport.audit(app, screen: screen, recordedFailures: &found)
        failures.append(contentsOf: found)
    }

    private func captureAudit(_ app: XCUIApplication, screen: String) throws -> [String] {
        var found: [String] = []
        try AccessibilityAuditSupport.audit(app, screen: screen, recordedFailures: &found)
        return found
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews.firstMatch
        for index in 0..<18 {
            if element.isHittable { return }
            let target = scroll.exists ? scroll : app
            if index % 2 == 0 {
                target.swipeUp(velocity: .default)
            } else {
                let start = target.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.8))
                let end = target.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.25))
                start.press(forDuration: 0.01, thenDragTo: end)
            }
        }
        XCTAssertTrue(element.waitForExistence(timeout: 3) && element.isHittable, element.debugDescription)
    }
}
#endif
