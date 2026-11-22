import Foundation

public extension Notification.Name {
    static let littleRhythmStoreDidMutate = Notification.Name("com.kljaja.littlerhythm.storeDidMutate")
}

/// Resolves protected local database paths, sanitized App Group widget paths,
/// and temporary export/import staging cleanup.
public enum DatabaseLocator {
    public static let databaseDirectoryName = "LittleRhythm"
    public static let databaseFilename = "little-rhythm.sqlite"
    public static let exportDirectoryName = "LittleRhythmExports"
    public static let importStagingDirectoryName = "LittleRhythmImportStaging"
    public static let defaultAppGroupIdentifier = "group.com.kljaja.littlerhythm"
    public static let appGroupInfoPlistKey = "LittleRhythmAppGroupIdentifier"
    public static let widgetProjectionFilename = "WidgetProjection.json"

    public static func defaultDatabaseURL() throws -> URL {
        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return appSupport
            .appendingPathComponent(databaseDirectoryName, isDirectory: true)
            .appendingPathComponent(databaseFilename, isDirectory: false)
    }

    public static func exportTempDirectoryURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(exportDirectoryName, isDirectory: true)
    }

    public static func importStagingDirectoryURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(importStagingDirectoryName, isDirectory: true)
    }

    public static func resolvedAppGroupIdentifier(bundle: Bundle = .main) -> String {
        if let configured = bundle.object(forInfoDictionaryKey: appGroupInfoPlistKey) as? String {
            let trimmed = configured.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && !trimmed.contains("$(") {
                return trimmed
            }
        }
        return defaultAppGroupIdentifier
    }

    public static func widgetProjectionURL(
        appGroupIdentifier: String = resolvedAppGroupIdentifier()
    ) -> URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appendingPathComponent(widgetProjectionFilename, isDirectory: false)
    }

    /// Removes temporary CSV export and import staging files immediately on launch,
    /// after share/import completion, and during full local erase.
    public static func purgeTemporaryExportFiles() {
        let fm = FileManager.default
        for dir in [exportTempDirectoryURL(), importStagingDirectoryURL()] {
            if fm.fileExists(atPath: dir.path) {
                try? fm.removeItem(at: dir)
            }
        }
    }

    public static func writeTemporaryCSVFile(_ exportResult: CSVExportResult) throws -> URL {
        purgeTemporaryExportFiles()

        let fm = FileManager.default
        let dirURL = exportTempDirectoryURL()
        var dirAttrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        dirAttrs[.protectionKey] = FileProtectionType.complete
        #endif
        try fm.createDirectory(at: dirURL, withIntermediateDirectories: true, attributes: dirAttrs)

        let safeFilename = (exportResult.filename as NSString).lastPathComponent
        let fileURL = dirURL.appendingPathComponent(safeFilename, isDirectory: false)

        guard let data = exportResult.content.data(using: .utf8) else {
            throw StorageError.queryFailed("UTF-8 CSV encoding failed")
        }

        try data.write(to: fileURL, options: [.atomic])

        var excludedURL = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? excludedURL.setResourceValues(values)

        #if os(iOS)
        try? fm.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: fileURL.path)
        #endif

        return fileURL
    }
}
