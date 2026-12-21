import Foundation

/// Pure, sparse-first 7-day Rhythm calculator with exact wall-clock day/night overlap splitting.
/// Day window: 06:30–20:00 local wall clock. Night window: 20:00–06:30 local wall clock.
public enum RhythmEngine {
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
        let filteredEvents = events.filter { event in
            !event.isDeleted && (babyId == nil || event.babyId == babyId)
        }

        var sleepIntervals: [(start: Date, end: Date, isActive: Bool)] = []
        for event in filteredEvents {
            if case .sleep(let details) = event.payload, details.endedAtUtc > event.occurredAtUtc {
                sleepIntervals.append((start: event.occurredAtUtc, end: details.endedAtUtc, isActive: false))
            }
        }
        if let activeSleep, babyId == nil || activeSleep.babyId == babyId {
            let interval = activeSleep.resolvedCommitInterval(at: now, monotonic: monotonic)
            if interval.endedAtUtc > interval.startedAtUtc {
                sleepIntervals.append((start: interval.startedAtUtc, end: interval.endedAtUtc, isActive: true))
            }
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let todayStart = calendar.startOfDay(for: now)

        var summaries: [RhythmDaySummary] = []
        summaries.reserveCapacity(7)

        for daysAgo in 0..<7 {
            let dayStart = calendar.date(byAdding: .day, value: -daysAgo, to: todayStart) ?? todayStart
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(24 * 3600)
            let dateKey = CheckupSnapshot.localDateKey(for: dayStart, calendar: calendar)

            let morningBoundary =
                calendar.date(bySettingHour: 6, minute: 30, second: 0, of: dayStart)
                ?? dayStart.addingTimeInterval(6.5 * 3600)
            let eveningBoundary =
                calendar.date(bySettingHour: 20, minute: 0, second: 0, of: dayStart)
                ?? dayStart.addingTimeInterval(20.0 * 3600)

            var sleepArcs: [RhythmSleepArc] = []
            var daySleepSeconds: TimeInterval = 0
            var nightSleepSeconds: TimeInterval = 0

            let windows: [(start: Date, end: Date, isNight: Bool)] = [
                (dayStart, morningBoundary, true),
                (morningBoundary, eveningBoundary, false),
                (eveningBoundary, dayEnd, true),
            ]

            for interval in sleepIntervals {
                let clippedStart = max(interval.start, dayStart)
                let clippedEnd = min(interval.end, dayEnd)
                guard clippedEnd > clippedStart else { continue }

                for window in windows {
                    let subStart = max(clippedStart, window.start)
                    let subEnd = min(clippedEnd, window.end)
                    guard subEnd > subStart else { continue }

                    let elapsed = subEnd.timeIntervalSince(subStart)
                    if window.isNight {
                        nightSleepSeconds += elapsed
                    } else {
                        daySleepSeconds += elapsed
                    }

                    let startMin = minuteOfDay(for: subStart, dayStart: dayStart, dayEnd: dayEnd, calendar: calendar)
                    var endMin = minuteOfDay(for: subEnd, dayStart: dayStart, dayEnd: dayEnd, calendar: calendar)
                    if endMin <= startMin {
                        endMin = min(1440.0, startMin + max(0.5, elapsed / 60.0))
                    }

                    sleepArcs.append(
                        RhythmSleepArc(
                            startMinuteOfDay: startMin,
                            endMinuteOfDay: endMin,
                            isNight: window.isNight,
                            isActive: interval.isActive
                        ))
                }
            }

            sleepArcs.sort {
                if $0.startMinuteOfDay != $1.startMinuteOfDay {
                    return $0.startMinuteOfDay < $1.startMinuteOfDay
                }
                return $0.endMinuteOfDay < $1.endMinuteOfDay
            }

            var feedPoints: [RhythmFeedPoint] = []
            var feedCount = 0
            var bottleVolumeMl = 0
            var wetDiapers = 0
            var dirtyDiapers = 0
            var totalDiapers = 0
            var tummyTimeMinutes = 0
            var tummyTimeCount = 0

            for event in filteredEvents {
                guard event.occurredAtUtc >= dayStart && event.occurredAtUtc < dayEnd else { continue }
                switch event.payload {
                case .feed(let details):
                    feedCount += 1
                    if let ml = details.volumeMl, ml > 0 {
                        bottleVolumeMl += ml
                    }
                    let minute = minuteOfDay(
                        for: event.occurredAtUtc, dayStart: dayStart, dayEnd: dayEnd, calendar: calendar)
                    feedPoints.append(
                        RhythmFeedPoint(
                            minuteOfDay: minute,
                            method: details.method,
                            occurredAtUtc: event.occurredAtUtc
                        ))
                case .diaper(let details):
                    totalDiapers += 1
                    switch details.diaperType {
                    case .wet:
                        wetDiapers += 1
                    case .dirty:
                        dirtyDiapers += 1
                    case .both:
                        wetDiapers += 1
                        dirtyDiapers += 1
                    case nil:
                        break
                    }
                case .tummyTime(let details):
                    tummyTimeCount += 1
                    tummyTimeMinutes += max(0, details.durationMinutes)
                case .sleep:
                    break
                }
            }

            feedPoints.sort { $0.occurredAtUtc < $1.occurredAtUtc }

            let daySleepMin = Int((daySleepSeconds / 60.0).rounded())
            let nightSleepMin = Int((nightSleepSeconds / 60.0).rounded())
            let daySleepHours = roundOneDecimal(daySleepSeconds / 3600.0)
            let nightSleepHours = roundOneDecimal(nightSleepSeconds / 3600.0)
            let totalSleepHours = roundOneDecimal((daySleepSeconds + nightSleepSeconds) / 3600.0)
            let hasAny = !sleepArcs.isEmpty || feedCount > 0 || totalDiapers > 0 || tummyTimeCount > 0

            summaries.append(
                RhythmDaySummary(
                    dateKey: dateKey,
                    date: dayStart,
                    dayIndex: daysAgo,
                    sleepArcs: sleepArcs,
                    feedPoints: feedPoints,
                    daySleepMinutes: daySleepMin,
                    nightSleepMinutes: nightSleepMin,
                    daySleepHours: daySleepHours,
                    nightSleepHours: nightSleepHours,
                    totalSleepHours: totalSleepHours,
                    feedCount: feedCount,
                    bottleVolumeMl: bottleVolumeMl,
                    wetDiapers: wetDiapers,
                    dirtyDiapers: dirtyDiapers,
                    totalDiapers: totalDiapers,
                    tummyTimeMinutes: tummyTimeMinutes,
                    tummyTimeCount: tummyTimeCount,
                    hasAnyRecords: hasAny
                ))
        }

        return summaries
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
// Scratch line for the Fast lane 02 proof.
// Second scratch line.
