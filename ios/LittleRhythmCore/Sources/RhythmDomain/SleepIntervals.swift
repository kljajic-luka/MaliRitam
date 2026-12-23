import Foundation

/// Shared sleep-interval merging and local day/night splitting for every sleep total (`RhythmDomain`).
/// Entries stay separate in lists, maps, and dial arcs; only summed sleep totals merge overlaps.
public enum SleepIntervals {
    public static let dayStartHour = 6
    public static let dayStartMinute = 30
    public static let nightStartHour = 20

    /// Merges overlapping or abutting spans into sorted, non-overlapping stretches.
    /// Spans with `end <= start` are ignored.
    public static func merge(_ spans: [(start: Date, end: Date)]) -> [DateInterval] {
        spans
            .filter { $0.end > $0.start }
            .sorted { $0.start < $1.start }
            .reduce(into: []) { merged, span in
                if let last = merged.last, span.start <= last.end {
                    merged[merged.count - 1].end = max(last.end, span.end)
                } else {
                    merged.append(DateInterval(start: span.start, end: span.end))
                }
            }
    }

    /// Clips each valid span to `window` and merges overlapping or abutting portions.
    public static func merge(
        _ spans: [(start: Date, end: Date)],
        clippedTo window: DateInterval
    ) -> [DateInterval] {
        guard window.end > window.start else { return [] }
        return merge(
            spans.compactMap { span in
                guard span.end > span.start else { return nil }
                let clippedStart = max(span.start, window.start)
                let clippedEnd = min(span.end, window.end)
                return clippedEnd > clippedStart ? (start: clippedStart, end: clippedEnd) : nil
            }
        )
    }

    /// Total duration in seconds across merged stretches.
    public static func totalSeconds(_ stretches: [DateInterval]) -> TimeInterval {
        stretches.reduce(0) { $0 + $1.duration }
    }

    /// Splits merged stretches into exact local wall-clock day (`06:30–20:00`) and night (`20:00–06:30`)
    /// seconds, preserving 23-hour and 25-hour DST days.
    public static func dayNightSeconds(
        _ stretches: [DateInterval],
        calendar: Calendar
    ) -> (day: TimeInterval, night: TimeInterval) {
        var daySeconds: TimeInterval = 0
        var nightSeconds: TimeInterval = 0
        for stretch in stretches where stretch.end > stretch.start {
            var cursor = calendar.startOfDay(for: stretch.start)
            while cursor < stretch.end {
                let nextDay =
                    calendar.date(byAdding: .day, value: 1, to: cursor)
                    ?? cursor.addingTimeInterval(86_400)
                let morning =
                    calendar.date(bySettingHour: dayStartHour, minute: dayStartMinute, second: 0, of: cursor)
                    ?? cursor.addingTimeInterval(6.5 * 3_600)
                let evening =
                    calendar.date(bySettingHour: nightStartHour, minute: 0, second: 0, of: cursor)
                    ?? cursor.addingTimeInterval(20.0 * 3_600)
                nightSeconds += overlapSeconds(stretch, start: cursor, end: morning)
                daySeconds += overlapSeconds(stretch, start: morning, end: evening)
                nightSeconds += overlapSeconds(stretch, start: evening, end: nextDay)
                cursor = nextDay
            }
        }
        return (day: daySeconds, night: nightSeconds)
    }

    private static func overlapSeconds(_ stretch: DateInterval, start: Date, end: Date) -> TimeInterval {
        guard end > start else { return 0 }
        return max(0, min(stretch.end, end).timeIntervalSince(max(stretch.start, start)))
    }
}
