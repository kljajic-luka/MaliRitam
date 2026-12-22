import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-R2 (`FD #32` Q14): the weekly facts in Ritam as numbers beside their counts. The numbers and the
/// rules that hold a comparison back are `WeeklyChangeReport`'s and have package tests. These check what is read.
@MainActor
final class FirstLightRitamWeekUITests: XCTestCase {
    private let app = XCUIApplication()
    private var why: XCUIElement { app.buttons["ritam.weekCompare.why"] }
    private var whyLines: XCUIElement { app.descendants(matching: .any)["ritam.weekCompare.whyLines"].firstMatch }

    private func fact(_ name: String) -> XCUIElement {
        app.descendants(matching: .any)["ritam.week.\(name)"].firstMatch
    }

    /// The clock defaults to Sunday 20 December 2026, 19:04 in Belgrade: the weeks are 14 to 20 and 7 to 13 December.
    private func launch(_ scenario: String, clock: String = "2026-12-20T18:04:00Z") {
        continueAfterFailure = false
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario, "-UITestClockISO", clock,
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        let week = app.buttons["ritam.section.thisWeek"]
        XCTAssertTrue(week.waitForExistence(timeout: 20))
        week.tap()
        XCTAssertTrue(fact("sleep.current").waitForExistence(timeout: 5))
    }

    /// FL_R2_1: both facts stand as numbers, each beside its count, and `Zašto?` opens and closes the rule.
    func testBothFactsStandAsNumbersBesideTheirCounts() {
        launch("ritam-weeks")
        XCTAssertEqual(
            app.staticTexts["ritam.weekCompare.range"].label, "Ova nedelja 14.–20. dec, prošla nedelja 7.–13. dec")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, 3 h 36 min, zabeleženo 5 od 7 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, 3 h 12 min, zabeleženo 6 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, 3 od 5, zabeleženo 5 od 7 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, 2 od 6, zabeleženo 6 od 7 večeri")
        XCTAssertFalse(fact("sleep.leftOut").exists)
        XCTAssertFalse(fact("evenings.leftOut").exists)
        attach("FL_R2_1 both weeks")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(whyLines.label.contains("ova nedelja 5 od 7 · prošla nedelja 6 od 7"), whyLines.label)
        attach("FL_R2_1 why")
        why.tap()
        XCTAssertTrue(whyLines.waitForNonExistence(timeout: 3))
    }

    /// FL_R2_2: exactly 30% more entries per night still compares. The evenings, with no feeds, are left out alone.
    func testThirtyPercentStillComparesAndSparseEveningsAreLeftOutAlone() {
        launch("ritam-weeks-edge")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, 4 h, zabeleženo 5 od 7 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, 3 h, zabeleženo 5 od 7 noći")
        XCTAssertFalse(fact("sleep.leftOut").exists)
        XCTAssertEqual(
            fact("evenings.leftOut").label,
            "Nema dovoljno uporedivih večeri za poređenje ove dve nedelje.")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, zabeleženo 0 od 7 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, zabeleženo 0 od 7 večeri")
        attach("FL_R2_2 evenings left out")
    }

    /// FL_R2_3: 75% more entries per night leaves the sleep out alone, with that reason, and the evenings compare.
    func testMoreThanThirtyPercentLeavesSleepOutAlone() {
        launch("ritam-weeks-shifted", clock: "2026-12-20T22:00:00Z")
        XCTAssertEqual(
            fact("sleep.leftOut").label,
            "Broj unosa po noći sa snom razlikuje se za više od 30% (ova nedelja: 7,0 · prošla: 4,0).")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, zabeleženo 4 od 7 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, zabeleženo 4 od 7 noći")
        XCTAssertFalse(fact("evenings.leftOut").exists)
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, 4 od 4, zabeleženo 4 od 7 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, 1 od 4, zabeleženo 4 od 7 večeri")
        attach("FL_R2_3 sleep left out")
        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(whyLines.label.contains("ova nedelja 4 od 7 · prošla nedelja 4 od 7"), whyLines.label)
    }

    /// FL_R2_4: a week with fewer than four logged nights hides only the sleep numbers and says why.
    func testFewerThanFourNightsLeavesSleepOutWithTheReason() {
        launch("ritam-light", clock: "2026-11-27T13:20:00Z")
        XCTAssertEqual(
            fact("sleep.leftOut").label,
            "Nema dovoljno uporedivih noći za poređenje ove dve nedelje.")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, zabeleženo 4 od 7 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, zabeleženo 2 od 7 noći")
        attach("FL_R2_4 sparse nights")
    }

    /// FL_R2_5: the Night look in English reads the same facts.
    func testEnglishNightReadsTheSameFacts() {
        launch("ritam-weeks-dark-en")
        XCTAssertEqual(
            app.staticTexts["ritam.weekCompare.range"].label, "This week 14–20 Dec, the week before 7–13 Dec")
        XCTAssertEqual(fact("sleep.current").label, "This week, 3 h 36 min, 5 of 7 nights logged")
        XCTAssertEqual(fact("sleep.previous").label, "The week before, 3 h 12 min, 6 of 7 nights logged")
        XCTAssertEqual(fact("evenings.current").label, "This week, 3 of 5, 5 of 7 evenings logged")
        XCTAssertEqual(fact("evenings.previous").label, "The week before, 2 of 6, 6 of 7 evenings logged")
        attach("FL_R2_5 night English")
    }

    /// FL_R2_6 AX5: the two weeks stand under each other, whole, and `Zašto?` keeps its size.
    func testLargestTextStacksTheWeeksAndKeepsEveryCount() throws {
        launch("ritam-weeks")
        let current = fact("sleep.current")
        let previous = fact("sleep.previous")
        try XCTSkipIf(previous.frame.minY < current.frame.maxY - 1, "Needs an accessibility text size")
        XCTAssertEqual(current.label, "Ova nedelja, 3 h 36 min, zabeleženo 5 od 7 noći")
        XCTAssertEqual(previous.label, "Prošla nedelja, 3 h 12 min, zabeleženo 6 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, 3 od 5, zabeleženo 5 od 7 večeri")
        for name in ["sleep.current", "sleep.previous", "evenings.current", "evenings.previous"] {
            XCTAssertGreaterThanOrEqual(fact(name).frame.minX, 0, name)
            XCTAssertLessThanOrEqual(fact(name).frame.maxX, app.frame.maxX, name)
        }
        XCTAssertGreaterThanOrEqual(min(why.frame.width, why.frame.height), 43.9)
        attach("FL_R2_6 AX5")
        app.scrollViews.firstMatch.swipeUp()
        attach("FL_R2_6 AX5 lower")
    }

    private func attach(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
#endif
