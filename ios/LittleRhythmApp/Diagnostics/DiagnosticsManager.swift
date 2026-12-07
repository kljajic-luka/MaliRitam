import Foundation
import LittleRhythmCore
import OSLog

#if canImport(MetricKit) && os(iOS)
import MetricKit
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
/// MetricKit archive persistence, 24h redacted `OSLogStore` excerpts, and plain-text bundles.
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
    private let archiveLock = NSLock()
    private var hasStarted = false
    private let diagnosticsDirectoryURLProvider: @Sendable () throws -> URL
    private let applyFileProtection: Bool
    private let maxFileCount: Int
    private let maxTotalBytes: Int
    let customOSLogExcerptProvider: (@Sendable (Date) -> (lines: [String], errorNote: String?))?

    init(
        diagnosticsDirectoryURL: @escaping @Sendable () throws -> URL = {
            try DatabaseLocator.defaultDiagnosticsDirectoryURL()
        },
        applyFileProtection: Bool = true,
        maxFileCount: Int = DiagnosticsArchiveLimits.maxFileCount,
        maxTotalBytes: Int = DiagnosticsArchiveLimits.maxTotalBytes,
        osLogExcerptProvider: (@Sendable (Date) -> (lines: [String], errorNote: String?))? = nil
    ) {
        self.diagnosticsDirectoryURLProvider = diagnosticsDirectoryURL
        self.applyFileProtection = applyFileProtection
        self.maxFileCount = maxFileCount
        self.maxTotalBytes = maxTotalBytes
        self.customOSLogExcerptProvider = osLogExcerptProvider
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

    public nonisolated func persistMetricKitDiagnosticData(
        _ jsonData: Data,
        recordedAt: Date = Date()
    ) {
        do {
            let dirURL = try diagnosticsDirectoryURLProvider()
            _ = try archiveLock.withLock {
                try DiagnosticsArchiveStore.persistPayload(
                    jsonData,
                    in: dirURL,
                    now: recordedAt,
                    applyFileProtection: applyFileProtection,
                    maxFileCount: maxFileCount,
                    maxTotalBytes: maxTotalBytes
                )
            }
        } catch {
            logError(.storage, operation: "persistMetricKitPayload", error: error)
        }
    }

    public nonisolated func loadPersistedMetricKitSummaries() -> [MetricKitDiagnosticSummary] {
        guard let dirURL = try? diagnosticsDirectoryURLProvider() else {
            return []
        }
        let payloads = archiveLock.withLock {
            DiagnosticsArchiveStore.loadPayloadDataNewestFirst(in: dirURL)
        }
        return payloads.compactMap { item in
            MetricKitDiagnosticParser.summarize(data: item.data, fallbackDate: item.modifiedAtUtc)
        }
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
            persistMetricKitDiagnosticData(payload.jsonRepresentation(), recordedAt: payload.timeStampEnd)
        }
        lifecycle.info(
            "MetricKit diagnostic payloads received count=\(payloads.count, privacy: .private) crash=\(crashCount, privacy: .private) hang=\(hangCount, privacy: .private) cpu=\(cpuCount, privacy: .private) disk=\(diskCount, privacy: .private)"
        )
    }
}
#endif
