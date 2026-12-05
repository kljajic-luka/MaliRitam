import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func fetchActiveSleepDraft() async throws -> ActiveSleepDraft? {
        try fetchActiveSleepDraftSync()
    }

    public func saveActiveSleepDraft(_ draft: ActiveSleepDraft) async throws {
        try withTransaction {
            if try fetchActiveSleepDraftSync() != nil {
                throw StorageError.activeSleepAlreadyRunning
            }
            try insertActiveSleepDraftSync(draft, enqueueOutbox: true, at: draft.createdAtUtc)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func updateActiveSleepDraft(_ draft: ActiveSleepDraft) async throws {
        try withTransaction {
            guard try fetchActiveSleepDraftSync() != nil else {
                throw StorageError.noActiveSleepDraft
            }
            try updateActiveSleepDraftSync(draft, enqueueOutbox: true, at: Date())
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    func updateActiveSleepDraftSync(
        _ draft: ActiveSleepDraft,
        enqueueOutbox: Bool = true,
        at now: Date = Date()
    ) throws {
        let tagsJson = try Self.encodeTagsJson(draft.tags)
        let query = """
            UPDATE active_sleep_draft
            SET baby_id = ?, started_at_utc = ?, entered_tz = ?,
                entered_offset_sec = ?, tags_json = ?,
                boot_session_id = ?, started_monotonic_sec = ?
            WHERE singleton_id = 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(draft.babyId.uuidString, at: 1, stmt: statement)
        try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 2, stmt: statement)
        try bindText(draft.enteredTimeZoneId, at: 3, stmt: statement)
        try bindInt(draft.enteredUtcOffsetSeconds, at: 4, stmt: statement)
        try bindText(tagsJson, at: 5, stmt: statement)
        try bindOptionalText(draft.bootSessionId, at: 6, stmt: statement)
        try bindOptionalDouble(draft.startedMonotonicSeconds, at: 7, stmt: statement)
        try stepDone(statement)
        if enqueueOutbox {
            try enqueueActiveSleepDraftOutboxSync(draft, at: now)
        }
    }

    public func clearActiveSleepDraft() async throws {
        try withTransaction {
            let existing = try fetchActiveSleepDraftSync()
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
            if let existing {
                try enqueueClearedSleepDraftOutboxSync(draft: existing, at: Date())
            }
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func commitActiveSleep(
        occurredAtUtc: Date? = nil,
        endedAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        let event = try withTransaction {
            guard let draft = try fetchActiveSleepDraftSync() else {
                throw StorageError.noActiveSleepDraft
            }
            let startInstant = occurredAtUtc ?? draft.startedAtUtc
            guard endedAtUtc > startInstant else {
                throw ValidationError.sleepEndBeforeOrEqualStart
            }
            let originDeviceId = try loadPreferencesSync().installDeviceId
            let completed = BabyEvent(
                id: newEventId,
                babyId: draft.babyId,
                occurredAtUtc: startInstant,
                enteredTimeZoneId: draft.enteredTimeZoneId,
                enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
                payload: .sleep(SleepDetails(endedAtUtc: endedAtUtc, tags: draft.tags)),
                createdAtUtc: now,
                updatedAtUtc: now,
                deletedAtUtc: nil,
                revision: 1,
                originDeviceId: originDeviceId
            )
            try insertEventRow(completed)
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
            try enqueueClearedSleepDraftOutboxSync(draft: draft, at: now)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "event",
                    entityId: completed.id,
                    baseRevision: 1,
                    opKind: .upsert,
                    payload: completed,
                    timestamp: now
                )
            )
            return completed
        }
        try reapplySidecarSecurityIfFileBacked()
        return event
    }

    func fetchActiveSleepDraftSync() throws -> ActiveSleepDraft? {
        let query = """
            SELECT id, baby_id, started_at_utc, entered_tz, entered_offset_sec, tags_json,
                   created_at_utc, boot_session_id, started_monotonic_sec
            FROM active_sleep_draft
            WHERE singleton_id = 1
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        return try fetchSingleRow(statement) { row in
            guard let idString = columnText(row, index: 0),
                let id = UUID(uuidString: idString),
                let babyIdString = columnText(row, index: 1),
                let babyId = UUID(uuidString: babyIdString),
                let timeZoneId = columnText(row, index: 3)
            else {
                throw StorageError.queryFailed("Malformed active_sleep_draft row")
            }
            let tagsJson = columnText(row, index: 5) ?? "[]"
            return ActiveSleepDraft(
                id: id,
                babyId: babyId,
                startedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(row, 2)),
                enteredTimeZoneId: timeZoneId,
                enteredUtcOffsetSeconds: Int(sqlite3_column_int(row, 4)),
                tags: Self.decodeTagsJson(tagsJson),
                createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(row, 6)),
                bootSessionId: columnText(row, index: 7),
                startedMonotonicSeconds: columnOptionalDouble(row, index: 8)
            )
        }
    }

    func insertActiveSleepDraftSync(
        _ draft: ActiveSleepDraft,
        enqueueOutbox: Bool = true,
        at now: Date = Date()
    ) throws {
        let tagsJson = try Self.encodeTagsJson(draft.tags)
        let query = """
            INSERT INTO active_sleep_draft (
                singleton_id, id, baby_id, started_at_utc, entered_tz,
                entered_offset_sec, tags_json, created_at_utc,
                boot_session_id, started_monotonic_sec
            ) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(draft.id.uuidString, at: 1, stmt: statement)
        try bindText(draft.babyId.uuidString, at: 2, stmt: statement)
        try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 3, stmt: statement)
        try bindText(draft.enteredTimeZoneId, at: 4, stmt: statement)
        try bindInt(draft.enteredUtcOffsetSeconds, at: 5, stmt: statement)
        try bindText(tagsJson, at: 6, stmt: statement)
        try bindDouble(draft.createdAtUtc.timeIntervalSince1970, at: 7, stmt: statement)
        try bindOptionalText(draft.bootSessionId, at: 8, stmt: statement)
        try bindOptionalDouble(draft.startedMonotonicSeconds, at: 9, stmt: statement)
        try stepDone(statement)
        if enqueueOutbox {
            try enqueueActiveSleepDraftOutboxSync(draft, at: now)
        }
    }
}
