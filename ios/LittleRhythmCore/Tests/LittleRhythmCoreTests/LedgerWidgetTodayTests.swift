import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("LedgerWidgetToday (R8b, ADR-036)")
struct LedgerWidgetTodayTests {
    private let zone = SyntheticFixtures.belgradeTZ

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0, month: Int = 12) -> Date {
        SyntheticFixtures.date(in: zone, year: 2026, month: month, day: day, hour: hour, minute: minute)
    }

    private func midnight(_ date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.startOfDay(for: date)
    }

    private func projection(
        todayStart: Date?, feeds: Int? = nil, diapers: Int? = nil, sleepSeconds: Int? = nil, running: Date? = nil
    ) -> WidgetProjection {
        WidgetProjection(
            locale: .srLatn, babyId: BabyProfile.defaultBabyId, lastFeedUtc: nil, lastDiaperUtc: nil,
            lastCompletedSleepStartUtc: nil, lastCompletedSleepEndUtc: nil, updatedAtUtc: at(1, 12),
            activeSleepStartedAtUtc: running, todayStartUtc: todayStart, todayFeedCount: feeds,
            todayDiaperCount: diapers, todayCompletedSleepSeconds: sleepSeconds
        )
    }

    @Test("Same-day projection shows its counts; zero reads as the empty dash")
    func sameDayCounts() throws {
        let now = at(1, 15)
        let counts = try #require(
            LedgerWidgetToday.counts(
                projection: projection(todayStart: midnight(now), feeds: 6, sleepSeconds: 7_800), now: now,
                timeZone: zone
            )
        )
        #expect(counts.feedText() == "6")
        #expect(counts.diaperText() == LedgerWidgetStamp.empty)
        #expect(counts.sleepText() == SerbianFormatter.formatCompactDuration(seconds: 7_800))
        #expect(
            LedgerWidgetToday.spokenCount(label: "Pelena", value: counts.diaperText(), locale: .srLatn)
                == "Pelena danas, nema zapisa"
        )
    }

    @Test("After local midnight the old day's counts are hidden until the app refreshes")
    func staleAfterMidnight() {
        let written = at(1, 23, 50)
        let proj = projection(todayStart: midnight(written), feeds: 9, diapers: 7)
        #expect(LedgerWidgetToday.counts(projection: proj, now: at(1, 23, 59), timeZone: zone) != nil)
        #expect(LedgerWidgetToday.counts(projection: proj, now: at(2, 0, 1), timeZone: zone) == nil)
    }

    @Test("A pre-R8b projection (no counts) shows no counts instead of zeros")
    func legacyProjectionHasNoCounts() {
        #expect(LedgerWidgetToday.counts(projection: projection(todayStart: nil), now: at(1, 9), timeZone: zone) == nil)
    }

    @Test("Running sleep adds only its part of today, live, up to now")
    func runningSleepClippedToToday() throws {
        let now = at(2, 1, 30)
        let proj = projection(todayStart: midnight(now), sleepSeconds: 0, running: at(1, 21))
        let counts = try #require(LedgerWidgetToday.counts(projection: proj, now: now, timeZone: zone))
        #expect(counts.sleepSeconds == 90 * 60)
        let later = try #require(LedgerWidgetToday.counts(projection: proj, now: at(2, 2, 0), timeZone: zone))
        #expect(later.sleepSeconds == 120 * 60)
    }

    @Test("Spring-forward day: the projection's local midnight still matches all day")
    func dstSpringForwardMatches() {
        let now = at(29, 12, month: 3)
        let proj = projection(todayStart: midnight(now), feeds: 3)
        #expect(
            LedgerWidgetToday.counts(projection: proj, now: at(29, 23, 30, month: 3), timeZone: zone)?.feedCount == 3)
    }

    @Test("Sleep-running line: 'Spava 0:42 · od 13:20' with a spelled-out VoiceOver label")
    func sleepRunningCopy() {
        let start = at(1, 13, 20)
        let serbian = LedgerWidgetSleepRunning.make(
            startedAtUtc: start, now: start.addingTimeInterval(42 * 60), timeZone: zone, locale: .srLatn)
        #expect(serbian.headline == "Spava 0:42")
        #expect(serbian.detail == "od 13:20")
        #expect(!serbian.accessibilityLabel.contains("0:42"))
        let english = LedgerWidgetSleepRunning.make(
            startedAtUtc: start, now: start.addingTimeInterval(9 * 3_600 + 5 * 60), timeZone: zone, locale: .en)
        #expect(english.headline == "Asleep 9:05")
        #expect(english.detail == "since 13:20")
    }

    @Test("Quick-log guard skips a repeat within 60 s only, never a past or future-skewed entry")
    func quickLogGuard() {
        let now = at(1, 3)
        #expect(!LedgerWidgetQuickLog.isLikelyRepeat(lastLoggedAtUtc: nil, now: now))
        #expect(LedgerWidgetQuickLog.isLikelyRepeat(lastLoggedAtUtc: now.addingTimeInterval(-5), now: now))
        #expect(LedgerWidgetQuickLog.isLikelyRepeat(lastLoggedAtUtc: now.addingTimeInterval(-60), now: now))
        #expect(!LedgerWidgetQuickLog.isLikelyRepeat(lastLoggedAtUtc: now.addingTimeInterval(-61), now: now))
        #expect(!LedgerWidgetQuickLog.isLikelyRepeat(lastLoggedAtUtc: now.addingTimeInterval(30), now: now))
    }

    @Test("A pre-R8b WidgetProjection.json still decodes (all new fields optional)")
    func legacyJSONDecodes() throws {
        let legacy = Data(
            """
            {"babyId":"\(BabyProfile.defaultBabyId.uuidString)","lastFeedUtc":"2026-11-30T10:00:00Z",
            "locale":"en","updatedAtUtc":"2026-11-30T10:05:00Z"}
            """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(WidgetProjection.self, from: legacy)
        #expect(decoded.locale == .en)
        #expect(decoded.activeSleepStartedAtUtc == nil)
        #expect(decoded.todayStartUtc == nil)
        #expect(decoded.todayFeedCount == nil)
    }
}
