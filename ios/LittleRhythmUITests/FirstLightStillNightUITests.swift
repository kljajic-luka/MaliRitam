import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-N1 (`FD #32` Q8 and Q18): the night Home stands still, also on touch, under a warm cream clock.
/// The hedgehog and the painting are hidden from VoiceOver, so stillness is read from the screen itself.
@MainActor
final class FirstLightStillNightUITests: XCTestCase {
    private static let nightClock = "2026-11-27T02:17:00Z"
    /// Below the status bar, whose own clock may turn a minute.
    private static let top: CGFloat = 60
    /// Changed colour values that still count as the same picture.
    private static let noise = 100

    override func setUpWithError() throws { continueAfterFailure = false }

    /// Two frames ten seconds apart are the same picture: no breath, no drifting dots, and a tap on the hedgehog
    /// between them changes nothing.
    func testTwoNightFramesTenSecondsApartAreTheSamePicture() throws {
        let app = try launch("home-populated-dark")
        let screen = app.windows.firstMatch.frame
        let all = CGRect(x: 0, y: Self.top, width: screen.width, height: screen.height - Self.top)
        let first = try picture(app, all)
        let hero = app.descendants(matching: .any)["home.hero"].firstMatch.frame
        let link = app.buttons["home.night.showAll"].frame
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: screen.midX, dy: (hero.maxY + link.minY) / 2 + 30)).tap()
        Thread.sleep(forTimeInterval: 10)
        XCTAssertLessThan(changed(first, try picture(app, all)), Self.noise, "changed colour values")
    }

    /// With two timers only their digits run. Everything under the readouts stays the same picture. On the real
    /// clock, because a frozen one stops the digits; the Night look alone makes Home still.
    func testRunningTimersChangeOnlyTheirDigits() throws {
        let app = try launch("home-active-timers-dark", clock: nil)
        let screen = app.windows.firstMatch.frame
        let button = app.descendants(matching: .any)["home.timer.sleep.more"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        let more = button.frame
        let digits = CGRect(x: 0, y: Self.top + 40, width: screen.width, height: more.minY - Self.top - 40)
        let rest = CGRect(x: 0, y: more.maxY, width: screen.width, height: screen.height - more.maxY)
        let (firstDigits, firstRest) = (try picture(app, digits), try picture(app, rest))
        Thread.sleep(forTimeInterval: 10)
        XCTAssertGreaterThan(changed(firstDigits, try picture(app, digits)), 1000, "the timers run")
        XCTAssertLessThan(changed(firstRest, try picture(app, rest)), Self.noise, "changed colour values")
    }

    /// `Prikaži sve` opens the content under the hedgehog. The hedgehog and the painting keep their place.
    func testShowEverythingKeepsTheHedgehogAndThePaintingInPlace() throws {
        let app = try launch("home-populated-dark")
        let screen = app.windows.firstMatch.frame
        let hero = app.descendants(matching: .any)["home.hero"].firstMatch.frame
        let link = app.buttons["home.night.showAll"]
        // Without the trailing edge, where the scroll indicator may flash.
        let all = CGRect(x: 0, y: Self.top, width: screen.width - 12, height: screen.height - Self.top)
        let bare = try picture(app, all)
        link.tap()
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 4))
        Thread.sleep(forTimeInterval: 1.5)
        let opened = try picture(app, all)
        let scene = (top: hero.maxY - Self.top, bottom: link.frame.minY - Self.top)
        XCTAssertGreaterThan(scene.bottom - scene.top, 100, "the hedgehog stands between the clock and the link")
        XCTAssertLessThan(
            changed(bare.rows(scene.top, scene.bottom), opened.rows(scene.top, scene.bottom)), Self.noise,
            "changed colour values")
    }

    /// The open pad keeps its size and only changes shade, and the night clock is the warm cream, readable at 4.5:1.
    func testOpenPadKeepsItsSizeUnderTheCreamClock() throws {
        let app = try launch("home-populated-dark")
        let diaper = app.buttons["home.action.diaper"]
        let closed = diaper.frame
        diaper.tap()
        XCTAssertTrue(app.buttons["home.tray.diaper.wet"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertEqual(diaper.frame.width, closed.width, accuracy: 0.2, "an open pad does not shrink at night")
        diaper.tap()

        let hero = app.descendants(matching: .any)["home.hero"].firstMatch.frame
        let digits = try picture(app, hero)
        let pixels = stride(from: 0, to: digits.bytes.count, by: 4).map {
            Colour(red: digits.bytes[$0], green: digits.bytes[$0 + 1], blue: digits.bytes[$0 + 2])
        }
        let ink = try XCTUnwrap(pixels.max { $0.green < $1.green })
        // Cream `0xEFDDC8` is far warmer than the paper-grey text `0xD2CEC4`; a screenshot shifts each value a little.
        XCTAssertGreaterThan(ink.red, 222)
        XCTAssertGreaterThan(Int(ink.red) - Int(ink.blue), 28)
        let background = try XCTUnwrap(pixels.map(\.light).sorted().dropFirst(pixels.count * 3 / 4).first)
        XCTAssertGreaterThan((ink.light + 0.05) / (background + 0.05), 4.5, "cream on its brightest background")
    }

    // MARK: - Helpers

    private struct Colour {
        let red, green, blue: UInt8

        /// Relative luminance of an sRGB colour (WCAG).
        var light: Double {
            func linear(_ value: UInt8) -> Double {
                let unit = Double(value) / 255
                return unit <= 0.03928 ? unit / 12.92 : pow((unit + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        }
    }

    private struct Picture {
        let bytes: [UInt8]
        let width: Int
        /// Pixels per point: 2.88 on the 375 pt iPhone, so never a whole number.
        let scale: CGFloat

        /// The rows between two heights, in points from the top of this picture.
        func rows(_ start: CGFloat, _ end: CGFloat) -> Picture {
            let row = width * 4
            let part = bytes[(Int(start * scale) * row)..<(Int(end * scale) * row)]
            return Picture(bytes: Array(part), width: width, scale: scale)
        }
    }

    private func launch(_ scenario: String, clock: String? = nightClock) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario]
        if let clock { app.launchArguments += ["-UITestClockISO", clock, "-UITestTimeZone", "Europe/Belgrade"] }
        app.launch()
        let feed = app.buttons["home.action.feed"]
        XCTAssertTrue(feed.waitForExistence(timeout: 20))
        try XCTSkipIf(feed.frame.maxY <= app.buttons["home.action.diaper"].frame.minY, "Standard text size only")
        Thread.sleep(forTimeInterval: 1.5)
        return app
    }

    /// A part of the screen (in points) as sRGB bytes, four per pixel.
    private func picture(_ app: XCUIApplication, _ part: CGRect) throws -> Picture {
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        let scale = CGFloat(image.width) / app.frame.width
        let crop = part.applying(CGAffineTransform(scaleX: scale, y: scale)).integral
        let spot = try XCTUnwrap(image.cropping(to: crop))
        var bytes = [UInt8](repeating: 0, count: spot.width * spot.height * 4)
        let context = try XCTUnwrap(
            CGContext(
                data: &bytes, width: spot.width, height: spot.height, bitsPerComponent: 8, bytesPerRow: spot.width * 4,
                space: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(spot, in: CGRect(x: 0, y: 0, width: spot.width, height: spot.height))
        return Picture(bytes: bytes, width: spot.width, scale: scale)
    }

    /// How many colour values differ by more than screenshot noise. A still screen gives 0; the three small drift
    /// dots alone gave about a thousand.
    private func changed(_ first: Picture, _ second: Picture) -> Int {
        guard first.bytes.count == second.bytes.count, !first.bytes.isEmpty else { return .max }
        return zip(first.bytes, second.bytes).filter { abs(Int($0) - Int($1)) > 3 }.count
    }
}
#endif
