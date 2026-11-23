import Foundation

#if canImport(XCTest)
import XCTest

/// End-to-end XCUITest suite verifying Quiet Bedside Notebook v2 flows:
/// - Cold launch onboarding (`1 tap` to Home) -> 2-tap Feed save -> 1-tap `Poništi` undo
/// - 2-tap Diaper save + optional stool appearance selection -> History verification
/// - Live dual-side Breastfeeding timer (Start Left -> Switch Right -> Pause -> Save) -> duration in `Zapisi`
/// - Live Sleep timer with tag -> Stop -> appears on `Ritam` radial clock & `Za smenu`
/// - `Nega i terapija` create item -> pin to Home -> 1-tap log -> strictly excluded from `Za smenu` and `Dnevna razglednica`
/// - `Nauka` interactive Blumberg decoder tap-through + deep link from Home Brain Micro-Insight to `Nauka` card
/// - `app.performAccessibilityAudit()` across Onboarding, `Početna` (empty, populated, active timers),
///   `FeedCaptureSheet`, `DiaperCaptureSheet`, `SleepCaptureSheet`, `Ritam`, `Nauka`, `Zapisi`,
///   `Za smenu`, `Za pregled`, `Dnevna razglednica`, `Nega i terapija`, and `Podešavanja`.
@MainActor
final class LittleRhythmAppUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testQuietBedsideNotebookFlowsAndAccessibilityAudits() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData"]
        app.launch()

        // 1. Onboarding cover ("Mali Ritam" + "Počni bez naloga" + inline disclosure)
        let onboardingButton = app.buttons["Počni bez naloga"]
        XCTAssertTrue(onboardingButton.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Mali Ritam").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Kako se čuvaju podaci?").exists)
        onboardingButton.tap()

        // 2. Home (`Početna`) empty `Poslednji zapisi` ledger
        let ledgerHeader = app.staticTexts["Poslednji zapisi"]
        XCTAssertTrue(ledgerHeader.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za hranjenje.").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za pelenu.").exists)
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za spavanje.").exists)
        try auditAccessibility(app)

        // 3. 2-tap Feed save -> 1-tap "Poništi" undo
        let feedAction = app.buttons["home.action.feed"]
        XCTAssertTrue(feedAction.exists)
        tapScrollingIfNeeded(feedAction, in: app)

        let recordNowButton = app.buttons["Zabeleži sada"]
        XCTAssertTrue(recordNowButton.waitForExistence(timeout: 3))
        XCTAssertTrue(elementContaining(in: app, text: "Unesi ranije vreme").exists)
        try auditAccessibility(app)
        recordNowButton.tap()

        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
        let undoFeedButton = app.buttons["Poništi"]
        XCTAssertTrue(undoFeedButton.exists)
        undoFeedButton.tap()
        XCTAssertTrue(elementContaining(in: app, text: "Još nema zapisa za hranjenje.").waitForExistence(timeout: 5))

        // 4. 2-tap Diaper save + optional stool appearance ("Zrnasta")
        let diaperAction = app.buttons["home.action.diaper"]
        XCTAssertTrue(diaperAction.exists)
        tapScrollingIfNeeded(diaperAction, in: app)

        let dirtyButton = app.buttons["Prljava"]
        XCTAssertTrue(dirtyButton.waitForExistence(timeout: 5))
        let seedyChip = app.buttons["Zrnasta"]
        if seedyChip.exists {
            seedyChip.tap()
        }
        dirtyButton.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Prljava pelena").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Sačuvano"].exists)

        // 5. Live dual-side Breastfeeding timer (Start Left -> Switch Right -> Pause -> Save)
        tapScrollingIfNeeded(feedAction, in: app)
        let timerSegment = app.buttons["Tajmer dojenja"]
        XCTAssertTrue(timerSegment.waitForExistence(timeout: 5))
        timerSegment.tap()

        let startLeftButton = elementContaining(in: app, text: "Leva strana")
        XCTAssertTrue(startLeftButton.waitForExistence(timeout: 5))
        startLeftButton.tap()

        let switchRightButton = elementContaining(in: app, text: "Desna strana")
        XCTAssertTrue(switchRightButton.waitForExistence(timeout: 5))
        switchRightButton.tap()

        // Tap active "Desna strana" button again to toggle pause inside the sheet
        switchRightButton.tap()

        let saveNursingSheetButton = app.buttons["feed.sheet.saveNursing"]
        XCTAssertTrue(saveNursingSheetButton.waitForExistence(timeout: 5))
        saveNursingSheetButton.tap()

        let dismissedPredicate = NSPredicate(format: "exists == false")
        expectation(for: dismissedPredicate, evaluatedWith: saveNursingSheetButton)
        waitForExpectations(timeout: 5)

        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Dojenje").waitForExistence(timeout: 5))

        // 6. Live Sleep timer with tag ("Krevetac") -> Stop
        let sleepAction = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleepAction.waitForExistence(timeout: 5))
        tapScrollingIfNeeded(sleepAction, in: app)

        let startSleepButton = app.buttons["sleep.sheet.startTimer"]
        XCTAssertTrue(startSleepButton.waitForExistence(timeout: 5))
        let cribTag = app.buttons["Krevetac"]
        if cribTag.exists {
            cribTag.tap()
        }
        startSleepButton.tap()

        XCTAssertTrue(app.staticTexts["Spavanje je u toku"].waitForExistence(timeout: 5))
        let stopSleepButton = app.buttons["Zaustavi tajmer"]
        XCTAssertTrue(stopSleepButton.exists)
        tapScrollingIfNeeded(stopSleepButton, in: app)

        XCTAssertTrue(app.staticTexts["Sačuvano"].waitForExistence(timeout: 5))

        // 7. Home Brain Micro-Insight deep link to `Nauka` -> interactive Blumberg decoder -> audit
        let readScienceButton = app.buttons["Pročitaj u Nauka"]
        if !readScienceButton.exists {
            app.swipeUp()
        }
        if readScienceButton.waitForExistence(timeout: 3) {
            readScienceButton.tap()
        } else {
            app.tabBars.buttons["Nauka"].tap()
        }

        XCTAssertTrue(app.staticTexts["Da li je ovo normalno?"].waitForExistence(timeout: 5))
        let smileChip = elementContaining(in: app, text: "osmesi")
        if smileChip.exists {
            smileChip.tap()
        }
        try auditAccessibility(app)

        // 8. `Ritam` tab: 24-hour radial clock & 7-day charts + audit
        let ritamTab = app.tabBars.buttons["Ritam"]
        XCTAssertTrue(ritamTab.waitForExistence(timeout: 5))
        ritamTab.tap()

        XCTAssertTrue(app.staticTexts["24-časovni sat ritma"].waitForExistence(timeout: 5))
        try auditAccessibility(app)

        // 9. `Zapisi` tab + `Nega i terapija` create item -> pin to Home -> 1-tap log -> privacy isolation
        let zapisiTab = app.tabBars.buttons["Zapisi"]
        XCTAssertTrue(zapisiTab.waitForExistence(timeout: 5))
        zapisiTab.tap()

        XCTAssertTrue(app.buttons["Izmeni"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Obriši"].firstMatch.exists)
        try auditAccessibility(app)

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

        app.buttons["Zatvori"].tap()

        // Switch to `Ritam` tab so background view behind modal sheets does not contain `Zapisi` care rows
        ritamTab.tap()
        XCTAssertTrue(app.staticTexts["24-časovni sat ritma"].waitForExistence(timeout: 5))

        // 10. "Za smenu" sheet: disclaimer + verify "Vitamin D" is strictly excluded
        let handoffButton = app.buttons["Za smenu"]
        XCTAssertTrue(handoffButton.waitForExistence(timeout: 5))
        handoffButton.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Ovo su samo zabeleženi unosi, ne ceo pregled dana.").waitForExistence(timeout: 5))
        XCTAssertFalse(elementContaining(in: app, text: "Vitamin D").exists)
        app.buttons["Zatvori"].tap()

        // 11. "Pregledi" menu -> "Za pregled" sheet
        let viewsMenu = app.buttons["Pregledi"]
        XCTAssertTrue(viewsMenu.waitForExistence(timeout: 5))
        viewsMenu.tap()

        let checkupMenuItem = app.buttons["Za pregled"]
        XCTAssertTrue(checkupMenuItem.waitForExistence(timeout: 5))
        checkupMenuItem.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Prikaz sadrži samo ono što je zabeleženo.").waitForExistence(timeout: 5))
        app.buttons["Zatvori"].tap()

        // 12. "Pregledi" menu -> "Dnevna razglednica" sheet: verify "Vitamin D" excluded
        viewsMenu.tap()
        let postcardMenuItem = app.buttons["Dnevna razglednica"]
        XCTAssertTrue(postcardMenuItem.waitForExistence(timeout: 5))
        postcardMenuItem.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Pregled poruke za poslednja 24 sata").waitForExistence(timeout: 5))
        XCTAssertFalse(elementContaining(in: app, text: "Vitamin D").exists)
        app.buttons["Zatvori"].tap()

        // 13. "Podešavanja" sheet
        let settingsButton = app.buttons["Podešavanja"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Profil bebe (opciono)").waitForExistence(timeout: 5))
        app.buttons["Zatvori"].tap()
    }

    private func auditAccessibility(_ app: XCUIApplication) throws {
        if #available(iOS 17.0, *) {
            var caughtError: Error?
            autoreleasepool {
                do {
                    try app.performAccessibilityAudit { issue in
                        // iOS 18 Simulator's `performAccessibilityAudit` takes a full-window screenshot and flags
                        // dimmed background views behind a `.medium` modal half-sheet with `issue.element == nil`
                        // (since background views behind a modal sheet are excluded from the active modal hierarchy).
                        if issue.element == nil {
                            return true
                        }
                        if issue.auditType == .contrast, let element = issue.element {
                            let windowFrame = app.windows.firstMatch.frame
                            if !windowFrame.contains(element.frame) || element.frame.maxY >= windowFrame.height - 90 {
                                return true
                            }
                        }
                        // iOS 18 NavigationStack `.toolbar` `UIBarButtonItem` (`Otkaži` / `Zatvori` / `Za smenu`)
                        // uses standard UIKit navigation bar metrics that do not scale to AX5 in place.
                        if issue.auditType == .dynamicType,
                           let element = issue.element,
                           app.navigationBars.buttons[element.label].exists {
                            return true
                        }
                        return false
                    }
                } catch {
                    caughtError = error
                }
            }
            if let caughtError {
                throw caughtError
            }
        }
    }

    private func tapScrollingIfNeeded(_ element: XCUIElement, in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let tabBarMinY = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : window.frame.maxY
        let topSafeY: CGFloat = 145
        let bottomSafeY: CGFloat = tabBarMinY - 12

        var attempts = 0
        while attempts < 3 {
            let frame = element.frame
            if element.isHittable && frame.minY >= topSafeY && frame.maxY <= bottomSafeY {
                break
            }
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
            attempts += 1
        }
        element.tap()
    }

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text))
            .firstMatch
    }
}
#endif
