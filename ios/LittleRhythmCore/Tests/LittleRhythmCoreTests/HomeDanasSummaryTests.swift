import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("HomeDanasSummary")
struct HomeDanasSummaryTests {
    private let belgradeTZ = SyntheticFixtures.belgradeTZ

    private func makeCal(_ zone: TimeZone = SyntheticFixtures.belgradeTZ) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    private func belgrade(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        SyntheticFixtures.date(in: belgradeTZ, year: 2026, month: 11, day: day, hour: hour, minute: minute)
    }

    private func utc(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
        let comps = DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        return try #require(makeCal(SyntheticFixtures.gmtTZ).date(from: comps))
    }

    private func makeEvent(_ occurredAt: Date, _ payload: EventPayload, deletedAt: Date? = nil) -> BabyEvent {
        SyntheticFixtures.makeEvent(
            occurredAtUtc: occurredAt, timeZone: belgradeTZ, payload: payload, deletedAtUtc: deletedAt
        )
    }

    @Test("Happy path populates last feed, side memory, last diaper, active sleep, and today totals")
    func happyPathPopulatesAllFields() {
        let feedAt = belgrade(25, 9, 10)
        let diaperAt = belgrade(25, 8, 45)
        let activeStart = belgrade(25, 9, 50)
        let events = [
            makeEvent(belgrade(25, 6, 0), .feed(FeedDetails(method: .breast, breastSide: .right))),
            makeEvent(belgrade(25, 7, 0), .sleep(SleepDetails(endedAtUtc: belgrade(25, 8, 15)))),
            makeEvent(diaperAt, .diaper(DiaperDetails(diaperType: .both))),
            makeEvent(feedAt, .feed(FeedDetails(method: .bottle, volumeMl: 110))),
        ]
        let activeSleep = ActiveSleepDraft(
            startedAtUtc: activeStart, enteredTimeZoneId: belgradeTZ.identifier,
            enteredUtcOffsetSeconds: belgradeTZ.secondsFromGMT(for: activeStart), createdAtUtc: activeStart
        )
        let summary = HomeDanasSummary.build(
            events: events, activeSleep: activeSleep,
            clock: FixedClock(now: belgrade(25, 10, 30), timeZone: belgradeTZ), calendar: makeCal()
        )
        let expectedFeed = HomeLastFeedSummary(
            occurredAtUtc: feedAt, elapsedSeconds: 80 * 60, method: .bottle, breastSide: nil, volumeMl: 110
        )
        let expectedDiaper = HomeLastDiaperSummary(
            occurredAtUtc: diaperAt, elapsedSeconds: 105 * 60, diaperType: .both
        )
        #expect(!summary.isEmpty)
        #expect(summary.lastFeed == expectedFeed)
        #expect(summary.lastRecordedBreastSide == .right)
        #expect(summary.lastDiaper == expectedDiaper)
        #expect(summary.sleepState == .active(startedAtUtc: activeStart, elapsedSeconds: 40 * 60))
        #expect(
            summary.today
                == HomeTodayCounts(feedCount: 2, diaperCount: 1, wetDiaperCount: 1, totalSleepSeconds: 115 * 60)
        )
    }

    @Test("Empty day and soft-deleted events return nil across every field without fake zeros")
    func emptyAndDeletedEventsReturnNilNeverZeros() {
        let now = belgrade(25, 3, 0)
        let deleted = makeEvent(
            now.addingTimeInterval(-3600), .feed(FeedDetails(method: .breast, breastSide: .left)),
            deletedAt: now.addingTimeInterval(-1800)
        )
        let clock = FixedClock(now: now, timeZone: belgradeTZ)
        let empty = HomeDanasSummary.build(events: [], clock: clock, calendar: makeCal())
        #expect(empty.isEmpty && empty.lastFeed == nil && empty.lastDiaper == nil && empty.sleepState == nil)
        #expect(empty.lastRecordedBreastSide == nil && empty.today.isEmpty)
        #expect(
            empty.today.feedCount == nil && empty.today.diaperCount == nil
                && empty.today.wetDiaperCount == nil && empty.today.totalSleepSeconds == nil
        )
        #expect(HomeDanasSummary.build(events: [deleted], clock: clock, calendar: makeCal()) == empty)
    }

    @Test("Midnight rollover preserves last observations while clearing today counts to nil")
    func midnightRolloverClearsTodayCountsToNil() {
        let sleepStart = belgrade(24, 21, 0)
        let sleepEnd = belgrade(24, 22, 30)
        let events = [
            makeEvent(sleepStart, .sleep(SleepDetails(endedAtUtc: sleepEnd))),
            makeEvent(belgrade(24, 23, 20), .diaper(DiaperDetails(diaperType: .wet))),
            makeEvent(belgrade(24, 23, 45), .feed(FeedDetails(method: .breast, breastSide: .left))),
        ]
        let summary = HomeDanasSummary.build(
            events: events, clock: FixedClock(now: belgrade(25, 0, 15), timeZone: belgradeTZ), calendar: makeCal()
        )
        #expect(!summary.isEmpty && summary.today.isEmpty)
        #expect(summary.lastFeed?.elapsedSeconds == 30.0 * 60 && summary.lastRecordedBreastSide == .left)
        #expect(summary.lastDiaper?.elapsedSeconds == 55.0 * 60)
        let expectedSleep = HomeSleepState.lastEnded(
            startedAtUtc: sleepStart, endedAtUtc: sleepEnd,
            elapsedSinceEndedSeconds: 105 * 60, durationSeconds: 90 * 60
        )
        #expect(summary.sleepState == expectedSleep)
    }

    @Test("Active sleep spanning midnight clips only today's slice into todaySleepSeconds")
    func activeSleepSpanningMidnightClipsTodaySlice() {
        let activeStart = belgrade(24, 23, 30)
        let events = [
            makeEvent(belgrade(24, 23, 20), .diaper(DiaperDetails(diaperType: .dirty))),
            makeEvent(belgrade(25, 1, 45), .feed(FeedDetails(method: .breast, breastSide: .both))),
        ]
        let activeSleep = ActiveSleepDraft(
            startedAtUtc: activeStart, enteredTimeZoneId: belgradeTZ.identifier,
            enteredUtcOffsetSeconds: belgradeTZ.secondsFromGMT(for: activeStart), createdAtUtc: activeStart,
            bootSessionId: "boot-1", startedMonotonicSeconds: 100.0
        )
        let clock = FixedClock(
            now: belgrade(25, 2, 14), timeZone: belgradeTZ, bootSessionId: "boot-1", monotonicSeconds: 100.0 + 164 * 60
        )
        let summary = HomeDanasSummary.build(
            events: events, activeSleep: activeSleep, clock: clock, calendar: makeCal()
        )
        #expect(summary.sleepState == .active(startedAtUtc: activeStart, elapsedSeconds: 164 * 60))
        #expect(summary.today == HomeTodayCounts(feedCount: 1, diaperCount: nil, totalSleepSeconds: 134 * 60))
    }

    @Test("Europe/Belgrade spring-forward and fall-back DST compute exact elapsed and today sleep seconds")
    func belgradeDSTSpringForwardAndFallBack() throws {
        let springEvents = [
            makeEvent(try utc(3, 29, 0, 45), .feed(FeedDetails(method: .breast, breastSide: .left))),
            makeEvent(try utc(3, 29, 0, 30), .sleep(SleepDetails(endedAtUtc: try utc(3, 29, 1, 30)))),
        ]
        let spring = HomeDanasSummary.build(
            events: springEvents, clock: FixedClock(now: try utc(3, 29, 2, 0), timeZone: belgradeTZ),
            calendar: makeCal()
        )
        #expect(spring.lastFeed?.elapsedSeconds == 75.0 * 60 && spring.today.totalSleepSeconds == 60.0 * 60)

        let fallSleepStart = try utc(10, 24, 21, 30)
        let fallDraft = ActiveSleepDraft(
            startedAtUtc: fallSleepStart, enteredTimeZoneId: belgradeTZ.identifier,
            enteredUtcOffsetSeconds: belgradeTZ.secondsFromGMT(for: fallSleepStart), createdAtUtc: fallSleepStart
        )
        let fall = HomeDanasSummary.build(
            events: [makeEvent(try utc(10, 25, 0, 15), .feed(FeedDetails(method: .bottle, volumeMl: 90)))],
            activeSleep: fallDraft, clock: FixedClock(now: try utc(10, 25, 1, 30), timeZone: belgradeTZ),
            calendar: makeCal()
        )
        #expect(fall.lastFeed?.elapsedSeconds == 75.0 * 60 && fall.today.totalSleepSeconds == 210.0 * 60)
        #expect(fall.sleepState == .active(startedAtUtc: fallSleepStart, elapsedSeconds: 240 * 60))
    }

    @Test("Dnevna nega items and entries are completely excluded from HomeDanasSummary")
    func dnevnaNegaEntriesAreExcluded() async throws {
        let clock = TestClock(now: belgrade(25, 8, 0))
        let store = try SQLiteEventStore(inMemory: true)
        let events = EventService(repository: store, clock: clock)
        let care = CareTherapyService(repository: store, eventRepository: store, clock: clock)
        let vitD = try await care.createItem(name: "Vitamin D", category: .supplement, actionVerb: .giving)
        _ = try await care.logEntry(itemId: vitD.id)

        let careOnly = HomeDanasSummary.build(
            home: try await events.homeSnapshot(), events: try await events.fetchHistory(),
            clock: clock, calendar: makeCal()
        )
        #expect(careOnly.isEmpty && careOnly.lastFeed == nil && careOnly.today.isEmpty)

        clock.advance(by: 600)
        let feed = try await events.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
        clock.advance(by: 1800)
        _ = try await care.logEntry(itemId: vitD.id, bypassDuplicateGuard: true)
        clock.advance(by: 300)

        let mixed = HomeDanasSummary.build(
            home: try await events.homeSnapshot(), events: try await events.fetchHistory(),
            clock: clock, calendar: makeCal()
        )
        #expect(mixed.lastFeed?.occurredAtUtc == feed.occurredAtUtc && mixed.lastFeed?.elapsedSeconds == 2100.0)
        #expect(mixed.today.feedCount == 1 && mixed.today.diaperCount == nil)
    }

    @Test("Injected Calendar timezone and babyId scoping control today boundaries")
    func injectedCalendarAndBabyIdScoping() throws {
        let feedUtc = try utc(6, 15, 2, 30)
        let nowUtc = try utc(6, 15, 14, 0)
        let otherBaby = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2))
        let feed = makeEvent(feedUtc, .feed(FeedDetails(method: .breast, breastSide: .left)))
        let otherDiaper = BabyEvent(
            babyId: otherBaby, occurredAtUtc: nowUtc.addingTimeInterval(-300),
            enteredTimeZoneId: belgradeTZ.identifier, enteredUtcOffsetSeconds: 7200,
            payload: .diaper(DiaperDetails(diaperType: .wet)), createdAtUtc: nowUtc, updatedAtUtc: nowUtc
        )

        let nySummary = HomeDanasSummary.build(
            events: [feed, otherDiaper], clock: FixedClock(now: nowUtc, timeZone: SyntheticFixtures.newYorkTZ),
            calendar: makeCal(SyntheticFixtures.newYorkTZ), babyId: BabyProfile.defaultBabyId
        )
        #expect(nySummary.lastFeed?.occurredAtUtc == feedUtc)
        #expect(nySummary.today.feedCount == nil && nySummary.lastDiaper == nil)

        let bgSummary = HomeDanasSummary.build(
            events: [feed, otherDiaper], clock: FixedClock(now: nowUtc, timeZone: belgradeTZ),
            calendar: makeCal(), babyId: BabyProfile.defaultBabyId
        )
        #expect(bgSummary.today.feedCount == 1 && bgSummary.lastDiaper == nil)
    }
}
