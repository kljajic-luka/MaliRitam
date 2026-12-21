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
        let danasBlock = app.descendants(matching: .any)["home.danas"].firstMatch
        XCTAssertTrue(danasBlock.waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["Poslednji zapisi"].waitForExistence(timeout: 5))
        pauseForVideo()
        try auditTab(app, screen: "motionTour.home")

        // Exercise Calm Premium Home quick-capture press, save celebrate morph, and ledger appear/undo
        exerciseHomeFeedAndNursing(app, danasBlock: danasBlock)

        for (label, screen, landmarkIdentifier) in [
            ("rhythm", "motionTour.ritam", "ritam.day.0"),
            ("science", "motionTour.nauka", "nauka.article.fenton"),
            ("history", "motionTour.zapisi", "zapisi.filter.all"),
            ("home", "motionTour.homeReturn", "home.danas"),
        ] {
            let tabButton = app.buttons["primary.tab.\(label)"]
            XCTAssertTrue(tabButton.waitForExistence(timeout: 5))
            tabButton.tap()
            let landmark = app.descendants(matching: .any)[landmarkIdentifier].firstMatch
            XCTAssertTrue(landmark.waitForExistence(timeout: 5))
            pauseForVideo()
            try auditTab(app, screen: screen)
        }

        // Exercise Ritam hero clock draw-in, custom sliding day strip, and center-summary segments sheet
        app.buttons["primary.tab.rhythm"].tap()
        pauseForVideo()
        tapAndPause(app.buttons["ritam.day.1"])
        tapAndPause(app.buttons["ritam.day.0"])
        let centerSummary = app.buttons["ritam.clock.centerSummary"]
        XCTAssertTrue(centerSummary.waitForExistence(timeout: 5))
        tapAndPause(centerSummary)
        let sheet = app.descendants(matching: .any)["ritam.segments.sheet"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        try auditTab(app, screen: "motionTour.ritamSegments")
        tapAndPause(app.buttons["Zatvori"].firstMatch)
        app.buttons["primary.tab.history"].tap()
        pauseForVideo()
        XCTAssertTrue(app.buttons["zapisi.row.menu"].firstMatch.waitForExistence(timeout: 5))
        tapAndPause(app.buttons["zapisi.filter.sleep"])
        tapAndPause(app.buttons["zapisi.filter.all"])
        let summary = "MotionTour accessibility issues:\n" + recordedAuditFailures.joined(separator: "\n")
        XCTAssertTrue(recordedAuditFailures.isEmpty, summary)
    }

    private func exerciseHomeFeedAndNursing(_ app: XCUIApplication, danasBlock: XCUIElement) {
        holdAndPause(app.buttons["home.action.feed"])
        let recordNow = app.buttons["feed.sheet.recordNow"]
        XCTAssertTrue(recordNow.waitForExistence(timeout: 5))
        recordNow.tap()
        XCTAssertTrue(app.staticTexts["Hranjenje je sačuvano"].waitForExistence(timeout: 5))
        XCTAssertTrue(danasBlock.exists)
        tapUndoPill(app.buttons["Poništi"])
        pauseForVideo()

        holdAndPause(app.buttons["home.action.feed"])
        tapAndPause(app.buttons["feed.timer.start.left"])
        tapAndPause(app.buttons["home.timer.feed.side.right"])
        tapAndPause(app.buttons["home.timer.feed.save"])
        XCTAssertTrue(app.staticTexts["Hranjenje, manje od minuta"].waitForExistence(timeout: 5))
        tapUndoPill(app.buttons["Poništi"])
        pauseForVideo()
    }

    func testOnboardingAndEmptyStateMascotMotionTour() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", "onboarding-light"]
        app.launch()
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        pauseForVideo(seconds: 1.4)
        try auditTab(app, screen: "motionTour.onboarding.welcome")
        tapAndPause(app.buttons["onboarding.skip"])
        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))
        tapAndPause(app.buttons["primary.tab.rhythm"])
        try auditTab(app, screen: "motionTour.empty.ritam")
        tapAndPause(app.buttons["primary.tab.history"])
        try auditTab(app, screen: "motionTour.empty.zapisi")
        let summary = "Mascot MotionTour accessibility issues:\n" + recordedAuditFailures.joined(separator: "\n")
        XCTAssertTrue(recordedAuditFailures.isEmpty, summary)
    }

    func testReduceMotionCalmFallback() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData",
            "-UITestSeedScenario", "onboarding-light",
            "-UIAccessibilityReduceMotionEnabled", "1",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        pauseForVideo(seconds: 0.8)
        try auditTab(app, screen: "motionTour.reduceMotion.onboarding")
        tapAndPause(app.buttons["onboarding.skip"])
        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))
        try auditTab(app, screen: "motionTour.reduceMotion.home")
        let summary = "ReduceMotion tour accessibility issues:\n" + recordedAuditFailures.joined(separator: "\n")
        XCTAssertTrue(recordedAuditFailures.isEmpty, summary)
    }

    func testWowSignatureBelgradeNightTour() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData",
            "-UITestClockISO", "2026-11-27T02:17:00Z",
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        pauseForVideo(seconds: 1.2)
        try auditTab(app, screen: "wow.belgrade0317.welcome")

        tapAndPause(app.buttons["onboarding.skip"])
        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))

        holdAndPause(app.buttons["home.action.feed"])
        tapAndPause(app.buttons["feed.sheet.recordNow"])
        pauseForVideo(seconds: 1.6)
        waitUntilAbsent(app.staticTexts["Hranjenje je sačuvano"], timeout: 5)
        try auditTab(app, screen: "wow.firstLogSettle")

        tapAndPause(app.buttons["primary.tab.rhythm"])
        pauseForVideo(seconds: 1.0)
        try auditTab(app, screen: "wow.ritamSolarRim")

        tapAndPause(app.buttons["ritam.share"])
        XCTAssertTrue(app.buttons["postcard.theme.toggle"].waitForExistence(timeout: 5))
        tapAndPause(app.buttons["Stiker"])
        pauseForVideo(seconds: 0.8)
        try auditTab(app, screen: "wow.stickerNight")

        let countsSwitch = app.switches["postcard.toggle.counts"]
        if countsSwitch.waitForExistence(timeout: 5) {
            countsSwitch.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            pauseForVideo()
        }
        tapAndPause(app.buttons["postcard.theme.toggle"])
        pauseForVideo(seconds: 0.8)
        let postcardSeg = app.buttons["Razglednica"]
        if postcardSeg.exists { tapAndPause(postcardSeg) }
        try auditTab(app, screen: "wow.postcardPaper")

        tapAndPause(app.buttons["Zatvori"].firstMatch)
        let summary = "WOW Belgrade Night Tour accessibility issues:\n" + recordedAuditFailures.joined(separator: "\n")
        XCTAssertTrue(recordedAuditFailures.isEmpty, summary)
    }

    private func waitUntilAbsent(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let predicate = NSPredicate(format: "exists == false")
        expectation(for: predicate, evaluatedWith: element)
        waitForExpectations(timeout: timeout)
    }

    /// The Undo pill springs in above the dock and XCUITest never reports it hittable; tap its centre directly.
    private func tapUndoPill(_ button: XCUIElement) {
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Holding a pad opens its full sheet (`ADR-042`); a tap now logs in place or opens the tray.
    private func holdAndPause(_ button: XCUIElement) {
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.press(forDuration: 0.8)
        pauseForVideo()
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

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
#endif
