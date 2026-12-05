import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("CRAFT-006 — 3 a.m. Forgiveness Domain, Anchor, Scrubber & Prompt Isolation (ADR-026)")
struct CraftForgivenessV5Tests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func date(day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: comps))
    }

    @Test("ResumableTimerResolver enforces 1199s vs 1201s boundary and excludes untimed quick feeds")
    func resumeWindowBoundariesAndUntimedFeedExclusion() throws {
        let now = try date(day: 26, hour: 3, minute: 30)
        let babyId = BabyProfile.defaultBabyId
        let feedIn = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-2_000),
            timeZone: belgrade,
            payload: .feed(
                FeedDetails(
                    method: .breast, breastSide: .left, leftDurationSeconds: 600,
                    endedAtUtc: now.addingTimeInterval(-1_199))
            )
        )
        let feedOut = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-2_500),
            timeZone: belgrade,
            payload: .feed(
                FeedDetails(
                    method: .breast, breastSide: .right, rightDurationSeconds: 600,
                    endedAtUtc: now.addingTimeInterval(-1_201))
            )
        )
        let quickFeed = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-120),
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 600, endedAtUtc: nil))
        )
        let sleepIn = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-4_000),
            timeZone: belgrade,
            payload: .sleep(SleepDetails(endedAtUtc: now.addingTimeInterval(-1_199)))
        )
        let sleepOut = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-5_000),
            timeZone: belgrade,
            payload: .sleep(SleepDetails(endedAtUtc: now.addingTimeInterval(-1_201)))
        )

        #expect(ResumableTimerResolver.isEligibleFeed(feedIn, babyId: babyId, activeFeed: nil, now: now))
        #expect(!ResumableTimerResolver.isEligibleFeed(feedOut, babyId: babyId, activeFeed: nil, now: now))
        #expect(!ResumableTimerResolver.isEligibleFeed(quickFeed, babyId: babyId, activeFeed: nil, now: now))
        #expect(ResumableTimerResolver.isEligibleSleep(sleepIn, babyId: babyId, activeSleep: nil, now: now))
        #expect(!ResumableTimerResolver.isEligibleSleep(sleepOut, babyId: babyId, activeSleep: nil, now: now))

        let resolved = ResumableTimerResolver.resolve(
            events: [feedOut, quickFeed, feedIn, sleepOut, sleepIn],
            babyId: babyId,
            activeFeed: nil,
            activeSleep: nil,
            now: now
        )
        #expect(resolved.feedEventId == feedIn.id && resolved.sleepEventId == sleepIn.id)
    }

    @Test("ResumableTimerResolver picks only the single most recent event per kind and hides when timer active")
    func resumeResolverScopeCapAndActiveDraftSuppression() throws {
        let now = try date(day: 26, hour: 3, minute: 30)
        let babyId = BabyProfile.defaultBabyId
        let older = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-1_100),
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left, endedAtUtc: now.addingTimeInterval(-600)))
        )
        let newer = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-700),
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .right, endedAtUtc: now.addingTimeInterval(-180)))
        )
        let draft = ActiveFeedDraft(
            babyId: babyId,
            startedAtUtc: now.addingTimeInterval(-60),
            enteredTimeZoneId: belgrade.identifier,
            enteredUtcOffsetSeconds: belgrade.secondsFromGMT(for: now),
            createdAtUtc: now
        )
        let open = ResumableTimerResolver.resolve(
            events: [older, newer], babyId: babyId, activeFeed: nil, activeSleep: nil, now: now
        )
        #expect(open.feedEventId == newer.id && !open.isResumable(eventId: older.id))
        let suppressed = ResumableTimerResolver.resolve(
            events: [older, newer], babyId: babyId, activeFeed: draft, activeSleep: nil, now: now
        )
        #expect(suppressed.feedEventId == nil)
    }

    @Test("FeedTimestampAnchor.end clamps manual quick duration logged at now and never returns a future date")
    func feedEndAnchorClamping() throws {
        let now = try date(day: 26, hour: 10)
        let manualAtNow = SyntheticFixtures.makeEvent(
            occurredAtUtc: now,
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 900, endedAtUtc: nil))
        )
        let manual30mAgo = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-1_800),
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 900, endedAtUtc: nil))
        )
        let timedFeed = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-2_400),
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .right, endedAtUtc: now.addingTimeInterval(-300)))
        )
        #expect(FeedTimestampAnchor.end.effectiveDate(for: manualAtNow, now: now) == now)
        #expect(FeedTimestampAnchor.end.effectiveDate(for: manual30mAgo, now: now) == now.addingTimeInterval(-900))
        #expect(FeedTimestampAnchor.start.effectiveDate(for: timedFeed, now: now) == now.addingTimeInterval(-2_400))
        #expect(FeedTimestampAnchor.end.effectiveDate(for: timedFeed, now: now) == now.addingTimeInterval(-300))
    }

    @Test("FeedTimestampAnchor matches across HomeDanasSummary, WidgetProjection, and ShiftHandoffSnapshot")
    func crossSurfaceFeedTimestampAnchorConsistency() throws {
        let now = try date(day: 26, hour: 10, minute: 40)
        let start = try date(day: 26, hour: 10, minute: 0)
        let end = try date(day: 26, hour: 10, minute: 35)
        let feed = SyntheticFixtures.makeEvent(
            occurredAtUtc: start,
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 2_100, endedAtUtc: end))
        )
        let clock = FixedClock(now: now, timeZone: belgrade)
        let home = HomeSnapshot.build(events: [feed], activeSleep: nil, activeFeed: nil, now: now, timeZone: belgrade)
        let danas = HomeDanasSummary.build(
            home: home, events: [feed], clock: clock, babyId: BabyProfile.defaultBabyId, feedTimestampAnchor: .end
        )
        let widget = WidgetProjectionStore.buildProjection(
            from: home, babyId: BabyProfile.defaultBabyId, locale: .srLatn, now: now, feedTimestampAnchor: .end
        )
        let handoff = ShiftHandoffSnapshot.build(
            events: [feed], activeSleep: nil, activeFeed: nil, now: now, feedTimestampAnchor: .end
        )
        let handoffText = SerbianFormatter.formatShiftHandoffText(handoff, displayTimeZone: belgrade, locale: .srLatn)

        #expect(danas.lastFeed?.effectiveDateUtc == end && danas.lastFeed?.elapsedSeconds == 300)
        #expect(widget.lastFeedUtc == end && handoff.lastFeedEffectiveUtc == end && handoffText.contains("10:35"))
        #expect(SerbianFormatter.formatFeedRelativeFreshness(feed, anchor: .end, now: now, locale: .en) == "5 min ago")
        let empty = HomeDanasSummary.build(events: [], clock: clock, feedTimestampAnchor: .end)
        #expect(empty.isEmpty && empty.lastFeed == nil)
    }

    @Test("OppositeBreastResolver alternates single sides and returns nil for both or nil")
    func oppositeBreastResolverCases() {
        #expect(OppositeBreastResolver.nextSide(after: .left) == .right)
        #expect(OppositeBreastResolver.nextSide(after: .right) == .left)
        #expect(OppositeBreastResolver.nextSide(after: .both) == nil)
        #expect(OppositeBreastResolver.nextSide(after: nil) == nil)
    }

    @Test("BackfillScrubberMath enforces 0..720m bounds, 45%/55% split, step snapping, and sleep Start/End bounds")
    func backfillScrubberMathBoundsAndProgressiveSplit() throws {
        let now = try date(day: 26, hour: 0, minute: 12)
        #expect(BackfillScrubberMath.clampedStepMinutes(1) == 1 && BackfillScrubberMath.clampedStepMinutes(3) == 5)
        #expect(BackfillScrubberMath.clampedMinutesAgo(-25) == 0 && BackfillScrubberMath.clampedMinutesAgo(900) == 720)
        #expect(BackfillScrubberMath.minutesAgo(forNormalizedDistance: 0.0, stepMinutes: 5) == 0)
        #expect(BackfillScrubberMath.minutesAgo(forNormalizedDistance: 0.45, stepMinutes: 5) == 60)
        #expect(BackfillScrubberMath.minutesAgo(forNormalizedDistance: 1.0, stepMinutes: 5) == 720)
        #expect(abs(BackfillScrubberMath.normalizedDistance(forMinutesAgo: 60) - 0.45) < 0.0001)
        #expect(BackfillScrubberMath.minutesAgo(forTrackPosition: 1.2, stepMinutes: 1) == 0)
        #expect(BackfillScrubberMath.minutesAgo(for: now.addingTimeInterval(600), now: now) == 0)
        #expect(BackfillScrubberMath.date(forMinutesAgo: -10, now: now) == now)

        let sleepEnd = now.addingTimeInterval(-300)
        #expect(BackfillScrubberMath.clampedSleepStart(now, end: sleepEnd, now: now) < sleepEnd)
        let clampedEnd = BackfillScrubberMath.clampedSleepEnd(
            now.addingTimeInterval(600), start: now.addingTimeInterval(-1_800), now: now
        )
        #expect(clampedEnd <= now && clampedEnd > now.addingTimeInterval(-1_800))
    }

    @Test("UserPreferences decodes legacy JSON safely with defaults and clamps manualTimeStepMinutes")
    func userPreferencesLegacyDecodeAndClamping() throws {
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: Data("{\"hapticsEnabled\":true}".utf8))
        #expect(decoded.feedTimestampAnchor == .start && decoded.manualTimeStepMinutes == 5)
        #expect(decoded.resumedFeedMeta == nil && decoded.resumedSleepMeta == nil)

        let clamped = try JSONDecoder().decode(
            UserPreferences.self, from: Data("{\"manualTimeStepMinutes\":3,\"feedTimestampAnchor\":\"end\"}".utf8)
        )
        #expect(clamped.manualTimeStepMinutes == 5 && clamped.feedTimestampAnchor == .end)
    }

    @Test("Imported Nara CSV history (90 days) never triggers Feedback or Review prompts on Day 1")
    func csvPromptIsolationExcludesLegacySourceEvents() throws {
        let now = try date(day: 26, hour: 14)
        let imported: [BabyEvent] = (0..<90).map { dayOffset in
            let timestamp = now.addingTimeInterval(-TimeInterval(dayOffset * 86_400 + 3_600))
            return BabyEvent(
                occurredAtUtc: timestamp,
                enteredTimeZoneId: belgrade.identifier,
                enteredUtcOffsetSeconds: belgrade.secondsFromGMT(for: timestamp),
                payload: .feed(FeedDetails(method: .bottle, volumeMl: 120)),
                createdAtUtc: now,
                updatedAtUtc: now,
                legacySourceId: "nara-csv-\(dayOffset)"
            )
        }
        let prefs = UserPreferences()
        #expect(FeedbackPromptEligibility.countActiveLoggedDays(events: imported, timeZone: belgrade) == 0)
        #expect(
            !FeedbackPromptEligibility.isEligible(events: imported, preferences: prefs, now: now, timeZone: belgrade))
        #expect(ReviewPromptEligibility.countNativeActiveEvents(imported) == 0)
        #expect(!isReviewEligible(events: imported, now: now))

        var mixed = imported
        for dayOffset in 0..<7 {
            for idx in 0..<3 {
                let timestamp = now.addingTimeInterval(-TimeInterval(dayOffset * 86_400 + (idx + 1) * 1_800))
                mixed.append(
                    SyntheticFixtures.makeEvent(
                        occurredAtUtc: timestamp, timeZone: belgrade, payload: .diaper(DiaperDetails(diaperType: .wet))
                    )
                )
            }
        }
        #expect(FeedbackPromptEligibility.countActiveLoggedDays(events: mixed, timeZone: belgrade) == 7)
        #expect(FeedbackPromptEligibility.isEligible(events: mixed, preferences: prefs, now: now, timeZone: belgrade))
        #expect(isReviewEligible(events: mixed, now: now))
    }

    private func isReviewEligible(events: [BabyEvent], now: Date) -> Bool {
        let context = ReviewPromptInput(
            activeLoggedDays: 0,
            totalActiveEvents: 0,
            now: now,
            timeZone: belgrade,
            hasActiveTimers: false,
            hoursSinceLastFrictionOrError: nil,
            daysSinceLastPrompt: nil,
            lastPromptedVersion: nil,
            currentVersion: "1.0.0",
            isTestFlightOrDebug: false
        )
        return ReviewPromptEligibility.isEligible(events: events, context: context)
    }
}

extension CraftForgivenessV5Tests {
    @Test("LastRecordedBreastSideResolver reports recorded single side only and never guesses opposite side")
    func lastRecordedBreastSideResolverDirectCases() {
        #expect(LastRecordedBreastSideResolver.singleSide(from: .left) == .left)
        #expect(
            LastRecordedBreastSideResolver.singleSide(from: .left)
                != OppositeBreastResolver.nextSide(after: .left)
        )
        #expect(LastRecordedBreastSideResolver.singleSide(from: .right) == .right)
        #expect(LastRecordedBreastSideResolver.singleSide(from: .both) == nil)
        #expect(LastRecordedBreastSideResolver.singleSide(from: nil) == nil)
    }

    @Test("LastRecordedBreastSideResolver respects HomeSnapshot last single side, bottles, both, and deletes")
    func lastRecordedBreastSideResolverSnapshotCases() throws {
        let now = try date(day: 26, hour: 12, minute: 0)
        let leftFeed = makeBreastFeed(at: now.addingTimeInterval(-3_600), side: .left)
        let rightFeed = makeBreastFeed(at: now.addingTimeInterval(-7_200), side: .right)
        let bottle = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-1_800), timeZone: belgrade,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 90))
        )
        let bothFeed = makeBreastFeed(at: now.addingTimeInterval(-900), side: .both)
        let deletedLeft = makeBreastFeed(at: now.addingTimeInterval(-600), side: .left, deletedAt: now)

        #expect(lastRecordedSide(in: [leftFeed], now: now) == .left)
        #expect(lastRecordedSide(in: [rightFeed, bottle], now: now) == .right)
        #expect(lastRecordedSide(in: [leftFeed, bothFeed], now: now) == nil)
        #expect(lastRecordedSide(in: [rightFeed, deletedLeft], now: now) == .right)
    }

    private func makeBreastFeed(at date: Date, side: BreastSide, deletedAt: Date? = nil) -> BabyEvent {
        SyntheticFixtures.makeEvent(
            occurredAtUtc: date, timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: side)), deletedAtUtc: deletedAt
        )
    }

    private func lastRecordedSide(in events: [BabyEvent], now: Date) -> BreastSide? {
        let snap = HomeSnapshot.build(events: events, activeSleep: nil, now: now, timeZone: belgrade)
        return LastRecordedBreastSideResolver.singleSide(from: snap.lastBreastSideMemory?.side)
    }
}
