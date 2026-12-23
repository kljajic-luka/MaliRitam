import Foundation
import RhythmDomain

/// One day of Zapisi as marks on a line from local midnight to local midnight (`FD #32`, `FL-Z1`).
/// Places use elapsed time, so a 23 or 25 hour day stays true. Only events go in: private `Dnevna nega` has no way here.
public struct HistoryDayMap: Equatable, Sendable {
    public struct Mark: Identifiable, Equatable, Sendable {
        public let event: BabyEvent
        /// Where the mark lies: 0 is the first moment of the day, 1 the last. Only a sleep has a length.
        public let span: ClosedRange<Double>
        /// A sleep over midnight is cut at the edge. Its one row in the list keeps the full time.
        public let isCutAtStart: Bool
        public let isCutAtEnd: Bool

        public var id: UUID { event.id }
        public var kind: EventKind { event.kind }
    }

    public static let lanes: [EventKind] = [.sleep, .feed, .diaper, .tummyTime]

    /// Oldest first, equal times by id: the order of the list read from the bottom up.
    public let marks: [Mark]
    /// What began on this day, with the sleep that fell on it, as in the totals on Početna. Never private care.
    public let facts: HistoryDayFacts
    /// The places of 00, 06, 12, 18 and 24.
    public let hours: [Double]

    /// `events` may hold neighbouring days too: a sleep from the evening before reaches into this one.
    public init?(dateKey: String, events: [BabyEvent], timeZone: TimeZone) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard let date = DevelopmentalStage.parseIsoCalendarDate(dateKey, in: timeZone),
            let day = calendar.dateInterval(of: .day, for: date)
        else { return nil }
        func place(_ moment: Date) -> Double { min(1, max(0, moment.timeIntervalSince(day.start) / day.duration)) }

        marks = events.filter { !$0.isDeleted }.sorted(by: Self.isEarlier).compactMap { event in
            let start = event.occurredAtUtc
            var end = start
            if case .sleep(let details) = event.payload { end = max(start, details.endedAtUtc) }
            guard start < day.end, start >= day.start || end > day.start else { return nil }
            return Mark(
                event: event, span: place(start)...place(end),
                isCutAtStart: start < day.start, isCutAtEnd: end > day.end)
        }
        let begun = HistoryDayFacts.compute(events: marks.map(\.event), careEntries: [])
        let sleepSpans: [(start: Date, end: Date)] = marks.compactMap { mark in
            guard case .sleep(let details) = mark.event.payload else { return nil }
            return (start: mark.event.occurredAtUtc, end: details.endedAtUtc)
        }
        let asleep = SleepIntervals.totalSeconds(SleepIntervals.merge(sleepSpans, clippedTo: day))
        facts = HistoryDayFacts(
            feedCount: begun.feedCount, diaperCount: begun.diaperCount, sleepSeconds: Int(asleep.rounded()),
            tummyTimeMinutes: begun.tummyTimeMinutes)
        hours =
            [0]
            + [6, 12, 18].map { hour in
                calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day.start).map(place) ?? Double(hour) / 24
            } + [1]
    }

    /// The marks that share a minute with this one: the touched category first, then the fixed order of `marks`.
    public func sameMinute(as mark: Mark, touched: EventKind? = nil) -> [Mark] {
        func minute(_ mark: Mark) -> Double { (mark.event.occurredAtUtc.timeIntervalSince1970 / 60).rounded(.down) }
        let mates = marks.filter { minute($0) == minute(mark) }
        return mates.filter { $0.kind == touched } + mates.filter { $0.kind != touched }
    }

    /// The mark that starts nearest to `place` (0 to 1) on the map. The touched category wins a tie.
    public func nearest(to place: Double, touched: EventKind?) -> Mark? {
        func order(_ mark: Mark) -> (Double, Int) { (abs(mark.span.lowerBound - place), mark.kind == touched ? 0 : 1) }
        return marks.min { order($0) < order($1) }.flatMap { sameMinute(as: $0, touched: touched).first }
    }

    /// The next mark earlier (-1) or later (1), never around the ends. With nothing picked the way starts at an end.
    public func neighbour(of id: UUID?, step: Int) -> Mark? {
        guard let index = marks.firstIndex(where: { $0.id == id }) else { return step < 0 ? marks.last : marks.first }
        return marks.indices.contains(index + step) ? marks[index + step] : nil
    }

    private static func isEarlier(_ lhs: BabyEvent, _ rhs: BabyEvent) -> Bool {
        (lhs.occurredAtUtc, lhs.id.uuidString) < (rhs.occurredAtUtc, rhs.id.uuidString)
    }
}
