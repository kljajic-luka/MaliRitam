import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-M1A (`FD #32` Q7, `ADR-043`): the painted shore behind Home. The painting is hidden from
/// VoiceOver, so its light is read from the screen. The look is judged on the stills.
@MainActor
final class FirstLightShoreUITests: XCTestCase {
    private static let dayClock = "2026-11-27T13:20:00Z"
    private static let nightClock = "2026-11-27T02:17:00Z"

    override func setUpWithError() throws { continueAfterFailure = false }

    /// The sky fills the top edge, also under the status bar, and the paper is plain again at the list.
    func testDayShoreFadesIntoThePaperAboveTheList() throws {
        let app = try launch("home-populated-light", Self.dayClock)
        XCTAssertLessThan(try light(app, from: CGPoint(x: 3, y: 4))[0], 0.85, "painted sky under the status bar")
        let list = CGPoint(x: 3, y: app.staticTexts["Poslednji zapisi"].firstMatch.frame.midY)
        XCTAssertGreaterThan(try light(app, from: list)[0], 0.91, "plain paper behind the list")
    }

    /// The empty Home stands on the same shore and keeps its message, privacy line, import and pads.
    func testEmptyHomeStandsOnTheShoreAndKeepsItsWords() throws {
        let app = try launch("home-empty-light", Self.dayClock)
        XCTAssertLessThan(try light(app, from: CGPoint(x: 3, y: 4))[0], 0.85, "painted sky under the status bar")
        let feed = app.buttons["home.action.feed"]
        for name in ["home.empty.title", "home.empty.privacy", "home.empty.import"] {
            let item = app.descendants(matching: .any)[name].firstMatch
            XCTAssertTrue(item.isHittable, name)
            XCTAssertLessThan(item.frame.maxY, feed.frame.minY, "\(name) above the pads")
        }
    }

    /// The hedgehog and `Prikaži sve` use the free night height. The link steps back while the pill stands in its place.
    func testNightLinkRestsAboveThePadsAndMakesRoomForThePill() throws {
        let app = try launch("home-populated-dark", Self.nightClock)
        let link = app.buttons["home.night.showAll"]
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(link.isHittable)
        XCTAssertLessThan(feed.frame.minY - link.frame.maxY, 40, "the link rests just above the pads")
        XCTAssertEqual(link.frame.midX, app.windows.firstMatch.frame.midX, accuracy: 1)

        app.buttons["home.action.diaper"].tap()
        let wet = app.buttons["home.tray.diaper.wet"]
        XCTAssertTrue(wet.waitForExistence(timeout: 3))
        wet.tap()
        XCTAssertTrue(app.buttons["Poništi"].waitForExistence(timeout: 5))
        XCTAssertFalse(link.exists && link.isHittable, "nothing under the pill can be hit")
        app.buttons["Poništi"].tap()
        let back = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: link)
        XCTAssertEqual(XCTWaiter().wait(for: [back], timeout: 6), .completed, "the link is back after the pill")
    }

    /// AX5 has no hedgehog and no painting: large text needs the whole width on plain paper.
    func testLargestTextKeepsPlainPaper() throws {
        let app = try launch("home-populated-light", Self.dayClock, largestText: true)
        XCTAssertGreaterThan(try light(app, from: CGPoint(x: 3, y: 4))[0], 0.91, "no painting at AX5")
    }

    /// The dark look outside night hours puts the small label on the blossoms, and the system's audit misses that.
    /// Letters fill about a quarter of the line, so the brightest background starts right below that quarter.
    func testDarkLookByDayKeepsTheSmallLabelReadable() throws {
        let app = try launch("home-populated-dark", Self.dayClock)
        let hero = app.descendants(matching: .any)["home.hero"].firstMatch.frame
        let line = try light(app, from: hero.origin, size: CGSize(width: hero.width, height: 18))
        let (letters, background) = (line[line.count * 995 / 1000], line[line.count * 3 / 4])
        XCTAssertGreaterThan((letters + 0.05) / (background + 0.05), 5, "4.5:1 plus room for this short measure")
    }

    // MARK: - Helpers

    private func launch(_ scenario: String, _ clock: String, largestText: Bool = false) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData", "-UITestSeedScenario", scenario, "-UITestClockISO", clock,
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 20))
        let stacked = feed.frame.maxY <= app.buttons["home.action.diaper"].frame.minY
        try XCTSkipIf(stacked != largestText, "Runs at \(largestText ? "AX5" : "the standard text size") only")
        Thread.sleep(forTimeInterval: 1.3)
        return app
    }

    /// The light of every pixel in a part of the screen, darkest first (relative luminance: the day paper is 0.94).
    private func light(
        _ app: XCUIApplication, from corner: CGPoint, size: CGSize = CGSize(width: 1, height: 1)
    ) throws -> [Float] {
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        let part = CGRect(origin: corner, size: size).applying(CGAffineTransform(scaleX: scale, y: scale))
        let spot = try XCTUnwrap(image.cropping(to: part))
        let floats = CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        let context = try XCTUnwrap(
            CGContext(
                data: nil, width: spot.width, height: spot.height, bitsPerComponent: 32, bytesPerRow: spot.width * 4,
                space: XCTUnwrap(CGColorSpace(name: CGColorSpace.linearGray)), bitmapInfo: floats))
        context.draw(spot, in: CGRect(x: 0, y: 0, width: spot.width, height: spot.height))
        let pixels = try XCTUnwrap(context.data).assumingMemoryBound(to: Float.self)
        return UnsafeBufferPointer(start: pixels, count: spot.width * spot.height).sorted()
    }
}
#endif
