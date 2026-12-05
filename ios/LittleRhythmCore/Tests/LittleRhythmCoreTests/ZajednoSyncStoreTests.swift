import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Zajedno Sync Store — Dormant, Care Isolation & Erase Guarantees")
struct ZajednoSyncStoreTests {
    private let belgrade = SyntheticFixtures.belgradeTZ

    @Test("Fresh store keeps Zajedno dormant, outbox empty, installDeviceId nil, and WAL durability intact")
    func dormantByDefaultSinglePhoneInvariant() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 3, minute: 0)
        let clock = FixedClock(now: now, timeZone: belgrade)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock)
        let careService = CareTherapyService(repository: store, eventRepository: store, clock: clock)
        let syncStore = ZajednoSyncStore(store: store)

        #expect(try await store.schemaVersion() == 3)
        let durability = try await store.durabilityStatus()
        #expect(durability.journalMode.lowercased() == "wal")
        #expect(durability.synchronousMode == 2)
        #expect(try await !syncStore.isEnabled())
        #expect(try await syncStore.currentStateSnapshot() == .off)
        #expect(try await store.loadPreferences().installDeviceId == nil)

        _ = try await service.logFeed(details: FeedDetails(method: .bottle, volumeMl: 90, note: "Local only"))
        _ = try await service.logDiaper(details: DiaperDetails(diaperType: .wet))
        _ = try await service.logTummyTime(details: TummyTimeDetails(durationMinutes: 6))
        _ = try await service.startSleepTimer(tags: [.crib])
        let item = try await careService.createItem(name: "Vitamin D", category: .medication, actionVerb: .giving)
        _ = try await careService.logEntry(itemId: item.id, bypassDuplicateGuard: true)

        #expect(try await store.fetchPendingOutboxOps().isEmpty)
        #expect(try await syncStore.preparePendingWireBatches(now: now).isEmpty)
    }

    @Test("Enabled Zajedno auto-acks and never produces wire records for Dnevna nega care mutations")
    func careMutationsNeverProduceWireRecords() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 8, minute: 0)
        let clock = FixedClock(now: now, timeZone: belgrade)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let syncStore = ZajednoSyncStore(store: store)
        _ = try await syncStore.enableAsOwner(zoneName: "ZajednoSharedV1", ownerName: "Owner", now: now)
        let initial = try await syncStore.preparePendingWireBatches(now: now)
        try await syncStore.acknowledgeBatch(opIds: initial.flatMap(\.opIds), at: now)

        let careService = CareTherapyService(repository: store, eventRepository: store, clock: clock)
        let item = try await careService.createItem(
            name: "Kapi za nos",
            category: .drops,
            actionVerb: .applying,
            pediatricianNote: "Local secret"
        )
        let entry = try await careService.logEntry(
            itemId: item.id,
            note: "Dnevna nega secret",
            bypassDuplicateGuard: true
        )
        _ = try await careService.softDeleteEntry(id: entry.id)

        let rawOps = try await store.fetchPendingOutboxOps()
        #expect(rawOps.contains { $0.entityType == "care_item" })
        #expect(rawOps.contains { $0.entityType == "care_entry" })
        #expect(try await syncStore.peekPendingRecordNames().isEmpty)
        #expect(try await syncStore.preparePendingWireBatches(now: now).isEmpty)
        #expect(try await store.fetchPendingOutboxOps().isEmpty)
    }

    @Test("Reopen preserves outbox recording and eraseAllData wipes all sync metadata and disables outbox")
    func reopenPersistenceAndEraseAllWipe() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 10, minute: 0)

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            let syncStore = ZajednoSyncStore(store: store)
            _ = try await syncStore.enableAsOwner(zoneName: "ZajednoSharedV1", ownerName: "Owner", now: now)
            try await syncStore.setLocalDisplayName("Ana", at: now)
            try await store.saveEngineStateForTest(Data([0x01, 0x02]), at: now)
            _ = try await syncStore.createAndEnqueueHug(at: now)
        }

        let reopenedStore = try SQLiteEventStore(databaseURL: dbURL)
        let reopenedSync = ZajednoSyncStore(store: reopenedStore)
        #expect(await reopenedStore.isOutboxRecordingEnabled())
        #expect(try await reopenedSync.isEnabled())

        try await reopenedStore.markIntentOpApplied(id: UUID(), at: now)
        try await reopenedStore.eraseAllData()

        #expect(await !reopenedStore.isOutboxRecordingEnabled())
        #expect(try await !reopenedSync.isEnabled())
        #expect(try await reopenedSync.currentStateSnapshot() == .off)
        #expect(try await reopenedStore.fetchPendingOutboxOps().isEmpty)
        #expect(try await reopenedSync.loadEngineStateData() == nil)

        let postEraseClock = FixedClock(now: now.addingTimeInterval(60), timeZone: belgrade)
        let postEraseService = EventService(repository: reopenedStore, clock: postEraseClock)
        _ = try await postEraseService.logDiaper(details: DiaperDetails(diaperType: .wet))
        #expect(try await reopenedStore.fetchPendingOutboxOps().isEmpty)
    }

    @Test("stopSharing preserves intent replay keys while clearing only zajedno keys")
    func stopSharingPreservesIntentReplayKeys() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 12, minute: 0)
        let intentId = UUID()
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let syncStore = ZajednoSyncStore(store: store)

        try await store.markIntentOpApplied(id: intentId, at: now)
        _ = try await syncStore.enableAsOwner(zoneName: "ZajednoSharedV1", ownerName: "Owner", now: now)
        try await syncStore.stopSharing(now: now)

        #expect(try await store.hasAppliedIntentOp(id: intentId))
        #expect(try await !syncStore.isEnabled())
        #expect(try await store.fetchPendingOutboxOps().isEmpty)
    }

    @Test("preparePendingWireBatches with allowedRecordNames claims only scoped records and leaves others pending")
    func preparePendingWireBatchesScopedRecordNames() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 13, minute: 0)
        let clock = FixedClock(now: now, timeZone: belgrade)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock)
        let syncStore = ZajednoSyncStore(store: store)
        _ = try await syncStore.enableAsOwner(zoneName: "ZajednoSharedV1", ownerName: "Owner", now: now)
        let seeded = try await syncStore.preparePendingWireBatches(now: now)
        try await syncStore.acknowledgeBatch(opIds: seeded.flatMap(\.opIds), at: now)

        let feedEvent = try await service.logFeed(details: FeedDetails(method: .bottle, volumeMl: 80))
        let diaperEvent = try await service.logDiaper(details: DiaperDetails(diaperType: .wet))

        let feedRecordName = ZajednoWireRecord.eventRecordName(eventId: feedEvent.id)
        let diaperRecordName = ZajednoWireRecord.eventRecordName(eventId: diaperEvent.id)

        let scopedBatches = try await syncStore.preparePendingWireBatches(
            allowedRecordNames: [feedRecordName],
            now: now
        )
        #expect(scopedBatches.map(\.record.recordName) == [feedRecordName])

        let remainingBatches = try await syncStore.preparePendingWireBatches(now: now)
        #expect(remainingBatches.map(\.record.recordName) == [diaperRecordName])
    }

    @Test("Numerous Dnevna nega care ops never starve feed ops, and requeueBatch preserves attemptCount == 0")
    func careOpsNeverStarveFeedOpsAndRequeueResetsCleanly() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 14, minute: 0)
        let clock = FixedClock(now: now, timeZone: belgrade)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock)
        let careService = CareTherapyService(repository: store, eventRepository: store, clock: clock)
        let syncStore = ZajednoSyncStore(store: store)
        _ = try await syncStore.enableAsOwner(zoneName: "ZajednoSharedV1", ownerName: "Owner", now: now)
        let seeded = try await syncStore.preparePendingWireBatches(now: now)
        try await syncStore.acknowledgeBatch(opIds: seeded.flatMap(\.opIds), at: now)

        let item = try await careService.createItem(name: "Kapi", category: .drops, actionVerb: .applying)
        for _ in 0..<50 {
            _ = try await careService.logEntry(
                itemId: item.id,
                bypassDuplicateGuard: true
            )
        }
        let feedEvent = try await service.logFeed(details: FeedDetails(method: .bottle, volumeMl: 95))
        let expectedName = ZajednoWireRecord.eventRecordName(eventId: feedEvent.id)

        let peeked = try await syncStore.peekPendingRecordNames(limit: 40)
        #expect(peeked == [expectedName])

        let batches = try await syncStore.preparePendingWireBatches(limit: 40, now: now)
        #expect(batches.map(\.record.recordName) == [expectedName])

        let opIds = batches.flatMap(\.opIds)
        try await syncStore.requeueBatch(opIds: opIds, at: now)
        let pendingOps = try await store.fetchPendingOutboxOps()
        #expect(pendingOps.count == opIds.count)
        #expect(pendingOps.allSatisfy { $0.attemptCount == 0 })
    }
}

private extension SQLiteEventStore {
    func saveEngineStateForTest(_ data: Data, at now: Date) async throws {
        try await ZajednoSyncStore(store: self).saveEngineStateData(data, at: now)
    }
}
