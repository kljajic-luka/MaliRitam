import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    func softDeleteEventInTransactionSync(_ event: BabyEvent, at deletedAt: Date) throws {
        var deleted = event
        let baseRevision = deleted.revision
        deleted.deletedAtUtc = deletedAt
        deleted.updatedAtUtc = deletedAt
        deleted.revision = baseRevision + 1

        let query = """
            UPDATE events SET deleted_at_utc = ?, updated_at_utc = ?, revision = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindDouble(deletedAt.timeIntervalSince1970, at: 1, stmt: statement)
        try bindDouble(deletedAt.timeIntervalSince1970, at: 2, stmt: statement)
        try bindInt(deleted.revision, at: 3, stmt: statement)
        try bindText(deleted.id.uuidString, at: 4, stmt: statement)
        try stepDone(statement)
        guard try changesCount() == 1 else { throw StorageError.eventNotFound(deleted.id) }
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "event",
                entityId: deleted.id,
                baseRevision: baseRevision,
                opKind: .softDelete,
                payload: deleted,
                timestamp: deletedAt
            )
        )
    }

    func restoreEventAsUpsertSync(id: UUID, at restoredAt: Date) throws -> BabyEvent? {
        guard var existing = try fetchEventSync(id: id, includeDeleted: true) else { return nil }
        if existing.deletedAtUtc == nil { return existing }
        let baseRevision = existing.revision
        existing.deletedAtUtc = nil
        existing.updatedAtUtc = restoredAt
        existing.revision = baseRevision + 1

        let query = "UPDATE events SET deleted_at_utc = NULL, updated_at_utc = ?, revision = ? WHERE id = ?;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindDouble(restoredAt.timeIntervalSince1970, at: 1, stmt: statement)
        try bindInt(existing.revision, at: 2, stmt: statement)
        try bindText(id.uuidString, at: 3, stmt: statement)
        try stepDone(statement)
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "event",
                entityId: existing.id,
                baseRevision: baseRevision,
                opKind: .upsert,
                payload: existing,
                timestamp: restoredAt
            )
        )
        return existing
    }

    func fetchLatestBreastSideExcludingSync(eventId: UUID) throws -> BreastSide? {
        let query = """
            SELECT breast_side FROM events
            WHERE deleted_at_utc IS NULL AND id != ? AND kind = 'feed'
              AND feed_method = 'breast' AND breast_side IS NOT NULL
            ORDER BY occurred_at_utc DESC, id DESC LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(eventId.uuidString, at: 1, stmt: statement)
        let nested: BreastSide?? = try fetchSingleRow(statement) { row in
            columnText(row, index: 0).flatMap(BreastSide.init(rawValue:))
        }
        return nested.flatMap { $0 }
    }
}
