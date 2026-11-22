import Foundation
import Testing
@testable import LittleRhythmCore

@Suite("RhythmEngine")
struct RhythmEngineTests {
    @Test("Returns 7 days ordered today (0) to 6 days ago (6)")
    func sevenDayWindowAndOrdering() {
        let tz = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 15, minute: 0)
        let days = RhythmEngine.computeSevenDayRhythm(events: [], now: now, timeZone: tz)
        #expect(days.count == 7)
        #expect(days[0].dayIndex == 0)
        #expect(days[0].dateKey == "2026-11-21")
        #expect(days[6].dayIndex == 6)
        #expect(days[6].dateKey == "2026-11-15")
    }

    @Test("Midnight-crossing sleep clips accurately across local days without exceeding 1440 min")
    func midnightCrossingSleepClipping() {
        let tz = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let sleepStart = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 20, hour: 22, minute: 0)
        let sleepEnd = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 6, minute: 0)
        let sleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: sleepStart,
            timeZone: tz,
            payload: .sleep(SleepDetails(endedAtUtc: sleepEnd))
        )

        let days = RhythmEngine.computeSevenDayRhythm(events: [sleep], now: now, timeZone: tz)
        let today = days[0]
        let yesterday = days[1]

        #expect(yesterday.dateKey == "2026-11-20")
        #expect(yesterday.nightSleepMinutes == 120)
        #expect(yesterday.daySleepMinutes == 0)

        #expect(today.dateKey == "2026-11-21")
        #expect(today.nightSleepMinutes == 360)
        #expect(today.daySleepMinutes == 0)

        for arc in today.sleepArcs + yesterday.sleepArcs {
            #expect(arc.startMinuteOfDay >= 0.0 && arc.endMinuteOfDay <= 1440.0)
            #expect(arc.endMinuteOfDay > arc.startMinuteOfDay)
        }
    }

    @Test("Exact day/night interval overlap splits 23:00-07:30 and 19:00-21:00 (not midpoint)")
    func exactIntervalOverlapSplitNotMidpoint() {
        let tz = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 22, minute: 0)

        // 23:00 Nov 20 -> 07:30 Nov 21:
        // Nov 20: 23:00-24:00 = 60 min night
        // Nov 21: 00:00-06:30 = 390 min night, 06:30-07:30 = 60 min day
        let nightToMorning = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 20, hour: 23, minute: 0),
            timeZone: tz,
            payload: .sleep(SleepDetails(
                endedAtUtc: SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 7, minute: 30)
            ))
        )

        // 19:00 Nov 21 -> 21:00 Nov 21:
        // Nov 21: 19:00-20:00 = 60 min day, 20:00-21:00 = 60 min night
        let eveningBoundary = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 19, minute: 0),
            timeZone: tz,
            payload: .sleep(SleepDetails(
                endedAtUtc: SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 21, minute: 0)
            ))
        )

        let days = RhythmEngine.computeSevenDayRhythm(events: [nightToMorning, eveningBoundary], now: now, timeZone: tz)
        let nov21 = days[0]
        let nov20 = days[1]

        #expect(nov20.nightSleepMinutes == 60)
        #expect(nov20.daySleepMinutes == 0)

        #expect(nov21.nightSleepMinutes == 450)
        #expect(nov21.daySleepMinutes == 120)
        #expect(nov21.sleepArcs.filter { $0.isNight }.count == 2)
        #expect(nov21.sleepArcs.filter { !$0.isNight }.count == 2)
    }

    @Test("Active sleep draft contributes up to now and ignores rolled-back clock")
    func activeSleepAndClockRollbackSafety() {
        let tz = SyntheticFixtures.belgradeTZ
        let start = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let active = ActiveSleepDraft(
            startedAtUtc: start,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: start
        )

        let nowForward = start.addingTimeInterval(45 * 60)
        let forwardDays = RhythmEngine.computeSevenDayRhythm(events: [], activeSleep: active, now: nowForward, timeZone: tz)
        #expect(forwardDays[0].daySleepMinutes == 45)
        #expect(forwardDays[0].sleepArcs.first?.isActive == true)
        #expect(forwardDays[0].hasAnyRecords == true)

        let nowRolledBack = start.addingTimeInterval(-600)
        let rolledBackDays = RhythmEngine.computeSevenDayRhythm(events: [], activeSleep: active, now: nowRolledBack, timeZone: tz)
        #expect(rolledBackDays[0].daySleepMinutes == 0)
        #expect(rolledBackDays[0].sleepArcs.isEmpty)
        #expect(rolledBackDays[0].hasAnyRecords == false)
    }

    @Test("Sparse-day honesty distinguishes empty days from unspecified diaper entries")
    func sparseDayHonesty() {
        let tz = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 16, minute: 0)
        let unspecifiedDiaper = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 20, hour: 11, minute: 0),
            timeZone: tz,
            payload: .diaper(DiaperDetails(diaperType: nil))
        )

        let days = RhythmEngine.computeSevenDayRhythm(events: [unspecifiedDiaper], now: now, timeZone: tz)
        #expect(days[0].hasAnyRecords == false)
        #expect(days[1].hasAnyRecords == true)
        #expect(days[1].totalDiapers == 1)
        #expect(days[2].hasAnyRecords == false)
    }

    @Test("Europe/Belgrade DST spring-forward and fall-back compute exact elapsed sleep minutes")
    func belgradeDSTRhythmMinutes() {
        let tz = SyntheticFixtures.belgradeTZ

        // Spring forward: 2026-03-29 01:30 -> 03:30 = 60 actual min (all night < 06:30)
        let springStart = SyntheticFixtures.date(in: tz, year: 2026, month: 3, day: 29, hour: 1, minute: 30)
        let springEnd = SyntheticFixtures.date(in: tz, year: 2026, month: 3, day: 29, hour: 3, minute: 30)
        let springSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: springStart,
            timeZone: tz,
            payload: .sleep(SleepDetails(endedAtUtc: springEnd))
        )
        let springDays = RhythmEngine.computeSevenDayRhythm(events: [springSleep], now: springEnd.addingTimeInterval(3600), timeZone: tz)
        #expect(springDays[0].nightSleepMinutes == 60)

        // Fall back: 2026-10-24 23:30 UTC -> 2026-10-25 01:30 UTC = 120 actual min (all night < 06:30)
        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = SyntheticFixtures.gmtTZ
        let fallStart = utcCal.date(from: DateComponents(year: 2026, month: 10, day: 24, hour: 23, minute: 30))!
        let fallEnd = utcCal.date(from: DateComponents(year: 2026, month: 10, day: 25, hour: 1, minute: 30))!
        let fallSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: fallStart,
            timeZone: tz,
            payload: .sleep(SleepDetails(endedAtUtc: fallEnd))
        )
        let fallDays = RhythmEngine.computeSevenDayRhythm(events: [fallSleep], now: fallEnd.addingTimeInterval(3600), timeZone: tz)
        #expect(fallDays[0].nightSleepMinutes == 120)
    }
}
