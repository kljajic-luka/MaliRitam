import Foundation

/// Canonical per-file iOS device/iCloud backup inclusion policy (`ADR-032`, amending `ADR-004`).
///
/// Only the primary SQLite database (`little-rhythm.sqlite`, `-wal`, `-shm`) is included in the
/// parent's own encrypted iCloud or Finder device backup while keeping `FileProtectionType.complete`.
/// All auxiliary, derived, and temporary files remain excluded (`isExcludedFromBackup = true`).
public enum DeviceBackupFileRole: String, CaseIterable, Sendable {
    case primaryDatabase
    case preMigrationSnapshot
    case pendingIntentSpool
    case widgetProjection
    case temporaryExport
    case diagnosticsArchive

    /// Target value for `URLResourceValues.isExcludedFromBackup` under `ADR-032`.
    public var isExcludedFromBackup: Bool {
        switch self {
        case .primaryDatabase:
            return false
        case .preMigrationSnapshot, .pendingIntentSpool, .widgetProjection,
            .temporaryExport, .diagnosticsArchive:
            return true
        }
    }
}
