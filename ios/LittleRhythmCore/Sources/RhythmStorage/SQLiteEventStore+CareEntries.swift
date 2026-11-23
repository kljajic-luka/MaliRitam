import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func fetchCareEntries(
        babyId: UUID,
        itemId: UUID? = nil,
        from startDate: Date? = nil,
        to endDate: Date? = nil,
        includeDeleted: Bool = false
    ) async throws -> [CareEntry] {
        var clauses = ["baby_id = ?"]
        if !includeDeleted { clauses.append("deleted_at_utc IS NULL") }
        if itemId != nil { clauses.append("item_id = ?") }
        if startDate != nil { clauses.append("recorded_at_utc >= ?") }
        if endDate != nil { clauses.append("recorded_at_utc <= ?") }

        let query = """
            SELECT \(Self.careEntryColumns)
            FROM care_entries
            WHERE \(clauses.joined(separator: " AND "))
            ORDER BY recorded_at_utc DESC, id DESC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }

        var bindIndex: Int32 = 1
        try bindText(babyId.uuidString, at: bindIndex, stmt: statement)
        bindIndex += 1
        if let itemId {
            try bindText(itemId.uuidString, at: bindIndex, stmt: statement)
            bindIndex += 1
        }
        if let startDate {
            try bindDouble(startDate.timeIntervalSince1970, at: bindIndex, stmt: statement)
            bindIndex += 1
        }
        if let endDate {
            try bindDouble(endDate.timeIntervalSince1970, at: bindIndex, stmt: statement)
        }
        return try collectRows(statement) { try decodeCareEntryRow($0) }
    }

    public func fetchCareEntry(id: UUID, includeDeleted: Bool = false) async throws -> CareEntry? {
        try fetchCareEntrySync(id: id, includeDeleted: includeDeleted)
    }

    public func fetchLatestCareEntry(babyId: UUID, itemId: UUID) async throws -> CareEntry? {
        let query = """
            SELECT \(Self.careEntryColumns)
            FROM care_entries
            WHERE baby_id = ? AND item_id = ? AND deleted_at_utc IS NULL
            ORDER BY recorded_at_utc DESC, id DESC
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(babyId.uuidString, at: 1, stmt: statement)
        try bindText(itemId.uuidString, at: 2, stmt: statement)
        return try fetchSingleRow(statement) { try decodeCareEntryRow($0) }
    }

    public func saveCareEntry(_ entry: CareEntry) async throws -> CareEntry {
        try withTransaction {
            if try careEntryExistsByIdempotencyKeySync(entry.idempotencyKey) {
                throw StorageError.duplicateCareIdempotencyKey(entry.idempotencyKey)
            }
            try insertCareEntrySync(entry)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "care_entry",
                    entityId: entry.id,
                    baseRevision: entry.revision,
                    opKind: .upsert,
                    payload: entry,
                    timestamp: entry.updatedAtUtc
                )
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return entry
    }

    public func updateCareEntry(_ entry: CareEntry) async throws -> CareEntry {
        let updated = try withTransaction {
            guard let existing = try fetchCareEntrySync(id: entry.id, includeDeleted: false) else {
                throw StorageError.careEntryNotFound(entry.id)
            }
            var next = entry
            next.revision = existing.revision + 1
            next.deletedAtUtc = nil

            try updateActiveCareEntryRowSync(next)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "care_entry",
                    entityId: next.id,
                    baseRevision: existing.revision,
                    opKind: .upsert,
                    payload: next,
                    timestamp: next.updatedAtUtc
                )
            )
            return next
        }
        try reapplySidecarSecurityIfFileBacked()
        return updated
    }

    public func softDeleteCareEntry(id: UUID, at deletedAt: Date) async throws -> CareEntry {
        let deleted = try withTransaction {
            guard var existing = try fetchCareEntrySync(id: id, includeDeleted: false) else {
                throw StorageError.careEntryNotFound(id)
            }
            let baseRevision = existing.revision
            existing.deletedAtUtc = deletedAt
            existing.updatedAtUtc = deletedAt
            existing.revision = baseRevision + 1

            let query = """
                UPDATE care_entries
                SET deleted_at_utc = ?,
                    updated_at_utc = ?,
                    revision = ?
                WHERE id = ? AND deleted_at_utc IS NULL;
                """
            let statement = try prepare(query)
            defer { sqlite3_finalize(statement) }
            try bindDouble(deletedAt.timeIntervalSince1970, at: 1, stmt: statement)
            try bindDouble(deletedAt.timeIntervalSince1970, at: 2, stmt: statement)
            try bindInt(existing.revision, at: 3, stmt: statement)
            try bindText(id.uuidString, at: 4, stmt: statement)
            try stepDone(statement)

            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "care_entry",
                    entityId: existing.id,
                    baseRevision: baseRevision,
                    opKind: .softDelete,
                    payload: existing,
                    timestamp: deletedAt
                )
            )
            return existing
        }
        try reapplySidecarSecurityIfFileBacked()
        return deleted
    }

    public func restoreCareEntry(id: UUID, at restoredAt: Date) async throws -> CareEntry {
        let restored = try withTransaction {
            guard var existing = try fetchCareEntrySync(id: id, includeDeleted: true) else {
                throw StorageError.careEntryNotFound(id)
            }
            if existing.deletedAtUtc == nil {
                return existing
            }
            let baseRevision = existing.revision
            existing.deletedAtUtc = nil
            existing.updatedAtUtc = restoredAt
            existing.revision = baseRevision + 1

            let query = """
                UPDATE care_entries
                SET deleted_at_utc = NULL,
                    updated_at_utc = ?,
                    revision = ?
                WHERE id = ?;
                """
            let statement = try prepare(query)
            defer { sqlite3_finalize(statement) }
            try bindDouble(restoredAt.timeIntervalSince1970, at: 1, stmt: statement)
            try bindInt(existing.revision, at: 2, stmt: statement)
            try bindText(id.uuidString, at: 3, stmt: statement)
            try stepDone(statement)

            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "care_entry",
                    entityId: existing.id,
                    baseRevision: baseRevision,
                    opKind: .restore,
                    payload: existing,
                    timestamp: restoredAt
                )
            )
            return existing
        }
        try reapplySidecarSecurityIfFileBacked()
        return restored
    }
}
