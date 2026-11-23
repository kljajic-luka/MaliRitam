import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("DST Transitions, Leap Day & Timezone Shift Characterization")
struct DSTTransitionTests {
    private func utcDate(year: Int, month: Int, day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SyntheticFixtures.gmtTZ
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: components))
    }

    @Test("America/New_York 23-hour spring-forward preserves exact sleep minutes and day/night split")
    func newYorkSpringForward23HourDay() throws {
        let timeZone = SyntheticFixtures.newYorkTZ
        // 2026-03-08 02:00 EST -> 03:00 EDT (23-hour local day)
        // Sleep: 01:30 EST (06:30 UTC) -> 07:30 EDT (11:30 UTC) = 300 actual min:
        // 01:30 EST..06:30 EDT = 240 min night; 06:30 EDT..07:30 EDT = 60 min day.
        let start = try utcDate(year: 2026, month: 3, day: 8, hour: 6, minute: 30)
        let end = try utcDate(year: 2026, month: 3, day: 8, hour: 11, minute: 30)
        let now = try utcDate(year: 2026, month: 3, day: 8, hour: 16, minute: 0)

        let sleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: start,
            timeZone: timeZone,
            payload: .sleep(SleepDetails(endedAtUtc: end))
        )
        let days = RhythmEngine.computeSevenDayRhythm(events: [sleep], now: now, timeZone: timeZone)
        let springDay = try #require(days.first)

        #expect(springDay.dateKey == "2026-03-08")
        #expect(springDay.nightSleepMinutes == 240)
        #expect(springDay.daySleepMinutes == 60)
        for arc in springDay.sleepArcs {
            #expect(arc.startMinuteOfDay >= 0.0 && arc.endMinuteOfDay <= 1440.0)
            #expect(arc.endMinuteOfDay > arc.startMinuteOfDay)
        }
    }

    @Test("America/New_York 25-hour fall-back preserves exact overnight sleep across repeated hour")
    func newYorkFallBack25HourDay() throws {
        let timeZone = SyntheticFixtures.newYorkTZ
        // 2026-11-01 02:00 EDT -> 01:00 EST (25-hour local day)
        // Sleep: 2026-10-31 23:00 EDT (03:00 UTC Nov 1) -> 2026-11-01 07:00 EST (12:00 UTC Nov 1)
        // Total = 9 real hours (540 min):
        // Oct 31: 23:00-24:00 EDT = 60 min night
        // Nov 01: 00:00 EDT..06:30 EST = 450 min night, 06:30..07:00 EST = 30 min day.
        let start = try utcDate(year: 2026, month: 11, day: 1, hour: 3, minute: 0)
        let end = try utcDate(year: 2026, month: 11, day: 1, hour: 12, minute: 0)
        let now = try utcDate(year: 2026, month: 11, day: 1, hour: 17, minute: 0)

        let sleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: start,
            timeZone: timeZone,
            payload: .sleep(SleepDetails(endedAtUtc: end))
        )
        let days = RhythmEngine.computeSevenDayRhythm(events: [sleep], now: now, timeZone: timeZone)

        #expect(days[1].dateKey == "2026-10-31")
        #expect(days[1].nightSleepMinutes == 60)
        #expect(days[0].dateKey == "2026-11-01")
        #expect(days[0].nightSleepMinutes == 450)
        #expect(days[0].daySleepMinutes == 30)
        for arc in days[0].sleepArcs + days[1].sleepArcs {
            #expect(arc.startMinuteOfDay >= 0.0 && arc.endMinuteOfDay <= 1440.0)
            #expect(arc.endMinuteOfDay > arc.startMinuteOfDay)
        }
    }

    @Test("Europe/Belgrade 25-hour fall-back splits overnight midnight and morning boundaries accurately")
    func belgradeFallBackOvernightSplit() throws {
        let timeZone = SyntheticFixtures.belgradeTZ
        // 2026-10-25 03:00 CEST -> 02:00 CET (25-hour local day)
        // Sleep: 2026-10-24 23:30 CEST (21:30 UTC) -> 2026-10-25 07:00 CET (06:00 UTC)
        // Oct 24: 23:30-24:00 = 30 min night
        // Oct 25: 00:00 CEST..06:30 CET = 450 min night, 06:30..07:00 CET = 30 min day
        let start = try utcDate(year: 2026, month: 10, day: 24, hour: 21, minute: 30)
        let end = try utcDate(year: 2026, month: 10, day: 25, hour: 6, minute: 0)
        let now = try utcDate(year: 2026, month: 10, day: 25, hour: 12, minute: 0)

        let sleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: start,
            timeZone: timeZone,
            payload: .sleep(SleepDetails(endedAtUtc: end))
        )
        let days = RhythmEngine.computeSevenDayRhythm(events: [sleep], now: now, timeZone: timeZone)

        #expect(days[1].dateKey == "2026-10-24")
        #expect(days[1].nightSleepMinutes == 30)
        #expect(days[0].dateKey == "2026-10-25")
        #expect(days[0].nightSleepMinutes == 450)
        #expect(days[0].daySleepMinutes == 30)
    }

    @Test("Leap day 2028-02-29 stays ordered inside 7-day rolling rhythm window")
    func leapDaySevenDayWindowOrdering() throws {
        let timeZone = SyntheticFixtures.belgradeTZ
        let leapFeedUtc = try utcDate(year: 2028, month: 2, day: 29, hour: 11, minute: 0)
        let now = try utcDate(year: 2028, month: 3, day: 2, hour: 12, minute: 0)
        let feed = SyntheticFixtures.makeEvent(
            occurredAtUtc: leapFeedUtc,
            timeZone: timeZone,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 90))
        )

        let days = RhythmEngine.computeSevenDayRhythm(events: [feed], now: now, timeZone: timeZone)
        let keys = days.map(\.dateKey)
        let expectedKeys = [
            "2028-03-02", "2028-03-01", "2028-02-29", "2028-02-28",
            "2028-02-27", "2028-02-26", "2028-02-25",
        ]
        #expect(keys == expectedKeys)
        #expect(days[2].feedCount == 1)
        #expect(days[2].bottleVolumeMl == 90)
        #expect(days[0].hasAnyRecords == false)
    }

    @Test("Cross-timezone travel renders Belgrade-recorded events accurately in New York local days")
    func crossTimezoneTravelRendering() throws {
        let feedUtc = try utcDate(year: 2026, month: 6, day: 15, hour: 2, minute: 30)
        let nowUtc = try utcDate(year: 2026, month: 6, day: 15, hour: 14, minute: 0)
        let feed = SyntheticFixtures.makeEvent(
            occurredAtUtc: feedUtc,
            timeZone: SyntheticFixtures.belgradeTZ,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )

        // In Belgrade (UTC+2), 02:30 UTC is 04:30 on June 15.
        let belgradeDays = RhythmEngine.computeSevenDayRhythm(
            events: [feed],
            now: nowUtc,
            timeZone: SyntheticFixtures.belgradeTZ
        )
        #expect(belgradeDays[0].dateKey == "2026-06-15")
        #expect(belgradeDays[0].feedCount == 1)

        // In New York (UTC-4), 02:30 UTC is 22:30 on June 14.
        let newYorkDays = RhythmEngine.computeSevenDayRhythm(
            events: [feed],
            now: nowUtc,
            timeZone: SyntheticFixtures.newYorkTZ
        )
        #expect(newYorkDays[0].dateKey == "2026-06-15")
        #expect(newYorkDays[0].feedCount == 0)
        #expect(newYorkDays[1].dateKey == "2026-06-14")
        #expect(newYorkDays[1].feedCount == 1)
    }

    @Test("Default baby UUID tuple matches canonical string and InMemoryFallbackRepository saves cleanly")
    func defaultBabyIdAndInMemoryFallbackContract() async throws {
        #expect(BabyProfile.defaultBabyId.uuidString == "00000000-0000-0000-0000-000000000001")

        let now = try utcDate(year: 2026, month: 11, day: 23, hour: 3, minute: 15)
        let repo = InMemoryFallbackRepository(now: now)
        let event = SyntheticFixtures.makeEvent(
            occurredAtUtc: now,
            payload: .diaper(DiaperDetails(diaperType: .wet))
        )
        try await repo.saveNewEvent(event)
        let active = try await repo.fetchActiveEvents(kind: nil, from: nil, to: nil)
        #expect(active.count == 1)
        #expect(active.first?.id == event.id)

        try await repo.eraseAllData()
        let afterErase = try await repo.fetchActiveEvents(kind: nil, from: nil, to: nil)
        #expect(afterErase.isEmpty)
    }
}
