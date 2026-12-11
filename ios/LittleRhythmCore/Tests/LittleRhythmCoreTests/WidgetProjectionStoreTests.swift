import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("WidgetProjectionStore")
struct WidgetProjectionStoreTests {
    @Test("Home widget disabled by default produces no WidgetProjection.json")
    func disabledByDefaultProducesNoFile() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, widgetProjectionStore: widgetStore)

        _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
        #expect(!FileManager.default.fileExists(atPath: widgetURL.path))
    }

    @Test("Enabled projection writes ONLY allowlisted keys without PII, notes, or Care")
    func enabledProjectionWritesStrictAllowlistOnly() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let startDate = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let clock = TestClock(now: startDate)
        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, clock: clock, widgetProjectionStore: widgetStore)

        try await service.saveBabyProfile(BabyProfile(nickname: "SecretBabyName", birthDateIso: "2026-10-01"))
        try await service.savePreferences(
            UserPreferences(
                optionalBabyNickname: "SecretBabyName",
                preferredLocale: .srLatn,
                homeWidgetEnabled: true
            ))

        try await logPrivateSampleDay(service: service, startDate: startDate)

        #expect(FileManager.default.fileExists(atPath: widgetURL.path))
        let rawData = try Data(contentsOf: widgetURL)
        let rawText = String(bytes: rawData, encoding: .utf8) ?? ""
        let jsonObject = try JSONSerialization.jsonObject(with: rawData) as? [String: Any]
        let keys = Set(jsonObject?.keys ?? [String: Any]().keys)

        let allowlistedKeys: Set<String> = [
            "locale", "babyId", "lastFeedUtc", "lastDiaperUtc",
            "lastCompletedSleepStartUtc", "lastCompletedSleepEndUtc", "updatedAtUtc",
            // R8b (ADR-036): today's counts; `activeSleepStartedAtUtc` only while a sleep runs.
            "todayStartUtc", "todayFeedCount", "todayDiaperCount", "todayCompletedSleepSeconds",
        ]
        #expect(keys == allowlistedKeys)

        for forbidden in [
            "SecretBabyName", "PrivateFeedNote", "PrivateDiaperNote",
            "PrivateSleepNote", "PrivateTummyNote", "2026-10-01",
            "mustard", "crib", "bottle", "formula",
        ] {
            #expect(!rawText.contains(forbidden))
        }

        let decoded = try await widgetStore.read()
        #expect(decoded?.locale == .srLatn)
        #expect(decoded?.babyId == BabyProfile.defaultBabyId)
        #expect(decoded?.lastFeedUtc != nil)
        #expect(decoded?.lastDiaperUtc != nil)
        #expect(decoded?.lastCompletedSleepStartUtc != nil)
        #expect(decoded?.lastCompletedSleepEndUtc != nil)
        #expect(decoded?.todayFeedCount == 1)
        #expect(decoded?.todayDiaperCount == 1)
        #expect(decoded?.todayCompletedSleepSeconds == 3_600)
    }

    /// One feed, diaper, completed sleep and tummy time, each with private details the widget must never see.
    private func logPrivateSampleDay(service: EventService, startDate: Date) async throws {
        _ = try await service.logFeed(
            offset: .minutesAgo(20),
            details: FeedDetails(method: .bottle, bottleContent: .formula, volumeMl: 120, note: "PrivateFeedNote")
        )
        _ = try await service.logDiaper(
            offset: .minutesAgo(10),
            details: DiaperDetails(diaperType: .dirty, stoolNote: .mustard, note: "PrivateDiaperNote")
        )
        _ = try await service.logCompletedSleep(
            startedAtUtc: startDate.addingTimeInterval(-7200),
            endedAtUtc: startDate.addingTimeInterval(-3600),
            tags: [.crib],
            note: "PrivateSleepNote"
        )
        _ = try await service.logTummyTime(
            offset: .now,
            details: TummyTimeDetails(durationMinutes: 5, note: "PrivateTummyNote")
        )
    }

    @Test("R8b: running sleep start is projected and cleared on stop; counts exclude the running part")
    func runningSleepProjection() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let startDate = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 13, minute: 20)
        let clock = TestClock(now: startDate)
        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, clock: clock, widgetProjectionStore: widgetStore)
        try await service.savePreferences(UserPreferences(homeWidgetEnabled: true))

        _ = try await service.startSleepTimer()
        let running = try await widgetStore.read()
        #expect(running?.activeSleepStartedAtUtc == startDate)
        #expect(running?.todayCompletedSleepSeconds == nil)
        #expect(running?.todayStartUtc != nil)

        clock.setNow(startDate.addingTimeInterval(42 * 60))
        _ = try await service.stopSleepTimer()
        let stopped = try await widgetStore.read()
        #expect(stopped?.activeSleepStartedAtUtc == nil)
        #expect(stopped?.todayCompletedSleepSeconds == 42 * 60)
    }

    @Test("Disabling homeWidgetEnabled or calling eraseAllData immediately deletes WidgetProjection.json")
    func immediateWipeOnDisableOrErase() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, widgetProjectionStore: widgetStore)

        try await service.savePreferences(UserPreferences(homeWidgetEnabled: true))
        _ = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .wet))
        #expect(FileManager.default.fileExists(atPath: widgetURL.path))

        // Disable immediately purges
        try await service.savePreferences(UserPreferences(homeWidgetEnabled: false))
        #expect(!FileManager.default.fileExists(atPath: widgetURL.path))

        // Re-enable, then eraseAllData immediately purges
        try await service.savePreferences(UserPreferences(homeWidgetEnabled: true))
        #expect(FileManager.default.fileExists(atPath: widgetURL.path))
        try await service.eraseAllData()
        #expect(!FileManager.default.fileExists(atPath: widgetURL.path))
    }

    @Test("Zajedno sharing projects sanitized sync & hug timestamps without names, notes, or Care")
    func zajednoSharingProjectsSanitizedSyncAndHugOnly() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 6, hour: 2, minute: 41)
        let hugAt = now.addingTimeInterval(60)
        let clock = TestClock(now: now)
        let store = try SQLiteEventStore(inMemory: true)
        let syncStore = ZajednoSyncStore(store: store)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, clock: clock, widgetProjectionStore: widgetStore)

        try await service.savePreferences(
            UserPreferences(
                optionalBabyNickname: "SecretBaby",
                preferredLocale: .srLatn,
                homeWidgetEnabled: true,
                optionalCaregiverName: "SecretAna"
            )
        )

        let sharedBabyId = UUID()
        _ = try await syncStore.acceptShare(
            zoneName: "ZajednoZone",
            ownerName: "Marko",
            sharedBabyId: sharedBabyId,
            now: now
        )
        let hugPayload = ZajednoHugPayload(id: UUID(), fromParticipantId: "partner-dev", sentAtUtc: hugAt)
        let partnerName = ZajednoParticipantNamePayload(
            participantId: "partner-dev",
            displayName: "MarkoSecretName",
            updatedAtUtc: now
        )
        _ = try await syncStore.applyRemoteRecords(
            [
                ZajednoWireRecord(
                    recordName: "participant-partner",
                    content: .participantName(partnerName)
                ),
                ZajednoWireRecord(
                    recordName: "hug-1",
                    content: .hug(hugPayload)
                ),
            ],
            now: hugAt
        )

        try await service.syncWidgetProjection()

        let rawData = try Data(contentsOf: widgetURL)
        let rawText = String(bytes: rawData, encoding: .utf8) ?? ""
        for forbidden in ["SecretBaby", "SecretAna", "Marko", "MarkoSecretName", "partner-dev"] {
            #expect(!rawText.contains(forbidden))
        }

        let projected = try await widgetStore.read()
        #expect(projected?.zajednoSyncedAtUtc == hugAt)
        #expect(projected?.lastPartnerHugAtUtc == hugAt)

        try await syncStore.markHugsSeen(through: hugAt, at: hugAt)
        try await service.syncWidgetProjection()
        let afterAck = try await widgetStore.read()
        #expect(afterAck?.zajednoSyncedAtUtc == hugAt)
        #expect(afterAck?.lastPartnerHugAtUtc == nil)

        try await syncStore.stopSharing(now: hugAt)
        try await service.syncWidgetProjection()
        let afterStop = try await widgetStore.read()
        #expect(afterStop?.zajednoSyncedAtUtc == nil)
        #expect(afterStop?.lastPartnerHugAtUtc == nil)
    }
}
