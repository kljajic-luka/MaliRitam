import Foundation

public enum ZajednoDraftMergeAction<Draft: Equatable & Sendable>: Equatable, Sendable {
    case keepLocal
    case replaceLocal(Draft)
    case clearLocal
}

public struct ZajednoDraftMergeResult<Draft: Equatable & Sendable>: Equatable, Sendable {
    public let action: ZajednoDraftMergeAction<Draft>
    public let updatedMeta: ZajednoDraftMeta?
    public let needsReupload: Bool
    public let remoteChange: ZajednoRemoteChange?

    public init(
        action: ZajednoDraftMergeAction<Draft>,
        updatedMeta: ZajednoDraftMeta?,
        needsReupload: Bool,
        remoteChange: ZajednoRemoteChange?
    ) {
        self.action = action
        self.updatedMeta = updatedMeta
        self.needsReupload = needsReupload
        self.remoteChange = remoteChange
    }
}

extension ZajednoMergePolicy {
    /// Merges a remote active sleep draft under D10 (earliest start wins on concurrent timers) and safe clear.
    public static func mergeSleepDraft(
        local: ActiveSleepDraft?,
        localMeta: ZajednoDraftMeta?,
        incoming: ZajednoSleepDraftPayload,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoDraftMergeResult<ActiveSleepDraft> {
        let isFromRemote = incoming.originDeviceId != localDeviceId
        let incomingStamp = ZajednoVersionStamp(
            updatedAtUtc: incoming.updatedAtUtc,
            revision: incoming.revision,
            originDeviceId: incoming.originDeviceId
        )

        guard incoming.isActive, let incomingDraft = incoming.toActiveSleepDraft(localBabyId: localBabyId) else {
            return resolveClearedDraft(
                localHeader: local.map { ($0.id, $0.createdAtUtc) },
                localMeta: localMeta,
                incomingDraftId: incoming.draftId,
                incomingStamp: incomingStamp,
                isFromRemote: isFromRemote
            )
        }

        guard let local else {
            return resolveEmptyLocalSleepDraft(
                localMeta: localMeta,
                incomingDraft: incomingDraft,
                incomingStamp: incomingStamp,
                isFromRemote: isFromRemote
            )
        }

        if local.id == incomingDraft.id {
            return resolveSameIdSleepDraft(
                local: local,
                localMeta: localMeta,
                incomingDraft: incomingDraft,
                incomingStamp: incomingStamp,
                isFromRemote: isFromRemote
            )
        }

        return resolveConcurrentSleepDraft(
            local: local,
            localMeta: localMeta,
            incomingDraft: incomingDraft,
            incomingStamp: incomingStamp
        )
    }

    private static func resolveEmptyLocalSleepDraft(
        localMeta: ZajednoDraftMeta?,
        incomingDraft: ActiveSleepDraft,
        incomingStamp: ZajednoVersionStamp,
        isFromRemote: Bool
    ) -> ZajednoDraftMergeResult<ActiveSleepDraft> {
        if let localMeta, localMeta.draftId == incomingDraft.id, localMeta.isCleared,
            !incomingWins(incoming: incomingStamp, local: localMeta.versionStamp)
        {
            return ZajednoDraftMergeResult(
                action: .keepLocal,
                updatedMeta: localMeta,
                needsReupload: true,
                remoteChange: nil
            )
        }
        let nextMeta = makeActiveDraftMeta(draftId: incomingDraft.id, stamp: incomingStamp)
        let change: ZajednoRemoteChange? =
            isFromRemote
            ? .sleepStarted(startedAtUtc: incomingDraft.startedAtUtc, byParticipantId: incomingStamp.originDeviceId)
            : nil
        return ZajednoDraftMergeResult(
            action: .replaceLocal(incomingDraft),
            updatedMeta: nextMeta,
            needsReupload: false,
            remoteChange: change
        )
    }

    static func resolveClearedDraft<Draft: Equatable & Sendable>(
        localHeader: (id: UUID, createdAtUtc: Date)?,
        localMeta: ZajednoDraftMeta?,
        incomingDraftId: UUID,
        incomingStamp: ZajednoVersionStamp,
        isFromRemote: Bool
    ) -> ZajednoDraftMergeResult<Draft> {
        guard let localHeader else {
            return ZajednoDraftMergeResult(
                action: .keepLocal,
                updatedMeta: localMeta,
                needsReupload: false,
                remoteChange: nil
            )
        }
        guard localHeader.id == incomingDraftId else {
            let shouldReupload = localHeader.createdAtUtc >= incomingStamp.updatedAtUtc
            return ZajednoDraftMergeResult(
                action: .keepLocal,
                updatedMeta: localMeta,
                needsReupload: shouldReupload,
                remoteChange: nil
            )
        }
        let localStamp = effectiveDraftStamp(
            localId: localHeader.id,
            localCreatedAtUtc: localHeader.createdAtUtc,
            localMeta: localMeta
        )
        guard incomingWins(incoming: incomingStamp, local: localStamp) else {
            return ZajednoDraftMergeResult(
                action: .keepLocal,
                updatedMeta: localMeta,
                needsReupload: true,
                remoteChange: nil
            )
        }
        let clearedMeta = ZajednoDraftMeta(
            draftId: incomingDraftId,
            isCleared: true,
            updatedAtUtc: incomingStamp.updatedAtUtc,
            revision: incomingStamp.revision,
            originDeviceId: incomingStamp.originDeviceId
        )
        return ZajednoDraftMergeResult(
            action: .clearLocal,
            updatedMeta: clearedMeta,
            needsReupload: false,
            remoteChange: isFromRemote ? .historyChanged : nil
        )
    }

    static func makeActiveDraftMeta(draftId: UUID, stamp: ZajednoVersionStamp) -> ZajednoDraftMeta {
        ZajednoDraftMeta(
            draftId: draftId,
            isCleared: false,
            updatedAtUtc: stamp.updatedAtUtc,
            revision: stamp.revision,
            originDeviceId: stamp.originDeviceId
        )
    }

    static func effectiveDraftStamp(
        localId: UUID,
        localCreatedAtUtc: Date,
        localMeta: ZajednoDraftMeta?
    ) -> ZajednoVersionStamp {
        if let localMeta, localMeta.draftId == localId {
            return localMeta.versionStamp
        }
        return ZajednoVersionStamp(updatedAtUtc: localCreatedAtUtc, revision: 1, originDeviceId: nil)
    }

    private static func resolveSameIdSleepDraft(
        local: ActiveSleepDraft,
        localMeta: ZajednoDraftMeta?,
        incomingDraft: ActiveSleepDraft,
        incomingStamp: ZajednoVersionStamp,
        isFromRemote: Bool
    ) -> ZajednoDraftMergeResult<ActiveSleepDraft> {
        let localStamp = effectiveDraftStamp(
            localId: local.id,
            localCreatedAtUtc: local.createdAtUtc,
            localMeta: localMeta
        )
        guard incomingWins(incoming: incomingStamp, local: localStamp) else {
            return ZajednoDraftMergeResult(
                action: .keepLocal,
                updatedMeta: localMeta,
                needsReupload: false,
                remoteChange: nil
            )
        }
        let changed = local.startedAtUtc != incomingDraft.startedAtUtc || local.tags != incomingDraft.tags
        return ZajednoDraftMergeResult(
            action: changed ? .replaceLocal(incomingDraft) : .keepLocal,
            updatedMeta: makeActiveDraftMeta(draftId: incomingDraft.id, stamp: incomingStamp),
            needsReupload: false,
            remoteChange: (changed && isFromRemote) ? .historyChanged : nil
        )
    }

    private static func resolveConcurrentSleepDraft(
        local: ActiveSleepDraft,
        localMeta: ZajednoDraftMeta?,
        incomingDraft: ActiveSleepDraft,
        incomingStamp: ZajednoVersionStamp
    ) -> ZajednoDraftMergeResult<ActiveSleepDraft> {
        let remoteIsEarlier =
            if incomingDraft.startedAtUtc != local.startedAtUtc {
                incomingDraft.startedAtUtc < local.startedAtUtc
            } else {
                incomingDraft.id.uuidString < local.id.uuidString
            }

        if remoteIsEarlier {
            var merged = incomingDraft
            merged.tags = mergedTags(primary: incomingDraft.tags, secondary: local.tags)
            let tagsExpanded = merged.tags != incomingDraft.tags
            let nextMeta = ZajednoDraftMeta(
                draftId: merged.id,
                isCleared: false,
                updatedAtUtc: incomingStamp.updatedAtUtc,
                revision: incomingStamp.revision + (tagsExpanded ? 1 : 0),
                originDeviceId: incomingStamp.originDeviceId
            )
            return ZajednoDraftMergeResult(
                action: .replaceLocal(merged),
                updatedMeta: nextMeta,
                needsReupload: tagsExpanded,
                remoteChange: .timerMerged(kind: .sleep, keptStartedAtUtc: merged.startedAtUtc)
            )
        }

        let mergedTagsList = mergedTags(primary: local.tags, secondary: incomingDraft.tags)
        let tagsChanged = mergedTagsList != local.tags
        var updatedLocal = local
        updatedLocal.tags = mergedTagsList
        let bumpedMeta = ZajednoDraftMeta(
            draftId: local.id,
            isCleared: false,
            updatedAtUtc: max(localMeta?.updatedAtUtc ?? local.createdAtUtc, incomingStamp.updatedAtUtc),
            revision: max(localMeta?.revision ?? 1, incomingStamp.revision) + 1,
            originDeviceId: localMeta?.originDeviceId
        )
        return ZajednoDraftMergeResult(
            action: tagsChanged ? .replaceLocal(updatedLocal) : .keepLocal,
            updatedMeta: bumpedMeta,
            needsReupload: true,
            remoteChange: .timerMerged(kind: .sleep, keptStartedAtUtc: local.startedAtUtc)
        )
    }

    private static func mergedTags(primary: [SleepTag], secondary: [SleepTag]) -> [SleepTag] {
        var result = primary
        for tag in secondary where !result.contains(tag) {
            result.append(tag)
        }
        return result
    }
}
