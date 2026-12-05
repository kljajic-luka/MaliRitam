import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Zajedno Two-Phone SQLite Round-Trip — Enable, Sync, Conflict, Tombstones & Stop")
struct ZajednoTwoPhoneRoundTripTests {
    private let belgrade = SyntheticFixtures.belgradeTZ

    @Test("Owner enable -> partner accept keeps partner local baby untouched and syncs events + notes")
    func ownerEnablePartnerAcceptAndBidirectionalSync() async throws {
        let startTime = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 1, minute: 0)
        let harness = try await TwoPhoneHarness.create(at: startTime, belgrade: belgrade)
        defer { harness.cleanup() }

        _ = try await harness.serviceB.logDiaper(details: DiaperDetails(diaperType: .dirty, note: "Partner private"))
        let babyUpdatedAt = startTime.addingTimeInterval(-86_400 * 14)
        _ = try await harness.storeA.saveBabyProfile(
            BabyProfile(
                id: BabyProfile.defaultBabyId,
                nickname: "Luka",
                birthDateIso: "2026-10-01",
                createdAtUtc: babyUpdatedAt,
                updatedAtUtc: babyUpdatedAt
            )
        )
        _ = try await harness.serviceA.logFeed(
            details: FeedDetails(method: .breast, breastSide: .left, note: "Posle sna"))

        let configA = try await harness.pair(ownerName: "Ana", partnerName: "Marko", at: startTime)
        try await harness.exchange(at: startTime.addingTimeInterval(10))

        let prefsB = try await harness.storeB.loadPreferences()
        #expect(prefsB.hasCompletedOnboarding)
        #expect(prefsB.activeBabyId == configA.sharedBabyId)
        let syncedBabyB = try await harness.storeB.fetchActiveBaby()
        #expect(syncedBabyB.nickname == "Luka")
        #expect(syncedBabyB.birthDateIso == "2026-10-01")
        #expect(try await harness.storeB.fetchActiveEvents(babyId: configA.sharedBabyId).count == 1)
        #expect(try await harness.storeB.fetchActiveEvents(babyId: BabyProfile.defaultBabyId).count == 1)

        harness.clockB.advance(by: 60)
        _ = try await harness.serviceB.logTummyTime(details: TummyTimeDetails(durationMinutes: 8, note: "Na tepihu"))
        try await harness.exchange(at: harness.clockB.now)

        #expect(try await harness.storeA.fetchActiveEvents(babyId: BabyProfile.defaultBabyId).count == 2)
        if case .sharing(let summary) = try await harness.syncA.currentStateSnapshot() {
            #expect(Set(summary.participants.map(\.displayName)) == Set(["Ana", "Marko"]))
        } else {
            Issue.record("Expected .sharing summary with both participants")
        }
    }

    @Test("Hugs deliver unseen on partner and concurrent sleep/feed timers converge to earliest start")
    func hugsAndConcurrentTimersConverge() async throws {
        let startTime = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 3, minute: 0)
        let harness = try await TwoPhoneHarness.create(at: startTime, belgrade: belgrade)
        defer { harness.cleanup() }
        _ = try await harness.pair(ownerName: "Ana", partnerName: "Marko", at: startTime)
        try await harness.exchange(at: startTime)

        _ = try await harness.syncA.createAndEnqueueHug(at: startTime.addingTimeInterval(20))
        _ = try await harness.serviceA.startSleepTimer(startedAtUtc: startTime.addingTimeInterval(60), tags: [.crib])
        harness.clockB.advance(by: 240)
        _ = try await harness.serviceB.startSleepTimer(startedAtUtc: harness.clockB.now, tags: [.contact])
        _ = try await harness.serviceB.startFeedTimer(side: .right)
        _ = try await harness.serviceA.startFeedTimer(side: .left)

        let outcomes = try await harness.exchange(at: harness.clockB.now)
        #expect(try await harness.syncB.unseenHugs().count == 1)
        #expect(try await harness.syncA.unseenHugs().isEmpty)
        try await harness.syncB.markHugsSeen(through: harness.clockB.now, at: harness.clockB.now)
        #expect(try await harness.syncB.unseenHugs().isEmpty)

        let draftA = try #require(try await harness.storeA.fetchActiveSleepDraft())
        let draftB = try #require(try await harness.storeB.fetchActiveSleepDraft())
        #expect(draftA.startedAtUtc == startTime.addingTimeInterval(60))
        #expect(draftB.startedAtUtc == startTime.addingTimeInterval(60))
        #expect(
            outcomes.bApply.changes.contains {
                if case .timerMerged(.sleep, _) = $0 { return true }
                return false
            })
        let feedA = try #require(try await harness.storeA.fetchActiveFeedDraft())
        let feedB = try #require(try await harness.storeB.fetchActiveFeedDraft())
        #expect(feedA.startedAtUtc == startTime)
        #expect(feedB.startedAtUtc == startTime)
        #expect(
            outcomes.bApply.changes.contains {
                if case .timerMerged(.feed, _) = $0 { return true }
                return false
            })
    }

    @Test("Remote delete keeps local tombstone row and D14 stopSharing preserves full copy on both phones")
    func tombstonesAndStopSharingPreserveFullCopy() async throws {
        let startTime = SyntheticFixtures.date(in: belgrade, year: 2026, month: 12, day: 5, hour: 5, minute: 0)
        let harness = try await TwoPhoneHarness.create(at: startTime, belgrade: belgrade)
        defer { harness.cleanup() }
        let configA = try await harness.pair(ownerName: "Ana", partnerName: "Marko", at: startTime)
        try await harness.exchange(at: startTime)

        let feed = try await harness.serviceB.logFeed(details: FeedDetails(method: .bottle, volumeMl: 110))
        _ = try await harness.serviceA.logDiaper(details: DiaperDetails(diaperType: .wet))
        harness.clockB.advance(by: 30)
        let deleted = try await harness.serviceB.deleteEvent(id: feed.id)
        try await harness.exchange(at: harness.clockB.now.addingTimeInterval(5))

        #expect(try await harness.storeA.fetchEvent(id: deleted.id, includeDeleted: false) == nil)
        #expect(try await harness.storeA.fetchEvent(id: deleted.id, includeDeleted: true)?.deletedAtUtc != nil)

        try await harness.syncA.stopSharing(now: harness.clockB.now)
        try await harness.syncB.stopSharing(now: harness.clockB.now)
        #expect(try await harness.syncA.currentStateSnapshot() == .off)
        #expect(try await harness.syncB.currentStateSnapshot() == .off)
        #expect(try await harness.storeA.fetchActiveEvents(babyId: configA.localBabyId).count == 1)
        #expect(try await harness.storeB.fetchActiveEvents(babyId: configA.sharedBabyId).count == 1)
    }
}

private struct TwoPhoneHarness {
    let dirA: URL
    let dirB: URL
    let clockA: SteppingClock
    let clockB: SteppingClock
    let storeA: SQLiteEventStore
    let storeB: SQLiteEventStore
    let serviceA: EventService
    let serviceB: EventService
    let syncA: ZajednoSyncStore
    let syncB: ZajednoSyncStore

    static func create(at now: Date, belgrade: TimeZone) async throws -> TwoPhoneHarness {
        let (dirA, urlA) = SyntheticFixtures.makeTempDatabaseURL()
        let (dirB, urlB) = SyntheticFixtures.makeTempDatabaseURL()
        let clockA = SteppingClock(now: now, timeZone: belgrade)
        let clockB = SteppingClock(now: now, timeZone: belgrade)
        let storeA = try SQLiteEventStore(databaseURL: urlA)
        let storeB = try SQLiteEventStore(databaseURL: urlB)
        return TwoPhoneHarness(
            dirA: dirA,
            dirB: dirB,
            clockA: clockA,
            clockB: clockB,
            storeA: storeA,
            storeB: storeB,
            serviceA: EventService(repository: storeA, clock: clockA),
            serviceB: EventService(repository: storeB, clock: clockB),
            syncA: ZajednoSyncStore(store: storeA),
            syncB: ZajednoSyncStore(store: storeB)
        )
    }

    func pair(ownerName: String, partnerName: String, at now: Date) async throws -> ZajednoSyncConfig {
        try await syncA.setLocalDisplayName(ownerName, at: now)
        let configA = try await syncA.enableAsOwner(zoneName: "ZajednoSharedV1", ownerName: "Owner", now: now)
        try await syncB.setLocalDisplayName(partnerName, at: now)
        _ = try await syncB.acceptShare(
            zoneName: "ZajednoSharedV1",
            ownerName: "Owner",
            sharedBabyId: configA.sharedBabyId,
            now: now
        )
        return configA
    }

    @discardableResult
    func exchange(at now: Date) async throws -> (aApply: ZajednoRemoteApplyOutcome, bApply: ZajednoRemoteApplyOutcome) {
        let aBatches = try await syncA.preparePendingWireBatches(now: now)
        let bBatches = try await syncB.preparePendingWireBatches(now: now)

        let bOutcome = try await syncB.applyRemoteRecords(aBatches.map(\.record), now: now)
        let aOutcome = try await syncA.applyRemoteRecords(bBatches.map(\.record), now: now)

        try await syncA.acknowledgeBatch(opIds: aBatches.flatMap(\.opIds), at: now)
        try await syncB.acknowledgeBatch(opIds: bBatches.flatMap(\.opIds), at: now)

        if !aOutcome.reuploadRecords.isEmpty || !bOutcome.reuploadRecords.isEmpty {
            let aRe = try await syncA.preparePendingWireBatches(now: now)
            let bRe = try await syncB.preparePendingWireBatches(now: now)
            _ = try await syncB.applyRemoteRecords(aRe.map(\.record), now: now)
            _ = try await syncA.applyRemoteRecords(bRe.map(\.record), now: now)
            try await syncA.acknowledgeBatch(opIds: aRe.flatMap(\.opIds), at: now)
            try await syncB.acknowledgeBatch(opIds: bRe.flatMap(\.opIds), at: now)
        }
        return (aOutcome, bOutcome)
    }

    func cleanup() {
        try? FileManager.default.removeItem(at: dirA)
        try? FileManager.default.removeItem(at: dirB)
    }
}

private final class SteppingClock: Clock, @unchecked Sendable {
    private let lock = NSLock()
    private var currentNow: Date
    let timeZone: TimeZone

    init(now: Date, timeZone: TimeZone) {
        self.currentNow = now
        self.timeZone = timeZone
    }

    var now: Date {
        lock.withLock { currentNow }
    }

    func advance(by seconds: TimeInterval) {
        lock.withLock { currentNow = currentNow.addingTimeInterval(seconds) }
    }
}
