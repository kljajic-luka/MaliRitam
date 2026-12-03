import Foundation

extension SQLiteEventStore {
    /// Clears `isExcludedFromBackup` on `url` with fresh read-back verification (`ADR-032`, `ADR-039`).
    ///
    /// Never throws and never blocks the database: when the flag cannot be verified clear it logs privately and
    /// returns `false`, and the next write re-checks (`applySecurityAttributes`). Every write and read uses a new
    /// `URL` built from the path, so no cached resource value can mask the on-disk state.
    @discardableResult
    static func clearBackupExclusion(at url: URL, role: String, skipIfAlreadyClear: Bool) -> Bool {
        #if canImport(Darwin)
        let path = url.path
        let result = BackupFlagClearing.clear(
            skipIfAlreadyClear: skipIfAlreadyClear,
            write: {
                var target = URL(fileURLWithPath: path)
                var values = URLResourceValues()
                values.isExcludedFromBackup = false
                try target.setResourceValues(values)
            },
            read: {
                var fresh = URL(fileURLWithPath: path)
                fresh.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
                return try fresh.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
            }
        )
        if !result.isCleared {
            CoreDiagnosticsLog.backupInclusionUnverified(role: role)
        }
        return result.isCleared
        #else
        _ = (url, role, skipIfAlreadyClear)
        return true
        #endif
    }
}
