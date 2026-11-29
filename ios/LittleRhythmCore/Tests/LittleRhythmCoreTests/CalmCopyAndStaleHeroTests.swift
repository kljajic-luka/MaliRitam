import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Calm Copy & Stale Hero (PR-D)")
struct CalmCopyAndStaleHeroTests {
    private let belgradeTZ = SyntheticFixtures.belgradeTZ

    private func makeCal(_ zone: TimeZone = SyntheticFixtures.belgradeTZ) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    private func belgrade(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        SyntheticFixtures.date(in: belgradeTZ, year: 2026, month: 11, day: day, hour: hour, minute: minute)
    }

    private func makeEvent(_ occurredAt: Date, _ payload: EventPayload) -> BabyEvent {
        SyntheticFixtures.makeEvent(occurredAtUtc: occurredAt, timeZone: belgradeTZ, payload: payload)
    }

    @Test("D1: feedHeroPresentation stays relative <= 24 h and switches to stale absolute > 24 h")
    func staleHeroThresholdAndAnchorBehavior() {
        let empty = HomeDanasSummary.build(
            events: [],
            clock: FixedClock(now: belgrade(25, 10, 0), timeZone: belgradeTZ),
            calendar: makeCal()
        )
        #expect(empty.feedHeroPresentation() == .empty)
        #expect(!empty.feedHeroPresentation().isStale)

        let feedAt = belgrade(23, 16, 21)
        let timedFeed = makeEvent(
            feedAt,
            .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 600))
        )
        let untimedFeed = makeEvent(feedAt, .feed(FeedDetails(method: .bottle, volumeMl: 90)))

        let under24h = HomeDanasSummary.build(
            events: [timedFeed],
            clock: FixedClock(now: feedAt.addingTimeInterval(86_399), timeZone: belgradeTZ),
            calendar: makeCal(),
            feedTimestampAnchor: .start
        )
        #expect(under24h.feedHeroPresentation() == .relative(elapsedSeconds: 86_399, anchorQualifier: .start))

        let exact24h = HomeDanasSummary.build(
            events: [timedFeed],
            clock: FixedClock(now: feedAt.addingTimeInterval(86_400), timeZone: belgradeTZ),
            calendar: makeCal(),
            feedTimestampAnchor: .start
        )
        #expect(exact24h.feedHeroPresentation() == .relative(elapsedSeconds: 86_400, anchorQualifier: .start))

        let untimed = HomeDanasSummary.build(
            events: [untimedFeed],
            clock: FixedClock(now: feedAt.addingTimeInterval(3_600), timeZone: belgradeTZ),
            calendar: makeCal()
        )
        #expect(untimed.feedHeroPresentation() == .relative(elapsedSeconds: 3_600, anchorQualifier: nil))

        let stale = HomeDanasSummary.build(
            events: [timedFeed],
            clock: FixedClock(now: belgrade(24, 17, 21), timeZone: belgradeTZ),
            calendar: makeCal(),
            feedTimestampAnchor: .start
        )
        #expect(stale.feedHeroPresentation() == .staleAbsolute(effectiveDateUtc: feedAt))
        #expect(stale.feedHeroPresentation().isStale)
    }

    @Test("D1: stale hero end-anchor and quiet bilingual absolute dates bypass yesterday shortcut")
    func staleHeroEndAnchorAndAbsoluteFormatting() {
        let feedAt = belgrade(23, 16, 21)
        let timedFeed = makeEvent(
            feedAt,
            .feed(FeedDetails(method: .breast, breastSide: .right, rightDurationSeconds: 600))
        )
        let endBoundary = feedAt.addingTimeInterval(600 + 86_400)
        let atEndBoundary = HomeDanasSummary.build(
            events: [timedFeed],
            clock: FixedClock(now: endBoundary, timeZone: belgradeTZ),
            calendar: makeCal(),
            feedTimestampAnchor: .end
        )
        #expect(atEndBoundary.feedHeroPresentation() == .relative(elapsedSeconds: 86_400, anchorQualifier: .end))

        let pastEndBoundary = HomeDanasSummary.build(
            events: [timedFeed],
            clock: FixedClock(now: endBoundary.addingTimeInterval(1), timeZone: belgradeTZ),
            calendar: makeCal(),
            feedTimestampAnchor: .end
        )
        #expect(
            pastEndBoundary.feedHeroPresentation()
                == .staleAbsolute(effectiveDateUtc: feedAt.addingTimeInterval(600))
        )

        let nextDay = belgrade(24, 17, 21)
        #expect(
            SerbianFormatter.formatAbsoluteShortDateTime(
                feedAt, referenceDate: nextDay, displayTimeZone: belgradeTZ, locale: .srLatn
            ) == "23. nov u 16:21"
        )
        #expect(
            SerbianFormatter.formatAbsoluteShortDateTime(
                feedAt, referenceDate: nextDay, displayTimeZone: belgradeTZ, locale: .en
            ) == "Nov 23 at 16:21"
        )

        let dec31 = SyntheticFixtures.date(in: belgradeTZ, year: 2025, month: 12, day: 31, hour: 23, minute: 50)
        let jan2 = SyntheticFixtures.date(in: belgradeTZ, year: 2026, month: 1, day: 2, hour: 9, minute: 0)
        #expect(
            SerbianFormatter.formatAbsoluteShortDateTime(
                dec31, referenceDate: jan2, displayTimeZone: belgradeTZ, locale: .srLatn
            ) == "31.12.2025. u 23:50"
        )
        #expect(
            SerbianFormatter.formatAbsoluteShortDateTime(
                dec31, referenceDate: jan2, displayTimeZone: belgradeTZ, locale: .en
            ) == "2025-12-31 at 23:50"
        )
    }

    @Test("D3: Serbian Family Postcard uses calm period greeting across empty, populated, and fallback branches")
    func postcardUsesCalmPeriodGreeting() {
        let now = belgrade(23, 18, 0)
        let empty = FamilyPostcardSnapshot.build(events: [], now: now)
        let emptyText = FamilyPostcardFormatter.format(snapshot: empty, locale: .srLatn)
        #expect(emptyText.hasPrefix("Pozdrav od nas."))
        #expect(!emptyText.contains("Pozdrav od nas!"))

        let feed = makeEvent(now.addingTimeInterval(-3_600), .feed(FeedDetails(method: .breast, breastSide: .left)))
        let populated = FamilyPostcardSnapshot.build(events: [feed], now: now)
        let populatedText = FamilyPostcardFormatter.format(snapshot: populated, locale: .srLatn)
        #expect(populatedText.hasPrefix("Pozdrav od nas."))
        #expect(!populatedText.contains("Pozdrav od nas!"))

        let syntheticFallback = FamilyPostcardSnapshot(
            generatedAtUtc: now,
            totalSleepSeconds24h: 0,
            isSleepActive: false,
            feedCount24h: 0,
            bottleVolumeMl24h: 0,
            wetDiaperCount24h: 0,
            dirtyDiaperCount24h: 0,
            unspecifiedDiaperCount24h: 0,
            tummyTimeMinutes24h: 0,
            hasAnyRecords: true
        )
        let fallbackText = FamilyPostcardFormatter.format(snapshot: syntheticFallback, locale: .srLatn)
        #expect(fallbackText.hasPrefix("Pozdrav od nas."))
        #expect(!fallbackText.contains("Pozdrav od nas!"))
    }
}
