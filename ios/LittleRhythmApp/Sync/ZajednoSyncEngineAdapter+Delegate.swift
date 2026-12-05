import Foundation
import LittleRhythmCore

#if canImport(CloudKit)
import CloudKit

extension ZajednoSyncEngineAdapter {
    func handleEngineEvent(
        _ eventBox: ZajednoUncheckedBox<CKSyncEngine.Event>,
        syncEngine engineBox: ZajednoUncheckedBox<CKSyncEngine>
    ) async {
        let engine = engineBox.value
        switch eventBox.value {
        case .stateUpdate(let stateEvent):
            await persistEngineSerialization(stateEvent.stateSerialization)
        case .accountChange(let accountEvent):
            await handleAccountChange(accountEvent.changeType)
        case .fetchedDatabaseChanges(let dbChanges):
            await handleFetchedDatabaseChanges(dbChanges)
        case .fetchedRecordZoneChanges(let zoneChanges):
            await handleFetchedRecordZoneChanges(zoneChanges, engine: engine)
        case .didFetchChanges:
            await finishFetchCycleIfNeeded()
        case .sentRecordZoneChanges(let sentChanges):
            await handleSentRecordZoneChanges(sentChanges, engine: engine)
        case .didSendChanges:
            await finishSendCycle()
        default:
            break
        }
    }

    private func finishFetchCycleIfNeeded() async {
        guard pendingRemoteDataRefresh else { return }
        pendingRemoteDataRefresh = false
        await onRemoteDataApplied()
        await broadcastCurrentState()
    }

    private func finishSendCycle() async {
        if let config = try? await syncStore.loadConfig() {
            await enqueuePendingRecordChangesIfAny(config: config)
        }
        await broadcastCurrentState()
    }

    func buildNextRecordZoneChangeBatch(
        _ contextBox: ZajednoUncheckedBox<CKSyncEngine.SendChangesContext>,
        syncEngine engineBox: ZajednoUncheckedBox<CKSyncEngine>
    ) async -> ZajednoUncheckedBox<CKSyncEngine.RecordZoneChangeBatch?> {
        guard (try? await syncStore.isEnabled()) == true,
            let config = try? await syncStore.loadConfig()
        else {
            return ZajednoUncheckedBox(value: nil)
        }
        let engine = engineBox.value
        let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
        let scope = contextBox.value.options.scope
        let candidateNames = (try? await syncStore.peekPendingRecordNames(limit: 40)) ?? []
        let scopedNames = Set(
            candidateNames.filter { name in
                scope.contains(.saveRecord(CKRecord.ID(recordName: name, zoneID: zoneID)))
            }
        )
        guard !scopedNames.isEmpty else {
            clearScopedPendingChanges(in: engine, scope: scope)
            return ZajednoUncheckedBox(value: nil)
        }

        let batches =
            (try? await syncStore.preparePendingWireBatches(
                limit: 40,
                allowedRecordNames: scopedNames,
                now: Date()
            )) ?? []
        guard !batches.isEmpty else {
            clearScopedPendingChanges(in: engine, scope: scope)
            return ZajednoUncheckedBox(value: nil)
        }

        let ckRecords = await encodeCKRecords(from: batches, zoneID: zoneID)
        guard !ckRecords.isEmpty else {
            return ZajednoUncheckedBox(value: nil)
        }
        let batchResult = CKSyncEngine.RecordZoneChangeBatch(
            recordsToSave: ckRecords,
            recordIDsToDelete: [],
            atomicByZone: false
        )
        return ZajednoUncheckedBox(value: batchResult)
    }

    private func clearScopedPendingChanges(
        in engine: CKSyncEngine,
        scope: CKSyncEngine.SendChangesOptions.Scope
    ) {
        let scopedPending = engine.state.pendingRecordZoneChanges.filter { scope.contains($0) }
        if !scopedPending.isEmpty {
            engine.state.remove(pendingRecordZoneChanges: scopedPending)
        }
    }

    private func encodeCKRecords(
        from batches: [ZajednoPreparedOutboxBatch],
        zoneID: CKRecordZone.ID
    ) async -> [CKRecord] {
        var ckRecords: [CKRecord] = []
        for batch in batches {
            do {
                let existing = cachedServerRecords[batch.record.recordName]
                let ckRecord = try ZajednoCloudKitCodec.encodeRecord(
                    batch.record,
                    zoneID: zoneID,
                    existingRecord: existing
                )
                inFlightOpsByRecordName[batch.record.recordName, default: []].append(contentsOf: batch.opIds)
                ckRecords.append(ckRecord)
            } catch {
                ZajednoSyncLog.error("encodeBatch", error: error)
                try? await syncStore.failBatch(opIds: batch.opIds, at: Date())
            }
        }
        return ckRecords
    }

    private func persistEngineSerialization(_ serialization: CKSyncEngine.State.Serialization) async {
        guard (try? await syncStore.isEnabled()) == true,
            let data = try? JSONEncoder().encode(serialization)
        else {
            return
        }
        try? await syncStore.saveEngineStateData(data, at: Date())
    }

    private func handleAccountChange(_ changeType: CKSyncEngine.Event.AccountChange.ChangeType) async {
        switch changeType {
        case .signOut:
            await emitUnavailable(.noICloudAccount)
        case .switchAccounts:
            await emitUnavailable(.temporarilyUnavailable)
        case .signIn:
            if let ckContainer = container {
                if let reason = await checkAccountUnavailableReason(on: ckContainer) {
                    await emitUnavailable(reason)
                } else {
                    await broadcastCurrentState()
                }
            }
        @unknown default:
            break
        }
    }

    private func handleFetchedDatabaseChanges(_ dbChanges: CKSyncEngine.Event.FetchedDatabaseChanges) async {
        guard syncEngine != nil,
            (try? await syncStore.isEnabled()) == true,
            let config = try? await syncStore.loadConfig()
        else {
            return
        }
        let activeZoneID = ZajednoCloudKitCodec.zoneID(for: config)
        if dbChanges.deletions.contains(where: { $0.zoneID == activeZoneID }) {
            ZajednoSyncLog.notice("remote_zone_deleted", reason: "database_change")
            await handleRemoteShareEnded()
        }
    }

    private func handleFetchedRecordZoneChanges(
        _ zoneChanges: CKSyncEngine.Event.FetchedRecordZoneChanges,
        engine: CKSyncEngine
    ) async {
        guard syncEngine != nil, (try? await syncStore.isEnabled()) == true else {
            return
        }
        let config = try? await syncStore.loadConfig()
        if config?.role == .participant,
            zoneChanges.deletions.contains(where: { $0.recordID.recordName == CKRecordNameZoneWideShare })
        {
            ZajednoSyncLog.notice("remote_share_revoked", reason: "share_deleted")
            await handleRemoteShareEnded()
            return
        }

        // Deletions of user records are never hard-deleted locally; deletes sync exclusively as tombstones.
        var wireRecords: [ZajednoWireRecord] = []
        for modification in zoneChanges.modifications {
            let record = modification.record
            if let share = record as? CKShare {
                activeZoneParticipantCount = share.participants.count
                let archived = ZajednoCloudKitCodec.archiveShareSystemFields(share)
                try? await syncStore.saveShareSystemFieldsData(archived, at: Date())
                pendingRemoteDataRefresh = true
                continue
            }
            cachedServerRecords[record.recordID.recordName] = record
            if let decoded = ZajednoCloudKitCodec.decodeRecord(record) {
                wireRecords.append(decoded)
            }
        }
        await applyDecodedRemoteRecords(wireRecords, config: config, engine: engine)
    }

    private func applyDecodedRemoteRecords(
        _ wireRecords: [ZajednoWireRecord],
        config: ZajednoSyncConfig?,
        engine: CKSyncEngine
    ) async {
        guard !wireRecords.isEmpty else { return }
        guard let outcome = try? await syncStore.applyRemoteRecords(wireRecords, now: Date()) else {
            return
        }
        if outcome.didMutateLocalData {
            pendingRemoteDataRefresh = true
        }
        for change in outcome.changes {
            remoteChangeHub.yield(change)
        }
        if !outcome.reuploadRecords.isEmpty, let config {
            let zoneID = ZajednoCloudKitCodec.zoneID(for: config)
            let pendingIDs = outcome.reuploadRecords.map {
                CKSyncEngine.PendingRecordZoneChange.saveRecord(CKRecord.ID(recordName: $0.recordName, zoneID: zoneID))
            }
            engine.state.add(pendingRecordZoneChanges: pendingIDs)
        }
    }

    private func handleSentRecordZoneChanges(
        _ sentChanges: CKSyncEngine.Event.SentRecordZoneChanges,
        engine: CKSyncEngine
    ) async {
        let now = Date()
        var ackedOpIds: [UUID] = []
        for saved in sentChanges.savedRecords {
            cachedServerRecords[saved.recordID.recordName] = saved
            if let ids = inFlightOpsByRecordName.removeValue(forKey: saved.recordID.recordName) {
                ackedOpIds.append(contentsOf: ids)
            }
        }
        if !ackedOpIds.isEmpty {
            try? await syncStore.acknowledgeBatch(opIds: ackedOpIds, at: now)
            try? await syncStore.recordLastSynced(at: now)
            pendingRemoteDataRefresh = true
        }

        for failure in sentChanges.failedRecordSaves {
            await handleFailedRecordSave(record: failure.record, error: failure.error, engine: engine, now: now)
        }
    }

    private func handleFailedRecordSave(
        record: CKRecord,
        error: CKError,
        engine: CKSyncEngine,
        now: Date
    ) async {
        let name = record.recordID.recordName
        let opIds = inFlightOpsByRecordName.removeValue(forKey: name) ?? []
        ZajednoSyncLog.error("sendRecordFailed", error: error)

        switch error.code {
        case .serverRecordChanged:
            if let serverRecord = error.serverRecord {
                cachedServerRecords[name] = serverRecord
                if let decoded = ZajednoCloudKitCodec.decodeRecord(serverRecord) {
                    _ = try? await syncStore.applyRemoteRecords([decoded], now: now)
                    pendingRemoteDataRefresh = true
                }
            }
            if !opIds.isEmpty {
                try? await syncStore.failBatch(opIds: opIds, at: now)
                engine.state.add(pendingRecordZoneChanges: [.saveRecord(record.recordID)])
            }
        case .zoneNotFound, .userDeletedZone:
            let config = try? await syncStore.loadConfig()
            if config?.role == .participant {
                await handleRemoteShareEnded()
            } else if let config {
                let zone = CKRecordZone(zoneID: ZajednoCloudKitCodec.zoneID(for: config))
                engine.state.add(pendingDatabaseChanges: [.saveZone(zone)])
                try? await syncStore.failBatch(opIds: opIds, at: now)
            }
        default:
            if !opIds.isEmpty {
                try? await syncStore.failBatch(opIds: opIds, at: now)
            }
        }
    }
}
#endif
