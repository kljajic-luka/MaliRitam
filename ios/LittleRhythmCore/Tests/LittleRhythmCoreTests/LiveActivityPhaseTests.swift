import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Sleep Live Activity 8-Hour Phase & Schedule (ADR-034, R3)")
struct LiveActivityPhaseTests {
    private func utc(
        _ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0
    ) throws -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = SyntheticFixtures.gmtTZ
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        return try #require(cal.date(from: parts))
    }

    @Test("Threshold boundaries: < 7h45 is live with staleDate, >= 7h45 and >= 8h are calmFinal")
    func thresholdBoundariesAndPersistedDuration() throws {
        let start = try utc(2026, 11, 29, 20, 15)
        let justBefore = start.addingTimeInterval(LiveActivityPhase.calmFinalThresholdSeconds - 1)
        let exactCutoff = start.addingTimeInterval(LiveActivityPhase.calmFinalThresholdSeconds)
        let live = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: justBefore)
        #expect(live.phase == .live && live.elapsedSeconds == 27_899 && live.staleDate == exactCutoff)
        #expect(live.secondsUntilCalmFinal == 1 && live.timerInterval == start...exactCutoff)

        let atCutoff = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: exactCutoff)
        #expect(atCutoff.phase == .calmFinal && atCutoff.elapsedSeconds == 27_900)
        #expect(atCutoff.staleDate == nil && atCutoff.secondsUntilCalmFinal == nil)

        let atEight = SleepLiveActivitySchedule.evaluate(
            startedAtUtc: start, at: start.addingTimeInterval(LiveActivityPhase.systemLiveLimitSeconds)
        )
        let nineHours = start.addingTimeInterval(9 * 3600)
        let atNine = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: nineHours)
        #expect(atEight.phase == .calmFinal && atEight.elapsedSeconds == 28_800)
        #expect(atNine.phase == .calmFinal && atNine.elapsedSeconds == 32_400)
        #expect(LiveActivityPhase.resolve(startedAtUtc: start, at: justBefore) == .live)
        #expect(LiveActivityPhase.resolve(startedAtUtc: start, at: exactCutoff) == .calmFinal)
        #expect(LiveActivityPhase.resolve(startedAtUtc: start, at: nineHours) == .calmFinal)
    }

    @Test("Overnight sleep across midnight switches at 05:00 local and keeps 21:15 start clock")
    func overnightAcrossMidnight() throws {
        let belgrade = SyntheticFixtures.belgradeTZ
        let start = try utc(2026, 11, 29, 20, 15)  // 21:15 CET
        let beforeCutoff = try utc(2026, 11, 30, 3, 59, 59)  // 04:59:59 CET
        let atCutoff = try utc(2026, 11, 30, 4, 0, 0)  // 05:00:00 CET
        let wake = try utc(2026, 11, 30, 5, 15, 0)  // 06:15:00 CET (9 h)

        #expect(SerbianFormatter.formatClock24(start, in: belgrade) == "21:15")
        #expect(SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: beforeCutoff).phase == .live)
        #expect(SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: atCutoff).phase == .calmFinal)
        let wakeSchedule = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: wake)
        #expect(wakeSchedule.phase == .calmFinal && wakeSchedule.elapsedSeconds == 9 * 3600)
    }

    @Test("Europe/Belgrade DST spring-forward uses real elapsed UTC duration, not shifted wall clock")
    func dstSpringForwardOvernight() throws {
        let belgrade = SyntheticFixtures.belgradeTZ
        // 2026-03-28 21:15 CET -> 05:59 CEST is 7h44m real elapsed (.live); 06:00 CEST is 7h45m (.calmFinal).
        let start = try utc(2026, 3, 28, 20, 15)
        let at0559 = try utc(2026, 3, 29, 3, 59)
        let at0600 = try utc(2026, 3, 29, 4, 0)
        let at0615 = try utc(2026, 3, 29, 4, 15)

        #expect(SerbianFormatter.formatClock24(start, in: belgrade) == "21:15")
        let before = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: at0559)
        #expect(before.phase == .live && before.elapsedSeconds == (7 * 60 + 44) * 60 && before.staleDate == at0600)
        let cutoff = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: at0600)
        #expect(cutoff.phase == .calmFinal && cutoff.elapsedSeconds == LiveActivityPhase.calmFinalThresholdSeconds)
        let atEight = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: at0615)
        #expect(atEight.phase == .calmFinal && atEight.elapsedSeconds == LiveActivityPhase.systemLiveLimitSeconds)
    }

    @Test("Europe/Belgrade DST fall-back uses real elapsed UTC duration across repeated 02:00 hour")
    func dstFallBackOvernight() throws {
        let belgrade = SyntheticFixtures.belgradeTZ
        // 2026-10-24 21:15 CEST -> 03:59 CET is 7h44m real elapsed (.live); 04:00 CET is 7h45m (.calmFinal).
        let start = try utc(2026, 10, 24, 19, 15)
        let at0359 = try utc(2026, 10, 25, 2, 59)
        let at0400 = try utc(2026, 10, 25, 3, 0)
        let at0515 = try utc(2026, 10, 25, 4, 15)

        #expect(SerbianFormatter.formatClock24(start, in: belgrade) == "21:15")
        let before = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: at0359)
        #expect(before.phase == .live && before.staleDate == at0400)
        let cutoff = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: at0400)
        #expect(cutoff.phase == .calmFinal && cutoff.elapsedSeconds == LiveActivityPhase.calmFinalThresholdSeconds)
        let atNine = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: at0515)
        #expect(atNine.phase == .calmFinal && atNine.elapsedSeconds == 9 * 3600)
    }

    @Test("ActiveSleepDraft honors monotonic anchor, post-reboot persisted start, and clock rollback safety")
    func draftEvaluationAndStaleDisplayPhase() throws {
        let start = try utc(2026, 11, 29, 20, 15)
        let draft = ActiveSleepDraft(
            startedAtUtc: start, enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600, createdAtUtc: start,
            bootSessionId: "boot-1", startedMonotonicSeconds: 1000.0
        )
        let sample = MonotonicSample(bootSessionId: "boot-1", continuousSeconds: 29_800.0)
        let skewed = start.addingTimeInterval(3600)
        let mono = SleepLiveActivitySchedule.evaluate(draft: draft, at: skewed, monotonic: sample)
        #expect(mono.phase == .calmFinal && mono.elapsedSeconds == 28_800)
        let postReboot = SleepLiveActivitySchedule.evaluate(draft: draft, at: start.addingTimeInterval(9 * 3600))
        #expect(postReboot.phase == .calmFinal && postReboot.elapsedSeconds == 9 * 3600)
        let rolledBack = SleepLiveActivitySchedule.evaluate(startedAtUtc: start, at: start.addingTimeInterval(-30))
        #expect(rolledBack.phase == .live && rolledBack.elapsedSeconds == 0)
        #expect(rolledBack.timerInterval.lowerBound < rolledBack.timerInterval.upperBound)
        #expect(LiveActivityPhase.resolvedDisplayPhase(statePhase: .live, isStale: false) == .live)
        #expect(LiveActivityPhase.resolvedDisplayPhase(statePhase: .live, isStale: true) == .calmFinal)
        #expect(LiveActivityPhase.resolvedDisplayPhase(statePhase: .calmFinal, isStale: false) == .calmFinal)
    }

    @Test("Layout bounds, payload budget (< 4 KB), and bilingual copy match Spec §6.5")
    func layoutBoundsPayloadBudgetAndCopy() throws {
        #expect(SleepLiveActivityLayout.compactTrailingMinWidth == 44.0)
        #expect(SleepLiveActivityLayout.compactTrailingMaxWidth == 52.0)
        #expect(SleepLiveActivityLayout.maxLockScreenHeight == 160.0)
        #expect(SleepLiveActivityLayout.maxPayloadBytes == 4096)
        #expect(SleepLiveActivityLayout.mascotAssetName == "mascot_liveactivity_sleep")

        let payload = [
            "draftId": UUID().uuidString, "startedAtUtc": "2026-11-29T20:15:00Z",
            "timerEndAtUtc": "2026-11-30T04:00:00Z", "startedClockText": "21:15",
            "localeRaw": AppLocale.srLatn.rawValue, "phase": LiveActivityPhase.calmFinal.rawValue,
        ]
        #expect(try JSONEncoder().encode(payload).count < SleepLiveActivityLayout.maxPayloadBytes)
        let srLive = SleepLiveActivityCopy.liveStartedBanner(startedClockText: "21:15", locale: .srLatn)
        let enLive = SleepLiveActivityCopy.liveStartedBanner(startedClockText: "21:15", locale: .en)
        let srFinal = SleepLiveActivityCopy.calmFinalBanner(startedClockText: "21:15", locale: .srLatn)
        let enFinal = SleepLiveActivityCopy.calmFinalBanner(startedClockText: "21:15", locale: .en)
        #expect(srLive == "Spava od 21:15" && enLive == "Sleeping since 21:15")
        #expect(srFinal == "Spava od 21:15 · više od 8 h · Tačno vreme vidiš u aplikaciji")
        #expect(enFinal == "Sleeping since 21:15 · over 8 h · Exact time is in the app")
        #expect(SleepLiveActivityCopy.stopActionLabel(locale: .srLatn) == "Završi san")
        #expect(SleepLiveActivityCopy.stopActionLabel(locale: .en) == "End sleep")
        #expect(SleepLiveActivityCopy.compactOverEightHours(locale: .srLatn) == "8 h+")
        #expect(SleepLiveActivityCopy.compactOverEightHours(locale: .en) == "8 h+")
    }

    @Test("iOS 27 limited-width Dynamic Island content fits the 28 pt circle and StandBy hides the hedgehog")
    func limitedWidthAndStandBySurfaceBounds() {
        let circle = LiveActivitySurfaceLayout.limitedWidthCircleDiameter
        #expect(circle == 28.0)
        #expect(LiveActivitySurfaceLayout.limitedWidthGlyphSize <= circle)
        #expect(SleepLiveActivityLayout.compactMascotSize <= circle)
        #expect(SleepLiveActivityLayout.minimalMascotSize <= circle)
        // The regular compact timer cannot fit the circle, which is why limited width swaps it for a glyph.
        #expect(SleepLiveActivityLayout.compactTrailingMinWidth > circle)
        #expect(LiveActivitySurfaceLayout.standByShowsMascot == false)
    }
}
