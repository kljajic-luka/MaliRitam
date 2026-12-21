import Foundation

#if canImport(XCTest)
import XCTest

/// One-tap bedside Home PR 3 (`FD #30`, `ADR-042`, bedside spec §2, §6 and §9): one-tap pads, the matte tray
/// above the pads, `Završi podoj`, the double-tap guard and "hold opens the full sheet". Case IDs FL_H3_1..3.
@MainActor
final class BedsidePadsTrayUITests: XCTestCase {
    /// 14:20 in Belgrade (Day, outside Night Calm).
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - FL_H3_1 Feeding modes

    /// FL_H3_1 formula: the pad shows the usual amount, one tap saves exactly that bottle once,
    /// and a sloppy second tap inside 1.0 s does nothing. Sleep and the three nappy choices stay.
    func testFormulaPadSavesTheShownBottleOnceAndKeepsSleepAndNappy() {
        let app = launchThroughOnboarding(feedingMode: "formula")
        let feed = app.buttons["home.action.feed"]
        XCTAssertEqual(feed.label, "Hranjenje")
        XCTAssertEqual(feed.value as? String, "90 ml", "the pad shows what one tap saves")

        feed.tap()
        feed.tap()
        XCTAssertTrue(app.staticTexts["Flašica, 90 ml"].waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, "home.tray.feed").exists, "formula never opens a tray")
        XCTAssertEqual(danasCount(app, prefix: "hranjenj"), 1, "double tap saves one bottle")
        attach(app, "FL_H3_1 formula saved · sr")

        XCTAssertEqual(app.buttons["home.action.sleep"].label, "Spavanje")
        app.buttons["home.action.diaper"].tap()
        for choice in ["wet", "dirty", "both"] {
            XCTAssertTrue(app.buttons["home.tray.diaper.\(choice)"].waitForExistence(timeout: 3), choice)
        }
    }

    /// FL_H3_1 breastfeeding: Leva | Desna with no preselection and no side fact until one is known;
    /// a side starts the timer, the pad becomes `Završi podoj`, one tap ends and saves the feed,
    /// and then the tray states `Poslednja: Leva` as a fact.
    func testBreastTrayStartsNursingAndEndFeedSavesIt() {
        let app = launchThroughOnboarding(feedingMode: "breastfeeding")
        let feed = app.buttons["home.action.feed"]
        feed.tap()
        let left = app.buttons["home.tray.feed.left"]
        XCTAssertTrue(left.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["home.tray.feed.right"].exists)
        XCTAssertFalse(app.buttons["home.tray.feed.bottle"].exists, "breastfeeding shows sides only")
        XCTAssertFalse(element(app, "home.tray.feed.lastSide").exists, "no side fact before a side is known")
        XCTAssertFalse(left.isSelected || app.buttons["home.tray.feed.right"].isSelected, "nothing preselected")
        XCTAssertLessThan(left.frame.maxY, feed.frame.minY, "the tray sits above the pads")
        attach(app, "FL_H3_1 breast tray · sr")

        left.tap()
        XCTAssertTrue(waitForLabel(feed, "Završi podoj"))
        XCTAssertTrue(app.staticTexts["Dojenje, leva"].waitForExistence(timeout: 5), "the start names its side")
        XCTAssertNil(danasCount(app, prefix: "hranjenj"), "starting a timer saves no entry")
        XCTAssertEqual(app.buttons["home.action.sleep"].label, "Spavanje", "nursing leaves the sleep pad alone")
        attach(app, "FL_H3_1 Završi podoj · sr")

        Thread.sleep(forTimeInterval: 1.1)
        feed.tap()
        XCTAssertTrue(app.staticTexts["Hranjenje, manje od minuta"].waitForExistence(timeout: 5))
        XCTAssertTrue(waitForLabel(feed, "Hranjenje"))

        Thread.sleep(forTimeInterval: 1.1)
        feed.tap()
        XCTAssertTrue(element(app, "home.tray.feed.lastSide").waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Poslednja: Leva"].exists)
        XCTAssertFalse(app.buttons["home.tray.feed.left"].isSelected, "the fact never preselects a side")
    }

    /// FL_H3_1 combo: Leva | Desna plus Flašica with the usual amount; Flašica saves at once.
    /// One tap on Spavanje starts the sleep and one tap on Završi san ends it.
    func testComboBottleSavesAndSleepIsOneTapEachWay() {
        // Real clock: a frozen test clock would start and end the sleep at the same instant.
        let app = launch(scenario: "home-populated-light", clock: [])
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 12))
        XCTAssertTrue(element(app, "home.danas").waitForExistence(timeout: 5), "Danas shows in the Day look")
        // On the real clock, after midnight the seeded entries are yesterday's and the tiles read "—".
        let wetBefore = danasCount(app, prefix: "mokr") ?? 0
        let feedsBefore = danasCount(app, prefix: "hranjenj") ?? 0
        feed.tap()
        let bottle = app.buttons["home.tray.feed.bottle"]
        XCTAssertTrue(bottle.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["home.tray.feed.left"].exists && app.buttons["home.tray.feed.right"].exists)
        XCTAssertTrue(bottle.label.hasPrefix("Flašica · "), bottle.label)
        attach(app, "FL_H3_1 combo tray Day · sr")
        let savedLabel = bottle.label.replacingOccurrences(of: " · ", with: ", ")
        bottle.tap()
        XCTAssertTrue(app.staticTexts[savedLabel].waitForExistence(timeout: 5), "the pill names the tray's amount")
        XCTAssertTrue(waitForAbsence(bottle))
        XCTAssertEqual(danasCount(app, prefix: "hranjenj") ?? 0, feedsBefore + 1)
        XCTAssertEqual(danasCount(app, prefix: "mokr") ?? 0, wetBefore, "a feed never touches the nappy count")

        let sleep = app.buttons["home.action.sleep"]
        let firstTap = Date()
        sleep.tap()
        Thread.sleep(forTimeInterval: 0.15)
        let secondTapAt = Date().timeIntervalSince(firstTap)
        sleep.tap()  // lands after the start has saved, inside the 1.0 s pad guard
        XCTAssertLessThan(secondTapAt, 0.7, "the second tap must land inside the guard window")
        XCTAssertTrue(waitForLabel(sleep, "Završi san"))
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertEqual(sleep.label, "Završi san", "a sloppy second tap starts the sleep once and never ends it")
        sleep.tap()
        XCTAssertTrue(waitForLabel(sleep, "Spavanje"))
        XCTAssertTrue(
            app.staticTexts["San, manje od minuta"].waitForExistence(timeout: 5), "one tap ended and saved the sleep")
    }

    // MARK: - FL_H3_2 Dismissal saves nothing

    /// FL_H3_2: the same pad, another pad, the scrim, a scroll, the background, a sheet and leaving Home
    /// each close the tray without a save or a preselection; a double tap on a pad leaves its tray open,
    /// and a double tap on a choice saves once.
    func testEveryDismissalSavesNothingAndDoubleTapsSaveOnce() {
        let app = launch(scenario: "home-populated-light")
        let diaper = app.buttons["home.action.diaper"]
        XCTAssertTrue(diaper.waitForExistence(timeout: 12))
        let wetBefore = danasCount(app, prefix: "mokr")
        let tray = element(app, "home.tray.diaper")

        diaper.doubleTap()
        XCTAssertTrue(tray.waitForExistence(timeout: 3), "a double tap leaves the tray open")
        Thread.sleep(forTimeInterval: 0.4)
        diaper.tap()
        XCTAssertTrue(waitForAbsence(tray), "the same pad closes it")

        openTray(app, "diaper")
        app.buttons["home.action.feed"].tap()
        XCTAssertTrue(waitForAbsence(tray), "another pad closes it")
        XCTAssertTrue(element(app, "home.tray.feed").waitForExistence(timeout: 3), "and does its own action")
        XCTAssertFalse(app.buttons["home.tray.feed.left"].isSelected)

        openTray(app, "diaper")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        XCTAssertTrue(waitForAbsence(tray), "the scrim closes it")

        openTray(app, "diaper")
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        XCTAssertTrue(waitForAbsence(tray), "a scroll closes it")

        openTray(app, "diaper")
        app.buttons["primary.tab.rhythm"].tap()
        XCTAssertTrue(waitForAbsence(tray), "leaving Home removes the tray")
        app.buttons["primary.tab.home"].tap()
        XCTAssertTrue(diaper.waitForExistence(timeout: 5))
        XCTAssertFalse(tray.exists, "leaving Home closes it")

        openTray(app, "diaper")
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(diaper.waitForExistence(timeout: 5))
        XCTAssertFalse(tray.exists, "the background closes it")

        openTray(app, "diaper")
        app.buttons["home.action.sleep"].press(forDuration: 0.8)
        XCTAssertTrue(app.buttons["sleep.sheet.startTimer"].waitForExistence(timeout: 5), "a sheet opened")
        app.buttons["Otkaži"].firstMatch.tap()
        XCTAssertTrue(waitForAbsence(app.buttons["sleep.sheet.startTimer"]))
        XCTAssertFalse(tray.exists, "a sheet opening closed it")

        XCTAssertFalse(app.buttons["Poništi"].exists, "no dismissal saved anything")
        XCTAssertEqual(danasCount(app, prefix: "mokr"), wetBefore)

        openTray(app, "diaper")
        app.buttons["home.tray.diaper.wet"].doubleTap()
        XCTAssertTrue(app.staticTexts["Pelena, mokra"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["home.action.feed"].isSelected)
        XCTAssertFalse(app.buttons["Otkaži"].exists, "the second tap opened no sheet behind the tray")
        XCTAssertEqual(danasCount(app, prefix: "mokr"), wetBefore.map { $0 + 1 }, "one wet nappy saved")
    }

    /// FL_H3_2: a visible Undo pill rises above an open tray instead of covering its choices.
    func testOpenTrayLiftsAVisibleUndoPillAboveIt() {
        let app = launch(scenario: "home-saved-undo")
        let undo = app.buttons["Poništi"]
        XCTAssertTrue(undo.waitForExistence(timeout: 12))
        app.buttons["home.action.diaper"].tap()
        let wet = app.buttons["home.tray.diaper.wet"]
        XCTAssertTrue(wet.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertTrue(undo.exists, "the pill stays visible while the tray is open")
        XCTAssertLessThanOrEqual(undo.frame.maxY, wet.frame.minY, "the pill sits above the tray")
        attach(app, "FL_H3_2 pill above tray · sr")
    }

    /// FL_H3_1 at night: on the bare Night Home the tray opens above the pads with the same choices.
    func testNightTrayOpensAboveTheBarePads() {
        let app = launch(
            scenario: "home-populated-dark",
            clock: ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"])
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(app.buttons["home.night.showAll"].waitForExistence(timeout: 12))
        feed.tap()
        let bottle = app.buttons["home.tray.feed.bottle"]
        XCTAssertTrue(bottle.waitForExistence(timeout: 3))
        XCTAssertLessThan(bottle.frame.maxY, feed.frame.minY, "the tray sits above the pads")
        Thread.sleep(forTimeInterval: 0.5)
        attach(app, "FL_H3_1 Night 03:17 tray · sr")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(waitForAbsence(bottle))
        XCTAssertFalse(app.buttons["Poništi"].exists)
    }

    // MARK: - FL_H3_3 Hold opens the full sheet

    /// FL_H3_3: holding a pad 0.5 s opens its full sheet once; letting go opens no tray and saves nothing.
    /// A running timer's pad opens that timer's sheet.
    func testHoldOpensEachFullSheetOnceAndNeverATray() {
        let app = launch(scenario: "home-populated-light")
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 12))

        let sheets = [
            ("feed", "feed.sheet.recordNow"), ("diaper", "diaper.sheet.wet"), ("sleep", "sleep.sheet.startTimer"),
        ]
        for (pad, sheetButton) in sheets {
            app.buttons["home.action.\(pad)"].press(forDuration: 0.8)
            let button = app.buttons[sheetButton]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "hold \(pad) opens its sheet")
            if pad == "diaper" { attach(app, "FL_H3_3 hold diaper sheet · sr") }
            app.buttons["Otkaži"].firstMatch.tap()
            XCTAssertTrue(waitForAbsence(button))
            XCTAssertFalse(element(app, "home.tray.\(pad)").exists, "the release never opens a tray")
        }
        XCTAssertFalse(app.buttons["Poništi"].exists, "holding saved nothing")

        app.buttons["home.action.diaper"].tap()
        XCTAssertTrue(element(app, "home.tray.diaper").waitForExistence(timeout: 3), "the next tap still acts")
        app.buttons["home.action.diaper"].tap()

        let sleep = app.buttons["home.action.sleep"]
        Thread.sleep(forTimeInterval: 0.4)
        sleep.tap()
        XCTAssertTrue(waitForLabel(sleep, "Završi san"))
        Thread.sleep(forTimeInterval: 1.1)
        sleep.press(forDuration: 0.8)
        XCTAssertTrue(
            app.staticTexts["Uredi aktivno spavanje"].firstMatch.waitForExistence(timeout: 5),
            "a running sleep opens its own sheet")
        XCTAssertEqual(sleep.label, "Završi san", "holding never ends the sleep")
    }

    /// FL_H3_3 AX5: the pads stack; a tray stacks its choices above them, or the pad opens its full sheet
    /// when the stacked tray would not fit. Needs `xcrun simctl ui <device> content_size
    /// accessibility-extra-extra-extra-large` (the launch argument is ignored on the iOS 27 simulator).
    func testAX5StackedTrayFitsAboveThePadsOrOpensTheSheet() throws {
        let app = launch(scenario: "home-populated-light")
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 12))
        let diaper = app.buttons["home.action.diaper"]
        guard feed.frame.maxY <= diaper.frame.minY else {
            throw XCTSkip("Needs a genuine AX5 content size on the simulator.")
        }
        for (pad, sheetButton) in [("feed", "feed.sheet.recordNow"), ("diaper", "diaper.sheet.wet")] {
            app.buttons["home.action.\(pad)"].tap()
            let sheet = app.buttons[sheetButton]
            let tray = element(app, "home.tray.\(pad)")
            let firstChoice = app.buttons[pad == "feed" ? "home.tray.feed.left" : "home.tray.diaper.wet"]
            if tray.waitForExistence(timeout: 3) {
                let lastChoice = app.buttons[pad == "feed" ? "home.tray.feed.bottle" : "home.tray.diaper.both"]
                XCTAssertLessThanOrEqual(firstChoice.frame.maxY, lastChoice.frame.minY + 1, "choices stack")
                XCTAssertLessThanOrEqual(lastChoice.frame.maxY, feed.frame.minY, "the stacked tray fits above")
                let menu = app.buttons["home.header.menu"]
                XCTAssertGreaterThanOrEqual(tray.frame.minY, menu.frame.maxY, "the header menu stays clear")
                XCTAssertGreaterThanOrEqual(firstChoice.frame.height, 76)
                attach(app, "FL_H3_3 AX5 \(pad) tray · sr")
                app.buttons["home.action.\(pad)"].tap()
            } else {
                XCTAssertTrue(sheet.waitForExistence(timeout: 5), "\(pad) falls back to its full sheet")
                attach(app, "FL_H3_3 AX5 \(pad) sheet · sr")
                app.buttons["Otkaži"].firstMatch.tap()
                XCTAssertTrue(waitForAbsence(sheet))
            }
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertFalse(app.buttons["Poništi"].exists)
    }

}

// MARK: - Helpers

extension BedsidePadsTrayUITests {
    private func launch(scenario: String, clock: [String] = dayClock) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + clock
        app.launch()
        return app
    }

    private func launchThroughOnboarding(feedingMode: String) -> XCUIApplication {
        let app = launch(scenario: "onboarding-light")
        let start = app.buttons["onboarding.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 12))
        start.tap()
        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        continueButton.tap()
        let mode = app.buttons["onboarding.feeding.\(feedingMode)"]
        let finish = app.buttons["onboarding.finish"]
        XCTAssertTrue(mode.waitForExistence(timeout: 5))
        if !mode.isHittable || mode.frame.maxY > finish.frame.minY { app.swipeUp() }
        mode.tap()
        app.buttons["onboarding.skip"].tap()
        XCTAssertTrue(app.buttons["home.action.feed"].waitForExistence(timeout: 8))
        return app
    }

    private func openTray(_ app: XCUIApplication, _ pad: String) {
        Thread.sleep(forTimeInterval: 0.4)
        app.buttons["home.action.\(pad)"].tap()
        XCTAssertTrue(element(app, "home.tray.\(pad)").waitForExistence(timeout: 3), "\(pad) tray opens")
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// Reads a Danas tile's spoken count ("3 hranjenja danas", "2 mokre pelene danas"); `nil` while it shows "—".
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
