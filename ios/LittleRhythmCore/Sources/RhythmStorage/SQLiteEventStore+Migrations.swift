import Foundation
import RhythmDomain
import RhythmSharedBridge

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    static func migrateIfNeeded(
        _ database: OpaquePointer,
        databaseURL: URL? = nil,
        applyFileProtection: Bool = false
    ) throws {
        let version = try readUserVersion(database)
        if version == currentSchemaVersion {
            return
        }
        if version > currentSchemaVersion {
            let error = StorageError.migrationFailed(
                version: version,
                detail: "Unsupported newer schema version \(version)"
            )
            CoreDiagnosticsLog.migrationFailed(targetVersion: version, error: error)
            throw error
        }

        if let databaseURL, version > 0 {
            try createPreMigrationSnapshot(
                from: database,
                databaseURL: databaseURL,
                fromVersion: version,
                applyFileProtection: applyFileProtection,
                excludeFromBackup: DeviceBackupFileRole.preMigrationSnapshot.isExcludedFromBackup
            )
        }

        let nowSeconds = Date().timeIntervalSince1970
        if version == 0 {
            try migrateFreshDatabase(database, timestamp: nowSeconds)
        } else {
            if version == 1 {
                try migrateV1ToV2(database, timestamp: nowSeconds)
            }
            if version <= 2 {
                try migrateV2ToV3(database)
            }
        }
        CoreDiagnosticsLog.migrationCompleted(fromVersion: version, toVersion: currentSchemaVersion)
    }

    private static func migrateFreshDatabase(
        _ database: OpaquePointer,
        timestamp: Double
    ) throws {
        try executeRaw("BEGIN IMMEDIATE;", on: database)
        do {
            try executeRaw(v2TablesDDL, on: database)
            try insertDefaultBaby(on: database, nickname: nil, timestamp: timestamp)
            try checkForeignKeys(on: database)
            try executeRaw("PRAGMA user_version = 3;", on: database)
            try executeRaw("COMMIT;", on: database)
        } catch {
            try? executeRaw("ROLLBACK;", on: database)
            throw StorageError.migrationFailed(version: 3, detail: "\(error)")
        }
    }

    private static func migrateV1ToV2(
        _ database: OpaquePointer,
        timestamp: Double
    ) throws {
        // PRAGMA foreign_keys must be changed outside of a transaction in SQLite.
        try executeRaw("PRAGMA foreign_keys = OFF;", on: database)
        defer { try? executeRaw("PRAGMA foreign_keys = ON;", on: database) }

        try executeRaw("BEGIN IMMEDIATE;", on: database)
        do {
            let extractedNickname = try migrateV1Preferences(on: database, timestamp: timestamp)
            try executeRaw(v1ToV2BabiesDDL, on: database)
            try insertDefaultBaby(on: database, nickname: extractedNickname, timestamp: timestamp)

            try migrateV1EventsTable(on: database)
            try migrateV1SleepDraftTable(on: database)

            try executeRaw(v2TablesDDL, on: database)
            try checkForeignKeys(on: database)
            try executeRaw("PRAGMA user_version = 2;", on: database)
            try executeRaw("COMMIT;", on: database)
        } catch {
            try? executeRaw("ROLLBACK;", on: database)
            throw StorageError.migrationFailed(version: 2, detail: "\(error)")
        }
    }

    private static func migrateV2ToV3(_ database: OpaquePointer) throws {
        try executeRaw("BEGIN IMMEDIATE;", on: database)
        do {
            try addColumnIfMissing(
                table: "active_sleep_draft",
                column: "boot_session_id",
                definition: "TEXT",
                on: database
            )
            try addColumnIfMissing(
                table: "active_sleep_draft",
                column: "started_monotonic_sec",
                definition: "REAL",
                on: database
            )
            try addColumnIfMissing(
                table: "active_feed_draft",
                column: "boot_session_id",
                definition: "TEXT",
                on: database
            )
            try addColumnIfMissing(
                table: "active_feed_draft",
                column: "last_resumed_monotonic_sec",
                definition: "REAL",
                on: database
            )
            try checkForeignKeys(on: database)
            try executeRaw("PRAGMA user_version = 3;", on: database)
            try executeRaw("COMMIT;", on: database)
        } catch {
            try? executeRaw("ROLLBACK;", on: database)
            throw StorageError.migrationFailed(version: 3, detail: "\(error)")
        }
    }

    private static func addColumnIfMissing(
        table: String,
        column: String,
        definition: String,
        on database: OpaquePointer
    ) throws {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(database, "PRAGMA table_info(\(table));", -1, &stmt, nil) == SQLITE_OK,
            let stmt
        else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(stmt) }
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let namePtr = sqlite3_column_text(stmt, 1), String(cString: namePtr) == column {
                return
            }
        }
        try executeRaw("ALTER TABLE \(table) ADD COLUMN \(column) \(definition);", on: database)
    }

    private static func migrateV1Preferences(
        on database: OpaquePointer,
        timestamp: Double
    ) throws -> String? {
        guard var prefs = try readV1PreferencesIfPresent(on: database) else {
            return nil
        }
        let extractedNickname: String?
        if let rawNickname = prefs.optionalBabyNickname?.trimmingCharacters(in: .whitespacesAndNewlines),
            !rawNickname.isEmpty
        {
            let truncated = String(rawNickname.prefix(EventValidator.maxNicknameLength))
            prefs.optionalBabyNickname = truncated
            extractedNickname = truncated
        } else {
            prefs.optionalBabyNickname = nil
            extractedNickname = nil
        }
        prefs.activeBabyId = BabyProfile.defaultBabyId
        try writePreferencesStatic(prefs, on: database, timestamp: timestamp)
        return extractedNickname
    }

    private static func migrateV1EventsTable(on database: OpaquePointer) throws {
        try executeRaw(v1ToV2EventsTableDDL, on: database)
        try executeSingleBoundText(
            v1ToV2CopyEventsSQL,
            value: BabyProfile.defaultBabyId.uuidString,
            on: database
        )
        try executeRaw(v1ToV2EventsSwapDDL, on: database)
    }

    private static func migrateV1SleepDraftTable(on database: OpaquePointer) throws {
        try executeRaw(v1ToV2SleepDraftTableDDL, on: database)
        try executeSingleBoundText(
            v1ToV2CopySleepDraftSQL,
            value: BabyProfile.defaultBabyId.uuidString,
            on: database
        )
        let swapSQL = """
            DROP TABLE active_sleep_draft;
            ALTER TABLE active_sleep_draft_v2 RENAME TO active_sleep_draft;
            """
        try executeRaw(swapSQL, on: database)
    }

    private static func insertDefaultBaby(
        on database: OpaquePointer,
        nickname: String?,
        timestamp: Double
    ) throws {
        let query = """
            INSERT OR IGNORE INTO babies (
                id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
                created_at_utc, updated_at_utc, archived_at_utc
            ) VALUES (?, ?, NULL, NULL, 'combo', 'ml', ?, ?, NULL);
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_text(statement, 1, BabyProfile.defaultBabyId.uuidString, -1, transientDestructor)
        if let nickname {
            sqlite3_bind_text(statement, 2, nickname, -1, transientDestructor)
        } else {
            sqlite3_bind_null(statement, 2)
        }
        sqlite3_bind_double(statement, 3, timestamp)
        sqlite3_bind_double(statement, 4, timestamp)
        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
    }

    private static func readV1PreferencesIfPresent(on database: OpaquePointer) throws -> UserPreferences? {
        let query = "SELECT payload_json FROM preferences WHERE singleton_id = 1 LIMIT 1;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        let resultCode = sqlite3_step(statement)
        if resultCode == SQLITE_ROW {
            guard sqlite3_column_type(statement, 0) != SQLITE_NULL,
                let textPointer = sqlite3_column_text(statement, 0),
                let data = String(cString: textPointer).data(using: .utf8)
            else {
                return nil
            }
            return try JSONDecoder().decode(UserPreferences.self, from: data)
        } else if resultCode == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
    }

    private static func writePreferencesStatic(
        _ prefs: UserPreferences,
        on database: OpaquePointer,
        timestamp: Double
    ) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(prefs)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Failed to encode preferences UTF-8")
        }
        let query = """
            INSERT INTO preferences (singleton_id, payload_json, updated_at_utc)
            VALUES (1, ?, ?)
            ON CONFLICT(singleton_id) DO UPDATE SET
                payload_json = excluded.payload_json,
                updated_at_utc = excluded.updated_at_utc;
            """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_text(statement, 1, jsonString, -1, transientDestructor)
        sqlite3_bind_double(statement, 2, timestamp)
        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
    }

    private static func executeSingleBoundText(
        _ query: String,
        value: String,
        on database: OpaquePointer
    ) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_text(statement, 1, value, -1, transientDestructor)
        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(database)))
        }
    }
}
