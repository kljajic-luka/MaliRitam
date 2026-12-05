import Foundation

extension ZajednoMergePolicy {
    /// Merges a remote active feed draft under D10 (earliest start wins on concurrent timers) and safe clear.
    public static func mergeFeedDraft(
        local: ActiveFeedDraft?,
        localMeta: ZajednoDraftMeta?,
        incoming: ZajednoFeedDraftPayload,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoDraftMergeResult<ActiveFeedDraft> {
        let isFromRemote = incoming.originDeviceId != localDeviceId
        let incomingStamp = ZajednoVersionStamp(
            updatedAtUtc: incoming.updatedAtUtc,
            revision: incoming.revision,
            originDeviceId: incoming.originDeviceId
        )

        guard incoming.isActive, let incomingDraft = incoming.toActiveFeedDraft(localBabyId: localBabyId) else {
            return resolveClearedDraft(
                localHeader: local.map { ($0.id, $0.createdAtUtc) },
                localMeta: localMeta,
                incomingDraftId: incoming.draftId,
                incomingStamp: incomingStamp,
                isFromRemote: isFromRemote
            )
        }

        guard let local else {
            if let localMeta, localMeta.draftId == incoming.draftId, localMeta.isCleared,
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
            return ZajednoDraftMergeResult(
                action: .replaceLocal(incomingDraft),
                updatedMeta: nextMeta,
                needsReupload: false,
                remoteChange: isFromRemote ? .historyChanged : nil
            )
        }

        if local.id == incomingDraft.id {
            return resolveSameIdFeedDraft(
                local: local,
                localMeta: localMeta,
                incomingDraft: incomingDraft,
                incomingStamp: incomingStamp,
                isFromRemote: isFromRemote
            )
        }

        return resolveConcurrentFeedDraft(
            local: local,
            localMeta: localMeta,
            incomingDraft: incomingDraft,
            incomingStamp: incomingStamp
        )
    }

    private static func resolveSameIdFeedDraft(
        local: ActiveFeedDraft,
        localMeta: ZajednoDraftMeta?,
        incomingDraft: ActiveFeedDraft,
        incomingStamp: ZajednoVersionStamp,
        isFromRemote: Bool
    ) -> ZajednoDraftMergeResult<ActiveFeedDraft> {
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
        let changed =
            local.startedAtUtc != incomingDraft.startedAtUtc
            || local.activeSide != incomingDraft.activeSide
            || local.isPaused != incomingDraft.isPaused
            || local.lastResumedAtUtc != incomingDraft.lastResumedAtUtc
            || local.leftAccumulatedSeconds != incomingDraft.leftAccumulatedSeconds
            || local.rightAccumulatedSeconds != incomingDraft.rightAccumulatedSeconds
        return ZajednoDraftMergeResult(
            action: changed ? .replaceLocal(incomingDraft) : .keepLocal,
            updatedMeta: makeActiveDraftMeta(draftId: incomingDraft.id, stamp: incomingStamp),
            needsReupload: false,
            remoteChange: (changed && isFromRemote) ? .historyChanged : nil
        )
    }

    private static func resolveConcurrentFeedDraft(
        local: ActiveFeedDraft,
        localMeta: ZajednoDraftMeta?,
        incomingDraft: ActiveFeedDraft,
        incomingStamp: ZajednoVersionStamp
    ) -> ZajednoDraftMergeResult<ActiveFeedDraft> {
        let remoteIsEarlier =
            if incomingDraft.startedAtUtc != local.startedAtUtc {
                incomingDraft.startedAtUtc < local.startedAtUtc
            } else {
                incomingDraft.id.uuidString < local.id.uuidString
            }

        if remoteIsEarlier {
            return ZajednoDraftMergeResult(
                action: .replaceLocal(incomingDraft),
                updatedMeta: makeActiveDraftMeta(draftId: incomingDraft.id, stamp: incomingStamp),
                needsReupload: false,
                remoteChange: .timerMerged(kind: .feed, keptStartedAtUtc: incomingDraft.startedAtUtc)
            )
        }

        let bumpedMeta = ZajednoDraftMeta(
            draftId: local.id,
            isCleared: false,
            updatedAtUtc: max(localMeta?.updatedAtUtc ?? local.createdAtUtc, incomingStamp.updatedAtUtc),
            revision: max(localMeta?.revision ?? 1, incomingStamp.revision) + 1,
            originDeviceId: localMeta?.originDeviceId
        )
        return ZajednoDraftMergeResult(
            action: .keepLocal,
            updatedMeta: bumpedMeta,
            needsReupload: true,
            remoteChange: .timerMerged(kind: .feed, keptStartedAtUtc: local.startedAtUtc)
        )
    }
}
