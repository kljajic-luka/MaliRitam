import Foundation
import LittleRhythmCore
import Observation

/// Inert `ZajednoSyncing` implementation used when persistent storage is deferred or unavailable.
public struct DormantZajednoSyncing: ZajednoSyncing {
    public init() {}

    public func currentState() async -> ZajednoState { .off }

    public func stateUpdates() -> AsyncStream<ZajednoState> {
        AsyncStream { continuation in
            continuation.yield(.off)
            continuation.finish()
        }
    }

    public func remoteChanges() -> AsyncStream<ZajednoRemoteChange> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }

    public func enable() async throws {}
    public func setDisplayName(_ name: String) async throws {}
    public func sendHug() async throws {}
    public func unseenHugs() async -> [ZajednoHug] { [] }
    public func markHugsSeen(through: Date) async throws {}
    public func stopSharing() async throws {}
}

@MainActor
final class ZajednoAppRuntime: ZajednoShareProviding {
    #if canImport(CloudKit)
    let adapter: ZajednoSyncEngineAdapter

    init(adapter: ZajednoSyncEngineAdapter) {
        self.adapter = adapter
    }

    var syncService: any ZajednoSyncing { adapter }

    func prepareShare() async throws -> ZajednoPreparedShare {
        try await adapter.prepareShareForUI()
    }

    func recheckAvailability() async {
        await adapter.recheckAvailability()
    }

    func unavailableReason(from error: any Error) -> ZajednoUnavailableReason? {
        if case ZajednoSyncAdapterError.iCloudUnavailable(let reason) = error {
            return reason
        }
        return nil
    }

    func resumeIfPreviouslyEnabled() async {
        await adapter.resumeIfPreviouslyEnabled()
    }

    func notifyLocalMutation() async {
        await adapter.notifyLocalMutation()
    }

    func stopEngineForLocalErase() async {
        await adapter.stopEngineForLocalErase()
    }
    #else
    private let dormant = DormantZajednoSyncing()

    var syncService: any ZajednoSyncing { dormant }

    func recheckAvailability() async {}
    func unavailableReason(from error: any Error) -> ZajednoUnavailableReason? { nil }
    func resumeIfPreviouslyEnabled() async {}
    func notifyLocalMutation() async {}
    func stopEngineForLocalErase() async {}
    #endif
}

@MainActor
extension AppStore {
    public var zajednoSync: any ZajednoSyncing {
        zajednoRuntime?.syncService ?? DormantZajednoSyncing()
    }

    public var zajednoShareProvider: (any ZajednoShareProviding)? {
        zajednoRuntime
    }

    func makeZajednoCloudShareSession(
        using provider: any ZajednoShareProviding
    ) async throws -> ZajednoCloudShareSession? {
        #if canImport(CloudKit)
        let prepared = try await provider.prepareShare()
        let adapter = (provider as? ZajednoAppRuntime)?.adapter
        return ZajednoCloudShareSession(prepared: prepared, adapter: adapter)
        #else
        _ = provider
        return nil
        #endif
    }

    func attachZajednoRuntimeIfNeeded() {
        guard zajednoRuntime == nil,
            let sqliteStore = repository as? SQLiteEventStore
        else {
            return
        }
        let syncStore = ZajednoSyncStore(store: sqliteStore)
        #if canImport(CloudKit)
        let adapter = ZajednoSyncEngineAdapter(
            syncStore: syncStore,
            onRemoteDataApplied: { [weak self] in
                await self?.reloadAllFromZajednoRemote()
            }
        )
        let runtime = ZajednoAppRuntime(adapter: adapter)
        zajednoRuntime = runtime
        ZajednoSyncCoordinator.shared.attach(adapter: adapter) { [weak self] error in
            guard let self else { return }
            let message = self.l10n.zajednoErrorMessage(for: ZajednoSyncErrorClassifier.classify(error))
            self.zajedno.errorMessage = message
            self.lastErrorMessage = message
        }
        #else
        _ = syncStore
        zajednoRuntime = ZajednoAppRuntime()
        #endif
        if zajedno.hasStartedObservation {
            Task { @MainActor [weak self] in
                await self?.restartZajednoObservationIfStarted()
            }
        }
    }

    func resumeZajednoIfPreviouslyEnabled() async {
        await zajednoRuntime?.resumeIfPreviouslyEnabled()
    }

    func notifyZajednoLocalMutationIfActive() {
        guard !isReloadingFromZajednoRemote, let runtime = zajednoRuntime else {
            return
        }
        Task {
            await runtime.notifyLocalMutation()
        }
    }

    func stopZajednoBeforeErase() async {
        await zajednoRuntime?.stopEngineForLocalErase()
    }

    func reloadAllFromZajednoRemote() async {
        guard !isReloadingFromZajednoRemote else {
            zajedno.pendingRemoteReload = true
            return
        }
        isReloadingFromZajednoRemote = true
        defer {
            isReloadingFromZajednoRemote = false
            zajedno.pendingRemoteReload = false
        }

        repeat {
            zajedno.pendingRemoteReload = false
            try? await service.syncWidgetProjection()
            await reloadAll()
        } while zajedno.pendingRemoteReload
    }
}
