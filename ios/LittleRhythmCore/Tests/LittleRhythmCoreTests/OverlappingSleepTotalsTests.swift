import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Overlapping sleep totals across surfaces")
struct OverlappingSleepTotalsTests {
    private let timeZone = SyntheticFixtures.belgradeTZ

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0, month: Int = 12) -> Date {
        SyntheticFixtures.date(in: timeZone, year: 2026, month: month, day: day, hour: hour, minute: minute)
    }

    private func sleep(_ start: Date, _ end: Date) -> BabyEvent {
        SyntheticFixtures.makeEvent(
            occurredAtUtc: start, timeZone: timeZone, payload: .sleep(SleepDetails(endedAtUtc: end))
        )
    }

    private func activeSleep(startedAt: Date) -> ActiveSleepDraft {
        ActiveSleepDraft(
            startedAtUtc: startedAt, enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: startedAt), createdAtUtc: startedAt
        )
    }

    private func widgetSleepSeconds(
        events: [BabyEvent], activeStart: Date?, at now: Date, readAt: Date? = nil
    ) async throws -> (seconds: TimeInterval, keys: Set<String>) {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }
        let clock = TestClock(now: now, timeZone: timeZone)
        let store = try SQLiteEventStore(inMemory: true)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let service = EventService(repository: store, clock: clock, widgetProjectionStore: widgetStore)
        try await service.savePreferences(UserPreferences(homeWidgetEnabled: true))
        for event in events {
            if case .sleep(let details) = event.payload {
                _ = try await service.logCompletedSleep(
                    startedAtUtc: event.occurredAtUtc, endedAtUtc: details.endedAtUtc
                )
            }
        }
        if let activeStart {
            clock.setNow(activeStart)
            _ = try await service.startSleepTimer()
            clock.setNow(now)
            try await service.syncWidgetProjection()
        }
        let rawData = try Data(contentsOf: widgetURL)
        let jsonObject = try JSONSerialization.jsonObject(with: rawData) as? [String: Any]
        let keys = Set(jsonObject?.keys ?? [String: Any]().keys)
        let projection = try #require(try await widgetStore.read())
        let counts = try #require(
            LedgerWidgetToday.counts(projection: projection, now: readAt ?? now, timeZone: timeZone)
        )
        return (counts.sleepSeconds, keys)
    }

    @Test("SleepIntervals merges unsorted, abutting, enclosed spans and ignores invalid spans")
    func sleepIntervalsPrimitives() {
        let spans: [(start: Date, end: Date)] = [
            (at(23, 11), at(23, 12)),
            (at(23, 9), at(23, 10, 30)),
            (at(23, 10, 30), at(23, 11, 15)),
            (at(23, 9, 15), at(23, 9, 45)),
            (at(23, 13), at(23, 13)),
            (at(23, 15), at(23, 14)),
        ]
        let merged = SleepIntervals.merge(spans)
        #expect(merged == [DateInterval(start: at(23, 9), end: at(23, 12))])
        #expect(SleepIntervals.totalSeconds(merged) == 10_800.0)

        let clipped = SleepIntervals.merge(spans, clippedTo: DateInterval(start: at(23, 10), end: at(23, 11, 30)))
        #expect(clipped == [DateInterval(start: at(23, 10), end: at(23, 11, 30))])
        #expect(SleepIntervals.totalSeconds(clipped) == 5_400.0)
    }

    @Test("Home, Zapisi, dial, shared card, postcard and widget agree on 09:00-11:00 + 10:00-11:30")
    func allSurfacesAgreeOnTwoOverlappingSleeps() async throws {
        let now = at(23, 14)
        let events = [sleep(at(23, 9), at(23, 11)), sleep(at(23, 10), at(23, 11, 30))]
        let expectedSeconds: TimeInterval = 9_000.0

        let home = HomeDanasSummary.build(events: events, clock: TestClock(now: now, timeZone: timeZone))
        let dayMap = try #require(HistoryDayMap(dateKey: "2026-12-23", events: events, timeZone: timeZone))
        let dayFacts = HistoryDayFacts.compute(events: events, careEntries: [])
        let dial = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: events, now: now, timeZone: timeZone
        )
        let engineDays = RhythmEngine.computeSevenDayRhythm(events: events, now: now, timeZone: timeZone)
        let sharedCard = RitamExportBuilder.build(
            day: engineDays[0], babyProfile: BabyProfile(), timeZone: timeZone, locale: .srLatn,
            options: RitamExportOptions(format: .postcard, theme: .day, includeCounts: true, includeNickname: false)
        )
        let postcard = FamilyPostcardSnapshot.build(events: events, now: now)
        let checkup = CheckupSnapshot.build(events: events, range: .last24Hours, now: now, timeZone: timeZone)
        let widget = try await widgetSleepSeconds(events: events, activeStart: nil, at: now)

        #expect(home.today.totalSleepSeconds == expectedSeconds)
        #expect(dayMap.facts.sleepSeconds == 9_000 && dayMap.marks.count == 2)
        #expect(dayFacts.sleepSeconds == 9_000)
        #expect(dial.totalSleepMinutes == 150 && dial.sleepBlocks.count == 2 && dial.longestSleepMinutes == 120)
        #expect(engineDays[0].daySleepMinutes == 150 && engineDays[0].nightSleepMinutes == 0)
        #expect(engineDays[0].totalSleepHours == 2.5 && engineDays[0].sleepArcs.count == 2)
        #expect(sharedCard.countsLine == "2 h 30 min sna")
        #expect(postcard.totalSleepSeconds24h == expectedSeconds)
        #expect(postcard.longestCompletedSleepSeconds24h == 7_200.0)
        #expect(checkup.totalRecordedCount == 2)
        #expect(widget.seconds == expectedSeconds)
    }

    @Test("One sleep inside another counts once while keeping both entries separate")
    func oneSleepInsideAnotherCountsOnce() throws {
        let now = at(23, 14)
        let events = [sleep(at(23, 9), at(23, 12)), sleep(at(23, 10), at(23, 11))]
        let expectedSeconds: TimeInterval = 10_800.0

        let home = HomeDanasSummary.build(events: events, clock: TestClock(now: now, timeZone: timeZone))
        let dayMap = try #require(HistoryDayMap(dateKey: "2026-12-23", events: events, timeZone: timeZone))
        let dayFacts = HistoryDayFacts.compute(events: events, careEntries: [])
        let dial = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: events, now: now, timeZone: timeZone
        )
        let engineDay = RhythmEngine.computeSevenDayRhythm(events: events, now: now, timeZone: timeZone)[0]
        let postcard = FamilyPostcardSnapshot.build(events: events, now: now)

        #expect(home.today.totalSleepSeconds == expectedSeconds)
        #expect(dayMap.facts.sleepSeconds == 10_800 && dayMap.marks.count == 2)
        #expect(dayFacts.sleepSeconds == 10_800)
        #expect(dial.totalSleepMinutes == 180 && dial.longestSleepMinutes == 180 && dial.sleepBlocks.count == 2)
        #expect(engineDay.daySleepMinutes == 180 && engineDay.nightSleepMinutes == 0 && engineDay.sleepArcs.count == 2)
        #expect(postcard.totalSleepSeconds24h == expectedSeconds)
        #expect(postcard.longestCompletedSleepSeconds24h == expectedSeconds)
    }

    @Test("Overlapping sleeps over midnight and across 06:30/20:00 boundaries split day and night once")
    func dayNightSplitAndMidnightCrossover() throws {
        let events = [
            sleep(at(22, 23), at(23, 2)),
            sleep(at(23, 1), at(23, 3)),
            sleep(at(23, 6), at(23, 7, 30)),
            sleep(at(23, 7), at(23, 8)),
            sleep(at(23, 19), at(23, 21)),
            sleep(at(23, 19, 30), at(23, 20, 30)),
        ]
        let now = at(23, 22)

        let home = HomeDanasSummary.build(events: events, clock: TestClock(now: now, timeZone: timeZone))
        let todayMap = try #require(HistoryDayMap(dateKey: "2026-12-23", events: events, timeZone: timeZone))
        let yesterdayMap = try #require(HistoryDayMap(dateKey: "2026-12-22", events: events, timeZone: timeZone))
        let dial = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: events, now: now, timeZone: timeZone
        )
        let engineDays = RhythmEngine.computeSevenDayRhythm(events: events, now: now, timeZone: timeZone)
        let morning = try #require(
            MorningSummary.build(
                events: events, now: at(23, 8, 30), timeZone: timeZone, resolvedTheme: .day, hasActiveTimer: false
            )
        )

        #expect(home.today.totalSleepSeconds == 25_200.0)
        #expect(todayMap.facts.sleepSeconds == 25_200 && yesterdayMap.facts.sleepSeconds == 3_600)
        #expect(dial.daySleepMinutes == 150 && dial.nightSleepMinutes == 270 && dial.totalSleepMinutes == 420)
        #expect(engineDays[0].daySleepMinutes == 150 && engineDays[0].nightSleepMinutes == 270)
        #expect(engineDays[0].totalSleepHours == 7.0)
        #expect(engineDays[1].daySleepMinutes == 0 && engineDays[1].nightSleepMinutes == 60)
        #expect(morning.longestSleepSeconds == 14_400.0 && morning.wakingsCount == 1)
    }

    @Test("Running sleep over or enclosing a saved sleep counts once across Home, dial, card, postcard and widget")
    func runningSleepOverSavedCountsOnce() async throws {
        let now = at(23, 14)
        let partialEvents = [sleep(at(23, 12), at(23, 13, 30))]
        let partialActive = activeSleep(startedAt: at(23, 13))

        let home = HomeDanasSummary.build(
            events: partialEvents, activeSleep: partialActive, clock: TestClock(now: now, timeZone: timeZone)
        )
        let dial = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: partialEvents, activeSleep: partialActive, now: now, timeZone: timeZone
        )
        let engineDay = RhythmEngine.computeSevenDayRhythm(
            events: partialEvents, activeSleep: partialActive, now: now, timeZone: timeZone
        )[0]
        let postcard = FamilyPostcardSnapshot.build(events: partialEvents, activeSleep: partialActive, now: now)
        let widgetNow = try await widgetSleepSeconds(events: partialEvents, activeStart: at(23, 13), at: now)
        let widgetLater = try await widgetSleepSeconds(
            events: partialEvents, activeStart: at(23, 13), at: now, readAt: at(23, 14, 30)
        )

        #expect(home.today.totalSleepSeconds == 7_200.0)
        #expect(dial.totalSleepMinutes == 120 && dial.sleepSecondsBesidesActive == 3_600.0)
        #expect(engineDay.daySleepMinutes == 120 && engineDay.nightSleepMinutes == 0)
        #expect(postcard.totalSleepSeconds24h == 7_200.0 && postcard.longestCompletedSleepSeconds24h == 5_400.0)
        #expect(widgetNow.seconds == 7_200.0 && widgetLater.seconds == 9_000.0)
        let expectedWidgetKeys: Set<String> = [
            "locale", "babyId", "lastCompletedSleepStartUtc", "lastCompletedSleepEndUtc",
            "updatedAtUtc", "activeSleepStartedAtUtc", "todayStartUtc", "todayCompletedSleepSeconds",
        ]
        #expect(widgetNow.keys == expectedWidgetKeys)

        let enclosedEvents = [sleep(at(23, 12), at(23, 13))]
        let enclosingActive = activeSleep(startedAt: at(23, 11))
        let enclosedHome = HomeDanasSummary.build(
            events: enclosedEvents, activeSleep: enclosingActive, clock: TestClock(now: now, timeZone: timeZone)
        )
        let enclosedEngine = RhythmEngine.computeSevenDayRhythm(
            events: enclosedEvents, activeSleep: enclosingActive, now: now, timeZone: timeZone
        )[0]
        let enclosedPostcard = FamilyPostcardSnapshot.build(
            events: enclosedEvents, activeSleep: enclosingActive, now: now
        )
        let enclosedWidget = try await widgetSleepSeconds(
            events: enclosedEvents, activeStart: at(23, 11), at: now, readAt: at(23, 14, 30)
        )
        #expect(enclosedHome.today.totalSleepSeconds == 10_800.0 && enclosedEngine.daySleepMinutes == 180)
        #expect(enclosedPostcard.totalSleepSeconds24h == 10_800.0 && enclosedWidget.seconds == 12_600.0)
    }

    @Test("Belgrade spring-forward and fall-back DST days merge overlapping sleeps with exact elapsed time")
    func dstOverlappingSleepsKeepExactDuration() throws {
        // Spring forward (2026-03-29): 01:00 -> 03:30 (90m) overlaps 01:30 -> 04:00 (90m) = 120 actual min
        let springEvents = [
            sleep(at(29, 1, 0, month: 3), at(29, 3, 30, month: 3)),
            sleep(at(29, 1, 30, month: 3), at(29, 4, 0, month: 3)),
        ]
        let springNow = at(29, 12, 0, month: 3)
        let springHome = HomeDanasSummary.build(
            events: springEvents, clock: TestClock(now: springNow, timeZone: timeZone)
        )
        let springMap = try #require(HistoryDayMap(dateKey: "2026-03-29", events: springEvents, timeZone: timeZone))
        let springEngine = RhythmEngine.computeSevenDayRhythm(
            events: springEvents, now: springNow, timeZone: timeZone
        )[0]
        #expect(springHome.today.totalSleepSeconds == 7_200.0 && springMap.facts.sleepSeconds == 7_200)
        #expect(springEngine.nightSleepMinutes == 120 && springEngine.daySleepMinutes == 0)

        // Fall back (2026-10-25): UTC 23:30->01:00 (90m) overlaps 00:30->01:30 (60m) = 120 actual min (all on Oct 25)
        let fallStart1 = SyntheticFixtures.date(
            in: SyntheticFixtures.gmtTZ, year: 2026, month: 10, day: 24, hour: 23, minute: 30
        )
        let fallEnd1 = SyntheticFixtures.date(
            in: SyntheticFixtures.gmtTZ, year: 2026, month: 10, day: 25, hour: 1, minute: 0
        )
        let fallStart2 = SyntheticFixtures.date(
            in: SyntheticFixtures.gmtTZ, year: 2026, month: 10, day: 25, hour: 0, minute: 30
        )
        let fallEnd2 = SyntheticFixtures.date(
            in: SyntheticFixtures.gmtTZ, year: 2026, month: 10, day: 25, hour: 1, minute: 30
        )
        let fallEvents = [sleep(fallStart1, fallEnd1), sleep(fallStart2, fallEnd2)]
        let fallNow = at(25, 12, 0, month: 10)
        let fallHome = HomeDanasSummary.build(events: fallEvents, clock: TestClock(now: fallNow, timeZone: timeZone))
        let fallMap = try #require(HistoryDayMap(dateKey: "2026-10-25", events: fallEvents, timeZone: timeZone))
        let fallEngine = RhythmEngine.computeSevenDayRhythm(events: fallEvents, now: fallNow, timeZone: timeZone)[0]
        #expect(fallHome.today.totalSleepSeconds == 7_200.0 && fallMap.facts.sleepSeconds == 7_200)
        #expect(fallEngine.nightSleepMinutes == 120 && fallEngine.daySleepMinutes == 0)
    }
}
