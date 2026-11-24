import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("SQLiteEventStore")
struct SQLiteEventStoreTests {
    @Test("File-backed store initializes schema v3 and marks database excluded from backup")
    func schemaMigrationAndBackupExclusionOnFileBackedStore() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(databaseURL: dbURL)
        let version = try await store.schemaVersion()
        #expect(version == 3)

        #if canImport(Darwin)
        let resourceValues = try dbURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(resourceValues.isExcludedFromBackup == true)
        #endif
    }

    @Test("Events, active sleep draft, and preferences survive store reopen")
    func persistenceAcrossReopenForEventsDraftAndPreferences() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let t0 = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 2, minute: 15)
        let feedEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: t0,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )
        let draft = ActiveSleepDraft(
            startedAtUtc: t0.addingTimeInterval(600),
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: SyntheticFixtures.belgradeTZ.secondsFromGMT(for: t0),
            tags: [.crib, .activeTwitchy],
            createdAtUtc: t0.addingTimeInterval(600)
        )
        let prefs = UserPreferences(
            hasCompletedOnboarding: true,
            themePreference: .night,
            autoNightHoursEnabled: true,
            hapticsEnabled: false,
            momNotesEnabled: true,
            sleepLiveActivityEnabled: true,
            optionalBabyNickname: "Malo Sunce",
            includeNicknameInHandoffShare: false,
            preferredLocale: .srLatn
        )

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            try await store.saveNewEvent(feedEvent)
            try await store.saveActiveSleepDraft(draft)
            try await store.savePreferences(prefs)
        }

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        let events = try await reopened.fetchActiveEvents()
        #expect(events.count == 1)
        #expect(events.first == feedEvent)

        let loadedDraft = try await reopened.fetchActiveSleepDraft()
        #expect(loadedDraft == draft)

        let loadedPrefs = try await reopened.loadPreferences()
        #expect(loadedPrefs == prefs)
    }

    @Test("Active sleep commit is atomic and prevents duplicate starts or double stops")
    func atomicActiveSleepCommitAndDoubleStopGuard() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let start = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 1, minute: 0)
        let draft = ActiveSleepDraft(
            startedAtUtc: start,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: start
        )

        try await store.saveActiveSleepDraft(draft)

        await #expect(throws: StorageError.activeSleepAlreadyRunning) {
            try await store.saveActiveSleepDraft(draft)
        }

        await #expect(throws: ValidationError.sleepEndBeforeOrEqualStart) {
            _ = try await store.commitActiveSleep(endedAtUtc: start, newEventId: UUID(), now: start)
        }
        let stillActive = try await store.fetchActiveSleepDraft()
        #expect(stillActive != nil)

        let end = start.addingTimeInterval(3600)
        let committedId = UUID()
        let sleepEvent = try await store.commitActiveSleep(endedAtUtc: end, newEventId: committedId, now: end)
        #expect(sleepEvent.id == committedId)
        #expect(sleepEvent.payload == .sleep(SleepDetails(endedAtUtc: end)))
        let clearedDraft = try await store.fetchActiveSleepDraft()
        #expect(clearedDraft == nil)

        await #expect(throws: StorageError.noActiveSleepDraft) {
            _ = try await store.commitActiveSleep(endedAtUtc: end.addingTimeInterval(60), newEventId: UUID(), now: end)
        }
        let allSleeps = try await store.fetchActiveEvents(kind: .sleep)
        #expect(allSleeps.count == 1)
    }

    @Test("Edit keeps single row, soft-delete/restore updates revision, and erase wipes across reopen")
    func editSoftDeleteRestoreAndEraseAll() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let t0 = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 20, hour: 3, minute: 10)
        let original = SyntheticFixtures.makeEvent(
            occurredAtUtc: t0,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 80))
        )

        let store = try SQLiteEventStore(databaseURL: dbURL)
        try await store.saveNewEvent(original)

        var edited = original
        let tEdited = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 20, hour: 2, minute: 55)
        edited.occurredAtUtc = tEdited
        edited.payload = .feed(FeedDetails(method: .bottle, volumeMl: 95))
        edited.updatedAtUtc = t0.addingTimeInterval(300)

        let savedEdit = try await store.updateEvent(edited)
        #expect(savedEdit.revision == 2)
        let afterEdit = try await store.fetchActiveEvents()
        #expect(afterEdit.count == 1)
        #expect(afterEdit.first?.occurredAtUtc == tEdited)

        let deleted = try await store.softDeleteEvent(id: original.id, at: t0.addingTimeInterval(400))
        #expect(deleted.isDeleted)
        #expect(deleted.revision == 3)
        let activeAfterDelete = try await store.fetchActiveEvents()
        #expect(activeAfterDelete.isEmpty)

        let restored = try await store.restoreEvent(id: original.id, at: t0.addingTimeInterval(410))
        #expect(!restored.isDeleted)
        #expect(restored.revision == 4)
        let activeAfterRestore = try await store.fetchActiveEvents()
        #expect(activeAfterRestore.count == 1)

        try await store.savePreferences(UserPreferences(hasCompletedOnboarding: true, optionalBabyNickname: "Beba"))
        try await store.eraseAllData()

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        let eventsAfterErase = try await reopened.fetchActiveEvents()
        let hiddenEvent = try await reopened.fetchEvent(id: original.id, includeDeleted: true)
        let prefsAfterErase = try await reopened.loadPreferences()
        let babyAfterErase = try await reopened.fetchActiveBaby()
        #expect(eventsAfterErase.isEmpty)
        #expect(hiddenEvent == nil)
        #expect(prefsAfterErase == UserPreferences())
        #expect(babyAfterErase.id == BabyProfile.defaultBabyId)
        #expect(babyAfterErase.nickname == nil)
    }

    @Test("ActiveFeedDraft persists across reopen, prevents duplicate start, and commits atomically")
    func activeFeedDraftPersistenceAndAtomicCommit() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let t0 = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 4, minute: 0)
        let draft = ActiveFeedDraft(
            startedAtUtc: t0,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            activeSide: .left,
            isPaused: false,
            lastResumedAtUtc: t0,
            leftAccumulatedSeconds: 0,
            rightAccumulatedSeconds: 0,
            createdAtUtc: t0
        )

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            try await store.saveActiveFeedDraft(draft)
            await #expect(throws: StorageError.activeFeedAlreadyRunning) {
                try await store.saveActiveFeedDraft(draft)
            }
        }

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        let loadedDraft = try await reopened.fetchActiveFeedDraft()
        #expect(loadedDraft == draft)

        let switched = draft.switchingSide(to: .right, at: t0.addingTimeInterval(120))
        try await reopened.updateActiveFeedDraft(switched)
        let paused = switched.pausing(at: t0.addingTimeInterval(210))
        try await reopened.updateActiveFeedDraft(paused)

        let committed = try await reopened.commitActiveFeed(
            details: FeedDetails(
                method: .breast,
                breastSide: .both,
                leftDurationSeconds: 120,
                rightDurationSeconds: 90,
                endedAtUtc: t0.addingTimeInterval(210),
                note: "Mirno"
            ),
            occurredAtUtc: t0,
            newEventId: UUID(),
            now: t0.addingTimeInterval(210)
        )
        #expect(try await reopened.fetchActiveFeedDraft() == nil)
        if case .feed(let details) = committed.payload {
            #expect(details.leftDurationSeconds == 120)
            #expect(details.rightDurationSeconds == 90)
            #expect(details.breastSide == .both)
            #expect(details.note == "Mirno")
        } else {
            Issue.record("Expected feed payload")
        }
    }

    @Test("BabyProfile and v2 event payloads persist cleanly across reopen")
    func babyProfileAndV2PayloadsPersist() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let t0 = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 9, minute: 0)
        let baby = BabyProfile(
            id: BabyProfile.defaultBabyId,
            nickname: "Zvezda",
            birthDateIso: "2026-10-01",
            manualStage: .month1,
            feedingMode: .breastfeeding,
            volumeUnit: .oz,
            createdAtUtc: t0,
            updatedAtUtc: t0
        )
        let tummy = SyntheticFixtures.makeEvent(
            occurredAtUtc: t0,
            payload: .tummyTime(TummyTimeDetails(durationMinutes: 6, note: "Na prostirci"))
        )
        let diaper = SyntheticFixtures.makeEvent(
            occurredAtUtc: t0.addingTimeInterval(600),
            payload: .diaper(DiaperDetails(diaperType: .dirty, stoolNote: .mustard, note: "Posle podoja"))
        )
        let bottle = BabyEvent(
            occurredAtUtc: t0.addingTimeInterval(1200),
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            payload: .feed(FeedDetails(method: .bottle, bottleContent: .breastMilk, volumeMl: 95, note: "Izdojeno")),
            createdAtUtc: t0,
            updatedAtUtc: t0,
            originDeviceId: "dev-1",
            legacySourceId: "web:feed-1"
        )

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            _ = try await store.saveBabyProfile(baby)
            try await store.saveNewEvent(tummy)
            try await store.saveNewEvent(diaper)
            try await store.saveNewEvent(bottle)
        }

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        let fetchedBaby = try await reopened.fetchActiveBaby()
        #expect(fetchedBaby.id == baby.id)
        #expect(fetchedBaby.nickname == "Zvezda")
        #expect(fetchedBaby.birthDateIso == "2026-10-01")
        #expect(fetchedBaby.manualStage == .month1)
        #expect(fetchedBaby.feedingMode == .breastfeeding)
        #expect(fetchedBaby.volumeUnit == .oz)
        #expect(fetchedBaby.updatedAtUtc == t0)
        let fetchedBottle = try await reopened.fetchEvent(
            byLegacySourceId: "web:feed-1", babyId: BabyProfile.defaultBabyId)
        #expect(fetchedBottle == bottle)
        #expect(try await reopened.fetchActiveEvents().count == 3)
    }

    @Test("Outbox stays empty by default and records atomic outbox_ops when enabled")
    func outboxDormantByDefaultAndAtomicWhenEnabled() async throws {
        let t0 = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let event = SyntheticFixtures.makeEvent(occurredAtUtc: t0, payload: .diaper(DiaperDetails(diaperType: .wet)))

        let defaultStore = try SQLiteEventStore(inMemory: true)
        try await defaultStore.saveNewEvent(event)
        #expect(try await defaultStore.fetchPendingOutboxOps().isEmpty)

        let outboxStore = try SQLiteEventStore(inMemory: true, recordOutboxMutations: true)
        try await outboxStore.saveNewEvent(event)
        _ = try await outboxStore.softDeleteEvent(id: event.id, at: t0.addingTimeInterval(60))
        let ops = try await outboxStore.fetchPendingOutboxOps()
        #expect(ops.count == 2)
        #expect(ops[0].opKind == .upsert)
        #expect(ops[1].opKind == .softDelete)
    }
}
