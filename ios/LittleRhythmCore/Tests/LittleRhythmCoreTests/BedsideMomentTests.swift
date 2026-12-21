import Foundation
import LittleRhythmCore
import Testing

/// One-tap bedside Home PR 4 (`FD #30`, `ADR-042`): the pill copy, the exact timer-start Undo and the moment's timing.
@Suite("Bedside pill copy (FL_H4_1, spec §5 and §7)")
struct BedsidePillCopyTests {
    private static let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt
    /// 14:20 in Belgrade.
    private static let start = Date(timeIntervalSince1970: 1_797_081_600)

    private static func pill(
        _ summary: BedsidePillSummary, _ locale: AppLocale, unit: VolumeUnit = .ml, spoken: Bool = false
    ) -> String {
        spoken
            ? SerbianFormatter.spokenBedsidePill(summary, volumeUnit: unit, timeZone: belgrade, locale: locale)
            : SerbianFormatter.formatBedsidePill(summary, volumeUnit: unit, timeZone: belgrade, locale: locale)
    }

    @Test("Every spec §5 row in both languages")
    func rows() {
        let rows: [(BedsidePillSummary, [AppLocale: String])] = [
            (.diaper(.wet), [.srLatn: "Pelena · mokra", .en: "Diaper · wet"]),
            (.diaper(.dirty), [.srLatn: "Pelena · prljava", .en: "Diaper · dirty"]),
            (.diaper(.both), [.srLatn: "Pelena · mokra i prljava", .en: "Diaper · wet and dirty"]),
            (.bottle(volumeMl: 120), [.srLatn: "Flašica · 120 ml", .en: "Bottle · 120 ml"]),
            (.nursingStarted(.left), [.srLatn: "Dojenje · leva", .en: "Nursing · left"]),
            (.nursingStarted(.right), [.srLatn: "Dojenje · desna", .en: "Nursing · right"]),
            (.feedEnded(durationSeconds: 720), [.srLatn: "Hranjenje · 12 min", .en: "Feed · 12 min"]),
            (.sleepStarted(startedAtUtc: Self.start), [.srLatn: "Spavanje · od 14:20", .en: "Sleep · from 14:20"]),
            (.sleepEnded(durationSeconds: 3_720), [.srLatn: "San · 1 h 2 min", .en: "Sleep · 1 h 2 min"]),
            (.editSaved, [.srLatn: "Izmena je sačuvana", .en: "Change saved"]),
        ]
        for (summary, copy) in rows {
            for locale in [AppLocale.srLatn, .en] { #expect(Self.pill(summary, locale) == copy[locale]) }
        }
    }

    @Test("Under a minute reads < 1 min, never 0 min", arguments: [0, 1, 59])
    func underOneMinute(_ seconds: Int) {
        #expect(Self.pill(.feedEnded(durationSeconds: seconds), .srLatn) == "Hranjenje · < 1 min")
        #expect(Self.pill(.sleepEnded(durationSeconds: seconds), .en) == "Sleep · < 1 min")
        #expect(Self.pill(.feedEnded(durationSeconds: seconds), .srLatn, spoken: true) == "Hranjenje, manje od minuta")
        #expect(Self.pill(.sleepEnded(durationSeconds: seconds), .en, spoken: true) == "Sleep, less than a minute")
    }

    @Test("VoiceOver hears no separator dot and full Serbian plurals")
    func spoken() {
        #expect(Self.pill(.feedEnded(durationSeconds: 60), .srLatn, spoken: true) == "Hranjenje, 1 minut")
        #expect(Self.pill(.feedEnded(durationSeconds: 21 * 60), .srLatn, spoken: true) == "Hranjenje, 21 minut")
        #expect(Self.pill(.feedEnded(durationSeconds: 5 * 60), .srLatn, spoken: true) == "Hranjenje, 5 minuta")
        #expect(Self.pill(.sleepEnded(durationSeconds: 3_720), .srLatn, spoken: true) == "San, 1 sat i 2 minuta")
        #expect(Self.pill(.diaper(.both), .en, spoken: true) == "Diaper, wet and dirty")
        #expect(Self.pill(.sleepStarted(startedAtUtc: Self.start), .srLatn, spoken: true) == "Spavanje, od 14:20")
    }

    @Test("The bottle follows the baby's unit")
    func ounces() {
        #expect(Self.pill(.bottle(volumeMl: 120), .srLatn, unit: .oz) == "Flašica · 4,1 oz")
        #expect(Self.pill(.bottle(volumeMl: 120), .en, unit: .oz) == "Bottle · 4.1 oz")
    }
}

@Suite("Undo of a timer start removes only that timer (FL_H4_2)")
struct TimerStartUndoTests {
    private func makeService() throws -> (EventService, SQLiteEventStore) {
        let store = try SQLiteEventStore(inMemory: true, recordOutboxMutations: true)
        return (EventService(repository: store, clock: SystemClock()), store)
    }

    /// A partner's timer: the same facts under another id.
    private static func copy(of draft: ActiveSleepDraft) -> ActiveSleepDraft {
        ActiveSleepDraft(
            id: UUID(), babyId: draft.babyId, startedAtUtc: draft.startedAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId, enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
            tags: draft.tags, createdAtUtc: draft.createdAtUtc)
    }

    private static func copy(of draft: ActiveFeedDraft) -> ActiveFeedDraft {
        ActiveFeedDraft(
            id: UUID(), babyId: draft.babyId, startedAtUtc: draft.startedAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId, enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
            activeSide: draft.activeSide, createdAtUtc: draft.createdAtUtc)
    }

    @Test("A fresh sleep start is discarded and saves no entry")
    func freshSleep() async throws {
        let (service, store) = try makeService()
        let draft = try await service.startSleepTimer()
        #expect(try await service.undoSleepStart(draftId: draft.id))
        #expect(try await store.fetchActiveSleepDraft() == nil)
        #expect(try await store.fetchAllEvents(includeDeleted: true).isEmpty)
    }

    @Test("A fresh nursing start is discarded and the running sleep stays")
    func freshFeedLeavesSleep() async throws {
        let (service, store) = try makeService()
        let sleep = try await service.startSleepTimer()
        let feed = try await service.startFeedTimer(side: .left)
        #expect(try await service.undoFeedStart(draftId: feed.id))
        #expect(try await store.fetchActiveFeedDraft() == nil)
        #expect(try await store.fetchActiveSleepDraft()?.id == sleep.id)
    }

    @Test("A replaced timer is never discarded")
    func replacedTimersStay() async throws {
        let (service, store) = try makeService()
        let firstSleep = try await service.startSleepTimer()
        _ = try await service.discardSleepTimer()
        let secondSleep = try await service.startSleepTimer()
        #expect(try await service.undoSleepStart(draftId: firstSleep.id) == false)
        #expect(try await store.fetchActiveSleepDraft()?.id == secondSleep.id)

        let firstFeed = try await service.startFeedTimer(side: .left)
        _ = try await service.discardFeedTimer()
        let secondFeed = try await service.startFeedTimer(side: .right)
        #expect(try await service.undoFeedStart(draftId: firstFeed.id) == false)
        #expect(try await store.fetchActiveFeedDraft()?.id == secondFeed.id)
    }

    /// The id check and the delete are one transaction: a partner's timer that lands at the same moment stays.
    @Test("A timer that replaces the start during the undo is never discarded")
    func replacementDuringUndoStays() async throws {
        let (service, store) = try makeService()
        for _ in 0..<300 {
            let sleep = try await service.startSleepTimer()
            let feed = try await service.startFeedTimer(side: .left)
            let (otherSleep, otherFeed) = (Self.copy(of: sleep), Self.copy(of: feed))
            async let undoneSleep = service.undoSleepStart(draftId: sleep.id)
            async let undoneFeed = service.undoFeedStart(draftId: feed.id)
            async let replacedSleep: Void = store.replaceActiveSleepDraftFromZajedno(otherSleep, meta: nil, at: Date())
            async let replacedFeed: Void = store.replaceActiveFeedDraftFromZajedno(otherFeed, meta: nil, at: Date())
            _ = try await (undoneSleep, undoneFeed, replacedSleep, replacedFeed)
            try #require(try await store.fetchActiveSleepDraft()?.id == otherSleep.id)
            try #require(try await store.fetchActiveFeedDraft()?.id == otherFeed.id)
            _ = try await service.discardSleepTimer()
            _ = try await service.discardFeedTimer()
        }
    }

    @Test("An undone start tells the partner that exactly that timer is gone")
    func undoneStartReachesThePartner() async throws {
        let (service, store) = try makeService()
        let sleep = try await service.startSleepTimer()
        let feed = try await service.startFeedTimer(side: .left)
        for (draftId, entity) in [(sleep.id, "active_sleep_draft"), (feed.id, "active_feed_draft")] {
            let isUndone =
                draftId == sleep.id
                ? try await service.undoSleepStart(draftId: draftId)
                : try await service.undoFeedStart(draftId: draftId)
            #expect(isUndone)
            let last = try #require(try await store.fetchPendingOutboxOps().last)
            #expect(last.entityId == draftId && last.entityType == entity && last.opKind == .softDelete)
        }
    }

    @Test("Undoing a sleep start clears the widget's running sleep")
    func undoneSleepLeavesTheWidget() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }
        let widget = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(
            repository: try SQLiteEventStore(inMemory: true), clock: SystemClock(), widgetProjectionStore: widget)
        try await service.savePreferences(UserPreferences(homeWidgetEnabled: true))
        let draft = try await service.startSleepTimer()
        #expect(try await widget.read()?.activeSleepStartedAtUtc != nil)
        #expect(try await service.undoSleepStart(draftId: draft.id))
        #expect(try await widget.read()?.activeSleepStartedAtUtc == nil)
    }

    @Test("The in-memory fallback also discards only the named timer")
    func inMemoryTwin() async throws {
        let store = InMemoryFallbackRepository()
        let service = EventService(repository: store, clock: SystemClock())
        let (sleep, feed) = (try await service.startSleepTimer(), try await service.startFeedTimer(side: .left))
        #expect(try await service.undoSleepStart(draftId: UUID()) == false)
        #expect(try await service.undoFeedStart(draftId: UUID()) == false)
        #expect(try await store.fetchActiveSleepDraft()?.id == sleep.id)
        #expect(try await store.fetchActiveFeedDraft()?.id == feed.id)
        #expect(try await service.undoSleepStart(draftId: sleep.id))
        #expect(try await service.undoFeedStart(draftId: feed.id))
        #expect(try await store.fetchActiveSleepDraft() == nil)
        #expect(try await store.fetchActiveFeedDraft() == nil)
    }

    @Test("An undo that finds another timer sends nothing to the partner")
    func refusedUndoQueuesNothing() async throws {
        let (service, store) = try makeService()
        _ = try await service.startSleepTimer()
        _ = try await service.startFeedTimer(side: .left)
        let queued = try await store.fetchPendingOutboxOps().count
        #expect(try await service.undoSleepStart(draftId: UUID()) == false)
        #expect(try await service.undoFeedStart(draftId: UUID()) == false)
        #expect(try await store.fetchPendingOutboxOps().count == queued)
    }

    @Test("Undo after the timer already ended keeps the saved entry")
    func endedTimerKeepsEntry() async throws {
        let (service, store) = try makeService()
        let draft = try await service.startSleepTimer(startedAtUtc: Date().addingTimeInterval(-600))
        let saved = try await service.stopSleepTimer()
        #expect(try await service.undoSleepStart(draftId: draft.id) == false)
        #expect(try await store.fetchAllEvents(includeDeleted: false).map(\.id) == [saved.id])
    }
}

@Suite("The logging moment (FL_H4_1, spec §4)")
struct BedsideMomentTests {
    @Test("Pad check and hedgehog timing match the approved spec")
    func timing() {
        #expect(BedsideMoment.checkDelaySeconds == 0.12)
        #expect(BedsideMoment.checkHoldSeconds == 1.0)
        #expect(BedsideMoment.witnessDelaySeconds == 0.15)
        #expect(BedsideMoment.startPillLifeSeconds == 60)
        #expect(MotionResolver.resolveToast(reduceMotion: false, hour: 14).entryDelaySeconds == 0.11)
        #expect(MotionResolver.resolve(.number, reduceMotion: false, hour: 14).entryDelaySeconds == 0.06)
    }

    @Test("Only a saved feed, diaper or sleep checks its own pad")
    func checkedPads() {
        #expect(BedsideMoment.checkedPad(for: .feed) == .feed)
        #expect(BedsideMoment.checkedPad(for: .diaper) == .diaper)
        #expect(BedsideMoment.checkedPad(for: .sleep) == .sleep)
        #expect(BedsideMoment.checkedPad(for: .tummyTime) == nil)
    }
}
