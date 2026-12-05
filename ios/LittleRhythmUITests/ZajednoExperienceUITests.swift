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
        scrollIfNeeded(to: inviteButton, in: app)
        XCTAssertTrue(inviteButton.waitForExistence(timeout: 5))
        inviteButton.tap()

        let simulateAccept = app.buttons["zajedno.share.simulateAccept"]
        XCTAssertTrue(simulateAccept.waitForExistence(timeout: 5))
        simulateAccept.tap()

        XCTAssertTrue(elementContaining(in: app, text: "Marko").waitForExistence(timeout: 5))

        let stopButton = app.buttons["zajedno.stopSharing.button"]
        scrollIfNeeded(to: stopButton, in: app)
        XCTAssertTrue(stopButton.waitForExistence(timeout: 5))
        stopButton.tap()

        let confirmStop = app.buttons["zajedno.stopSharing.confirm"]
        XCTAssertTrue(confirmStop.waitForExistence(timeout: 5))
        confirmStop.tap()

        XCTAssertTrue(app.buttons["zajedno.invite.button"].waitForExistence(timeout: 5))

        let closeButton = app.buttons["Zatvori"]
        XCTAssertTrue(closeButton.waitForExistence(timeout: 5))
        closeButton.tap()

        XCTAssertTrue(app.descendants(matching: .any)["home.danas"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["home.emptyState"].exists)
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

        let authorLine = app.descendants(matching: .any)["zajedno.authorLine"].firstMatch
        XCTAssertTrue(authorLine.waitForExistence(timeout: 5))
        XCTAssertTrue(elementContaining(in: app, text: "Marko ·").exists)

        let sendHugButton = app.buttons["zajedno.hug.send"]
        scrollIfNeeded(to: sendHugButton, in: app)
        XCTAssertTrue(sendHugButton.waitForExistence(timeout: 5))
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

    private func launchPopulatedApp(zajednoMode: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-UITestResetLocalData",
            "-UITestSeedScenario", "home-populated-light",
            "-UITestZajednoMode", zajednoMode,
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
        scrollIfNeeded(to: zajednoRow, in: app)
        XCTAssertTrue(zajednoRow.waitForExistence(timeout: 5))
        zajednoRow.tap()
    }

    private func scrollIfNeeded(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.exists || !element.isHittable {
            app.swipeUp()
        }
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
