import Foundation
import LittleRhythmCore

extension AppStore {
    /// Single most recent resumable feed and/or sleep event IDs within the `< 20 min` window.
    public var resumableTimers: ResumableTimerCandidates {
        ResumableTimerResolver.resolve(
            events: history,
            babyId: preferences.activeBabyId,
            activeFeed: home.activeFeed,
            activeSleep: home.activeSleep,
            now: clock.now
        )
    }

    /// Suggested opposite breast side based on the most recently logged single-side nursing session.
    public var suggestedNextBreastSide: BreastSide? {
        OppositeBreastResolver.nextSide(after: home.lastBreastSideMemory?.side)
    }

    /// Most recently recorded single-side nursing breast (`.left` or `.right`), or `nil` for `.both`/none.
    public var lastRecordedSingleBreastSide: BreastSide? {
        LastRecordedBreastSideResolver.singleSide(from: home.lastBreastSideMemory?.side)
    }

    /// Active resumed feed metadata when the running feed draft was resumed from a recent event.
    public var activeResumedFeedMeta: ResumedTimerSessionMeta? {
        guard let draftId = home.activeFeed?.id,
            let meta = preferences.resumedFeedMeta,
            meta.draftId == draftId
        else { return nil }
        return meta
    }

    /// Active resumed sleep metadata when the running sleep draft was resumed from a recent event.
    public var activeResumedSleepMeta: ResumedTimerSessionMeta? {
        guard let draftId = home.activeSleep?.id,
            let meta = preferences.resumedSleepMeta,
            meta.draftId == draftId
        else { return nil }
        return meta
    }

    /// Atomically resumes a recently completed (`< 20 min`) sleep or live-timer nursing event.
    @discardableResult
    public func resumeRecentEvent(id: UUID) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        setSubmitting(true)
        lastErrorMessage = nil
        defer { setSubmitting(false) }

        do {
            _ = try await service.resumeRecentEventAsTimer(eventId: id)
            if undoBanner?.id == id {
                dismissUndoBanner()
            }
            DiagnosticsManager.shared.timers.info("Recent event resumed as active timer")
            haptics.playSleepStarted(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "resumeRecentEvent")
            return false
        }
    }

    /// Atomically toggles whether the elapsed pause gap is counted inside an active resumed timer.
    @discardableResult
    public func toggleResumedTimerGap(kind: ResumedTimerKind, includeGap: Bool) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        setSubmitting(true)
        lastErrorMessage = nil
        defer { setSubmitting(false) }

        do {
            _ = try await service.setResumedTimerGapIncluded(kind: kind, includeGap: includeGap)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "toggleResumedTimerGap")
            return false
        }
    }

    /// Persists the preferred feed freshness anchor (`.start` vs `.end`) and refreshes all surfaces.
    @discardableResult
    public func updateFeedTimestampAnchor(_ anchor: FeedTimestampAnchor) async -> Bool {
        guard preferences.feedTimestampAnchor != anchor else { return true }
        return await updatePreferences { prefs in
            prefs.feedTimestampAnchor = anchor
        }
    }

    /// Persists the manual time scrubber detent step (`1` or `5` minutes).
    @discardableResult
    public func updateManualTimeStepMinutes(_ minutes: Int) async -> Bool {
        let clamped = UserPreferences.clampedManualTimeStepMinutes(minutes)
        guard preferences.manualTimeStepMinutes != clamped else { return true }
        return await updatePreferences { prefs in
            prefs.manualTimeStepMinutes = clamped
        }
    }
}
