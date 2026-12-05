import Foundation
import Testing

@testable import LittleRhythmCore

private typealias GuardFixtures = WeeklyChangeFixtures
private typealias GuardObs = WeeklyChangeObservation

@Suite("WeeklyChangeEvaluator Guard & Home Window (FD #27)")
struct WeeklyChangeGuardAndWindowTests {
    private let belgrade = SyntheticFixtures.belgradeTZ

    @Test("Logging-rate ±30% guard passes at exact 30% boundary")
    func loggingRateGuardPassesAtExactBoundary() {
        let now = GuardFixtures.belgradeDate(day: 22, hour: 14)
        let prev = GuardFixtures.paddedNights(days: Array(9...13), hour: 21, minutes: 180, diapers: 9)
        let plus30 = WeeklyChangeEvaluator.evaluate(
            events: prev + GuardFixtures.paddedNights(days: Array(16...20), hour: 21, minutes: 240, diapers: 12),
            now: now, timeZone: belgrade
        )
        #expect(
            plus30.sleepSummary.suppressionReason == nil && plus30.sleepSummary.previousEntriesPerQualifyingDay == 10.0)
        #expect(plus30.sleepSummary.currentEntriesPerQualifyingDay == 13.0)
        let expected = GuardObs.longestSleepLength(
            currentMinutes: 240, previousMinutes: 180, currentQualifyingNights: 5, previousQualifyingNights: 5
        )
        #expect(plus30.observations == [expected])

        let minus30 = WeeklyChangeEvaluator.evaluate(
            events: prev + GuardFixtures.paddedNights(days: Array(16...20), hour: 21, minutes: 240, diapers: 6),
            now: now, timeZone: belgrade
        )
        #expect(minus30.sleepSummary.suppressionReason == nil)
        #expect(minus30.sleepSummary.currentEntriesPerQualifyingDay == 7.0 && !minus30.observations.isEmpty)
    }

    @Test("Logging-rate guard trips on 50% shifts and isolates sleep from evening summaries")
    func loggingRateGuardTripsAndIsolatesSummaries() {
        let now = GuardFixtures.belgradeDate(day: 22, hour: 23)
        let prev = GuardFixtures.paddedNights(days: Array(9...13), hour: 21, minutes: 180, diapers: 9)
        let plus50 = WeeklyChangeEvaluator.evaluate(
            events: prev + GuardFixtures.paddedNights(days: Array(16...20), hour: 21, minutes: 240, diapers: 14),
            now: now, timeZone: belgrade
        )
        #expect(plus50.sleepSummary.suppressionReason == .loggingRateShifted && plus50.observations.isEmpty)

        let minus50 = WeeklyChangeEvaluator.evaluate(
            events: prev + GuardFixtures.paddedNights(days: Array(16...20), hour: 21, minutes: 240, diapers: 4),
            now: now, timeZone: belgrade
        )
        #expect(minus50.sleepSummary.suppressionReason == .loggingRateShifted && minus50.observations.isEmpty)

        let split = WeeklyChangeEvaluator.evaluate(events: independentGuardEvents(), now: now, timeZone: belgrade)
        #expect(
            split.sleepSummary.suppressionReason == .loggingRateShifted && split.eveningSummary.suppressionReason == nil
        )
        let expected = GuardObs.eveningFeedCluster(currentCount: 4, currentTotal: 4, previousCount: 1, previousTotal: 4)
        #expect(split.observations == [expected])
    }

    @Test("Filtering excludes deleted, future, and other-baby events while keeping CSV imports")
    func filteringExcludesDeletedFutureOtherBabyIncludesImports() throws {
        let now = GuardFixtures.belgradeDate(day: 22, hour: 14)
        let otherBaby = UUID()
        var events: [BabyEvent] = []
        for day in 9...12 {
            events.append(
                GuardFixtures.night(day: day + 1, hour: 0, minute: 30, minutes: 210, legacySourceId: "n-\(day)"))
            events.append(contentsOf: GuardFixtures.diapers(day: day, count: 1))
            events.append(
                GuardFixtures.night(day: day + 7, hour: 22, minute: 30, minutes: 240, legacySourceId: "c-\(day)"))
            if day > 9 { events.append(contentsOf: GuardFixtures.diapers(day: day + 7, count: 1)) }
        }
        events.append(GuardFixtures.night(day: 16, hour: 22, minutes: 420, deletedAtUtc: now))
        events.append(GuardFixtures.night(day: 22, hour: 22, minutes: 420))
        events.append(GuardFixtures.night(day: 16, hour: 22, minutes: 450, babyId: otherBaby))

        let report = WeeklyChangeEvaluator.evaluate(
            events: events, now: now, timeZone: belgrade, babyId: BabyProfile.defaultBabyId
        )
        #expect(report.sleepSummary.previousQualifyingNights == 4 && report.sleepSummary.currentQualifyingNights == 4)
        #expect(report.sleepSummary.currentLongestMinutes == 240)
        let monNight = try #require(report.currentWeek.nights.first { $0.dateKey == "2026-11-16" })
        #expect(monNight.totalDayEventsCount == 1)
        let exp = GuardObs.longestSleepBeforeMidnight(
            currentCount: 4, currentTotal: 4, previousCount: 0, previousTotal: 4)
        #expect(report.observations == [exp])
    }

    @Test("Two-phone originDeviceId mix combines partner events for observations and ±30% guard")
    func twoPhoneMixCombinesObservationsAndGuard() {
        let now = GuardFixtures.belgradeDate(day: 22, hour: 14)
        let combined = WeeklyChangeEvaluator.evaluate(events: twoPhoneMixedEvents(), now: now, timeZone: belgrade)
        let sleepObs = GuardObs.longestSleepBeforeMidnight(
            currentCount: 5, currentTotal: 5, previousCount: 0, previousTotal: 5
        )
        let feedObs = GuardObs.eveningFeedCluster(currentCount: 4, currentTotal: 5, previousCount: 1, previousTotal: 4)
        #expect(combined.observations.count == 2)
        #expect(combined.observations.contains(sleepObs) && combined.observations.contains(feedObs))

        let guardBase =
            GuardFixtures.paddedNights(days: Array(9...12), hour: 21, minutes: 180, diapers: 4, deviceId: "phone-a")
            + (9...12).flatMap { day in GuardFixtures.diapers(day: day, count: 5, deviceId: "phone-b") }
        let dropped = WeeklyChangeEvaluator.evaluate(
            events: guardBase
                + GuardFixtures.paddedNights(
                    days: Array(16...19), hour: 21, minutes: 240, diapers: 4, deviceId: "phone-a"
                ),
            now: now, timeZone: belgrade
        )
        #expect(dropped.sleepSummary.suppressionReason == .loggingRateShifted && dropped.observations.isEmpty)

        let steadyEvents =
            guardBase
            + GuardFixtures.paddedNights(days: Array(16...19), hour: 21, minutes: 240, diapers: 5, deviceId: "phone-a")
            + (16...19).flatMap { day in GuardFixtures.diapers(day: day, count: 6, deviceId: "phone-b") }
        let steady = WeeklyChangeEvaluator.evaluate(events: steadyEvents, now: now, timeZone: belgrade)
        #expect(steady.sleepSummary.suppressionReason == nil && !steady.observations.isEmpty)
    }

    @Test("Observation thresholds enforce minimum night counts and minute deltas cleanly")
    func observationMinimumThresholdsAndBoundaryDeltas() {
        let now = GuardFixtures.belgradeDate(day: 22, hour: 14)
        let events =
            (0..<4).flatMap { offset in
                [GuardFixtures.night(day: 10 + offset, hour: 0, minute: 30, minutes: 180)]
                    + GuardFixtures.diapers(day: 9 + offset, count: 4)
            }
            + [GuardFixtures.night(day: 16, hour: 22, minutes: 209)] + GuardFixtures.diapers(day: 16, count: 4)
            + (17...19).flatMap { day in
                [GuardFixtures.night(day: day + 1, hour: 0, minute: 30, minutes: 180)]
                    + GuardFixtures.diapers(day: day, count: 4)
            }
        let below = WeeklyChangeEvaluator.evaluate(events: events, now: now, timeZone: belgrade)
        #expect(below.sleepSummary.suppressionReason == nil && below.observations.isEmpty)

        let exact30 =
            GuardFixtures.paddedNights(days: Array(9...12), hour: 22, minutes: 180, diapers: 1)
            + GuardFixtures.paddedNights(days: Array(16...19), hour: 22, minutes: 210, diapers: 1)
        let atThreshold = WeeklyChangeEvaluator.evaluate(events: exact30, now: now, timeZone: belgrade)
        let expected = GuardObs.longestSleepLength(
            currentMinutes: 210, previousMinutes: 180, currentQualifyingNights: 4, previousQualifyingNights: 4
        )
        #expect(atThreshold.observations == [expected])
    }

    @Test("Daytime window, constants, active timers, dismissal, and next-week reset gate Home card")
    func daytimeWindowActiveTimersDismissAndNextWeekReset() {
        #expect(
            WeeklyChangeEvaluator.minimumQualifyingDays == 4 && WeeklyChangeEvaluator.eveningClusterMinimumFeeds == 3)
        #expect(WeeklyChangeEvaluator.maxLoggingRateRelativeDelta == 0.30)
        #expect(WeeklyChangeEvaluator.daytimeStartHour == 9 && WeeklyChangeEvaluator.daytimeEndHourExclusive == 20)

        let t0317 = GuardFixtures.belgradeDate(day: 22, hour: 3, minute: 17)
        let t0859 = GuardFixtures.belgradeDate(day: 22, hour: 8, minute: 59)
        let t0900 = GuardFixtures.belgradeDate(day: 22, hour: 9, minute: 0)
        let t1959 = GuardFixtures.belgradeDate(day: 22, hour: 19, minute: 59)
        let t2000 = GuardFixtures.belgradeDate(day: 22, hour: 20, minute: 0)
        #expect(
            [t0317, t0859, t2000].allSatisfy { !WeeklyChangeEvaluator.isDaytimeWindow(now: $0, timeZone: belgrade) })
        #expect([t0900, t1959].allSatisfy { WeeklyChangeEvaluator.isDaytimeWindow(now: $0, timeZone: belgrade) })

        let events =
            GuardFixtures.paddedNights(days: Array(9...12), hour: 22, minutes: 180, diapers: 1)
            + GuardFixtures.paddedNights(days: Array(16...19), hour: 22, minutes: 240, diapers: 1)
            + GuardFixtures.paddedNights(days: Array(23...26), hour: 22, minutes: 300, diapers: 1)
        let report = WeeklyChangeEvaluator.evaluate(events: events, now: t0900, timeZone: belgrade)
        let nextNow = GuardFixtures.belgradeDate(day: 29, hour: 12)
        let nextReport = WeeklyChangeEvaluator.evaluate(events: events, now: nextNow, timeZone: belgrade)
        #expect(nextReport.currentWeek.weekKey != report.currentWeek.weekKey)

        let fresh = WeeklyChangeCardState()
        #expect(canShow(report, fresh, at: t0900) && canShow(report, fresh, at: t1959))
        #expect([t0317, t0859, t2000].allSatisfy { !canShow(report, fresh, at: $0) })
        #expect(!canShow(report, fresh, at: t0900, activeTimers: true))
        let empty = WeeklyChangeEvaluator.evaluate(events: [], now: t0900, timeZone: belgrade)
        #expect(!canShow(empty, fresh, at: t0900))
        let dismissed = WeeklyChangeCardState(
            lastShownWeekKey: report.currentWeek.weekKey, lastDismissedWeekKey: report.currentWeek.weekKey
        )
        #expect(!canShow(report, dismissed, at: t0900) && canShow(nextReport, dismissed, at: nextNow))
    }

    @Test("ISO Monday-start week boundaries and legacy UserPreferences decoding work cleanly")
    func isoWeekBoundariesAndLegacyPreferencesDecoding() throws {
        let thursdayJan1 = GuardFixtures.belgradeDate(year: 2026, month: 1, day: 1, hour: 12)
        let report = WeeklyChangeEvaluator.evaluate(events: [], now: thursdayJan1, timeZone: belgrade)
        #expect(!report.currentWeek.weekKey.isEmpty && report.currentWeek.weekKey != report.previousWeek.weekKey)
        #expect(report.currentWeek.startDate < report.currentWeek.endDate)
        #expect(report.previousWeek.endDate <= report.currentWeek.startDate)
        let currKeys = Set((29...31).map { "2025-12-\($0)" } + (1...4).map { "2026-01-0\($0)" })
        let prevKeys = Set((22...28).map { "2025-12-\($0)" })
        #expect(Set(report.currentWeek.nights.map(\.dateKey)) == currKeys)
        #expect(Set(report.previousWeek.nights.map(\.dateKey)) == prevKeys)

        let legacyJSON = Data(#"{"hasCompletedOnboarding":true,"preferredLocale":"sr-Latn"}"#.utf8)
        let decodedLegacy = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decodedLegacy.weeklyChangeCardState == WeeklyChangeCardState())

        var prefs = UserPreferences()
        prefs.weeklyChangeCardState = WeeklyChangeCardState(
            lastShownWeekKey: "2026-W47", lastDismissedWeekKey: "2026-W47")
        let roundTripped = try JSONDecoder().decode(UserPreferences.self, from: try JSONEncoder().encode(prefs))
        #expect(roundTripped.weeklyChangeCardState.lastShownWeekKey == "2026-W47")
        #expect(roundTripped.weeklyChangeCardState.lastDismissedWeekKey == "2026-W47")
    }
}

extension WeeklyChangeGuardAndWindowTests {
    private func canShow(
        _ report: WeeklyChangeReport, _ cardState: WeeklyChangeCardState, at now: Date, activeTimers: Bool = false
    ) -> Bool {
        WeeklyChangeEvaluator.shouldShowHomeCard(
            report: report, cardState: cardState, now: now, timeZone: belgrade, hasActiveTimers: activeTimers
        )
    }

    private func independentGuardEvents() -> [BabyEvent] {
        var events =
            GuardFixtures.paddedNights(days: Array(9...11), hour: 21, minutes: 180, diapers: 3)
            + [GuardFixtures.night(day: 12, hour: 21, minutes: 180)]
            + GuardFixtures.feeds(day: 12, hours: [18, 19, 20])
            + GuardFixtures.paddedNights(days: Array(16...18), hour: 21, minutes: 240, diapers: 7)
            + [GuardFixtures.night(day: 19, hour: 21, minutes: 240)]
            + GuardFixtures.feeds(day: 19, hours: [18, 19, 20])
        for day in 13...15 {
            events += [GuardFixtures.feed(day: day, hour: 19)] + GuardFixtures.diapers(day: day, count: 3)
        }
        for day in 20...22 {
            events += GuardFixtures.feeds(day: day, hours: [18, 19, 20]) + GuardFixtures.diapers(day: day, count: 1)
        }
        return events
    }

    private func twoPhoneMixedEvents() -> [BabyEvent] {
        var events = (0..<5).flatMap { index -> [BabyEvent] in
            let device = index < 2 ? "phone-a" : "phone-b"
            return [
                GuardFixtures.night(day: 10 + index, hour: 0, minute: 30, minutes: 210, deviceId: device),
                GuardFixtures.night(day: 16 + index, hour: 22, minutes: 240, deviceId: device),
            ] + GuardFixtures.diapers(day: 9 + index, count: 6, deviceId: device)
        }
        events +=
            GuardFixtures.feeds(day: 9, hours: [18, 19], deviceId: "phone-a")
            + [GuardFixtures.feed(day: 9, hour: 20, deviceId: "phone-b")]
            + (10...12).map { day in GuardFixtures.feed(day: day, hour: 19, deviceId: day == 10 ? "phone-a" : "phone-b")
            }
        for day in 16...19 {
            events +=
                GuardFixtures.feeds(day: day, hours: [18, 19], deviceId: "phone-a")
                + [GuardFixtures.feed(day: day, hour: 20, deviceId: "phone-b")]
                + GuardFixtures.diapers(day: day, count: 4, deviceId: "phone-b")
        }
        return events + [GuardFixtures.feed(day: 20, hour: 19, deviceId: "phone-b")]
            + GuardFixtures.diapers(day: 20, count: 6, deviceId: "phone-a")
    }
}
