import Foundation
import RhythmDomain
import RhythmSharedBridge

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

/// Native zero-dependency SQLite store with WAL durability, atomic v1->v2->v3 migration,
/// ADR-032 device backup inclusion (with auxiliary exclusion), complete iOS file protection,
/// CareRepository, and dormant outbox support.
public actor SQLiteEventStore: EventRepository, CareRepository {
    static let currentSchemaVersion = 3
    nonisolated(unsafe) static let transientDestructor = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    nonisolated(unsafe) var databaseHandle: OpaquePointer?
    let databaseURL: URL?
    let applyFileProtection: Bool
    public nonisolated let excludeFromBackup: Bool
    var recordOutboxMutations: Bool

    public init(
        databaseURL: URL,
        applyFileProtection: Bool = true,
        excludeFromBackup: Bool = DeviceBackupFileRole.primaryDatabase.isExcludedFromBackup,
        recordOutboxMutations: Bool = false
    ) throws {
        self.databaseURL = databaseURL
        self.applyFileProtection = applyFileProtection
        self.excludeFromBackup = excludeFromBackup
        self.recordOutboxMutations = recordOutboxMutations

        try Self.ensurePrivateParentDirectory(
            for: databaseURL,
            applyFileProtection: applyFileProtection,
            excludeFromBackup: excludeFromBackup
        )

        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let openResult = sqlite3_open_v2(databaseURL.path, &handle, flags, nil)
        guard openResult == SQLITE_OK, let openedDatabase = handle else {
            let message =
                handle.flatMap { String(cString: sqlite3_errmsg($0)) }
                ?? "sqlite3_open_v2 failed (\(openResult))"
            if let handle { sqlite3_close_v2(handle) }
            let openError = StorageError.openFailed(message)
            CoreDiagnosticsLog.databaseOpenFailed(error: openError)
            throw openError
        }
        self.databaseHandle = openedDatabase

        do {
            try Self.configureConnection(openedDatabase)
            try Self.migrateIfNeeded(
                openedDatabase,
                databaseURL: databaseURL,
                applyFileProtection: applyFileProtection
            )
            if !self.recordOutboxMutations {
                self.recordOutboxMutations = (try? Self.readZajednoEnabledSync(openedDatabase)) ?? false
            }
            try Self.applySecurityAttributes(
                to: databaseURL,
                applyFileProtection: applyFileProtection,
                excludeFromBackup: excludeFromBackup
            )
            CoreDiagnosticsLog.databaseOpened(
                schemaVersion: Self.currentSchemaVersion,
                excludeFromBackup: excludeFromBackup
            )
        } catch {
            CoreDiagnosticsLog.databaseOpenFailed(error: error)
            sqlite3_close_v2(openedDatabase)
            self.databaseHandle = nil
            throw error
        }
    }

    public init(inMemory: Bool = true, recordOutboxMutations: Bool = false) throws {
        self.databaseURL = nil
        self.applyFileProtection = false
        self.excludeFromBackup = false
        self.recordOutboxMutations = recordOutboxMutations

        var handle: OpaquePointer?
        let target = inMemory ? ":memory:" : ""
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let openResult = sqlite3_open_v2(target, &handle, flags, nil)
        guard openResult == SQLITE_OK, let openedDatabase = handle else {
            let message =
                handle.flatMap { String(cString: sqlite3_errmsg($0)) }
                ?? "sqlite3_open_v2 failed (\(openResult))"
            if let handle { sqlite3_close_v2(handle) }
            throw StorageError.openFailed(message)
        }
        self.databaseHandle = openedDatabase

        do {
            try Self.executeRaw("PRAGMA foreign_keys = ON;", on: openedDatabase)
            try Self.migrateIfNeeded(openedDatabase)
            if !self.recordOutboxMutations {
                self.recordOutboxMutations = (try? Self.readZajednoEnabledSync(openedDatabase)) ?? false
            }
        } catch {
            sqlite3_close_v2(openedDatabase)
            self.databaseHandle = nil
            throw error
        }
    }

    deinit {
        if let databaseHandle {
            sqlite3_close_v2(databaseHandle)
        }
    }

    public func setOutboxRecordingEnabled(_ enabled: Bool) {
        recordOutboxMutations = enabled
    }

    public func isOutboxRecordingEnabled() -> Bool {
        recordOutboxMutations
    }

    public func schemaVersion() async throws -> Int {
        let database = try requireDatabase()
        return try Self.readUserVersion(database)
    }

    public func durabilityStatus() async throws -> SQLiteDurabilityStatus {
        let database = try requireDatabase()
        let journalMode = try Self.readSingleTextPragma("PRAGMA journal_mode;", on: database)
        let synchronousMode = try Self.readSingleIntPragma("PRAGMA synchronous;", on: database)
        return SQLiteDurabilityStatus(journalMode: journalMode, synchronousMode: synchronousMode)
    }

    func requireDatabase() throws -> OpaquePointer {
        guard let databaseHandle else {
            throw StorageError.openFailed("Database handle is closed")
        }
        return databaseHandle
    }

    func reapplySidecarSecurityIfFileBacked() throws {
        guard let databaseURL else { return }
        try Self.applySecurityAttributes(
            to: databaseURL,
            applyFileProtection: applyFileProtection,
            excludeFromBackup: excludeFromBackup
        )
    }
}
