import Foundation
import RhythmDomain

extension ZajednoSyncStore {
    func applySleepDraftRecord(
        _ payload: ZajednoSleepDraftPayload,
        config: ZajednoSyncConfig,
        localDeviceId: String?,
        now: Date
    ) async throws -> ZajednoRemoteApplyOutcome {
        guard payload.sharedBabyId == config.sharedBabyId else { return .empty }
        let localDraft = try await store.fetchActiveSleepDraft()
        let localMeta = try await store.fetchDraftMeta(isSleep: true)
        let result = ZajednoMergePolicy.mergeSleepDraft(
            local: localDraft,
            localMeta: localMeta,
            incoming: payload,
            localBabyId: config.localBabyId,
            localDeviceId: localDeviceId
        )

        var mutated = false
        switch result.action {
        case .keepLocal:
            if let updatedMeta = result.updatedMeta, updatedMeta != localMeta {
                try await store.saveDraftMeta(updatedMeta, isSleep: true, at: now)
            }
        case .replaceLocal(let replacement):
            try await store.replaceActiveSleepDraftFromZajedno(replacement, meta: result.updatedMeta, at: now)
            mutated = true
        case .clearLocal:
            try await store.replaceActiveSleepDraftFromZajedno(nil, meta: result.updatedMeta, at: now)
            mutated = true
        }

        let reuploads: [ZajednoWireRecord] =
            result.needsReupload
            ? try await enqueueSleepReupload(
                fallbackDraftId: payload.draftId,
                meta: result.updatedMeta,
                config: config,
                localDeviceId: localDeviceId,
                now: now
            )
            : []
        return ZajednoRemoteApplyOutcome(
            didMutateLocalData: mutated,
            changes: result.remoteChange.map { [$0] } ?? [],
            reuploadRecords: reuploads
        )
    }

    func applyFeedDraftRecord(
        _ payload: ZajednoFeedDraftPayload,
        config: ZajednoSyncConfig,
        localDeviceId: String?,
        now: Date
    ) async throws -> ZajednoRemoteApplyOutcome {
        guard payload.sharedBabyId == config.sharedBabyId else { return .empty }
        let localDraft = try await store.fetchActiveFeedDraft()
        let localMeta = try await store.fetchDraftMeta(isSleep: false)
        let result = ZajednoMergePolicy.mergeFeedDraft(
            local: localDraft,
            localMeta: localMeta,
            incoming: payload,
            localBabyId: config.localBabyId,
            localDeviceId: localDeviceId
        )

        var mutated = false
        switch result.action {
        case .keepLocal:
            if let updatedMeta = result.updatedMeta, updatedMeta != localMeta {
                try await store.saveDraftMeta(updatedMeta, isSleep: false, at: now)
            }
        case .replaceLocal(let replacement):
            try await store.replaceActiveFeedDraftFromZajedno(replacement, meta: result.updatedMeta, at: now)
            mutated = true
        case .clearLocal:
            try await store.replaceActiveFeedDraftFromZajedno(nil, meta: result.updatedMeta, at: now)
            mutated = true
        }

        let reuploads: [ZajednoWireRecord] =
            result.needsReupload
            ? try await enqueueFeedReupload(
                fallbackDraftId: payload.draftId,
                meta: result.updatedMeta,
                config: config,
                localDeviceId: localDeviceId,
                now: now
            )
            : []
        return ZajednoRemoteApplyOutcome(
            didMutateLocalData: mutated,
            changes: result.remoteChange.map { [$0] } ?? [],
            reuploadRecords: reuploads
        )
    }

    private func enqueueSleepReupload(
        fallbackDraftId: UUID,
        meta: ZajednoDraftMeta?,
        config: ZajednoSyncConfig,
        localDeviceId: String?,
        now: Date
    ) async throws -> [ZajednoWireRecord] {
        let winningDraft = try await store.fetchActiveSleepDraft()
        let envelope = ZajednoDraftOutboxEnvelope(
            draftId: winningDraft?.id ?? fallbackDraftId,
            babyId: config.localBabyId,
            draft: winningDraft,
            isActive: winningDraft != nil,
            updatedAtUtc: meta?.updatedAtUtc ?? now,
            revision: meta?.revision ?? 1,
            originDeviceId: meta?.originDeviceId ?? localDeviceId
        )
        try await store.enqueueCustomOutboxMutation(
            SQLiteEventStore.OutboxMutation(
                entityType: ZajednoEntityKind.activeSleepDraft.rawValue,
                entityId: envelope.draftId,
                baseRevision: envelope.revision,
                opKind: envelope.isActive ? .upsert : .softDelete,
                payload: envelope,
                timestamp: envelope.updatedAtUtc
            )
        )
        let wirePayload = ZajednoSleepDraftPayload(
            draftId: envelope.draftId,
            sharedBabyId: config.sharedBabyId,
            isActive: envelope.isActive,
            startedAtUtc: winningDraft?.startedAtUtc,
            enteredTimeZoneId: winningDraft?.enteredTimeZoneId,
            enteredUtcOffsetSeconds: winningDraft?.enteredUtcOffsetSeconds,
            tags: winningDraft?.tags ?? [],
            createdAtUtc: winningDraft?.createdAtUtc,
            updatedAtUtc: envelope.updatedAtUtc,
            revision: envelope.revision,
            originDeviceId: envelope.originDeviceId
        )
        return [
            ZajednoWireRecord(
                recordName: ZajednoWireRecord.sleepDraftRecordName(sharedBabyId: config.sharedBabyId),
                content: .activeSleepDraft(wirePayload)
            )
        ]
    }

    private func enqueueFeedReupload(
        fallbackDraftId: UUID,
        meta: ZajednoDraftMeta?,
        config: ZajednoSyncConfig,
        localDeviceId: String?,
        now: Date
    ) async throws -> [ZajednoWireRecord] {
        let winningDraft = try await store.fetchActiveFeedDraft()
        let envelope = ZajednoDraftOutboxEnvelope(
            draftId: winningDraft?.id ?? fallbackDraftId,
            babyId: config.localBabyId,
            draft: winningDraft,
            isActive: winningDraft != nil,
            updatedAtUtc: meta?.updatedAtUtc ?? now,
            revision: meta?.revision ?? 1,
            originDeviceId: meta?.originDeviceId ?? localDeviceId
        )
        try await store.enqueueCustomOutboxMutation(
            SQLiteEventStore.OutboxMutation(
                entityType: ZajednoEntityKind.activeFeedDraft.rawValue,
                entityId: envelope.draftId,
                baseRevision: envelope.revision,
                opKind: envelope.isActive ? .upsert : .softDelete,
                payload: envelope,
                timestamp: envelope.updatedAtUtc
            )
        )
        let wirePayload = ZajednoFeedDraftPayload(
            draftId: envelope.draftId,
            sharedBabyId: config.sharedBabyId,
            isActive: envelope.isActive,
            startedAtUtc: winningDraft?.startedAtUtc,
            enteredTimeZoneId: winningDraft?.enteredTimeZoneId,
            enteredUtcOffsetSeconds: winningDraft?.enteredUtcOffsetSeconds,
            activeSide: winningDraft?.activeSide,
            isPaused: winningDraft?.isPaused ?? false,
            lastResumedAtUtc: winningDraft?.lastResumedAtUtc,
            leftAccumulatedSeconds: winningDraft?.leftAccumulatedSeconds ?? 0,
            rightAccumulatedSeconds: winningDraft?.rightAccumulatedSeconds ?? 0,
            createdAtUtc: winningDraft?.createdAtUtc,
            updatedAtUtc: envelope.updatedAtUtc,
            revision: envelope.revision,
            originDeviceId: envelope.originDeviceId
        )
        return [
            ZajednoWireRecord(
                recordName: ZajednoWireRecord.feedDraftRecordName(sharedBabyId: config.sharedBabyId),
                content: .activeFeedDraft(wirePayload)
            )
        ]
    }
}
