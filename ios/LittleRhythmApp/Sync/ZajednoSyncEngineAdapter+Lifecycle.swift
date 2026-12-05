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
        activeZoneParticipantCount = nil
    }

    func broadcastCurrentState() async {
        let state = await currentState()
        stateHub.yield(state)
    }

    func emitUnavailable(_ reason: ZajednoUnavailableReason) async {
        guard (try? await syncStore.isEnabled()) == true else { return }
        stateHub.yield(.unavailable(reason))
    }

    func handleRemoteShareEnded() async {
        resetEngineStateInMemory()
        try? await syncStore.stopSharing(now: Date())
        stateHub.yield(.off)
        await onRemoteDataApplied()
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
