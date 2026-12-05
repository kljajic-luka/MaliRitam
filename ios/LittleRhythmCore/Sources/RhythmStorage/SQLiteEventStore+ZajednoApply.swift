import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func fetchBabyById(_ id: UUID) async throws -> BabyProfile? {
        try fetchBabySync(id: id)
    }

    public func ensureInstallDeviceId() async throws -> String {
        let deviceId = try withTransaction { () -> String in
            var prefs = try loadPreferencesSync()
            if let existing = prefs.installDeviceId, !existing.isEmpty {
                return existing
            }
            let created = UUID().uuidString
            prefs.installDeviceId = created
            try savePreferencesSync(prefs)
            return created
        }
        try reapplySidecarSecurityIfFileBacked()
        return deviceId
    }

    public func applyZajednoBaby(_ baby: BabyProfile) async throws {
        try withTransaction {
            try upsertBabyRowSync(baby)
            var prefs = try loadPreferencesSync()
            if prefs.activeBabyId == baby.id && prefs.optionalBabyNickname != baby.nickname {
                prefs.optionalBabyNickname = baby.nickname
                try savePreferencesSync(prefs)
            }
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func applyZajednoEvent(_ event: BabyEvent) async throws {
        try withTransaction {
            if try fetchEventSync(id: event.id, includeDeleted: true) == nil {
                try insertEventRow(event)
            } else {
                try upsertEventRowSync(event)
            }
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func replaceActiveSleepDraftFromZajedno(
        _ draft: ActiveSleepDraft?,
        meta: ZajednoDraftMeta?,
        at now: Date
    ) async throws {
        try withTransaction {
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
            if let draft {
                try insertActiveSleepDraftSync(draft, enqueueOutbox: false, at: draft.createdAtUtc)
            }
            if let meta {
                try saveDraftMetaSync(meta, forKey: Self.sleepDraftMetaKey, at: now)
            }
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func replaceActiveFeedDraftFromZajedno(
        _ draft: ActiveFeedDraft?,
        meta: ZajednoDraftMeta?,
        at now: Date
    ) async throws {
        try withTransaction {
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
            if let draft {
                try insertActiveFeedDraftSync(draft, enqueueOutbox: false, at: draft.createdAtUtc)
            }
            if let meta {
                try saveDraftMetaSync(meta, forKey: Self.feedDraftMetaKey, at: now)
            }
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func preparePartnerSharedBaby(sharedBabyId: UUID, now: Date) async throws -> BabyProfile {
        let baby = try withTransaction { () -> BabyProfile in
            let target: BabyProfile
            if let existing = try fetchBabySync(id: sharedBabyId) {
                target = existing
            } else {
                let created = BabyProfile(
                    id: sharedBabyId,
                    createdAtUtc: now,
                    updatedAtUtc: Date(timeIntervalSince1970: 0)
                )
                try upsertBabyRowSync(created)
                target = created
            }
            var prefs = try loadPreferencesSync()
            prefs.activeBabyId = sharedBabyId
            prefs.hasCompletedOnboarding = true
            try savePreferencesSync(prefs)
            return target
        }
        try reapplySidecarSecurityIfFileBacked()
        return baby
    }

    /// Seeds allow-listed rows for `localBabyId` (baby, feed/sleep/diaper/tummy events incl. tombstones,
    /// and active drafts). Never reads or enqueues `care_items` or `care_entries`.
    @discardableResult
    public func seedInitialZajednoOutbox(localBabyId: UUID, at now: Date) async throws -> Int {
        let count = try withTransaction { () -> Int in
            guard recordOutboxMutations else { return 0 }
            var enqueued = 0

            if let baby = try fetchBabySync(id: localBabyId) {
                try maybeEnqueueOutbox(
                    OutboxMutation(
                        entityType: "baby",
                        entityId: baby.id,
                        baseRevision: 1,
                        opKind: .upsert,
                        payload: baby,
                        timestamp: baby.updatedAtUtc
                    )
                )
                enqueued += 1
            }

            let events = try fetchAllEventsForBabySync(localBabyId)
            for event in events {
                let opKind: OutboxOpKind = event.deletedAtUtc == nil ? .upsert : .softDelete
                try maybeEnqueueOutbox(
                    OutboxMutation(
                        entityType: "event",
                        entityId: event.id,
                        baseRevision: event.revision,
                        opKind: opKind,
                        payload: event,
                        timestamp: event.updatedAtUtc
                    )
                )
                enqueued += 1
            }

            if let sleepDraft = try fetchActiveSleepDraftSync(), sleepDraft.babyId == localBabyId {
                try enqueueActiveSleepDraftOutboxSync(sleepDraft, at: now)
                enqueued += 1
            }
            if let feedDraft = try fetchActiveFeedDraftSync(), feedDraft.babyId == localBabyId {
                try enqueueActiveFeedDraftOutboxSync(feedDraft, at: now)
                enqueued += 1
            }
            return enqueued
        }
        try reapplySidecarSecurityIfFileBacked()
        return count
    }

    func fetchDraftMeta(isSleep: Bool) async throws -> ZajednoDraftMeta? {
        try loadDraftMetaSync(forKey: isSleep ? Self.sleepDraftMetaKey : Self.feedDraftMetaKey)
    }

    func saveDraftMeta(_ meta: ZajednoDraftMeta, isSleep: Bool, at now: Date) async throws {
        try withTransaction {
            try saveDraftMetaSync(
                meta,
                forKey: isSleep ? Self.sleepDraftMetaKey : Self.feedDraftMetaKey,
                at: now
            )
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    private func fetchAllEventsForBabySync(_ babyId: UUID) throws -> [BabyEvent] {
        let query = """
            SELECT \(Self.eventSelectColumns)
            FROM events
            WHERE baby_id = ?
            ORDER BY created_at_utc ASC, id ASC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(babyId.uuidString, at: 1, stmt: statement)
        return try collectRows(statement) { try decodeEventRow($0) }
    }
}
