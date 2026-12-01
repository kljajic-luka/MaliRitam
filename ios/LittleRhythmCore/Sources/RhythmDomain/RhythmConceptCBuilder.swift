import Foundation

/// Pure Concept C timeline & 7-day strip builder (zero UI/DB dependencies, DST-exact).
public enum RhythmConceptCBuilder {
    public static let tonightWindowStartHour = 18
    public static let nightBandStartMinute = 20.0 * 60.0
    public static let nightBandEndMinute = 6.5 * 60.0

    /// Returns `.tonight` when opened between `21:00` and `07:00`, else `.calendarDay(0)`.
    public static func defaultMode(now: Date, timeZone: TimeZone) -> RhythmConceptCDisplayMode {
        MotionResolver.isNightCalm(date: now, timeZone: timeZone) ? .tonight : .calendarDay(0)
    }

    public static func buildSnapshot(
        mode: RhythmConceptCDisplayMode, events: [BabyEvent], activeSleep: ActiveSleepDraft? = nil,
        now: Date, timeZone: TimeZone, babyId: UUID? = nil, monotonic: MonotonicSample? = nil
    ) -> RhythmConceptCSnapshot {
        let calendar = makeCalendar(timeZone: timeZone)
        let bounds = resolveBounds(mode: mode, now: now, calendar: calendar)
        let activeEvents = filterEvents(events, babyId: babyId)
        let sleepInputs = collectSleepInputs(
            events: activeEvents, activeSleep: activeSleep, now: now, babyId: babyId, monotonic: monotonic
        )
        let blocks = buildSleepBlocks(
            inputs: sleepInputs, bounds: bounds, allowMidnightWrap: mode == .tonight, calendar: calendar
        )
        let markers = collectPointMarkers(events: activeEvents, bounds: bounds, calendar: calendar)
        let dayNight = computeDayNightOverlapSeconds(blocks: blocks, calendar: calendar)
        let totalSleepSeconds = blocks.reduce(0.0) { $0 + $1.durationSeconds }
        let longestSeconds = blocks.map(\.durationSeconds).max() ?? 0.0

        return RhythmConceptCSnapshot(
            mode: mode, dateKey: bounds.dateKey, windowStartUtc: bounds.windowStart, windowEndUtc: bounds.windowEnd,
            sleepBlocks: blocks, feedMarkers: markers.feeds, diaperMarkers: markers.diapers,
            totalSleepMinutes: Int((totalSleepSeconds / 60.0).rounded()),
            daySleepMinutes: Int((dayNight.day / 60.0).rounded()),
            nightSleepMinutes: Int((dayNight.night / 60.0).rounded()),
            longestSleepMinutes: Int((longestSeconds / 60.0).rounded()),
            feedCount: markers.feeds.count, diaperCount: markers.diapers.count,
            activeSleepStartedAtUtc: blocks.first(where: \.isActive)?.originalStartUtc,
            nowMinuteOfDay: bounds.nowMinute, futureStartMinute: bounds.futureStart, futureEndMinute: bounds.futureEnd,
            spannedDayIndices: bounds.spannedDayIndices,
            hourlySleepMinutes: computeHourlySleepMinutes(blocks: blocks, calendar: calendar),
            hasAnyRecords: !blocks.isEmpty || !markers.feeds.isEmpty || !markers.diapers.isEmpty
        )
    }

    public static func buildStripRows(
        events: [BabyEvent], activeSleep: ActiveSleepDraft? = nil,
        now: Date, timeZone: TimeZone, babyId: UUID? = nil, monotonic: MonotonicSample? = nil
    ) -> [RhythmStripDayRow] {
        let calendar = makeCalendar(timeZone: timeZone)
        let todayStart = calendar.startOfDay(for: now)
        let activeEvents = filterEvents(events, babyId: babyId)
        let sleepInputs = collectSleepInputs(
            events: activeEvents, activeSleep: activeSleep, now: now, babyId: babyId, monotonic: monotonic
        )

        return (0..<7).map { dayIndex in
            let bounds = resolveBounds(mode: .calendarDay(dayIndex), now: now, calendar: calendar)
            let dayStart = calendar.date(byAdding: .day, value: -dayIndex, to: todayStart) ?? todayStart
            let blocks = buildSleepBlocks(
                inputs: sleepInputs, bounds: bounds, allowMidnightWrap: false, calendar: calendar
            )
            let markers = collectPointMarkers(events: activeEvents, bounds: bounds, calendar: calendar)
            let totalMinutes = Int((blocks.reduce(0.0) { $0 + $1.durationSeconds } / 60.0).rounded())
            return RhythmStripDayRow(
                dateKey: bounds.dateKey, date: dayStart, dayIndex: dayIndex, sleepBlocks: blocks,
                feedMinutes: markers.feeds.map(\.minuteOfDay), diaperMinutes: markers.diapers.map(\.minuteOfDay),
                nowMinuteOfDay: dayIndex == 0 ? bounds.nowMinute : nil, totalSleepMinutes: totalMinutes,
                feedCount: markers.feeds.count, diaperCount: markers.diapers.count,
                hasAnyRecords: !blocks.isEmpty || !markers.feeds.isEmpty || !markers.diapers.isEmpty
            )
        }
    }
}

private struct WindowBounds {
    let windowStart: Date
    let windowEnd: Date
    let includeUpperBound: Bool
    let dateKey: String
    let nowMinute: Double?
    let futureStart: Double?
    let futureEnd: Double?
    let spannedDayIndices: [Int]
}

private struct RawSleepInput {
    let id: String
    let start: Date
    let end: Date
    let isActive: Bool
}

extension RhythmConceptCBuilder {
    private static func makeCalendar(timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    private static func filterEvents(_ events: [BabyEvent], babyId: UUID?) -> [BabyEvent] {
        events.filter { !$0.isDeleted && (babyId == nil || $0.babyId == babyId) }
    }

    private static func resolveBounds(
        mode: RhythmConceptCDisplayMode, now: Date, calendar: Calendar
    ) -> WindowBounds {
        let todayStart = calendar.startOfDay(for: now)
        let nowMin = wallClockMinute(for: now, calendar: calendar)
        switch mode {
        case .tonight:
            let hour = calendar.component(.hour, from: now)
            let startDay =
                hour < tonightWindowStartHour
                ? (calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart)
                : todayStart
            let windowStart =
                calendar.date(bySettingHour: tonightWindowStartHour, minute: 0, second: 0, of: startDay)
                ?? startDay.addingTimeInterval(Double(tonightWindowStartHour) * 3600.0)
            let nextDayAt18 =
                calendar.date(byAdding: .day, value: 1, to: windowStart)
                ?? windowStart.addingTimeInterval(24.0 * 3600.0)
            return WindowBounds(
                windowStart: windowStart, windowEnd: min(max(now, windowStart), nextDayAt18),
                includeUpperBound: true,
                dateKey: CheckupSnapshot.localDateKey(for: todayStart, calendar: calendar),
                nowMinute: nowMin, futureStart: nowMin, futureEnd: Double(tonightWindowStartHour) * 60.0,
                spannedDayIndices: hour < tonightWindowStartHour ? [0, 1] : [0]
            )

        case .calendarDay(let rawIndex):
            let index = min(max(0, rawIndex), 6)
            let dayStart = calendar.date(byAdding: .day, value: -index, to: todayStart) ?? todayStart
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)
            return WindowBounds(
                windowStart: dayStart, windowEnd: dayEnd,
                includeUpperBound: false,
                dateKey: CheckupSnapshot.localDateKey(for: dayStart, calendar: calendar),
                nowMinute: index == 0 ? nowMin : nil,
                futureStart: index == 0 ? nowMin : nil, futureEnd: index == 0 ? 1440.0 : nil,
                spannedDayIndices: [index]
            )
        }
    }

    private static func collectSleepInputs(
        events: [BabyEvent], activeSleep: ActiveSleepDraft?, now: Date, babyId: UUID?, monotonic: MonotonicSample?
    ) -> [RawSleepInput] {
        var result: [RawSleepInput] = []
        for event in events {
            if case .sleep(let details) = event.payload, details.endedAtUtc > event.occurredAtUtc {
                result.append(
                    RawSleepInput(
                        id: event.id.uuidString, start: event.occurredAtUtc, end: details.endedAtUtc, isActive: false
                    )
                )
            }
        }
        if let activeSleep, babyId == nil || activeSleep.babyId == babyId {
            let interval = activeSleep.resolvedCommitInterval(at: now, monotonic: monotonic)
            if interval.endedAtUtc > interval.startedAtUtc {
                result.append(
                    RawSleepInput(
                        id: "active-sleep", start: interval.startedAtUtc, end: interval.endedAtUtc, isActive: true
                    )
                )
            }
        }
        return result.sorted { $0.start < $1.start }
    }

    private static func buildSleepBlocks(
        inputs: [RawSleepInput], bounds: WindowBounds, allowMidnightWrap: Bool, calendar: Calendar
    ) -> [RhythmConceptCSleepBlock] {
        inputs.compactMap { input in
            let clippedStart = max(input.start, bounds.windowStart)
            let clippedEnd = min(input.end, bounds.windowEnd)
            guard clippedEnd > clippedStart else { return nil }
            let duration = clippedEnd.timeIntervalSince(clippedStart)
            let arc = resolveArcMinutes(
                clipped: (clippedStart, clippedEnd), bounds: bounds,
                allowMidnightWrap: allowMidnightWrap, calendar: calendar
            )
            let activeInWindow = input.isActive && bounds.nowMinute != nil && input.end <= bounds.windowEnd
            return RhythmConceptCSleepBlock(
                id: input.id, startUtc: clippedStart, endUtc: clippedEnd,
                originalStartUtc: input.start, originalEndUtc: input.end,
                startMinute: arc.start, endMinute: arc.end, wrapsMidnight: arc.wraps,
                durationSeconds: duration, fullDurationSeconds: input.end.timeIntervalSince(input.start),
                isActive: activeInWindow, isBridgedAcrossMidnight: !calendar.isDate(input.start, inSameDayAs: input.end)
            )
        }
    }

    private struct ResolvedArcMinutes {
        let start: Double
        let end: Double
        let wraps: Bool
    }

    private static func resolveArcMinutes(
        clipped: (start: Date, end: Date), bounds: WindowBounds,
        allowMidnightWrap: Bool, calendar: Calendar
    ) -> ResolvedArcMinutes {
        let duration = clipped.end.timeIntervalSince(clipped.start)
        let sameLocalDay = calendar.isDate(clipped.start, inSameDayAs: clipped.end)
        let startMin =
            (!allowMidnightWrap && clipped.start <= bounds.windowStart)
            ? 0.0 : wallClockMinute(for: clipped.start, calendar: calendar)
        if allowMidnightWrap && !sameLocalDay {
            let rawEnd = wallClockMinute(for: clipped.end, calendar: calendar)
            if rawEnd == 0.0 { return ResolvedArcMinutes(start: startMin, end: 1440.0, wraps: false) }
            return ResolvedArcMinutes(start: startMin, end: rawEnd, wraps: rawEnd < startMin)
        }
        if !allowMidnightWrap && clipped.end >= bounds.windowEnd {
            return ResolvedArcMinutes(start: startMin, end: 1440.0, wraps: false)
        }
        let rawEnd = wallClockMinute(for: clipped.end, calendar: calendar)
        // Guard DST fall-back repeated hour so clock-backward wall times never invert into a 359° wrap.
        let safeEnd = rawEnd > startMin ? rawEnd : min(1440.0, startMin + max(1.0, duration / 60.0))
        return ResolvedArcMinutes(start: startMin, end: safeEnd, wraps: false)
    }

    private static func collectPointMarkers(
        events: [BabyEvent], bounds: WindowBounds, calendar: Calendar
    ) -> (feeds: [RhythmConceptCFeedMarker], diapers: [RhythmConceptCDiaperMarker]) {
        var feeds: [RhythmConceptCFeedMarker] = []
        var diapers: [RhythmConceptCDiaperMarker] = []
        for event in events {
            let withinUpper =
                bounds.includeUpperBound
                ? (event.occurredAtUtc <= bounds.windowEnd)
                : (event.occurredAtUtc < bounds.windowEnd)
            guard event.occurredAtUtc >= bounds.windowStart && withinUpper else { continue }
            let minute = wallClockMinute(for: event.occurredAtUtc, calendar: calendar)
            switch event.payload {
            case .feed(let details):
                feeds.append(
                    RhythmConceptCFeedMarker(
                        id: event.id.uuidString, occurredAtUtc: event.occurredAtUtc, minuteOfDay: minute,
                        method: details.method, breastSide: details.breastSide, volumeMl: details.volumeMl
                    )
                )
            case .diaper(let details):
                diapers.append(
                    RhythmConceptCDiaperMarker(
                        id: event.id.uuidString, occurredAtUtc: event.occurredAtUtc,
                        minuteOfDay: minute, diaperType: details.diaperType
                    )
                )
            case .sleep, .tummyTime: break
            }
        }
        return (
            feeds.sorted { $0.occurredAtUtc < $1.occurredAtUtc },
            diapers.sorted { $0.occurredAtUtc < $1.occurredAtUtc }
        )
    }

    private static func computeDayNightOverlapSeconds(
        blocks: [RhythmConceptCSleepBlock], calendar: Calendar
    ) -> (day: TimeInterval, night: TimeInterval) {
        var daySeconds: TimeInterval = 0
        var nightSeconds: TimeInterval = 0
        for block in blocks {
            var cursor = calendar.startOfDay(for: block.startUtc)
            while cursor < block.endUtc {
                let nextDay = calendar.date(byAdding: .day, value: 1, to: cursor) ?? cursor.addingTimeInterval(86_400)
                let morning =
                    calendar.date(bySettingHour: 6, minute: 30, second: 0, of: cursor)
                    ?? cursor.addingTimeInterval(6.5 * 3600.0)
                let evening =
                    calendar.date(bySettingHour: 20, minute: 0, second: 0, of: cursor)
                    ?? cursor.addingTimeInterval(20.0 * 3600.0)
                for (segStart, segEnd, isNight) in [
                    (cursor, morning, true), (morning, evening, false), (evening, nextDay, true),
                ] {
                    let overlap = min(block.endUtc, segEnd).timeIntervalSince(max(block.startUtc, segStart))
                    if overlap > 0 { if isNight { nightSeconds += overlap } else { daySeconds += overlap } }
                }
                cursor = nextDay
            }
        }
        return (daySeconds, nightSeconds)
    }

    private static func computeHourlySleepMinutes(blocks: [RhythmConceptCSleepBlock], calendar: Calendar) -> [Int] {
        var buckets = Array(repeating: 0.0, count: 24)
        for block in blocks {
            var cursor = block.startUtc
            while cursor < block.endUtc {
                let hour = min(max(0, calendar.component(.hour, from: cursor)), 23)
                let nextHour =
                    calendar.nextDate(
                        after: cursor, matching: DateComponents(minute: 0, second: 0), matchingPolicy: .nextTime
                    ) ?? cursor.addingTimeInterval(3600.0)
                let sliceEnd = min(block.endUtc, max(nextHour, cursor.addingTimeInterval(1.0)))
                buckets[hour] += sliceEnd.timeIntervalSince(cursor) / 60.0
                cursor = sliceEnd
            }
        }
        return buckets.map { min(60, Int($0.rounded())) }
    }

    private static func wallClockMinute(for date: Date, calendar: Calendar) -> Double {
        let comps = calendar.dateComponents([.hour, .minute, .second], from: date)
        let mins = Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0)) + Double(comps.second ?? 0) / 60.0
        return min(1440.0, max(0.0, mins))
    }
}
