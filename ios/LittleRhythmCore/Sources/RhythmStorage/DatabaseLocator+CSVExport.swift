import Foundation
import RhythmContent
import RhythmDomain
import RhythmSharedBridge

extension DatabaseLocator {
    /// Writes a temporary protected CSV file excluded from device backups.
    public static func writeTemporaryCSVFile(
        _ exportResult: CSVExportResult,
        in temporaryRoot: URL = FileManager.default.temporaryDirectory
    ) throws -> URL {
        purgeTemporaryExportFiles(in: temporaryRoot)

        let fileManager = FileManager.default
        let dirURL = exportTempDirectoryURL(in: temporaryRoot)
        var dirAttrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        dirAttrs[.protectionKey] = FileProtectionType.complete
        #endif
        try fileManager.createDirectory(at: dirURL, withIntermediateDirectories: true, attributes: dirAttrs)

        let safeFilename = (exportResult.filename as NSString).lastPathComponent
        let fileURL = dirURL.appendingPathComponent(safeFilename, isDirectory: false)

        guard let data = exportResult.content.data(using: .utf8) else {
            throw StorageError.queryFailed("UTF-8 CSV encoding failed")
        }

        try data.write(to: fileURL, options: [.atomic])

        #if canImport(Darwin)
        var excludedURL = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = DeviceBackupFileRole.temporaryExport.isExcludedFromBackup
        try? excludedURL.setResourceValues(values)
        #endif

        #if os(iOS)
        try? fileManager.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: fileURL.path)
        #endif

        return fileURL
    }
}
