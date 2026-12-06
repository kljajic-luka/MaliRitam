import Foundation
import Testing

@testable import LittleRhythmCore

private final class ForgivenessSteppingClock: Clock, @unchecked Sendable {
    var now: Date
    let timeZone: TimeZone
    private let bootSessionId: String
    private var continuousSeconds: Double

    init(now: Date, timeZone: TimeZone, mono: Double = 5_000) {
        self.now = now
        self.timeZone = timeZone
        self.bootSessionId = "boot-craft-006"
        self.continuousSeconds = mono
    }

    func monotonicSample() -> MonotonicSample? {
        MonotonicSample(bootSessionId: bootSessionId, continuousSeconds: continuousSeconds)
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
        continuousSeconds += seconds
    }
}

@Suite("CRAFT-006 — Atomic Resume, Gap Toggle, Note Preservation & Cancel-Resume Restore")
struct CraftForgivenessStorageTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func date(day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: comps))
    }

    @Test("Atomic resumeRecentEventAsTimer for feed skips gap by default and soft-deletes original with outbox")
    func atomicResumeFeedSkipsGapAndSoftDeletesOriginal() async throws {
        let store = try SQLiteEventStore(inMemory: true, recordOutboxMutations: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 3), timeZone: belgrade, mono: 1_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startFeedTimer(side: .right)
        clock.advance(by: 600)
        let saved = try await service.stopFeedTimer(note: "mirno dojenje")

        clock.advance(by: 240)
        let resumed = try await service.resumeRecentEventAsTimer(eventId: saved.id)
        guard case .feed(let draft, let meta) = resumed else {
            Issue.record("Expected resumed feed draft")
            return
        }
        #expect(draft.activeSide == .right && draft.rightAccumulatedSeconds == 600 && draft.leftAccumulatedSeconds == 0)
        #expect(!meta.includeGap && meta.gapSeconds == 240 && meta.gapTargetSide == .right)
        #expect(meta.originalNote == "mirno dojenje" && meta.originalEventId == saved.id)
        #expect(try await store.fetchEvent(id: saved.id, includeDeleted: true)?.isDeleted == true)
        #expect(
            try await store.fetchPendingOutboxOps().contains { $0.entityId == saved.id && $0.opKind == .softDelete })
    }

    @Test("Atomic resumeRecentEventAsTimer for sleep includes gap by default and restores tags")
    func atomicResumeSleepIncludesGapAndRestoresTags() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 1), timeZone: belgrade, mono: 2_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startSleepTimer(tags: [.crib, .activeTwitchy])
        clock.advance(by: 3_600)
        let saved = try await service.stopSleepTimer(note: "dubok san")

        clock.advance(by: 300)
        let resumed = try await service.resumeRecentEventAsTimer(eventId: saved.id)
        guard case .sleep(let draft, let meta) = resumed else {
            Issue.record("Expected resumed sleep draft")
            return
        }
        #expect(draft.startedAtUtc == saved.occurredAtUtc && draft.tags == [.crib, .activeTwitchy])
        #expect(meta.includeGap && meta.gapSeconds == 300 && meta.originalNote == "dubok san")
    }

    @Test("Cancel-resume discard atomically restores originalEvent (deletedAtUtc == nil) and clears metadata")
    func cancelResumeRestoreOnDiscard() async throws {
        let store = try SQLiteEventStore(inMemory: true, recordOutboxMutations: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 2), timeZone: belgrade, mono: 3_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startSleepTimer(tags: [.contact])
        clock.advance(by: 1_800)
        let savedSleep = try await service.stopSleepTimer(note: "u naručju")

        clock.advance(by: 180)
        _ = try await service.resumeRecentEventAsTimer(eventId: savedSleep.id)
        #expect(try await store.fetchEvent(id: savedSleep.id, includeDeleted: false) == nil)

        clock.advance(by: 30)
        let restored = try await service.discardSleepTimer()
        #expect(restored?.id == savedSleep.id && restored?.deletedAtUtc == nil)
        #expect(try await store.fetchActiveSleepDraft() == nil)
        #expect(try await store.loadPreferences().resumedSleepMeta == nil)
        #expect(try await store.fetchEvent(id: savedSleep.id, includeDeleted: false) != nil)
        let outbox = try await store.fetchPendingOutboxOps()
        #expect(outbox.last?.entityId == savedSleep.id && outbox.last?.opKind == .upsert)
    }

    @Test("Note preservation carries forward originalNote when new note is empty and merges safely to 160 chars")
    func notePreservationEmptyAndMergedTruncation() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 3), timeZone: belgrade, mono: 4_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startFeedTimer(side: .left)
        clock.advance(by: 300)
        let feed1 = try await service.stopFeedTimer(note: "originalna beleška")
        clock.advance(by: 120)
        _ = try await service.resumeRecentEventAsTimer(eventId: feed1.id)
        clock.advance(by: 180)
        let stopped1 = try await service.stopFeedTimer(note: nil)
        if case .feed(let details) = stopped1.payload {
            #expect(details.note == "originalna beleška")
        } else {
            Issue.record("Expected feed payload")
        }
        #expect(try await store.loadPreferences().resumedFeedMeta == nil)

        let longOrig = String(repeating: "a", count: 100)
        let longNew = String(repeating: "b", count: 90)
        let merged = ResumedTimerSessionMeta.mergeNotes(originalNote: longOrig, newNote: longNew)
        #expect(merged?.count == EventValidator.maxNoteLength && merged?.hasPrefix("\(longOrig) · ") == true)
    }

    @Test("Lock Screen PendingIntentOps replay preserves originalNote on resumed sleep timer")
    func lockScreenSpoolReplayPreservesOriginalNote() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let spool = PendingIntentSpool(fileURL: tempDir.appendingPathComponent("PendingIntentOps.jsonl"))

        let store = try SQLiteEventStore(inMemory: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 4), timeZone: belgrade, mono: 5_000)
        let service = EventService(repository: store, clock: clock, intentSpool: spool)

        _ = try await service.startSleepTimer()
        clock.advance(by: 1_200)
        let sleepEvent = try await service.stopSleepTimer(note: "tiha noć")
        clock.advance(by: 120)
        _ = try await service.resumeRecentEventAsTimer(eventId: sleepEvent.id)

        clock.advance(by: 300)
        let stopOp = PendingIntentOp(
            kind: .stopSleep,
            queuedAtUtc: clock.now,
            enteredTimeZoneId: belgrade.identifier,
            monotonicSample: clock.monotonicSample()
        )
        try await spool.append(stopOp)
        #expect(try await service.replayPendingIntentSpool() == 1)

        let committed = try await store.fetchEvent(id: stopOp.id, includeDeleted: false)
        if case .sleep(let details) = committed?.payload {
            #expect(details.note == "tiha noć")
        } else {
            Issue.record("Expected committed sleep event from spool replay")
        }
        #expect(try await store.loadPreferences().resumedSleepMeta == nil)
    }

    @Test("Simultaneous resumed sleep + resumed feed store independent metadata and strip to nil for backup")
    func simultaneousResumedTimersAndBackupStripping() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 2), timeZone: belgrade, mono: 6_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startSleepTimer()
        clock.advance(by: 1_200)
        let sleepEvent = try await service.stopSleepTimer(note: "san")
        _ = try await service.startFeedTimer(side: .left)
        clock.advance(by: 600)
        let feedEvent = try await service.stopFeedTimer(note: "podoj")

        clock.advance(by: 120)
        _ = try await service.resumeRecentEventAsTimer(eventId: sleepEvent.id)
        _ = try await service.resumeRecentEventAsTimer(eventId: feedEvent.id)

        let prefs = try await store.loadPreferences()
        #expect(prefs.resumedSleepMeta?.originalEventId == sleepEvent.id)
        #expect(prefs.resumedFeedMeta?.originalEventId == feedEvent.id)

        let strippedData = try JSONEncoder().encode(prefs.strippedForBackup())
        let decodedStripped = try JSONDecoder().decode(UserPreferences.self, from: strippedData)
        #expect(decodedStripped.resumedFeedMeta == nil && decodedStripped.resumedSleepMeta == nil)
        #if canImport(CryptoKit)
        let exportedData = try await JSONBackupCodec.exportBackup(from: store, now: clock.now)
        let preview = try JSONBackupCodec.decodeAndValidate(exportedData, now: clock.now, timeZone: belgrade)
        #expect(
            preview.payload.preferences.resumedFeedMeta == nil && preview.payload.preferences.resumedSleepMeta == nil)
        #endif

        try await store.eraseAllData()
        let wiped = try await store.loadPreferences()
        #expect(wiped.resumedFeedMeta == nil && wiped.resumedSleepMeta == nil)
    }

    @Test("Inline gap toggle for resumed feed adjusts gapTargetSide accumulated seconds atomically")
    func inlineGapToggleForFeed() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 3), timeZone: belgrade, mono: 7_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startFeedTimer(side: .right)
        clock.advance(by: 400)
        let feed = try await service.stopFeedTimer()
        clock.advance(by: 300)
        _ = try await service.resumeRecentEventAsTimer(eventId: feed.id)

        let included = try await service.setResumedTimerGapIncluded(kind: .feed, includeGap: true)
        guard case .feed(let draftOn, let metaOn) = included else {
            Issue.record("Expected feed draft")
            return
        }
        #expect(metaOn.includeGap && draftOn.rightAccumulatedSeconds == 700 && draftOn.leftAccumulatedSeconds == 0)

        let excluded = try await service.setResumedTimerGapIncluded(kind: .feed, includeGap: false)
        guard case .feed(let draftOff, let metaOff) = excluded else {
            Issue.record("Expected feed draft")
            return
        }
        #expect(!metaOff.includeGap && draftOff.rightAccumulatedSeconds == 400)
    }

    @Test("Inline gap toggle for resumed sleep shifts startedAtUtc between originalStartedAtUtc and +gapSeconds")
    func inlineGapToggleForSleep() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let start = try date(day: 26, hour: 1)
        let clock = ForgivenessSteppingClock(now: start, timeZone: belgrade, mono: 8_000)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startSleepTimer()
        clock.advance(by: 1_800)
        let sleep = try await service.stopSleepTimer()
        clock.advance(by: 300)
        _ = try await service.resumeRecentEventAsTimer(eventId: sleep.id)

        let skipped = try await service.setResumedTimerGapIncluded(kind: .sleep, includeGap: false)
        guard case .sleep(let draftOff, let metaOff) = skipped else {
            Issue.record("Expected sleep draft")
            return
        }
        #expect(!metaOff.includeGap && draftOff.startedAtUtc == start.addingTimeInterval(300))

        let includedAgain = try await service.setResumedTimerGapIncluded(kind: .sleep, includeGap: true)
        guard case .sleep(let draftOn, let metaOn) = includedAgain else {
            Issue.record("Expected sleep draft")
            return
        }
        #expect(metaOn.includeGap && draftOn.startedAtUtc == start)
    }

    @Test("InMemoryFallbackRepository supports atomic resume, gap toggle, and cancel-resume restore")
    func inMemoryFallbackResumeLifecycle() async throws {
        let repo = InMemoryFallbackRepository()
        let clock = ForgivenessSteppingClock(now: try date(day: 26, hour: 2), timeZone: belgrade, mono: 9_000)
        let service = EventService(repository: repo, clock: clock)

        _ = try await service.startFeedTimer(side: .left)
        clock.advance(by: 300)
        let saved = try await service.stopFeedTimer(note: "leva strana")
        clock.advance(by: 180)
        _ = try await service.resumeRecentEventAsTimer(eventId: saved.id)
        let toggled = try await service.setResumedTimerGapIncluded(kind: .feed, includeGap: true)
        guard case .feed(let draftWithGap, _) = toggled else {
            Issue.record("Expected feed draft with gap")
            return
        }
        #expect(draftWithGap.leftAccumulatedSeconds == 480)
        let restored = try await service.discardFeedTimer()
        #expect(restored?.id == saved.id && restored?.deletedAtUtc == nil)
    }

    @Test("Remembered UI preferences round-trip and strippedForBackup strips transient sheet choices")
    func rememberedUIPreferencesRoundTripAndStrip() throws {
        var prefs = UserPreferences(
            lastBottleContent: .formula,
            lastComboFeedMethod: .bottle,
            lastTummyTimeMinutes: 12,
            lastCheckupRange: .lastThreeLocalDates,
            lastPostcardFormat: .sticker,
            stickerIncludeCounts: true,
            postcardIncludeCounts: false,
            postcardIncludeNickname: true
        )
        let data = try JSONEncoder().encode(prefs)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: data)
        #expect(decoded.lastBottleContent == .formula)
        #expect(decoded.lastComboFeedMethod == .bottle)
        #expect(decoded.lastTummyTimeMinutes == 12)
        #expect(decoded.lastCheckupRange == .lastThreeLocalDates)
        #expect(decoded.lastPostcardFormat == .sticker)
        #expect(decoded.stickerIncludeCounts == true)
        #expect(decoded.postcardIncludeCounts == false)
        #expect(decoded.postcardIncludeNickname == true)

        prefs = decoded.strippedForBackup()
        #expect(prefs.lastBottleContent == .formula)
        #expect(prefs.lastComboFeedMethod == .bottle)
        #expect(prefs.lastTummyTimeMinutes == 12)
        #expect(prefs.lastCheckupRange == nil)
        #expect(prefs.lastPostcardFormat == nil)
        #expect(prefs.stickerIncludeCounts == nil)
        #expect(prefs.postcardIncludeCounts == nil)
        #expect(prefs.postcardIncludeNickname == nil)

        let legacy = try JSONDecoder().decode(UserPreferences.self, from: Data("{}".utf8))
        #expect(legacy.lastBottleContent == nil)
        #expect(legacy.lastCheckupRange == nil)
        #expect(legacy.lastPostcardFormat == nil)
    }
}
