import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    struct OutboxMutation<Payload: Encodable> {
        let entityType: String
        let entityId: UUID
        let baseRevision: Int
        let opKind: OutboxOpKind
        let payload: Payload
        let timestamp: Date
    }

    public func fetchPendingOutboxOps() async throws -> [OutboxOp] {
        let query = """
            SELECT op_id, entity_type, entity_id, base_rev, op_kind, payload_json,
                   state, attempt_count, created_at_utc, updated_at_utc
            FROM outbox_ops
            WHERE state = 'pending'
            ORDER BY created_at_utc ASC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        return try collectRows(statement) { try decodeOutboxRow($0) }
    }

    public func clearOutboxOps() async throws {
        try withTransaction {
            try executeRaw("DELETE FROM outbox_ops;")
        }
    }

    public func hasAppliedIntentOp(id: UUID) async throws -> Bool {
        let key = Self.replayedIntentKey(for: id)
        let query = "SELECT 1 FROM sync_metadata WHERE key = ? LIMIT 1;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(key, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { _ in true } ?? false
    }

    public func markIntentOpApplied(id: UUID, at appliedAtUtc: Date) async throws {
        let key = Self.replayedIntentKey(for: id)
        try withTransaction {
            let upsertSQL = """
                INSERT INTO sync_metadata (key, value, updated_at_utc)
                VALUES (?, '1', ?)
                ON CONFLICT(key) DO UPDATE SET updated_at_utc = excluded.updated_at_utc;
                """
            let statement = try prepare(upsertSQL)
            defer { sqlite3_finalize(statement) }
            try bindText(key, at: 1, stmt: statement)
            try bindDouble(appliedAtUtc.timeIntervalSince1970, at: 2, stmt: statement)
            try stepDone(statement)

            let pruneSQL = """
                DELETE FROM sync_metadata
                WHERE key LIKE 'replayed_intent_op.%'
                  AND key NOT IN (
                      SELECT key FROM sync_metadata
                      WHERE key LIKE 'replayed_intent_op.%'
                      ORDER BY updated_at_utc DESC
                      LIMIT 256
                  );
                """
            try executeRaw(pruneSQL)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    private static func replayedIntentKey(for id: UUID) -> String {
        "replayed_intent_op.\(id.uuidString)"
    }

    func maybeEnqueueOutbox<Payload: Encodable>(_ mutation: OutboxMutation<Payload>) throws {
        guard recordOutboxMutations else { return }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(mutation.payload)
        guard let payloadJson = String(data: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Outbox JSON encode failed")
        }

        let opId = UUID()
        let query = """
            INSERT INTO outbox_ops (
                op_id, entity_type, entity_id, base_rev, op_kind, payload_json,
                state, attempt_count, created_at_utc, updated_at_utc
            ) VALUES (?, ?, ?, ?, ?, ?, 'pending', 0, ?, ?);
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(opId.uuidString, at: 1, stmt: statement)
        try bindText(mutation.entityType, at: 2, stmt: statement)
        try bindText(mutation.entityId.uuidString, at: 3, stmt: statement)
        try bindInt(mutation.baseRevision, at: 4, stmt: statement)
        try bindText(mutation.opKind.rawValue, at: 5, stmt: statement)
        try bindText(payloadJson, at: 6, stmt: statement)
        try bindDouble(mutation.timestamp.timeIntervalSince1970, at: 7, stmt: statement)
        try bindDouble(mutation.timestamp.timeIntervalSince1970, at: 8, stmt: statement)
        try stepDone(statement)
    }

    private func decodeOutboxRow(_ statement: OpaquePointer) throws -> OutboxOp {
        guard let opIdString = columnText(statement, index: 0),
            let opId = UUID(uuidString: opIdString),
            let entityType = columnText(statement, index: 1),
            let entityIdString = columnText(statement, index: 2),
            let entityId = UUID(uuidString: entityIdString),
            let opKindRaw = columnText(statement, index: 4),
            let opKind = OutboxOpKind(rawValue: opKindRaw),
            let payloadJson = columnText(statement, index: 5),
            let stateRaw = columnText(statement, index: 6),
            let state = OutboxOpState(rawValue: stateRaw)
        else {
            throw StorageError.queryFailed("Malformed outbox_ops row")
        }
        return OutboxOp(
            opId: opId,
            entityType: entityType,
            entityId: entityId,
            baseRev: Int(sqlite3_column_int(statement, 3)),
            opKind: opKind,
            payloadJson: payloadJson,
            state: state,
            attemptCount: Int(sqlite3_column_int(statement, 7)),
            createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 8)),
            updatedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 9))
        )
    }
}
