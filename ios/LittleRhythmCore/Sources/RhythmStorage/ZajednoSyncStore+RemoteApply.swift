import Foundation
import RhythmDomain

extension ZajednoSyncStore {
    public func applyRemoteRecords(
        _ records: [ZajednoWireRecord],
        now: Date = Date()
    ) async throws -> ZajednoRemoteApplyOutcome {
        guard try await isEnabled(), let config = try await loadConfig(), !records.isEmpty else {
            return .empty
        }
        let localDeviceId = try await store.loadPreferences().installDeviceId
        var didMutateLocalData = false
        var changes: [ZajednoRemoteChange] = []
        var reuploadRecords: [ZajednoWireRecord] = []

        for record in records {
            let stepOutcome = try await applySingleRemoteRecord(
                record,
                config: config,
                localDeviceId: localDeviceId,
                now: now
            )
            didMutateLocalData = didMutateLocalData || stepOutcome.didMutateLocalData
            changes.append(contentsOf: stepOutcome.changes)
            reuploadRecords.append(contentsOf: stepOutcome.reuploadRecords)
        }

        if didMutateLocalData {
            try await recordLastSynced(at: now)
        }
        CoreDiagnosticsLog.syncRemoteApplied(
            recordCount: records.count,
            changeCount: changes.count,
            didMutate: didMutateLocalData
        )
        return ZajednoRemoteApplyOutcome(
            didMutateLocalData: didMutateLocalData,
            changes: changes,
            reuploadRecords: reuploadRecords
        )
    }

    private func applySingleRemoteRecord(
        _ record: ZajednoWireRecord,
        config: ZajednoSyncConfig,
        localDeviceId: String?,
        now: Date
    ) async throws -> ZajednoRemoteApplyOutcome {
        switch record.content {
        case .baby(let payload):
            return try await applyBabyRecord(payload, config: config)
        case .event(let payload):
            return try await applyEventRecord(payload, config: config, localDeviceId: localDeviceId)
        case .activeSleepDraft(let payload):
            return try await applySleepDraftRecord(payload, config: config, localDeviceId: localDeviceId, now: now)
        case .activeFeedDraft(let payload):
            return try await applyFeedDraftRecord(payload, config: config, localDeviceId: localDeviceId, now: now)
        case .hug(let payload):
            return try await applyHugRecord(payload, localDeviceId: localDeviceId, now: now)
        case .participantName(let payload):
            return try await applyParticipantRecord(payload, now: now)
        }
    }

    private func applyBabyRecord(
        _ payload: ZajednoBabyPayload,
        config: ZajednoSyncConfig
    ) async throws -> ZajednoRemoteApplyOutcome {
        guard payload.sharedBabyId == config.sharedBabyId else { return .empty }
        let localBaby = try await store.fetchBabyById(config.localBabyId)
        guard
            case .apply(let merged, let changed) = ZajednoMergePolicy.mergeBaby(
                local: localBaby,
                incoming: payload,
                localBabyId: config.localBabyId
            ), changed
        else {
            return .empty
        }
        try await store.applyZajednoBaby(merged)
        return ZajednoRemoteApplyOutcome(didMutateLocalData: true, changes: [.historyChanged], reuploadRecords: [])
    }

    private func applyEventRecord(
        _ payload: ZajednoEventPayload,
        config: ZajednoSyncConfig,
        localDeviceId: String?
    ) async throws -> ZajednoRemoteApplyOutcome {
        guard payload.sharedBabyId == config.sharedBabyId else { return .empty }
        let localEvent = try await store.fetchEvent(id: payload.id, includeDeleted: true)
        let result = ZajednoMergePolicy.mergeEvent(
            local: localEvent,
            incoming: payload,
            localBabyId: config.localBabyId,
            localDeviceId: localDeviceId
        )
        guard let applied = result.appliedEvent else { return .empty }
        try await store.applyZajednoEvent(applied)
        return ZajednoRemoteApplyOutcome(
            didMutateLocalData: true,
            changes: result.remoteChange.map { [$0] } ?? [],
            reuploadRecords: []
        )
    }

    private func applyHugRecord(
        _ payload: ZajednoHugPayload,
        localDeviceId: String?,
        now: Date
    ) async throws -> ZajednoRemoteApplyOutcome {
        let existing = try await loadHugs()
        let result = ZajednoMergePolicy.mergeHug(
            existing: existing,
            incoming: payload,
            localDeviceId: localDeviceId
        )
        guard result.didChange else { return .empty }
        try await saveHugs(result.hugs, at: now)
        return ZajednoRemoteApplyOutcome(
            didMutateLocalData: true,
            changes: result.emittedChange.map { [$0] } ?? [],
            reuploadRecords: []
        )
    }

    private func applyParticipantRecord(
        _ payload: ZajednoParticipantNamePayload,
        now: Date
    ) async throws -> ZajednoRemoteApplyOutcome {
        let existing = try await loadParticipants()
        let updated = ZajednoMergePolicy.mergeParticipant(existing: existing, incoming: payload)
        guard updated != existing else { return .empty }
        try await saveJSON(updated, forKey: ZajednoMetadataKey.participants, at: now)
        return ZajednoRemoteApplyOutcome(
            didMutateLocalData: true,
            changes: [.historyChanged],
            reuploadRecords: []
        )
    }
}
