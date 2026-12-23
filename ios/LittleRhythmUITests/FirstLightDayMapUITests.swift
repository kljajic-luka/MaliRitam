import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-Z1 and FL-Z2 (`FD #32`): the day map above the Zapisi list. Its marks and steps have package tests.
@MainActor
final class FirstLightDayMapUITests: XCTestCase {
    private let app = XCUIApplication()
    private var map: XCUIElement { app.descendants(matching: .any)["zapisi.map"].firstMatch }
    private var day: XCUIElement { app.staticTexts["zapisi.day.title"] }
    private var readout: XCUIElement { app.staticTexts["zapisi.map.readout"] }
    private var earlier: XCUIElement { app.buttons["zapisi.map.earlier"] }
    private var later: XCUIElement { app.buttons["zapisi.map.later"] }

    /// Zapisi at 14:20 in Belgrade, with two private care entries today and a sleep from 21:30 to 05:45 every night.
    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(scenario: String = "zapisi-care-light", clock: String = "2026-11-27T13:20:00Z") {
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario,
            "-UITestClockISO", clock, "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        if scenario == "zapisi-care-light" {
            XCTAssertTrue(app.buttons["zapisi.filter.all"].waitForExistence(timeout: 20))
        } else {
            let tab = app.buttons["primary.tab.history"]
            XCTAssertTrue(tab.waitForExistence(timeout: 20))
            tab.tap()
            XCTAssertTrue(app.buttons["zapisi.filter.all"].waitForExistence(timeout: 10))
        }
    }

    /// FL_Z1_1 and FL_Z1_2: arrows and scrolling take the map and the list to the same day, and each day counts its
    /// own part of the night.
    func testArrowsAndScrollingMoveTheMapAndTheListTogether() {
        launch()
        XCTAssertEqual(day.label, "Danas")
        XCTAssertEqual(map.value as? String, "1 hranjenje · 1 pelena · 7 h sna · 6 min na stomaku", "no private care")
        XCTAssertFalse(app.buttons["zapisi.day.newer"].isEnabled)

        app.buttons["zapisi.day.older"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5))
        XCTAssertEqual(map.value as? String, "3 hranjenja · 2 pelene · 10 h 35 min sna · 5 min na stomaku")
        let row = app.staticTexts["zapisi.list.day"].firstMatch
        XCTAssertEqual(row.label, "Juče")
        XCTAssertLessThan(row.frame.minY - later.frame.maxY, 40, "the list starts with the day on the map")

        app.buttons["zapisi.filter.sleep"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5), "a filter keeps the day")
        XCTAssertEqual(map.value as? String, "10 h 35 min sna")
        XCTAssertLessThan(row.frame.minY - later.frame.maxY, 40, "\(row.label)")
        app.buttons["zapisi.filter.all"].tap()

        app.buttons["zapisi.day.newer"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Danas", timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        app.collectionViews.firstMatch.swipeUp()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5), day.label)
    }

    /// FL_Z1_3: private care alone has no map, and its days keep their dates.
    func testPrivateCareFilterHasNoMap() {
        launch()
        app.scrollViews["zapisi.filters"].swipeLeft()
        app.buttons["zapisi.filter.care"].tap()
        XCTAssertTrue(map.waitForNonExistence(timeout: 5))
        XCTAssertFalse(day.exists)
        XCTAssertTrue(app.staticTexts["Danas, 2 unosa nege"].exists, app.debugDescription)
    }

    func testLargestTextKeepsTheListWithoutAMap() throws {
        launch()
        try XCTSkipIf(map.exists, "Needs an accessibility text size")
        XCTAssertFalse(day.exists)
        let today = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Danas, 1 hranjenje'"))
        XCTAssertTrue(today.firstMatch.exists, app.debugDescription)
    }

    /// FL_Q3_1: empty Zapisi keeps only the painted header hedgehog; the `Još nema zapisa` card keeps its words
    /// without a drawing, by day and at night, in Serbian and in English.
    func testEmptyZapisiKeepsItsWordsWithoutADrawingInTheCard() {
        launch(scenario: "home-empty-light")
        let card = app.descendants(matching: .any)["zapisi.emptyCard"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Još nema zapisa"), card.label)
        XCTAssertTrue(card.label.contains("Još nema sačuvanih zapisa. Dodaj prvi kada ti zatreba."), card.label)
        XCTAssertLessThan(card.frame.height, 130, "a 76 pt drawing in the card would push its height above 170 pt")
        attach("FL_Q3_empty_zapisi_day_sr")

        app.buttons["home.theme.toggle"].tap()
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        XCTAssertLessThan(card.frame.height, 130, "night card stays drawing-free")
        attach("FL_Q3_empty_zapisi_night_sr")

        app.buttons["primary.tab.home"].tap()
        let lang = app.buttons["home.header.language"]
        XCTAssertTrue(lang.waitForExistence(timeout: 5))
        lang.tap()
        app.buttons["primary.tab.history"].tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("No entries yet"), card.label)
        XCTAssertTrue(card.label.contains("No saved records yet. Add one whenever it helps."), card.label)
        XCTAssertLessThan(card.frame.height, 130, "English card stays drawing-free")
        attach("FL_Q3_empty_zapisi_night_en")
    }

    /// FL_Q3_1 AX5: empty Zapisi at the largest text size keeps its words inside the screen width.
    func testLargestTextEmptyZapisiKeepsItsWords() throws {
        launch(scenario: "home-empty-light")
        let stackedTabs =
            app.buttons["primary.tab.history"].frame.minY > app.buttons["primary.tab.home"].frame.maxY - 1
        try XCTSkipIf(!stackedTabs, "Needs an accessibility text size")
        let card = app.descendants(matching: .any)["zapisi.emptyCard"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Još nema zapisa"), card.label)
        XCTAssertGreaterThanOrEqual(card.frame.minX, 0)
        XCTAssertLessThanOrEqual(card.frame.maxX, app.frame.maxX)
        attach("FL_Q3_empty_zapisi_ax5")
    }

    /// FL_Z2_1: a sideways slide picks and reveals the nearest entry and writes nothing. A vertical drag scrolls.
    func testSlidePicksAndRevealsWhileAVerticalDragScrolls() {
        launch()
        app.buttons["zapisi.day.older"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5))
        let heading = app.staticTexts["zapisi.list.day"].firstMatch
        let top = heading.frame.minY
        spot(12, lane: 3).press(forDuration: 0.05, thenDragTo: spot(12, lane: -2))
        XCTAssertLessThan(heading.exists ? heading.frame.minY : 0, top - 30, "the list scrolls")
        XCTAssertFalse(readout.exists, "a vertical drag picks nothing")

        // A slow finger picks like a fast one.
        for (speed, start, end, time) in [(150.0, 6.0, 18.0, "18:45"), (150, 20, 7, "07:30"), (900, 11, 8, "08:05")] {
            spot(start, lane: 2).press(
                forDuration: 0.05, thenDragTo: spot(end, lane: 2.3), withVelocity: .init(speed), thenHoldForDuration: 0)
            assertPickedRowInView(time)
        }
        XCTAssertEqual([readout.label, map.value as? String], Array(repeating: "08:05 · Mokra pelena", count: 2))
        XCTAssertFalse(app.buttons["Vrati"].exists || app.buttons["Poništi"].exists || app.buttons["Sačuvaj"].exists)
        app.buttons["zapisi.day.newer"].tap()
        XCTAssertTrue(readout.waitForNonExistence(timeout: 3), "another day ends the pick")
    }

    /// FL_Z2_2: two entries of 14:20 are both reached, the touched lane wins, and private care is never named.
    func testArrowsReachBothEntriesOfOneMinute() {
        launch()
        app.buttons["primary.tab.home"].tap()
        for (pad, choice) in [("diaper", "home.tray.diaper.wet"), ("feed", "home.tray.feed.bottle")] {
            app.buttons["home.action.\(pad)"].tap()
            XCTAssertTrue(app.buttons[choice].waitForExistence(timeout: 5))
            app.buttons[choice].tap()
            XCTAssertTrue(app.buttons[choice].waitForNonExistence(timeout: 5))
        }
        app.buttons["primary.tab.history"].tap()
        for (lane, words) in [(2.0, "od 2 · Mokra pelena"), (1, "od 2 · Flašica")] {
            spot(14.4, lane: lane).tap()
            XCTAssertTrue(readout.waitForExistence(timeout: 5))
            XCTAssertTrue(readout.label.contains(words), readout.label)
        }
        while later.isEnabled { later.tap() }
        var seen = [readout.label]
        while earlier.isEnabled {
            earlier.tap()
            seen.append(readout.label)
        }
        XCTAssertEqual(seen.map { $0.prefix(5) }, ["14:20", "14:20", "13:55", "13:15", "12:45", "11:05", "21:30"])
    }

    /// FL_Z2_3: the pick stays on its entry through a new time and through Undo, and ends with a delete or a filter.
    func testPickFollowsItsEntryThroughEditDeleteAndUndo() {
        launch()
        spot(13.2, lane: 2).tap()
        XCTAssertTrue(readout.waitForExistence(timeout: 5))
        let moved = readout.label.replacingOccurrences(of: "13:15", with: "14:05")
        row("13:15").tap()
        XCTAssertTrue(app.buttons["-15m"].waitForExistence(timeout: 5))
        app.buttons["-15m"].tap()
        app.buttons["Sačuvaj"].firstMatch.tap()
        XCTAssertTrue(readout.wait(for: \.label, toEqual: moved, timeout: 5), readout.label)
        assertPickedRowInView("14:05")

        row("14:05").swipeLeft()
        app.buttons["Obriši"].firstMatch.tap()
        XCTAssertTrue(readout.waitForNonExistence(timeout: 5), "a deleted entry is not picked")
        app.buttons["Vrati"].firstMatch.tap()
        XCTAssertTrue(readout.waitForExistence(timeout: 5), "Undo brings the pick back")
        XCTAssertEqual(readout.label, moved)
        app.buttons["zapisi.filter.diaper"].tap()
        XCTAssertTrue(readout.waitForNonExistence(timeout: 5), "a filter ends the pick")
    }

    /// At 02:00 a sleep has ended on the new day, and nothing has started on it.
    func testSleepFilterOpensOnTheNewDayAfterMidnight() {
        launch(clock: "2026-11-27T01:00:00Z")
        app.buttons["zapisi.filter.sleep"].tap()
        XCTAssertTrue(app.buttons["zapisi.filter.sleep"].wait(for: \.isSelected, toEqual: true, timeout: 5))
        XCTAssertEqual([day.label, map.value as? String], ["Danas", "1 h 50 min sna"])
        XCTAssertEqual(app.otherElements["zapisi.emptyDay.2026-11-27"].label, "Nijedan san nije počeo ovog dana")
    }

    /// The last row of today lies under the map. Without it yesterday moves there, and the map still shows today.
    func testDeletingARowKeepsTheShownDay() {
        launch()
        let last = row("11:05")
        let start = app.collectionViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        for _ in 0..<12 where !last.exists || abs(last.frame.minY - later.frame.maxY) > 12 {
            let way = last.exists ? min(max(later.frame.maxY - last.frame.minY, -150), 150) : -150
            let end = start.withOffset(CGVector(dx: 0, dy: way))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        last.swipeLeft()
        app.buttons["Obriši"].firstMatch.tap()
        XCTAssertTrue(last.waitForNonExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertLessThan(app.staticTexts["zapisi.list.day"].firstMatch.frame.minY - later.frame.maxY, 40)
        XCTAssertEqual(day.label, "Danas")
    }

    /// FL_Q4_2: when a newer day appears while the list rests at its top, an older pick is cleared instead of staying
    /// tinted, while deleting and undoing today's only entry still restores its pick.
    func testNewerDayAtTopClearsOldPickWhileUndoStillRestoresIt() {
        launch()
        app.buttons["zapisi.filter.diaper"].tap()
        XCTAssertTrue(app.buttons["zapisi.filter.diaper"].wait(for: \.isSelected, toEqual: true, timeout: 5))

        // Deleting today's only diaper drops the top day to Juče; Undo still brings today and its pick back.
        spot(13.2, lane: 0).tap()
        XCTAssertTrue(readout.waitForExistence(timeout: 5) && readout.label.hasPrefix("13:15"), readout.label)
        let todayRow = row("13:15")
        XCTAssertTrue(todayRow.isSelected)
        todayRow.swipeLeft()
        app.buttons["Obriši"].firstMatch.tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5))
        app.buttons["Vrati"].firstMatch.tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Danas", timeout: 5))
        XCTAssertTrue(readout.waitForExistence(timeout: 5) && readout.label.hasPrefix("13:15"), readout.label)
        XCTAssertTrue(todayRow.isSelected, "Undo restores the pick on today's only entry")

        // Now remove today's diaper so Juče becomes the top day while the list rests at its top.
        todayRow.swipeLeft()
        app.buttons["Obriši"].firstMatch.tap()
        XCTAssertTrue(todayRow.waitForNonExistence(timeout: 5))
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5))

        // Pick Juče's 08:05 diaper on the map.
        spot(8.1, lane: 0).tap()
        XCTAssertTrue(readout.waitForExistence(timeout: 5) && readout.label.hasPrefix("08:05"), readout.label)
        let oldPick = row("08:05")
        XCTAssertTrue(oldPick.isSelected, "picked row starts selected")

        // Edit Juče's other diaper (16:10) to Today ("Sada") so a newer day appears at the top of the list.
        let other = row("16:10")
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        other.tap()
        let nowChip = app.buttons["Sada"]
        XCTAssertTrue(nowChip.waitForExistence(timeout: 5))
        nowChip.tap()
        app.buttons["Sačuvaj"].firstMatch.tap()

        XCTAssertTrue(day.wait(for: \.label, toEqual: "Danas", timeout: 5), "map follows the new top day")
        XCTAssertTrue(readout.waitForNonExistence(timeout: 3), "map shows no pick on the new day")
        XCTAssertFalse(oldPick.isSelected, "old pick on yesterday must not stay selected/tinted")
        attach("FL_Q4_zapisi_newer_day_clears_pick")
    }

    /// A place on the map: the lane symbols take the first 32 pt, and each lane is 25 pt high.
    private func spot(_ hour: Double, lane: Double) -> XCUICoordinate {
        map.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 32 + hour / 24 * (map.frame.width - 32), dy: lane * 25 + 12))
    }

    private func row(_ time: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", time)).firstMatch
    }

    private func assertPickedRowInView(_ time: String) {
        XCTAssertTrue(readout.waitForExistence(timeout: 3) && readout.label.hasPrefix(time), readout.debugDescription)
        let row = row(time)
        XCTAssertTrue(row.isSelected && row.isHittable, row.debugDescription)
        XCTAssertGreaterThanOrEqual(row.frame.minY, later.frame.maxY - 1, "below the map")
        XCTAssertLessThanOrEqual(row.frame.maxY, app.buttons["primary.tab.history"].frame.minY + 1, "above the tabs")
    }

    private func attach(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
#endif
