import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func saveNewEvent(_ event: BabyEvent) async throws {
        try withTransaction {
            try insertEventRow(event)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "event",
                    entityId: event.id,
                    baseRevision: event.revision,
                    opKind: .upsert,
                    payload: event,
                    timestamp: event.updatedAtUtc
                )
            )
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func updateEvent(_ event: BabyEvent) async throws -> BabyEvent {
        let updated = try withTransaction {
            guard let existing = try fetchEventSync(id: event.id, includeDeleted: false) else {
                throw StorageError.eventNotFound(event.id)
            }
            var next = event
            next.revision = existing.revision + 1
            next.deletedAtUtc = nil

            try updateEventRow(next)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "event",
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

    public func softDeleteEvent(id: UUID, at deletedAt: Date) async throws -> BabyEvent {
        let deleted = try withTransaction {
            guard var existing = try fetchEventSync(id: id, includeDeleted: false) else {
                throw StorageError.eventNotFound(id)
            }
            let baseRevision = existing.revision
            existing.deletedAtUtc = deletedAt
            existing.updatedAtUtc = deletedAt
            existing.revision = baseRevision + 1

            let query = """
                UPDATE events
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

            guard try changesCount() == 1 else {
                throw StorageError.eventNotFound(id)
            }
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "event",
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

    public func restoreEvent(id: UUID, at restoredAt: Date) async throws -> BabyEvent {
        let restored = try withTransaction {
            guard var existing = try fetchEventSync(id: id, includeDeleted: true) else {
                throw StorageError.eventNotFound(id)
            }
            if existing.deletedAtUtc == nil {
                return existing
            }
            let baseRevision = existing.revision
            existing.deletedAtUtc = nil
            existing.updatedAtUtc = restoredAt
            existing.revision = baseRevision + 1

            let query = """
                UPDATE events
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
                    entityType: "event",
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

    public func fetchActiveEvents(
        kind: EventKind? = nil,
        from startDate: Date? = nil,
        to endDate: Date? = nil
    ) async throws -> [BabyEvent] {
        try await fetchActiveEvents(babyId: nil, kind: kind, from: startDate, to: endDate)
    }

    public func fetchActiveEvents(
        babyId: UUID? = nil,
        kind: EventKind? = nil,
        from startDate: Date? = nil,
        to endDate: Date? = nil
    ) async throws -> [BabyEvent] {
        var clauses = ["deleted_at_utc IS NULL"]
        if babyId != nil { clauses.append("baby_id = ?") }
        if kind != nil { clauses.append("kind = ?") }
        if startDate != nil { clauses.append("occurred_at_utc >= ?") }
        if endDate != nil { clauses.append("occurred_at_utc <= ?") }

        let query = """
            SELECT \(Self.eventSelectColumns)
            FROM events
            WHERE \(clauses.joined(separator: " AND "))
            ORDER BY occurred_at_utc DESC, id DESC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }

        var bindIndex: Int32 = 1
        if let babyId {
            try bindText(babyId.uuidString, at: bindIndex, stmt: statement)
            bindIndex += 1
        }
        if let kind {
            try bindText(kind.rawValue, at: bindIndex, stmt: statement)
            bindIndex += 1
        }
        if let startDate {
            try bindDouble(startDate.timeIntervalSince1970, at: bindIndex, stmt: statement)
            bindIndex += 1
        }
        if let endDate {
            try bindDouble(endDate.timeIntervalSince1970, at: bindIndex, stmt: statement)
        }

        return try collectRows(statement) { try decodeEventRow($0) }
    }

    public func fetchAllEvents(includeDeleted: Bool = false) async throws -> [BabyEvent] {
        let whereClause = includeDeleted ? "" : "WHERE deleted_at_utc IS NULL"
        let query = """
            SELECT \(Self.eventSelectColumns)
            FROM events
            \(whereClause)
            ORDER BY occurred_at_utc DESC, id DESC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        return try collectRows(statement) { try decodeEventRow($0) }
    }

    public func fetchEvent(id: UUID, includeDeleted: Bool = false) async throws -> BabyEvent? {
        try fetchEventSync(id: id, includeDeleted: includeDeleted)
    }

    public func fetchEvent(
        byLegacySourceId legacySourceId: String,
        babyId: UUID
    ) async throws -> BabyEvent? {
        let query = """
            SELECT \(Self.eventSelectColumns)
            FROM events
            WHERE baby_id = ? AND legacy_source_id = ?
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(babyId.uuidString, at: 1, stmt: statement)
        try bindText(legacySourceId, at: 2, stmt: statement)
        return try fetchSingleRow(statement) { try decodeEventRow($0) }
    }

    public func fetchLatestEvent(kind: EventKind) async throws -> BabyEvent? {
        let query = """
            SELECT \(Self.eventSelectColumns)
            FROM events
            WHERE deleted_at_utc IS NULL AND kind = ?
            ORDER BY occurred_at_utc DESC, id DESC
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(kind.rawValue, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { try decodeEventRow($0) }
    }

    public func fetchLatestBreastSide() async throws -> BreastSideMemory? {
        let query = """
            SELECT breast_side, occurred_at_utc, entered_tz, entered_offset_sec
            FROM events
            WHERE deleted_at_utc IS NULL
              AND kind = 'feed'
              AND feed_method = 'breast'
              AND breast_side IS NOT NULL
            ORDER BY occurred_at_utc DESC, id DESC
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        return try fetchSingleRow(statement) { row in
            guard let sideRaw = columnText(row, index: 0),
                let side = BreastSide(rawValue: sideRaw),
                let timeZoneId = columnText(row, index: 2)
            else {
                throw StorageError.queryFailed("Malformed breast side row")
            }
            let occurredAt = Date(timeIntervalSince1970: sqlite3_column_double(row, 1))
            let offsetSeconds = Int(sqlite3_column_int(row, 3))
            return BreastSideMemory(
                side: side,
                occurredAtUtc: occurredAt,
                enteredTimeZoneId: timeZoneId,
                enteredUtcOffsetSeconds: offsetSeconds
            )
        }
    }
}
// Scratch line for the Fast lane 02 proof.
