import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

/// Active-connection SQLite durability settings queried directly from a live handle.
public struct SQLiteDurabilityStatus: Equatable, Sendable {
    public let journalMode: String
    public let synchronousMode: Int

    public init(journalMode: String, synchronousMode: Int) {
        self.journalMode = journalMode
        self.synchronousMode = synchronousMode
    }
}

extension SQLiteEventStore {
    static func configureConnection(_ database: OpaquePointer) throws {
        try executeRaw("PRAGMA journal_mode = WAL;", on: database)
        try executeRaw("PRAGMA synchronous = FULL;", on: database)
        try executeRaw("PRAGMA foreign_keys = ON;", on: database)
        try executeRaw("PRAGMA busy_timeout = 5000;", on: database)
    }

    static func readUserVersion(_ database: OpaquePointer) throws -> Int {
        var statement: OpaquePointer?
        let prepCode = sqlite3_prepare_v2(database, "PRAGMA user_version;", -1, &statement, nil)
        guard prepCode == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        return Int(sqlite3_column_int(statement, 0))
    }

    static func readSingleIntPragma(_ pragmaSQL: String, on database: OpaquePointer) throws -> Int {
        var statement: OpaquePointer?
        let prepCode = sqlite3_prepare_v2(database, pragmaSQL, -1, &statement, nil)
        guard prepCode == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        return Int(sqlite3_column_int(statement, 0))
    }

    static func readSingleTextPragma(_ pragmaSQL: String, on database: OpaquePointer) throws -> String {
        var statement: OpaquePointer?
        let prepCode = sqlite3_prepare_v2(database, pragmaSQL, -1, &statement, nil)
        guard prepCode == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW, let textPointer = sqlite3_column_text(statement, 0) else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        return String(cString: textPointer)
    }

    static func checkForeignKeys(on database: OpaquePointer) throws {
        var statement: OpaquePointer?
        let prepCode = sqlite3_prepare_v2(database, "PRAGMA foreign_key_check;", -1, &statement, nil)
        guard prepCode == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        let stepCode = sqlite3_step(statement)
        if stepCode == SQLITE_ROW {
            throw StorageError.migrationFailed(
                version: 2,
                detail: "PRAGMA foreign_key_check failed during migration"
            )
        } else if stepCode != SQLITE_DONE {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
    }

    static func ensurePrivateParentDirectory(
        for databaseURL: URL,
        applyFileProtection: Bool,
        excludeFromBackup: Bool = false
    ) throws {
        let directoryURL = databaseURL.deletingLastPathComponent()
        var attributes: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        if applyFileProtection {
            attributes[.protectionKey] = FileProtectionType.complete
        }
        #else
        _ = applyFileProtection
        #endif
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true,
            attributes: attributes
        )
        try? FileManager.default.setAttributes(
            [.posixPermissions: 0o700],
            ofItemAtPath: directoryURL.path
        )
        // A parent directory flagged excluded keeps everything inside it out of device backup regardless of the
        // per-file flags, so a legacy (pre-S4) directory flag is cleared unconditionally and verified (ADR-032).
        if !excludeFromBackup {
            clearBackupExclusion(at: directoryURL, role: "directory", skipIfAlreadyClear: false)
        }
    }

    static func applySecurityAttributes(
        to databaseURL: URL,
        applyFileProtection: Bool,
        excludeFromBackup: Bool
    ) throws {
        let sidecars = [
            databaseURL,
            URL(fileURLWithPath: databaseURL.path + "-wal"),
            URL(fileURLWithPath: databaseURL.path + "-shm"),
        ]

        for (index, fileURL) in sidecars.enumerated() {
            let exists = FileManager.default.fileExists(atPath: fileURL.path)
            if !exists {
                if index == 0 {
                    throw StorageError.openFailed("Database file missing at \(fileURL.path)")
                }
                continue
            }

            try applyBackupPolicy(to: fileURL, excludeFromBackup: excludeFromBackup)
            try applyCompleteFileProtection(to: fileURL, applyFileProtection: applyFileProtection)
        }

        // Re-check the parent directory on every reapply (open and each write) so a directory flag that was not
        // cleared earlier, or that reappears, heals on the next write instead of silently excluding the database.
        if !excludeFromBackup {
            clearBackupExclusion(
                at: databaseURL.deletingLastPathComponent(), role: "directory", skipIfAlreadyClear: true
            )
        }
    }

    private static func applyBackupPolicy(
        to fileURL: URL,
        excludeFromBackup: Bool
    ) throws {
        #if canImport(Darwin)
        var targetURL = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = excludeFromBackup
        do {
            try targetURL.setResourceValues(values)
        } catch {
            throw StorageError.backupExclusionFailed(error.localizedDescription)
        }
        // Read the flag back: a legacy `true` that survives the write above is retried instead of ignored.
        if !excludeFromBackup {
            clearBackupExclusion(at: fileURL, role: "file", skipIfAlreadyClear: true)
        }
        #else
        _ = (fileURL, excludeFromBackup)
        #endif
    }

    private static func applyCompleteFileProtection(
        to fileURL: URL,
        applyFileProtection: Bool
    ) throws {
        #if os(iOS)
        if applyFileProtection {
            do {
                try FileManager.default.setAttributes(
                    [.protectionKey: FileProtectionType.complete],
                    ofItemAtPath: fileURL.path
                )
            } catch {
                throw StorageError.fileProtectionFailed(error.localizedDescription)
            }
        }
        #else
        _ = (fileURL, applyFileProtection)
        #endif
    }

    func withTransaction<T>(_ body: () throws -> T) throws -> T {
        let database = try requireDatabase()
        try Self.executeRaw("BEGIN IMMEDIATE;", on: database)
        do {
            let result = try body()
            try Self.executeRaw("COMMIT;", on: database)
            return result
        } catch {
            try? Self.executeRaw("ROLLBACK;", on: database)
            throw error
        }
    }

    func executeRaw(_ query: String) throws {
        let database = try requireDatabase()
        try Self.executeRaw(query, on: database)
    }

    func changesCount() throws -> Int {
        let database = try requireDatabase()
        return Int(sqlite3_changes(database))
    }

    static func executeRaw(_ query: String, on database: OpaquePointer) throws {
        var errorMessage: UnsafeMutablePointer<CChar>?
        let resultCode = sqlite3_exec(database, query, nil, nil, &errorMessage)
        if resultCode != SQLITE_OK {
            let detail = errorMessage.map { String(cString: $0) } ?? String(cString: sqlite3_errmsg(database))
            if let errorMessage {
                sqlite3_free(errorMessage)
            }
            throw StorageError.queryFailed(detail)
        }
    }
}
