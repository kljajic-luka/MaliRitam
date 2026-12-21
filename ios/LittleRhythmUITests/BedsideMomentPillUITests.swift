import Foundation

#if canImport(XCTest)
import XCTest

/// One-tap bedside Home PR 4 (`FD #30`, `ADR-042`, bedside spec §4, §5 and §9): the pill names the exact result with
/// Izmeni and Poništi, timer starts can be undone, and a refused save confirms nothing. Case IDs FL_H4_1..3.
/// The pill leaves after 4.5 s, so each test taps it first and takes its stills on a later pill.
@MainActor
final class BedsideMomentPillUITests: XCTestCase {
    /// 14:20 in Belgrade (Day, outside Night Calm). A frozen clock: only for tests that end no timer.
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - FL_H4_1 The exact result

    /// FL_H4_1: a diaper is named with its type, both buttons are reachable above the pads,
    /// and Poništi removes exactly that entry with no second pill.
    func testSavedDiaperIsNamedAndUndoRemovesOnlyIt() {
        let app = launch(scenario: "home-populated-light", clock: Self.dayClock)
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 12))
        let wetBefore = danasCount(app, prefix: "mokr")
        let feedsBefore = danasCount(app, prefix: "hranjenj")

        saveDiaper(app, "wet")
        XCTAssertTrue(waitForPill(app, "Pelena, mokra"))
        let (edit, undo) = (app.buttons["Izmeni"], app.buttons["Poništi"])
        undo.tap()
        XCTAssertTrue(waitForAbsence(pill(app)))
        XCTAssertFalse(app.buttons["Vrati"].exists, "Poništi shows no second pill")
        XCTAssertEqual(danasCount(app, prefix: "mokr"), wetBefore)
        XCTAssertEqual(danasCount(app, prefix: "hranjenj"), feedsBefore)

        // Another type: with a frozen clock the store's 2.5 s duplicate guard would refuse the same entry again.
        saveDiaper(app, "both")
        XCTAssertTrue(waitForPill(app, "Pelena, mokra i prljava"))
        for button in [edit, undo] {
            XCTAssertTrue(button.isHittable, button.label)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44, button.label)
        }
        XCTAssertGreaterThanOrEqual(undo.frame.minX, edit.frame.maxX, "the two targets never overlap")
        XCTAssertLessThanOrEqual(undo.frame.maxY, app.buttons["home.action.diaper"].frame.minY)
        attach(app, "FL_H4_1 longest pill Day · sr")
        XCTAssertEqual(danasCount(app, prefix: "mokr"), wetBefore.map { $0 + 1 })
    }

    /// FL_H4_1: a newer result replaces the older one, and Poništi then acts on the newer one only.
    func testNewerResultReplacesThePillAndIsTheOneUndone() {
        let app = launch(scenario: "home-populated-light", clock: Self.dayClock)
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 12))
        let wetBefore = danasCount(app, prefix: "mokr")
        let feedsBefore = danasCount(app, prefix: "hranjenj")
        saveDiaper(app, "wet")
        XCTAssertTrue(waitForPill(app, "Pelena, mokra"))
        saveBottle(app)
        XCTAssertTrue(waitForPillPrefix(app, "Flašica, "))
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForAbsence(pill(app)))
        XCTAssertEqual(danasCount(app, prefix: "hranjenj"), feedsBefore, "the bottle is undone")
        XCTAssertEqual(danasCount(app, prefix: "mokr"), wetBefore.map { $0 + 1 }, "the diaper stays")
    }

    /// Izmeni opens that entry; Otkaži brings the pill back; a saved change confirms with no buttons,
    /// and the entry can still be edited again.
    func testEditOpensTheEntryAndConfirmsWithoutButtons() {
        let app = launch(scenario: "home-populated-light", clock: Self.dayClock)
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 12))
        let feedsBefore = danasCount(app, prefix: "hranjenj")
        saveBottle(app)
        XCTAssertTrue(waitForPillPrefix(app, "Flašica, "))

        app.buttons["Izmeni"].tap()
        let editTitle = app.navigationBars["Izmeni zapis"]
        XCTAssertTrue(editTitle.waitForExistence(timeout: 5))
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(editTitle))
        XCTAssertTrue(app.buttons["Poništi"].exists, "Otkaži keeps the way back")
        app.buttons["Izmeni"].tap()
        XCTAssertTrue(editTitle.waitForExistence(timeout: 5))
        let amount = app.buttons["150 ml"]
        reach(amount, in: app)
        amount.tap()
        let save = app.buttons["Sačuvaj"]
        reach(save, in: app)
        save.tap()
        XCTAssertTrue(waitForPill(app, "Izmena je sačuvana"))
        XCTAssertFalse(app.buttons["Poništi"].exists || app.buttons["Izmeni"].exists, "no buttons after an edit")
        settle()
        attach(app, "FL_H4_1 change saved · sr")
        XCTAssertEqual(danasCount(app, prefix: "hranjenj"), feedsBefore.map { $0 + 1 }, "an edit adds no entry")
        XCTAssertTrue(element(app, "home.hero").label.contains("150 ml"), element(app, "home.hero").label)
    }

    // MARK: - FL_H4_2 Timer starts

    /// FL_H4_2 sleep: Izmeni opens the running sleep, Poništi discards it with no second pill, and a discard
    /// from the timer's own sheet keeps the Vrati pill. Real clock: the timers run.
    func testSleepStartEditsAndUndoesThatTimer() {
        let app = launch(scenario: "home-populated-light")
        let sleep = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleep.waitForExistence(timeout: 12))
        sleep.tap()
        XCTAssertTrue(waitForPillPrefix(app, "Spavanje, od "))
        app.buttons["Izmeni"].tap()
        let sheet = app.staticTexts["Uredi aktivno spavanje"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(sheet))
        XCTAssertEqual(sleep.label, "Završi san", "looking at the sheet changes nothing")

        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForLabel(sleep, "Spavanje"))
        XCTAssertTrue(waitForAbsence(pill(app)))
        XCTAssertFalse(app.buttons["Vrati"].exists, "a fresh start is undone silently")

        Thread.sleep(forTimeInterval: 1.1)
        sleep.tap()
        XCTAssertTrue(waitForPillPrefix(app, "Spavanje, od "))
        settle()
        attach(app, "FL_H4_2 sleep started · sr")
        app.buttons["Izmeni"].tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 5))
        let discard = app.buttons["Odbaci tajmer"]
        reach(discard, in: app)
        discard.tap()
        XCTAssertTrue(waitForPill(app, "Tajmer je odbačen"), "the pill follows the same timer's new state")
        app.buttons["Vrati"].tap()
        XCTAssertTrue(waitForLabel(sleep, "Završi san"), "the sheet's discard can be restored")
    }

    /// FL_H4_2 nursing: Izmeni opens the running feed, and Poništi discards it and leaves a running sleep alone.
    func testNursingStartEditsAndUndoesOnlyTheFeed() {
        let app = launch(scenario: "home-populated-light")
        let (feed, sleep) = (app.buttons["home.action.feed"], app.buttons["home.action.sleep"])
        XCTAssertTrue(sleep.waitForExistence(timeout: 12))
        sleep.tap()
        XCTAssertTrue(waitForLabel(sleep, "Završi san"))
        feed.tap()
        let right = app.buttons["home.tray.feed.right"]
        XCTAssertTrue(right.waitForExistence(timeout: 3))
        right.tap()
        XCTAssertTrue(waitForPill(app, "Dojenje, desna"))
        app.buttons["Izmeni"].tap()
        let saveNursing = app.buttons["feed.sheet.saveNursing"]
        XCTAssertTrue(saveNursing.waitForExistence(timeout: 5), "the running feed's own sheet")
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(saveNursing))
        XCTAssertEqual(feed.label, "Završi podoj", "looking at the sheet changes nothing")
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForLabel(feed, "Hranjenje"))
        XCTAssertEqual(sleep.label, "Završi san", "the sleep keeps running")
        XCTAssertFalse(app.buttons["Vrati"].exists)

        Thread.sleep(forTimeInterval: 1.1)
        feed.tap()
        XCTAssertTrue(right.waitForExistence(timeout: 3))
        right.tap()
        XCTAssertTrue(waitForPill(app, "Dojenje, desna"))
        settle()
        attach(app, "FL_H4_2 nursing started, sleep running · sr")
    }

    /// A start pill never waits in the background: hours later its Poništi would wipe a long sleep.
    func testStartPillClosesInTheBackgroundAndTheTimerStays() {
        let app = launch(scenario: "home-populated-light")
        let sleep = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleep.waitForExistence(timeout: 12))
        sleep.tap()
        XCTAssertTrue(waitForPillPrefix(app, "Spavanje, od "))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(waitForLabel(sleep, "Završi san"), "the sleep keeps running")
        XCTAssertFalse(app.buttons["Poništi"].exists, "nothing is left to undo by accident")
    }

    // MARK: - FL_H4_3 A refused save

    /// FL_H4_3: with a frozen clock the store refuses a sleep that ends when it began. The timer stays,
    /// the error shows, and no pill claims a save.
    func testRefusedSaveConfirmsNothing() {
        let app = launch(scenario: "home-populated-light", clock: Self.dayClock)
        let sleep = app.buttons["home.action.sleep"]
        XCTAssertTrue(sleep.waitForExistence(timeout: 12))
        sleep.tap()
        XCTAssertTrue(waitForPill(app, "Spavanje, od 14:20"))
        XCTAssertTrue(waitForAbsence(pill(app), timeout: 8), "the start pill leaves by itself")
        sleep.tap()
        XCTAssertTrue(app.buttons["Zatvori"].waitForExistence(timeout: 5), "the error shows")
        XCTAssertFalse(pill(app).exists, "no pill for a refused save")
        XCTAssertEqual(sleep.label, "Završi san", "the sleep keeps running")
        attach(app, "FL_H4_3 refused save · sr")
    }

    /// The pill at night over the bare Home.
    func testNightPill() {
        let app = launch(
            scenario: "home-populated-dark",
            clock: ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"])
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 12))
        saveDiaper(app, "wet")
        XCTAssertTrue(waitForPill(app, "Pelena, mokra"))
        settle()
        attach(app, "FL_H4_1 Night 03:17 pill · sr")
        app.buttons["Poništi"].tap()
        XCTAssertTrue(waitForAbsence(pill(app)))
    }

    /// AX5: the buttons move under the text, nothing is clipped, and both stay above the stacked pads. Needs
    /// `xcrun simctl ui <device> content_size accessibility-extra-extra-extra-large`, else it skips.
    func testAX5PillStacksAboveThePads() throws {
        let app = launch(scenario: "home-populated-light", clock: Self.dayClock)
        let (feed, sleep) = (app.buttons["home.action.feed"], app.buttons["home.action.sleep"])
        XCTAssertTrue(sleep.waitForExistence(timeout: 12))
        guard feed.frame.maxY <= sleep.frame.minY else {
            throw XCTSkip("Needs a genuine AX5 content size on the simulator.")
        }
        sleep.tap()
        XCTAssertTrue(waitForPill(app, "Spavanje, od 14:20"))
        settle()
        attach(app, "FL_H4_1 AX5 pill · sr")
        let (edit, undo) = (app.buttons["Izmeni"], app.buttons["Poništi"])
        for button in [edit, undo] {
            XCTAssertTrue(button.isHittable, button.label)
            XCTAssertGreaterThanOrEqual(button.frame.height, 44, button.label)
            XCTAssertGreaterThanOrEqual(button.frame.minY, pill(app).frame.maxY - 1, "buttons sit under the text")
            XCTAssertLessThanOrEqual(button.frame.maxY, feed.frame.minY, "and above the pads")
            XCTAssertLessThanOrEqual(button.frame.maxX, app.frame.maxX)
        }
        let isStacked = undo.frame.minY >= edit.frame.maxY - 1
        XCTAssertTrue(isStacked || undo.frame.minX - edit.frame.maxX >= 16, "a clear gap: \(edit.frame) \(undo.frame)")
        undo.tap()
        XCTAssertTrue(waitForLabel(sleep, "Spavanje"))
    }

    /// The same pill in English.
    func testEnglishPill() {
        let app = launch(scenario: "onboarding-light", clock: Self.dayClock)
        let language = app.buttons["onboarding.language"]
        XCTAssertTrue(language.waitForExistence(timeout: 12))
        language.tap()
        app.buttons["onboarding.skip"].tap()
        XCTAssertTrue(app.buttons["home.action.diaper"].waitForExistence(timeout: 8))
        saveDiaper(app, "both")
        XCTAssertTrue(waitForPill(app, "Diaper, wet and dirty"))
        XCTAssertTrue(app.buttons["Edit"].isHittable && app.buttons["Undo"].isHittable)
        settle()
        attach(app, "FL_H4_1 longest pill Day · en")
    }
}

// MARK: - Helpers

extension BedsideMomentPillUITests {
    private func launch(scenario: String, clock: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + clock
        app.launch()
        return app
    }

    private func saveDiaper(_ app: XCUIApplication, _ choice: String) {
        app.buttons["home.action.diaper"].tap()
        let button = app.buttons["home.tray.diaper.\(choice)"]
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.tap()
    }

    private func saveBottle(_ app: XCUIApplication) {
        app.buttons["home.action.feed"].tap()
        let bottle = app.buttons["home.tray.feed.bottle"]
        XCTAssertTrue(bottle.waitForExistence(timeout: 3))
        bottle.tap()
    }

    private func pill(_ app: XCUIApplication) -> XCUIElement { app.staticTexts["undo.pill.title"] }

    private func waitForPill(_ app: XCUIApplication, _ label: String) -> Bool { waitForLabel(pill(app), label) }

    private func waitForPillPrefix(_ app: XCUIApplication, _ prefix: String) -> Bool {
        let predicate = NSPredicate(format: "label BEGINSWITH %@", prefix)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: pill(app))
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    /// Lets the pill and the check settle before a still.
    private func settle() { Thread.sleep(forTimeInterval: 0.5) }

    /// Scrolls a sheet up until the element is reachable. Drags along the margin: a swipe in the middle
    /// would land on the time control and change the time instead.
    private func reach(_ target: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 where !(target.exists && target.isHittable) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.85))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.4))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(target.isHittable, target.debugDescription)
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func danasCount(_ app: XCUIApplication, prefix: String) -> Int? {
        let predicate = NSPredicate(format: "label MATCHES[c] %@", "^[0-9]+ \(prefix).*")
        let tile = app.descendants(matching: .any).matching(predicate).firstMatch
        guard tile.waitForExistence(timeout: 3) else { return nil }
        return Int(tile.label.split(separator: " ").first ?? "")
    }

    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    private func waitForAbsence(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
