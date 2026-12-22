import Foundation

/// What the dial counts, and the entries it steps through (`FD #32`, `FL-R1`).
extension RhythmConceptCBuilder {
    static let runningSleepId = "active-sleep"

    /// The time asleep without overlaps. Two entries can cover the same hour (an edit, a second phone, an import):
    /// each keeps its own arc, and the hour counts once.
    static func stretchesAsleep(_ blocks: [RhythmConceptCSleepBlock]) -> [DateInterval] {
        blocks.sorted { $0.startUtc < $1.startUtc }.reduce(into: []) { stretches, block in
            if let last = stretches.last, block.startUtc <= last.end {
                stretches[stretches.count - 1].end = max(last.end, block.endUtc)
            } else {
                stretches.append(DateInterval(start: block.startUtc, end: block.endUtc))
            }
        }
    }

    static func asleepMinutes(_ blocks: [RhythmConceptCSleepBlock]) -> Int {
        Int((stretchesAsleep(blocks).reduce(0) { $0 + $1.duration } / 60).rounded())
    }

    static func computeDayNightOverlapSeconds(
        _ stretches: [DateInterval], calendar: Calendar
    ) -> (day: TimeInterval, night: TimeInterval) {
        var daySeconds: TimeInterval = 0
        var nightSeconds: TimeInterval = 0
        for stretch in stretches {
            var cursor = calendar.startOfDay(for: stretch.start)
            while cursor < stretch.end {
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
                    let overlap = min(stretch.end, segEnd).timeIntervalSince(max(stretch.start, segStart))
                    if overlap > 0 { if isNight { nightSeconds += overlap } else { daySeconds += overlap } }
                }
                cursor = nextDay
            }
        }
        return (daySeconds, nightSeconds)
    }

    static func computeHourlySleepMinutes(_ stretches: [DateInterval], calendar: Calendar) -> [Int] {
        var buckets = Array(repeating: 0.0, count: 24)
        for stretch in stretches {
            var cursor = stretch.start
            while cursor < stretch.end {
                let hour = min(max(0, calendar.component(.hour, from: cursor)), 23)
                let nextHour =
                    calendar.nextDate(
                        after: cursor, matching: DateComponents(minute: 0, second: 0), matchingPolicy: .nextTime
                    ) ?? cursor.addingTimeInterval(3600.0)
                let sliceEnd = min(stretch.end, max(nextHour, cursor.addingTimeInterval(1.0)))
                buckets[hour] += sliceEnd.timeIntervalSince(cursor) / 60.0
                cursor = sliceEnd
            }
        }
        return buckets.map { min(60, Int($0.rounded())) }
    }
}

extension RhythmConceptCSleepBlock {
    /// Not over yet, also on the day before, where its arc stops at midnight. It has no end to show.
    public var isRunning: Bool { id == RhythmConceptCBuilder.runningSleepId }
}

extension RhythmConceptCSnapshot {
    /// Sleep of this window that is not part of the running one, so a live total adds only the running time.
    public var sleepSecondsBesidesActive: TimeInterval {
        RhythmConceptCBuilder.stretchesAsleep(sleepBlocks).reduce(0) { $0 + $1.duration }
            - (sleepBlocks.first(where: \.isActive)?.durationSeconds ?? 0)
    }

    /// Every entry on the dial in time order. A sleep cut by the window counts from where its arc starts.
    /// Only sleep, feeds and diapers exist here: private `Dnevna nega` never enters a snapshot.
    public var entriesInOrder: [RhythmConceptCEventRef] {
        let entries: [(start: Date, ref: RhythmConceptCEventRef)] =
            sleepBlocks.map { ($0.startUtc, .sleep($0)) } + feedMarkers.map { ($0.occurredAtUtc, .feed($0)) }
            + diaperMarkers.map { ($0.occurredAtUtc, .diaper($0)) }
        return entries.sorted { ($0.start, $0.ref.id) < ($1.start, $1.ref.id) }.map(\.ref)
    }

    /// The entry as it is now, or `nil` once it was removed or left the window.
    public func entry(_ id: String) -> RhythmConceptCEventRef? { entriesInOrder.first { $0.id == id } }

    /// The entry one step later (`1`) or earlier (`-1`). With none picked, later begins at the first entry of the
    /// window and earlier at the last.
    public func entry(from id: String?, step: Int) -> RhythmConceptCEventRef? {
        let entries = entriesInOrder
        guard let index = entries.firstIndex(where: { $0.id == id }) else {
            return step > 0 ? entries.first : entries.last
        }
        return entries.indices.contains(index + step) ? entries[index + step] : nil
    }
}
