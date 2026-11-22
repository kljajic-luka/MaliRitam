import Foundation
import Testing
@testable import LittleRhythmCore

@Suite("EventService & Snapshots")
struct EventServiceAndSnapshotsTests {
    @Test("Double-tap guard deduplicates identical taps within 2.5s while allowing distinct entries")
    func doubleTapDedupeAndAllowedDistinctEntries() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 3, minute: 0)
        let clock = TestClock(now: t0)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))

        clock.advance(by: 1.0)
        await #expect(throws: ValidationError.duplicateSubmission) {
            _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
        }

        _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .right))

        clock.advance(by: 3.0)
        _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .right))

        let allFeeds = try await service.fetchHistory(kind: .feed)
        #expect(allFeeds.count == 3)
    }

    @Test("Home snapshot orders by occurrence time and tracks last breastfeeding side")
    func homeSnapshotUsesOccurrenceTimeAndLastBreastSideMemory() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let clock = TestClock(now: t0)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let newerFeed = try await service.logFeed(
            offset: .minutesAgo(30),
            details: FeedDetails(method: .breast, breastSide: .right)
        )

        clock.advance(by: 10)
        _ = try await service.logFeed(
            offset: .custom(t0.addingTimeInterval(-4 * 3600)),
            details: FeedDetails(method: .bottle, volumeMl: 90)
        )

        let home = try await service.homeSnapshot()
        #expect(home.lastFeed?.id == newerFeed.id)
        #expect(home.lastBreastSideMemory?.side == .right)
        #expect(home.lastDiaper == nil)
        #expect(home.lastCompletedSleep == nil)
    }

    @Test("Three-day gap keeps last observation without fake zeros or empty-state errors")
    func threeDayGapDoesNotProduceFakeZerosOrErrors() async throws {
        let day1 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 18, hour: 22, minute: 14)
        let clock = TestClock(now: day1)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let oldFeed = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))

        clock.advance(by: 72 * 3600)
        let home = try await service.homeSnapshot()
        #expect(home.lastFeed?.id == oldFeed.id)
        #expect(home.todayTummyTimeMinutes == nil)

        let checkup24h = try await service.checkupSnapshot(range: .last24Hours)
        #expect(checkup24h.isEmpty)
        #expect(checkup24h.totalRecordedCount == 0)

        let handoff = try await service.shiftHandoffSnapshot()
        #expect(handoff.lastFeed?.id == oldFeed.id)
        #expect(handoff.recentLast24h.isEmpty)
    }

    @Test("Shift handoff caps recent 24h entries at 3 and reports active local sleep & feed timers")
    func shiftHandoffCapsAtThreeAndTracksRunningTimer() async throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let clock = TestClock(now: now.addingTimeInterval(-36 * 3600))
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let oldDiaper = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .wet))

        clock.setNow(now.addingTimeInterval(-6 * 3600))
        _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .bottle, volumeMl: 70))
        clock.advance(by: 3600)
        _ = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .dirty))
        clock.advance(by: 3600)
        let f2 = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
        clock.advance(by: 3600)
        let d2 = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .both))
        clock.advance(by: 1800)
        _ = try await service.startSleepTimer()
        _ = try await service.startFeedTimer(side: .right)

        clock.setNow(now)
        let handoff = try await service.shiftHandoffSnapshot()
        #expect(handoff.isLocalSleepTimerRunning)
        #expect(handoff.isLocalFeedTimerRunning)
        #expect(handoff.lastFeed?.id == f2.id)
        #expect(handoff.lastDiaper?.id == d2.id)
        #expect(handoff.lastDiaper?.id != oldDiaper.id)
        #expect(handoff.recentLast24h.count == 3)
        #expect(handoff.recentLast24h.first?.id == d2.id)
    }

    @Test("Midnight-spanning and edge-overlapping sleeps appear exactly once in CheckupSnapshot")
    func midnightSpanningSleepAppearsOnceInCheckupSnapshot() async throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let clock = TestClock(now: now)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let sleepStart = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 20, hour: 23, minute: 30)
        let sleepEnd = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 2, minute: 15)
        let midnightSleep = try await service.logCompletedSleep(startedAtUtc: sleepStart, endedAtUtc: sleepEnd)

        let preWindowStart = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 18, hour: 22, minute: 45)
        let preWindowEnd = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 19, hour: 1, minute: 15)
        let edgeSleep = try await service.logCompletedSleep(startedAtUtc: preWindowStart, endedAtUtc: preWindowEnd)

        let checkup = try await service.checkupSnapshot(range: .lastThreeLocalDates)
        #expect(checkup.totalRecordedCount == 2)

        let allEvents = checkup.groups.flatMap(\.events)
        #expect(allEvents.filter { $0.id == midnightSleep.id }.count == 1)
        #expect(allEvents.filter { $0.id == edgeSleep.id }.count == 1)

        #expect(checkup.groups.first(where: { $0.localDateKey == "2026-11-20" })?.events.first?.id == midnightSleep.id)
        #expect(checkup.groups.first(where: { $0.localDateKey == "2026-11-19" })?.events.first?.id == edgeSleep.id)
    }

    @Test("Europe/Belgrade DST spring-forward and fall-back compute true elapsed seconds")
    func europeBelgradeDSTSpringForwardAndFallBack() async throws {
        let springStart = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 3, day: 29, hour: 1, minute: 30)
        let springEnd = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 3, day: 29, hour: 3, minute: 30)

        let clock = TestClock(now: springEnd)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let springSleep = try await service.logCompletedSleep(startedAtUtc: springStart, endedAtUtc: springEnd)
        #expect(springSleep.sleepDurationSeconds == 3600)

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = SyntheticFixtures.gmtTZ
        let utcFallStart = utcCal.date(from: DateComponents(year: 2026, month: 10, day: 24, hour: 23, minute: 30))!
        let utcFallEnd = utcCal.date(from: DateComponents(year: 2026, month: 10, day: 25, hour: 1, minute: 30))!

        clock.setNow(utcFallEnd)
        let fallSleep = try await service.logCompletedSleep(startedAtUtc: utcFallStart, endedAtUtc: utcFallEnd)
        #expect(fallSleep.sleepDurationSeconds == 7200)
        #expect(fallSleep.enteredUtcOffsetSeconds == 7200)
    }

    @Test("ActiveSleepDraft detects clock rollback safely and respects 8h long-running threshold")
    func activeSleepDraftClockRollbackAndLongRunningThresholds() {
        let start = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 2, minute: 0)
        let draft = ActiveSleepDraft(
            startedAtUtc: start,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: start
        )

        let rolledBack = start.addingTimeInterval(-600)
        #expect(draft.hasClockRollback(at: rolledBack))
        #expect(draft.elapsedSeconds(at: rolledBack) == 0)

        let beforeThreshold = start.addingTimeInterval(7 * 3600 + 59 * 60)
        #expect(!draft.hasClockRollback(at: beforeThreshold))
        #expect(!draft.isLongRunning(at: beforeThreshold))

        let atThreshold = start.addingTimeInterval(8 * 3600)
        #expect(draft.isLongRunning(at: atThreshold))
    }

    @Test("ThemeResolver handles system mode, manual overrides, and 21:00–06:29 Auto Night Hours")
    func themeResolverModesAndNightHourBoundaries() {
        let tz = SyntheticFixtures.belgradeTZ
        let d2059 = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 20, minute: 59)
        let d2100 = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 21, minute: 0)
        let d0629 = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 22, hour: 6, minute: 29)
        let d0630 = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 22, hour: 6, minute: 30)

        #expect(ThemeResolver.resolve(preference: .day, autoNightHoursEnabled: true, systemIsDark: true, now: d2100, timeZone: tz) == .day)
        #expect(ThemeResolver.resolve(preference: .night, autoNightHoursEnabled: false, systemIsDark: false, now: d2059, timeZone: tz) == .night)
        #expect(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: false, systemIsDark: true, now: d0630, timeZone: tz) == .night)
        #expect(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: false, systemIsDark: false, now: d2100, timeZone: tz) == .day)
        #expect(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d2059, timeZone: tz) == .day)
        #expect(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d2100, timeZone: tz) == .night)
        #expect(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d0629, timeZone: tz) == .night)
        #expect(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d0630, timeZone: tz) == .day)
    }

    @Test("EventService sanitizes nickname when saving preferences")
    func serviceSanitizesNicknameOnSavePreferences() async throws {
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store)

        try await service.savePreferences(UserPreferences(optionalBabyNickname: "  Zvezda  "))
        let loaded = try await service.loadPreferences()
        #expect(loaded.optionalBabyNickname == "Zvezda")

        try await service.savePreferences(UserPreferences(optionalBabyNickname: "   "))
        let cleared = try await service.loadPreferences()
        #expect(cleared.optionalBabyNickname == nil)
    }

    @Test("Live dual-side ActiveFeedDraft timer flow records L/R durations and clears draft")
    func liveDualSideFeedTimerFlow() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 5, minute: 0)
        let clock = TestClock(now: t0)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let started = try await service.startFeedTimer(side: .left)
        #expect(started.activeSide == .left)
        #expect(!started.isPaused)

        clock.advance(by: 120)
        let switched = try await service.switchFeedTimerSide(to: .right)
        #expect(switched.activeSide == .right)
        #expect(switched.leftAccumulatedSeconds == 120)

        clock.advance(by: 90)
        let paused = try await service.togglePauseFeedTimer()
        #expect(paused.isPaused)
        #expect(paused.rightAccumulatedSeconds == 90)

        // Advance 60s while paused -> frozen
        clock.advance(by: 60)
        #expect(paused.elapsedSeconds(at: clock.now).total == 210)

        let resumed = try await service.togglePauseFeedTimer()
        #expect(!resumed.isPaused)
        clock.advance(by: 30)

        let committed = try await service.stopFeedTimer(note: "  Mirno dojenje  ")
        #expect(try await store.fetchActiveFeedDraft() == nil)
        if case let .feed(details) = committed.payload {
            #expect(details.method == .breast)
            #expect(details.breastSide == .both)
            #expect(details.leftDurationSeconds == 120)
            #expect(details.rightDurationSeconds == 120)
            #expect(details.note == "Mirno dojenje")
        } else {
            Issue.record("Expected feed payload")
        }
    }

    @Test("ActiveFeedDraft clock rollback clamps elapsed >= 0 and triggers 4h threshold")
    func activeFeedDraftSafety() {
        let start = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 5, minute: 0)
        let draft = ActiveFeedDraft(
            startedAtUtc: start,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            activeSide: .left,
            isPaused: false,
            lastResumedAtUtc: start,
            createdAtUtc: start
        )
        let rolledBack = start.addingTimeInterval(-300)
        #expect(draft.hasClockRollback(at: rolledBack))
        #expect(draft.elapsedSeconds(at: rolledBack) == (0, 0, 0))

        #expect(!draft.isLongRunning(at: start.addingTimeInterval(3.9 * 3600)))
        #expect(draft.isLongRunning(at: start.addingTimeInterval(4.0 * 3600)))
    }

    @Test("Tummy time isolation keeps Home lastFeed/lastDiaper/lastSleep intact")
    func tummyTimeIsolationInHomeSnapshot() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 11, minute: 0)
        let clock = TestClock(now: t0)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let feed = try await service.logFeed(offset: .minutesAgo(20), details: FeedDetails(method: .breast, breastSide: .left))
        let tummy = try await service.logTummyTime(offset: .now, details: TummyTimeDetails(durationMinutes: 5))

        let home = try await service.homeSnapshot()
        #expect(home.lastFeed?.id == feed.id)
        #expect(home.lastDiaper == nil)
        #expect(home.lastCompletedSleep == nil)
        #expect(home.lastTummyTime?.id == tummy.id)
        #expect(home.todayTummyTimeMinutes == 5)
    }

    @Test("FreeCoreEntitlementService and ReportDataBuilder enforce Release 1.0 free-core boundary")
    func freeCoreEntitlementsAndReportDataBuilder() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 14, minute: 0)
        let clock = TestClock(now: t0)
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let entitlements = await service.entitlementSnapshot()
        #expect(entitlements.isProUnlocked == false)
        #expect(entitlements.isSyncPassActive == false)

        let stub = FreeCoreEntitlementService()
        for feature in ProFeature.allCases {
            #expect(await !stub.isUnlocked(feature))
        }

        _ = try await service.saveBabyProfile(BabyProfile(
            nickname: "Beba",
            birthDateIso: "2026-10-01",
            feedingMode: .combo,
            volumeUnit: .ml
        ))
        _ = try await service.logTummyTime(offset: .now, details: TummyTimeDetails(durationMinutes: 4))

        let report = try await service.reportData(range: .last24Hours)
        #expect(report.babyNickname == "Beba")
        #expect(report.developmentalStage == .month1)
        #expect(report.checkup.totalRecordedCount == 1)
    }
}
