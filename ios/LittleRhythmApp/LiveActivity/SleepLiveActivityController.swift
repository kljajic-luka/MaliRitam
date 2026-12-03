import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Coordinates opt-in Lock Screen Live Activities for an active sleep timer,
/// including the 7 h 45 m transition to the calm final card before iOS's 8-hour limit.
@MainActor
public final class SleepLiveActivityController {
    private var calmFinalTransitionTask: Task<Void, Never>?
    private var syncGeneration: UInt64 = 0

    public init() {}

    public func sync(
        activeSleep: ActiveSleepDraft?, preferences: UserPreferences, timeZone: TimeZone,
        now: Date = Date(), monotonic: MonotonicSample? = nil, scheduleInProcessTransition: Bool = true
    ) async {
        syncGeneration &+= 1
        let generation = syncGeneration
        calmFinalTransitionTask?.cancel()
        calmFinalTransitionTask = nil

        #if canImport(ActivityKit) && os(iOS)
        guard preferences.sleepLiveActivityEnabled, let draft = activeSleep,
            ActivityAuthorizationInfo().areActivitiesEnabled
        else {
            await endAll()
            return
        }

        let schedule = SleepLiveActivitySchedule.evaluate(draft: draft, at: now, monotonic: monotonic)
        let state = SleepActivityAttributes.ContentState(
            startedAtUtc: schedule.timerAnchorUtc, timerEndAtUtc: schedule.calmFinalAtUtc,
            startedClockText: SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone),
            localeRaw: preferences.preferredLocale.rawValue, phase: schedule.phase
        )
        let content = ActivityContent(state: state, staleDate: schedule.staleDate)
        let matched = await reconcileActivities(
            draftId: draft.id, generation: generation, phase: schedule.phase, content: content
        )
        guard syncGeneration == generation else { return }
        if !matched {
            _ = try? Activity.request(
                attributes: SleepActivityAttributes(draftId: draft.id), content: content, pushType: nil
            )
        }
        if scheduleInProcessTransition, let delay = schedule.secondsUntilCalmFinal {
            scheduleCalmFinalUpdate(draftId: draft.id, generation: generation, baseState: state, delaySeconds: delay)
        }
        #else
        _ = (activeSleep, preferences, timeZone, now, monotonic, scheduleInProcessTransition, generation)
        #endif
    }

    public func endAll() async {
        syncGeneration &+= 1
        calmFinalTransitionTask?.cancel()
        calmFinalTransitionTask = nil
        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<SleepActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }

    #if canImport(ActivityKit) && os(iOS)
    private func reconcileActivities(
        draftId: UUID, generation: UInt64, phase: LiveActivityPhase,
        content: ActivityContent<SleepActivityAttributes.ContentState>
    ) async -> Bool {
        var matched = false
        for activity in Activity<SleepActivityAttributes>.activities {
            guard syncGeneration == generation else { return true }
            if activity.activityState == .dismissed { continue }
            guard activity.attributes.draftId == draftId, !matched else {
                await activity.end(nil, dismissalPolicy: .immediate)
                continue
            }
            switch activity.activityState {
            // `.pending` (iOS 27 SDK, ADR-038): requested but not yet shown; keep it and send the latest state,
            // exactly as the `@unknown default` branch did before Xcode 27.2.
            case .active, .stale, .pending:
                matched = true
                await activity.update(content)
            case .ended where phase == .calmFinal:
                matched = true
            case .ended:
                await activity.end(nil, dismissalPolicy: .immediate)
            case .dismissed:
                continue
            @unknown default:
                matched = true
                await activity.update(content)
            }
        }
        return matched
    }

    private func scheduleCalmFinalUpdate(
        draftId: UUID, generation: UInt64,
        baseState: SleepActivityAttributes.ContentState, delaySeconds: TimeInterval
    ) {
        calmFinalTransitionTask?.cancel()
        calmFinalTransitionTask = Task { @MainActor [weak self] in
            if delaySeconds > 0 { try? await Task.sleep(for: .seconds(delaySeconds)) }
            guard !Task.isCancelled, let self, self.syncGeneration == generation else { return }
            var finalState = baseState
            finalState.phase = .calmFinal
            let finalContent = ActivityContent(state: finalState, staleDate: nil)
            for activity in Activity<SleepActivityAttributes>.activities
            where activity.attributes.draftId == draftId
                && (activity.activityState == .active || activity.activityState == .stale)
            {
                guard self.syncGeneration == generation else { return }
                await activity.update(finalContent)
            }
        }
    }
    #endif
}
