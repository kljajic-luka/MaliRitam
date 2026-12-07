import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

#if canImport(UIKit) && os(iOS)
import UIKit
#endif

#if canImport(WidgetKit) && os(iOS)
import WidgetKit
#endif

/// Shared execution coordinator for Lock Screen Live Activity intents and Siri / Action Button shortcuts.
/// Routes writes directly to Class A SQLite when unlocked, and atomically spools into Class C
/// `PendingIntentOps.jsonl` (`fsync`-durable) when Class A keys are unavailable.
enum IntentExecutionBridge {
    struct StorageContext: Sendable {
        let repository: SQLiteEventStore
        let service: EventService
        let spool: PendingIntentSpool
        let clock: any Clock
    }

    struct Environment: Sendable {
        let isProtectedDataAvailable: @Sendable () async -> Bool
        let makeSpool: @Sendable () throws -> PendingIntentSpool
        let makeContext: @Sendable () throws -> StorageContext
        let makeClock: @Sendable () -> any Clock
        let widgetProjectionStore: @Sendable () -> WidgetProjectionStore
        let notifyMutationAndSyncLiveActivity: @MainActor @Sendable (EventService) async -> Void
        let reloadWidgetsAndNotifyStore: @Sendable () async -> Void

        static let live = Environment(
            isProtectedDataAvailable: { await IntentExecutionBridge.isProtectedDataAvailable() },
            makeSpool: { try IntentExecutionBridge.makeSpool() },
            makeContext: { try IntentExecutionBridge.makeContext() },
            makeClock: { SystemClock() },
            widgetProjectionStore: { WidgetProjectionStore() },
            notifyMutationAndSyncLiveActivity: { service in
                await IntentExecutionBridge.notifyMutationAndSyncLiveActivity(using: service)
            },
            reloadWidgetsAndNotifyStore: {
                await IntentExecutionBridge.reloadWidgetsAndNotifyStore()
            }
        )
    }

    static func isProtectedDataAvailable() async -> Bool {
        #if canImport(UIKit) && os(iOS)
        return await MainActor.run {
            UIApplication.shared.isProtectedDataAvailable
        }
        #else
        return true
        #endif
    }

    static func makeSpool() throws -> PendingIntentSpool {
        try PendingIntentSpool.defaultShared()
    }

    static func makeContext() throws -> StorageContext {
        let dbURL = try DatabaseLocator.defaultDatabaseURL()
        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let repository = try SQLiteEventStore(databaseURL: dbURL)
        let clock = SystemClock()
        let service = EventService(
            repository: repository,
            clock: clock,
            widgetProjectionStore: WidgetProjectionStore(),
            intentSpool: spool
        )
        return StorageContext(
            repository: repository,
            service: service,
            spool: spool,
            clock: clock
        )
    }

    static func executeOrSpool<Value: Sendable>(
        kind: PendingIntentOperationKind,
        breastSide: BreastSide? = nil,
        feedMethod: FeedMethod? = nil,
        diaperType: DiaperType? = nil,
        environment: Environment = .live,
        commit: @Sendable (StorageContext) async throws -> Value
    ) async throws -> PendingIntentOutcome<Value> {
        let clock = environment.makeClock()
        let operation = PendingIntentOp(
            kind: kind,
            queuedAtUtc: clock.now,
            enteredTimeZoneId: clock.timeZone.identifier,
            monotonicSample: clock.monotonicSample(),
            breastSide: breastSide,
            feedMethod: feedMethod,
            diaperType: diaperType
        )
        let spool = try environment.makeSpool()

        do {
            let outcome = try await PendingIntentDispatcher.executeOrSpool(
                operation: operation,
                isProtectedDataAvailable: environment.isProtectedDataAvailable,
                spool: spool,
                commit: {
                    let context = try environment.makeContext()
                    _ = try await context.service.replayPendingIntentSpool()
                    return try await commit(context)
                }
            )
            if case .spooled = outcome {
                DiagnosticsManager.shared.timers.info(
                    "Intent spooled while protected DB locked kind=\(kind.rawValue, privacy: .public)"
                )
            }
            return outcome
        } catch {
            if PendingIntentDispatcher.isDatabaseLockOrAccessError(error) {
                DiagnosticsManager.shared.logError(.timers, operation: "intentSpool.\(kind.rawValue)", error: error)
            }
            throw error
        }
    }

    static func fallbackLocale(environment: Environment = .live) async -> AppLocale {
        if let projection = try? await environment.widgetProjectionStore().read() {
            return projection.locale
        }
        return .srLatn
    }

    static func spooledDialogMessage(
        for kind: PendingIntentOperationKind,
        locale: AppLocale
    ) -> String {
        switch (kind, locale) {
        case (.stopSleep, .srLatn):
            return "Spavanje je sačuvano i sinhronizovaće se po otključavanju telefona."
        case (.stopSleep, .en):
            return "Sleep saved and will sync once iPhone unlocks."
        case (.stopFeed, .srLatn):
            return "Dojenje je sačuvano i sinhronizovaće se po otključavanju telefona."
        case (.stopFeed, .en):
            return "Nursing saved and will sync once iPhone unlocks."
        case (_, .srLatn):
            return "Zapis je sačuvan i sinhronizovaće se po otključavanju telefona."
        case (_, .en):
            return "Entry saved and will sync once iPhone unlocks."
        }
    }

    @MainActor
    static func notifyMutationAndSyncLiveActivity(using service: EventService) async {
        if let prefs = try? await service.loadPreferences(),
            let home = try? await service.homeSnapshot()
        {
            let timeZone = TimeZone.current
            await SleepLiveActivityController().sync(
                activeSleep: home.activeSleep,
                preferences: prefs,
                timeZone: timeZone,
                scheduleInProcessTransition: false
            )
            await FeedLiveActivityController().sync(
                activeFeed: home.activeFeed,
                preferences: prefs,
                timeZone: timeZone
            )
        }
        #if canImport(WidgetKit) && os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        NotificationCenter.default.post(name: .littleRhythmStoreDidMutate, object: nil)
    }

    static func endAllSleepLiveActivities() async {
        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<SleepActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }

    static func endAllFeedLiveActivities() async {
        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<FeedActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }

    static func reloadWidgetsAndNotifyStore() async {
        #if canImport(WidgetKit) && os(iOS)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
        await MainActor.run {
            NotificationCenter.default.post(name: .littleRhythmStoreDidMutate, object: nil)
        }
    }
}
