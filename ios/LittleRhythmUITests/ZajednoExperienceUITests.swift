import Foundation

#if canImport(XCTest)
import XCTest

/// UI tests for the Zajedno two-phone sharing experience driven by `ZajednoFakeSync` (PR B, FD #27).
@MainActor
final class ZajednoExperienceUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testZajednoInviteAndLeaveFlow() throws {
        let app = launchPopulatedApp(zajednoMode: "off")
        openZajednoSettings(in: app)

        let nameField = app.textFields["zajedno.displayName.field"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Ana\n")

        let inviteButton = app.buttons["zajedno.invite.button"]
        scrollTo(inviteButton, in: app)
        inviteButton.tap()

        let simulateAccept = app.buttons["zajedno.share.simulateAccept"]
        XCTAssertTrue(simulateAccept.waitForExistence(timeout: 5))
        simulateAccept.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Marko").waitForExistence(timeout: 5))

        let stopButton = app.buttons["zajedno.stopSharing.button"]
        scrollTo(stopButton, in: app)
        stopButton.tap()

        let confirmStop = app.alerts.buttons["zajedno.stopSharing.confirm"].firstMatch
        XCTAssertTrue(confirmStop.waitForExistence(timeout: 5))
        confirmStop.tap()

        XCTAssertTrue(app.buttons["zajedno.invite.button"].waitForExistence(timeout: 5))

        let backButton = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(backButton.waitForExistence(timeout: 5))
        backButton.tap()

        let closeButton = app.buttons["Zatvori"]
        XCTAssertTrue(closeButton.waitForExistence(timeout: 5))
        closeButton.tap()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["home.emptyState"].exists)
    }

    func testZajednoWaitingAndDisplayNameSave() throws {
        let app = launchPopulatedApp(zajednoMode: "waiting")
        openZajednoSettings(in: app)

        XCTAssertTrue(elementContaining(in: app, text: "Poziv je spreman").waitForExistence(timeout: 5))

        let nameField = app.textFields["zajedno.displayName.field"]
        scrollTo(nameField, in: app)
        nameField.tap()
        nameField.typeText(" Beba")

        let saveButton = app.buttons["zajedno.displayName.save"]
        scrollTo(saveButton, in: app)
        saveButton.tap()

        let confirmation = elementContaining(in: app, text: "Ime je sačuvano")
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
    }

    func testZajednoIncomingHugSendHugAndAuthorLine() throws {
        let app = launchPopulatedApp(zajednoMode: "hug")

        let hugBanner = app.descendants(matching: .any)["zajedno.hug.received"].firstMatch
        XCTAssertTrue(hugBanner.waitForExistence(timeout: 12))
        XCTAssertTrue(elementContaining(in: app, text: "Marko ti šalje zagrljaj").exists)

        let ackButton = app.buttons["zajedno.hug.acknowledge"]
        XCTAssertTrue(ackButton.waitForExistence(timeout: 5))
        ackButton.tap()
        waitUntilAbsent(hugBanner)

        let authorEntry = elementContaining(in: app, text: "Marko ·")
        XCTAssertTrue(authorEntry.waitForExistence(timeout: 5))

        let sendHugButton = app.buttons["zajedno.hug.send"]
        scrollTo(sendHugButton, in: app)
        sendHugButton.tap()
        XCTAssertTrue(elementContaining(in: app, text: "Zagrljaj je poslat").waitForExistence(timeout: 5))
    }

    func testZajednoTimerConflictNotice() throws {
        let app = launchPopulatedApp(zajednoMode: "conflict")

        let conflictBanner = app.descendants(matching: .any)["zajedno.timerConflict.banner"].firstMatch
        XCTAssertTrue(conflictBanner.waitForExistence(timeout: 12))
        XCTAssertTrue(elementContaining(in: app, text: "San je već pokrenut na drugom telefonu").exists)

        let dismissButton = app.buttons["zajedno.timerConflict.dismiss"]
        XCTAssertTrue(dismissButton.waitForExistence(timeout: 5))
        dismissButton.tap()
        waitUntilAbsent(conflictBanner)
    }

    func testZajednoUnavailableNoICloudExplainer() throws {
        let app = launchPopulatedApp(zajednoMode: "unavailable")
        openZajednoSettings(in: app)

        let card = app.descendants(matching: .any)["zajedno.unavailable.card"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(
            elementContaining(
                in: app,
                text: "Za Zajedno su potrebna oba telefona prijavljena na iCloud."
            )
            .exists
        )
        XCTAssertTrue(app.buttons["zajedno.retry.button"].exists)
    }

    func testZajednoQuietAlertsDefaultOffAndTogglePersist() throws {
        let app = launchPopulatedApp(zajednoMode: "sharing")
        openZajednoSettings(in: app)

        let ids = [
            "zajedno.alerts.sleepStarted",
            "zajedno.alerts.sleepEnded",
            "zajedno.alerts.feedEnded",
            "zajedno.alerts.diaperLogged",
        ]
        for id in ids {
            let toggle = app.switches[id].firstMatch
            scrollTo(toggle, in: app)
            XCTAssertEqual(toggle.value as? String, "0", "Expected \(id) to default OFF")
        }

        let sleepToggle = app.switches["zajedno.alerts.sleepStarted"].firstMatch
        sleepToggle.tap()
        XCTAssertEqual(sleepToggle.value as? String, "1")

        let backButton = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(backButton.waitForExistence(timeout: 5))
        backButton.tap()

        let zajednoRow = app.descendants(matching: .any)["settings.zajedno.row"].firstMatch
        scrollTo(zajednoRow, in: app)
        zajednoRow.tap()

        let reopenedSleepToggle = app.switches["zajedno.alerts.sleepStarted"].firstMatch
        scrollTo(reopenedSleepToggle, in: app)
        XCTAssertEqual(reopenedSleepToggle.value as? String, "1")
    }

    private func launchPopulatedApp(zajednoMode: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData",
            "-UITestSeedScenario", "home-populated-light",
            "-UITestZajednoMode", zajednoMode,
            "-UITestClockISO", "2026-11-30T10:00:00Z",
            "-UITestTimeZone", "Europe/Belgrade",
        ]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 12))
        return app
    }

    private func openZajednoSettings(in app: XCUIApplication) {
        let headerMenu = app.buttons["home.header.menu"]
        XCTAssertTrue(headerMenu.waitForExistence(timeout: 5))
        headerMenu.tap()

        let settingsButton = app.buttons["Podešavanja"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        let zajednoRow = app.descendants(matching: .any)["settings.zajedno.row"].firstMatch
        scrollTo(zajednoRow, in: app)
        zajednoRow.tap()
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews.firstMatch
        var previousMinY = element.exists ? element.frame.minY : CGFloat.nan
        var stalled = 0
        for _ in 0..<18 {
            if element.isHittable { return }
            let swipeUpTarget = scroll.exists ? scroll : app
            if stalled % 2 == 0 {
                swipeUpTarget.swipeUp(velocity: .default)
            } else {
                let start = swipeUpTarget.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.8))
                let end = swipeUpTarget.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.25))
                start.press(forDuration: 0.01, thenDragTo: end)
            }
            let currentMinY = element.exists ? element.frame.minY : CGFloat.nan
            if !previousMinY.isNaN && !currentMinY.isNaN && abs(currentMinY - previousMinY) < 1 {
                stalled += 1
            } else {
                stalled = 0
            }
            previousMinY = currentMinY
        }
        XCTAssertTrue(element.waitForExistence(timeout: 3) && element.isHittable, element.debugDescription)
    }

    private func waitUntilAbsent(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let predicate = NSPredicate(format: "exists == false")
        expectation(for: predicate, evaluatedWith: element)
        waitForExpectations(timeout: timeout)
    }

    private func elementContaining(in app: XCUIApplication, text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
#endif
