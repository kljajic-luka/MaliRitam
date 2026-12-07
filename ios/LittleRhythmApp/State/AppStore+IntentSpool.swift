import Foundation
import LittleRhythmCore

#if canImport(UIKit)
import UIKit
#endif

extension AppStore {
    #if DEBUG
    static var isRunningInXCTestHost: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            && NSClassFromString("XCTestCase") != nil
    }
    #endif

    static func defaultProtectedDataAvailable() -> Bool {
        #if canImport(UIKit) && os(iOS)
        return UIApplication.shared.isProtectedDataAvailable
        #else
        return true
        #endif
    }

    static func buildPersistentOrDeferredStore() -> AppStore {
        #if DEBUG
        if isRunningInXCTestHost {
            return makeDisconnectedStore(
                clock: SystemClock(),
                pendingDatabaseURL: nil,
                connectionState: .unavailable,
                observeUnlockNotifications: false
            )
        }
        #endif
        let clock = resolveLaunchClock()
        guard let dbURL = try? DatabaseLocator.defaultDatabaseURL() else {
            return makeDisconnectedStore(clock: clock, pendingDatabaseURL: nil, connectionState: .unavailable)
        }
        guard isProtectedDataCurrentlyAccessible() else {
            return makeDisconnectedStore(clock: clock, pendingDatabaseURL: dbURL, connectionState: .deferredUnlock)
        }

        do {
            let components = try makeOnDiskComponents(databaseURL: dbURL, clock: clock)
            let store = AppStore(
                service: components.service,
                careService: components.careService,
                repository: components.repository,
                clock: clock,
                storageConnectionState: .persistent
            )
            store.attachZajednoRuntimeIfNeeded()
            store.startProtectedDataUnlockMonitor()
            return store
        } catch {
            let nextState = StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: isProtectedDataCurrentlyAccessible(),
                openError: error
            )
            if nextState.isUnavailable {
                DiagnosticsManager.shared.logError(.storage, operation: "makePersistentStore", error: error)
            }
            let disconnected = makeDisconnectedStore(
                clock: clock,
                pendingDatabaseURL: dbURL,
                connectionState: nextState
            )
            if nextState.isUnavailable {
                disconnected.lastErrorMessage = disconnected.l10n.errorMessage(for: error)
            }
            return disconnected
        }
    }

    func isProtectedDatabaseAvailableOnCurrentPlatform() -> Bool {
        protectedDataAvailableProvider()
    }

    @discardableResult
    public func retryPersistentStorageConnection() async -> Bool {
        guard storageConnectionState != .persistent else {
            return true
        }
        let reconnected = await reconnectPersistentStoreIfNeeded(allowWhenUnavailable: true)
        if reconnected {
            await reloadAll()
        }
        return reconnected
    }

    @discardableResult
    func reconnectPersistentStoreIfNeeded(allowWhenUnavailable: Bool = false) async -> Bool {
        guard storageConnectionState != .persistent,
            !storageConnectionState.isUnavailable || allowWhenUnavailable,
            protectedDataAvailableProvider()
        else { return false }

        let targetURL: URL
        if let pending = pendingPersistentDatabaseURL {
            targetURL = pending
        } else if let resolved = try? persistentDatabaseURLProvider() {
            pendingPersistentDatabaseURL = resolved
            targetURL = resolved
        } else {
            updateStorageConnectionState(.unavailable)
            return false
        }

        do {
            let components = try Self.makeOnDiskComponents(
                databaseURL: targetURL, clock: clock,
                widgetProjectionStore: widgetProjectionStore,
                isIsolatedTestStore: isIsolatedTestStore
            )
            service = components.service
            careService = components.careService
            repository = components.repository
            pendingPersistentDatabaseURL = nil
            updateStorageConnectionState(.persistent)
            attachZajednoRuntimeIfNeeded()
            await resumeZajednoIfPreviouslyEnabled()
            lastErrorMessage = nil
            DiagnosticsManager.shared.storage.info("Reconnected persistent SQLite store")
            return true
        } catch {
            let nextState = StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: protectedDataAvailableProvider(),
                openError: error
            )
            if nextState.isUnavailable || allowWhenUnavailable {
                DiagnosticsManager.shared.logError(.storage, operation: "reconnectPersistentStore", error: error)
                lastErrorMessage = l10n.errorMessage(for: error)
            }
            if nextState.isUnavailable {
                updateStorageConnectionState(.unavailable)
            }
            return false
        }
    }

    func replayPendingIntentSpoolIfAvailable() async {
        guard canPersistUserWrites,
            pendingPersistentDatabaseURL == nil,
            protectedDataAvailableProvider()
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
                if await self.isStorageUnavailable {
                    _ = await self.retryPersistentStorageConnection()
                } else {
                    await self.reloadAll()
                }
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
        defaultProtectedDataAvailable()
    }

    private struct OnDiskComponents {
        let repository: SQLiteEventStore
        let service: EventService
        let careService: CareTherapyService
    }

    private static func makeOnDiskComponents(
        databaseURL: URL,
        clock: any Clock,
        widgetProjectionStore: WidgetProjectionStore = WidgetProjectionStore(),
        isIsolatedTestStore: Bool = false
    ) throws -> OnDiskComponents {
        let exclude = isIsolatedTestStore || DeviceBackupFileRole.primaryDatabase.isExcludedFromBackup
        let repository = try SQLiteEventStore(
            databaseURL: databaseURL,
            applyFileProtection: !isIsolatedTestStore,
            excludeFromBackup: exclude
        )
        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: databaseURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let service = EventService(
            repository: repository,
            clock: clock,
            widgetProjectionStore: widgetProjectionStore,
            intentSpool: spool
        )
        let careService = CareTherapyService(
            repository: repository,
            eventRepository: repository,
            clock: clock
        )
        return OnDiskComponents(repository: repository, service: service, careService: careService)
    }

    private static func makeDisconnectedStore(
        clock: any Clock,
        pendingDatabaseURL: URL?,
        connectionState: StorageConnectionState,
        observeUnlockNotifications: Bool = true
    ) -> AppStore {
        let placeholderRepo: any EventRepository & CareRepository = InMemoryFallbackRepository()
        let service = EventService(repository: placeholderRepo, clock: clock)
        let careService = CareTherapyService(
            repository: placeholderRepo,
            eventRepository: placeholderRepo,
            clock: clock
        )
        let store = AppStore(
            service: service,
            careService: careService,
            repository: nil,
            clock: clock,
            storageConnectionState: connectionState,
            pendingPersistentDatabaseURL: pendingDatabaseURL
        )
        if observeUnlockNotifications {
            store.startProtectedDataUnlockMonitor()
        }
        return store
    }
}
