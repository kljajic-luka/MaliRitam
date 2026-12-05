import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    static let zajednoEnabledMetadataKey = "zajedno.enabled"

    static func readZajednoEnabledSync(_ database: OpaquePointer) throws -> Bool {
        let query = "SELECT value FROM sync_metadata WHERE key = ? LIMIT 1;"
        var statement: OpaquePointer?
        let prepCode = sqlite3_prepare_v2(database, query, -1, &statement, nil)
        guard prepCode == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        let bindCode = sqlite3_bind_text(
            statement,
            1,
            zajednoEnabledMetadataKey,
            -1,
            Self.transientDestructor
        )
        guard bindCode == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_text failed (\(bindCode))")
        }
        guard sqlite3_step(statement) == SQLITE_ROW,
            let textPointer = sqlite3_column_text(statement, 0)
        else {
            return false
        }
        return String(cString: textPointer) == "1"
    }

    public func loadSyncMetadataValue(forKey key: String) async throws -> String? {
        try loadSyncMetadataValueSync(forKey: key)
    }

    public func saveSyncMetadataValue(_ value: String, forKey key: String, at now: Date) async throws {
        try withTransaction {
            try saveSyncMetadataValueSync(value, forKey: key, at: now)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func deleteSyncMetadataValue(forKey key: String) async throws {
        try withTransaction {
            try deleteSyncMetadataValueSync(forKey: key)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func deleteSyncMetadataValues(withPrefix prefix: String) async throws {
        try withTransaction {
            try deleteSyncMetadataValuesSync(withPrefix: prefix)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    func loadSyncMetadataValueSync(forKey key: String) throws -> String? {
        let query = "SELECT value FROM sync_metadata WHERE key = ? LIMIT 1;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(key, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { columnText($0, index: 0) ?? "" }
    }

    func saveSyncMetadataValueSync(_ value: String, forKey key: String, at now: Date) throws {
        let query = """
            INSERT INTO sync_metadata (key, value, updated_at_utc)
            VALUES (?, ?, ?)
            ON CONFLICT(key) DO UPDATE SET
                value = excluded.value,
                updated_at_utc = excluded.updated_at_utc;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(key, at: 1, stmt: statement)
        try bindText(value, at: 2, stmt: statement)
        try bindDouble(now.timeIntervalSince1970, at: 3, stmt: statement)
        try stepDone(statement)
    }

    func deleteSyncMetadataValueSync(forKey key: String) throws {
        let query = "DELETE FROM sync_metadata WHERE key = ?;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(key, at: 1, stmt: statement)
        try stepDone(statement)
    }

    func deleteSyncMetadataValuesSync(withPrefix prefix: String) throws {
        guard !prefix.isEmpty else { return }
        let query = "DELETE FROM sync_metadata WHERE substr(key, 1, ?) = ?;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindInt(prefix.unicodeScalars.count, at: 1, stmt: statement)
        try bindText(prefix, at: 2, stmt: statement)
        try stepDone(statement)
    }
}
