import Foundation
import LittleRhythmCore
import OSLog

#if canImport(MetricKit) && os(iOS)
import MetricKit
#endif

#if canImport(UIKit)
import UIKit
#endif

public enum DiagnosticCategory: String, Sendable {
    case storage
    case migration
    case timers
    case backup
    case importer
    case widgets
    case liveActivity
    case lifecycle
}

/// Zero-PII observability coordinator providing category-scoped `os.Logger` instances,
/// MetricKit subscriber hooks, and plain-text technical diagnostic bundles.
public final class DiagnosticsManager: NSObject, @unchecked Sendable {
    public static let shared = DiagnosticsManager()
    public static let subsystem = "com.kljaja.littlerhythm"

    public let storage = Logger(subsystem: subsystem, category: "storage")
    public let migration = Logger(subsystem: subsystem, category: "migration")
    public let timers = Logger(subsystem: subsystem, category: "timers")
    public let backup = Logger(subsystem: subsystem, category: "backup")
    public let importer = Logger(subsystem: subsystem, category: "importer")
    public let widgets = Logger(subsystem: subsystem, category: "widgets")
    public let liveActivity = Logger(subsystem: subsystem, category: "liveActivity")
    public let lifecycle = Logger(subsystem: subsystem, category: "lifecycle")

    private let stateLock = NSLock()
    private var hasStarted = false

    private override init() {
        super.init()
    }

    public func start() {
        stateLock.lock()
        let shouldRegister = !hasStarted
        if shouldRegister {
            hasStarted = true
        }
        stateLock.unlock()

        guard shouldRegister else { return }

        #if canImport(MetricKit) && os(iOS)
        MXMetricManager.shared.add(self)
        #endif

        lifecycle.info("DiagnosticsManager started subsystem=com.kljaja.littlerhythm")
    }

    public func logger(for category: DiagnosticCategory) -> Logger {
        switch category {
        case .storage: return storage
        case .migration: return migration
        case .timers: return timers
        case .backup: return backup
        case .importer: return importer
        case .widgets: return widgets
        case .liveActivity: return liveActivity
        case .lifecycle: return lifecycle
        }
    }

    public func logVisualExportOperation(_ token: String) {
        lifecycle.info("visual_export \(token, privacy: .public)")
    }

    public func logError(_ category: DiagnosticCategory, operation: String, error: Error) {
        let log = logger(for: category)
        let nsError = error as NSError
        let structuralType = Self.redactedErrorLabel(for: error)
        log.error(
            "op=\(operation, privacy: .public) type=\(structuralType, privacy: .public) domain=\(nsError.domain, privacy: .public) code=\(nsError.code, privacy: .private)"
        )
    }

    @MainActor
    public func buildZeroPIIDiagnosticBundle(
        preferences: UserPreferences,
        schemaVersion: Int?,
        activeEventsCount: Int,
        activeCareItemsCount: Int,
        activeCareEntriesCount: Int
    ) -> String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        let deviceModelClass: String = {
            #if canImport(UIKit)
            return UIDevice.current.model
            #else
            return "Mac"
            #endif
        }()

        let privacyNote =
            preferences.preferredLocale == .srLatn
            ? "Ovaj izveštaj ne sadrži nikakve podatke o bebi ni zabeležene unose."
            : "This report contains no baby data or recorded entries."
        let formattedSchemaVersion = DiagnosticsFormatting.schemaVersionString(schemaVersion)

        return [
            "app: LittleRhythm",
            "version: \(version) (\(build))",
            "os: \(osVersion)",
            "device_model_class: \(deviceModelClass)",
            "schema_version: \(formattedSchemaVersion)",
            "wal_mode: enabled",
            "sleep_live_activity: \(preferences.sleepLiveActivityEnabled)",
            "feed_live_activity: \(preferences.feedLiveActivityEnabled)",
            "home_widget: \(preferences.homeWidgetEnabled)",
            "auto_night_hours: \(preferences.autoNightHoursEnabled)",
            "haptics: \(preferences.hapticsEnabled)",
            "brain_insights: \(preferences.brainInsightsEnabled)",
            "mom_notes: \(preferences.momNotesEnabled)",
            "theme: \(preferences.themePreference.rawValue)",
            "locale: \(preferences.preferredLocale.rawValue)",
            "active_events_count: \(activeEventsCount)",
            "active_care_items_count: \(activeCareItemsCount)",
            "active_care_entries_count: \(activeCareEntriesCount)",
            "note: \(privacyNote)",
        ].joined(separator: "\n")
    }

    @MainActor
    public func buildZeroPIIDiagnosticBundle(
        preferences: UserPreferences,
        repository: (any EventRepository)?,
        activeEventsCount: Int,
        activeCareItemsCount: Int,
        activeCareEntriesCount: Int
    ) async -> String {
        let queriedVersion = try? await repository?.schemaVersion()
        return buildZeroPIIDiagnosticBundle(
            preferences: preferences,
            schemaVersion: queriedVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount
        )
    }

    private static func redactedErrorLabel(for error: Error) -> String {
        if let storageError = error as? StorageError {
            return "StorageError.\(enumCaseName(storageError))"
        }
        if let validationError = error as? ValidationError {
            return "ValidationError.\(enumCaseName(validationError))"
        }
        if error is CareValidationError { return "CareValidationError" }
        if error is JSONBackupError { return "JSONBackupError" }
        if error is BackupCryptoError { return "BackupCryptoError" }
        if error is LegacyWebImportError { return "LegacyWebImportError" }
        if error is ExternalCSVImportError { return "ExternalCSVImportError" }
        return String(describing: type(of: error))
    }

    private static func enumCaseName(_ value: Any) -> String {
        if let label = Mirror(reflecting: value).children.first?.label {
            return label
        }
        return String(describing: value).split(separator: "(").first.map(String.init) ?? "unknown"
    }
}

#if canImport(MetricKit) && os(iOS)
extension DiagnosticsManager: MXMetricManagerSubscriber {
    public nonisolated func didReceive(_ payloads: [MXMetricPayload]) {
        lifecycle.info("MetricKit metric payloads received count=\(payloads.count, privacy: .private)")
    }

    public nonisolated func didReceive(_ payloads: [MXDiagnosticPayload]) {
        var crashCount = 0
        var hangCount = 0
        var cpuCount = 0
        var diskCount = 0
        for payload in payloads {
            crashCount += payload.crashDiagnostics?.count ?? 0
            hangCount += payload.hangDiagnostics?.count ?? 0
            cpuCount += payload.cpuExceptionDiagnostics?.count ?? 0
            diskCount += payload.diskWriteExceptionDiagnostics?.count ?? 0
        }
        lifecycle.info(
            "MetricKit diagnostic payloads received count=\(payloads.count, privacy: .private) crash=\(crashCount, privacy: .private) hang=\(hangCount, privacy: .private) cpu=\(cpuCount, privacy: .private) disk=\(diskCount, privacy: .private)"
        )
    }
}
#endif
