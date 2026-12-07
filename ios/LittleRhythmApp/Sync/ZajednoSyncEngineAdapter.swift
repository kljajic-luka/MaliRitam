import Foundation
import LittleRhythmCore

#if canImport(UIKit) && os(iOS)
import UIKit
#endif

/// Thread-safe multi-subscriber AsyncStream broadcaster for nonisolated protocol properties.
final class ZajednoStreamHub<Element: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var continuations: [UUID: AsyncStream<Element>.Continuation] = [:]

    func stream(initialValue: Element? = nil) -> AsyncStream<Element> {
        let id = UUID()
        return AsyncStream { continuation in
            self.lock.withLock {
                self.continuations[id] = continuation
            }
            if let initialValue {
                continuation.yield(initialValue)
            }
            continuation.onTermination = { [weak self] _ in
                self?.remove(id: id)
            }
        }
    }

    func yield(_ value: Element) {
        let active = lock.withLock { Array(continuations.values) }
        for continuation in active {
            continuation.yield(value)
        }
    }

    private func remove(id: UUID) {
        lock.withLock {
            _ = continuations.removeValue(forKey: id)
        }
    }
}

#if canImport(CloudKit)
import CloudKit

public enum ZajednoSyncAdapterError: Error, Sendable {
    case iCloudUnavailable(ZajednoUnavailableReason)
    case missingShareMetadata
}

/// Strictly dormant CloudKit adapter managing `CKSyncEngine`, custom zone, and zone-wide `CKShare`.
/// Never instantiates `CKContainer` or `CKSyncEngine` until enabled or previously enabled on disk.
public actor ZajednoSyncEngineAdapter: ZajednoSyncing, ZajednoShareSyncing {
    let syncStore: ZajednoSyncStore
    let containerIdentifier: String
    let onRemoteDataApplied: @Sendable () async -> Void

    let stateHub = ZajednoStreamHub<ZajednoState>()
    let remoteChangeHub = ZajednoStreamHub<ZajednoRemoteChange>()

    var container: CKContainer?
    var syncEngine: CKSyncEngine?
    var delegateBridge: ZajednoSyncEngineDelegateBridge?
    var cachedServerRecords: [String: CKRecord] = [:]
    var inFlightOpsByRecordName: [String: [UUID]] = [:]
    var pendingRemoteDataRefresh = false
    var didApplyRemoteDataInCurrentFetch = false
    var activeZoneParticipantCount: Int?
    var activeUnavailableReason: ZajednoUnavailableReason?

    public init(
        syncStore: ZajednoSyncStore,
        containerIdentifier: String? = nil,
        onRemoteDataApplied: @escaping @Sendable () async -> Void
    ) {
        self.syncStore = syncStore
        self.containerIdentifier = containerIdentifier ?? ZajednoCloudKitCodec.resolveContainerIdentifier()
        self.onRemoteDataApplied = onRemoteDataApplied
    }

    public func currentState() async -> ZajednoState {
        if let activeUnavailableReason {
            return .unavailable(activeUnavailableReason)
        }
        do {
            return try await syncStore.currentStateSnapshot(
                cloudKitParticipantCount: activeZoneParticipantCount
            )
        } catch {
            ZajednoSyncLog.error("currentState", error: error)
            return .off
        }
    }

    nonisolated public func stateUpdates() -> AsyncStream<ZajednoState> {
        stateHub.stream()
    }

    nonisolated public func remoteChanges() -> AsyncStream<ZajednoRemoteChange> {
        remoteChangeHub.stream()
    }

    public func resumeIfPreviouslyEnabled() async {
        do {
            guard try await syncStore.isEnabled(), let config = try await syncStore.loadConfig() else {
                return
            }
            let ckContainer = resolvedContainer()
            if let reason = await checkAccountUnavailableReason(on: ckContainer) {
                await emitUnavailable(reason)
                return
            }
            activeUnavailableReason = nil
            try await syncStore.requeueInFlight(at: Date())
            await startSyncEngineIfNeeded(for: config, container: ckContainer)
            await enqueuePendingRecordChangesIfAny(config: config)
            await broadcastCurrentState()
        } catch {
            ZajednoSyncLog.error("resume", error: error)
        }
    }

    public func enable() async throws {
        let ckContainer = resolvedContainer()
        if let reason = await checkAccountUnavailableReason(on: ckContainer) {
            await emitUnavailable(reason)
            throw ZajednoSyncAdapterError.iCloudUnavailable(reason)
        }
        activeUnavailableReason = nil

        let config = try await syncStore.enableAsOwner(
            zoneName: ZajednoCloudKitCodec.customZoneName,
            ownerName: CKCurrentUserDefaultName,
            now: Date()
        )
        try await ensureOwnerZoneExists(config: config, container: ckContainer)
        await startSyncEngineIfNeeded(for: config, container: ckContainer)
        await enqueuePendingRecordChangesIfAny(config: config)
        await broadcastCurrentState()
    }

    public func setDisplayName(_ name: String) async throws {
        try await syncStore.setLocalDisplayName(name, at: Date())
        await notifyLocalMutation()
        await broadcastCurrentState()
    }

    public func sendHug() async throws {
        _ = try await syncStore.createAndEnqueueHug(at: Date())
        await notifyLocalMutation()
    }

    public func unseenHugs() async -> [ZajednoHug] {
        (try? await syncStore.unseenHugs()) ?? []
    }

    public func markHugsSeen(through: Date) async throws {
        try await syncStore.markHugsSeen(through: through, at: Date())
    }

    public func stopSharing() async throws {
        let config = try? await syncStore.loadConfig()
        let activeContainer = container
        let activeEngine = syncEngine
        resetEngineStateInMemory()
        try await syncStore.stopSharing(now: Date())
        stateHub.yield(.off)
        await activeEngine?.cancelOperations()

        if let config, let activeContainer {
            let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
            let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
            let database =
                config.role == .owner ? activeContainer.privateCloudDatabase : activeContainer.sharedCloudDatabase
            _ = try? await database.deleteRecord(withID: shareID)
        }
    }

    public func stopEngineForLocalErase() async {
        let activeEngine = syncEngine
        resetEngineStateInMemory()
        await activeEngine?.cancelOperations()
        stateHub.yield(.off)
    }

    public func prepareShareForUI() async throws -> ZajednoPreparedShare {
        if !(try await syncStore.isEnabled()) {
            try await enable()
        }
        guard let config = try await syncStore.loadConfig() else {
            throw ZajednoSyncAdapterError.missingShareMetadata
        }
        let ckContainer = resolvedContainer()
        if let reason = await checkAccountUnavailableReason(on: ckContainer) {
            await emitUnavailable(reason)
            throw ZajednoSyncAdapterError.iCloudUnavailable(reason)
        }
        activeUnavailableReason = nil
        if config.role == .owner {
            try await ensureOwnerZoneExists(config: config, container: ckContainer)
        }
        await startSyncEngineIfNeeded(for: config, container: ckContainer)
        await enqueuePendingRecordChangesIfAny(config: config)
        let share = try await fetchOrSaveZoneShare(config: config, container: ckContainer)
        activeZoneParticipantCount = Self.acceptedParticipantCount(in: share)
        await broadcastCurrentState()
        return ZajednoPreparedShare(share: share, container: ckContainer)
    }

    public func recheckAvailability() async {
        let ckContainer = resolvedContainer()
        if let reason = await checkAccountUnavailableReason(on: ckContainer) {
            await emitUnavailable(reason)
            return
        }
        activeUnavailableReason = nil
        if (try? await syncStore.isEnabled()) == true {
            await resumeIfPreviouslyEnabled()
        } else {
            await broadcastCurrentState()
        }
    }

    func handleUIShareSaved(_ shareBox: ZajednoUncheckedBox<CKShare>) async {
        guard (try? await syncStore.isEnabled()) == true else {
            return
        }
        let share = shareBox.value
        activeZoneParticipantCount = Self.acceptedParticipantCount(in: share)
        let archived = ZajednoCloudKitCodec.archiveShareSystemFields(share)
        try? await syncStore.saveShareSystemFieldsData(archived, at: Date())
        await broadcastCurrentState()
    }

    func acceptCloudKitShare(_ metadataBox: ZajednoUncheckedBox<CKShare.Metadata>) async throws {
        let ckContainer = resolvedContainer()
        if let reason = await checkAccountUnavailableReason(on: ckContainer) {
            await emitUnavailable(reason)
            throw ZajednoSyncAdapterError.iCloudUnavailable(reason)
        }
        activeUnavailableReason = nil
        let metadata = metadataBox.value
        let acceptedShare = try await ckContainer.accept(metadata)
        let zoneID = try await resolveAcceptedZoneID(
            acceptedShare: acceptedShare,
            metadata: metadata,
            container: ckContainer
        )
        let resolved = try await resolveAcceptedShareAndBabyId(
            acceptedShare: acceptedShare,
            metadata: metadata,
            zoneID: zoneID,
            container: ckContainer
        )
        let config = try await syncStore.acceptShare(
            zoneName: zoneID.zoneName,
            ownerName: zoneID.ownerName,
            sharedBabyId: resolved.sharedBabyId,
            now: Date()
        )
        let archived = ZajednoCloudKitCodec.archiveShareSystemFields(resolved.share)
        try? await syncStore.saveShareSystemFieldsData(archived, at: Date())
        activeZoneParticipantCount = Self.acceptedParticipantCount(in: resolved.share)
        await startSyncEngineIfNeeded(for: config, container: ckContainer)
        _ = try? await syncEngine?.fetchChanges(CKSyncEngine.FetchChangesOptions())
        await enqueuePendingRecordChangesIfAny(config: config)
        await onRemoteDataApplied()
        await broadcastCurrentState()
    }

    public func notifyLocalMutation() async {
        guard syncEngine != nil,
            let config = try? await syncStore.loadConfig()
        else {
            return
        }
        await enqueuePendingRecordChangesIfAny(config: config)
    }

    func handleRemotePushFetch() async -> Bool {
        if syncEngine == nil {
            await resumeIfPreviouslyEnabled()
        }
        guard let syncEngine else { return false }
        didApplyRemoteDataInCurrentFetch = false
        do {
            try await syncEngine.fetchChanges(CKSyncEngine.FetchChangesOptions())
            let didApply = didApplyRemoteDataInCurrentFetch
            didApplyRemoteDataInCurrentFetch = false
            return didApply
        } catch {
            ZajednoSyncLog.error("pushFetch", error: error)
            return false
        }
    }
}
#endif
