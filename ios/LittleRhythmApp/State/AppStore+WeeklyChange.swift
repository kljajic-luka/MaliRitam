import Foundation
import LittleRhythmCore

extension AppStore {
    /// Evaluates the pure two-week comparison report across all shared non-deleted events for the active baby.
    public func weeklyChangeReport(at now: Date? = nil) -> WeeklyChangeReport {
        WeeklyChangeEvaluator.evaluate(
            events: history,
            now: now ?? clock.now,
            timeZone: currentTimeZone,
            babyId: preferences.activeBabyId
        )
    }

    /// True only `09:00..<20:00`, with no active timers, `>= 1` observation, and not dismissed this calendar week.
    public func shouldShowWeeklyChangeHomeCard(at now: Date) -> Bool {
        let hasActiveTimers = home.activeSleep != nil || home.activeFeed != nil
        let report = weeklyChangeReport(at: now)
        return WeeklyChangeEvaluator.shouldShowHomeCard(
            report: report,
            cardState: preferences.weeklyChangeCardState,
            now: now,
            timeZone: currentTimeZone,
            hasActiveTimers: hasActiveTimers
        )
    }

    /// Records that the Home card has been displayed for `weekKey` without interrupting Home rendering.
    public func markWeeklyChangeCardShown(weekKey: String) async {
        guard canPersistUserWrites,
            preferences.weeklyChangeCardState.lastShownWeekKey != weekKey
        else { return }
        await persistWeeklyCardStateMutation(operation: "markWeeklyChangeCardShown") { state in
            state.lastShownWeekKey = weekKey
        }
    }

    /// Hides the Home weekly change card for the rest of the current calendar week.
    public func dismissWeeklyChangeCard(at now: Date? = nil) async {
        let weekKey = weeklyChangeReport(at: now).currentWeek.weekKey
        await persistWeeklyCardStateMutation(operation: "dismissWeeklyChangeCard") { state in
            state.lastShownWeekKey = weekKey
            state.lastDismissedWeekKey = weekKey
        }
    }

    /// Navigates straight to `Ritam -> Ova nedelja` and marks the Home card dismissed for this week when tapped from Home.
    public func openWeeklyChangeComparison(fromHomeCard: Bool, at now: Date? = nil) {
        pendingOpenWeeklyCompare = true
        selectedTab = .rhythm
        if fromHomeCard {
            Task { await dismissWeeklyChangeCard(at: now) }
        }
    }

    private func persistWeeklyCardStateMutation(
        operation: String,
        _ mutate: (inout WeeklyChangeCardState) -> Void
    ) async {
        guard canPersistUserWrites else { return }
        mutatePreferencesInMemory { prefs in
            mutate(&prefs.weeklyChangeCardState)
        }
        do {
            var persisted = try await service.loadPreferences()
            mutate(&persisted.weeklyChangeCardState)
            try await service.savePreferences(persisted)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: operation, error: error)
        }
    }
}
