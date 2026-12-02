import Foundation
import Testing

@testable import LittleRhythmCore

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

@Suite("SQLite v1->v2->v3 Migration")
struct SQLiteMigrationTests {
    @Test("Fresh v0 -> v3 bootstrap initializes schema v3, default baby, and ADR-032 backup inclusion")
    func freshV0ToV3Bootstrap() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store.schemaVersion() == 3)
        #expect(store.excludeFromBackup == false)

        let activeBaby = try await store.fetchActiveBaby()
        #expect(activeBaby.id == BabyProfile.defaultBabyId)
        #expect(activeBaby.volumeUnit == .ml)
        #expect(activeBaby.feedingMode == .combo)

        #if canImport(Darwin)
        let resourceValues = try dbURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(resourceValues.isExcludedFromBackup == false)
        #endif

        // Verify all 9 tables exist via raw SQLite inspection
        var database: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let database { sqlite3_close_v2(database) } }

        let expectedTables: Set<String> = [
            "babies", "events", "active_sleep_draft", "active_feed_draft",
            "care_items", "care_entries", "outbox_ops", "sync_metadata", "preferences",
        ]
        var stmt: OpaquePointer?
        #expect(
            sqlite3_prepare_v2(database, "SELECT name FROM sqlite_master WHERE type='table';", -1, &stmt, nil)
                == SQLITE_OK
        )
        defer { sqlite3_finalize(stmt) }

        var foundTables: Set<String> = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let ptr = sqlite3_column_text(stmt, 0) {
                foundTables.insert(String(cString: ptr))
            }
        }
        #expect(expectedTables.isSubset(of: foundTables))
    }

    @Test("Lossless v1 -> v3 upgrade preserves events, tombstones, draft, and migrates nickname to babies")
    func losslessStandardV1ToV3Upgrade() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let seeded = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)

        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store.schemaVersion() == 3)

        let activeEvents = try await store.fetchActiveEvents()
        #expect(activeEvents.count == 4)

        let feedBreast = try await store.fetchEvent(id: seeded.feedBreastId, includeDeleted: false)
        #expect(feedBreast?.babyId == BabyProfile.defaultBabyId)
        #expect(feedBreast?.revision == 1)
        #expect(feedBreast?.enteredTimeZoneId == "Europe/Belgrade")
        #expect(feedBreast?.enteredUtcOffsetSeconds == 3600)
        #expect(feedBreast?.payload == .feed(FeedDetails(method: .breast, breastSide: .left)))

        let feedBottle = try await store.fetchEvent(id: seeded.feedBottleId, includeDeleted: false)
        #expect(feedBottle?.revision == 2)
        #expect(feedBottle?.payload == .feed(FeedDetails(method: .bottle, volumeMl: 110)))

        let nyDiaper = try await store.fetchEvent(id: seeded.diaperBothNyId, includeDeleted: false)
        #expect(nyDiaper?.enteredTimeZoneId == "America/New_York")
        #expect(nyDiaper?.enteredUtcOffsetSeconds == -18000)
        #expect(nyDiaper?.payload == .diaper(DiaperDetails(diaperType: .both)))

        let sleep = try await store.fetchEvent(id: seeded.sleepCompletedId, includeDeleted: false)
        #expect(sleep?.payload == .sleep(SleepDetails(endedAtUtc: seeded.sleepEndAt, tags: [], note: nil)))

        // Verify soft-deleted tombstone & revision = 3 survived table rebuild
        let hiddenTombstone = try await store.fetchEvent(id: seeded.deletedTombstoneId, includeDeleted: false)
        #expect(hiddenTombstone == nil)
        let tombstone = try await store.fetchEvent(id: seeded.deletedTombstoneId, includeDeleted: true)
        #expect(tombstone?.revision == 3)
        #expect(tombstone?.isDeleted == true)

        // Verify active_sleep_draft preserved with nil monotonic fallback
        let draft = try await store.fetchActiveSleepDraft()
        #expect(draft?.id == seeded.activeSleepDraftId)
        #expect(draft?.babyId == BabyProfile.defaultBabyId)
        #expect(draft?.tags == [])
        #expect(draft?.bootSessionId == nil)
        #expect(draft?.startedMonotonicSeconds == nil)

        // Verify nickname migrated into babies.nickname and preferences preserved
        let baby = try await store.fetchActiveBaby()
        #expect(baby.nickname == "Malo Sunce")

        let prefs = try await store.loadPreferences()
        #expect(prefs.optionalBabyNickname == "Malo Sunce")
        #expect(prefs.includeNicknameInHandoffShare == true)
        #expect(prefs.themePreference == .night)
        #expect(prefs.preferredLocale == .srLatn)
        #expect(prefs.autoNightHoursEnabled == true)  // saved v1 choice kept (FD #23 changes new installs only)

        // Verify post-migration v3 writes succeed cleanly
        let service = EventService(repository: store)
        let tummy = try await service.logTummyTime(details: TummyTimeDetails(durationMinutes: 5))
        #expect(tummy.kind == .tummyTime)

        let feedDraft = try await service.startFeedTimer(side: .left)
        #expect(feedDraft.activeSide == .left)

        let careService = CareTherapyService(repository: store, eventRepository: store)
        let item = try await careService.createItem(name: "Vitamin D", category: .supplement, actionVerb: .giving)
        let careEntry = try await careService.logEntry(itemId: item.id)
        #expect(careEntry.itemId == item.id)
    }

    @Test("Minimal v1 database with whitespace nickname migrates cleanly with nil nickname")
    func minimalV1WithWhitespaceNicknameMigratesToNil() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        try FrozenV1MigrationFixture.seedMinimalV1Database(at: dbURL, includeBlankNicknamePreferences: true)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store.schemaVersion() == 3)
        #expect(try await store.fetchActiveEvents().isEmpty)
        #expect(try await store.fetchActiveSleepDraft() == nil)

        let baby = try await store.fetchActiveBaby()
        #expect(baby.nickname == nil)
        let prefs = try await store.loadPreferences()
        #expect(prefs.optionalBabyNickname == nil)
        #expect(prefs.preferredLocale == .en)
        #expect(prefs.autoNightHoursEnabled == false)  // saved v1 "off" is never flipped by the FD #23 default
    }

    @Test("Reopening migrated v3 database is idempotent")
    func reopenMigratedV3IsIdempotent() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        do {
            let store1 = try SQLiteEventStore(databaseURL: dbURL)
            #expect(try await store1.schemaVersion() == 3)
        }
        let store2 = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store2.schemaVersion() == 3)
        #expect(try await store2.fetchActiveEvents().count == 4)
        #expect(try await store2.fetchAllEvents(includeDeleted: true).count == 5)
    }

    @Test("Unsupported future schema version 99 is rejected non-destructively")
    func unsupportedFutureVersionRejectedNonDestructively() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        try FrozenV1MigrationFixture.seedFutureSchemaDatabase(at: dbURL, version: 99)

        #expect(throws: StorageError.migrationFailed(version: 99, detail: "Unsupported newer schema version 99")) {
            _ = try SQLiteEventStore(databaseURL: dbURL)
        }

        // Verify sentinel table & user_version = 99 remain untouched
        var database: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let database { sqlite3_close_v2(database) } }

        var verStmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(database, "PRAGMA user_version;", -1, &verStmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(verStmt) }
        #expect(sqlite3_step(verStmt) == SQLITE_ROW)
        #expect(sqlite3_column_int(verStmt, 0) == 99)

        var rowStmt: OpaquePointer?
        #expect(
            sqlite3_prepare_v2(
                database,
                "SELECT note FROM future_sentinel WHERE id='sentinel-1';",
                -1,
                &rowStmt,
                nil
            ) == SQLITE_OK
        )
        defer { sqlite3_finalize(rowStmt) }
        #expect(sqlite3_step(rowStmt) == SQLITE_ROW)
        #expect(String(cString: sqlite3_column_text(rowStmt, 0)) == "must-stay-intact")
    }

    @Test("v1 -> v3 migration creates protected pre-migration snapshot that restores v1 rows cleanly")
    func preMigrationSnapshotCreatedAndRestorable() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            #expect(try await store.schemaVersion() == 3)
        }

        let snapshots = SQLiteEventStore.listPreMigrationSnapshots(for: dbURL)
        let expectedURL = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 1)
        #expect(snapshots.map { $0.resolvingSymlinksInPath() } == [expectedURL.resolvingSymlinksInPath()])
        #expect(FileManager.default.fileExists(atPath: expectedURL.path))

        #if canImport(Darwin)
        let snapValues = try expectedURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(snapValues.isExcludedFromBackup == true)
        #endif

        let restoredFrom = try SQLiteEventStore.restoreLatestPreMigrationSnapshot(
            for: dbURL,
            applyFileProtection: false
        )
        #expect(restoredFrom.resolvingSymlinksInPath() == expectedURL.resolvingSymlinksInPath())

        #if canImport(Darwin)
        var restoredDBURL = dbURL
        restoredDBURL.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
        let restoredValues = try restoredDBURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(restoredValues.isExcludedFromBackup == false)
        #endif

        var database: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let database { sqlite3_close_v2(database) } }
        #expect(try queryScalarInt(database, sql: "PRAGMA user_version;") == 1)
        #expect(try queryScalarInt(database, sql: "SELECT COUNT(*) FROM events;") == 5)
        #expect(try queryScalarInt(database, sql: "SELECT COUNT(*) FROM active_sleep_draft;") == 1)
        #expect(try queryScalarInt(database, sql: "SELECT COUNT(*) FROM preferences;") == 1)
    }

    @Test("Pre-migration snapshot listing sorts numerically (v2 before v10) and erase purges all staging files")
    func numericSnapshotSortAndErasePurgesAllStagingFiles() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        let store = try SQLiteEventStore(databaseURL: dbURL)

        let v2URL = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 2)
        let v10URL = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 10)
        let leftoverTmp = v2URL.appendingPathExtension("tmp")
        let leftoverRestore = dbURL.appendingPathExtension("restore-tmp")
        for extra in [v2URL, v10URL, leftoverTmp, leftoverRestore] {
            try Data("stub".utf8).write(to: extra)
        }

        let ordered = SQLiteEventStore.listPreMigrationSnapshots(for: dbURL)
        #expect(
            ordered.map(\.lastPathComponent) == [
                "\(dbURL.lastPathComponent).pre-v1.bak",
                "\(dbURL.lastPathComponent).pre-v2.bak",
                "\(dbURL.lastPathComponent).pre-v10.bak",
            ])

        try await store.eraseAllData()
        #expect(SQLiteEventStore.listPreMigrationSnapshots(for: dbURL).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: leftoverTmp.path))
        #expect(!FileManager.default.fileExists(atPath: leftoverRestore.path))
    }

    @Test("UserPreferences decodes legacy JSON without lastBackupExportedAtUtc and round-trips when set")
    func userPreferencesLastBackupBackwardsCompatible() async throws {
        let legacyJSON = Data("{\"hasCompletedOnboarding\":true,\"preferredLocale\":\"en\"}".utf8)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decoded.hasCompletedOnboarding == true)
        #expect(decoded.preferredLocale == .en)
        #expect(decoded.lastBackupExportedAtUtc == nil)

        let store = try SQLiteEventStore(inMemory: true)
        let timeZone = SyntheticFixtures.belgradeTZ
        let backupTime = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 23, hour: 3)
        var prefs = decoded
        prefs.lastBackupExportedAtUtc = backupTime
        try await store.savePreferences(prefs)

        let reloaded = try await store.loadPreferences()
        #expect(reloaded.lastBackupExportedAtUtc == backupTime)
    }

    private func queryScalarInt(_ database: OpaquePointer?, sql: String) throws -> Int {
        var stmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(database, sql, -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        #expect(sqlite3_step(stmt) == SQLITE_ROW)
        return Int(sqlite3_column_int(stmt, 0))
    }
}
