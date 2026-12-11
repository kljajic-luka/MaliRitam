import Foundation
import RhythmDomain

extension Notification.Name {
    public static let littleRhythmStoreDidMutate = Notification.Name("com.kljaja.littlerhythm.storeDidMutate")
}

/// Resolves protected local database paths, sanitized App Group widget paths,
/// and temporary export/import staging cleanup.
public enum DatabaseLocator {
    public static let databaseDirectoryName = "LittleRhythm"
    public static let databaseFilename = "little-rhythm.sqlite"
    public static let diagnosticsDirectoryName = "Diagnostics"
    public static let exportDirectoryName = "LittleRhythmExports"
    public static let visualExportDirectoryName = "visual-exports"
    public static let importStagingDirectoryName = "LittleRhythmImportStaging"
    public static let defaultAppGroupIdentifier = "group.com.kljaja.littlerhythm"
    public static let appGroupInfoPlistKey = "LittleRhythmAppGroupIdentifier"
    public static let widgetProjectionFilename = "WidgetProjection.json"
    public static let pendingIntentSpoolFilename = "PendingIntentOps.jsonl"

    public static func defaultDatabaseURL() throws -> URL {
        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return
            appSupport
            .appendingPathComponent(databaseDirectoryName, isDirectory: true)
            .appendingPathComponent(databaseFilename, isDirectory: false)
    }

    public static func diagnosticsDirectoryURL(forDatabaseURL databaseURL: URL) -> URL {
        databaseURL
            .deletingLastPathComponent()
            .appendingPathComponent(diagnosticsDirectoryName, isDirectory: true)
    }

    public static func defaultDiagnosticsDirectoryURL() throws -> URL {
        let databaseURL = try defaultDatabaseURL()
        return diagnosticsDirectoryURL(forDatabaseURL: databaseURL)
    }

    public static func pendingIntentSpoolURL(forDatabaseURL databaseURL: URL) -> URL {
        databaseURL
            .deletingLastPathComponent()
            .appendingPathComponent(pendingIntentSpoolFilename, isDirectory: false)
    }

    public static func defaultPendingIntentSpoolURL() throws -> URL {
        let databaseURL = try defaultDatabaseURL()
        return pendingIntentSpoolURL(forDatabaseURL: databaseURL)
    }

    /// The app always uses the default `temporaryRoot`. A test passes its own folder, so that a purge
    /// by another test cannot delete the files it is checking.
    public static func exportTempDirectoryURL(in temporaryRoot: URL = FileManager.default.temporaryDirectory) -> URL {
        temporaryRoot.appendingPathComponent(exportDirectoryName, isDirectory: true)
    }

    public static func visualExportTempDirectoryURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(visualExportDirectoryName, isDirectory: true)
    }

    public static func importStagingDirectoryURL(
        in temporaryRoot: URL = FileManager.default.temporaryDirectory
    ) -> URL {
        temporaryRoot.appendingPathComponent(importStagingDirectoryName, isDirectory: true)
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
        #if canImport(Darwin)
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)?
            .appendingPathComponent(widgetProjectionFilename, isDirectory: false)
        #else
        _ = appGroupIdentifier
        return nil
        #endif
    }

    /// Removes temporary CSV export and import staging files immediately on launch,
    /// after share/import completion, and during full local erase.
    public static func purgeTemporaryExportFiles(in temporaryRoot: URL = FileManager.default.temporaryDirectory) {
        let fileManager = FileManager.default
        for dir in [exportTempDirectoryURL(in: temporaryRoot), importStagingDirectoryURL(in: temporaryRoot)]
        where fileManager.fileExists(atPath: dir.path) {
            try? fileManager.removeItem(at: dir)
        }
    }

    /// Removes temporary visual PNG exports on sheet dismiss, next app launch, and full local erase.
    /// Intentionally isolated from `purgeTemporaryExportFiles()` so `.background` handoff to
    /// Viber/WhatsApp/Instagram does not delete the shared PNG mid-flight.
    public static func purgeVisualExportTempFiles() {
        let fileManager = FileManager.default
        let dir = visualExportTempDirectoryURL()
        if fileManager.fileExists(atPath: dir.path) {
            try? fileManager.removeItem(at: dir)
        }
    }

    /// Removes persisted MetricKit diagnostics archives during full local data erase.
    public static func purgeDiagnosticsFiles(forDatabaseURL databaseURL: URL? = nil) {
        let dirURL: URL?
        if let databaseURL {
            dirURL = diagnosticsDirectoryURL(forDatabaseURL: databaseURL)
        } else {
            dirURL = try? defaultDiagnosticsDirectoryURL()
        }
        guard let dirURL, FileManager.default.fileExists(atPath: dirURL.path) else {
            return
        }
        try? FileManager.default.removeItem(at: dirURL)
    }
}
