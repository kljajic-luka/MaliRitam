import Foundation
import RhythmDomain

extension SQLiteEventStore {
    static let sleepDraftMetaKey = "zajedno.meta.sleep_draft"
    static let feedDraftMetaKey = "zajedno.meta.feed_draft"

    func enqueueActiveSleepDraftOutboxSync(_ draft: ActiveSleepDraft, at now: Date) throws {
        guard recordOutboxMutations else { return }
        let existing = try loadDraftMetaSync(forKey: Self.sleepDraftMetaKey)
        let nextRevision =
            (existing?.draftId == draft.id && existing?.isCleared == false)
            ? (existing?.revision ?? 0) + 1
            : 1
        let effectiveTime = max(now, (existing?.draftId == draft.id ? existing?.updatedAtUtc : nil) ?? now)
        let originDeviceId = try loadPreferencesSync().installDeviceId
        let meta = ZajednoDraftMeta(
            draftId: draft.id,
            isCleared: false,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try saveDraftMetaSync(meta, forKey: Self.sleepDraftMetaKey, at: effectiveTime)
        let envelope = ZajednoDraftOutboxEnvelope(
            draftId: draft.id,
            babyId: draft.babyId,
            draft: draft,
            isActive: true,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "active_sleep_draft",
                entityId: draft.id,
                baseRevision: max(1, nextRevision - 1),
                opKind: .upsert,
                payload: envelope,
                timestamp: effectiveTime
            )
        )
    }

    func enqueueClearedSleepDraftOutboxSync(draft: ActiveSleepDraft, at now: Date) throws {
        guard recordOutboxMutations else { return }
        let existing = try loadDraftMetaSync(forKey: Self.sleepDraftMetaKey)
        let baseRev = existing?.draftId == draft.id ? (existing?.revision ?? 1) : 1
        let nextRevision = baseRev + 1
        let effectiveTime = max(now, (existing?.draftId == draft.id ? existing?.updatedAtUtc : nil) ?? now)
        let originDeviceId = try loadPreferencesSync().installDeviceId
        let meta = ZajednoDraftMeta(
            draftId: draft.id,
            isCleared: true,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try saveDraftMetaSync(meta, forKey: Self.sleepDraftMetaKey, at: effectiveTime)
        let envelope = ZajednoDraftOutboxEnvelope<ActiveSleepDraft>(
            draftId: draft.id,
            babyId: draft.babyId,
            draft: nil,
            isActive: false,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "active_sleep_draft",
                entityId: draft.id,
                baseRevision: baseRev,
                opKind: .softDelete,
                payload: envelope,
                timestamp: effectiveTime
            )
        )
    }

    func enqueueActiveFeedDraftOutboxSync(_ draft: ActiveFeedDraft, at now: Date) throws {
        guard recordOutboxMutations else { return }
        let existing = try loadDraftMetaSync(forKey: Self.feedDraftMetaKey)
        let nextRevision =
            (existing?.draftId == draft.id && existing?.isCleared == false)
            ? (existing?.revision ?? 0) + 1
            : 1
        let effectiveTime = max(now, (existing?.draftId == draft.id ? existing?.updatedAtUtc : nil) ?? now)
        let originDeviceId = try loadPreferencesSync().installDeviceId
        let meta = ZajednoDraftMeta(
            draftId: draft.id,
            isCleared: false,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try saveDraftMetaSync(meta, forKey: Self.feedDraftMetaKey, at: effectiveTime)
        let envelope = ZajednoDraftOutboxEnvelope(
            draftId: draft.id,
            babyId: draft.babyId,
            draft: draft,
            isActive: true,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "active_feed_draft",
                entityId: draft.id,
                baseRevision: max(1, nextRevision - 1),
                opKind: .upsert,
                payload: envelope,
                timestamp: effectiveTime
            )
        )
    }

    func enqueueClearedFeedDraftOutboxSync(draft: ActiveFeedDraft, at now: Date) throws {
        guard recordOutboxMutations else { return }
        let existing = try loadDraftMetaSync(forKey: Self.feedDraftMetaKey)
        let baseRev = existing?.draftId == draft.id ? (existing?.revision ?? 1) : 1
        let nextRevision = baseRev + 1
        let effectiveTime = max(now, (existing?.draftId == draft.id ? existing?.updatedAtUtc : nil) ?? now)
        let originDeviceId = try loadPreferencesSync().installDeviceId
        let meta = ZajednoDraftMeta(
            draftId: draft.id,
            isCleared: true,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try saveDraftMetaSync(meta, forKey: Self.feedDraftMetaKey, at: effectiveTime)
        let envelope = ZajednoDraftOutboxEnvelope<ActiveFeedDraft>(
            draftId: draft.id,
            babyId: draft.babyId,
            draft: nil,
            isActive: false,
            updatedAtUtc: effectiveTime,
            revision: nextRevision,
            originDeviceId: originDeviceId
        )
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "active_feed_draft",
                entityId: draft.id,
                baseRevision: baseRev,
                opKind: .softDelete,
                payload: envelope,
                timestamp: effectiveTime
            )
        )
    }

    func loadDraftMetaSync(forKey key: String) throws -> ZajednoDraftMeta? {
        guard let raw = try loadSyncMetadataValueSync(forKey: key),
            let data = raw.data(using: .utf8)
        else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(ZajednoDraftMeta.self, from: data)
    }

    func saveDraftMetaSync(_ meta: ZajednoDraftMeta, forKey key: String, at now: Date) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(meta)
        guard let json = String(bytes: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Failed to encode draft meta UTF-8")
        }
        try saveSyncMetadataValueSync(json, forKey: key, at: now)
    }
}
