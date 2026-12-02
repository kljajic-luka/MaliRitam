import Foundation
import Testing

@testable import LittleRhythmCore

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

/// `Founder Decision #23` data-safety guards (D4): the new-install Night-hours default must never reach an existing
/// install through the stored SQLite payload, a v1 → v3 migration, or a JSON round trip.
@Suite("FD #23 — Night hours default is new-install only (SQLite payloads, zero DDL)")
struct NightStaysNightStorageTests {
    @Test("Named defaults: new installs on, legacy decode fallback off")
    func namedDefaultsSplitNewInstallFromLegacy() throws {
        #expect(UserPreferences.newInstallAutoNightHoursEnabled == true)
        #expect(UserPreferences.legacyAutoNightHoursEnabled == false)
        #expect(UserPreferences().autoNightHoursEnabled == UserPreferences.newInstallAutoNightHoursEnabled)
        let empty = try JSONDecoder().decode(UserPreferences.self, from: Data("{}".utf8))
        #expect(empty.autoNightHoursEnabled == UserPreferences.legacyAutoNightHoursEnabled)
    }

    @Test("A fresh install's default is written explicitly and survives encode → decode")
    func freshDefaultRoundTripsThroughJson() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(UserPreferences())
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains(#""autoNightHoursEnabled":true"#))
        #expect(try JSONDecoder().decode(UserPreferences.self, from: data) == UserPreferences())
    }

    @Test("Stored v1 payloads migrate to v3 without flipping: missing key → off, false → off, true → on")
    func legacyStoredPayloadsKeepBehaviourThroughMigration() async throws {
        let cases: [(json: String, expected: Bool)] = [
            (#"{"hasCompletedOnboarding":true,"preferredLocale":"sr-Latn","themePreference":"system"}"#, false),
            (#"{"autoNightHoursEnabled":false,"hasCompletedOnboarding":true,"themePreference":"system"}"#, false),
            (#"{"autoNightHoursEnabled":true,"hasCompletedOnboarding":true,"themePreference":"system"}"#, true),
        ]
        for testCase in cases {
            let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
            defer { try? FileManager.default.removeItem(at: dir) }

            try FrozenV1MigrationFixture.seedMinimalV1Database(at: dbURL)
            try Self.insertRawPreferencesPayload(testCase.json, at: dbURL)

            let store = try SQLiteEventStore(databaseURL: dbURL)
            #expect(try await store.schemaVersion() == 3)
            let prefs = try await store.loadPreferences()
            #expect(prefs.autoNightHoursEnabled == testCase.expected, "payload: \(testCase.json)")
            #expect(prefs.hasCompletedOnboarding == true)
            #expect(prefs.themePreference == .system)
        }
    }

    @Test("Fresh file-backed store with no preferences row loads the new-install default")
    func freshFileBackedStoreLoadsNewInstallDefault() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await store.schemaVersion() == 3)
        #expect(try await store.loadPreferences().autoNightHoursEnabled == true)
    }

    private static func insertRawPreferencesPayload(_ json: String, at dbURL: URL) throws {
        var handle: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
            let database = handle
        else {
            if let handle { sqlite3_close_v2(handle) }
            throw RawPreferencesFixtureError.sqlite("open")
        }
        defer { sqlite3_close_v2(database) }
        let sql = "INSERT INTO preferences (singleton_id, payload_json, updated_at_utc) VALUES (1, ?, 1795200000);"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK else {
            throw RawPreferencesFixtureError.sqlite(String(cString: sqlite3_errmsg(database)))
        }
        defer { sqlite3_finalize(statement) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(statement, 1, json, -1, transient)
        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw RawPreferencesFixtureError.sqlite(String(cString: sqlite3_errmsg(database)))
        }
    }
}

private enum RawPreferencesFixtureError: Error {
    case sqlite(String)
}
