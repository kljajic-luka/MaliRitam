import Foundation
import LittleRhythmCore
import Testing

/// The day map of Zapisi (`FL-Z1`): where a mark lies, what the totals count and what never gets in.
@Suite("HistoryDayMapTests")
struct HistoryDayMapTests {
    private static let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt
    private let bottle = EventPayload.feed(FeedDetails(method: .bottle, volumeMl: 90))

    /// Local time in Belgrade, for example `2026-12-20 23:40`.
    private func at(_ local: String) throws -> Date {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = Self.belgrade
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return try #require(formatter.date(from: local))
    }

    private func event(_ date: Date, _ payload: EventPayload, id: UUID = UUID(), deleted: Bool = false) -> BabyEvent {
        BabyEvent(
            id: id, occurredAtUtc: date, enteredTimeZoneId: Self.belgrade.identifier, enteredUtcOffsetSeconds: 3600,
            payload: payload, createdAtUtc: date, updatedAtUtc: date, deletedAtUtc: deleted ? date : nil)
    }

    private func sleep(_ start: String, _ end: String) throws -> BabyEvent {
        event(try at(start), .sleep(SleepDetails(endedAtUtc: try at(end))))
    }

    private func map(_ dateKey: String, _ events: [BabyEvent]) throws -> HistoryDayMap {
        try #require(HistoryDayMap(dateKey: dateKey, events: events, timeZone: Self.belgrade))
    }

    @Test("A sleep over midnight is cut on both days, and each day counts only its own part")
    func sleepOverMidnight() throws {
        let sleep = try sleep("2026-12-19 23:40", "2026-12-20 01:36")
        let evening = try map("2026-12-19", [sleep])
        #expect(evening.marks.map(\.span) == [(1420.0 / 1440)...1])
        #expect(evening.marks.map(\.isCutAtStart) == [false] && evening.marks.map(\.isCutAtEnd) == [true])
        #expect(evening.facts.sleepSeconds == 20 * 60)
        let morning = try map("2026-12-20", [sleep])
        #expect(morning.marks.map(\.span) == [0...(96.0 / 1440)])
        #expect(morning.marks.map(\.isCutAtStart) == [true] && morning.marks.map(\.isCutAtEnd) == [false])
        #expect(morning.facts.formattedSummary(locale: .srLatn) == "1 h 36 min sna")

        let untilMidnight = try self.sleep("2026-12-19 22:00", "2026-12-20 00:00")
        #expect(try map("2026-12-19", [untilMidnight]).marks.map(\.isCutAtEnd) == [false])
        #expect(try map("2026-12-20", [untilMidnight]).marks.isEmpty)
    }

    @Test("Marks and hours use the real length of a 23 and a 25 hour day")
    func clockChanges() throws {
        for (day, length) in [("2026-03-29", 23.0), ("2026-10-25", 25.0)] {
            // 01:00 to 04:00 on the wall clock: two real hours in March, four in October.
            let map = try map(day, [event(try at("\(day) 12:00"), bottle), try sleep("\(day) 01:00", "\(day) 04:00")])
            #expect(map.hours == [0, (length - 18) / length, (length - 12) / length, (length - 6) / length, 1])
            #expect(map.marks.map(\.span.lowerBound) == [1 / length, map.hours[2]])
            #expect(map.facts.sleepSeconds == Int(length - 21) * 3600)
        }
    }

    @Test("Entries in one minute keep one order, with the touched category first")
    func sameMinute() throws {
        let ids = try ["A", "B", "C"].map { try #require(UUID(uuidString: "00000000-0000-0000-0000-00000000000\($0)")) }
        let time = try at("2026-12-20 14:51")
        let wet = event(time, .diaper(DiaperDetails(diaperType: .wet)), id: ids[0])
        let feed = event(time, bottle, id: ids[1])
        let dirty = event(time.addingTimeInterval(59), .diaper(DiaperDetails(diaperType: .dirty)), id: ids[2])
        let next = event(time.addingTimeInterval(60), bottle)
        for order in [[wet, feed, dirty, next], [next, dirty, feed, wet]] {
            let map = try map("2026-12-20", order)
            #expect(map.marks.map(\.id) == ids + [next.id])
            #expect(map.sameMinute(as: map.marks[0]).map(\.id) == ids)
            #expect(map.sameMinute(as: map.marks[0], touched: .feed).map(\.id) == [ids[1], ids[0], ids[2]])
        }
    }

    @Test("A touch picks the nearest visible start, and in one minute the touched category")
    func nearest() throws {
        let night = try sleep("2026-12-19 23:40", "2026-12-20 01:36")
        let midnight = event(try at("2026-12-20 00:00"), bottle)
        let nap = try sleep("2026-12-20 06:00", "2026-12-20 11:00")
        let feed = event(try at("2026-12-20 14:51"), bottle)
        let diaper = event(try at("2026-12-20 14:51"), .diaper(DiaperDetails(diaperType: .wet)))
        let map = try map("2026-12-20", [night, midnight, nap, feed, diaper])
        func pick(_ hour: Double, _ touched: EventKind?) -> UUID? { map.nearest(to: hour / 24, touched: touched)?.id }
        #expect(pick(0.2, .sleep) == night.id && pick(0.2, .feed) == midnight.id, "both show at 00")
        #expect(pick(10.2, .sleep) == nap.id, "the start counts, not the long bar")
        #expect(pick(15, .feed) == feed.id && pick(15, .diaper) == diaper.id && pick(9, .feed) == nap.id)
    }

    @Test("A sleep over midnight belongs to the next day too, and one until midnight does not")
    func lastDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.belgrade
        for (end, key) in [("2026-12-20 00:00", "2026-12-19"), ("2026-12-20 00:01", "2026-12-20")] {
            #expect(HistoryDayGapBuilder.lastDayKey(of: try sleep("2026-12-19 21:30", end), calendar: calendar) == key)
        }
    }

    @Test("Deleted entries, other days and private care stay out, and an empty day has no marks or totals")
    func whatStaysOut() throws {
        let deleted = event(try at("2026-12-20 10:00"), bottle, deleted: true)
        let neighbours = try ["2026-12-19 23:59", "2026-12-21 00:00"].map { event(try at($0), bottle) }
        let empty = try map("2026-12-20", neighbours + [deleted])
        #expect(empty.marks.isEmpty && empty.facts.isEmpty)

        let feeds = try (1...5).map { event(try at("2026-12-20 0\($0):00"), bottle) }
        let facts = try [1, 3, 5].map { try map("2026-12-20", Array(feeds.prefix($0))).facts }
        #expect(facts.allSatisfy { $0.careCount == 0 })
        #expect(facts.map { $0.formattedSummary(locale: .srLatn) } == ["1 hranjenje", "3 hranjenja", "5 hranjenja"])
    }
}
