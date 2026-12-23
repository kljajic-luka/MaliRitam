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

    /// FL_R2_1: both facts stand as numbers, each beside its count so far, and `Zašto?` opens and closes the rule.
    func testBothFactsStandAsNumbersBesideTheirCounts() {
        launch("ritam-weeks")
        XCTAssertEqual(
            app.staticTexts["ritam.weekCompare.range"].label, "Ova nedelja 14.–20. dec, prošla nedelja 7.–13. dec")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, 3 h 36 min, zabeleženo 5 od 6 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, 3 h 12 min, zabeleženo 6 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, 3 od 5, zabeleženo 5 od 6 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, 2 od 6, zabeleženo 6 od 7 večeri")
        XCTAssertFalse(fact("sleep.leftOut").exists)
        XCTAssertFalse(fact("evenings.leftOut").exists)
        attach("FL_R2_1 both weeks")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(whyLines.label.contains("ova nedelja 5 od 6 · prošla nedelja 6 od 7"), whyLines.label)
        XCTAssertFalse(whyLines.label.contains("30%"), whyLines.label)
        attach("FL_R2_1 why")
        why.tap()
        XCTAssertTrue(whyLines.waitForNonExistence(timeout: 3))
    }

    /// FL_R2_2: exactly 30% more entries per night still compares. The evenings, with no feeds, are left out alone.
    func testThirtyPercentStillComparesAndSparseEveningsAreLeftOutAlone() {
        launch("ritam-weeks-edge")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, 4 h, zabeleženo 5 od 6 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, 3 h, zabeleženo 5 od 7 noći")
        XCTAssertFalse(fact("sleep.leftOut").exists)
        XCTAssertEqual(
            fact("evenings.leftOut").label,
            "Nema dovoljno uporedivih večeri za poređenje ove dve nedelje.")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, zabeleženo 0 od 6 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, zabeleženo 0 od 7 večeri")
        attach("FL_R2_2 evenings left out")
    }

    /// FL_R2_3 + FL_Q3_2: 75% more entries per night leaves sleep out with a short rate-free reason; rates sit behind
    /// `Zašto?`. Evenings still compare, with 7 passed evenings vs 6 passed nights at Sunday 23:00.
    func testMoreThanThirtyPercentLeavesSleepOutAlone() {
        launch("ritam-weeks-shifted", clock: "2026-12-20T22:00:00Z")
        XCTAssertEqual(
            fact("sleep.leftOut").label,
            "Broj unosa po noći sa snom razlikuje se za više od 30%.")
        XCTAssertFalse(fact("sleep.leftOut").label.contains("7,0"), fact("sleep.leftOut").label)
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, zabeleženo 4 od 6 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, zabeleženo 4 od 7 noći")
        XCTAssertFalse(fact("evenings.leftOut").exists)
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, 4 od 4, zabeleženo 4 od 7 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, 1 od 4, zabeleženo 4 od 7 večeri")
        attach("FL_R2_3 sleep left out")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(whyLines.label.contains("ova nedelja 4 od 6 · prošla nedelja 4 od 7"), whyLines.label)
        XCTAssertTrue(whyLines.label.contains("ova nedelja 4 od 7 · prošla nedelja 4 od 7"), whyLines.label)
        XCTAssertTrue(
            whyLines.label.contains(
                "Broj unosa po noći sa snom razlikuje se za više od 30% (ova nedelja: 7,0 · prošla: 4,0)."),
            whyLines.label)
        attach("FL_Q3_sleep_30_why")
    }

    /// FL_Q3_2: 75% more entries per evening leaves evenings out with a short rate-free reason, and both rates stand
    /// behind `Zašto?`, in Serbian Day and English Night.
    func testMoreThanThirtyPercentLeavesEveningsOutAlone() {
        launch("ritam-weeks-shifted-evenings", clock: "2026-12-20T22:00:00Z")
        XCTAssertFalse(fact("sleep.leftOut").exists)
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, 4 h, zabeleženo 4 od 6 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, 3 h, zabeleženo 4 od 7 noći")
        XCTAssertEqual(
            fact("evenings.leftOut").label,
            "Broj unosa po večeri sa hranjenjima razlikuje se za više od 30%.")
        XCTAssertFalse(fact("evenings.leftOut").label.contains("7,0"), fact("evenings.leftOut").label)
        attach("FL_Q3_evenings_30_sr")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(
            whyLines.label.contains(
                "Broj unosa po večeri sa hranjenjima razlikuje se za više od 30% (ova nedelja: 7,0 · prošla: 4,0)."),
            whyLines.label)
        attach("FL_Q3_evenings_30_sr_why")

        launch("ritam-weeks-shifted-evenings-dark-en", clock: "2026-12-20T22:00:00Z")
        XCTAssertEqual(
            fact("evenings.leftOut").label,
            "Logged entries per evening with feeds differ by more than 30%.")
        XCTAssertFalse(fact("evenings.leftOut").label.contains("7.0"), fact("evenings.leftOut").label)
        attach("FL_Q3_evenings_30_night_en")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(
            whyLines.label.contains(
                "Logged entries per evening with feeds differ by more than 30% (this week: 7.0 · the week before: 4.0)."
            ),
            whyLines.label)
        attach("FL_Q3_evenings_30_night_en_why")
    }

    /// FL_R2_4 + FL_Q3_3: on a Friday with all four past nights logged, the running week reads `4 od 4` and the
    /// finished week stays `od 7`.
    func testFewerThanFourNightsLeavesSleepOutWithTheReason() {
        launch("ritam-light", clock: "2026-11-27T13:20:00Z")
        XCTAssertEqual(
            fact("sleep.leftOut").label,
            "Nema dovoljno uporedivih noći za poređenje ove dve nedelje.")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, zabeleženo 4 od 4 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, zabeleženo 2 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, zabeleženo 4 od 4 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, zabeleženo 2 od 7 večeri")
        attach("FL_R2_4 sparse nights")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(whyLines.label.contains("ova nedelja 4 od 4 · prošla nedelja 2 od 7"), whyLines.label)
    }

    /// FL_Q3_3: on a Wednesday with Monday and Tuesday logged, the running week reads `2 od 2` while the finished
    /// week stays `od 7`, and `Zašto?` reads the same numbers.
    func testWednesdayCountsOnlyNightsAndEveningsSoFar() {
        launch("ritam-weeks", clock: "2026-12-16T13:00:00Z")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, zabeleženo 2 od 2 noći")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, zabeleženo 6 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, zabeleženo 2 od 2 večeri")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, zabeleženo 6 od 7 večeri")
        attach("FL_Q3_wednesday_2_of_2")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertTrue(
            whyLines.label.contains(
                "Noći sa zabeleženim snom (najmanje 4 po nedelji): ova nedelja 2 od 2 · "
                    + "prošla nedelja 6 od 7."),
            whyLines.label)
        XCTAssertTrue(
            whyLines.label.contains(
                "Večeri sa zabeleženim hranjenjima (najmanje 4 po nedelji): ova nedelja 2 od 2 · "
                    + "prošla nedelja 6 od 7."),
            whyLines.label)
        attach("FL_Q3_wednesday_why")
    }

    /// FL_Q3_3: on a Monday before any night or evening has passed, neither screen nor `Zašto?` reads `0 od 0` /
    /// `0 of 0`, in Serbian Day and English Night.
    func testMondayNeverReadsZeroOfZero() {
        launch("ritam-weeks", clock: "2026-12-14T10:00:00Z")
        XCTAssertEqual(fact("sleep.current").label, "Ova nedelja, još nije prošla nijedna noć")
        XCTAssertEqual(fact("sleep.previous").label, "Prošla nedelja, zabeleženo 6 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, još nije prošlo nijedno veče")
        XCTAssertEqual(fact("evenings.previous").label, "Prošla nedelja, zabeleženo 6 od 7 večeri")
        attach("FL_Q3_monday_sr")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertFalse(whyLines.label.contains("0 od 0"), whyLines.label)
        XCTAssertTrue(
            whyLines.label.contains("ova nedelja — još nije prošla nijedna noć · prošla nedelja 6 od 7."),
            whyLines.label)
        XCTAssertTrue(
            whyLines.label.contains("ova nedelja — još nije prošlo nijedno veče · prošla nedelja 6 od 7."),
            whyLines.label)
        attach("FL_Q3_monday_sr_why")

        launch("ritam-weeks-dark-en", clock: "2026-12-14T10:00:00Z")
        XCTAssertEqual(fact("sleep.current").label, "This week, no night has passed yet")
        XCTAssertEqual(fact("sleep.previous").label, "The week before, 6 of 7 nights logged")
        XCTAssertEqual(fact("evenings.current").label, "This week, no evening has passed yet")
        XCTAssertEqual(fact("evenings.previous").label, "The week before, 6 of 7 evenings logged")
        attach("FL_Q3_monday_night_en")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertFalse(whyLines.label.contains("0 of 0"), whyLines.label)
        XCTAssertTrue(
            whyLines.label.contains("this week — no night has passed yet · the week before 6 of 7."),
            whyLines.label)
        XCTAssertTrue(
            whyLines.label.contains("this week — no evening has passed yet · the week before 6 of 7."),
            whyLines.label)
        attach("FL_Q3_monday_night_en_why")
    }

    /// FL_R2_5: the Night look in English reads the same facts.
    func testEnglishNightReadsTheSameFacts() {
        launch("ritam-weeks-dark-en")
        XCTAssertEqual(
            app.staticTexts["ritam.weekCompare.range"].label, "This week 14–20 Dec, the week before 7–13 Dec")
        XCTAssertEqual(fact("sleep.current").label, "This week, 3 h 36 min, 5 of 6 nights logged")
        XCTAssertEqual(fact("sleep.previous").label, "The week before, 3 h 12 min, 6 of 7 nights logged")
        XCTAssertEqual(fact("evenings.current").label, "This week, 3 of 5, 5 of 6 evenings logged")
        XCTAssertEqual(fact("evenings.previous").label, "The week before, 2 of 6, 6 of 7 evenings logged")
        attach("FL_R2_5 night English")
    }

    /// FL_R2_6 AX5: the two weeks stand under each other, whole, and `Zašto?` keeps its size and fits the width.
    func testLargestTextStacksTheWeeksAndKeepsEveryCount() throws {
        launch("ritam-weeks")
        let current = fact("sleep.current")
        let previous = fact("sleep.previous")
        try XCTSkipIf(previous.frame.minY < current.frame.maxY - 1, "Needs an accessibility text size")
        XCTAssertEqual(current.label, "Ova nedelja, 3 h 36 min, zabeleženo 5 od 6 noći")
        XCTAssertEqual(previous.label, "Prošla nedelja, 3 h 12 min, zabeleženo 6 od 7 noći")
        XCTAssertEqual(fact("evenings.current").label, "Ova nedelja, 3 od 5, zabeleženo 5 od 6 večeri")
        for name in ["sleep.current", "sleep.previous", "evenings.current", "evenings.previous"] {
            XCTAssertGreaterThanOrEqual(fact(name).frame.minX, 0, name)
            XCTAssertLessThanOrEqual(fact(name).frame.maxX, app.frame.maxX, name)
        }
        XCTAssertGreaterThanOrEqual(min(why.frame.width, why.frame.height), 43.9)
        attach("FL_R2_6 AX5")

        why.tap()
        XCTAssertTrue(whyLines.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(whyLines.frame.minX, 0)
        XCTAssertLessThanOrEqual(whyLines.frame.maxX, app.frame.maxX)
        attach("FL_R2_6 AX5 why")
        why.tap()
        XCTAssertTrue(whyLines.waitForNonExistence(timeout: 3))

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
