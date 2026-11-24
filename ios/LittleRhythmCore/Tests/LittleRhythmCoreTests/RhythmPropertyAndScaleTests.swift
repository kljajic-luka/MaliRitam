import Foundation
import Testing

@testable import LittleRhythmCore

private struct SeededSplitMix64 {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }

    mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound + 1)
        return range.lowerBound + Int(next() % span)
    }
}

@Suite("RhythmEngine Property Invariants & 3-Year Scale")
struct RhythmPropertyAndScaleTests {
    private func appendFeedAndDiaper(
        around sleepStart: Date,
        in window: ClosedRange<Date>,
        timeZone: TimeZone,
        rng: inout SeededSplitMix64,
        into events: inout [BabyEvent]
    ) {
        let feedTime = sleepStart.addingTimeInterval(-TimeInterval(rng.nextInt(in: 5...30) * 60))
        if window.contains(feedTime) {
            let isBottle = rng.nextInt(in: 0...1) == 1
            let feed = FeedDetails(
                method: isBottle ? .bottle : .breast,
                breastSide: isBottle ? nil : .left,
                volumeMl: isBottle ? rng.nextInt(in: 60...180) : nil
            )
            events.append(
                SyntheticFixtures.makeEvent(occurredAtUtc: feedTime, timeZone: timeZone, payload: .feed(feed))
            )
        }

        let diaperTypes: [DiaperType] = [.wet, .dirty, .both]
        let chosen = diaperTypes[rng.nextInt(in: 0...2)]
        events.append(
            SyntheticFixtures.makeEvent(
                occurredAtUtc: sleepStart,
                timeZone: timeZone,
                payload: .diaper(DiaperDetails(diaperType: chosen))
            )
        )
    }

    private func generateNonOverlappingWeek(
        anchorNow: Date,
        timeZone: TimeZone,
        rng: inout SeededSplitMix64
    ) -> [BabyEvent] {
        var events: [BabyEvent] = []
        let weekStart = anchorNow.addingTimeInterval(-7.5 * 86_400)
        let window = weekStart...anchorNow
        var cursor = weekStart

        while cursor < anchorNow {
            let awakeGap = TimeInterval(rng.nextInt(in: 45...180) * 60)
            let sleepStart = cursor.addingTimeInterval(awakeGap)
            if sleepStart >= anchorNow { break }

            let sleepDuration = TimeInterval(rng.nextInt(in: 20...240) * 60)
            let sleepEnd = min(sleepStart.addingTimeInterval(sleepDuration), anchorNow)
            if sleepEnd > sleepStart.addingTimeInterval(60) {
                events.append(
                    SyntheticFixtures.makeEvent(
                        occurredAtUtc: sleepStart,
                        timeZone: timeZone,
                        payload: .sleep(SleepDetails(endedAtUtc: sleepEnd))
                    )
                )
            }
            appendFeedAndDiaper(
                around: sleepStart,
                in: window,
                timeZone: timeZone,
                rng: &rng,
                into: &events
            )
            cursor = sleepEnd
        }
        return events
    }

    private func assertDayInvariants(_ days: [RhythmDaySummary]) {
        #expect(days.count == 7)
        for (index, day) in days.enumerated() {
            #expect(day.dayIndex == index)
            #expect(day.daySleepMinutes >= 0)
            #expect(day.nightSleepMinutes >= 0)
            #expect(day.totalSleepHours >= 0)
            let totalMinutes = day.daySleepMinutes + day.nightSleepMinutes
            #expect(totalMinutes <= 1_500)
            // totalSleepHours rounds to 0.1 h (6 min), so half-step + minute rounding stays within 0.07 h.
            #expect(abs((Double(totalMinutes) / 60.0) - day.totalSleepHours) <= 0.07)
            #expect(day.feedCount == day.feedPoints.count)
            #expect(day.totalDiapers >= max(day.wetDiapers, day.dirtyDiapers))
            #expect(day.wetDiapers + day.dirtyDiapers >= day.totalDiapers)

            for arc in day.sleepArcs {
                #expect(arc.startMinuteOfDay >= 0.0)
                #expect(arc.endMinuteOfDay <= 1_440.0)
                #expect(arc.endMinuteOfDay > arc.startMinuteOfDay)
            }
        }
    }

    private func buildThreeYearDataset(anchorNow: Date, timeZone: TimeZone, totalDays: Int) -> [BabyEvent] {
        var events: [BabyEvent] = []
        events.reserveCapacity(totalDays * 9)
        for dayOffset in 0..<totalDays {
            let dayAnchor = anchorNow.addingTimeInterval(-TimeInterval(dayOffset) * 86_400)
            for slot in 0..<3 {
                let start = dayAnchor.addingTimeInterval(-TimeInterval(slot * 5 + 2) * 3_600)
                let end = start.addingTimeInterval(3_600)
                events.append(
                    SyntheticFixtures.makeEvent(
                        occurredAtUtc: start,
                        timeZone: timeZone,
                        payload: .sleep(SleepDetails(endedAtUtc: end))
                    )
                )
                events.append(
                    SyntheticFixtures.makeEvent(
                        occurredAtUtc: end.addingTimeInterval(600),
                        timeZone: timeZone,
                        payload: .feed(FeedDetails(method: .bottle, volumeMl: 120))
                    )
                )
                events.append(
                    SyntheticFixtures.makeEvent(
                        occurredAtUtc: end.addingTimeInterval(900),
                        timeZone: timeZone,
                        payload: .diaper(DiaperDetails(diaperType: .wet))
                    )
                )
            }
        }
        return events
    }

    @Test("Seeded property invariants hold across normal weeks and EU/US DST transitions")
    func seededPropertyInvariantsAcrossDST() {
        let anchors: [(Date, TimeZone)] = [
            (
                SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 3, day: 30, hour: 12),
                SyntheticFixtures.belgradeTZ
            ),
            (
                SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 10, day: 26, hour: 12),
                SyntheticFixtures.belgradeTZ
            ),
            (
                SyntheticFixtures.date(in: SyntheticFixtures.newYorkTZ, year: 2026, month: 3, day: 9, hour: 12),
                SyntheticFixtures.newYorkTZ
            ),
            (
                SyntheticFixtures.date(in: SyntheticFixtures.newYorkTZ, year: 2026, month: 11, day: 2, hour: 12),
                SyntheticFixtures.newYorkTZ
            ),
        ]

        var rng = SeededSplitMix64(seed: 0x2026_1123_CAFE_BABE)
        for (anchorNow, timeZone) in anchors {
            for _ in 0..<8 {
                let events = generateNonOverlappingWeek(anchorNow: anchorNow, timeZone: timeZone, rng: &rng)
                let summary = RhythmEngine.computeSevenDayRhythm(events: events, now: anchorNow, timeZone: timeZone)
                assertDayInvariants(summary)
            }
        }
    }

    @Test("Three-year history (~9,855 events) queries and computes 7-day Rhythm smoothly on SQLite")
    func threeYearSQLiteAndRhythmScale() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(
            databaseURL: dbURL,
            applyFileProtection: false,
            excludeFromBackup: false
        )
        let timeZone = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 23, hour: 12)
        let events = buildThreeYearDataset(anchorNow: now, timeZone: timeZone, totalDays: 1_095)

        let batchResult = try await store.importBatchAtomically(
            events: events,
            careItems: [],
            careEntries: [],
            babyProfilePatch: nil
        )
        #expect(batchResult.insertedEvents == 1_095 * 9)

        let windowStart = now.addingTimeInterval(-8 * 86_400)
        let recent = try await store.fetchActiveEvents(kind: nil, from: windowStart, to: now)
        #expect(!recent.isEmpty)

        let rhythm = RhythmEngine.computeSevenDayRhythm(events: recent, now: now, timeZone: timeZone)
        assertDayInvariants(rhythm)
        let allDaysHaveRecords = rhythm.allSatisfy(\.hasAnyRecords)
        #expect(allDaysHaveRecords)
    }
}
