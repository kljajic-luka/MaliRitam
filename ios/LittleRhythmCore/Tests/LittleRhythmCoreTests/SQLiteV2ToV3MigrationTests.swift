import Foundation
import Testing

@testable import LittleRhythmCore

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

@Suite("SQLite v2->v3 Monotonic Draft Migration")
struct SQLiteV2ToV3MigrationTests {
    @Test("Frozen v2 database upgrades atomically to v3 with pre-v2 snapshot and wall-clock draft fallback")
    func frozenV2UpgradesToV3WithPreMigrationSnapshot() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let sleepStartedEpoch: Double = 1_795_200_000
        let feedStartedEpoch: Double = 1_795_201_200
        try seedFrozenV2Database(
            at: dbURL,
            sleepStartedEpoch: sleepStartedEpoch,
            feedStartedEpoch: feedStartedEpoch
        )

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            #expect(try await store.schemaVersion() == 3)

            let sleepDraft = try #require(try await store.fetchActiveSleepDraft())
            #expect(sleepDraft.startedAtUtc == Date(timeIntervalSince1970: sleepStartedEpoch))
            #expect(sleepDraft.bootSessionId == nil)
            #expect(sleepDraft.startedMonotonicSeconds == nil)
            let checkNow = Date(timeIntervalSince1970: sleepStartedEpoch + 1800)
            let sample = MonotonicSample(bootSessionId: "boot-v3", continuousSeconds: 500)
            #expect(abs(sleepDraft.elapsedSeconds(at: checkNow, monotonic: sample) - 1800) < 0.01)

            let feedDraft = try #require(try await store.fetchActiveFeedDraft())
            #expect(feedDraft.startedAtUtc == Date(timeIntervalSince1970: feedStartedEpoch))
            #expect(feedDraft.bootSessionId == nil)
            #expect(feedDraft.lastResumedMonotonicSeconds == nil)
            let counts = feedDraft.elapsedSeconds(at: checkNow, monotonic: sample)
            #expect(counts.left == 600)
            #expect(counts.total == 600)
        }

        // Verify PRAGMA integrity_check == "ok" and pre-v2.bak snapshot was created automatically.
        let expectedSnap = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 2)
        let snapshots = SQLiteEventStore.listPreMigrationSnapshots(for: dbURL)
        #expect(snapshots.map { $0.resolvingSymlinksInPath() } == [expectedSnap.resolvingSymlinksInPath()])
        #expect(try integrityCheckResult(at: dbURL) == "ok")

        // Verify pre-v2 snapshot restores cleanly back to user_version = 2.
        let restoredFrom = try SQLiteEventStore.restoreLatestPreMigrationSnapshot(
            for: dbURL,
            applyFileProtection: false,
            excludeFromBackup: false
        )
        #expect(restoredFrom.resolvingSymlinksInPath() == expectedSnap.resolvingSymlinksInPath())
        #expect(try readUserVersion(at: dbURL) == 2)
    }

    @Test("Legacy ActiveSleepDraft and ActiveFeedDraft JSON decode cleanly without monotonic keys")
    func legacyDraftCodableBackwardsCompatibility() throws {
        let sleepJSON = Data(
            """
            {
              "id": "11111111-1111-4111-8111-111111111111",
              "startedAtUtc": 1000,
              "enteredTimeZoneId": "Europe/Belgrade",
              "enteredUtcOffsetSeconds": 3600,
              "createdAtUtc": 1000
            }
            """.utf8
        )
        let decodedSleep = try JSONDecoder().decode(ActiveSleepDraft.self, from: sleepJSON)
        #expect(decodedSleep.bootSessionId == nil)
        #expect(decodedSleep.startedMonotonicSeconds == nil)

        let feedJSON = Data(
            """
            {
              "id": "22222222-2222-4222-8222-222222222222",
              "startedAtUtc": 2000,
              "enteredTimeZoneId": "Europe/Belgrade",
              "enteredUtcOffsetSeconds": 3600,
              "activeSide": "right",
              "isPaused": false,
              "lastResumedAtUtc": 2000,
              "leftAccumulatedSeconds": 120,
              "rightAccumulatedSeconds": 60,
              "createdAtUtc": 2000
            }
            """.utf8
        )
        let decodedFeed = try JSONDecoder().decode(ActiveFeedDraft.self, from: feedJSON)
        #expect(decodedFeed.bootSessionId == nil)
        #expect(decodedFeed.lastResumedMonotonicSeconds == nil)
        #expect(decodedFeed.leftAccumulatedSeconds == 120)
        #expect(decodedFeed.rightAccumulatedSeconds == 60)
    }

    private func seedFrozenV2Database(
        at dbURL: URL,
        sleepStartedEpoch: Double,
        feedStartedEpoch: Double
    ) throws {
        try FileManager.default.createDirectory(
            at: dbURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        var database: OpaquePointer?
        #expect(
            sqlite3_open_v2(
                dbURL.path,
                &database,
                SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE,
                nil
            ) == SQLITE_OK
        )
        defer { if let database { sqlite3_close_v2(database) } }

        let babyId = BabyProfile.defaultBabyId.uuidString
        let v2SQL = """
            PRAGMA journal_mode = WAL;
            PRAGMA foreign_keys = ON;
            CREATE TABLE babies (
                id TEXT PRIMARY KEY NOT NULL,
                nickname TEXT,
                birth_date_iso TEXT,
                manual_stage TEXT,
                feeding_mode TEXT NOT NULL DEFAULT 'combo',
                volume_unit TEXT NOT NULL DEFAULT 'ml',
                created_at_utc REAL NOT NULL,
                updated_at_utc REAL NOT NULL,
                archived_at_utc REAL
            );
            CREATE TABLE events (
                id TEXT PRIMARY KEY NOT NULL,
                baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
                kind TEXT NOT NULL,
                occurred_at_utc REAL NOT NULL,
                entered_tz TEXT NOT NULL,
                entered_offset_sec INTEGER NOT NULL,
                ended_at_utc REAL,
                feed_method TEXT,
                breast_side TEXT,
                left_duration_sec INTEGER,
                right_duration_sec INTEGER,
                bottle_content TEXT,
                volume_ml INTEGER,
                diaper_type TEXT,
                stool_note TEXT,
                sleep_tags_json TEXT NOT NULL DEFAULT '[]',
                tummy_duration_min INTEGER,
                note TEXT,
                created_at_utc REAL NOT NULL,
                updated_at_utc REAL NOT NULL,
                deleted_at_utc REAL,
                revision INTEGER NOT NULL DEFAULT 1,
                origin_device_id TEXT,
                legacy_source_id TEXT
            );
            CREATE TABLE active_sleep_draft (
                singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
                id TEXT NOT NULL,
                baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
                started_at_utc REAL NOT NULL,
                entered_tz TEXT NOT NULL,
                entered_offset_sec INTEGER NOT NULL,
                tags_json TEXT NOT NULL DEFAULT '[]',
                created_at_utc REAL NOT NULL
            );
            CREATE TABLE active_feed_draft (
                singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
                id TEXT NOT NULL,
                baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
                started_at_utc REAL NOT NULL,
                entered_tz TEXT NOT NULL,
                entered_offset_sec INTEGER NOT NULL,
                active_side TEXT NOT NULL,
                is_paused INTEGER NOT NULL DEFAULT 0,
                last_resumed_at_utc REAL,
                left_accumulated_sec INTEGER NOT NULL DEFAULT 0,
                right_accumulated_sec INTEGER NOT NULL DEFAULT 0,
                created_at_utc REAL NOT NULL
            );
            CREATE TABLE preferences (
                singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
                payload_json TEXT NOT NULL,
                updated_at_utc REAL NOT NULL
            );
            INSERT INTO babies (id, created_at_utc, updated_at_utc)
                VALUES ('\(babyId)', \(sleepStartedEpoch), \(sleepStartedEpoch));
            INSERT INTO active_sleep_draft (
                singleton_id, id, baby_id, started_at_utc, entered_tz,
                entered_offset_sec, tags_json, created_at_utc
            ) VALUES (
                1, '33333333-3333-4333-8333-333333333333', '\(babyId)',
                \(sleepStartedEpoch), 'Europe/Belgrade', 3600, '[]', \(sleepStartedEpoch)
            );
            INSERT INTO active_feed_draft (
                singleton_id, id, baby_id, started_at_utc, entered_tz, entered_offset_sec,
                active_side, is_paused, last_resumed_at_utc,
                left_accumulated_sec, right_accumulated_sec, created_at_utc
            ) VALUES (
                1, '44444444-4444-4444-8444-444444444444', '\(babyId)',
                \(feedStartedEpoch), 'Europe/Belgrade', 3600,
                'left', 0, \(feedStartedEpoch), 0, 0, \(feedStartedEpoch)
            );
            PRAGMA user_version = 2;
            """
        #expect(sqlite3_exec(database, v2SQL, nil, nil, nil) == SQLITE_OK)
    }

    private func integrityCheckResult(at dbURL: URL) throws -> String {
        var database: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let database { sqlite3_close_v2(database) } }
        var stmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(database, "PRAGMA integrity_check;", -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        #expect(sqlite3_step(stmt) == SQLITE_ROW)
        return String(cString: sqlite3_column_text(stmt, 0))
    }

    private func readUserVersion(at dbURL: URL) throws -> Int {
        var database: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let database { sqlite3_close_v2(database) } }
        var stmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(database, "PRAGMA user_version;", -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        #expect(sqlite3_step(stmt) == SQLITE_ROW)
        return Int(sqlite3_column_int(stmt, 0))
    }
}
