import Foundation

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

private let fixtureSqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

enum FrozenV1MigrationFixture {
    struct SeededV1Snapshot: Sendable {
        let feedBreastId: UUID
        let feedBottleId: UUID
        let diaperBothNyId: UUID
        let sleepCompletedId: UUID
        let deletedTombstoneId: UUID
        let activeSleepDraftId: UUID

        let feedBreastOccurredAt: Date
        let feedBottleOccurredAt: Date
        let diaperBothNyOccurredAt: Date
        let sleepStartAt: Date
        let sleepEndAt: Date
        let tombstoneOccurredAt: Date
        let tombstoneDeletedAt: Date
        let activeSleepStartedAt: Date
        let activeSleepCreatedAt: Date
    }

    /// Exact verbatim v1 SQLite DDL snapshotted from `SQLiteEventStore.swift:682-720`
    /// prior to v2 upgrade.
    static let verbatimV1DDL = """
    CREATE TABLE IF NOT EXISTS events (
        id TEXT PRIMARY KEY NOT NULL,
        kind TEXT NOT NULL CHECK(kind IN ('feed', 'diaper', 'sleep')),
        occurred_at_utc REAL NOT NULL,
        entered_tz TEXT NOT NULL,
        entered_offset_sec INTEGER NOT NULL,
        ended_at_utc REAL,
        feed_method TEXT CHECK(feed_method IS NULL OR feed_method IN ('breast', 'bottle')),
        breast_side TEXT CHECK(breast_side IS NULL OR breast_side IN ('left', 'right', 'both')),
        volume_ml INTEGER,
        diaper_type TEXT CHECK(diaper_type IS NULL OR diaper_type IN ('wet', 'dirty', 'both')),
        created_at_utc REAL NOT NULL,
        updated_at_utc REAL NOT NULL,
        deleted_at_utc REAL,
        revision INTEGER NOT NULL DEFAULT 1
    );

    CREATE INDEX IF NOT EXISTS idx_events_active_order
        ON events (deleted_at_utc, occurred_at_utc DESC, id DESC);

    CREATE INDEX IF NOT EXISTS idx_events_kind_active_order
        ON events (kind, deleted_at_utc, occurred_at_utc DESC, id DESC);

    CREATE TABLE IF NOT EXISTS active_sleep_draft (
        singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
        id TEXT NOT NULL,
        started_at_utc REAL NOT NULL,
        entered_tz TEXT NOT NULL,
        entered_offset_sec INTEGER NOT NULL,
        created_at_utc REAL NOT NULL
    );

    CREATE TABLE IF NOT EXISTS preferences (
        singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
        payload_json TEXT NOT NULL,
        updated_at_utc REAL NOT NULL
    );

    PRAGMA user_version = 1;
    """

    @discardableResult
    static func seedStandardV1Database(at dbURL: URL) throws -> SeededV1Snapshot {
        let db = try openRawDatabase(at: dbURL)
        defer { sqlite3_close_v2(db) }

        try execRaw("PRAGMA journal_mode = WAL;", on: db)
        try execRaw("PRAGMA synchronous = FULL;", on: db)
        try execRaw("PRAGMA foreign_keys = ON;", on: db)
        try execRaw(verbatimV1DDL, on: db)

        let baseTime: TimeInterval = 1_795_200_000 // Fixed deterministic UTC epoch
        let snapshot = SeededV1Snapshot(
            feedBreastId: UUID(uuid: (0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x41, 0x11, 0x81, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x01)),
            feedBottleId: UUID(uuid: (0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x41, 0x11, 0x81, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x02)),
            diaperBothNyId: UUID(uuid: (0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x41, 0x11, 0x81, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x03)),
            sleepCompletedId: UUID(uuid: (0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x41, 0x11, 0x81, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x04)),
            deletedTombstoneId: UUID(uuid: (0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x41, 0x11, 0x81, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x05)),
            activeSleepDraftId: UUID(uuid: (0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x42, 0x22, 0x82, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x01)),
            feedBreastOccurredAt: Date(timeIntervalSince1970: baseTime),
            feedBottleOccurredAt: Date(timeIntervalSince1970: baseTime + 1800),
            diaperBothNyOccurredAt: Date(timeIntervalSince1970: baseTime + 3600),
            sleepStartAt: Date(timeIntervalSince1970: baseTime - 7200),
            sleepEndAt: Date(timeIntervalSince1970: baseTime - 1800),
            tombstoneOccurredAt: Date(timeIntervalSince1970: baseTime - 900),
            tombstoneDeletedAt: Date(timeIntervalSince1970: baseTime + 4200),
            activeSleepStartedAt: Date(timeIntervalSince1970: baseTime + 5400),
            activeSleepCreatedAt: Date(timeIntervalSince1970: baseTime + 5400)
        )

        try insertV1Event(
            db: db,
            id: snapshot.feedBreastId,
            kind: "feed",
            occurredAt: snapshot.feedBreastOccurredAt,
            tz: "Europe/Belgrade",
            offsetSec: 3600,
            endedAt: nil,
            feedMethod: "breast",
            breastSide: "left",
            volumeMl: nil,
            diaperType: nil,
            deletedAt: nil,
            revision: 1
        )
        try insertV1Event(
            db: db,
            id: snapshot.feedBottleId,
            kind: "feed",
            occurredAt: snapshot.feedBottleOccurredAt,
            tz: "Europe/Belgrade",
            offsetSec: 3600,
            endedAt: nil,
            feedMethod: "bottle",
            breastSide: nil,
            volumeMl: 110,
            diaperType: nil,
            deletedAt: nil,
            revision: 2
        )
        try insertV1Event(
            db: db,
            id: snapshot.diaperBothNyId,
            kind: "diaper",
            occurredAt: snapshot.diaperBothNyOccurredAt,
            tz: "America/New_York",
            offsetSec: -18000,
            endedAt: nil,
            feedMethod: nil,
            breastSide: nil,
            volumeMl: nil,
            diaperType: "both",
            deletedAt: nil,
            revision: 1
        )
        try insertV1Event(
            db: db,
            id: snapshot.sleepCompletedId,
            kind: "sleep",
            occurredAt: snapshot.sleepStartAt,
            tz: "Europe/Belgrade",
            offsetSec: 3600,
            endedAt: snapshot.sleepEndAt,
            feedMethod: nil,
            breastSide: nil,
            volumeMl: nil,
            diaperType: nil,
            deletedAt: nil,
            revision: 1
        )
        try insertV1Event(
            db: db,
            id: snapshot.deletedTombstoneId,
            kind: "diaper",
            occurredAt: snapshot.tombstoneOccurredAt,
            tz: "Europe/Belgrade",
            offsetSec: 3600,
            endedAt: nil,
            feedMethod: nil,
            breastSide: nil,
            volumeMl: nil,
            diaperType: "wet",
            deletedAt: snapshot.tombstoneDeletedAt,
            revision: 3
        )

        // Seed active_sleep_draft singleton
        let draftSQL = """
        INSERT INTO active_sleep_draft (
            singleton_id, id, started_at_utc, entered_tz, entered_offset_sec, created_at_utc
        ) VALUES (1, ?, ?, 'Europe/Belgrade', 3600, ?);
        """
        var draftStmt: OpaquePointer?
        try checkSQLite(sqlite3_prepare_v2(db, draftSQL, -1, &draftStmt, nil), db: db)
        defer { sqlite3_finalize(draftStmt) }
        sqlite3_bind_text(draftStmt, 1, snapshot.activeSleepDraftId.uuidString, -1, fixtureSqliteTransient)
        sqlite3_bind_double(draftStmt, 2, snapshot.activeSleepStartedAt.timeIntervalSince1970)
        sqlite3_bind_double(draftStmt, 3, snapshot.activeSleepCreatedAt.timeIntervalSince1970)
        try stepDone(draftStmt, db: db)

        // Seed v1 preferences payload JSON
        let prefsJson = """
        {"autoNightHoursEnabled":true,"hapticsEnabled":false,"hasCompletedOnboarding":true,"includeNicknameInHandoffShare":true,"momNotesEnabled":true,"optionalBabyNickname":"Malo Sunce","preferredLocale":"sr-Latn","sleepLiveActivityEnabled":true,"themePreference":"night"}
        """
        let prefsSQL = """
        INSERT INTO preferences (singleton_id, payload_json, updated_at_utc)
        VALUES (1, ?, ?);
        """
        var prefsStmt: OpaquePointer?
        try checkSQLite(sqlite3_prepare_v2(db, prefsSQL, -1, &prefsStmt, nil), db: db)
        defer { sqlite3_finalize(prefsStmt) }
        sqlite3_bind_text(prefsStmt, 1, prefsJson, -1, fixtureSqliteTransient)
        sqlite3_bind_double(prefsStmt, 2, baseTime)
        try stepDone(prefsStmt, db: db)

        return snapshot
    }

    static func seedMinimalV1Database(
        at dbURL: URL,
        includeBlankNicknamePreferences: Bool = false
    ) throws {
        let db = try openRawDatabase(at: dbURL)
        defer { sqlite3_close_v2(db) }

        try execRaw("PRAGMA journal_mode = WAL;", on: db)
        try execRaw("PRAGMA synchronous = FULL;", on: db)
        try execRaw("PRAGMA foreign_keys = ON;", on: db)
        try execRaw(verbatimV1DDL, on: db)

        if includeBlankNicknamePreferences {
            let prefsJson = """
            {"autoNightHoursEnabled":false,"hapticsEnabled":true,"hasCompletedOnboarding":false,"includeNicknameInHandoffShare":false,"momNotesEnabled":true,"optionalBabyNickname":"   ","preferredLocale":"en","sleepLiveActivityEnabled":false,"themePreference":"system"}
            """
            let sql = "INSERT INTO preferences (singleton_id, payload_json, updated_at_utc) VALUES (1, ?, 1795200000);"
            var stmt: OpaquePointer?
            try checkSQLite(sqlite3_prepare_v2(db, sql, -1, &stmt, nil), db: db)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, prefsJson, -1, fixtureSqliteTransient)
            try stepDone(stmt, db: db)
        }
    }

    static func seedFutureSchemaDatabase(at dbURL: URL, version: Int = 99) throws {
        let db = try openRawDatabase(at: dbURL)
        defer { sqlite3_close_v2(db) }

        try execRaw("PRAGMA journal_mode = WAL;", on: db)
        try execRaw("PRAGMA synchronous = FULL;", on: db)
        try execRaw("""
        CREATE TABLE IF NOT EXISTS future_sentinel (
            id TEXT PRIMARY KEY NOT NULL,
            note TEXT NOT NULL
        );
        INSERT INTO future_sentinel (id, note) VALUES ('sentinel-1', 'must-stay-intact');
        PRAGMA user_version = \(version);
        """, on: db)
    }

    // MARK: - Raw SQLite Helpers

    private static func openRawDatabase(at dbURL: URL) throws -> OpaquePointer {
        let dir = dbURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var handle: OpaquePointer?
        let rc = sqlite3_open_v2(
            dbURL.path,
            &handle,
            SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
            nil
        )
        guard rc == SQLITE_OK, let db = handle else {
            let msg = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "sqlite3_open_v2 failed (\(rc))"
            if let handle { sqlite3_close_v2(handle) }
            throw NSError(domain: "FrozenV1MigrationFixture", code: Int(rc), userInfo: [NSLocalizedDescriptionKey: msg])
        }
        return db
    }

    private static func execRaw(_ sql: String, on db: OpaquePointer) throws {
        var errMsg: UnsafeMutablePointer<CChar>?
        let rc = sqlite3_exec(db, sql, nil, nil, &errMsg)
        if rc != SQLITE_OK {
            let msg = errMsg.map { String(cString: $0) } ?? String(cString: sqlite3_errmsg(db))
            if let errMsg { sqlite3_free(errMsg) }
            throw NSError(domain: "FrozenV1MigrationFixture", code: Int(rc), userInfo: [NSLocalizedDescriptionKey: msg])
        }
    }

    private static func insertV1Event(
        db: OpaquePointer,
        id: UUID,
        kind: String,
        occurredAt: Date,
        tz: String,
        offsetSec: Int,
        endedAt: Date?,
        feedMethod: String?,
        breastSide: String?,
        volumeMl: Int?,
        diaperType: String?,
        deletedAt: Date?,
        revision: Int
    ) throws {
        let sql = """
        INSERT INTO events (
            id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
            ended_at_utc, feed_method, breast_side, volume_ml, diaper_type,
            created_at_utc, updated_at_utc, deleted_at_utc, revision
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        try checkSQLite(sqlite3_prepare_v2(db, sql, -1, &stmt, nil), db: db)
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, id.uuidString, -1, fixtureSqliteTransient)
        sqlite3_bind_text(stmt, 2, kind, -1, fixtureSqliteTransient)
        sqlite3_bind_double(stmt, 3, occurredAt.timeIntervalSince1970)
        sqlite3_bind_text(stmt, 4, tz, -1, fixtureSqliteTransient)
        sqlite3_bind_int(stmt, 5, Int32(offsetSec))

        if let endedAt {
            sqlite3_bind_double(stmt, 6, endedAt.timeIntervalSince1970)
        } else {
            sqlite3_bind_null(stmt, 6)
        }
        if let feedMethod {
            sqlite3_bind_text(stmt, 7, feedMethod, -1, fixtureSqliteTransient)
        } else {
            sqlite3_bind_null(stmt, 7)
        }
        if let breastSide {
            sqlite3_bind_text(stmt, 8, breastSide, -1, fixtureSqliteTransient)
        } else {
            sqlite3_bind_null(stmt, 8)
        }
        if let volumeMl {
            sqlite3_bind_int(stmt, 9, Int32(volumeMl))
        } else {
            sqlite3_bind_null(stmt, 9)
        }
        if let diaperType {
            sqlite3_bind_text(stmt, 10, diaperType, -1, fixtureSqliteTransient)
        } else {
            sqlite3_bind_null(stmt, 10)
        }

        sqlite3_bind_double(stmt, 11, occurredAt.timeIntervalSince1970)
        sqlite3_bind_double(stmt, 12, (deletedAt ?? occurredAt).timeIntervalSince1970)
        if let deletedAt {
            sqlite3_bind_double(stmt, 13, deletedAt.timeIntervalSince1970)
        } else {
            sqlite3_bind_null(stmt, 13)
        }
        sqlite3_bind_int(stmt, 14, Int32(revision))

        try stepDone(stmt, db: db)
    }

    private static func checkSQLite(_ rc: Int32, db: OpaquePointer) throws {
        guard rc == SQLITE_OK else {
            throw NSError(
                domain: "FrozenV1MigrationFixture",
                code: Int(rc),
                userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))]
            )
        }
    }

    private static func stepDone(_ stmt: OpaquePointer?, db: OpaquePointer) throws {
        let rc = sqlite3_step(stmt)
        guard rc == SQLITE_DONE else {
            throw NSError(
                domain: "FrozenV1MigrationFixture",
                code: Int(rc),
                userInfo: [NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))]
            )
        }
    }
}
