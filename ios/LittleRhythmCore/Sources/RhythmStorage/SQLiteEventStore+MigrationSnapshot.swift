import Foundation
import RhythmDomain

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

    /// Lists all existing pre-migration snapshots for `databaseURL`, ordered oldest to newest by filename.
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
        let matches = contents.filter {
            $0.lastPathComponent.hasPrefix(prefix) && $0.pathExtension == "bak"
        }
        return matches.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// Creates a WAL-safe SQLite Online Backup snapshot before migrating an existing on-disk database.
    /// Applies the exact same `0o700`, `FileProtectionType.complete`, and `isExcludedFromBackup = true`
    /// security attributes as the primary database.
    static func createPreMigrationSnapshot(
        from sourceDatabase: OpaquePointer,
        databaseURL: URL,
        fromVersion: Int,
        applyFileProtection: Bool,
        excludeFromBackup: Bool
    ) throws {
        let finalURL = preMigrationSnapshotURL(for: databaseURL, fromVersion: fromVersion)
        let tempURL = finalURL.appendingPathExtension("tmp")
        let fm = FileManager.default
        if fm.fileExists(atPath: tempURL.path) {
            try? fm.removeItem(at: tempURL)
        }

        try writeSQLiteBackup(from: sourceDatabase, to: tempURL)

        if fm.fileExists(atPath: finalURL.path) {
            try fm.removeItem(at: finalURL)
        }
        try fm.moveItem(at: tempURL, to: finalURL)
        try applySecurityAttributes(
            to: finalURL,
            applyFileProtection: applyFileProtection,
            excludeFromBackup: excludeFromBackup
        )
    }

    /// Restores the most recent pre-migration snapshot back over `databaseURL` (removing stale WAL/SHM sidecars).
    /// Callers must ensure no live `SQLiteEventStore` connection is open on `databaseURL`.
    @discardableResult
    public static func restoreLatestPreMigrationSnapshot(
        for databaseURL: URL,
        applyFileProtection: Bool = true,
        excludeFromBackup: Bool = true
    ) throws -> URL {
        guard let latestSnapshot = listPreMigrationSnapshots(for: databaseURL).last else {
            throw StorageError.openFailed("No pre-migration snapshot available")
        }
        let fm = FileManager.default
        let stagingURL = databaseURL.appendingPathExtension("restore-tmp")
        if fm.fileExists(atPath: stagingURL.path) {
            try? fm.removeItem(at: stagingURL)
        }
        try fm.copyItem(at: latestSnapshot, to: stagingURL)

        for suffix in ["", "-wal", "-shm"] {
            let candidate = URL(fileURLWithPath: databaseURL.path + suffix)
            if fm.fileExists(atPath: candidate.path) {
                try fm.removeItem(at: candidate)
            }
        }
        try fm.moveItem(at: stagingURL, to: databaseURL)
        try applySecurityAttributes(
            to: databaseURL,
            applyFileProtection: applyFileProtection,
            excludeFromBackup: excludeFromBackup
        )
        return latestSnapshot
    }

    /// Removes all pre-migration snapshots for `databaseURL` so full local erase leaves zero residual baby data.
    static func purgePreMigrationSnapshots(for databaseURL: URL) {
        let fm = FileManager.default
        for url in listPreMigrationSnapshots(for: databaseURL) {
            try? fm.removeItem(at: url)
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
    }
}
