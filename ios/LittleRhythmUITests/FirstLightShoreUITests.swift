import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-M1A (`FD #32` Q7, `ADR-043`): the painted shore behind Home. The painting is hidden from
/// VoiceOver, so its colours are read from the screen. Contrast and the look are judged on the stills.
@MainActor
final class FirstLightShoreUITests: XCTestCase {
    private static let dayClock = "2026-11-27T13:20:00Z"
    private static let nightClock = "2026-11-27T02:17:00Z"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// The sky fills the top edge, also under the status bar, and the paper is plain again at the list.
    func testDayShoreFadesIntoThePaperAboveTheList() throws {
        let app = try launch("home-populated-light", Self.dayClock)
        XCTAssertGreaterThan(try paperDistance(app, atY: 4), 20, "painted sky under the status bar")
        let heading = app.staticTexts["Poslednji zapisi"].firstMatch
        XCTAssertLessThanOrEqual(try paperDistance(app, atY: heading.frame.midY), 3, "plain paper behind the list")
    }

    /// The empty Home stands on the same shore and keeps its message, privacy line, import and pads.
    func testEmptyHomeStandsOnTheShoreAndKeepsItsWords() throws {
        let app = try launch("home-empty-light", Self.dayClock)
        XCTAssertGreaterThan(try paperDistance(app, atY: 4), 20, "painted sky under the status bar")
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
        XCTAssertLessThanOrEqual(try paperDistance(app, atY: 4), 3, "no painting at AX5")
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

    /// Largest channel distance from the day paper (`0xFFF7EE`) at the left edge of the screen.
    private func paperDistance(_ app: XCUIApplication, atY: CGFloat) throws -> Int {
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        let spot = try XCTUnwrap(image.cropping(to: CGRect(x: 3 * scale, y: atY * scale, width: 1, height: 1)))
        let context = try XCTUnwrap(
            CGContext(
                data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(spot, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let pixel = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return max(abs(Int(pixel[0]) - 255), abs(Int(pixel[1]) - 247), abs(Int(pixel[2]) - 238))
    }
}
#endif
