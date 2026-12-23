import Foundation

/// Pure, Linux-testable weekly change evaluator comparing this calendar week against the previous week
/// across shared history (`FD #27` D6, D7, D20–D24; spec §4). Strictly neutral with a `±30%` logging guard.
public enum WeeklyChangeEvaluator {
    public static let minimumQualifyingDays = 4
    public static let eveningClusterMinimumFeeds = 3
    public static let maxLoggingRateRelativeDelta = 0.30
    public static let daytimeStartHour = 9
    public static let daytimeEndHourExclusive = 20

    private static let minimumShareDelta = 0.25
    private static let minimumCountDelta = 2
    private static let minimumLongestLengthDeltaMinutes = 30

    public static func isDaytimeWindow(now: Date, timeZone: TimeZone) -> Bool {
        let calendar = makeISOCalendar(timeZone: timeZone)
        let hour = calendar.component(.hour, from: now)
        return hour >= daytimeStartHour && hour < daytimeEndHourExclusive
    }

    public static func shouldShowHomeCard(
        report: WeeklyChangeReport,
        cardState: WeeklyChangeCardState,
        now: Date,
        timeZone: TimeZone,
        hasActiveTimers: Bool
    ) -> Bool {
        guard !hasActiveTimers,
            !report.observations.isEmpty,
            isDaytimeWindow(now: now, timeZone: timeZone)
        else {
            return false
        }
        return cardState.lastDismissedWeekKey != report.currentWeek.weekKey
    }

    public static func evaluate(
        events: [BabyEvent],
        now: Date,
        timeZone: TimeZone,
        babyId: UUID? = nil
    ) -> WeeklyChangeReport {
        let calendar = makeISOCalendar(timeZone: timeZone)
        let currentStart = startOfWeek(containing: now, calendar: calendar)
        let previousStart = calendar.date(byAdding: .day, value: -7, to: currentStart) ?? currentStart
        let currentEnd = calendar.date(byAdding: .day, value: 7, to: currentStart) ?? currentStart
        let scanFloor = calendar.date(byAdding: .day, value: -1, to: previousStart) ?? previousStart
        let buckets = bucketEvents(events: events, since: scanFloor, now: now, babyId: babyId, calendar: calendar)

        let currentWeek = buildWeekRange(
            startDate: currentStart, endDate: currentEnd, buckets: buckets, now: now, calendar: calendar)
        let previousWeek = buildWeekRange(
            startDate: previousStart, endDate: currentStart, buckets: buckets, now: now, calendar: calendar
        )
        let sleepSummary = summarizeSleep(current: currentWeek, previous: previousWeek)
        let eveningSummary = summarizeEvenings(current: currentWeek, previous: previousWeek)

        var observations: [WeeklyChangeObservation] = []
        if let sleepObs = resolveSleepObservation(summary: sleepSummary) {
            observations.append(sleepObs)
        }
        if let eveningObs = resolveEveningObservation(summary: eveningSummary) {
            observations.append(eveningObs)
        }
        return WeeklyChangeReport(
            currentWeek: currentWeek,
            previousWeek: previousWeek,
            sleepSummary: sleepSummary,
            eveningSummary: eveningSummary,
            observations: Array(observations.prefix(2))
        )
    }
}

private struct WeeklyEventBuckets {
    var sleepsByNightKey: [String: [WeeklyChangeSleepStretch]] = [:]
    var eveningFeedsByDayKey: [String: [Double]] = [:]
    var totalByNightKey: [String: Int] = [:]
    var totalByDayKey: [String: Int] = [:]
}

extension WeeklyChangeEvaluator {
    private static func makeISOCalendar(timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        return calendar
    }

    private static func startOfWeek(containing date: Date, calendar: Calendar) -> Date {
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? calendar.startOfDay(for: date)
    }

    private static func weekKey(for weekStart: Date, calendar: Calendar) -> String {
        let year = calendar.component(.yearForWeekOfYear, from: weekStart)
        let week = calendar.component(.weekOfYear, from: weekStart)
        return String(format: "%04d-W%02d", year, week)
    }

    private static func wallClockMinutes(for date: Date, calendar: Calendar) -> Double {
        let comps = calendar.dateComponents([.hour, .minute, .second], from: date)
        return Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0)) + Double(comps.second ?? 0) / 60.0
    }

    private static func bucketEvents(
        events: [BabyEvent], since floorDate: Date, now: Date, babyId: UUID?, calendar: Calendar
    ) -> WeeklyEventBuckets {
        var buckets = WeeklyEventBuckets()
        let filtered = events.filter {
            !$0.isDeleted && $0.occurredAtUtc >= floorDate && $0.occurredAtUtc <= now
                && (babyId == nil || $0.babyId == babyId)
        }
        for event in filtered {
            let dayStart = calendar.startOfDay(for: event.occurredAtUtc)
            let calendarKey = CheckupSnapshot.localDateKey(for: dayStart, calendar: calendar)
            buckets.totalByDayKey[calendarKey, default: 0] += 1

            let hour = calendar.component(.hour, from: event.occurredAtUtc)
            var nightKey = calendarKey
            if case .sleep(let details) = event.payload, details.endedAtUtc > event.occurredAtUtc {
                if hour < 2, let previousDay = calendar.date(byAdding: .day, value: -1, to: dayStart) {
                    nightKey = CheckupSnapshot.localDateKey(for: previousDay, calendar: calendar)
                    buckets.sleepsByNightKey[nightKey, default: []].append(
                        makeSleepStretch(
                            event: event, endedAtUtc: details.endedAtUtc, beforeMidnight: false, calendar: calendar)
                    )
                } else if hour >= 18 {
                    buckets.sleepsByNightKey[nightKey, default: []].append(
                        makeSleepStretch(
                            event: event, endedAtUtc: details.endedAtUtc, beforeMidnight: true, calendar: calendar)
                    )
                }
            } else if case .feed = event.payload, hour >= 18 && hour < 22 {
                buckets.eveningFeedsByDayKey[calendarKey, default: []].append(
                    wallClockMinutes(for: event.occurredAtUtc, calendar: calendar)
                )
            }
            buckets.totalByNightKey[nightKey, default: 0] += 1
        }
        return buckets
    }

    private static func makeSleepStretch(
        event: BabyEvent, endedAtUtc: Date, beforeMidnight: Bool, calendar: Calendar
    ) -> WeeklyChangeSleepStretch {
        let durationSeconds = max(0.0, endedAtUtc.timeIntervalSince(event.occurredAtUtc))
        return WeeklyChangeSleepStretch(
            id: event.id.uuidString,
            startedAtUtc: event.occurredAtUtc,
            endedAtUtc: endedAtUtc,
            durationSeconds: durationSeconds,
            durationMinutes: Int((durationSeconds / 60.0).rounded()),
            startedBeforeMidnight: beforeMidnight,
            startMinuteOfDay: wallClockMinutes(for: event.occurredAtUtc, calendar: calendar),
            endMinuteOfDay: wallClockMinutes(for: endedAtUtc, calendar: calendar),
            wrapsMidnight: !calendar.isDate(event.occurredAtUtc, inSameDayAs: endedAtUtc)
        )
    }

    private static func buildWeekRange(
        startDate: Date, endDate: Date, buckets: WeeklyEventBuckets, now: Date, calendar: Calendar
    ) -> WeeklyChangeWeekRange {
        var nights: [WeeklyChangeNightRecord] = []
        var evenings: [WeeklyChangeEveningRecord] = []
        for offset in 0..<7 {
            let dayDate = calendar.date(byAdding: .day, value: offset, to: startDate) ?? startDate
            let dayKey = CheckupSnapshot.localDateKey(for: dayDate, calendar: calendar)
            let rawSleeps = (buckets.sleepsByNightKey[dayKey] ?? []).sorted {
                $0.startedAtUtc != $1.startedAtUtc ? $0.startedAtUtc < $1.startedAtUtc : $0.id < $1.id
            }
            let longest = rawSleeps.max { lhs, rhs in
                if lhs.durationSeconds != rhs.durationSeconds { return lhs.durationSeconds < rhs.durationSeconds }
                if lhs.startedAtUtc != rhs.startedAtUtc { return lhs.startedAtUtc > rhs.startedAtUtc }
                return lhs.id > rhs.id
            }
            nights.append(
                WeeklyChangeNightRecord(
                    dateKey: dayKey, date: dayDate, longestStretch: longest, allSleeps: rawSleeps,
                    sleepEntryCount: rawSleeps.count, totalDayEventsCount: buckets.totalByNightKey[dayKey] ?? 0
                )
            )
            let feeds = (buckets.eveningFeedsByDayKey[dayKey] ?? []).sorted()
            evenings.append(
                WeeklyChangeEveningRecord(
                    dateKey: dayKey, date: dayDate, feedMinutesOfDay: feeds, feedCount: feeds.count,
                    totalDayEventsCount: buckets.totalByDayKey[dayKey] ?? 0
                )
            )
        }
        let (nightsSoFar, eveningsSoFar) = WeeklyChangeWeekRange.countSoFar(
            nights: nights, evenings: evenings, endDate: endDate, now: now, calendar: calendar
        )
        return WeeklyChangeWeekRange(
            weekKey: weekKey(for: startDate, calendar: calendar), startDate: startDate, endDate: endDate,
            nights: nights, evenings: evenings, nightsSoFar: nightsSoFar, eveningsSoFar: eveningsSoFar
        )
    }

    private static func entriesPerQualifyingDay(counts: [Int]) -> Double {
        guard !counts.isEmpty else { return 0.0 }
        return Double(counts.reduce(0, +)) / Double(counts.count)
    }

    private static func isLoggingRateShifted(previousRate: Double, currentRate: Double) -> Bool {
        guard previousRate > 0 else { return currentRate > 0 }
        return abs(currentRate - previousRate) / previousRate > maxLoggingRateRelativeDelta + 1e-9
    }

    private static func summarizeSleep(
        current: WeeklyChangeWeekRange, previous: WeeklyChangeWeekRange
    ) -> WeeklyChangeSleepSummary {
        let currQualifying = current.nights.filter(\.qualifies)
        let prevQualifying = previous.nights.filter(\.qualifies)
        let currRate = entriesPerQualifyingDay(counts: currQualifying.map(\.totalDayEventsCount))
        let prevRate = entriesPerQualifyingDay(counts: prevQualifying.map(\.totalDayEventsCount))
        let reason: WeeklyChangeSuppressionReason?
        if currQualifying.count < minimumQualifyingDays || prevQualifying.count < minimumQualifyingDays {
            reason = .insufficientNights
        } else if isLoggingRateShifted(previousRate: prevRate, currentRate: currRate) {
            reason = .loggingRateShifted
        } else {
            reason = nil
        }
        return WeeklyChangeSleepSummary(
            currentQualifyingNights: currQualifying.count,
            previousQualifyingNights: prevQualifying.count,
            currentBeforeMidnightCount: currQualifying.filter { $0.longestStretch?.startedBeforeMidnight == true }
                .count,
            previousBeforeMidnightCount: prevQualifying.filter { $0.longestStretch?.startedBeforeMidnight == true }
                .count,
            currentLongestMinutes: currQualifying.compactMap { $0.longestStretch?.durationMinutes }.max(),
            previousLongestMinutes: prevQualifying.compactMap { $0.longestStretch?.durationMinutes }.max(),
            currentEntriesPerQualifyingDay: currRate,
            previousEntriesPerQualifyingDay: prevRate,
            suppressionReason: reason
        )
    }

    private static func summarizeEvenings(
        current: WeeklyChangeWeekRange, previous: WeeklyChangeWeekRange
    ) -> WeeklyChangeEveningSummary {
        let currQualifying = current.evenings.filter(\.qualifies)
        let prevQualifying = previous.evenings.filter(\.qualifies)
        let currRate = entriesPerQualifyingDay(counts: currQualifying.map(\.totalDayEventsCount))
        let prevRate = entriesPerQualifyingDay(counts: prevQualifying.map(\.totalDayEventsCount))
        let reason: WeeklyChangeSuppressionReason?
        if currQualifying.count < minimumQualifyingDays || prevQualifying.count < minimumQualifyingDays {
            reason = .insufficientEvenings
        } else if isLoggingRateShifted(previousRate: prevRate, currentRate: currRate) {
            reason = .loggingRateShifted
        } else {
            reason = nil
        }
        return WeeklyChangeEveningSummary(
            currentQualifyingEvenings: currQualifying.count,
            previousQualifyingEvenings: prevQualifying.count,
            currentClusterEvenings: currQualifying.filter(\.hasCluster).count,
            previousClusterEvenings: prevQualifying.filter(\.hasCluster).count,
            currentEntriesPerQualifyingDay: currRate,
            previousEntriesPerQualifyingDay: prevRate,
            suppressionReason: reason
        )
    }

    private static func resolveSleepObservation(summary: WeeklyChangeSleepSummary) -> WeeklyChangeObservation? {
        guard summary.suppressionReason == nil,
            summary.currentQualifyingNights > 0,
            summary.previousQualifyingNights > 0
        else { return nil }
        let currShare = Double(summary.currentBeforeMidnightCount) / Double(summary.currentQualifyingNights)
        let prevShare = Double(summary.previousBeforeMidnightCount) / Double(summary.previousQualifyingNights)
        let countDelta = abs(summary.currentBeforeMidnightCount - summary.previousBeforeMidnightCount)
        if abs(currShare - prevShare) >= minimumShareDelta && countDelta >= minimumCountDelta {
            return .longestSleepBeforeMidnight(
                currentCount: summary.currentBeforeMidnightCount,
                currentTotal: summary.currentQualifyingNights,
                previousCount: summary.previousBeforeMidnightCount,
                previousTotal: summary.previousQualifyingNights
            )
        }
        if let currMax = summary.currentLongestMinutes,
            let prevMax = summary.previousLongestMinutes,
            abs(currMax - prevMax) >= minimumLongestLengthDeltaMinutes
        {
            return .longestSleepLength(
                currentMinutes: currMax,
                previousMinutes: prevMax,
                currentQualifyingNights: summary.currentQualifyingNights,
                previousQualifyingNights: summary.previousQualifyingNights
            )
        }
        return nil
    }

    private static func resolveEveningObservation(summary: WeeklyChangeEveningSummary) -> WeeklyChangeObservation? {
        guard summary.suppressionReason == nil,
            summary.currentQualifyingEvenings > 0,
            summary.previousQualifyingEvenings > 0
        else { return nil }
        let currShare = Double(summary.currentClusterEvenings) / Double(summary.currentQualifyingEvenings)
        let prevShare = Double(summary.previousClusterEvenings) / Double(summary.previousQualifyingEvenings)
        let countDelta = abs(summary.currentClusterEvenings - summary.previousClusterEvenings)
        if abs(currShare - prevShare) >= minimumShareDelta && countDelta >= minimumCountDelta {
            return .eveningFeedCluster(
                currentCount: summary.currentClusterEvenings,
                currentTotal: summary.currentQualifyingEvenings,
                previousCount: summary.previousClusterEvenings,
                previousTotal: summary.previousQualifyingEvenings
            )
        }
        return nil
    }
}
