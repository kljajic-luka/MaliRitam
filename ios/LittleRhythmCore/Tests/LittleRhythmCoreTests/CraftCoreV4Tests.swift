import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Tactile Craft v4 Core — Toast, Bottle Default, Friction & Review (ADR-025)")
struct CraftCoreV4Tests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func date(day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: comps))
    }

    @Test("UndoToastState coalesces rapid saves, honors 4.5s/9.0s timeouts, and pauses/resumes")
    func undoToastCoalescingAndPauseResume() throws {
        let start = try date(day: 25, hour: 12)
        let (id1, id2) = (UUID(), UUID())
        var state = UndoToastState.present(existing: nil, targetId: id1, now: start, isVoiceOverOrAX: false)
        #expect(state.latestTargetId == id1 && state.coalescedCount == 1 && state.pulseRevision == 1)
        #expect(state.remainingSeconds == 4.5 && !state.isPaused)

        state.pause(at: start.addingTimeInterval(1.5))
        #expect(state.isPaused && abs(state.remainingSeconds - 3.0) < 0.001)
        #expect(abs(state.resume(at: start.addingTimeInterval(6.0)) - 3.0) < 0.001 && !state.isPaused)

        let next = UndoToastState.present(
            existing: state, targetId: id2, now: start.addingTimeInterval(7.0), isVoiceOverOrAX: true
        )
        #expect(next.latestTargetId == id2 && next.coalescedCount == 2 && next.pulseRevision == 2)
        #expect(next.remainingSeconds == 9.0 && next.isRapidUndo(at: start.addingTimeInterval(14.9)))
        #expect(!next.isRapidUndo(at: start.addingTimeInterval(15.0)))
    }

    @Test("Smart bottle mL defaults to 90, clamps 10...350, and decodes legacy preferences")
    func smartBottleVolumePreference() throws {
        #expect(UserPreferences().effectiveDefaultBottleVolumeMl == 90)
        #expect(UserPreferences(lastBottleVolumeMl: 4).effectiveDefaultBottleVolumeMl == 10)
        #expect(UserPreferences(lastBottleVolumeMl: 500).effectiveDefaultBottleVolumeMl == 350)
        #expect(UserPreferences(lastBottleVolumeMl: 125).effectiveDefaultBottleVolumeMl == 125)

        let decoded = try JSONDecoder().decode(UserPreferences.self, from: Data("{\"hapticsEnabled\":true}".utf8))
        #expect(decoded.lastBottleVolumeMl == nil && decoded.effectiveDefaultBottleVolumeMl == 90)
        #expect(decoded.uxFrictionTracker.buckets.isEmpty)
    }

    @Test("UXFrictionTracker prunes >14d, buckets night friction, formats health line, and wipes on erase")
    func frictionRollingWindowSummaryAndErase() async throws {
        var tracker = UXFrictionTracker()
        let oldDay = try date(day: 1, hour: 10)
        let nightDay = try date(day: 25, hour: 3)
        let dayTime = try date(day: 25, hour: 14)
        tracker.record(.rapidUndo, at: oldDay, timeZone: belgrade)
        tracker.record(.sheetAbandon, at: nightDay, timeZone: belgrade)
        tracker.record(.immediateEdit, at: dayTime, timeZone: belgrade)
        tracker.record(.doubleTapDebounce, at: dayTime, timeZone: belgrade)

        let totals = tracker.totals(asOf: dayTime, timeZone: belgrade)
        #expect(totals.rapidUndoCount == 0 && totals.sheetAbandonCount == 1 && totals.nightFrictionCount == 1)
        #expect(totals.immediateEditCount == 1 && totals.doubleTapDebounceCount == 1)
        #expect(totals.hoursSinceLastFriction(at: dayTime.addingTimeInterval(48 * 3600)) == 48)

        let serbian = FeedbackMessageBuilder.uxHealthLine(totals, locale: .srLatn)
        let english = FeedbackMessageBuilder.uxHealthLine(totals, locale: .en)
        #expect(serbian.contains("UX zdravlje (14d)") && serbian.contains("napušteno 1"))
        #expect(english.contains("UX health (14d)") && english.contains("abandon 1"))

        let store = try SQLiteEventStore(inMemory: true)
        var prefs = try await store.loadPreferences()
        prefs.uxFrictionTracker = tracker
        prefs.lastBottleVolumeMl = 140
        try await store.savePreferences(prefs)
        try await store.eraseAllData()
        let wiped = try await store.loadPreferences()
        #expect(wiped.uxFrictionTracker.buckets.isEmpty && wiped.lastBottleVolumeMl == nil)
    }

    private func makeReviewInput(
        now: Date, days: Int = 7, events: Int = 15, timers: Bool = false
    ) -> ReviewPromptInput {
        ReviewPromptInput(
            activeLoggedDays: days, totalActiveEvents: events, now: now, timeZone: belgrade,
            hasActiveTimers: timers, hoursSinceLastFrictionOrError: 48, daysSinceLastPrompt: 90,
            lastPromptedVersion: "1.0.0", currentVersion: "1.0.1", isTestFlightOrDebug: false
        )
    }

    @Test("ReviewPromptEligibility enforces every ADR-025 daytime, cadence, friction, and release gate")
    func reviewPromptEligibilityBoundaries() throws {
        let day = try date(day: 25, hour: 14)
        #expect(ReviewPromptEligibility.isEligible(makeReviewInput(now: day)))
        #expect(!ReviewPromptEligibility.isEligible(makeReviewInput(now: day, days: 6)))
        #expect(!ReviewPromptEligibility.isEligible(makeReviewInput(now: day, events: 14)))
        #expect(!ReviewPromptEligibility.isEligible(makeReviewInput(now: try date(day: 25, hour: 19))))
        #expect(!ReviewPromptEligibility.isEligible(makeReviewInput(now: try date(day: 25, hour: 8, minute: 59))))
        #expect(!ReviewPromptEligibility.isEligible(makeReviewInput(now: day, timers: true)))
        #expect(
            !ReviewPromptEligibility.isEligible(
                ReviewPromptInput(
                    activeLoggedDays: 7, totalActiveEvents: 15, now: day, timeZone: belgrade,
                    hasActiveTimers: false, hoursSinceLastFrictionOrError: 47, daysSinceLastPrompt: 90,
                    lastPromptedVersion: "1.0.0", currentVersion: "1.0.1", isTestFlightOrDebug: false
                )))
        #expect(
            !ReviewPromptEligibility.isEligible(
                ReviewPromptInput(
                    activeLoggedDays: 7, totalActiveEvents: 15, now: day, timeZone: belgrade,
                    hasActiveTimers: false, hoursSinceLastFrictionOrError: 48, daysSinceLastPrompt: 89,
                    lastPromptedVersion: "1.0.0", currentVersion: "1.0.1", isTestFlightOrDebug: false
                )))
        #expect(
            !ReviewPromptEligibility.isEligible(
                ReviewPromptInput(
                    activeLoggedDays: 7, totalActiveEvents: 15, now: day, timeZone: belgrade,
                    hasActiveTimers: false, hoursSinceLastFrictionOrError: 48, daysSinceLastPrompt: 90,
                    lastPromptedVersion: "1.0.1", currentVersion: "1.0.1", isTestFlightOrDebug: false
                )))
        #expect(
            !ReviewPromptEligibility.isEligible(
                ReviewPromptInput(
                    activeLoggedDays: 7, totalActiveEvents: 15, now: day, timeZone: belgrade,
                    hasActiveTimers: false, hoursSinceLastFrictionOrError: 48, daysSinceLastPrompt: 90,
                    lastPromptedVersion: "1.0.0", currentVersion: "1.0.1", isTestFlightOrDebug: true
                )))
    }
}
