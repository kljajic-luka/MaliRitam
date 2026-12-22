import Foundation

#if canImport(XCTest)
import UIKit
import XCTest

/// First Light FL-F2 (`FD #32` Q6): on a clean install each first action says what a tap does. Sleep starts at once,
/// feeding and diaper show a chevron and offer choices, and a refused save claims nothing. Case IDs FL_F2_1 to FL_F2_3.
/// The clean install itself, and Undo of a first diaper, are in `FirstLightEntryUITests`.
@MainActor
final class FirstLightActionsUITests: XCTestCase {
    /// 14:20 in Belgrade (Day, outside Night Calm). A frozen clock: only for tests that read no running time.
    private static let dayClock = ["-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade"]
    /// 03:17 in Belgrade (inside Night Calm).
    private static let nightClock = ["-UITestClockISO", "2026-11-27T02:17:00Z", "-UITestTimeZone", "Europe/Belgrade"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - FL_F2_1 The first sleep

    /// FL_F2_1: one tap starts the first sleep. Its end, start time and running time show at once, and Undo brings
    /// back the empty Home. Real clock: the timer runs.
    func testFirstSleepStartsWithOneTapAndUndoReturnsToTheEmptyHome() {
        let app = launchClean([])
        let title = app.staticTexts["home.empty.title"]
        let sleep = app.buttons["home.action.sleep"]
        XCTAssertEqual(sleep.label, "Spavanje")
        sleep.tap()
        let undo = app.buttons["Poništi"]  // The pill leaves after 4.5 s, so its button comes first.
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5), "Undo brings back the empty Home")
        XCTAssertTrue(waitForLabel(sleep, "Spavanje"))
        XCTAssertFalse(element(app, "home.liveTimerSurface").exists)
        XCTAssertFalse(app.buttons["Vrati"].exists, "a fresh start is undone silently")

        Thread.sleep(forTimeInterval: 1.1)  // The pad ignores taps for a second after its word changed.
        sleep.tap()
        XCTAssertTrue(waitForLabel(sleep, "Završi san"), "the same pad ends the sleep")
        XCTAssertFalse(title.exists)
        XCTAssertFalse(element(app, "home.tray.sleep").exists, "sleep asks nothing")
        let surface = element(app, "home.liveTimerSurface")
        let since = surface.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "od [0-9]{2}:[0-9]{2}"))
        XCTAssertTrue(since.firstMatch.waitForExistence(timeout: 5), "the start time shows")
        let running = surface.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "0:00:[0-9]{2}")).firstMatch
        XCTAssertTrue(running.exists, "the running time shows")
        let first = running.label
        Thread.sleep(forTimeInterval: 2.2)
        XCTAssertGreaterThan(running.label, first, "the time runs")
        attach(app, "FL_F2_1 first sleep · sr")
    }

    // MARK: - FL_F2_2 Choices

    /// FL_F2_2: on a clean install feeding is mixed. The pad offers left, right and the bottle with nothing chosen
    /// for the parent and no claim about a last side, in both languages, and closing it saves nothing.
    func testMixedFeedingOffersBothSidesAndABottleWithNothingChosen() {
        let app = launchClean(Self.dayClock)
        let feed = app.buttons["home.action.feed"]
        for (language, pad, sides, bottle) in [
            ("sr", "Hranjenje", ["Leva", "Desna"], "Flašica · "), ("en", "Feed", ["Left", "Right"], "Bottle · "),
        ] {
            if language == "en" { app.buttons["home.header.language"].tap() }
            XCTAssertTrue(waitForLabel(feed, pad))
            feed.tap()
            let choices = ["left", "right", "bottle"].map { app.buttons["home.tray.feed.\($0)"] }
            XCTAssertTrue(choices[0].waitForExistence(timeout: 3), language)
            XCTAssertEqual(choices.prefix(2).map(\.label), sides)
            XCTAssertTrue(choices[2].label.hasPrefix(bottle), choices[2].label)
            XCTAssertFalse(choices.contains(where: \.isSelected), "nothing is chosen for the parent")
            XCTAssertFalse(element(app, "home.tray.feed.lastSide").exists, "no last side before one is known")
            attach(app, "FL_F2_2 mixed feeding · \(language)")
            feed.tap()
            XCTAssertTrue(waitForAbsence(choices[0]))
        }
        XCTAssertTrue(app.staticTexts["home.empty.title"].exists, "looking at the choices saves nothing")
    }

    /// FL_F2_2: only a pad whose tap opens choices has a chevron. It turns down while that tray is open and goes away
    /// while the pad ends a feed.
    func testOnlyPadsThatOpenChoicesShowAChevronAndItTurnsWithTheTray() {
        let app = launchClean(Self.dayClock)
        assertMarks(app, feed: .pointsUp, diaper: .pointsUp)
        for pad in ["feed", "diaper"] {
            let button = app.buttons["home.action.\(pad)"]
            button.tap()
            XCTAssertTrue(element(app, "home.tray.\(pad)").waitForExistence(timeout: 3))
            let isFeed = pad == "feed"
            assertMarks(app, feed: isFeed ? .pointsDown : .pointsUp, diaper: isFeed ? .pointsUp : .pointsDown)
            button.tap()
            XCTAssertTrue(waitForAbsence(element(app, "home.tray.\(pad)")))
        }
        assertMarks(app, feed: .pointsUp, diaper: .pointsUp)

        app.buttons["home.action.feed"].tap()
        let left = app.buttons["home.tray.feed.left"]
        XCTAssertTrue(left.waitForExistence(timeout: 3))
        left.tap()
        XCTAssertTrue(waitForLabel(app.buttons["home.action.feed"], "Završi podoj"))
        assertMarks(app, feed: nil, diaper: .pointsUp)
    }

    /// FL_F2_2: a formula pad saves in one tap and has no chevron. At night the same rule holds.
    func testOneTapPadsShowNoChevron() {
        let formula = launch(["-UITestResetLocalData", "-UITestSeedScenario", "home-empty-formula"] + Self.dayClock)
        XCTAssertEqual(formula.buttons["home.action.feed"].value as? String, "90 ml")
        assertMarks(formula, feed: nil, diaper: .pointsUp)
        attach(formula, "FL_F2_2 formula · sr")
        formula.terminate()

        let nights: [(String, Mark?)] = [("home-populated-dark", .pointsUp), ("home-active-timers-dark", nil)]
        for (scenario, feedMark) in nights {
            let night = launch(["-UITestResetLocalData", "-UITestSeedScenario", scenario] + Self.nightClock)
            assertMarks(night, feed: feedMark, diaper: .pointsUp)
            attach(night, "FL_F2_2 \(scenario) · sr")
            night.terminate()
        }
    }

    /// FL_F2_2 AX5: the stacked pads keep the chevron at their free end. Needs
    /// `xcrun simctl ui <device> content_size accessibility-extra-extra-extra-large`, else it skips.
    func testAX5StackedPadsKeepTheChevron() throws {
        let app = launchClean(Self.dayClock)
        try XCTSkipUnless(padsAreStacked(app), "Needs a genuine AX5 content size on the simulator.")
        assertMarks(app, feed: .pointsUp, diaper: .pointsUp)
        attach(app, "FL_F2_2 AX5 · sr")
    }

    // MARK: - FL_F2_3 A refused first save

    /// FL_F2_3: with a frozen clock the store refuses a sleep that ends when it began. The error shows, nothing claims
    /// a save and the sleep keeps running. Discarding it brings back the empty Home: no entry was made.
    func testRefusedFirstSaveShowsTheErrorAndClaimsNothing() {
        let app = launchClean(Self.dayClock)
        let sleep = app.buttons["home.action.sleep"]
        sleep.tap()
        let pill = app.staticTexts["undo.pill.title"]
        XCTAssertTrue(waitForLabel(pill, "Spavanje, od 14:20"))
        XCTAssertTrue(waitForAbsence(pill, timeout: 8), "the start pill leaves by itself")
        sleep.tap()
        XCTAssertTrue(app.buttons["Zatvori"].waitForExistence(timeout: 5), "the error shows")
        XCTAssertFalse(pill.waitForExistence(timeout: 1.5), "no pill for a refused save")
        XCTAssertFalse(app.buttons["Poništi"].exists)
        XCTAssertEqual(sleep.label, "Završi san", "the sleep keeps running")
        attach(app, "FL_F2_3 refused first save · sr")

        app.buttons["home.timer.sleep.more"].tap()
        let discard = app.buttons["home.timer.sleep.menu.discard"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5))
        discard.tap()
        XCTAssertTrue(
            app.staticTexts["home.empty.title"].waitForExistence(timeout: 5), "without the timer there is no entry")
    }
}

// MARK: - Helpers

extension FirstLightActionsUITests {
    private enum Mark { case pointsUp, pointsDown }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        XCTAssertTrue(app.buttons["home.action.sleep"].waitForExistence(timeout: 12))
        return app
    }

    /// No seed: exactly what a new parent sees.
    private func launchClean(_ clock: [String]) -> XCUIApplication {
        let app = launch(["-UITestResetLocalData"] + clock)
        XCTAssertTrue(app.staticTexts["home.empty.title"].waitForExistence(timeout: 5))
        return app
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func padsAreStacked(_ app: XCUIApplication) -> Bool {
        app.buttons["home.action.feed"].frame.maxY <= app.buttons["home.action.diaper"].frame.minY
    }

    /// Sleep never opens choices, so it never has a chevron.
    private func assertMarks(_ app: XCUIApplication, feed: Mark?, diaper: Mark?, line: UInt = #line) {
        Thread.sleep(forTimeInterval: 0.8)
        let screen = app.screenshot().image
        XCTAssertEqual(mark(on: "feed", in: app, screen: screen), feed, "feed", line: line)
        XCTAssertEqual(mark(on: "diaper", in: app, screen: screen), diaper, "diaper", line: line)
        XCTAssertNil(mark(on: "sleep", in: app, screen: screen), "sleep", line: line)
    }

    /// The chevron is hidden from VoiceOver and so from XCUITest, so it is read from the pixels of the pad's free
    /// corner (stacked: its free end). The tip lies above the ends when it points up, below them when it points down.
    private func mark(on pad: String, in app: XCUIApplication, screen: UIImage) -> Mark? {
        let frame = app.buttons["home.action.\(pad)"].frame
        let box = CGRect(
            x: frame.maxX - (padsAreStacked(app) ? 44 : 27), y: padsAreStacked(app) ? frame.midY - 16 : frame.minY + 7,
            width: padsAreStacked(app) ? 32 : 18, height: padsAreStacked(app) ? 32 : 16)
        let scale = screen.size.width * screen.scale / app.frame.width
        let (width, height) = (Int(box.width * scale), Int(box.height * scale))
        guard
            let crop = screen.cgImage?.cropping(to: box.applying(CGAffineTransform(scaleX: scale, y: scale)).integral),
            let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let pixels = context.data?.assumingMemoryBound(to: UInt8.self)
        else { return nil }
        context.draw(crop, in: CGRect(x: 0, y: 0, width: width, height: height))
        let ink = (0..<width * height).filter { index in
            (0..<3).contains { abs(Int(pixels[index * 4 + $0]) - Int(pixels[$0])) > 50 }
        }
        guard ink.count > 20, let left = ink.map({ $0 % width }).min(), let right = ink.map({ $0 % width }).max()
        else { return nil }
        let isTip = { (index: Int) in abs(index % width - (left + right) / 2) < (right - left) / 4 }
        let averageRow = { (rows: [Int]) in Double(rows.reduce(0) { $0 + $1 / width }) / Double(max(1, rows.count)) }
        return averageRow(ink.filter(isTip)) < averageRow(ink.filter { !isTip($0) }) ? .pointsUp : .pointsDown
    }

    private func waitForLabel(_ element: XCUIElement, _ label: String) -> Bool {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [match], timeout: 6) == .completed
    }

    private func waitForAbsence(_ element: XCUIElement, timeout: TimeInterval = 6) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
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
