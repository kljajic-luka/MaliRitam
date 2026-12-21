import Foundation

#if canImport(XCTest)
import XCTest

/// Taps, waits and stills shared by the pill tests.
extension BedsideMomentPillUITests {
    func launch(scenario: String, clock: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestResetLocalData", "-UITestSeedScenario", scenario] + clock
        app.launch()
        return app
    }

    func saveDiaper(_ app: XCUIApplication, _ choice: String) {
        app.buttons["home.action.diaper"].tap()
        let button = app.buttons["home.tray.diaper.\(choice)"]
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.tap()
    }

    func startNursing(_ app: XCUIApplication, _ side: String) {
        app.buttons["home.action.feed"].tap()
        let choice = app.buttons["home.tray.feed.\(side)"]
        XCTAssertTrue(choice.waitForExistence(timeout: 3))
        choice.tap()
    }

    func saveBottle(_ app: XCUIApplication) {
        app.buttons["home.action.feed"].tap()
        let bottle = app.buttons["home.tray.feed.bottle"]
        XCTAssertTrue(bottle.waitForExistence(timeout: 3))
        bottle.tap()
    }

    func pill(_ app: XCUIApplication) -> XCUIElement { app.staticTexts["undo.pill.title"] }

    func waitForPill(_ app: XCUIApplication, _ label: String) -> Bool { waitForLabel(pill(app), label) }

    func waitForPillPrefix(_ app: XCUIApplication, _ prefix: String) -> Bool {
        let predicate = NSPredicate(format: "label BEGINSWITH %@", prefix)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: pill(app))
        return XCTWaiter().wait(for: [expectation], timeout: 5) == .completed
    }

    /// Lets the pill and the check settle before a still.
    func settle() { Thread.sleep(forTimeInterval: 0.5) }

    /// Scrolls a sheet up until the element is reachable. Drags along the margin: a swipe in the middle
    /// would land on the time control and change the time instead.
    func reach(_ target: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 where !(target.exists && target.isHittable) {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.85))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.4))
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        XCTAssertTrue(target.isHittable, target.debugDescription)
    }

    func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    func danasCount(_ app: XCUIApplication, prefix: String) -> Int? {
        let predicate = NSPredicate(format: "label MATCHES[c] %@", "^[0-9]+ \(prefix).*")
        let tile = app.descendants(matching: .any).matching(predicate).firstMatch
        guard tile.waitForExistence(timeout: 3) else { return nil }
        return Int(tile.label.split(separator: " ").first ?? "")
    }

    func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "label == %@", label)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    func waitForAbsence(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
