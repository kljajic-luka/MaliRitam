import Foundation
import RhythmDomain
import RhythmSharedBridge

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    /// Returns the deterministic private snapshot path created before migrating `databaseURL` from `fromVersion`.
    public static func preMigrationSnapshotURL(for databaseURL: URL, fromVersion: Int) -> URL {
        let dir = databaseURL.deletingLastPathComponent()
        let fileName = "\(databaseURL.lastPathComponent).pre-v\(fromVersion).bak"
        return dir.appendingPathComponent(fileName, isDirectory: false)
    }

    /// Lists all existing pre-migration snapshots for `databaseURL`, sorted numerically by schema version.
    public static func listPreMigrationSnapshots(for databaseURL: URL) -> [URL] {
        let dir = databaseURL.deletingLastPathComponent()
        let prefix = "\(databaseURL.lastPathComponent).pre-v"
        guard
            let contents = try? FileManager.default.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
        else {
            return []
        }
        let matches = contents.compactMap { url -> (version: Int, url: URL)? in
            guard let version = snapshotVersion(from: url.lastPathComponent, prefix: prefix) else {
                return nil
            }
            return (version: version, url: url)
        }
        return matches.sorted { $0.version < $1.version }.map(\.url)
    }

    /// Creates a WAL-safe SQLite Online Backup snapshot before migrating an existing on-disk database.
    /// Applies `FileProtectionType.complete` and `isExcludedFromBackup = true` (`ADR-032`) before atomic rename.
    static func createPreMigrationSnapshot(
        from sourceDatabase: OpaquePointer,
        databaseURL: URL,
        fromVersion: Int,
        applyFileProtection: Bool,
        excludeFromBackup: Bool = DeviceBackupFileRole.preMigrationSnapshot.isExcludedFromBackup
    ) throws {
        let finalURL = preMigrationSnapshotURL(for: databaseURL, fromVersion: fromVersion)
        let tempURL = finalURL.appendingPathExtension("tmp")
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: tempURL.path) {
            try? fileManager.removeItem(at: tempURL)
        }

        do {
            try writeSQLiteBackup(from: sourceDatabase, to: tempURL)
            try applySecurityAttributes(
                to: tempURL,
                applyFileProtection: applyFileProtection,
                excludeFromBackup: excludeFromBackup
            )
            try atomicReplaceFile(at: finalURL, with: tempURL)
            CoreDiagnosticsLog.preMigrationSnapshotCreated(fromVersion: fromVersion)
        } catch {
            try? fileManager.removeItem(at: tempURL)
            throw error
        }
    }

    /// Atomically restores the highest-version pre-migration snapshot back over `databaseURL`.
    /// Clears the snapshot's backup-exclusion attribute on the restored primary DB per `ADR-032`.
    /// Callers must ensure no live `SQLiteEventStore` connection is open on `databaseURL`.
    @discardableResult
    public static func restoreLatestPreMigrationSnapshot(
        for databaseURL: URL,
        applyFileProtection: Bool = true,
        excludeFromBackup: Bool = DeviceBackupFileRole.primaryDatabase.isExcludedFromBackup
    ) throws -> URL {
        guard let latestSnapshot = listPreMigrationSnapshots(for: databaseURL).last else {
            throw StorageError.openFailed("No pre-migration snapshot available")
        }
        let fileManager = FileManager.default
        let stagingURL = databaseURL.appendingPathExtension("restore-tmp")
        if fileManager.fileExists(atPath: stagingURL.path) {
            try? fileManager.removeItem(at: stagingURL)
        }

        do {
            try fileManager.copyItem(at: latestSnapshot, to: stagingURL)
            try applySecurityAttributes(
                to: stagingURL,
                applyFileProtection: applyFileProtection,
                excludeFromBackup: excludeFromBackup
            )
            try atomicReplaceFile(at: databaseURL, with: stagingURL)
        } catch {
            try? fileManager.removeItem(at: stagingURL)
            throw error
        }

        for suffix in ["-wal", "-shm"] {
            let sidecar = URL(fileURLWithPath: databaseURL.path + suffix)
            if fileManager.fileExists(atPath: sidecar.path) {
                try? fileManager.removeItem(at: sidecar)
            }
        }
        CoreDiagnosticsLog.preMigrationSnapshotRestored()
        return latestSnapshot
    }

    /// Removes all pre-migration snapshots and temporary staging files so local erase leaves zero residual data.
    static func purgePreMigrationSnapshots(for databaseURL: URL) {
        let dir = databaseURL.deletingLastPathComponent()
        let baseName = databaseURL.lastPathComponent
        let fileManager = FileManager.default
        guard
            let contents = try? fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
        else {
            return
        }
        for url in contents {
            let name = url.lastPathComponent
            if name.hasPrefix("\(baseName).pre-v") || name.hasPrefix("\(baseName).restore-tmp") {
                try? fileManager.removeItem(at: url)
            }
        }
    }

    private static func snapshotVersion(from fileName: String, prefix: String) -> Int? {
        guard fileName.hasPrefix(prefix), fileName.hasSuffix(".bak") else {
            return nil
        }
        let versionStart = fileName.index(fileName.startIndex, offsetBy: prefix.count)
        let versionEnd = fileName.index(fileName.endIndex, offsetBy: -4)
        guard versionStart < versionEnd else { return nil }
        return Int(fileName[versionStart..<versionEnd])
    }

    private static func atomicReplaceFile(at destinationURL: URL, with sourceURL: URL) throws {
        guard rename(sourceURL.path, destinationURL.path) == 0 else {
            let code = errno
            throw StorageError.openFailed("Atomic snapshot replace failed (errno \(code))")
        }
    }

    private static func writeSQLiteBackup(from sourceDatabase: OpaquePointer, to destinationURL: URL) throws {
        var destHandle: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let openCode = sqlite3_open_v2(destinationURL.path, &destHandle, flags, nil)
        guard openCode == SQLITE_OK, let dest = destHandle else {
            let detail = destHandle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "code \(openCode)"
            if let destHandle { sqlite3_close_v2(destHandle) }
            throw StorageError.openFailed("Pre-migration snapshot open failed: \(detail)")
        }
        defer { sqlite3_close_v2(dest) }

        guard let backup = sqlite3_backup_init(dest, "main", sourceDatabase, "main") else {
            let detail = String(cString: sqlite3_errmsg(dest))
            throw StorageError.openFailed("Pre-migration snapshot init failed: \(detail)")
        }
        let stepCode = sqlite3_backup_step(backup, -1)
        let finishCode = sqlite3_backup_finish(backup)
        guard stepCode == SQLITE_DONE, finishCode == SQLITE_OK else {
            let detail = String(cString: sqlite3_errmsg(dest))
            throw StorageError.openFailed("Pre-migration snapshot backup failed: \(detail)")
        }
        // Make snapshot self-contained (header journal mode = DELETE) so read-only inspection
        // and cross-device restores never fail with SQLITE_CANTOPEN seeking WAL/SHM sidecars.
        try executeRaw("PRAGMA journal_mode = DELETE;", on: dest)
    }
}
