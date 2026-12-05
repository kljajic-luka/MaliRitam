import Foundation
import LittleRhythmCore

#if canImport(CloudKit)
import CloudKit

#if canImport(UIKit) && os(iOS)
import UIKit
#endif

final class ZajednoSyncEngineDelegateBridge: CKSyncEngineDelegate, @unchecked Sendable {
    weak var owner: ZajednoSyncEngineAdapter?

    init(owner: ZajednoSyncEngineAdapter) {
        self.owner = owner
    }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        guard let owner else { return }
        await owner.handleEngineEvent(
            ZajednoUncheckedBox(value: event),
            syncEngine: ZajednoUncheckedBox(value: syncEngine)
        )
    }

    func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        guard let owner else { return nil }
        let resultBox = await owner.buildNextRecordZoneChangeBatch(
            ZajednoUncheckedBox(value: context),
            syncEngine: ZajednoUncheckedBox(value: syncEngine)
        )
        return resultBox.value
    }
}

extension ZajednoSyncEngineAdapter {
    func resolvedContainer() -> CKContainer {
        if let container { return container }
        let created = CKContainer(identifier: containerIdentifier)
        container = created
        return created
    }

    func checkAccountUnavailableReason(on ckContainer: CKContainer) async -> ZajednoUnavailableReason? {
        do {
            let status = try await ckContainer.accountStatus()
            return ZajednoCloudKitCodec.unavailableReason(for: status)
        } catch {
            ZajednoSyncLog.error("accountStatus", error: error)
            return .temporarilyUnavailable
        }
    }

    func ensureOwnerZoneExists(config: ZajednoSyncConfig, container: CKContainer) async throws {
        let zone = CKRecordZone(zoneID: ZajednoCloudKitCodec.zoneID(for: config))
        _ = try await container.privateCloudDatabase.modifyRecordZones(saving: [zone], deleting: [])
    }

    func fetchOrSaveZoneShare(config: ZajednoSyncConfig, container: CKContainer) async throws -> CKShare {
        let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        let database = container.privateCloudDatabase
        if let existing = try? await database.record(for: shareID) as? CKShare {
            ZajednoCloudKitCodec.setSharedBabyId(config.sharedBabyId, on: existing)
            let saved = try await database.save(existing) as? CKShare ?? existing
            let archived = ZajednoCloudKitCodec.archiveShareSystemFields(saved)
            try? await syncStore.saveShareSystemFieldsData(archived, at: Date())
            return saved
        }
        let share = CKShare(recordZoneID: zoneID)
        share.publicPermission = .none
        ZajednoCloudKitCodec.setSharedBabyId(config.sharedBabyId, on: share)
        let saved = try await database.save(share) as? CKShare ?? share
        let archived = ZajednoCloudKitCodec.archiveShareSystemFields(saved)
        try? await syncStore.saveShareSystemFieldsData(archived, at: Date())
        return saved
    }

    func resolveAcceptedZoneID(
        acceptedShare: CKShare,
        metadata: CKShare.Metadata,
        container: CKContainer
    ) async throws -> CKRecordZone.ID {
        let acceptedZoneID = acceptedShare.recordID.zoneID
        if acceptedZoneID.ownerName != CKCurrentUserDefaultName {
            return acceptedZoneID
        }
        let metadataZoneID = metadata.share.recordID.zoneID
        if metadataZoneID.ownerName != CKCurrentUserDefaultName {
            return metadataZoneID
        }
        let sharedZones = try await container.sharedCloudDatabase.allRecordZones()
        if let matching = sharedZones.first(where: { $0.zoneID.zoneName == ZajednoCloudKitCodec.customZoneName }) {
            return matching.zoneID
        }
        if let first = sharedZones.first {
            return first.zoneID
        }
        return acceptedZoneID
    }

    func startSyncEngineIfNeeded(for config: ZajednoSyncConfig, container: CKContainer) async {
        if syncEngine != nil { return }
        let serialization = await loadSavedEngineSerialization()
        let database = config.role == .owner ? container.privateCloudDatabase : container.sharedCloudDatabase
        let bridge = ZajednoSyncEngineDelegateBridge(owner: self)
        let engineConfig = CKSyncEngine.Configuration(
            database: database,
            stateSerialization: serialization,
            delegate: bridge
        )
        let engine = CKSyncEngine(engineConfig)
        self.delegateBridge = bridge
        self.syncEngine = engine
        if config.role == .owner {
            let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
            engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: zoneID))])
        }
        await registerAppForRemoteNotifications()
        ZajednoSyncLog.info("engine_started")
    }

    func enqueuePendingRecordChangesIfAny(config: ZajednoSyncConfig) async {
        guard let syncEngine else { return }
        let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
        let pendingNames = (try? await syncStore.peekPendingRecordNames(limit: 40)) ?? []
        guard !pendingNames.isEmpty else { return }
        let changes: [CKSyncEngine.PendingRecordZoneChange] = pendingNames.map { name in
            .saveRecord(CKRecord.ID(recordName: name, zoneID: zoneID))
        }
        syncEngine.state.add(pendingRecordZoneChanges: changes)
    }

    func resetEngineStateInMemory() {
        syncEngine = nil
        delegateBridge = nil
        container = nil
        cachedServerRecords.removeAll()
        inFlightOpsByRecordName.removeAll()
        pendingRemoteDataRefresh = false
        didApplyRemoteDataInCurrentFetch = false
        activeZoneParticipantCount = nil
        activeUnavailableReason = nil
    }

    func broadcastCurrentState() async {
        let state = await currentState()
        stateHub.yield(state)
    }

    func emitUnavailable(_ reason: ZajednoUnavailableReason) async {
        activeUnavailableReason = reason
        stateHub.yield(.unavailable(reason))
    }

    func handleRemoteShareEnded() async {
        let activeEngine = syncEngine
        resetEngineStateInMemory()
        await activeEngine?.cancelOperations()
        try? await syncStore.stopSharing(now: Date())
        stateHub.yield(.off)
        await onRemoteDataApplied()
    }

    func resolveAcceptedShareAndBabyId(
        acceptedShare: CKShare,
        metadata: CKShare.Metadata,
        zoneID: CKRecordZone.ID,
        container: CKContainer
    ) async throws -> (share: CKShare, sharedBabyId: UUID) {
        if let id = ZajednoCloudKitCodec.readSharedBabyId(from: acceptedShare) {
            return (acceptedShare, id)
        }
        if let id = ZajednoCloudKitCodec.readSharedBabyId(from: metadata.share) {
            return (acceptedShare, id)
        }
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)
        if let fetchedShare = try? await container.sharedCloudDatabase.record(for: shareID) as? CKShare,
            let id = ZajednoCloudKitCodec.readSharedBabyId(from: fetchedShare)
        {
            return (fetchedShare, id)
        }
        ZajednoSyncLog.notice("missing_shared_baby_id", reason: "share_metadata")
        throw ZajednoSyncAdapterError.missingShareMetadata
    }

    func resolveServerRecordConflict(
        record: CKRecord,
        error: CKError,
        opIds: [UUID],
        engine: CKSyncEngine,
        now: Date
    ) async {
        let name = record.recordID.recordName
        guard let serverRecord = error.serverRecord else {
            try? await syncStore.failBatch(opIds: opIds, at: now)
            return
        }
        cachedServerRecords[name] = serverRecord
        guard let decoded = ZajednoCloudKitCodec.decodeRecord(serverRecord),
            let outcome = try? await syncStore.applyRemoteRecords([decoded], now: now)
        else {
            try? await syncStore.failBatch(opIds: opIds, at: now)
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(record.recordID)])
            return
        }
        for change in outcome.changes {
            remoteChangeHub.yield(change)
        }
        if outcome.didMutateLocalData {
            pendingRemoteDataRefresh = true
            try? await syncStore.acknowledgeBatch(opIds: opIds, at: now)
            if !outcome.reuploadRecords.isEmpty, let config = try? await syncStore.loadConfig() {
                let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
                let ids = outcome.reuploadRecords.map {
                    CKSyncEngine.PendingRecordZoneChange.saveRecord(
                        CKRecord.ID(recordName: $0.recordName, zoneID: zoneID))
                }
                engine.state.add(pendingRecordZoneChanges: ids)
            }
        } else {
            try? await syncStore.failBatch(opIds: opIds, at: now)
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(record.recordID)])
        }
    }

    func handleMissingZoneFailure(
        record: CKRecord,
        opIds: [UUID],
        engine: CKSyncEngine,
        now: Date
    ) async {
        let config = try? await syncStore.loadConfig()
        if config?.role == .participant {
            await handleRemoteShareEnded()
        } else if let config {
            let zone = CKRecordZone(zoneID: ZajednoCloudKitCodec.zoneID(for: config))
            engine.state.add(pendingDatabaseChanges: [.saveZone(zone)])
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(record.recordID)])
            try? await syncStore.requeueBatch(opIds: opIds, at: now)
        }
    }

    static func acceptedParticipantCount(in share: CKShare) -> Int {
        share.participants.filter { $0.acceptanceStatus == .accepted }.count
    }

    static func isTransientCloudKitError(_ code: CKError.Code) -> Bool {
        switch code {
        case .networkFailure, .networkUnavailable, .requestRateLimited,
            .serviceUnavailable, .zoneBusy, .notAuthenticated,
            .accountTemporarilyUnavailable:
            return true
        default:
            return false
        }
    }

    private func loadSavedEngineSerialization() async -> CKSyncEngine.State.Serialization? {
        guard let data = try? await syncStore.loadEngineStateData() else {
            return nil
        }
        return try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: data)
    }

    private func registerAppForRemoteNotifications() async {
        #if canImport(UIKit) && os(iOS)
        await MainActor.run {
            UIApplication.shared.registerForRemoteNotifications()
        }
        #endif
    }
}
#endif
