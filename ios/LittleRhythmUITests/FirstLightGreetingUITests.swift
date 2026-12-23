import Foundation

#if canImport(XCTest)
import XCTest

/// First Light FL-M1B (`FD #32` Q9): the daytime greeting plays once a day and never costs a tap. The hedgehog and the
/// water are hidden from VoiceOver, so they are compared on the screen. Case IDs FL_M1B_1 to FL_M1B_3.
@MainActor
final class FirstLightGreetingUITests: XCTestCase {
    /// The day of the last greeting, set for one launch: this open is then the first of its day.
    private static let firstOpen = ["-mascot.lastGreetingDay", "2026-11-26"]
    /// A share of the hedgehog's column that only another pose changes. Breath and blinks change far less.
    private static let otherPose = 0.06

    override func setUpWithError() throws { continueAfterFailure = false }

    /// FL_M1B_1: the first open of a day stretches and moves nothing else. Later opens show the seated hedgehog.
    func testOnlyTheFirstOpenOfADayStretches() throws {
        for _ in 1...3 {
            // A day of its own, so no earlier run on this Simulator has greeted on it.
            let day = "20\(Int.random(in: 30...89))-05-\(Int.random(in: 10...28))T11:20:00Z"
            // A slow Mac can show Home after the stretch, so that proves nothing yet.
            guard try poseChangeAfterOpening(at: day) > Self.otherPose else { continue }
            for open in 2...3 {
                XCTAssertLessThan(try poseChangeAfterOpening(at: day), Self.otherPose, "open \(open) of the same day")
            }
            return
        }
        XCTFail("the first open of a day did not stretch")
    }

    /// FL_M1B_2: one tap in the middle of the stretch opens the tray at once and ends the stretch. The choice saves
    /// exactly one entry.
    func testATapDuringTheStretchOpensTheTrayAndSavesOnce() throws {
        for _ in 1...3 {
            let app = launch(at: "2026-11-27T13:20:00Z", Self.firstOpen)
            let stretching = try hedgehog()
            app.buttons["home.action.diaper"].tap()
            Thread.sleep(forTimeInterval: 0.4)
            let behindTheTray = try hedgehog()
            let wet = app.buttons["home.tray.diaper.wet"]
            XCTAssertTrue(wet.exists, "the first tap counts, at once")
            Thread.sleep(forTimeInterval: 3)
            // The tray's veil leaves about a third of the contrast.
            let after = change(behindTheTray, try hedgehog(), over: 14)
            XCTAssertLessThan(after, Self.otherPose, "the tap ends the stretch")
            wet.tap()
            XCTAssertTrue(app.staticTexts["undo.pill.title"].waitForExistence(timeout: 5))
            let total = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH '2 mokr'"))
            XCTAssertTrue(total.firstMatch.waitForExistence(timeout: 3), "one more wet diaper, not two")
            Thread.sleep(forTimeInterval: 1.5)
            if change(stretching, try hedgehog()) > Self.otherPose { return }  // The tap was in time.
        }
        XCTFail("no tap landed inside the stretch")
    }

    /// FL_M1B_2: a daytime save sends one ripple over the lake, and then the water is still.
    func testASaveSendsOneRippleAndThenTheWaterIsStill() throws {
        let first = launch(at: "2026-11-27T13:20:00Z", scenario: "home-empty-formula")
        first.buttons["home.action.feed"].tap()
        XCTAssertTrue(first.staticTexts["undo.pill.title"].waitForExistence(timeout: 5))
        // The next bottle, ten minutes later, changes only numbers.
        let app = launch(at: "2026-11-27T13:30:00Z", scenario: nil)
        Thread.sleep(forTimeInterval: 2)
        app.buttons["home.action.feed"].tap()
        let moving = try (0..<6).map { _ in try water() }
        Thread.sleep(forTimeInterval: 2)
        let still = try water()
        XCTAssertGreaterThan(moving.map { change($0, still, over: 6) }.max() ?? 0, 0.005, "a ripple runs")
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(change(try water(), still, over: 6), 0, "nothing is left on the water")
    }

    /// FL_M1B_3: at night, and while a sleep runs, the first open of the day has no stretch.
    func testTheNightAndARunningTimerKeepTheHedgehogStill() throws {
        let night = try poseChangeAfterOpening(
            at: "2026-11-27T02:17:00Z", Self.firstOpen, scenario: "home-populated-dark")
        XCTAssertLessThan(night, Self.otherPose, "night")
        let app = launch(at: "2026-11-27T11:20:00Z")
        app.buttons["home.action.sleep"].tap()
        XCTAssertTrue(app.staticTexts["undo.pill.title"].waitForExistence(timeout: 5))
        let timer = try poseChangeAfterOpening(at: "2026-11-27T13:20:00Z", Self.firstOpen, scenario: nil)
        XCTAssertLessThan(timer, Self.otherPose, "running sleep")
    }

    /// FL_Q4_1: opening the app right after a sleep start plays the curl clip without leaving a faint second curled
    /// hedgehog below the totals during Home's first fade-in.
    func testOpeningRightAfterSleepStartShowsNoSecondCurledHedgehog() throws {
        let first = launch(at: "2026-11-27T13:20:00Z", scenario: "home-populated-light")
        first.buttons["home.action.sleep"].tap()
        XCTAssertTrue(first.staticTexts["undo.pill.title"].waitForExistence(timeout: 5))
        first.terminate()

        // Hold on RootLoadingView so tapping retry enters Home's first appear immediately, without `launch()` waiting
        // past the 0.3 s window.
        let reopened = XCUIApplication()
        reopened.launchArguments = [
            "-UITestClockISO", "2026-11-27T13:20:01Z", "-UITestTimeZone", "Europe/Belgrade",
            "-UITestFirstLoad", "failed",
        ]
        reopened.launch()
        let retry = reopened.buttons["root.loading.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 15))
        retry.tap()

        let deadline = Date().addingTimeInterval(1.2)
        var frames: [XCUIScreenshot] = []
        while Date() < deadline && frames.count < 28 {
            frames.append(XCUIScreen.main.screenshot())
        }

        let danas = reopened.descendants(matching: .any)["home.danas"].firstMatch
        let entries = reopened.staticTexts["Poslednji zapisi"].firstMatch
        XCTAssertTrue(danas.waitForExistence(timeout: 10) && entries.waitForExistence(timeout: 5))
        let screen = reopened.windows.firstMatch.frame
        let top = (danas.frame.maxY + 6) / screen.height
        let bottom = (entries.frame.minY - 6) / screen.height
        XCTAssertGreaterThan(bottom - top, 0.04, "expected calm paper band between totals and Poslednji zapisi")

        var worstShare = 0.0
        var worstIndex = 0
        for (index, shot) in frames.enumerated() {
            let share = try ghostShareInCalmBand(shot, top: top, bottom: bottom)
            if share > worstShare { (worstShare, worstIndex) = (share, index) }
        }
        // Confirm the capture window actually covered Home appearing (not only RootLoadingView).
        let finalSky = try XCTUnwrap(frames.last).image
        XCTAssertGreaterThan(try skyWarmth(finalSky), 15, "capture window did not reach Home")
        let peakIndex = worstShare > 0.02 ? worstIndex : min(2, max(0, frames.count - 1))
        if frames.indices.contains(peakIndex) {
            let proof = XCTAttachment(screenshot: frames[peakIndex])
            proof.name = "FL_Q4_open_after_sleep_peak"
            proof.lifetime = .keepAlways
            add(proof)
        }
        XCTAssertLessThan(
            worstShare, 0.08,
            "second curled hedgehog appeared below totals on frame \(worstIndex)/\(frames.count) (share=\(worstShare))")
    }
}

// MARK: - Helpers

extension FirstLightGreetingUITests {
    /// Without a scenario the records of the launch before stay. Asks once before it waits: waiting costs a second.
    private func launch(at clock: String, _ extra: [String] = [], scenario: String? = "home-populated-light")
        -> XCUIApplication
    {
        let app = XCUIApplication()
        app.launchArguments =
            ["-UITestClockISO", clock, "-UITestTimeZone", "Europe/Belgrade"] + extra
            + (scenario.map { ["-UITestResetLocalData", "-UITestSeedScenario", $0] } ?? [])
        app.launch()
        let pad = app.buttons["home.action.feed"]
        XCTAssertTrue(pad.exists || pad.waitForExistence(timeout: 20))
        return app
    }

    /// How much the hedgehog differs between the first look at Home and the time when every greeting is over.
    private func poseChangeAfterOpening(
        at clock: String, _ extra: [String] = [], scenario: String? = "home-populated-light"
    ) throws -> Double {
        let app = launch(at: clock, extra, scenario: scenario)
        let first = try hedgehog()
        let places = {
            ["home.hero", "home.danas", "home.action.feed"].map { id -> CGRect in
                let element = app.descendants(matching: .any)[id].firstMatch
                return element.exists ? element.frame : .zero
            }
        }
        Thread.sleep(forTimeInterval: 0.4)  // Home's own first fade-in still slides the totals into place.
        let before = places()
        Thread.sleep(forTimeInterval: 4)
        XCTAssertEqual(places(), before, "the words and the pads stay where they are")
        return change(first, try hedgehog())
    }

    private func hedgehog() throws -> [UInt8] { try picture(CGRect(x: 0.33, y: 0.38, width: 0.34, height: 0.27)) }

    /// The lake between the hedgehog and the tree.
    private func water() throws -> [UInt8] { try picture(CGRect(x: 0.67, y: 0.35, width: 0.15, height: 0.15)) }

    /// The share of points whose light differs by more than `limit` of 255.
    private func change(_ one: [UInt8], _ other: [UInt8], over limit: Int = 40) -> Double {
        Double(zip(one, other).filter { abs(Int($0) - Int($1)) > limit }.count) / Double(max(1, one.count))
    }

    /// Red-minus-blue at the top centre: Home's peach sky is warm (> 20); RootLoadingView's paper is near neutral.
    private func skyWarmth(_ screen: UIImage) throws -> Int {
        let image = try XCTUnwrap(screen.cgImage)
        let spot = try XCTUnwrap(
            image.cropping(to: CGRect(x: image.width / 2, y: image.height / 8, width: 1, height: 1)))
        var rgb = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(
            CGContext(
                data: &rgb, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(spot, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Int(rgb[0]) - Int(rgb[2])
    }

    /// Compares the left and right halves of the calm paper strip between totals and `Poslednji zapisi`. Both halves
    /// are uniform paper on a clean open; a ghost curled hedgehog darkens the left half by 15–50 shades.
    private func ghostShareInCalmBand(_ shot: XCUIScreenshot, top: CGFloat, bottom: CGFloat) throws -> Double {
        let left = try greyBand(shot.image, share: CGRect(x: 0.14, y: top, width: 0.24, height: bottom - top))
        let right = try greyBand(shot.image, share: CGRect(x: 0.62, y: top, width: 0.24, height: bottom - top))
        let darker = zip(left, right).filter { Int($1) - Int($0) > 8 }.count
        return Double(darker) / Double(max(1, min(left.count, right.count)))
    }

    /// A part of the screen in grey, one value for each point.
    private func picture(_ share: CGRect) throws -> [UInt8] {
        try greyBand(XCUIScreen.main.screenshot().image, share: share)
    }

    private func greyBand(_ screen: UIImage, share: CGRect) throws -> [UInt8] {
        let image = try XCTUnwrap(screen.cgImage)
        let size = CGAffineTransform(scaleX: CGFloat(image.width), y: CGFloat(image.height))
        let part = try XCTUnwrap(image.cropping(to: share.applying(size).integral))
        let (columns, rows) = (Int(share.width * screen.size.width), Int(share.height * screen.size.height))
        var grey = [UInt8](repeating: 0, count: columns * rows)
        try grey.withUnsafeMutableBytes { bytes in
            let context = try XCTUnwrap(
                CGContext(
                    data: bytes.baseAddress, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns,
                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
            context.interpolationQuality = .high
            context.draw(part, in: CGRect(x: 0, y: 0, width: columns, height: rows))
        }
        return grey
    }
}
#endif
