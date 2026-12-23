import Foundation

/// Pure, sparse-first 7-day Rhythm calculator with exact wall-clock day/night overlap splitting.
/// Day window: 06:30–20:00 local wall clock. Night window: 20:00–06:30 local wall clock.
public enum RhythmEngine {
    private struct SleepSpan {
        let start: Date
        let end: Date
        let isActive: Bool
    }

    private struct DayWindow {
        let start: Date
        let end: Date
        let isNight: Bool
    }

    private struct DayPointTotals {
        var feedPoints: [RhythmFeedPoint] = []
        var feedCount = 0
        var bottleVolumeMl = 0
        var wetDiapers = 0
        var dirtyDiapers = 0
        var totalDiapers = 0
        var tummyTimeMinutes = 0
        var tummyTimeCount = 0
    }

    public static func computeSevenDayRhythm(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft? = nil,
        clock: any Clock,
        babyId: UUID? = nil
    ) -> [RhythmDaySummary] {
        computeSevenDayRhythm(
            events: events,
            activeSleep: activeSleep,
            now: clock.now,
            timeZone: clock.timeZone,
            babyId: babyId,
            monotonic: clock.monotonicSample()
        )
    }

    public static func computeSevenDayRhythm(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft? = nil,
        now: Date,
        timeZone: TimeZone,
        babyId: UUID? = nil,
        monotonic: MonotonicSample? = nil
    ) -> [RhythmDaySummary] {
        let filteredEvents = events.filter { !$0.isDeleted && (babyId == nil || $0.babyId == babyId) }
        let sleepSpans = collectSleepSpans(
            events: filteredEvents, activeSleep: activeSleep, now: now, babyId: babyId, monotonic: monotonic
        )

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let todayStart = calendar.startOfDay(for: now)

        return (0..<7).map { daysAgo in
            let dayStart = calendar.date(byAdding: .day, value: -daysAgo, to: todayStart) ?? todayStart
            let dayEnd =
                calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(24 * 3_600)
            return buildDaySummary(
                daysAgo: daysAgo,
                day: DateInterval(start: dayStart, end: dayEnd),
                events: filteredEvents,
                sleepSpans: sleepSpans,
                calendar: calendar
            )
        }
    }

    public static func developmentalStage(
        birthDateIso: String?,
        manualStage: DevelopmentalStage?,
        now: Date,
        timeZone: TimeZone
    ) -> DevelopmentalStage? {
        DevelopmentalStage.resolve(
            birthDateIso: birthDateIso,
            manualStage: manualStage,
            now: now,
            timeZone: timeZone
        )
    }

    private static func collectSleepSpans(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft?,
        now: Date,
        babyId: UUID?,
        monotonic: MonotonicSample?
    ) -> [SleepSpan] {
        var spans: [SleepSpan] = []
        for event in events {
            if case .sleep(let details) = event.payload, details.endedAtUtc > event.occurredAtUtc {
                spans.append(SleepSpan(start: event.occurredAtUtc, end: details.endedAtUtc, isActive: false))
            }
        }
        if let activeSleep, babyId == nil || activeSleep.babyId == babyId {
            let interval = activeSleep.resolvedCommitInterval(at: now, monotonic: monotonic)
            if interval.endedAtUtc > interval.startedAtUtc {
                spans.append(SleepSpan(start: interval.startedAtUtc, end: interval.endedAtUtc, isActive: true))
            }
        }
        return spans
    }

    private static func buildDaySummary(
        daysAgo: Int,
        day: DateInterval,
        events: [BabyEvent],
        sleepSpans: [SleepSpan],
        calendar: Calendar
    ) -> RhythmDaySummary {
        let dateKey = CheckupSnapshot.localDateKey(for: day.start, calendar: calendar)
        let sleepArcs = buildSleepArcs(
            sleepSpans: sleepSpans, dayStart: day.start, dayEnd: day.end, calendar: calendar
        )
        let mergedStretches = SleepIntervals.merge(
            sleepSpans.map { (start: $0.start, end: $0.end) },
            clippedTo: day
        )
        let dayNight = SleepIntervals.dayNightSeconds(mergedStretches, calendar: calendar)
        let points = collectDayPointTotals(events: events, dayStart: day.start, dayEnd: day.end, calendar: calendar)

        let daySleepMin = Int((dayNight.day / 60.0).rounded())
        let nightSleepMin = Int((dayNight.night / 60.0).rounded())
        let hasAny =
            !sleepArcs.isEmpty || points.feedCount > 0 || points.totalDiapers > 0 || points.tummyTimeCount > 0

        return RhythmDaySummary(
            dateKey: dateKey,
            date: day.start,
            dayIndex: daysAgo,
            sleepArcs: sleepArcs,
            feedPoints: points.feedPoints,
            daySleepMinutes: daySleepMin,
            nightSleepMinutes: nightSleepMin,
            daySleepHours: roundOneDecimal(dayNight.day / 3_600.0),
            nightSleepHours: roundOneDecimal(dayNight.night / 3_600.0),
            totalSleepHours: roundOneDecimal((dayNight.day + dayNight.night) / 3_600.0),
            feedCount: points.feedCount,
            bottleVolumeMl: points.bottleVolumeMl,
            wetDiapers: points.wetDiapers,
            dirtyDiapers: points.dirtyDiapers,
            totalDiapers: points.totalDiapers,
            tummyTimeMinutes: points.tummyTimeMinutes,
            tummyTimeCount: points.tummyTimeCount,
            hasAnyRecords: hasAny
        )
    }

    private static func buildSleepArcs(
        sleepSpans: [SleepSpan],
        dayStart: Date,
        dayEnd: Date,
        calendar: Calendar
    ) -> [RhythmSleepArc] {
        let morning =
            calendar.date(
                bySettingHour: SleepIntervals.dayStartHour, minute: SleepIntervals.dayStartMinute, second: 0,
                of: dayStart
            ) ?? dayStart.addingTimeInterval(6.5 * 3_600)
        let evening =
            calendar.date(bySettingHour: SleepIntervals.nightStartHour, minute: 0, second: 0, of: dayStart)
            ?? dayStart.addingTimeInterval(20.0 * 3_600)
        let windows = [
            DayWindow(start: dayStart, end: morning, isNight: true),
            DayWindow(start: morning, end: evening, isNight: false),
            DayWindow(start: evening, end: dayEnd, isNight: true),
        ]

        var arcs: [RhythmSleepArc] = []
        for span in sleepSpans {
            let clippedStart = max(span.start, dayStart)
            let clippedEnd = min(span.end, dayEnd)
            guard clippedEnd > clippedStart else { continue }
            for window in windows {
                let subStart = max(clippedStart, window.start)
                let subEnd = min(clippedEnd, window.end)
                guard subEnd > subStart else { continue }
                let elapsed = subEnd.timeIntervalSince(subStart)
                let startMin = minuteOfDay(for: subStart, dayStart: dayStart, dayEnd: dayEnd, calendar: calendar)
                var endMin = minuteOfDay(for: subEnd, dayStart: dayStart, dayEnd: dayEnd, calendar: calendar)
                if endMin <= startMin {
                    endMin = min(1440.0, startMin + max(0.5, elapsed / 60.0))
                }
                arcs.append(
                    RhythmSleepArc(
                        startMinuteOfDay: startMin,
                        endMinuteOfDay: endMin,
                        isNight: window.isNight,
                        isActive: span.isActive
                    )
                )
            }
        }
        return arcs.sorted {
            ($0.startMinuteOfDay, $0.endMinuteOfDay) < ($1.startMinuteOfDay, $1.endMinuteOfDay)
        }
    }

    private static func collectDayPointTotals(
        events: [BabyEvent],
        dayStart: Date,
        dayEnd: Date,
        calendar: Calendar
    ) -> DayPointTotals {
        var totals = DayPointTotals()
        for event in events where event.occurredAtUtc >= dayStart && event.occurredAtUtc < dayEnd {
            switch event.payload {
            case .feed(let details):
                totals.feedCount += 1
                if let volumeMl = details.volumeMl, volumeMl > 0 { totals.bottleVolumeMl += volumeMl }
                let minute = minuteOfDay(
                    for: event.occurredAtUtc, dayStart: dayStart, dayEnd: dayEnd, calendar: calendar
                )
                totals.feedPoints.append(
                    RhythmFeedPoint(minuteOfDay: minute, method: details.method, occurredAtUtc: event.occurredAtUtc)
                )
            case .diaper(let details):
                totals.totalDiapers += 1
                if details.diaperType == .wet || details.diaperType == .both { totals.wetDiapers += 1 }
                if details.diaperType == .dirty || details.diaperType == .both { totals.dirtyDiapers += 1 }
            case .tummyTime(let details):
                totals.tummyTimeCount += 1
                totals.tummyTimeMinutes += max(0, details.durationMinutes)
            case .sleep:
                break
            }
        }
        totals.feedPoints.sort { $0.occurredAtUtc < $1.occurredAtUtc }
        return totals
    }

    private static func minuteOfDay(
        for date: Date,
        dayStart: Date,
        dayEnd: Date,
        calendar: Calendar
    ) -> Double {
        if date <= dayStart { return 0.0 }
        if date >= dayEnd { return 1440.0 }
        let comps = calendar.dateComponents([.hour, .minute, .second], from: date)
        let minutes = Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0)) + Double(comps.second ?? 0) / 60.0
        return min(1440.0, max(0.0, minutes))
    }

    private static func roundOneDecimal(_ value: Double) -> Double {
        (value * 10.0).rounded() / 10.0
    }
}
