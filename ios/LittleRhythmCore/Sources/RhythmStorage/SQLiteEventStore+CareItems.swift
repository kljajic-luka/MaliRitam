import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    static let careItemColumns = """
        id, baby_id, name, category, action_verb, pediatrician_note,
        is_pinned, is_archived, template_key, created_at_utc, updated_at_utc, revision
        """

    public func fetchCareItems(
        babyId: UUID,
        includeArchived: Bool = false
    ) async throws -> [CareItem] {
        var clauses = ["baby_id = ?"]
        if !includeArchived {
            clauses.append("is_archived = 0")
        }
        let query = """
            SELECT \(Self.careItemColumns)
            FROM care_items
            WHERE \(clauses.joined(separator: " AND "))
            ORDER BY is_pinned DESC, updated_at_utc DESC, id ASC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(babyId.uuidString, at: 1, stmt: statement)
        return try collectRows(statement) { try decodeCareItemRow($0) }
    }

    public func fetchCareItem(id: UUID) async throws -> CareItem? {
        try fetchCareItemSync(id: id)
    }

    public func saveCareItem(_ item: CareItem) async throws -> CareItem {
        try withTransaction {
            try insertCareItemSync(item)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "care_item",
                    entityId: item.id,
                    baseRevision: item.revision,
                    opKind: .upsert,
                    payload: item,
                    timestamp: item.updatedAtUtc
                )
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return item
    }

    public func updateCareItem(_ item: CareItem) async throws -> CareItem {
        let updated = try withTransaction {
            guard let existing = try fetchCareItemSync(id: item.id) else {
                throw StorageError.careItemNotFound(item.id)
            }
            var next = item
            next.revision = existing.revision + 1
            try updateCareItemRowSync(next)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "care_item",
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

    func fetchCareItemSync(id: UUID) throws -> CareItem? {
        let query = """
            SELECT \(Self.careItemColumns)
            FROM care_items
            WHERE id = ?
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(id.uuidString, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { try decodeCareItemRow($0) }
    }

    func insertCareItemSync(_ item: CareItem) throws {
        let query = """
            INSERT INTO care_items (
                id, baby_id, name, category, action_verb, pediatrician_note,
                is_pinned, is_archived, template_key, created_at_utc, updated_at_utc, revision
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(item.id.uuidString, at: 1, stmt: statement)
        try bindText(item.babyId.uuidString, at: 2, stmt: statement)
        try bindText(item.name, at: 3, stmt: statement)
        try bindOptionalText(item.category?.rawValue, at: 4, stmt: statement)
        try bindText(item.actionVerb.rawValue, at: 5, stmt: statement)
        try bindOptionalText(item.pediatricianNote, at: 6, stmt: statement)
        try bindInt(item.isPinned ? 1 : 0, at: 7, stmt: statement)
        try bindInt(item.isArchived ? 1 : 0, at: 8, stmt: statement)
        try bindOptionalText(item.templateKey?.rawValue, at: 9, stmt: statement)
        try bindDouble(item.createdAtUtc.timeIntervalSince1970, at: 10, stmt: statement)
        try bindDouble(item.updatedAtUtc.timeIntervalSince1970, at: 11, stmt: statement)
        try bindInt(item.revision, at: 12, stmt: statement)
        try stepDone(statement)
    }

    func updateCareItemRowSync(_ item: CareItem) throws {
        let query = """
            UPDATE care_items
            SET name = ?, category = ?, action_verb = ?, pediatrician_note = ?,
                is_pinned = ?, is_archived = ?, template_key = ?,
                updated_at_utc = ?, revision = ?
            WHERE id = ?;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(item.name, at: 1, stmt: statement)
        try bindOptionalText(item.category?.rawValue, at: 2, stmt: statement)
        try bindText(item.actionVerb.rawValue, at: 3, stmt: statement)
        try bindOptionalText(item.pediatricianNote, at: 4, stmt: statement)
        try bindInt(item.isPinned ? 1 : 0, at: 5, stmt: statement)
        try bindInt(item.isArchived ? 1 : 0, at: 6, stmt: statement)
        try bindOptionalText(item.templateKey?.rawValue, at: 7, stmt: statement)
        try bindDouble(item.updatedAtUtc.timeIntervalSince1970, at: 8, stmt: statement)
        try bindInt(item.revision, at: 9, stmt: statement)
        try bindText(item.id.uuidString, at: 10, stmt: statement)
        try stepDone(statement)
    }

    func decodeCareItemRow(_ statement: OpaquePointer) throws -> CareItem {
        guard let idString = columnText(statement, index: 0),
            let id = UUID(uuidString: idString),
            let babyIdString = columnText(statement, index: 1),
            let babyId = UUID(uuidString: babyIdString),
            let name = columnText(statement, index: 2),
            let verbRaw = columnText(statement, index: 4),
            let verb = CareActionVerb(rawValue: verbRaw)
        else {
            throw StorageError.queryFailed("Malformed care_items row")
        }
        return CareItem(
            id: id,
            babyId: babyId,
            name: name,
            category: columnText(statement, index: 3).flatMap(CareCategory.init(rawValue:)),
            actionVerb: verb,
            pediatricianNote: columnText(statement, index: 5),
            isPinned: sqlite3_column_int(statement, 6) != 0,
            isArchived: sqlite3_column_int(statement, 7) != 0,
            templateKey: columnText(statement, index: 8).flatMap(CareTemplateKey.init(rawValue:)),
            createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 9)),
            updatedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 10)),
            revision: Int(sqlite3_column_int(statement, 11))
        )
    }
}
