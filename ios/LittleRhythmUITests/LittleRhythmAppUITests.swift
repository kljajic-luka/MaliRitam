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

    func testOnboardingSkipLandsOnHome() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()
        XCTAssertTrue(app.staticTexts["onboarding.backupPrivacy"].waitForExistence(timeout: 12))
        let skipButton = app.buttons["onboarding.skip"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 5))
        skipButton.tap()
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.waitForExistence(timeout: 5))
    }

    private func verifyOnboardingAndEmptyHome(in app: XCUIApplication) throws {
        XCTAssertTrue(app.staticTexts["onboarding.headline"].waitForExistence(timeout: 12))
        XCTAssertTrue(app.staticTexts["onboarding.backupPrivacy"].exists)
        let startButton = app.buttons["onboarding.start"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["onboarding.skip"].exists)
        waitForAnimationsToSettle(seconds: 0.7)
        try auditAccessibility(app, screen: "onboarding.welcome")
        startButton.tap()
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Od hranjenja · —").exists)
        XCTAssertTrue(app.buttons["home.action.feed"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["home.action.diaper"].exists)
        XCTAssertTrue(app.buttons["home.action.sleep"].exists)
        XCTAssertTrue(app.staticTexts["Poslednji zapisi"].waitForExistence(timeout: 5))
        let emptyHint = "Dodirni dugme ispod kada poželiš da zabeležiš prvi unos."
        XCTAssertTrue(elementContaining(in: app, text: emptyHint).exists)
        waitForAnimationsToSettle(seconds: 0.7)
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

        XCTAssertTrue(elementContaining(in: app, text: "Hranjenje je sačuvano").waitForExistence(timeout: 5))
        let undoFeedButton = app.buttons["Poništi"]
        tapUndoPill(undoFeedButton)
        waitUntilAbsent(undoFeedButton)
        let emptyHintAfterUndo = "Dodirni dugme ispod kada poželiš da zabeležiš prvi unos."
        XCTAssertTrue(elementContaining(in: app, text: emptyHintAfterUndo).waitForExistence(timeout: 5))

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
        XCTAssertTrue(elementContaining(in: app, text: "Sačuvano").waitForExistence(timeout: 5))
    }

    private func verifyLiveBreastfeedingAndSleepTimers(in app: XCUIApplication) {
        tapScrollingIfNeeded(app.buttons["home.action.feed"], in: app)
        let timerSegment = app.buttons["Tajmer dojenja"]
        XCTAssertTrue(timerSegment.waitForExistence(timeout: 5))
        timerSegment.tap()

        let startLeftButton = elementContaining(in: app, text: "Leva strana")
        XCTAssertTrue(startLeftButton.waitForExistence(timeout: 5))
        startLeftButton.tap()

        let saveNursingSheetButton = app.buttons["feed.sheet.saveNursing"]
        XCTAssertTrue(saveNursingSheetButton.waitForExistence(timeout: 5))

        let switchRightButton = elementContaining(in: app, text: "Desna strana")
        XCTAssertTrue(switchRightButton.waitForExistence(timeout: 5))
        waitUntilEnabled(switchRightButton)
        switchRightButton.tap()
        waitUntilEnabled(switchRightButton)
        switchRightButton.tap()

        waitUntilEnabled(saveNursingSheetButton)
        saveNursingSheetButton.tap()
        waitUntilAbsent(saveNursingSheetButton)

        XCTAssertTrue(elementContaining(in: app, text: "Hranjenje je sačuvano").waitForExistence(timeout: 5))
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

        verifyCompactSleepTimerMenuAndStop(in: app)
    }

    private func verifyScienceAndRhythmTabs(in app: XCUIApplication) throws {
        let readScienceButton = app.buttons["Pročitaj u Nauka"]
        if readScienceButton.waitForExistence(timeout: 2) {
            tapScrollingIfNeeded(readScienceButton, in: app)
            tapNavigationBackButton(in: app)
        } else {
            app.buttons["primary.tab.science"].tap()
        }

        XCTAssertTrue(app.staticTexts["Da li je ovo normalno?"].waitForExistence(timeout: 5))
        let smileChip = elementContaining(in: app, text: "osmesi")
        if smileChip.exists {
            tapScrollingIfNeeded(smileChip, in: app)
            XCTAssertTrue(app.staticTexts["Deo aktivne faze sna"].waitForExistence(timeout: 5))
        }
        waitForAnimationsToSettle(seconds: 0.7)
        try auditAccessibility(app, screen: "nauka")

        let firstArticle = app.buttons["nauka.article.fenton"]
        if firstArticle.waitForExistence(timeout: 3) {
            tapScrollingIfNeeded(firstArticle, in: app)
            let reader = app.descendants(matching: .any)["nauka.reader.fenton"].firstMatch
            XCTAssertTrue(reader.waitForExistence(timeout: 5))
            waitForAnimationsToSettle(seconds: 0.7)
            try auditAccessibility(app, screen: "nauka.reader")
            tapNavigationBackButton(in: app)
        }

        let ritamTab = app.buttons["primary.tab.rhythm"]
        XCTAssertTrue(ritamTab.waitForExistence(timeout: 5))
        ritamTab.tap()
        XCTAssertTrue(app.staticTexts["24-časovni sat ritma"].waitForExistence(timeout: 5))
        waitForAnimationsToSettle(seconds: 0.7)
        try auditAccessibility(app, screen: "ritam")
    }

    private func verifyHistoryAndCarePrivacy(in app: XCUIApplication) throws {
        let zapisiTab = app.buttons["primary.tab.history"]
        XCTAssertTrue(zapisiTab.waitForExistence(timeout: 5))
        zapisiTab.tap()

        let rowMenu = app.buttons["zapisi.row.menu"].firstMatch
        XCTAssertTrue(rowMenu.waitForExistence(timeout: 5))
        waitForAnimationsToSettle(seconds: 0.7)
        try auditAccessibility(app, screen: "zapisi")
        rowMenu.tap()
        XCTAssertTrue(app.buttons["Izmeni"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Obriši"].firstMatch.exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.1)).tap()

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

        app.buttons["primary.tab.rhythm"].tap()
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

    private func waitUntilEnabled(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let predicate = NSPredicate(format: "exists == true AND isEnabled == true")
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

    private func tapNavigationBackButton(in app: XCUIApplication, timeout: TimeInterval = 3) {
        let backPredicate = NSPredicate(
            format: "identifier IN {'BackButton', 'Back'} OR label IN {'Back', 'Nazad', 'Nauka', 'Science'}"
        )
        let backButton = app.navigationBars.buttons.matching(backPredicate).firstMatch
        if backButton.waitForExistence(timeout: timeout) {
            backButton.tap()
        }
    }

    private func waitForAnimationsToSettle(seconds: TimeInterval = 0.7) {
        let settled = expectation(description: "UI animations settled")
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) {
            settled.fulfill()
        }
        wait(for: [settled], timeout: seconds + 1.0)
    }

    private func auditAccessibility(_ app: XCUIApplication, screen: String) throws {
        guard #available(iOS 17.0, *) else { return }
        try AccessibilityAuditSupport.audit(app, screen: screen, recordedFailures: &recordedAuditFailures)
    }
}

extension LittleRhythmAppUITests {
    fileprivate func verifyCompactSleepTimerMenuAndStop(in app: XCUIApplication) {
        XCTAssertTrue(
            app.descendants(matching: .any)["home.liveTimerSurface"].firstMatch.waitForExistence(timeout: 5)
        )
        let moreSleepButton = app.buttons["home.timer.sleep.more"]
        XCTAssertTrue(moreSleepButton.waitForExistence(timeout: 5))
        tapScrollingIfNeeded(moreSleepButton, in: app)
        XCTAssertTrue(app.buttons["home.timer.sleep.menu.adjustStart"].waitForExistence(timeout: 5))
        let discardSleepButton = app.buttons["home.timer.sleep.menu.discard"]
        XCTAssertTrue(discardSleepButton.exists)
        discardSleepButton.tap()
        let undoDiscardButton = app.buttons["Vrati"]
        XCTAssertTrue(undoDiscardButton.waitForExistence(timeout: 5))
        undoDiscardButton.tap()

        let stopSleepButton = app.buttons["home.timer.sleep.stop"]
        XCTAssertTrue(stopSleepButton.waitForExistence(timeout: 5))
        tapScrollingIfNeeded(stopSleepButton, in: app)
        let savedText = app.staticTexts["Sačuvano"]
        XCTAssertTrue(savedText.waitForExistence(timeout: 5))
        waitUntilAbsent(savedText, timeout: 6)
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

    /// The Undo pill springs in above the dock and XCUITest never reports it hittable; tap its centre directly.
    private func tapUndoPill(_ button: XCUIElement) {
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
#endif
