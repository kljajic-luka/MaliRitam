import Foundation
import RhythmDomain
import Testing

/// First Light FL-R1 (`FD #32`): what the dial counts and what its arrows step through.
@Suite("Still Water dial")
struct RhythmConceptCEntriesTests {
    private let timeZone = SyntheticFixtures.belgradeTZ

    private func at(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        SyntheticFixtures.date(in: timeZone, year: 2026, month: 12, day: day, hour: hour, minute: minute)
    }

    private func sleep(_ start: Date, _ end: Date) -> BabyEvent {
        SyntheticFixtures.makeEvent(occurredAtUtc: start, timeZone: timeZone, payload: .sleep(.init(endedAtUtc: end)))
    }

    private func feed(_ moment: Date) -> BabyEvent {
        SyntheticFixtures.makeEvent(
            occurredAtUtc: moment, timeZone: timeZone, payload: .feed(.init(method: .bottle, volumeMl: 120)))
    }

    private func snapshot(
        _ mode: RhythmConceptCDisplayMode, _ events: [BabyEvent], now: Date, active: ActiveSleepDraft? = nil
    ) -> RhythmConceptCSnapshot {
        RhythmConceptCBuilder.buildSnapshot(
            mode: mode, events: events, activeSleep: active, now: now, timeZone: timeZone)
    }

    @Test("Overlapping sleeps count once in the total, day and night, the hours and the day rows")
    func overlappingSleepsCountOnce() {
        // 05:30 to 07:30 and 07:00 to 08:00 overlap for half an hour. The third lies inside the first.
        let events = [
            sleep(at(19, 5, 30), at(19, 7, 30)), sleep(at(19, 7, 0), at(19, 8, 0)),
            sleep(at(19, 6, 0), at(19, 6, 20)), sleep(at(19, 12, 0), at(19, 12, 45)),
        ]
        let day = snapshot(.calendarDay(0), events, now: at(19, 15, 0))
        #expect(day.sleepBlocks.count == 4, "every entry keeps its own arc")
        #expect(day.totalSleepMinutes == 195)
        #expect(day.nightSleepMinutes == 60)
        #expect(day.daySleepMinutes == 135)
        #expect(day.longestSleepMinutes == 120)
        #expect(day.hourlySleepMinutes.reduce(0, +) == 195)
        let rows = RhythmConceptCBuilder.buildStripRows(events: events, now: at(19, 15, 0), timeZone: timeZone)
        #expect(rows[0].totalSleepMinutes == 195)
    }

    @Test("A running sleep over a logged one counts once, and the live total has no part of it twice")
    func runningSleepOverALoggedOne() {
        let active = ActiveSleepDraft(
            id: UUID(), babyId: BabyProfile.defaultBabyId, startedAtUtc: at(19, 13, 0),
            enteredTimeZoneId: timeZone.identifier, enteredUtcOffsetSeconds: 3600, createdAtUtc: at(19, 13, 0))
        let day = snapshot(
            .calendarDay(0), [sleep(at(19, 12, 0), at(19, 13, 30))], now: at(19, 14, 0), active: active)
        #expect(day.totalSleepMinutes == 120)
        #expect(day.sleepSecondsBesidesActive == 3600)

        let night = snapshot(.calendarDay(1), [], now: at(20, 3, 0), active: active)
        #expect(night.sleepBlocks.first?.isActive == false)
        #expect(night.sleepBlocks.first?.isRunning == true, "yesterday's part of a running sleep has no end either")
    }

    @Test("Tonight shows 23:25 to 02:49 as one arc with the full time; each day counts only its own part")
    func sleepOverMidnight() throws {
        let events = [sleep(at(19, 23, 25), at(20, 2, 49)), feed(at(19, 18, 30)), feed(at(20, 3, 5))]
        let now = at(20, 3, 8)
        let tonight = snapshot(.tonight, events, now: now)
        let arc = try #require(tonight.sleepBlocks.first)
        #expect(tonight.sleepBlocks.count == 1)
        #expect(arc.wrapsMidnight)
        #expect(arc.startMinute == 1405)
        #expect(arc.endMinute == 169)
        #expect(tonight.totalSleepMinutes == 204)

        let today = snapshot(.calendarDay(0), events, now: now)
        let yesterday = snapshot(.calendarDay(1), events, now: now)
        #expect(today.totalSleepMinutes == 169)
        #expect(yesterday.totalSleepMinutes == 35)
        for part in [today, yesterday] {
            let block = try #require(part.sleepBlocks.first)
            #expect(block.originalStartUtc == at(19, 23, 25))
            #expect(block.originalEndUtc == at(20, 2, 49))
            #expect(block.fullDurationMinutes == 204)
        }
    }

    @Test("Arrows step through every entry in time order and stop at both ends")
    func steppingThroughEntries() {
        let events = [feed(at(20, 3, 5)), sleep(at(19, 23, 25), at(20, 2, 49)), feed(at(19, 18, 30))]
        let tonight = snapshot(.tonight, events, now: at(20, 3, 8))
        #expect(tonight.entry(from: nil, step: 1)?.id == "feed:\(events[2].id.uuidString)")
        #expect(tonight.entry(from: nil, step: -1)?.id == "feed:\(events[0].id.uuidString)")
        var seen: [String] = []
        var next = tonight.entry(from: nil, step: 1)
        while let entry = next, seen.count < 10 {
            seen.append(entry.id)
            next = tonight.entry(from: entry.id, step: 1)
        }
        #expect(seen.map { $0.prefix(5) } == ["feed:", "sleep", "feed:"])
        #expect(tonight.entry(from: seen[0], step: -1) == nil)
        #expect(tonight.entry(from: seen[2], step: -1)?.id == seen[1])
        #expect(snapshot(.tonight, [], now: at(20, 3, 8)).entry(from: nil, step: 1) == nil)
    }

    @Test("A removed entry can no longer be picked, and an edited one brings its new facts")
    func removedAndEditedEntries() throws {
        var event = sleep(at(19, 10, 0), at(19, 11, 0))
        let id = "sleep:\(event.id.uuidString)"
        let now = at(19, 15, 0)
        #expect(snapshot(.calendarDay(0), [event], now: now).entry(id)?.id == id)
        event.payload = .sleep(.init(endedAtUtc: at(19, 11, 30)))
        guard case .sleep(let edited) = snapshot(.calendarDay(0), [event], now: now).entry(id) else {
            Issue.record("the edited sleep is still an entry")
            return
        }
        #expect(edited.fullDurationMinutes == 90)
        event.deletedAtUtc = now
        #expect(snapshot(.calendarDay(0), [event], now: now).entry(id) == nil)
        #expect(snapshot(.calendarDay(1), [event], now: now).entry(id) == nil)
    }
}
