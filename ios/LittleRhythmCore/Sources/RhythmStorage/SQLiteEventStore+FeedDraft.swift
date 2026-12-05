import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func fetchActiveFeedDraft() async throws -> ActiveFeedDraft? {
        try fetchActiveFeedDraftSync()
    }

    public func saveActiveFeedDraft(_ draft: ActiveFeedDraft) async throws {
        try withTransaction {
            if try fetchActiveFeedDraftSync() != nil {
                throw StorageError.activeFeedAlreadyRunning
            }
            try insertActiveFeedDraftSync(draft, enqueueOutbox: true, at: draft.createdAtUtc)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func updateActiveFeedDraft(_ draft: ActiveFeedDraft) async throws {
        try withTransaction {
            guard try fetchActiveFeedDraftSync() != nil else {
                throw StorageError.noActiveFeedDraft
            }
            try updateActiveFeedDraftSync(draft, enqueueOutbox: true, at: Date())
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    func updateActiveFeedDraftSync(
        _ draft: ActiveFeedDraft,
        enqueueOutbox: Bool = true,
        at now: Date = Date()
    ) throws {
        let normalizedSide: BreastSide = draft.activeSide == .right ? .right : .left
        let query = """
            UPDATE active_feed_draft
            SET baby_id = ?, started_at_utc = ?, entered_tz = ?, entered_offset_sec = ?,
                active_side = ?, is_paused = ?, last_resumed_at_utc = ?,
                left_accumulated_sec = ?, right_accumulated_sec = ?,
                boot_session_id = ?, last_resumed_monotonic_sec = ?
            WHERE singleton_id = 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(draft.babyId.uuidString, at: 1, stmt: statement)
        try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 2, stmt: statement)
        try bindText(draft.enteredTimeZoneId, at: 3, stmt: statement)
        try bindInt(draft.enteredUtcOffsetSeconds, at: 4, stmt: statement)
        try bindText(normalizedSide.rawValue, at: 5, stmt: statement)
        try bindInt(draft.isPaused ? 1 : 0, at: 6, stmt: statement)
        try bindOptionalDouble(draft.lastResumedAtUtc?.timeIntervalSince1970, at: 7, stmt: statement)
        try bindInt(max(0, draft.leftAccumulatedSeconds), at: 8, stmt: statement)
        try bindInt(max(0, draft.rightAccumulatedSeconds), at: 9, stmt: statement)
        try bindOptionalText(draft.bootSessionId, at: 10, stmt: statement)
        try bindOptionalDouble(draft.lastResumedMonotonicSeconds, at: 11, stmt: statement)
        try stepDone(statement)
        if enqueueOutbox {
            try enqueueActiveFeedDraftOutboxSync(draft, at: now)
        }
    }

    public func clearActiveFeedDraft() async throws {
        try withTransaction {
            let existing = try fetchActiveFeedDraftSync()
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
            if let existing {
                try enqueueClearedFeedDraftOutboxSync(draft: existing, at: Date())
            }
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func commitActiveFeed(
        details: FeedDetails,
        occurredAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        let event = try withTransaction {
            guard let draft = try fetchActiveFeedDraftSync() else {
                throw StorageError.noActiveFeedDraft
            }
            let originDeviceId = try loadPreferencesSync().installDeviceId
            let completed = BabyEvent(
                id: newEventId,
                babyId: draft.babyId,
                occurredAtUtc: occurredAtUtc,
                enteredTimeZoneId: draft.enteredTimeZoneId,
                enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
                payload: .feed(details),
                createdAtUtc: now,
                updatedAtUtc: now,
                deletedAtUtc: nil,
                revision: 1,
                originDeviceId: originDeviceId
            )
            try insertEventRow(completed)
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
            try enqueueClearedFeedDraftOutboxSync(draft: draft, at: now)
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

    func fetchActiveFeedDraftSync() throws -> ActiveFeedDraft? {
        let query = """
            SELECT id, baby_id, started_at_utc, entered_tz, entered_offset_sec,
                   active_side, is_paused, last_resumed_at_utc, left_accumulated_sec,
                   right_accumulated_sec, created_at_utc,
                   boot_session_id, last_resumed_monotonic_sec
            FROM active_feed_draft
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
                let timeZoneId = columnText(row, index: 3),
                let sideRaw = columnText(row, index: 5),
                let side = BreastSide(rawValue: sideRaw)
            else {
                throw StorageError.queryFailed("Malformed active_feed_draft row")
            }
            let lastResumed = columnOptionalDouble(row, index: 7).map {
                Date(timeIntervalSince1970: $0)
            }
            return ActiveFeedDraft(
                id: id,
                babyId: babyId,
                startedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(row, 2)),
                enteredTimeZoneId: timeZoneId,
                enteredUtcOffsetSeconds: Int(sqlite3_column_int(row, 4)),
                activeSide: side,
                isPaused: sqlite3_column_int(row, 6) != 0,
                lastResumedAtUtc: lastResumed,
                leftAccumulatedSeconds: Int(sqlite3_column_int(row, 8)),
                rightAccumulatedSeconds: Int(sqlite3_column_int(row, 9)),
                createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(row, 10)),
                bootSessionId: columnText(row, index: 11),
                lastResumedMonotonicSeconds: columnOptionalDouble(row, index: 12)
            )
        }
    }

    func insertActiveFeedDraftSync(
        _ draft: ActiveFeedDraft,
        enqueueOutbox: Bool = true,
        at now: Date = Date()
    ) throws {
        let normalizedSide: BreastSide = draft.activeSide == .right ? .right : .left
        let query = """
            INSERT INTO active_feed_draft (
                singleton_id, id, baby_id, started_at_utc, entered_tz, entered_offset_sec,
                active_side, is_paused, last_resumed_at_utc, left_accumulated_sec,
                right_accumulated_sec, created_at_utc,
                boot_session_id, last_resumed_monotonic_sec
            ) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(draft.id.uuidString, at: 1, stmt: statement)
        try bindText(draft.babyId.uuidString, at: 2, stmt: statement)
        try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 3, stmt: statement)
        try bindText(draft.enteredTimeZoneId, at: 4, stmt: statement)
        try bindInt(draft.enteredUtcOffsetSeconds, at: 5, stmt: statement)
        try bindText(normalizedSide.rawValue, at: 6, stmt: statement)
        try bindInt(draft.isPaused ? 1 : 0, at: 7, stmt: statement)
        try bindOptionalDouble(draft.lastResumedAtUtc?.timeIntervalSince1970, at: 8, stmt: statement)
        try bindInt(max(0, draft.leftAccumulatedSeconds), at: 9, stmt: statement)
        try bindInt(max(0, draft.rightAccumulatedSeconds), at: 10, stmt: statement)
        try bindDouble(draft.createdAtUtc.timeIntervalSince1970, at: 11, stmt: statement)
        try bindOptionalText(draft.bootSessionId, at: 12, stmt: statement)
        try bindOptionalDouble(draft.lastResumedMonotonicSeconds, at: 13, stmt: statement)
        try stepDone(statement)
        if enqueueOutbox {
            try enqueueActiveFeedDraftOutboxSync(draft, at: now)
        }
    }
}
