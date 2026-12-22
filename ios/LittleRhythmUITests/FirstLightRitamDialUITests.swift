import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-R1 (`FD #32` Q13, Q17): the Still Water dial. What it counts and the order of its entries have
/// package tests. Every seed here also holds private care entries.
@MainActor
final class FirstLightRitamDialUITests: XCTestCase {
    private let app = XCUIApplication()
    private var ring: XCUIElement { app.descendants(matching: .any)["ritam.clock.ring"].firstMatch }
    private var center: XCUIElement { app.buttons["ritam.clock.centerSummary"] }
    private var day: XCUIElement { app.staticTexts["ritam.day.title"] }
    private var readout: XCUIElement { app.staticTexts["ritam.entry.readout"] }
    private var later: XCUIElement { app.buttons["ritam.entry.later"] }

    /// 14:20 in Belgrade: a night sleep from 21:30 to 05:45, a nap, a diaper and a feed.
    private func launchDay() { launch("ritam-light", clock: "2026-11-27T13:20:00Z") }

    /// 03:08 in Belgrade, so the dial starts at 18:00. One sleep lies inside another.
    private func launchNight() { launch("ritam-dark", clock: "2026-11-27T02:08:00Z") }

    private func launch(_ scenario: String, clock: String) {
        continueAfterFailure = false
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario, "-UITestClockISO", clock,
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        XCTAssertTrue(day.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 0.8)  // The ring draws in once.
    }

    /// FL_R1_1: the arrows reach every entry once, the middle shows it, and a tap there or another day puts it back.
    func testArrowsReachEveryEntryAndTheMiddleGoesBack() {
        launchDay()
        XCTAssertEqual(day.label, "Danas · od ponoći")
        XCTAssertEqual(readout.label, "Prevuci po satu")
        XCTAssertEqual(center.label, "Danas · od ponoći, 7 h sna, 1 hranjenje, 1 pelena", "only today's part counts")
        attach("FL_R1_1 day")
        for (line, spoken) in [
            ("21:30–05:45 · 8 h 15 min", "san, 21:30–05:45, 8 h 15 min"),
            ("11:05–12:20 · 1 h 15 min", "san, 11:05–12:20, 1 h 15 min"),
            ("13:15 · Pelena · Oboje", "pelena, 13:15, Oboje"),
            ("13:55 · Dojenje · desna strana", "hranjenje, 13:55, Dojenje · desna strana"),
        ] {
            later.tap()
            XCTAssertTrue(readout.wait(for: \.label, toEqual: line, timeout: 3), readout.label)
            XCTAssertEqual(center.label, spoken)
            XCTAssertEqual(ring.value as? String, spoken)
            attach("FL_R1_1 \(spoken.prefix(6))")
        }
        XCTAssertFalse(later.isEnabled, "the last entry")
        center.tap()
        XCTAssertTrue(readout.wait(for: \.label, toEqual: "Prevuci po satu", timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["ritam.segments.sheet"].exists)

        later.tap()
        app.buttons["ritam.day.older"].tap()
        XCTAssertTrue(readout.wait(for: \.label, toEqual: "Prevuci po satu", timeout: 3), "another day, no old pick")
        XCTAssertNotEqual(day.label, "Danas · od ponoći")
        app.buttons["ritam.day.newer"].tap()
        XCTAssertTrue(day.wait(for: \.label, toEqual: "Danas · od ponoći", timeout: 3))
        XCTAssertFalse(app.buttons["ritam.day.newer"].isEnabled)
    }

    /// FL_R1_2: a swipe up that starts on the ring scrolls the page and picks nothing. A slide sideways, or a hold and
    /// then a slide, reads the ring and leaves the page where it is.
    func testVerticalSwipeOnTheRingScrollsAndSlidesPick() {
        launchDay()
        let top = ring.frame.minY
        let atThree = onRing(hour: 3)
        atThree.press(forDuration: 0.02, thenDragTo: atThree.withOffset(CGVector(dx: 0, dy: -160)))
        XCTAssertLessThan(ring.frame.minY, top - 80, "the page scrolled")
        XCTAssertEqual(readout.label, "Prevuci po satu", "nothing was picked")
        app.scrollViews.firstMatch.swipeDown()
        XCTAssertTrue(ring.wait(for: \.frame.minY, toEqual: top, timeout: 3))

        let atOne = onRing(hour: 1)
        atOne.press(forDuration: 0.02, thenDragTo: atOne.withOffset(CGVector(dx: 60, dy: 10)))
        XCTAssertTrue(readout.wait(for: \.label, toEqual: "21:30–05:45 · 8 h 15 min", timeout: 3), readout.label)
        XCTAssertEqual(ring.frame.minY, top, accuracy: 1)
        center.tap()
        atThree.press(forDuration: 0.6, thenDragTo: atThree.withOffset(CGVector(dx: 0, dy: -60)))
        XCTAssertTrue(readout.wait(for: \.label, toEqual: "21:30–05:45 · 8 h 15 min", timeout: 3), readout.label)
        XCTAssertEqual(ring.frame.minY, top, accuracy: 1)
    }

    /// FL_R1_3: Tonight counts overlapping sleeps once, shows a sleep over midnight whole, and never names private care.
    func testTonightCountsOverlapsOnceAndNamesNoPrivateCare() {
        launchNight()
        XCTAssertEqual(day.label, "Noćas · od 18:00")
        XCTAssertEqual(center.label, "Noćas · od 18:00, 5 h 28 min sna, 2 hranjenja, 1 pelena")
        attach("FL_R1_3 tonight")
        var lines: [String] = []
        while later.isEnabled, lines.count < 9 {
            later.tap()
            lines.append("\(readout.label) \(center.label) \(ring.value as? String ?? "")")
        }
        XCTAssertEqual(lines.count, 5, "\(lines)")
        XCTAssertTrue(lines[1].hasPrefix("21:30–02:58 · 5 h 28 min"), lines[1])
        for word in ["Vitamin", "krema", "nega"] { XCTAssertFalse(lines.contains { $0.contains(word) }, word) }
    }

    /// FL_R1_4 AX5: the words get the full width with the arrows under them, and an entry's facts stay whole.
    func testLargestTextKeepsTheFactsAndTheArrows() throws {
        launchNight()
        let older = app.buttons["ritam.day.older"]
        try XCTSkipIf(older.frame.minY < day.frame.maxY - 1, "Needs an accessibility text size")
        for _ in 0..<6 where !later.isHittable || later.frame.maxY > 640 { app.scrollViews.firstMatch.swipeUp() }
        later.tap()
        later.tap()
        XCTAssertTrue(readout.wait(for: \.label, toEqual: "21:30–02:58 · 5 h 28 min", timeout: 3), readout.label)
        XCTAssertGreaterThan(readout.frame.height, 80, "two whole lines, not one small one")
        XCTAssertGreaterThanOrEqual(readout.frame.minX, 0)
        XCTAssertLessThanOrEqual(readout.frame.maxX, app.frame.maxX)
        for button in [later, app.buttons["ritam.entry.earlier"]] {
            XCTAssertGreaterThanOrEqual(min(button.frame.width, button.frame.height), 43.9)
        }
        attach("FL_R1_4 AX5")
    }

    private func attach(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    /// A point on the ring's track: midnight on top, clockwise.
    private func onRing(hour: Double) -> XCUICoordinate {
        let angle = hour / 24 * 2 * Double.pi
        return ring.coordinate(withNormalizedOffset: CGVector(dx: 0.5 + 0.35 * sin(angle), dy: 0.5 - 0.35 * cos(angle)))
    }
}
#endif
