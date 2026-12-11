#if canImport(Darwin)
import Foundation

/// Plants a legacy backup-exclusion mark the way an upgraded iPhone has it: already on disk, no write still pending.
///
/// Never plant it with `URLResourceValues.isExcludedFromBackup = true` when the code under test clears it right after.
/// That call marks the file at once and then marks it again from a background queue (CarbonCore's
/// `CSBackupSetItemExcluded() Spotlight Queue`). The late write can land after the clear, so the flag reads `true`
/// again for a moment and the test fails although the storage code did its job. A folder in that state also makes
/// every file inside it read as excluded.
enum LegacyBackupFlagFixture {
    /// The extended attribute and value that Foundation writes. Callers read the flag back through Foundation, so a
    /// change in how the OS stores it fails the test setup instead of letting the test pass on an unmarked file.
    private static let attributeName = "com.apple.metadata:com_apple_backup_excludeItem"
    private static let attributeValue = "com.apple.backupd"

    static func markExcluded(_ url: URL) throws {
        let value = try PropertyListSerialization.data(fromPropertyList: attributeValue, format: .binary, options: 0)
        let status = value.withUnsafeBytes { bytes in
            setxattr(url.path, attributeName, bytes.baseAddress, bytes.count, 0, 0)
        }
        guard status == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    }
}
#endif
