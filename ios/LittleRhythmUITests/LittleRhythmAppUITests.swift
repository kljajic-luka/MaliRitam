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
        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))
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
        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        continueButton.tap()
        let finishButton = app.buttons["onboarding.finish"]
        XCTAssertTrue(finishButton.waitForExistence(timeout: 5))
        finishButton.tap()
        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Ovde je mirno dok ne stigne prvi zapis.").exists)
        XCTAssertTrue(app.buttons["home.action.feed"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["home.feedPadHint"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["home.feedPadHint.dismiss"].exists)
        XCTAssertFalse(elementContaining(in: app, text: "Dnevna nega").exists)
        XCTAssertFalse(elementContaining(in: app, text: "Vreme na stomaku").exists)
        XCTAssertTrue(app.buttons["home.action.diaper"].exists)
        XCTAssertTrue(app.buttons["home.action.sleep"].exists)
        waitForAnimationsToSettle(seconds: 0.7)
        try auditAccessibility(app, screen: "home")
    }

    private func verifyFeedUndoAndDiaperCapture(in app: XCUIApplication) throws {
        let feedAction = app.buttons["home.action.feed"]
        XCTAssertTrue(feedAction.exists)
        feedAction.press(forDuration: 0.8)  // Holding a pad opens its full sheet (ADR-042).

        let recordNowButton = app.buttons["feed.sheet.recordNow"]
        XCTAssertTrue(recordNowButton.waitForExistence(timeout: 3))
        let moreDetails = NSPredicate(format: "label BEGINSWITH %@", "Više detalja")
        XCTAssertTrue(app.descendants(matching: .any).matching(moreDetails).firstMatch.exists)
        try auditAccessibility(app, screen: "feedSheet")
        recordNowButton.tap()
        waitUntilAbsent(recordNowButton)

        XCTAssertTrue(elementContaining(in: app, text: "Hranjenje je sačuvano").waitForExistence(timeout: 5))
        let undoFeedButton = app.buttons["Poništi"]
        tapUndoPill(undoFeedButton)
        waitUntilAbsent(undoFeedButton)
        XCTAssertTrue(app.descendants(matching: .any)["home.emptyState"].firstMatch.waitForExistence(timeout: 5))

        let diaperAction = app.buttons["home.action.diaper"]
        XCTAssertTrue(diaperAction.exists)
        diaperAction.press(forDuration: 0.8)

        let dirtyButton = app.buttons["diaper.sheet.dirty"]
        XCTAssertTrue(dirtyButton.waitForExistence(timeout: 5))
        let seedyChip = app.buttons["Zrnasta"]
        XCTAssertTrue(seedyChip.waitForExistence(timeout: 5))
        seedyChip.tap()
        tapScrollingIfNeeded(dirtyButton, in: app)
        waitUntilAbsent(dirtyButton)

        XCTAssertTrue(elementContaining(in: app, text: "Prljava pelena").waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Pelena, prljava").waitForExistence(timeout: 5))
    }

    private func verifyLiveBreastfeedingAndSleepTimers(in app: XCUIApplication) {
        app.buttons["home.action.feed"].press(forDuration: 0.8)
        let startLeftButton = app.buttons["feed.timer.start.left"]
        XCTAssertTrue(startLeftButton.waitForExistence(timeout: 5))
        startLeftButton.tap()
        waitUntilAbsent(startLeftButton)

        let switchRightButton = app.buttons["home.timer.feed.side.right"]
        XCTAssertTrue(switchRightButton.waitForExistence(timeout: 5))
        waitUntilEnabled(switchRightButton)
        tapScrollingIfNeeded(switchRightButton, in: app)

        let saveNursingHomeButton = app.buttons["home.timer.feed.save"]
        XCTAssertTrue(saveNursingHomeButton.waitForExistence(timeout: 5))
        waitUntilEnabled(saveNursingHomeButton)
        tapScrollingIfNeeded(saveNursingHomeButton, in: app)

        XCTAssertTrue(elementContaining(in: app, text: "Hranjenje, manje od minuta").waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Dojenje").waitForExistence(timeout: 5))

        let sleepAction = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleepAction.waitForExistence(timeout: 5))
        sleepAction.press(forDuration: 0.8)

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
        XCTAssertTrue(app.buttons["home.theme.toggle"].waitForExistence(timeout: 5))

        openHeaderMenuItem("Za smenu", in: app)
        let handoffHint = elementContaining(in: app, text: "Ovo su samo zabeleženi unosi, ne ceo pregled dana.")
        XCTAssertTrue(handoffHint.waitForExistence(timeout: 5))
        XCTAssertFalse(elementContaining(in: app, text: "Vitamin D").exists)
        dismissSheetAndWait(in: app)

        openHeaderMenuItem("Za pregled", in: app)
        let checkupHint = elementContaining(in: app, text: "Prikaz sadrži samo ono što je zabeleženo.")
        XCTAssertTrue(checkupHint.waitForExistence(timeout: 5))
        dismissSheetAndWait(in: app)

        openHeaderMenuItem("Dnevna razglednica", in: app)
        XCTAssertTrue(app.buttons["postcard.action.shareImage"].waitForExistence(timeout: 5))
        app.buttons["Tekst"].tap()
        let postcardHint = elementContaining(in: app, text: "Pregled poruke za poslednja 24 sata")
        XCTAssertTrue(postcardHint.waitForExistence(timeout: 5))
        XCTAssertFalse(elementContaining(in: app, text: "Vitamin D").exists)
        dismissSheetAndWait(in: app)

        openHeaderMenuItem("Podešavanja", in: app)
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

    private func openHeaderMenuItem(_ label: String, in app: XCUIApplication) {
        let menuButton = app.buttons["home.header.menu"].firstMatch
        XCTAssertTrue(menuButton.waitForExistence(timeout: 5))
        let hittable = NSPredicate(format: "exists == true AND isHittable == true")
        expectation(for: hittable, evaluatedWith: menuButton)
        waitForExpectations(timeout: 5)
        menuButton.tap()

        let menuItem = app.buttons[label].firstMatch
        XCTAssertTrue(menuItem.waitForExistence(timeout: 5))
        menuItem.tap()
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
        let savedText = app.staticTexts["San, manje od minuta"]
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
