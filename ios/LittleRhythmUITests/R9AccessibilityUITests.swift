#if canImport(XCTest)
import XCTest

@MainActor
final class R9AccessibilityUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testWelcomeProfileAndHomeDay() throws {
        let app = launch("onboarding-light")
        let start = app.buttons["onboarding.start"]
        let skip = app.buttons["onboarding.skip"]
        XCTAssertTrue(start.isHittable)
        XCTAssertTrue(skip.isHittable)
        XCTAssertGreaterThanOrEqual(start.frame.height, 58)

        let name = app.textFields["onboarding.nickname"]
        scrollTo(name, in: app)
        XCTAssertTrue(app.switches["onboarding.birthDateToggle"].exists)
        let dateToggle = app.switches["onboarding.birthDateToggle"]
        scrollTo(dateToggle, in: app)
        dateToggle.tap()
        XCTAssertTrue(app.descendants(matching: .any)["onboarding.birthDate"].firstMatch.exists)
        dateToggle.tap()
        var auditFailures: [String] = []
        try AccessibilityAuditSupport.audit(app, screen: "r9.welcome.sr.day", recordedFailures: &auditFailures)
        capture(app, named: "R9 welcome · sr-Latn · Day")

        scrollTo(name, in: app)
        name.tap()
        name.typeText("Sunce")
        start.tap()
        XCTAssertTrue(app.staticTexts["Sunce"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.exists)
        XCTAssertTrue(auditFailures.isEmpty, auditFailures.joined(separator: "\n"))
    }

    func testAX5WelcomeHomeAndReaderInBothLanguages() throws {
        var auditFailures: [String] = []
        var layoutFailures: [String] = []
        for (english, scenario) in [(false, "onboarding-light"), (true, "onboarding-dark")] {
            let language = english ? "en.night" : "sr.day"
            let app = launch(scenario, largeType: true)
            if english {
                app.buttons["onboarding.language"].tap()
                app.buttons["English"].tap()
                XCTAssertTrue(app.staticTexts["A quiet home for your baby's rhythm."].waitForExistence(timeout: 5))
            }
            XCTAssertGreaterThan(app.staticTexts["onboarding.headline"].frame.height, 100)
            capture(app, named: "R9 welcome · AX5 · \(language)")
            let skip = app.buttons["onboarding.skip"]
            scrollTo(skip, in: app)
            try AccessibilityAuditSupport.audit(
                app, screen: "r9.welcome.ax5.\(language)", recordedFailures: &auditFailures
            )
            skip.tap()

            let feedPad = app.buttons["home.action.feed"]
            XCTAssertTrue(feedPad.waitForExistence(timeout: 8))
            let diaperPad = app.buttons["home.action.diaper"]
            let sleepPad = app.buttons["home.action.sleep"]
            capture(app, named: "R9 Home · AX5 · \(language)")
            for pad in [feedPad, diaperPad, sleepPad] {
                if !pad.isHittable || pad.frame.height < 64 {
                    layoutFailures.append("\(language): \(pad.identifier) \(pad.frame)")
                }
            }
            XCTAssertLessThan(feedPad.frame.maxY, diaperPad.frame.minY)
            XCTAssertLessThan(diaperPad.frame.maxY, sleepPad.frame.minY)
            try AccessibilityAuditSupport.audit(
                app, screen: "r9.home.ax5.\(language)", recordedFailures: &auditFailures
            )

            let science = app.buttons["primary.tab.science"]
            XCTAssertTrue(science.isHittable, "Science tab: \(science.frame)")
            XCTAssertTrue(app.buttons["primary.tab.history"].isHittable)
            let homeTab = app.buttons["primary.tab.home"]
            if sleepPad.frame.maxY > homeTab.frame.minY {
                layoutFailures.append("\(language): sleep pad \(sleepPad.frame) overlaps tab bar at \(homeTab.frame)")
            }
            science.tap()
            try verifyReader(in: app, language: language, auditFailures: &auditFailures)
            try verifyRitam(in: app, language: language, auditFailures: &auditFailures)
            app.terminate()
        }
        let failures = layoutFailures + auditFailures
        XCTAssertTrue(failures.isEmpty, failures.joined(separator: "\n"))
    }

    private func verifyReader(
        in app: XCUIApplication, language: String, auditFailures: inout [String]
    ) throws {
        let article = app.buttons["nauka.article.fenton"]
        scrollTo(article, in: app)
        try AccessibilityAuditSupport.audit(
            app, screen: "r9.nauka.ax5.\(language)", recordedFailures: &auditFailures
        )
        article.tap()
        let reader = app.descendants(matching: .any)["nauka.reader.fenton"].firstMatch
        XCTAssertTrue(reader.waitForExistence(timeout: 5))
        try AccessibilityAuditSupport.audit(
            app, screen: "r9.reader.ax5.\(language)", recordedFailures: &auditFailures
        )
        capture(app, named: "R9 reader · AX5 · \(language)")
    }

    private func verifyRitam(
        in app: XCUIApplication, language: String, auditFailures: inout [String]
    ) throws {
        app.buttons["primary.tab.rhythm"].tap()
        let today = app.buttons["ritam.day.0"]
        scrollTo(today, in: app)
        XCTAssertGreaterThanOrEqual(today.frame.height, 44)
        try AccessibilityAuditSupport.audit(
            app, screen: "r9.ritam.ax5.\(language)", recordedFailures: &auditFailures
        )
        capture(app, named: "R9 Ritam · AX5 · \(language)")
    }

    private func launch(_ scenario: String, largeType: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario,
            "-UITestClockISO", "2026-11-30T10:00:00Z", "-UITestTimeZone", "Europe/Belgrade",
        ]
        if largeType {
            app.launchArguments += [
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge",
                "-UIAccessibilityReduceMotionEnabled", "1",
            ]
        }
        app.launch()
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        return app
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<24 {
            if element.isHittable { return }
            scroll.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.isHittable, element.debugDescription)
    }

    private func capture(_ app: XCUIApplication, named name: String) {
        let settle = expectation(description: "Animations settle before the screenshot")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { settle.fulfill() }
        wait(for: [settle], timeout: 2.5)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
