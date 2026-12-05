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
        ZajednoSyncCoordinator.shared.attach(adapter: adapter)
        #else
        _ = syncStore
        zajednoRuntime = ZajednoAppRuntime()
        #endif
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
        guard !isReloadingFromZajednoRemote else { return }
        isReloadingFromZajednoRemote = true
        defer { isReloadingFromZajednoRemote = false }

        try? await service.syncWidgetProjection()
        await reloadAll()
    }
}
