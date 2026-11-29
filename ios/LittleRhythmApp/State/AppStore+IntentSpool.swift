import Foundation
import LittleRhythmCore

#if canImport(UIKit)
import UIKit
#endif

extension AppStore {
    static func buildPersistentOrDeferredStore() -> AppStore {
        let clock = resolveLaunchClock()
        let resolvedDBURL = try? DatabaseLocator.defaultDatabaseURL()

        if let dbURL = resolvedDBURL, isProtectedDataCurrentlyAccessible() {
            do {
                let components = try makeOnDiskComponents(databaseURL: dbURL, clock: clock)
                let store = AppStore(
                    service: components.service,
                    careService: components.careService,
                    repository: components.repository,
                    uxFrictionStore: components.uxFrictionStore,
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
            uxFrictionStore = components.uxFrictionStore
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
        let notificationName = UIApplication.protectedDataDidBecomeAvailableNotification
        protectedDataUnlockTask = Task.detached { [weak self] in
            let notifications = NotificationCenter.default.notifications(named: notificationName)
            for await _ in notifications {
                guard !Task.isCancelled else { break }
                guard let self else { break }
                await self.reloadAll()
            }
        }
        #endif
    }

    private static func resolveLaunchClock() -> any Clock {
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        let args = ProcessInfo.processInfo.arguments
        let isoString: String? = {
            guard let idx = args.firstIndex(of: "-UITestClockISO"), idx + 1 < args.count else {
                return nil
            }
            return args[idx + 1]
        }()
        let tzIdentifier: String? = {
            guard let idx = args.firstIndex(of: "-UITestTimeZone"), idx + 1 < args.count else {
                return nil
            }
            return args[idx + 1]
        }()

        let parsedDate: Date? = isoString.flatMap { raw in
            let withFractional = ISO8601DateFormatter()
            withFractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let parsed = withFractional.date(from: raw) { return parsed }
            let basic = ISO8601DateFormatter()
            basic.formatOptions = [.withInternetDateTime]
            return basic.date(from: raw)
        }
        let parsedTimeZone = tzIdentifier.flatMap(TimeZone.init(identifier:))

        if parsedDate != nil || parsedTimeZone != nil {
            return FixedClock(
                now: parsedDate ?? Date(),
                timeZone: parsedTimeZone ?? TimeZone.current
            )
        }
        #endif
        return SystemClock()
    }

    private static func isProtectedDataCurrentlyAccessible() -> Bool {
        #if canImport(UIKit) && os(iOS)
        return UIApplication.shared.isProtectedDataAvailable
        #else
        return true
        #endif
    }

    private struct OnDiskComponents {
        let repository: SQLiteEventStore
        let service: EventService
        let careService: CareTherapyService
        let uxFrictionStore: UXFrictionStore
    }

    private static func makeOnDiskComponents(
        databaseURL: URL,
        clock: any Clock
    ) throws -> OnDiskComponents {
        let repository = try SQLiteEventStore(databaseURL: databaseURL)
        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: databaseURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let frictionURL = DatabaseLocator.uxFrictionStoreURL(forDatabaseURL: databaseURL)
        let uxFrictionStore = UXFrictionStore.shared(for: frictionURL)
        let widgetStore = WidgetProjectionStore()
        let service = EventService(
            repository: repository,
            clock: clock,
            widgetProjectionStore: widgetStore,
            intentSpool: spool,
            uxFrictionStore: uxFrictionStore
        )
        let careService = CareTherapyService(
            repository: repository,
            eventRepository: repository,
            clock: clock
        )
        return OnDiskComponents(
            repository: repository,
            service: service,
            careService: careService,
            uxFrictionStore: uxFrictionStore
        )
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
