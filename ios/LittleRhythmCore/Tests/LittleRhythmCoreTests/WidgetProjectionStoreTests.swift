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

    @Test("Enabled projection writes ONLY allowlisted 7 keys without PII, notes, or Care")
    func enabledProjectionWritesStrictAllowlistOnly() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }

        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let clock = TestClock(now: t0)
        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, clock: clock, widgetProjectionStore: widgetStore)

        try await service.saveBabyProfile(BabyProfile(nickname: "SecretBabyName", birthDateIso: "2026-10-01"))
        try await service.savePreferences(UserPreferences(
            optionalBabyNickname: "SecretBabyName",
            preferredLocale: .srLatn,
            homeWidgetEnabled: true
        ))

        _ = try await service.logFeed(
            offset: .minutesAgo(20),
            details: FeedDetails(method: .bottle, bottleContent: .formula, volumeMl: 120, note: "PrivateFeedNote")
        )
        _ = try await service.logDiaper(
            offset: .minutesAgo(10),
            details: DiaperDetails(diaperType: .dirty, stoolNote: .mustard, note: "PrivateDiaperNote")
        )
        _ = try await service.logCompletedSleep(
            startedAtUtc: t0.addingTimeInterval(-7200),
            endedAtUtc: t0.addingTimeInterval(-3600),
            tags: [.crib],
            note: "PrivateSleepNote"
        )
        _ = try await service.logTummyTime(
            offset: .now,
            details: TummyTimeDetails(durationMinutes: 5, note: "PrivateTummyNote")
        )

        #expect(FileManager.default.fileExists(atPath: widgetURL.path))
        let rawData = try Data(contentsOf: widgetURL)
        let rawText = String(decoding: rawData, as: UTF8.self)
        let jsonObject = try JSONSerialization.jsonObject(with: rawData) as? [String: Any]
        let keys = Set(jsonObject?.keys ?? Dictionary<String, Any>().keys)

        let allowlistedKeys: Set<String> = [
            "locale", "babyId", "lastFeedUtc", "lastDiaperUtc",
            "lastCompletedSleepStartUtc", "lastCompletedSleepEndUtc", "updatedAtUtc"
        ]
        #expect(keys == allowlistedKeys)

        for forbidden in [
            "SecretBabyName", "PrivateFeedNote", "PrivateDiaperNote",
            "PrivateSleepNote", "PrivateTummyNote", "2026-10-01",
            "mustard", "crib", "bottle", "formula"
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
}
