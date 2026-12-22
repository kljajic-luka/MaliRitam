import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-F1 (`FD #32` FL-D2, Q16): a clean install opens on the real empty Home, a returning parent never
/// sees it by mistake, and import, Undo and erase keep their promises. Case IDs FL_F1_1 to FL_F1_3.
@MainActor
final class FirstLightEntryUITests: XCTestCase {
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - FL_F1_1 Clean install

    /// FL_F1_1: no Welcome step. Words, language, import, both legal links and the pads are all there.
    func testCleanInstallOpensOnTheRealEmptyHome() {
        let app = launch(["-UITestResetLocalData"] + Self.dayClock)
        let title = app.staticTexts["home.empty.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 12))
        XCTAssertEqual(title.label, "Prvi zapis")
        XCTAssertTrue(app.staticTexts["home.empty.privacy"].label.contains("rezervnoj kopiji"))
        XCTAssertFalse(app.buttons["onboarding.start"].exists)
        for pad in ["feed", "diaper", "sleep"] { XCTAssertTrue(app.buttons["home.action.\(pad)"].isHittable, pad) }
        XCTAssertTrue(app.buttons["home.header.language"].isHittable)

        let padsTop = app.buttons["home.action.feed"].frame.minY
        for id in ["home.empty.import", "home.empty.privacyPolicy", "home.empty.terms"] {
            let link = control(app, id)
            XCTAssertTrue(link.exists, id)
            reveal(link, in: app, above: padsTop)
            XCTAssertTrue(link.isHittable, "\(id) \(link.frame) pads \(padsTop)")
            XCTAssertGreaterThanOrEqual(link.frame.height, 43.9, id)
        }
        attach(app, "FL_F1_1 clean install · sr")

        app.buttons["home.action.diaper"].tap()
        let wet = app.buttons["home.tray.diaper.wet"]
        XCTAssertTrue(wet.waitForExistence(timeout: 3))
        wet.tap()
        XCTAssertTrue(waitForAbsence(title), "the first entry replaces the empty Home")
        XCTAssertFalse(app.buttons["home.header.language"].exists, "Settings keeps the language switch")
    }

    /// FL_F1_1: at the largest text the whole title shows above the pads, and every link scrolls into reach.
    func testLargestTextShowsTheTitleAndReachesEveryLink() {
        let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        let app = launch(["-UITestResetLocalData"] + Self.dayClock + largest)
        let title = app.staticTexts["home.empty.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 12))
        for language in ["sr", "en"] {
            if language == "en" {
                app.terminate()
                app.launchArguments = Self.dayClock + largest
                app.launch()
                XCTAssertTrue(title.waitForExistence(timeout: 12))
                app.buttons["home.header.language"].tap()
                XCTAssertTrue(waitForLabel(title, "Your first entry"))
            }
            let padsTop = app.buttons["home.action.feed"].frame.minY
            XCTAssertLessThanOrEqual(title.frame.maxY, padsTop, language)
            attach(app, "FL_F1_1 AX5 top · \(language)")
            for id in ["home.empty.import", "home.empty.privacyPolicy", "home.empty.terms"] {
                let link = control(app, id)
                reveal(link, in: app, above: padsTop)
                XCTAssertTrue(link.isHittable && link.frame.maxY <= padsTop, "\(language) \(id) \(link.frame)")
                attach(app, "FL_F1_1 AX5 \(id) · \(language)")
            }
        }
    }

    /// FL_F1_1: one tap switches every word and the choice survives a relaunch.
    func testLanguageSwitchSavesAtOnce() {
        let app = launch(["-UITestResetLocalData"] + Self.dayClock)
        let language = app.buttons["home.header.language"]
        XCTAssertTrue(language.waitForExistence(timeout: 12))
        XCTAssertEqual(language.value as? String, "Srpski (latinica)")
        language.tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["home.empty.title"], "Your first entry"))
        XCTAssertEqual(app.buttons["home.empty.import"].label, "Import history (CSV)")
        attach(app, "FL_F1_1 clean install · en")

        app.terminate()
        app.launchArguments = Self.dayClock
        app.launch()
        XCTAssertTrue(app.staticTexts["home.empty.title"].waitForExistence(timeout: 12))
        XCTAssertEqual(app.staticTexts["home.empty.title"].label, "Your first entry")
    }

    // MARK: - FL_F1_2 Returning, locked, failed

    /// FL_F1_2: while the first load is held, as on a locked phone, only the loading screen shows.
    func testHeldFirstLoadNeverShowsAnEmptyHome() {
        let app = launch(seed("home-populated-light") + ["-UITestFirstLoad", "locked"])
        XCTAssertTrue(element(app, "root.loading").waitForExistence(timeout: 12))
        assertNoHome(app, for: 3)
        XCTAssertFalse(app.buttons["root.loading.retry"].exists, "a locked phone is not an error")
        attach(app, "FL_F1_2 locked · sr")
    }

    /// FL_F1_2: a failed first load says so. Retry brings back the records, still with no empty Home between.
    func testFailedFirstLoadOffersRetryAndKeepsRecords() {
        let app = launch(seed("home-populated-light") + ["-UITestFirstLoad", "failed"])
        let retry = app.buttons["root.loading.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 12))
        XCTAssertEqual(app.staticTexts["root.loading.error"].label, "Sveska trenutno ne može da se otvori")
        assertNoHome(app, for: 2)
        attach(app, "FL_F1_2 failed load · sr")
        retry.tap()
        XCTAssertTrue(element(app, "home.hero").waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["home.empty.title"].exists)
        XCTAssertFalse(app.staticTexts["root.loading.error"].exists)
    }

    /// FL_F1_2: the records file does not open at launch. Retry brings back the records and the saved settings: Home
    /// never opens on default settings, which would then be saved over the parent's own.
    func testRetryAfterFailedOpenKeepsSettingsAndRecords() {
        let app = launch(["-UITestResetLocalData"] + Self.dayClock)
        let language = app.buttons["home.header.language"]
        XCTAssertTrue(language.waitForExistence(timeout: 12))
        language.tap()
        let title = app.staticTexts["home.empty.title"]
        XCTAssertTrue(waitForLabel(title, "Your first entry"))
        app.buttons["home.action.diaper"].tap()
        let wet = app.buttons["home.tray.diaper.wet"]
        XCTAssertTrue(wet.waitForExistence(timeout: 3))
        wet.tap()
        XCTAssertTrue(waitForAbsence(title))

        app.terminate()
        app.launchArguments = Self.dayClock + ["-UITestFirstLoad", "unavailable"]
        app.launch()
        let retry = app.buttons["storage.unavailable.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 12))
        retry.tap()
        XCTAssertTrue(app.buttons["home.action.diaper"].waitForExistence(timeout: 8))
        XCTAssertTrue(waitForLabel(app.buttons["home.action.diaper"], "Diaper"), "the saved language is kept")
        XCTAssertFalse(title.exists, "the records are back")

        app.terminate()
        app.launchArguments = Self.dayClock
        app.launch()
        XCTAssertTrue(app.buttons["home.action.diaper"].waitForExistence(timeout: 12))
        XCTAssertEqual(app.buttons["home.action.diaper"].label, "Diaper", "nothing was saved over the settings")
        XCTAssertFalse(title.exists)
    }

    /// FL_F1_2: a normal relaunch with records goes from loading to those records.
    func testReturningParentNeverSeesTheFirstScreen() {
        let app = launch(seed("home-populated-light"))
        XCTAssertTrue(element(app, "home.hero").waitForExistence(timeout: 12))
        app.terminate()
        app.launchArguments = Self.dayClock
        app.launch()
        let title = app.staticTexts["home.empty.title"]
        let hero = element(app, "home.hero")
        let deadline = Date().addingTimeInterval(12)
        while !hero.exists && Date() < deadline { XCTAssertFalse(title.exists, "false empty Home") }
        XCTAssertTrue(hero.exists)
        XCTAssertFalse(title.exists)
    }

    // MARK: - FL_F1_3 Import, Undo, erase

    /// FL_F1_3: a cancelled import changes nothing, neither the empty Home nor the chosen language.
    func testCancelledImportChangesNothing() {
        let app = launch(["-UITestResetLocalData"] + Self.dayClock)
        let language = app.buttons["home.header.language"]
        XCTAssertTrue(language.waitForExistence(timeout: 12))
        language.tap()
        let title = app.staticTexts["home.empty.title"]
        XCTAssertTrue(waitForLabel(title, "Your first entry"))
        let link = app.buttons["home.empty.import"]
        reveal(link, in: app, above: app.buttons["home.action.feed"].frame.minY)
        link.tap()
        let sheet = app.navigationBars["Import from CSV file"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        sheet.buttons.firstMatch.tap()
        XCTAssertTrue(waitForAbsence(sheet))
        XCTAssertEqual(title.label, "Your first entry")
        XCTAssertTrue(link.exists)
    }

    /// FL_F1_3: undoing the only entry brings the empty Home back, with no Welcome and no lost pads.
    func testUndoOfTheOnlyEntryReturnsToTheEmptyHome() {
        let app = launch(["-UITestResetLocalData"] + Self.dayClock)
        let title = app.staticTexts["home.empty.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 12))
        app.buttons["home.action.diaper"].tap()
        let wet = app.buttons["home.tray.diaper.wet"]
        XCTAssertTrue(wet.waitForExistence(timeout: 3))
        wet.tap()
        let undo = app.buttons["Poništi"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["home.action.feed"].isHittable)
    }

    /// FL_F1_3: `Obriši sve podatke` returns to the empty Home with default settings.
    func testEraseReturnsToTheEmptyHome() {
        let app = launch(seed("home-populated-light"))
        XCTAssertTrue(element(app, "home.hero").waitForExistence(timeout: 12))
        app.buttons["home.header.menu"].tap()
        let settings = app.buttons["Podešavanja"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let erase = app.buttons["Obriši sve podatke"]
        for _ in 0..<14 where !(erase.exists && erase.isHittable) { app.swipeUp() }
        XCTAssertTrue(erase.isHittable)
        erase.tap()
        let proceed = app.alerts.buttons["Nastavi ka brisanju"]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        proceed.tap()
        let confirm = app.alerts.buttons["Trajno obriši sve"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        let title = app.staticTexts["home.empty.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        let close = app.buttons["Zatvori"].firstMatch
        if close.exists { close.tap() }  // Settings stays open after an erase.
        XCTAssertTrue(waitForAbsence(close))
        XCTAssertTrue(title.isHittable, "the parent sees the empty Home")
        attach(app, "FL_F1_3 after erase")
        XCTAssertFalse(element(app, "home.danas").exists)
    }

    // MARK: - Helpers

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        return app
    }

    private func seed(_ scenario: String) -> [String] {
        ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + Self.dayClock
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// A legal link is a link or a button, depending on how the system reads the trait.
    private func control(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.links[identifier].exists ? app.links[identifier] : element(app, identifier)
    }

    private func assertNoHome(_ app: XCUIApplication, for seconds: TimeInterval) {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            XCTAssertFalse(app.staticTexts["home.empty.title"].exists, "false empty Home")
            XCTAssertFalse(app.buttons["home.action.feed"].exists, "pads before the records")
        }
    }

    /// Small screens and large text scroll the links above the pads.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, above limit: CGFloat) {
        for _ in 0..<12 where element.frame.maxY > limit || !element.isHittable {
            let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            let from = min(app.frame.height * 0.45, limit - 16)  // Starts above the pads, which do not scroll.
            top.withOffset(CGVector(dx: 0, dy: from))
                .press(forDuration: 0.05, thenDragTo: top.withOffset(CGVector(dx: 0, dy: from - 120)))
        }
    }

    private func waitForLabel(_ element: XCUIElement, _ label: String) -> Bool {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [match], timeout: 6) == .completed
    }

    private func waitForAbsence(_ element: XCUIElement) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: 6) == .completed
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
