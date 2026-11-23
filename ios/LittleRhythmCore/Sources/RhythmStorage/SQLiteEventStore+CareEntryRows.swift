import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    static let careEntryColumns = """
        id, baby_id, item_id, item_name_snapshot, category_snapshot, action_verb,
        recorded_at_utc, entered_tz, entered_offset_sec, logged_by_name, note,
        idempotency_key, created_at_utc, updated_at_utc, deleted_at_utc, revision,
        origin_device_id, legacy_source_id
        """

    func fetchCareEntrySync(id: UUID, includeDeleted: Bool) throws -> CareEntry? {
        let filter = includeDeleted ? "" : "AND deleted_at_utc IS NULL"
        let query = """
            SELECT \(Self.careEntryColumns)
            FROM care_entries
            WHERE id = ? \(filter)
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(id.uuidString, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { try decodeCareEntryRow($0) }
    }

    func careEntryExistsByIdempotencyKeySync(_ key: String) throws -> Bool {
        let query = "SELECT 1 FROM care_entries WHERE idempotency_key = ? LIMIT 1;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(key, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { _ in true } ?? false
    }

    func insertCareEntrySync(_ entry: CareEntry) throws {
        let query = """
            INSERT INTO care_entries (
                id, baby_id, item_id, item_name_snapshot, category_snapshot, action_verb,
                recorded_at_utc, entered_tz, entered_offset_sec, logged_by_name, note,
                idempotency_key, created_at_utc, updated_at_utc, deleted_at_utc, revision,
                origin_device_id, legacy_source_id
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(entry.id.uuidString, at: 1, stmt: statement)
        try bindText(entry.babyId.uuidString, at: 2, stmt: statement)
        try bindText(entry.itemId.uuidString, at: 3, stmt: statement)
        try bindCareEntryContentColumns(entry, startingAt: 4, stmt: statement)
        try bindText(entry.idempotencyKey, at: 12, stmt: statement)
        try bindDouble(entry.createdAtUtc.timeIntervalSince1970, at: 13, stmt: statement)
        try bindDouble(entry.updatedAtUtc.timeIntervalSince1970, at: 14, stmt: statement)
        try bindOptionalDouble(entry.deletedAtUtc?.timeIntervalSince1970, at: 15, stmt: statement)
        try bindInt(entry.revision, at: 16, stmt: statement)
        try bindOptionalText(entry.originDeviceId, at: 17, stmt: statement)
        try bindOptionalText(entry.legacySourceId, at: 18, stmt: statement)
        try stepDone(statement)
    }

    func updateActiveCareEntryRowSync(_ entry: CareEntry) throws {
        let query = """
            UPDATE care_entries
            SET item_name_snapshot = ?, category_snapshot = ?, action_verb = ?,
                recorded_at_utc = ?, entered_tz = ?, entered_offset_sec = ?,
                logged_by_name = ?, note = ?, updated_at_utc = ?, revision = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindCareEntryContentColumns(entry, startingAt: 1, stmt: statement)
        try bindDouble(entry.updatedAtUtc.timeIntervalSince1970, at: 9, stmt: statement)
        try bindInt(entry.revision, at: 10, stmt: statement)
        try bindText(entry.id.uuidString, at: 11, stmt: statement)
        try stepDone(statement)
        guard try changesCount() == 1 else {
            throw StorageError.careEntryNotFound(entry.id)
        }
    }

    func upsertCareEntryRowSync(_ entry: CareEntry) throws {
        let query = """
            UPDATE care_entries
            SET baby_id = ?, item_id = ?, item_name_snapshot = ?, category_snapshot = ?,
                action_verb = ?, recorded_at_utc = ?, entered_tz = ?, entered_offset_sec = ?,
                logged_by_name = ?, note = ?, updated_at_utc = ?, deleted_at_utc = ?,
                revision = ?, origin_device_id = ?, legacy_source_id = ?
            WHERE id = ?;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(entry.babyId.uuidString, at: 1, stmt: statement)
        try bindText(entry.itemId.uuidString, at: 2, stmt: statement)
        try bindCareEntryContentColumns(entry, startingAt: 3, stmt: statement)
        try bindDouble(entry.updatedAtUtc.timeIntervalSince1970, at: 11, stmt: statement)
        try bindOptionalDouble(entry.deletedAtUtc?.timeIntervalSince1970, at: 12, stmt: statement)
        try bindInt(entry.revision, at: 13, stmt: statement)
        try bindOptionalText(entry.originDeviceId, at: 14, stmt: statement)
        try bindOptionalText(entry.legacySourceId, at: 15, stmt: statement)
        try bindText(entry.id.uuidString, at: 16, stmt: statement)
        try stepDone(statement)
    }

    private func bindCareEntryContentColumns(
        _ entry: CareEntry,
        startingAt offset: Int32,
        stmt statement: OpaquePointer
    ) throws {
        try bindText(entry.itemNameSnapshot, at: offset, stmt: statement)
        try bindOptionalText(entry.categorySnapshot?.rawValue, at: offset + 1, stmt: statement)
        try bindText(entry.actionVerb.rawValue, at: offset + 2, stmt: statement)
        try bindDouble(entry.recordedAtUtc.timeIntervalSince1970, at: offset + 3, stmt: statement)
        try bindText(entry.enteredTimeZoneId, at: offset + 4, stmt: statement)
        try bindInt(entry.enteredUtcOffsetSeconds, at: offset + 5, stmt: statement)
        try bindOptionalText(entry.loggedByName, at: offset + 6, stmt: statement)
        try bindOptionalText(entry.note, at: offset + 7, stmt: statement)
    }

    func decodeCareEntryRow(_ statement: OpaquePointer) throws -> CareEntry {
        guard let idString = columnText(statement, index: 0),
            let id = UUID(uuidString: idString),
            let babyIdString = columnText(statement, index: 1),
            let babyId = UUID(uuidString: babyIdString),
            let itemIdString = columnText(statement, index: 2),
            let itemId = UUID(uuidString: itemIdString),
            let itemName = columnText(statement, index: 3),
            let verbRaw = columnText(statement, index: 5),
            let verb = CareActionVerb(rawValue: verbRaw),
            let timeZoneId = columnText(statement, index: 7),
            let idempotencyKey = columnText(statement, index: 11)
        else {
            throw StorageError.queryFailed("Malformed care_entries row")
        }

        let deletedAt = columnOptionalDouble(statement, index: 14).map {
            Date(timeIntervalSince1970: $0)
        }
        return CareEntry(
            id: id,
            babyId: babyId,
            itemId: itemId,
            itemNameSnapshot: itemName,
            categorySnapshot: columnText(statement, index: 4).flatMap(CareCategory.init(rawValue:)),
            actionVerb: verb,
            recordedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 6)),
            enteredTimeZoneId: timeZoneId,
            enteredUtcOffsetSeconds: Int(sqlite3_column_int(statement, 8)),
            loggedByName: columnText(statement, index: 9),
            note: columnText(statement, index: 10),
            idempotencyKey: idempotencyKey,
            createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 12)),
            updatedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 13)),
            deletedAtUtc: deletedAt,
            revision: Int(sqlite3_column_int(statement, 15)),
            originDeviceId: columnText(statement, index: 16),
            legacySourceId: columnText(statement, index: 17)
        )
    }
}
