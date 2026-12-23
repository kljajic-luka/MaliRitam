import Foundation
import RhythmContent
import RhythmDomain
import RhythmSharedBridge

/// What a widget 1-tap pad logs (`ADR-036`).
public enum WidgetQuickLogKind: String, Sendable {
    case feed
    case diaper
}

public enum WidgetQuickLogOutcome: Equatable, Sendable {
    case logged
    /// Skipped: the same kind was logged (or a timed feed ended) within the 60 s repeat window.
    case skippedRepeat
}

// MARK: - Widget projection & widget quick-logs (R8b, `ADR-036`)

extension EventService {
    public func syncWidgetProjection() async throws {
        guard let widgetProjectionStore else { return }
        let prefs = try await repository.loadPreferences()
        if !prefs.homeWidgetEnabled {
            try await widgetProjectionStore.purge()
            return
        }
        async let eventsTask = repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)
        async let sleepDraftTask = repository.fetchActiveSleepDraft()
        async let feedDraftTask = repository.fetchActiveFeedDraft()
        let (events, sleepDraft, feedDraft) = try await (eventsTask, sleepDraftTask, feedDraftTask)
        let home = HomeSnapshot.build(
            events: events, activeSleep: sleepDraft, activeFeed: feedDraft, now: clock.now, timeZone: clock.timeZone
        )
        // Counts exclude any sleep covered by the running sleep (the widget adds it live) and `Dnevna nega` by type.
        let todayCounts = HomeDanasSummary.buildWidgetTodayCounts(
            events: events, activeSleep: sleepDraft, clock: clock, babyId: prefs.activeBabyId
        )
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = clock.timeZone
        let zajednoMetadata = await resolveZajednoWidgetMetadata(now: clock.now)
        let projection = WidgetProjectionStore.buildProjection(
            from: home,
            babyId: prefs.activeBabyId,
            locale: prefs.preferredLocale,
            now: clock.now,
            feedTimestampAnchor: prefs.feedTimestampAnchor,
            today: WidgetProjectionToday(startUtc: calendar.startOfDay(for: clock.now), counts: todayCounts),
            zajednoSyncedAtUtc: zajednoMetadata.syncedAtUtc,
            lastPartnerHugAtUtc: zajednoMetadata.lastPartnerHugAtUtc
        )
        try await widgetProjectionStore.write(projection)
    }

    private func resolveZajednoWidgetMetadata(
        now: Date
    ) async -> (syncedAtUtc: Date?, lastPartnerHugAtUtc: Date?) {
        guard let sqliteStore = repository as? SQLiteEventStore else {
            return (nil, nil)
        }
        let syncStore = ZajednoSyncStore(store: sqliteStore)
        guard
            let state = try? await syncStore.currentStateSnapshot(),
            case .sharing(let summary) = state
        else {
            return (nil, nil)
        }
        let syncedAt = summary.lastSyncedAtUtc ?? now
        let unseenHugs = (try? await syncStore.unseenHugs()) ?? []
        let incomingHug = ZajednoPresentation.latestUnseenIncomingHug(hugs: unseenHugs, state: state)
        return (syncedAt, incomingHug?.hug.sentAtUtc)
    }

    /// One widget pad tap: skips a likely repeat (no Undo on a widget), otherwise logs "now"
    /// with no method or type. Run it through `WidgetQuickLogGate.shared` so the check and the
    /// write are one step even when two taps arrive at once.
    public func widgetQuickLog(_ kind: WidgetQuickLogKind) async throws -> WidgetQuickLogOutcome {
        let home = try await homeSnapshot()
        let now = clock.now
        let lastLogged: Date?
        switch kind {
        case .feed:
            // A timed feed counts from its end, so "stop nursing, then tap Hranjenje" is a repeat.
            lastLogged = home.lastFeed.map { FeedTimestampAnchor.end.effectiveDate(for: $0, now: now) }
        case .diaper:
            lastLogged = home.lastDiaper?.occurredAtUtc
        }
        if LedgerWidgetQuickLog.isLikelyRepeat(lastLoggedAtUtc: lastLogged, now: now) {
            return .skippedRepeat
        }
        switch kind {
        case .feed:
            _ = try await logFeed(offset: .now, details: FeedDetails(method: nil))
        case .diaper:
            _ = try await logDiaper(offset: .now, details: DiaperDetails(diaperType: nil))
        }
        return .logged
    }
}

/// Process-wide FIFO gate: widget quick-logs run one at a time, so each one's repeat check
/// sees the previous one's write (each widget intent opens its own `EventService`).
public actor WidgetQuickLogGate {
    public static let shared = WidgetQuickLogGate()

    private var tail: Task<Void, Never>?

    public init() {}

    public func run<Value: Sendable>(
        _ operation: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        let prior = tail
        let task = Task { () async throws -> Value in
            await prior?.value
            return try await operation()
        }
        tail = Task { _ = await task.result }
        return try await task.value
    }
}
