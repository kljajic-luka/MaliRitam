import Foundation
import LittleRhythmCore

#if canImport(UIKit)
import UIKit
#endif

extension AppStore {
    static func buildPersistentOrDeferredStore() -> AppStore {
        let clock = SystemClock()
        let resolvedDBURL = try? DatabaseLocator.defaultDatabaseURL()

        if let dbURL = resolvedDBURL, isProtectedDataCurrentlyAccessible() {
            do {
                let components = try makeOnDiskComponents(databaseURL: dbURL, clock: clock)
                let store = AppStore(
                    service: components.service,
                    careService: components.careService,
                    repository: components.repository,
                    clock: clock
                )
                store.startProtectedDataUnlockMonitor()
                return store
            } catch {
                if !PendingIntentDispatcher.isDatabaseLockOrAccessError(error) {
                    DiagnosticsManager.shared.logError(.storage, operation: "makePersistentStore", error: error)
                    let fallback = makeInMemoryFallbackStore(clock: clock, pendingDatabaseURL: nil)
                    fallback.lastErrorMessage = fallback.l10n.errorMessage(for: error)
                    return fallback
                }
            }
        }

        let deferred = makeInMemoryFallbackStore(clock: clock, pendingDatabaseURL: resolvedDBURL)
        deferred.startProtectedDataUnlockMonitor()
        return deferred
    }

    func isProtectedDatabaseAvailableOnCurrentPlatform() -> Bool {
        Self.isProtectedDataCurrentlyAccessible()
    }

    @discardableResult
    func reconnectPersistentStoreIfNeeded() async -> Bool {
        guard let dbURL = pendingPersistentDatabaseURL,
            Self.isProtectedDataCurrentlyAccessible()
        else {
            return false
        }

        do {
            let components = try Self.makeOnDiskComponents(databaseURL: dbURL, clock: clock)
            service = components.service
            careService = components.careService
            repository = components.repository
            pendingPersistentDatabaseURL = nil
            lastErrorMessage = nil
            DiagnosticsManager.shared.storage.info("Reconnected persistent SQLite store after device unlock")
            return true
        } catch {
            if !PendingIntentDispatcher.isDatabaseLockOrAccessError(error) {
                DiagnosticsManager.shared.logError(.storage, operation: "reconnectPersistentStore", error: error)
                lastErrorMessage = l10n.errorMessage(for: error)
            }
            return false
        }
    }

    func replayPendingIntentSpoolIfAvailable() async {
        guard pendingPersistentDatabaseURL == nil,
            Self.isProtectedDataCurrentlyAccessible()
        else {
            return
        }
        do {
            let replayedCount = try await service.replayPendingIntentSpool()
            if replayedCount > 0 {
                DiagnosticsManager.shared.timers.info(
                    "Replayed spooled intents after unlock count=\(replayedCount, privacy: .private)"
                )
            }
        } catch {
            DiagnosticsManager.shared.logError(.timers, operation: "replayPendingIntentSpool", error: error)
        }
    }

    func startProtectedDataUnlockMonitor() {
        #if canImport(UIKit) && os(iOS)
        guard protectedDataUnlockTask == nil else { return }
        protectedDataUnlockTask = Task { @MainActor [weak self] in
            let notifications = NotificationCenter.default.notifications(
                named: UIApplication.protectedDataDidBecomeAvailableNotification
            )
            for await _ in notifications {
                guard let self, !Task.isCancelled else { break }
                await self.reloadAll()
            }
        }
        #endif
    }

    private static func isProtectedDataCurrentlyAccessible() -> Bool {
        #if canImport(UIKit) && os(iOS)
        return UIApplication.shared.isProtectedDataAvailable
        #else
        return true
        #endif
    }

    private static func makeOnDiskComponents(
        databaseURL: URL,
        clock: any Clock
    ) throws -> (
        repository: SQLiteEventStore,
        service: EventService,
        careService: CareTherapyService
    ) {
        let repository = try SQLiteEventStore(databaseURL: databaseURL)
        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: databaseURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let widgetStore = WidgetProjectionStore()
        let service = EventService(
            repository: repository,
            clock: clock,
            widgetProjectionStore: widgetStore,
            intentSpool: spool
        )
        let careService = CareTherapyService(
            repository: repository,
            eventRepository: repository,
            clock: clock
        )
        return (repository, service, careService)
    }

    private static func makeInMemoryFallbackStore(
        clock: any Clock,
        pendingDatabaseURL: URL?
    ) -> AppStore {
        let fallbackRepo: any EventRepository & CareRepository =
            (try? SQLiteEventStore(inMemory: true)) ?? InMemoryFallbackRepository()
        let service = EventService(repository: fallbackRepo, clock: clock)
        let careService = CareTherapyService(
            repository: fallbackRepo,
            eventRepository: fallbackRepo,
            clock: clock
        )
        let store = AppStore(
            service: service,
            careService: careService,
            repository: fallbackRepo,
            clock: clock
        )
        store.pendingPersistentDatabaseURL = pendingDatabaseURL
        return store
    }
}
