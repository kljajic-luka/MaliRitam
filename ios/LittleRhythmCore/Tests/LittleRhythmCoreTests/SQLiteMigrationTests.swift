import Foundation
import Testing
@testable import LittleRhythmCore

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

@Suite("SQLite v1->v2 Migration")
struct SQLiteMigrationTests {
    @Test("Fresh v0 -> v2 bootstrap initializes schema v2, default baby, and backup exclusion")
    func freshV0ToV2Bootstrap() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store.schemaVersion() == 2)

        let activeBaby = try await store.fetchActiveBaby()
        #expect(activeBaby.id == BabyProfile.defaultBabyId)
        #expect(activeBaby.volumeUnit == .ml)
        #expect(activeBaby.feedingMode == .combo)

        #if canImport(Darwin)
        let resourceValues = try dbURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(resourceValues.isExcludedFromBackup == true)
        #endif

        // Verify all 9 v2 tables exist via raw SQLite inspection
        var db: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let db { sqlite3_close_v2(db) } }

        let expectedTables: Set<String> = [
            "babies", "events", "active_sleep_draft", "active_feed_draft",
            "care_items", "care_entries", "outbox_ops", "sync_metadata", "preferences"
        ]
        var stmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(db, "SELECT name FROM sqlite_master WHERE type='table';", -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }

        var foundTables: Set<String> = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let ptr = sqlite3_column_text(stmt, 0) {
                foundTables.insert(String(cString: ptr))
            }
        }
        #expect(expectedTables.isSubset(of: foundTables))
    }

    @Test("Lossless v1 -> v2 upgrade preserves events, tombstones, draft, and migrates nickname to babies")
    func losslessStandardV1ToV2Upgrade() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let seeded = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)

        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store.schemaVersion() == 2)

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

        // Verify active_sleep_draft preserved
        let draft = try await store.fetchActiveSleepDraft()
        #expect(draft?.id == seeded.activeSleepDraftId)
        #expect(draft?.babyId == BabyProfile.defaultBabyId)
        #expect(draft?.tags == [])

        // Verify nickname migrated into babies.nickname and preferences preserved
        let baby = try await store.fetchActiveBaby()
        #expect(baby.nickname == "Malo Sunce")

        let prefs = try await store.loadPreferences()
        #expect(prefs.optionalBabyNickname == "Malo Sunce")
        #expect(prefs.includeNicknameInHandoffShare == true)
        #expect(prefs.themePreference == .night)
        #expect(prefs.preferredLocale == .srLatn)

        // Verify post-migration v2 writes succeed cleanly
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
        #expect(try await store.schemaVersion() == 2)
        #expect(try await store.fetchActiveEvents().isEmpty)
        #expect(try await store.fetchActiveSleepDraft() == nil)

        let baby = try await store.fetchActiveBaby()
        #expect(baby.nickname == nil)
        let prefs = try await store.loadPreferences()
        #expect(prefs.optionalBabyNickname == nil)
        #expect(prefs.preferredLocale == .en)
    }

    @Test("Reopening migrated v2 database is idempotent")
    func reopenMigratedV2IsIdempotent() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        do {
            let store1 = try SQLiteEventStore(databaseURL: dbURL)
            #expect(try await store1.schemaVersion() == 2)
        }
        let store2 = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store2.schemaVersion() == 2)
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
        var db: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let db { sqlite3_close_v2(db) } }

        var verStmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(db, "PRAGMA user_version;", -1, &verStmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(verStmt) }
        #expect(sqlite3_step(verStmt) == SQLITE_ROW)
        #expect(sqlite3_column_int(verStmt, 0) == 99)

        var rowStmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(db, "SELECT note FROM future_sentinel WHERE id='sentinel-1';", -1, &rowStmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(rowStmt) }
        #expect(sqlite3_step(rowStmt) == SQLITE_ROW)
        #expect(String(cString: sqlite3_column_text(rowStmt, 0)) == "must-stay-intact")
    }

    @Test("v1 -> v2 migration creates protected pre-migration snapshot that restores cleanly")
    func preMigrationSnapshotCreatedAndRestorable() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            #expect(try await store.schemaVersion() == 2)
        }

        let snapshots = SQLiteEventStore.listPreMigrationSnapshots(for: dbURL)
        let expectedURL = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 1)
        #expect(snapshots == [expectedURL])
        #expect(FileManager.default.fileExists(atPath: expectedURL.path))

        #if canImport(Darwin)
        let snapValues = try expectedURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(snapValues.isExcludedFromBackup == true)
        #endif

        let restoredFrom = try SQLiteEventStore.restoreLatestPreMigrationSnapshot(
            for: dbURL,
            applyFileProtection: false,
            excludeFromBackup: false
        )
        #expect(restoredFrom == expectedURL)

        var db: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let db { sqlite3_close_v2(db) } }
        var verStmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(db, "PRAGMA user_version;", -1, &verStmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(verStmt) }
        #expect(sqlite3_step(verStmt) == SQLITE_ROW)
        #expect(sqlite3_column_int(verStmt, 0) == 1)
    }

    @Test("eraseAllData removes pre-migration snapshots so zero residual data lingers")
    func eraseAllDataPurgesPreMigrationSnapshots() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(!SQLiteEventStore.listPreMigrationSnapshots(for: dbURL).isEmpty)

        try await store.eraseAllData()
        #expect(SQLiteEventStore.listPreMigrationSnapshots(for: dbURL).isEmpty)
    }

    @Test("UserPreferences decodes legacy JSON without lastBackupExportedAtUtc and round-trips when set")
    func userPreferencesLastBackupBackwardsCompatible() async throws {
        let legacyJSON = Data("{\"hasCompletedOnboarding\":true,\"preferredLocale\":\"en\"}".utf8)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decoded.hasCompletedOnboarding == true)
        #expect(decoded.preferredLocale == .en)
        #expect(decoded.lastBackupExportedAtUtc == nil)

        let store = try SQLiteEventStore(inMemory: true)
        let backupTime = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 23, hour: 3)
        var prefs = decoded
        prefs.lastBackupExportedAtUtc = backupTime
        try await store.savePreferences(prefs)

        let reloaded = try await store.loadPreferences()
        #expect(reloaded.lastBackupExportedAtUtc == backupTime)
    }
}

