import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-Z1 (`FD #32`): the day map above the Zapisi list. Marks, clock changes and ties have package tests.
@MainActor
final class FirstLightDayMapUITests: XCTestCase {
    private let app = XCUIApplication()
    private var map: XCUIElement { app.descendants(matching: .any)["zapisi.map"].firstMatch }
    private var day: XCUIElement { app.staticTexts["zapisi.day.title"] }

    /// Zapisi at 14:20 in Belgrade, with two private care entries today and a sleep from 21:30 to 05:45 every night.
    override func setUp() async throws {
        continueAfterFailure = false
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", "zapisi-care-light",
            "-UITestClockISO", "2026-11-27T13:20:00Z", "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        XCTAssertTrue(app.buttons["zapisi.filter.all"].waitForExistence(timeout: 20))
    }

    /// FL_Z1_1 and FL_Z1_2: arrows and scrolling take the map and the list to the same day, and each day counts its
    /// own part of the night.
    func testArrowsAndScrollingMoveTheMapAndTheListTogether() {
        XCTAssertEqual(day.label, "Danas")
        XCTAssertEqual(map.value as? String, "1 hranjenje · 1 pelena · 7 h sna · 6 min na stomaku", "no private care")
        XCTAssertFalse(app.buttons["zapisi.day.newer"].isEnabled)

        app.buttons["zapisi.day.older"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5))
        XCTAssertEqual(map.value as? String, "3 hranjenja · 2 pelene · 10 h 35 min sna · 5 min na stomaku")
        let row = app.staticTexts["zapisi.list.day"].firstMatch
        XCTAssertEqual(row.label, "Juče")
        XCTAssertLessThan(row.frame.minY - map.frame.maxY, 60, "the list starts with the day on the map")

        app.buttons["zapisi.filter.sleep"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5), "a filter keeps the day")
        XCTAssertEqual(map.value as? String, "10 h 35 min sna")
        XCTAssertLessThan(row.frame.minY - map.frame.maxY, 60, "\(row.label)")
        app.buttons["zapisi.filter.all"].tap()

        app.buttons["zapisi.day.newer"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Danas", timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        app.collectionViews.firstMatch.swipeUp()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Juče", timeout: 5), day.label)
    }

    /// FL_Z1_3: private care alone has no map, and its days keep their dates.
    func testPrivateCareFilterHasNoMap() {
        app.scrollViews["zapisi.filters"].swipeLeft()
        app.buttons["zapisi.filter.care"].tap()
        XCTAssertTrue(map.waitForNonExistence(timeout: 5))
        XCTAssertFalse(day.exists)
        XCTAssertTrue(app.staticTexts["Danas, 2 unosa nege"].exists, app.debugDescription)
    }

    func testLargestTextKeepsTheListWithoutAMap() throws {
        try XCTSkipIf(map.exists, "Needs an accessibility text size")
        XCTAssertFalse(day.exists)
        let today = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Danas, 1 hranjenje'"))
        XCTAssertTrue(today.firstMatch.exists, app.debugDescription)
    }
}
#endif
