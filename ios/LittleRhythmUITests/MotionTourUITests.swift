import Foundation

#if canImport(XCTest)
import XCTest

/// Deterministic synthetic-seeded motion review tour for Tier 4 Simulator video (`ADR-024`).
@MainActor
final class MotionTourUITests: XCTestCase {
    private var recordedAuditFailures: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        recordedAuditFailures = []
    }

    func testCalmPremiumMotionTourAndTabAccessibilityAudits() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "home-populated-light"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Poslednji zapisi"].waitForExistence(timeout: 12))
        pauseForVideo()
        try auditTab(app, screen: "motionTour.home")

        for (label, screen) in [
            ("Ritam", "motionTour.ritam"), ("Nauka", "motionTour.nauka"),
            ("Zapisi", "motionTour.zapisi"), ("Početna", "motionTour.homeReturn"),
        ] {
            let tabButton = app.tabBars.buttons[label]
            XCTAssertTrue(tabButton.waitForExistence(timeout: 5))
            tabButton.tap()
            pauseForVideo()
            try auditTab(app, screen: screen)
        }

        tapAndPause(app.buttons["home.action.feed"])
        tapAndPause(app.buttons["Zabeleži sada"])
        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
        tapAndPause(app.buttons["Poništi"])

        app.tabBars.buttons["Ritam"].tap()
        tapAndPause(app.buttons["Juče"], required: false)
        app.tabBars.buttons["Zapisi"].tap()
        tapAndPause(app.buttons["San"], required: false)
        let summary = "MotionTour accessibility issues:\n" + recordedAuditFailures.joined(separator: "\n")
        XCTAssertTrue(recordedAuditFailures.isEmpty, summary)
    }

    private func tapAndPause(_ button: XCUIElement, required: Bool = true) {
        let exists = button.waitForExistence(timeout: 5)
        if required { XCTAssertTrue(exists) }
        guard exists else { return }
        button.tap()
        pauseForVideo()
    }

    private func auditTab(_ app: XCUIApplication, screen: String) throws {
        guard #available(iOS 17.0, *) else { return }
        try AccessibilityAuditSupport.audit(app, screen: screen, recordedFailures: &recordedAuditFailures)
    }

    private func pauseForVideo(seconds: TimeInterval = 1.0) {
        let timer = expectation(description: "MotionTour pause")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { timer.fulfill() }
        wait(for: [timer], timeout: seconds + 1.0)
    }
}
#endif
