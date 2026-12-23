import Foundation
import Testing

@testable import LittleRhythmCore

private typealias Fixtures = WeeklyChangeFixtures
private typealias Obs = WeeklyChangeObservation

@Suite("WeeklyChangeEvaluator (FD #27)")
struct WeeklyChangeEvaluatorTests {
    private let belgrade = SyntheticFixtures.belgradeTZ
    private let newYork = SyntheticFixtures.newYorkTZ

    @Test("Sparse weeks below four qualifying days suppress observations and preserve counts")
    func sparseWeeksSuppressAndPreserveCounts() {
        let now = Fixtures.belgradeDate(day: 22, hour: 14)
        let empty = WeeklyChangeEvaluator.evaluate(events: [], now: now, timeZone: belgrade)
        #expect(empty.observations.isEmpty && empty.sleepSummary.suppressionReason == .insufficientNights)
        #expect(empty.eveningSummary.suppressionReason == .insufficientEvenings)
        #expect(empty.sleepSummary.currentLongestMinutes == nil && empty.sleepSummary.previousLongestMinutes == nil)

        var events =
            Fixtures.sparseBaseline() + [
                Fixtures.night(day: 16, hour: 22, minutes: 240), Fixtures.night(day: 17, hour: 22, minutes: 210),
                Fixtures.night(day: 19, hour: 0, minute: 30, minutes: 150),
            ]
        for day in 16...18 { events += Fixtures.feeds(day: day, hours: [18, 19, 20]) }

        let report = WeeklyChangeEvaluator.evaluate(events: events, now: now, timeZone: belgrade)
        #expect(report.observations.isEmpty && report.sleepSummary.suppressionReason == .insufficientNights)
        #expect(report.sleepSummary.currentQualifyingNights == 3 && report.sleepSummary.previousQualifyingNights == 5)
        #expect(
            report.sleepSummary.currentBeforeMidnightCount == 2 && report.sleepSummary.previousBeforeMidnightCount == 1)
        #expect(report.sleepSummary.currentLongestMinutes == 240 && report.sleepSummary.previousLongestMinutes == 240)
        #expect(report.eveningSummary.suppressionReason == .insufficientEvenings)
        #expect(
            report.eveningSummary.currentQualifyingEvenings == 3
                && report.eveningSummary.previousQualifyingEvenings == 4)
        #expect(report.eveningSummary.currentClusterEvenings == 3 && report.eveningSummary.previousClusterEvenings == 1)
    }

    @Test("Europe/Belgrade spring-forward (2026-03-29) and fall-back (2026-10-25) DST weeks")
    func belgradeDSTSpringForwardAndFallBackWeeks() throws {
        let springNow = Fixtures.utcDate(month: 3, day: 29, hour: 12)
        let springSleep = Fixtures.make(
            at: Fixtures.utcDate(month: 3, day: 28, hour: 22, minute: 30),
            payload: .sleep(SleepDetails(endedAtUtc: Fixtures.utcDate(month: 3, day: 29, hour: 2, minute: 30)))
        )
        let springReport = WeeklyChangeEvaluator.evaluate(events: [springSleep], now: springNow, timeZone: belgrade)
        #expect(springReport.currentWeek.nights.count == 7)
        let springNight = try #require(springReport.currentWeek.nights.first { $0.dateKey == "2026-03-28" })
        let springStretch = try #require(springNight.longestStretch)
        #expect(
            springNight.qualifies && springStretch.durationMinutes == 240 && springStretch.durationSeconds == 14_400)
        #expect(springStretch.startedBeforeMidnight && springStretch.wrapsMidnight)

        let fallNow = Fixtures.utcDate(month: 10, day: 25, hour: 13)
        let fallSleep = Fixtures.make(
            at: Fixtures.utcDate(month: 10, day: 24, hour: 22, minute: 30),
            payload: .sleep(SleepDetails(endedAtUtc: Fixtures.utcDate(month: 10, day: 25, hour: 3, minute: 30)))
        )
        let fallEvents =
            Fixtures.paddedNights(month: 10, days: Array(12...15) + Array(19...21), hour: 22, minutes: 240, diapers: 4)
            + Fixtures.diapers(month: 10, day: 24, count: 4) + [fallSleep]
        let fallReport = WeeklyChangeEvaluator.evaluate(events: fallEvents, now: fallNow, timeZone: belgrade)
        let fallNight = try #require(fallReport.currentWeek.nights.first { $0.dateKey == "2026-10-24" })
        let fallStretch = try #require(fallNight.longestStretch)
        #expect(fallStretch.durationMinutes == 300 && fallStretch.durationSeconds == 18_000)
        #expect(!fallStretch.startedBeforeMidnight && !fallStretch.wrapsMidnight)
        let expected = Obs.longestSleepLength(
            currentMinutes: 300, previousMinutes: 240, currentQualifyingNights: 4, previousQualifyingNights: 4
        )
        #expect(fallReport.observations == [expected])
    }

    @Test("Midnight-bridged sleeps and evening feed boundaries assign stretches and clusters")
    func midnightBridgedSleepsAndEveningBoundaries() throws {
        let now = Fixtures.belgradeDate(day: 22, hour: 14)
        let events: [BabyEvent] = [
            Fixtures.night(day: 17, hour: 22, minute: 30, minutes: 285),
            Fixtures.night(day: 17, hour: 13, minutes: 90),
            Fixtures.night(day: 17, hour: 2, minutes: 210),
            Fixtures.night(day: 18, hour: 22, minutes: 75),
            Fixtures.night(day: 19, hour: 0, minute: 30, minutes: 210),
            Fixtures.feed(day: 17, hour: 17, minute: 59), Fixtures.feed(day: 17, hour: 18, minute: 0),
            Fixtures.feed(day: 17, hour: 20, minute: 15), Fixtures.feed(day: 17, hour: 21, minute: 59),
            Fixtures.feed(day: 17, hour: 22, minute: 0),
            Fixtures.feed(day: 18, hour: 18, minute: 30), Fixtures.feed(day: 18, hour: 21, minute: 0),
        ]

        let report = WeeklyChangeEvaluator.evaluate(events: events, now: now, timeZone: belgrade)
        let tueNight = try #require(report.currentWeek.nights.first { $0.dateKey == "2026-11-17" })
        #expect(tueNight.id == "2026-11-17" && tueNight.allSleeps.count == 1 && tueNight.sleepEntryCount == 1)
        #expect(tueNight.longestStretch?.durationMinutes == 285)
        #expect(
            tueNight.longestStretch?.startedBeforeMidnight == true && tueNight.longestStretch?.wrapsMidnight == true)
        #expect(tueNight.longestStretch?.startMinuteOfDay == 1350.0 && tueNight.longestStretch?.endMinuteOfDay == 195.0)

        let wedNight = try #require(report.currentWeek.nights.first { $0.dateKey == "2026-11-18" })
        #expect(wedNight.allSleeps.count == 2 && wedNight.longestStretch?.durationMinutes == 210)
        #expect(wedNight.longestStretch?.startedBeforeMidnight == false)
        let thuNight = try #require(report.currentWeek.nights.first { $0.dateKey == "2026-11-19" })
        #expect(!thuNight.qualifies && thuNight.allSleeps.isEmpty)

        let tueEvening = try #require(report.currentWeek.evenings.first { $0.dateKey == "2026-11-17" })
        #expect(tueEvening.id == "2026-11-17" && tueEvening.feedCount == 3 && tueEvening.hasCluster)
        #expect(Set(tueEvening.feedMinutesOfDay) == Set([1080.0, 1215.0, 1319.0]))
        let wedEvening = try #require(report.currentWeek.evenings.first { $0.dateKey == "2026-11-18" })
        #expect(wedEvening.feedCount == 2 && wedEvening.qualifies && !wedEvening.hasCluster)
    }

    @Test("Foreign enteredTimeZoneId events evaluate against occurredAtUtc in evaluation timeZone")
    func foreignTimeZoneEventsEvaluatedInBelgrade() throws {
        let now = Fixtures.belgradeDate(day: 22, hour: 14)
        let sleepStart = Fixtures.utcDate(month: 11, day: 17, hour: 21, minute: 30)
        let sleepEnd = Fixtures.utcDate(month: 11, day: 18, hour: 2, minute: 30)
        let feedStart = Fixtures.utcDate(month: 11, day: 18, hour: 17, minute: 30)
        let nyEvent: (Date, EventPayload) -> BabyEvent = { date, payload in
            BabyEvent(
                occurredAtUtc: date, enteredTimeZoneId: newYork.identifier, enteredUtcOffsetSeconds: -18_000,
                payload: payload, createdAtUtc: date, updatedAtUtc: date
            )
        }
        let foreignSleep = nyEvent(sleepStart, .sleep(SleepDetails(endedAtUtc: sleepEnd)))
        let foreignFeed = nyEvent(feedStart, .feed(FeedDetails(method: .bottle, volumeMl: 90)))

        let bReport = WeeklyChangeEvaluator.evaluate(events: [foreignSleep, foreignFeed], now: now, timeZone: belgrade)
        let night = try #require(bReport.currentWeek.nights.first { $0.dateKey == "2026-11-17" })
        #expect(night.longestStretch?.durationMinutes == 300 && night.longestStretch?.startedBeforeMidnight == true)
        #expect(night.longestStretch?.startMinuteOfDay == 1350.0)
        let evening = try #require(bReport.currentWeek.evenings.first { $0.dateKey == "2026-11-18" })
        #expect(evening.feedCount == 1 && evening.feedMinutesOfDay == [1110.0])

        let nyReport = WeeklyChangeEvaluator.evaluate(events: [foreignSleep, foreignFeed], now: now, timeZone: newYork)
        let nyNight = try #require(nyReport.currentWeek.nights.first { $0.dateKey == "2026-11-17" })
        #expect(!nyNight.qualifies)
    }

    @Test("Observations are neutral in both directions and capped at two")
    func neutralBothWaysAndMaxTwoObservationsCap() {
        let now = Fixtures.belgradeDate(day: 22, hour: 14)
        let repA = WeeklyChangeEvaluator.evaluate(events: Fixtures.shorterAndFewer(), now: now, timeZone: belgrade)
        let shorterSleep = Obs.longestSleepLength(
            currentMinutes: 210, previousMinutes: 270, currentQualifyingNights: 5, previousQualifyingNights: 5
        )
        let fewer = Obs.eveningFeedCluster(currentCount: 1, currentTotal: 5, previousCount: 4, previousTotal: 5)
        #expect(
            repA.observations.count == 2 && repA.observations.contains(shorterSleep)
                && repA.observations.contains(fewer))

        let repB = WeeklyChangeEvaluator.evaluate(events: Fixtures.cappedTriggers(), now: now, timeZone: belgrade)
        let mid = Obs.longestSleepBeforeMidnight(currentCount: 4, currentTotal: 4, previousCount: 0, previousTotal: 4)
        let more = Obs.eveningFeedCluster(currentCount: 4, currentTotal: 4, previousCount: 1, previousTotal: 4)
        #expect(repB.observations.count == 2 && repB.observations.contains(mid) && repB.observations.contains(more))

        let reverseEvents =
            Fixtures.paddedNights(days: Array(9...12), hour: 22, minutes: 210, diapers: 2)
            + (16...19).flatMap { day -> [BabyEvent] in
                [Fixtures.night(day: day + 1, hour: 0, minute: 30, minutes: 210)] + Fixtures.diapers(day: day, count: 2)
            }
        let repC = WeeklyChangeEvaluator.evaluate(events: reverseEvents, now: now, timeZone: belgrade)
        let rev = Obs.longestSleepBeforeMidnight(currentCount: 0, currentTotal: 4, previousCount: 4, previousTotal: 4)
        #expect(repC.observations == [rev])
    }

    @Test("Running week counts only nights and evenings so far while a finished week stays 7")
    func runningWeekCountsOnlyNightsAndEveningsSoFar() {
        let mon0100 = Fixtures.belgradeDate(day: 16, hour: 1)
        let mon1400 = Fixtures.belgradeDate(day: 16, hour: 14)
        let mon2000 = Fixtures.belgradeDate(day: 16, hour: 20)
        let mon2200 = Fixtures.belgradeDate(day: 16, hour: 22)
        let tue0159 = Fixtures.belgradeDate(day: 17, hour: 1, minute: 59)
        let tue0200 = Fixtures.belgradeDate(day: 17, hour: 2)
        let wed1400 = Fixtures.belgradeDate(day: 18, hour: 14)
        let sun1904 = Fixtures.belgradeDate(day: 22, hour: 19, minute: 4)
        let sun2300 = Fixtures.belgradeDate(day: 22, hour: 23)

        // Monday before any night or evening has passed: running week is 0, finished week stays 7 even at 01:00.
        for mondayNow in [mon0100, mon1400, mon2000] {
            let report = WeeklyChangeEvaluator.evaluate(events: [], now: mondayNow, timeZone: belgrade)
            #expect(report.currentWeek.nightsSoFar == 0 && report.currentWeek.eveningsSoFar == 0)
            #expect(report.previousWeek.nightsSoFar == 7 && report.previousWeek.eveningsSoFar == 7)
        }

        // An entry already logged in Monday's live window counts that slot so qualifying never exceeds soFar.
        let monFeedOnly = WeeklyChangeEvaluator.evaluate(
            events: [Fixtures.feed(day: 16, hour: 19)], now: mon2000, timeZone: belgrade)
        #expect(monFeedOnly.currentWeek.nightsSoFar == 0 && monFeedOnly.currentWeek.eveningsSoFar == 1)
        let monSleepOnly = WeeklyChangeEvaluator.evaluate(
            events: [Fixtures.night(day: 16, hour: 18, minute: 30, minutes: 60)], now: mon2000, timeZone: belgrade)
        #expect(monSleepOnly.currentWeek.nightsSoFar == 1 && monSleepOnly.currentWeek.eveningsSoFar == 0)

        // Monday 22:00 closes the evening window; Tuesday 02:00 closes Monday's night window.
        let afterMonEvening = WeeklyChangeEvaluator.evaluate(events: [], now: mon2200, timeZone: belgrade)
        #expect(afterMonEvening.currentWeek.nightsSoFar == 0 && afterMonEvening.currentWeek.eveningsSoFar == 1)
        let beforeNightClose = WeeklyChangeEvaluator.evaluate(events: [], now: tue0159, timeZone: belgrade)
        #expect(beforeNightClose.currentWeek.nightsSoFar == 0 && beforeNightClose.currentWeek.eveningsSoFar == 1)
        let atNightClose = WeeklyChangeEvaluator.evaluate(events: [], now: tue0200, timeZone: belgrade)
        #expect(atNightClose.currentWeek.nightsSoFar == 1 && atNightClose.currentWeek.eveningsSoFar == 1)

        // Wednesday 14:00 with Monday and Tuesday logged: 2 of 2 nights and 2 of 2 evenings; previous stays 7.
        let monTue = [
            Fixtures.night(day: 16, hour: 21, minutes: 200), Fixtures.night(day: 17, hour: 21, minutes: 210),
            Fixtures.feed(day: 16, hour: 19), Fixtures.feed(day: 17, hour: 19),
        ]
        let wedReport = WeeklyChangeEvaluator.evaluate(events: monTue, now: wed1400, timeZone: belgrade)
        #expect(wedReport.currentWeek.nightsSoFar == 2 && wedReport.currentWeek.eveningsSoFar == 2)
        #expect(wedReport.sleepSummary.currentQualifyingNights == 2)
        #expect(wedReport.eveningSummary.currentQualifyingEvenings == 2)
        #expect(wedReport.previousWeek.nightsSoFar == 7 && wedReport.previousWeek.eveningsSoFar == 7)

        // Sunday 19:04 vs 23:00: Sunday evening closes at 22:00 while Sunday night stays open until Monday 02:00.
        let sunEarly = WeeklyChangeEvaluator.evaluate(events: [], now: sun1904, timeZone: belgrade)
        #expect(sunEarly.currentWeek.nightsSoFar == 6 && sunEarly.currentWeek.eveningsSoFar == 6)
        let sunLate = WeeklyChangeEvaluator.evaluate(events: [], now: sun2300, timeZone: belgrade)
        #expect(sunLate.currentWeek.nightsSoFar == 6 && sunLate.currentWeek.eveningsSoFar == 7)

        // Belgrade spring-forward (2026-03-29 01:59 CET -> 03:00 CEST) and fall-back (2026-10-25 01:59 -> 02:00 CEST).
        let springBefore = WeeklyChangeEvaluator.evaluate(
            events: [], now: Fixtures.utcDate(month: 3, day: 29, hour: 0, minute: 59), timeZone: belgrade)
        let springAfter = WeeklyChangeEvaluator.evaluate(
            events: [], now: Fixtures.utcDate(month: 3, day: 29, hour: 1, minute: 0), timeZone: belgrade)
        #expect(springBefore.currentWeek.nightsSoFar == 5 && springAfter.currentWeek.nightsSoFar == 6)
        let fallBefore = WeeklyChangeEvaluator.evaluate(
            events: [], now: Fixtures.utcDate(month: 10, day: 24, hour: 23, minute: 59), timeZone: belgrade)
        let fallAfter = WeeklyChangeEvaluator.evaluate(
            events: [], now: Fixtures.utcDate(month: 10, day: 25, hour: 0, minute: 0), timeZone: belgrade)
        #expect(fallBefore.currentWeek.nightsSoFar == 5 && fallAfter.currentWeek.nightsSoFar == 6)
    }
}

enum WeeklyChangeFixtures {
    static let belgrade = SyntheticFixtures.belgradeTZ
    static let gmt = SyntheticFixtures.gmtTZ

    static func belgradeDate(year: Int = 2026, month: Int = 11, day: Int, hour: Int, minute: Int = 0) -> Date {
        SyntheticFixtures.date(in: belgrade, year: year, month: month, day: day, hour: hour, minute: minute)
    }

    static func utcDate(year: Int = 2026, month: Int, day: Int, hour: Int, minute: Int = 0) -> Date {
        SyntheticFixtures.date(in: gmt, year: year, month: month, day: day, hour: hour, minute: minute)
    }

    static func make(
        at start: Date, payload: EventPayload, babyId: UUID = BabyProfile.defaultBabyId,
        deletedAtUtc: Date? = nil, deviceId: String? = nil, legacySourceId: String? = nil
    ) -> BabyEvent {
        BabyEvent(
            babyId: babyId, occurredAtUtc: start, enteredTimeZoneId: belgrade.identifier,
            enteredUtcOffsetSeconds: belgrade.secondsFromGMT(for: start), payload: payload, createdAtUtc: start,
            updatedAtUtc: start, deletedAtUtc: deletedAtUtc, originDeviceId: deviceId, legacySourceId: legacySourceId
        )
    }

    static func night(
        month: Int = 11, day: Int, hour: Int, minute: Int = 0, minutes: Int, babyId: UUID = BabyProfile.defaultBabyId,
        deletedAtUtc: Date? = nil, deviceId: String? = nil, legacySourceId: String? = nil
    ) -> BabyEvent {
        let start = belgradeDate(month: month, day: day, hour: hour, minute: minute)
        return make(
            at: start, payload: .sleep(SleepDetails(endedAtUtc: start.addingTimeInterval(Double(minutes) * 60))),
            babyId: babyId, deletedAtUtc: deletedAtUtc, deviceId: deviceId, legacySourceId: legacySourceId
        )
    }

    static func feed(day: Int, hour: Int, minute: Int = 0, deviceId: String? = nil) -> BabyEvent {
        make(
            at: belgradeDate(day: day, hour: hour, minute: minute),
            payload: .feed(FeedDetails(method: .breast, breastSide: .left)), deviceId: deviceId
        )
    }

    static func feeds(day: Int, hours: [Int], deviceId: String? = nil) -> [BabyEvent] {
        hours.map { hour in feed(day: day, hour: hour, deviceId: deviceId) }
    }

    static func diapers(month: Int = 11, day: Int, count: Int, deviceId: String? = nil) -> [BabyEvent] {
        (0..<count).map { offset in
            make(
                at: belgradeDate(month: month, day: day, hour: 9 + (offset % 8), minute: offset),
                payload: .diaper(DiaperDetails(diaperType: .wet)), deviceId: deviceId
            )
        }
    }

    static func paddedNights(
        month: Int = 11, days: [Int], hour: Int, minutes: Int, diapers count: Int, deviceId: String? = nil
    ) -> [BabyEvent] {
        days.flatMap { day in
            [night(month: month, day: day, hour: hour, minutes: minutes, deviceId: deviceId)]
                + diapers(month: month, day: day, count: count, deviceId: deviceId)
        }
    }

    static func sparseBaseline() -> [BabyEvent] {
        let nights =
            [night(day: 9, hour: 22, minute: 30, minutes: 240)]
            + (10...13).map { day in night(day: day + 1, hour: 0, minute: 30, minutes: 180) }
        return nights + feeds(day: 9, hours: [18, 19, 21]) + (10...12).map { day in feed(day: day, hour: 19) }
    }

    static func shorterAndFewer() -> [BabyEvent] {
        var out =
            paddedNights(days: Array(9...13), hour: 22, minutes: 270, diapers: 0)
            + paddedNights(days: Array(16...20), hour: 22, minutes: 210, diapers: 0)
        for day in 9...13 { out += feeds(day: day, hours: day <= 12 ? [18, 19, 21] : [19]) }
        for day in 16...20 { out += feeds(day: day, hours: day == 16 ? [18, 19, 21] : [19]) }
        return out + diapers(day: 13, count: 2) + (17...20).flatMap { day in diapers(day: day, count: 2) }
    }

    static func cappedTriggers() -> [BabyEvent] {
        (9...12).flatMap { day -> [BabyEvent] in
            let prev =
                [night(day: day + 1, hour: 0, minute: 30, minutes: 180)]
                + feeds(day: day, hours: day == 9 ? [18, 19, 21] : [19]) + diapers(day: day, count: 6)
            let curr =
                [night(day: day + 7, hour: 22, minutes: 300)]
                + feeds(day: day + 7, hours: [18, 19, 21]) + diapers(day: day + 7, count: 4)
            return prev + curr
        }
    }
}
