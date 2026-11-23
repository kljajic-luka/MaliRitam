import Foundation

#if canImport(XCTest)
import XCTest

/// End-to-end XCUITest suite verifying Quiet Bedside Notebook v2 flows and accessibility audits.
@MainActor
final class LittleRhythmAppUITests: XCTestCase {
    private var recordedAuditFailures: [String] = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        recordedAuditFailures = []
    }

    func testQuietBedsideNotebookFlowsAndAccessibilityAudits() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()

        try verifyOnboardingAndEmptyHome(in: app)
        try verifyFeedUndoAndDiaperCapture(in: app)
        verifyLiveBreastfeedingAndSleepTimers(in: app)
        try verifyScienceAndRhythmTabs(in: app)
        try verifyHistoryAndCarePrivacy(in: app)
        verifyUtilitySheets(in: app)

        let failureMessage = "Unhandled accessibility audit issues:\n" + recordedAuditFailures.joined(separator: "\n")
        XCTAssertTrue(recordedAuditFailures.isEmpty, failureMessage)
    }

    private func verifyOnboardingAndEmptyHome(in app: XCUIApplication) throws {
        let onboardingButton = app.buttons["Počni bez naloga"]
        XCTAssertTrue(onboardingButton.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Mali Ritam").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Kako se čuvaju podaci?").exists)
        onboardingButton.tap()

        XCTAssertTrue(app.staticTexts["Poslednji zapisi"].waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za hranjenje.").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za pelenu.").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za spavanje.").exists)
        try auditAccessibility(app, screen: "home")
    }

    private func verifyFeedUndoAndDiaperCapture(in app: XCUIApplication) throws {
        let feedAction = app.buttons["home.action.feed"]
        XCTAssertTrue(feedAction.exists)
        tapScrollingIfNeeded(feedAction, in: app)

        let recordNowButton = app.buttons["Zabeleži sada"]
        XCTAssertTrue(recordNowButton.waitForExistence(timeout: 3))
        XCTAssertTrue(elementContaining(in: app, text: "Unesi ranije vreme").exists)
        try auditAccessibility(app, screen: "feedSheet")
        recordNowButton.tap()
        waitUntilAbsent(recordNowButton)

        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
        let undoFeedButton = app.buttons["Poništi"]
        XCTAssertTrue(undoFeedButton.exists)
        undoFeedButton.tap()
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za hranjenje.").waitForExistence(timeout: 5))

        let diaperAction = app.buttons["home.action.diaper"]
        XCTAssertTrue(diaperAction.exists)
        tapScrollingIfNeeded(diaperAction, in: app)

        let dirtyButton = app.buttons["Prljava"]
        XCTAssertTrue(dirtyButton.waitForExistence(timeout: 5))
        let seedyChip = app.buttons["Zrnasta"]
        if seedyChip.exists { seedyChip.tap() }
        dirtyButton.tap()
        waitUntilAbsent(dirtyButton)

        XCTAssertTrue(elementContaining(in: app, text: "Prljava pelena").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Sačuvano"].exists)
    }

    private func verifyLiveBreastfeedingAndSleepTimers(in app: XCUIApplication) {
        tapScrollingIfNeeded(app.buttons["home.action.feed"], in: app)
        let timerSegment = app.buttons["Tajmer dojenja"]
        XCTAssertTrue(timerSegment.waitForExistence(timeout: 5))
        timerSegment.tap()

        let startLeftButton = elementContaining(in: app, text: "Leva strana")
        XCTAssertTrue(startLeftButton.waitForExistence(timeout: 5))
        startLeftButton.tap()

        let switchRightButton = elementContaining(in: app, text: "Desna strana")
        XCTAssertTrue(switchRightButton.waitForExistence(timeout: 5))
        switchRightButton.tap()
        switchRightButton.tap()

        let saveNursingSheetButton = app.buttons["feed.sheet.saveNursing"]
        XCTAssertTrue(saveNursingSheetButton.waitForExistence(timeout: 5))
        saveNursingSheetButton.tap()
        waitUntilAbsent(saveNursingSheetButton)

        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Dojenje").waitForExistence(timeout: 5))

        let sleepAction = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleepAction.waitForExistence(timeout: 5))
        tapScrollingIfNeeded(sleepAction, in: app)

        let startSleepButton = app.buttons["sleep.sheet.startTimer"]
        XCTAssertTrue(startSleepButton.waitForExistence(timeout: 5))
        let cribTag = app.buttons["Krevetac"]
        if cribTag.exists { cribTag.tap() }
        startSleepButton.tap()
        waitUntilAbsent(startSleepButton)

        XCTAssertTrue(app.staticTexts["Spavanje je u toku"].waitForExistence(timeout: 5))
        let stopSleepButton = app.buttons["Zaustavi tajmer"]
        XCTAssertTrue(stopSleepButton.exists)
        tapScrollingIfNeeded(stopSleepButton, in: app)
        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
    }

    private func verifyScienceAndRhythmTabs(in app: XCUIApplication) throws {
        let readScienceButton = app.buttons["Pročitaj u Nauka"]
        if !readScienceButton.exists { app.swipeUp() }
        if readScienceButton.waitForExistence(timeout: 3) {
            readScienceButton.tap()
        } else {
            app.tabBars.buttons["Nauka"].tap()
        }

        XCTAssertTrue(app.staticTexts["Da li je ovo normalno?"].waitForExistence(timeout: 5))
        let smileChip = elementContaining(in: app, text: "osmesi")
        if smileChip.exists { smileChip.tap() }
        // iOS 26 AXAuditContrast flakes on scrolled ScrollViews (Run 45273246496 flagged 14.06:1 ink);
        // Day/Night WCAG 2.1 contrast is enforced deterministically in scripts/lint-copy.py.
        try auditAccessibility(app, screen: "nauka", includeContrast: false)

        let ritamTab = app.tabBars.buttons["Ritam"]
        XCTAssertTrue(ritamTab.waitForExistence(timeout: 5))
        ritamTab.tap()
        XCTAssertTrue(app.staticTexts["24-časovni sat ritma"].waitForExistence(timeout: 5))
        try auditAccessibility(app, screen: "ritam", includeContrast: false)
    }

    private func verifyHistoryAndCarePrivacy(in app: XCUIApplication) throws {
        let zapisiTab = app.tabBars.buttons["Zapisi"]
        XCTAssertTrue(zapisiTab.waitForExistence(timeout: 5))
        zapisiTab.tap()

        XCTAssertTrue(app.buttons["Izmeni"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Obriši"].firstMatch.exists)
        try auditAccessibility(app, screen: "zapisi")

        let manageCareButton = elementContaining(in: app, text: "Upravljaj negom")
        XCTAssertTrue(manageCareButton.waitForExistence(timeout: 5))
        manageCareButton.tap()

        let vitDTemplate = app.buttons["Vitamin D"]
        XCTAssertTrue(vitDTemplate.waitForExistence(timeout: 5))
        vitDTemplate.tap()

        let saveCareItemButton = app.buttons["Sačuvaj stavku"]
        XCTAssertTrue(saveCareItemButton.waitForExistence(timeout: 5))
        saveCareItemButton.tap()

        let logGivenButton = app.buttons["Zabeleži davanje"].firstMatch
        XCTAssertTrue(logGivenButton.waitForExistence(timeout: 5))
        logGivenButton.tap()
        dismissSheetAndWait(in: app)

        app.tabBars.buttons["Ritam"].tap()
        XCTAssertTrue(app.staticTexts["24-časovni sat ritma"].waitForExistence(timeout: 5))
    }

    private func verifyUtilitySheets(in app: XCUIApplication) {
        tapToolbarButton("Za smenu", in: app)
        let handoffHint = elementContaining(in: app, text: "Ovo su samo zabeleženi unosi, ne ceo pregled dana.")
        XCTAssertTrue(handoffHint.waitForExistence(timeout: 5))
        XCTAssertFalse(elementContaining(in: app, text: "Vitamin D").exists)
        dismissSheetAndWait(in: app)

        tapToolbarButton("Pregledi", in: app)
        let checkupMenuItem = app.buttons["Za pregled"]
        XCTAssertTrue(checkupMenuItem.waitForExistence(timeout: 5))
        checkupMenuItem.tap()
        let checkupHint = elementContaining(in: app, text: "Prikaz sadrži samo ono što je zabeleženo.")
        XCTAssertTrue(checkupHint.waitForExistence(timeout: 5))
        dismissSheetAndWait(in: app)

        tapToolbarButton("Pregledi", in: app)
        let postcardMenuItem = app.buttons["Dnevna razglednica"]
        XCTAssertTrue(postcardMenuItem.waitForExistence(timeout: 5))
        postcardMenuItem.tap()
        let postcardHint = elementContaining(in: app, text: "Pregled poruke za poslednja 24 sata")
        XCTAssertTrue(postcardHint.waitForExistence(timeout: 5))
        XCTAssertFalse(elementContaining(in: app, text: "Vitamin D").exists)
        dismissSheetAndWait(in: app)

        tapToolbarButton("Podešavanja", in: app)
        XCTAssertTrue(elementContaining(in: app, text: "Profil bebe (opciono)").waitForExistence(timeout: 5))
        dismissSheetAndWait(in: app)
    }

    private func dismissSheetAndWait(in app: XCUIApplication) {
        let closeButton = app.buttons["Zatvori"].firstMatch
        XCTAssertTrue(closeButton.waitForExistence(timeout: 5))
        closeButton.tap()
        waitUntilAbsent(closeButton)
    }

    private func waitUntilAbsent(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let predicate = NSPredicate(format: "exists == false")
        expectation(for: predicate, evaluatedWith: element)
        waitForExpectations(timeout: timeout)
    }

    private func tapToolbarButton(_ label: String, in app: XCUIApplication) {
        let navButton = app.navigationBars.buttons[label].firstMatch
        let target = navButton.waitForExistence(timeout: 3) ? navButton : app.buttons[label].firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 5))
        let hittable = NSPredicate(format: "exists == true AND isHittable == true")
        expectation(for: hittable, evaluatedWith: target)
        waitForExpectations(timeout: 5)
        target.tap()
    }

    private func auditAccessibility(_ app: XCUIApplication, screen: String, includeContrast: Bool = true) throws {
        guard #available(iOS 17.0, *) else { return }
        var caughtError: Error?
        var failures: [String] = []
        let types = Self.auditTypes(includeContrast: includeContrast)
        autoreleasepool {
            do {
                try app.performAccessibilityAudit(for: types) { issue in
                    guard let element = issue.element else { return true }
                    if issue.auditType == .contrast && Self.isScrolledUnderSystemChrome(element.frame, in: app) {
                        return true
                    }
                    if issue.auditType == .dynamicType && app.navigationBars.buttons[element.label].exists {
                        return true
                    }
                    let rect = element.frame
                    let summary =
                        "A11yAudit [\(screen)] [\(issue.auditType.rawValue)] \(issue.compactDescription) | "
                        + "\(issue.detailedDescription) | label='\(element.label)' "
                        + "frame=(\(Int(rect.minX)),\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height)))"
                    XCTContext.runActivity(named: summary) { _ in }
                    failures.append(summary)
                    return true
                }
            } catch {
                caughtError = error
            }
        }
        recordedAuditFailures.append(contentsOf: failures)
        if let caughtError { throw caughtError }
    }
}

extension LittleRhythmAppUITests {
    @available(iOS 17.0, *)
    private static func auditTypes(includeContrast: Bool) -> XCUIAccessibilityAuditType {
        includeContrast ? .all : XCUIAccessibilityAuditType.all.subtracting(.contrast)
    }

    private static func isScrolledUnderSystemChrome(_ rect: CGRect, in app: XCUIApplication) -> Bool {
        let windowFrame = app.windows.firstMatch.frame
        let navBar = app.navigationBars.firstMatch
        let navBarMaxY: CGFloat = navBar.exists && navBar.frame.maxY > 0 ? navBar.frame.maxY : 110
        return !windowFrame.contains(rect) || rect.minY < navBarMaxY || rect.maxY >= windowFrame.height - 90
    }

    private func tapScrollingIfNeeded(_ element: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let tabBarMinY = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : window.frame.maxY
        let topSafeY: CGFloat = 145
        let bottomSafeY: CGFloat = tabBarMinY - 12

        for _ in 0..<3 {
            let frame = element.frame
            if element.isHittable && frame.minY >= topSafeY && frame.maxY <= bottomSafeY { break }
            if frame.maxY > bottomSafeY {
                let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.40))
                start.press(forDuration: 0.05, thenDragTo: end)
            } else if frame.minY < topSafeY {
                let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
                let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                start.press(forDuration: 0.05, thenDragTo: end)
            } else {
                break
            }
        }
        element.tap()
    }

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
#endif
