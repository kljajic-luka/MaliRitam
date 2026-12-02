import Foundation

#if canImport(XCTest)
import XCTest

/// Measures steady-state Home physical memory with the animated hedgehog rig versus the
/// Reduce Motion static fallback (`XCTMemoryMetric`, spec §7 budget: rig RAM <= 12 MB).
///
/// The `ios-screenshots` workflow parses the resulting `09-mascot-memory.xcresult` metrics
/// via `scripts/ci/check_mascot_memory.py` and fails if
/// `animated_peak_mb - reduce_motion_peak_mb > 12.0`.
@MainActor
final class MascotMemoryUITests: XCTestCase {
    private static let iterationCount = 3
    private static let dwellSeconds: TimeInterval = 2.5

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testHomeAnimatedMascotMemory() {
        measureHomeMemory(extraArguments: [])
    }

    func testHomeReduceMotionBaselineMemory() {
        measureHomeMemory(extraArguments: ["-UIAccessibilityReduceMotionEnabled", "1"])
    }

    private func measureHomeMemory(extraArguments: [String]) {
        let app = XCUIApplication()
        app.launchArguments =
            [
                "-UITestResetLocalData",
                "-UITestSeedScenario", "home-populated-light",
            ] + extraArguments
        app.launch()
        defer { app.terminate() }

        let danasBlock = app.descendants(matching: .any)["home.danas"].firstMatch
        XCTAssertTrue(danasBlock.waitForExistence(timeout: 12))

        let options = XCTMeasureOptions()
        options.iterationCount = Self.iterationCount

        measure(metrics: [XCTMemoryMetric(application: app)], options: options) {
            RunLoop.current.run(until: Date().addingTimeInterval(Self.dwellSeconds))
            XCTAssertTrue(danasBlock.exists)
        }
    }
}
#endif
