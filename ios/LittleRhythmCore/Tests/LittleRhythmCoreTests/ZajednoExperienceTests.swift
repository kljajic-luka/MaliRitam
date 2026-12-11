import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Zajedno experience domain, alert policy & fake sync (FD #27)")
struct ZajednoExperienceTests {
    private let zone = SyntheticFixtures.belgradeTZ

    private func sharingState(
        myId: String = "dev-ana",
        myName: String = "Ana",
        partnerId: String = "dev-marko",
        partnerName: String = "Marko",
        syncedAt: Date? = nil
    ) -> ZajednoState {
        .sharing(
            ZajednoShareSummary(
                participants: [
                    ZajednoParticipant(id: myId, displayName: myName, isCurrentDevice: true),
                    ZajednoParticipant(id: partnerId, displayName: partnerName, isCurrentDevice: false),
                ],
                isOwner: true,
                lastSyncedAtUtc: syncedAt
            )
        )
    }

    @Test("Alert policy: all 4 toggles default off and fire only when opted in while sharing")
    func alertPolicyDefaultsAndOptIns() {
        let defaults = ZajednoAlertPreferences()
        #expect(!defaults.sleepStarted && !defaults.sleepEnded && !defaults.feedEnded && !defaults.diaperLogged)
        #expect(!defaults.anyEnabled)

        let now = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 2, minute: 41)
        let sharing = sharingState()

        let events: [ZajednoRemoteChange] = [
            .sleepStarted(startedAtUtc: now, byParticipantId: "dev-marko"),
            .sleepEnded(endedAtUtc: now, durationSec: 3600, byParticipantId: "dev-marko"),
            .feedEnded(endedAtUtc: now, byParticipantId: "dev-marko"),
            .diaperLogged(occurredAtUtc: now, byParticipantId: "dev-marko"),
        ]
        for change in events {
            #expect(
                ZajednoAlertPolicy.decision(
                    for: change,
                    preferences: defaults,
                    currentDeviceId: "dev-ana",
                    state: sharing
                ) == nil
            )
        }

        let onlySleepStart = ZajednoAlertPreferences(sleepStarted: true)
        #expect(
            ZajednoAlertPolicy.decision(
                for: .sleepStarted(startedAtUtc: now, byParticipantId: "dev-marko"),
                preferences: onlySleepStart,
                currentDeviceId: "dev-ana",
                state: sharing
            ) == ZajednoAlertDecision(kind: .sleepStarted, occurredAtUtc: now)
        )
        #expect(
            ZajednoAlertPolicy.decision(
                for: .feedEnded(endedAtUtc: now, byParticipantId: "dev-marko"),
                preferences: onlySleepStart,
                currentDeviceId: "dev-ana",
                state: sharing
            ) == nil
        )
    }

    @Test("Alert policy: each opted-in partner event resolves expected alert decision")
    func alertPolicyEachPartnerOptIn() {
        let now = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 3, minute: 10)
        let sharing = sharingState()

        #expect(
            ZajednoAlertPolicy.decision(
                for: .sleepEnded(endedAtUtc: now, durationSec: 5400, byParticipantId: "dev-marko"),
                preferences: ZajednoAlertPreferences(sleepEnded: true),
                currentDeviceId: "dev-ana",
                state: sharing
            ) == ZajednoAlertDecision(kind: .sleepEnded, occurredAtUtc: now, durationSeconds: 5400)
        )
        #expect(
            ZajednoAlertPolicy.decision(
                for: .feedEnded(endedAtUtc: now, byParticipantId: "dev-marko"),
                preferences: ZajednoAlertPreferences(feedEnded: true),
                currentDeviceId: "dev-ana",
                state: sharing
            ) == ZajednoAlertDecision(kind: .feedEnded, occurredAtUtc: now)
        )
        #expect(
            ZajednoAlertPolicy.decision(
                for: .diaperLogged(occurredAtUtc: now, byParticipantId: "dev-marko"),
                preferences: ZajednoAlertPreferences(diaperLogged: true),
                currentDeviceId: "dev-ana",
                state: sharing
            ) == ZajednoAlertDecision(kind: .diaperLogged, occurredAtUtc: now)
        )
    }

    @Test("Alert policy: never fires when off/waiting/unavailable, on self actions, or on hugs/merges")
    func alertPolicySuppressions() {
        let allOn = ZajednoAlertPreferences(
            sleepStarted: true,
            sleepEnded: true,
            feedEnded: true,
            diaperLogged: true
        )
        let now = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 3, minute: 10)
        let sharing = sharingState()

        let nonSharingStates: [ZajednoState] = [.off, .waitingForPartner, .unavailable(.noICloudAccount)]
        for nonSharing in nonSharingStates {
            let decision = ZajednoAlertPolicy.decision(
                for: .sleepStarted(startedAtUtc: now, byParticipantId: "dev-marko"),
                preferences: allOn,
                currentDeviceId: "dev-ana",
                state: nonSharing
            )
            #expect(decision == nil)
        }

        let selfDecision = ZajednoAlertPolicy.decision(
            for: .diaperLogged(occurredAtUtc: now, byParticipantId: "dev-ana"),
            preferences: allOn,
            currentDeviceId: "dev-ana",
            state: sharing
        )
        #expect(selfDecision == nil)

        let hug = ZajednoHug(id: UUID(), fromParticipantId: "dev-marko", sentAtUtc: now, seenAtUtc: nil)
        let neverAlertChanges: [ZajednoRemoteChange] = [
            .hugReceived(hug),
            .timerMerged(kind: .sleep, keptStartedAtUtc: now),
            .historyChanged,
        ]
        for ignoredChange in neverAlertChanges {
            let decision = ZajednoAlertPolicy.decision(
                for: ignoredChange,
                preferences: allOn,
                currentDeviceId: "dev-ana",
                state: sharing
            )
            #expect(decision == nil)
        }
    }

    @Test("Author line appears only with 2+ participants, non-empty name, and matching originDeviceId")
    func authorLineResolution() {
        let occurred = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 2, minute: 41)
        let event = BabyEvent(
            occurredAtUtc: occurred,
            enteredTimeZoneId: zone.identifier,
            enteredUtcOffsetSeconds: zone.secondsFromGMT(for: occurred),
            payload: .feed(FeedDetails(method: .breast, breastSide: .left)),
            createdAtUtc: occurred,
            updatedAtUtc: occurred,
            originDeviceId: "dev-marko"
        )

        #expect(ZajednoPresentation.authorLine(for: event, state: .off, timeZone: zone) == nil)
        #expect(ZajednoPresentation.authorLine(for: event, state: .waitingForPartner, timeZone: zone) == nil)

        let singleParticipant = ZajednoState.sharing(
            ZajednoShareSummary(
                participants: [ZajednoParticipant(id: "dev-marko", displayName: "Marko", isCurrentDevice: true)],
                isOwner: true,
                lastSyncedAtUtc: nil
            )
        )
        #expect(ZajednoPresentation.authorLine(for: event, state: singleParticipant, timeZone: zone) == nil)

        let sharing = sharingState()
        #expect(ZajednoPresentation.authorLine(for: event, state: sharing, timeZone: zone) == "Marko · 02:41")

        let blankPartner = sharingState(partnerName: "   \n ")
        #expect(ZajednoPresentation.authorLine(for: event, state: blankPartner, timeZone: zone) == nil)

        var noOrigin = event
        noOrigin.originDeviceId = nil
        #expect(ZajednoPresentation.authorLine(for: noOrigin, state: sharing, timeZone: zone) == nil)
    }

    @Test("Incoming hug resolution picks newest unseen hug from partner")
    func incomingHugSelection() {
        let time1 = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 2, minute: 30)
        let time2 = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 2, minute: 50)
        let time3 = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 2, minute: 55)
        let sharing = sharingState()

        let older = ZajednoHug(id: UUID(), fromParticipantId: "dev-marko", sentAtUtc: time1, seenAtUtc: nil)
        let newest = ZajednoHug(id: UUID(), fromParticipantId: "dev-marko", sentAtUtc: time2, seenAtUtc: nil)
        let alreadySeen = ZajednoHug(id: UUID(), fromParticipantId: "dev-marko", sentAtUtc: time3, seenAtUtc: time3)
        let selfSent = ZajednoHug(id: UUID(), fromParticipantId: "dev-ana", sentAtUtc: time3, seenAtUtc: nil)

        let picked = ZajednoPresentation.latestUnseenIncomingHug(
            hugs: [alreadySeen, older, selfSent, newest],
            state: sharing
        )
        #expect(picked?.id == newest.id)
        #expect(picked?.senderDisplayName == "Marko")
    }

    @Test("Display name sanitization trims whitespace and limits to 32 characters")
    func displayNameSanitization() {
        #expect(ZajednoDisplayName.sanitized("  Ana \n") == "Ana")
        let longName = String(repeating: "A", count: 40)
        #expect(ZajednoDisplayName.sanitized(longName).count == 32)
    }

    @Test("ZajednoFakeSync lifecycle covers invite, partner join, name update, hug, and stop sharing")
    func fakeSyncLifecycle() async throws {
        let joinedAt = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 5, hour: 2, minute: 41)
        let fake = ZajednoFakeSync(
            currentDeviceId: "dev-ana",
            currentDisplayName: "Ana",
            clockNow: { joinedAt }
        )

        #expect(await fake.currentState() == .off)
        try await fake.enable()
        #expect(await fake.currentState() == .waitingForPartner)

        await fake.simulatePartnerJoined(id: "dev-marko", displayName: "Marko", at: joinedAt)
        guard case .sharing(let summary) = await fake.currentState() else {
            Issue.record("Expected sharing state after partner joined")
            return
        }
        #expect(summary.participants.count == 2)

        try await fake.setDisplayName("Ana M.")
        #expect(ZajednoPresentation.currentParticipantName(in: await fake.currentState()) == "Ana M.")

        try await fake.sendHug()
        #expect(await fake.sendHugCallCount == 1)

        await fake.simulateIncomingHug(fromParticipantId: "dev-marko", at: joinedAt)
        let unseenBefore = await fake.unseenHugs()
        #expect(unseenBefore.count == 1)
        try await fake.markHugsSeen(through: joinedAt)
        #expect(await fake.unseenHugs().isEmpty)

        try await fake.stopSharing()
        #expect(await fake.currentState() == .off)
        #expect(await fake.stopSharingCallCount == 1)
    }

    @Test("UserPreferences decodes legacy payloads with Zajedno alerts off and strips alerts in backup")
    func preferencesDecodeAndBackupStrip() throws {
        let legacyJson = Data(
            """
            {"hasCompletedOnboarding":true,"preferredLocale":"sr-Latn"}
            """.utf8
        )
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: legacyJson)
        #expect(decoded.zajednoAlerts == ZajednoAlertPreferences())
        #expect(!decoded.zajednoAlerts.anyEnabled)

        var modified = decoded
        modified.zajednoAlerts = ZajednoAlertPreferences(
            sleepStarted: true,
            sleepEnded: true,
            feedEnded: true,
            diaperLogged: true
        )
        let stripped = modified.strippedForBackup()
        #expect(stripped.zajednoAlerts == ZajednoAlertPreferences())
    }

    @Test("Quiet partner alert notification content matches Spec §2.3 in sr-Latn and en")
    func quietAlertNotificationContent() {
        let sleepStart = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 6, hour: 21, minute: 15)
        let sleepEnd = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 6, hour: 23, minute: 40)
        let feedEnd = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 6, hour: 2, minute: 55)
        let diaper = SyntheticFixtures.date(in: zone, year: 2026, month: 12, day: 6, hour: 3, minute: 10)

        let srStart = ZajednoAlertNotificationContent.build(
            for: ZajednoAlertDecision(kind: .sleepStarted, occurredAtUtc: sleepStart),
            locale: .srLatn,
            timeZone: zone
        )
        #expect(srStart.title == "Zajedno")
        #expect(srStart.body == "San je počeo u 21:15. 🦔")

        let enEnd = ZajednoAlertNotificationContent.build(
            for: ZajednoAlertDecision(kind: .sleepEnded, occurredAtUtc: sleepEnd, durationSeconds: 2 * 3600 + 25 * 60),
            locale: .en,
            timeZone: zone
        )
        #expect(enEnd.title == "Together")
        #expect(enEnd.body == "Sleep ended at 23:40 · 2 h 25 min.")

        let srEnd = ZajednoAlertNotificationContent.build(
            for: ZajednoAlertDecision(kind: .sleepEnded, occurredAtUtc: sleepEnd, durationSeconds: 2 * 3600 + 25 * 60),
            locale: .srLatn,
            timeZone: zone
        )
        #expect(srEnd.body == "San je završen u 23:40 · 2 h 25 min.")

        let enFeed = ZajednoAlertNotificationContent.build(
            for: ZajednoAlertDecision(kind: .feedEnded, occurredAtUtc: feedEnd),
            locale: .en,
            timeZone: zone
        )
        #expect(enFeed.body == "Feed ended at 02:55.")

        let srDiaper = ZajednoAlertNotificationContent.build(
            for: ZajednoAlertDecision(kind: .diaperLogged, occurredAtUtc: diaper),
            locale: .srLatn,
            timeZone: zone
        )
        #expect(srDiaper.body == "Pelena zabeležena u 03:10.")
    }
}
