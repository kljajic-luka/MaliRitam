#if canImport(XCTest)
import XCTest

@MainActor
final class R9AccessibilityUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testWelcomeProfileAndHomeDay() throws {
        let app = launch("onboarding-light")
        XCTAssertTrue(app.staticTexts["onboarding.backupPrivacy"].label.contains("rezervnoj kopiji"))
        let start = app.buttons["onboarding.start"]
        let skip = app.buttons["onboarding.skip"]
        XCTAssertTrue(start.isHittable)
        XCTAssertTrue(skip.isHittable)
        XCTAssertGreaterThanOrEqual(start.frame.height, 58)
        var auditFailures: [String] = []
        try audit(app, screen: "r9.welcome.sr.day", recordedFailures: &auditFailures)
        capture(app, named: "R9 welcome · sr-Latn · Day")
        start.tap()

        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        let name = app.textFields["onboarding.nickname"]
        scrollTo(name, in: app, maxY: continueButton.frame.minY - 8)
        XCTAssertTrue(app.switches["onboarding.birthDateToggle"].exists)
        let dateToggle = app.switches["onboarding.birthDateToggle"]
        scrollTo(dateToggle, in: app, maxY: continueButton.frame.minY - 8)
        let toggleControl = dateToggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        toggleControl.tap()
        let date = app.descendants(matching: .any)["onboarding.birthDate"].firstMatch
        if !date.waitForExistence(timeout: 2) {
            dateToggle.tap()
        }
        XCTAssertTrue(
            date.waitForExistence(timeout: 5),
            "The optional date should open after enabling it. toggle=\(dateToggle.frame) continue=\(continueButton.frame)"
        )
        if (dateToggle.value as? String) == "1" {
            toggleControl.tap()
        } else {
            dateToggle.tap()
        }

        scrollTo(name, in: app, maxY: continueButton.frame.minY - 8)
        name.tap()
        name.typeText("Sunce")
        let doneButton = app.buttons["Gotovo"]
        if doneButton.exists && doneButton.isHittable {
            doneButton.tap()
        }
        continueButton.tap()

        let finishButton = app.buttons["onboarding.finish"]
        XCTAssertTrue(finishButton.waitForExistence(timeout: 5))
        finishButton.tap()
        XCTAssertTrue(app.staticTexts["Sunce"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.waitForExistence(timeout: 2))
        XCTAssertTrue(auditFailures.isEmpty, auditFailures.joined(separator: "\n"))
    }

    func testAX5SerbianDay() throws {
        try verifyAX5(scenario: "onboarding-light", english: false)
    }

    func testAX5EnglishNight() throws {
        try verifyAX5(scenario: "onboarding-dark", english: true)
    }

    private func verifyAX5(scenario: String, english: Bool) throws {
        var auditFailures: [String] = []
        var layoutFailures: [String] = []
        let language = english ? "en.night" : "sr.day"
        let app = launch(scenario)
        if english {
            app.buttons["onboarding.language"].tap()
            XCTAssertTrue(app.staticTexts["A quiet space for your baby's rhythm."].waitForExistence(timeout: 5))
        }
        XCTAssertGreaterThan(app.staticTexts["onboarding.headline"].frame.height, 100)
        let backupPrivacy = app.staticTexts["onboarding.backupPrivacy"]
        XCTAssertTrue(backupPrivacy.exists)
        XCTAssertTrue(backupPrivacy.label.contains(english ? "device backup" : "rezervnoj kopiji"))
        capture(app, named: "R9 welcome · AX5 · \(language)")
        try audit(
            app, screen: "r9.welcome.ax5.\(language)", recordedFailures: &auditFailures
        )
        let skip = app.buttons["onboarding.skip"]
        if !skip.isHittable { scrollTo(skip, in: app) }
        skip.tap()

        let feedPad = app.buttons["home.action.feed"]
        XCTAssertTrue(feedPad.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["home.feedPadHint.dismiss"].exists)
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
        try audit(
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
        verifyFirstLog(in: app)
        app.terminate()
        let failures = layoutFailures + auditFailures
        XCTAssertTrue(failures.isEmpty, failures.joined(separator: "\n"))
    }

    private func verifyFirstLog(in app: XCUIApplication) {
        app.buttons["primary.tab.home"].tap()
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 5))
        feed.press(forDuration: 0.8)  // Holding a pad opens its full sheet (ADR-042).
        let nursing = app.buttons["feed.sheet.recordNow"]
        XCTAssertTrue(nursing.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["feed.sheet.quickBottle"].exists)
        scrollTo(nursing, in: app)
        XCTAssertGreaterThanOrEqual(nursing.frame.height, 44)
        nursing.tap()
        let history = app.buttons["primary.tab.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 5))
        history.tap()
        let rows = app.buttons.matching(identifier: "zapisi.row.menu")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 1)
    }

    private func verifyReader(
        in app: XCUIApplication, language: String, auditFailures: inout [String]
    ) throws {
        let article = app.buttons["nauka.article.fenton"]
        XCTAssertTrue(article.waitForExistence(timeout: 5))
        verifySharedHeaderTargets(in: app)
        try audit(
            app, screen: "r9.nauka.ax5.\(language)", recordedFailures: &auditFailures
        )
        scrollTo(article, in: app)
        article.tap()
        let reader = app.descendants(matching: .any)["nauka.reader.fenton"].firstMatch
        XCTAssertTrue(reader.waitForExistence(timeout: 5))
        try audit(
            app, screen: "r9.reader.ax5.\(language)", recordedFailures: &auditFailures
        )
        capture(app, named: "R9 reader · AX5 · \(language)")
    }

    private func verifyRitam(
        in app: XCUIApplication, language: String, auditFailures: inout [String]
    ) throws {
        app.buttons["primary.tab.rhythm"].tap()
        let today = app.buttons["ritam.day.0"]
        XCTAssertTrue(today.waitForExistence(timeout: 5))
        verifySharedHeaderTargets(in: app)
        try audit(
            app, screen: "r9.ritam.ax5.\(language)", recordedFailures: &auditFailures
        )
        scrollTo(today, in: app)
        XCTAssertGreaterThanOrEqual(today.frame.height, 44)
        capture(app, named: "R9 Ritam · AX5 · \(language)")
    }

    private func verifySharedHeaderTargets(in app: XCUIApplication) {
        let themeToggle = app.buttons["home.theme.toggle"]
        let headerMenu = app.buttons["home.header.menu"]
        XCTAssertTrue(themeToggle.waitForExistence(timeout: 5))
        XCTAssertTrue(headerMenu.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(themeToggle.frame.width, 44)
        XCTAssertGreaterThanOrEqual(themeToggle.frame.height, 44)
        XCTAssertGreaterThanOrEqual(headerMenu.frame.width, 44)
        XCTAssertGreaterThanOrEqual(headerMenu.frame.height, 44)
    }
}

extension R9AccessibilityUITests {
    private func launch(_ scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario,
            "-UITestClockISO", "2026-11-30T10:00:00Z", "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        return app
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication, maxY: CGFloat? = nil) {
        let scroll = app.scrollViews.firstMatch
        var previousMinY = element.exists ? element.frame.minY : CGFloat.nan
        var stalledCount = 0
        var didScroll = false
        for _ in 0..<24 {
            let clearOfDock = maxY.map { element.frame.maxY <= $0 } ?? true
            if element.isHittable && clearOfDock {
                if didScroll { settle(seconds: 0.7) }
                return
            }
            didScroll = true
            let scrollDown = element.exists && element.frame.minY < scroll.frame.minY + 40
            if scrollDown {
                scroll.swipeDown(velocity: .default)
            } else {
                switch stalledCount % 3 {
                case 0:
                    scroll.swipeUp(velocity: .default)
                case 1:
                    let centerButton = app.buttons["ritam.clock.centerSummary"]
                    let start =
                        centerButton.exists && centerButton.isHittable
                        ? centerButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                        : scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.35))
                    let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
                    start.press(forDuration: 0.01, thenDragTo: end)
                default:
                    let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.85))
                    let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.25))
                    start.press(forDuration: 0.01, thenDragTo: end)
                }
            }
            let currentMinY = element.exists ? element.frame.minY : CGFloat.nan
            if !previousMinY.isNaN && !currentMinY.isNaN && abs(currentMinY - previousMinY) < 1 {
                stalledCount += 1
                if maxY != nil && element.isHittable && stalledCount >= 3 {
                    settle(seconds: 0.7)
                    return
                }
            } else {
                stalledCount = 0
            }
            previousMinY = currentMinY
        }
        XCTAssertTrue(element.isHittable, element.debugDescription)
    }

    private func audit(_ app: XCUIApplication, screen: String, recordedFailures: inout [String]) throws {
        settle(seconds: 0.8)
        var findings: [String] = []
        do {
            try AccessibilityAuditSupport.audit(app, screen: screen, recordedFailures: &findings)
        } catch let error as NSError
            where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56
        {
            XCTContext.runActivity(named: "Retry timed-out accessibility audit for \(screen)") { _ in }
            findings.removeAll()
            settle(seconds: 0.8)
            try AccessibilityAuditSupport.audit(app, screen: screen, recordedFailures: &findings)
        }
        recordedFailures.append(contentsOf: findings)
    }

    private func settle(seconds: TimeInterval) {
        let settled = expectation(description: "Scroll and animations settle")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { settled.fulfill() }
        wait(for: [settled], timeout: seconds + 1.5)
    }

    private func capture(_ app: XCUIApplication, named name: String) {
        settle(seconds: 1.2)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
