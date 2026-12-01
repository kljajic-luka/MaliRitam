import Foundation

/// Retention caps and OSLog excerpt limits for zero-PII pilot diagnostics (Roadmap S6).
public enum DiagnosticsArchiveLimits {
    public static let maxFileCount = 10
    public static let maxTotalBytes = 2 * 1024 * 1024
    public static let maxLogLines = 500
    public static let logWindowSeconds: TimeInterval = 24 * 60 * 60
}

/// Metadata for a single persisted diagnostic payload file used during cap enforcement.
public struct DiagnosticsArchiveEntry: Equatable, Sendable {
    public let url: URL
    public let byteCount: Int
    public let modifiedAtUtc: Date

    public init(url: URL, byteCount: Int, modifiedAtUtc: Date) {
        self.url = url
        self.byteCount = max(0, byteCount)
        self.modifiedAtUtc = modifiedAtUtc
    }
}

/// Loaded persisted MetricKit diagnostic payload alongside its modification timestamp.
public struct PersistedDiagnosticPayload: Equatable, Sendable {
    public let url: URL
    public let modifiedAtUtc: Date
    public let data: Data

    public init(url: URL, modifiedAtUtc: Date, data: Data) {
        self.url = url
        self.modifiedAtUtc = modifiedAtUtc
        self.data = data
    }
}

/// Deterministic rotation plan computed before persisting a new diagnostic payload.
public struct DiagnosticsRotationPlan: Equatable, Sendable {
    public let urlsToDelete: [URL]
    public let shouldWriteIncoming: Bool

    public init(urlsToDelete: [URL], shouldWriteIncoming: Bool) {
        self.urlsToDelete = urlsToDelete
        self.shouldWriteIncoming = shouldWriteIncoming
    }
}

/// Pure rotation and storage-cap calculations tested on Linux and Apple platforms.
public enum DiagnosticsArchivePolicy {
    public static func rotationPlan(
        existingEntries: [DiagnosticsArchiveEntry],
        incomingByteCount: Int,
        maxFileCount: Int = DiagnosticsArchiveLimits.maxFileCount,
        maxTotalBytes: Int = DiagnosticsArchiveLimits.maxTotalBytes
    ) -> DiagnosticsRotationPlan {
        let clampedCountCap = max(0, maxFileCount)
        let clampedByteCap = max(0, maxTotalBytes)
        let capDeletes = entriesToPruneToCap(
            existingEntries: existingEntries,
            maxFileCount: clampedCountCap,
            maxTotalBytes: clampedByteCap
        )

        guard incomingByteCount > 0,
            clampedCountCap > 0,
            incomingByteCount <= clampedByteCap
        else {
            return DiagnosticsRotationPlan(urlsToDelete: capDeletes, shouldWriteIncoming: false)
        }

        let sortedOldestFirst = sortedOldest(existingEntries)
        var remainingCount = sortedOldestFirst.count + 1
        var remainingBytes = sortedOldestFirst.reduce(0) { $0 + max(0, $1.byteCount) } + incomingByteCount
        var urlsToDelete: [URL] = []

        for entry in sortedOldestFirst {
            if remainingCount <= clampedCountCap && remainingBytes <= clampedByteCap {
                break
            }
            urlsToDelete.append(entry.url)
            remainingCount -= 1
            remainingBytes -= max(0, entry.byteCount)
        }

        return DiagnosticsRotationPlan(urlsToDelete: urlsToDelete, shouldWriteIncoming: true)
    }

    public static func entriesToPruneToCap(
        existingEntries: [DiagnosticsArchiveEntry],
        maxFileCount: Int = DiagnosticsArchiveLimits.maxFileCount,
        maxTotalBytes: Int = DiagnosticsArchiveLimits.maxTotalBytes
    ) -> [URL] {
        let clampedCountCap = max(0, maxFileCount)
        let clampedByteCap = max(0, maxTotalBytes)
        let sortedOldestFirst = sortedOldest(existingEntries)
        var remainingCount = sortedOldestFirst.count
        var remainingBytes = sortedOldestFirst.reduce(0) { $0 + max(0, $1.byteCount) }
        var urlsToDelete: [URL] = []

        for entry in sortedOldestFirst {
            if remainingCount <= clampedCountCap && remainingBytes <= clampedByteCap {
                break
            }
            urlsToDelete.append(entry.url)
            remainingCount -= 1
            remainingBytes -= max(0, entry.byteCount)
        }
        return urlsToDelete
    }

    public static func sortedOldest(_ entries: [DiagnosticsArchiveEntry]) -> [DiagnosticsArchiveEntry] {
        entries.sorted {
            if $0.modifiedAtUtc != $1.modifiedAtUtc {
                return $0.modifiedAtUtc < $1.modifiedAtUtc
            }
            return $0.url.lastPathComponent < $1.url.lastPathComponent
        }
    }
}

/// File-backed store for private, backup-excluded `Diagnostics/` JSON payloads (`ADR-032`).
public enum DiagnosticsArchiveStore {
    public static func ensureDirectory(
        at directoryURL: URL,
        applyFileProtection: Bool = true
    ) throws {
        let fileManager = FileManager.default
        var attributes: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        if applyFileProtection {
            attributes[.protectionKey] = FileProtectionType.complete
        }
        #else
        _ = applyFileProtection
        #endif
        try fileManager.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true,
            attributes: attributes
        )
        var existingDirAttributes: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        if applyFileProtection {
            existingDirAttributes[.protectionKey] = FileProtectionType.complete
        }
        #endif
        try? fileManager.setAttributes(existingDirAttributes, ofItemAtPath: directoryURL.path)
        try applyBackupExclusion(to: directoryURL)
    }

    @discardableResult
    public static func persistPayload(
        _ data: Data,
        in directoryURL: URL,
        now: Date = Date(),
        applyFileProtection: Bool = true,
        maxFileCount: Int = DiagnosticsArchiveLimits.maxFileCount,
        maxTotalBytes: Int = DiagnosticsArchiveLimits.maxTotalBytes
    ) throws -> URL? {
        try ensureDirectory(at: directoryURL, applyFileProtection: applyFileProtection)
        let resolvedDirectoryURL = directoryURL.resolvingSymlinksInPath()

        let existing = listEntries(in: resolvedDirectoryURL)
        let plan = DiagnosticsArchivePolicy.rotationPlan(
            existingEntries: existing,
            incomingByteCount: data.count,
            maxFileCount: maxFileCount,
            maxTotalBytes: maxTotalBytes
        )

        let fileManager = FileManager.default
        for oldURL in plan.urlsToDelete {
            try? fileManager.removeItem(at: oldURL)
        }

        guard plan.shouldWriteIncoming else {
            return nil
        }

        let filename = makeFilename(at: now)
        let targetURL = resolvedDirectoryURL.appendingPathComponent(filename, isDirectory: false)
        #if os(iOS)
        let writeOptions: Data.WritingOptions =
            applyFileProtection ? [.atomic, .completeFileProtection] : [.atomic]
        #else
        let writeOptions: Data.WritingOptions = [.atomic]
        #endif
        try data.write(to: targetURL, options: writeOptions)

        var fileAttributes: [FileAttributeKey: Any] = [
            .posixPermissions: 0o600,
            .modificationDate: now,
        ]
        #if os(iOS)
        if applyFileProtection {
            fileAttributes[.protectionKey] = FileProtectionType.complete
        }
        #endif
        try? fileManager.setAttributes(fileAttributes, ofItemAtPath: targetURL.path)
        try applyBackupExclusion(to: targetURL)
        return targetURL
    }

    public static func listEntries(in directoryURL: URL) -> [DiagnosticsArchiveEntry] {
        let resolvedDirectoryURL = directoryURL.resolvingSymlinksInPath()
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]
        guard
            let items = try? fileManager.contentsOfDirectory(
                at: resolvedDirectoryURL,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles]
            )
        else {
            return []
        }

        var entries: [DiagnosticsArchiveEntry] = []
        for url in items where url.pathExtension.lowercased() == "json" {
            let values = try? url.resourceValues(forKeys: Set(keys))
            guard values?.isRegularFile == true else { continue }
            let byteCount =
                values?.fileSize
                ?? ((try? fileManager.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue ?? 0)
            let modified =
                values?.contentModificationDate
                ?? ((try? fileManager.attributesOfItem(atPath: url.path)[.modificationDate] as? Date) ?? .distantPast)
            entries.append(DiagnosticsArchiveEntry(url: url, byteCount: byteCount, modifiedAtUtc: modified))
        }
        return DiagnosticsArchivePolicy.sortedOldest(entries)
    }

    public static func loadPayloadDataNewestFirst(
        in directoryURL: URL,
        maxFiles: Int = DiagnosticsArchiveLimits.maxFileCount
    ) -> [PersistedDiagnosticPayload] {
        let entries = listEntries(in: directoryURL).reversed().prefix(max(0, maxFiles))
        var loaded: [PersistedDiagnosticPayload] = []
        for entry in entries {
            if let data = try? Data(contentsOf: entry.url) {
                loaded.append(
                    PersistedDiagnosticPayload(url: entry.url, modifiedAtUtc: entry.modifiedAtUtc, data: data)
                )
            }
        }
        return loaded
    }

    public static func purgeArchive(in directoryURL: URL) {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: directoryURL.path) {
            try? fileManager.removeItem(at: directoryURL)
        }
    }

    private static func makeFilename(at date: Date) -> String {
        let milliseconds = Int((date.timeIntervalSince1970 * 1000.0).rounded())
        let token = UUID().uuidString.prefix(8).lowercased()
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        formatter.formatOptions = [.withYear, .withMonth, .withDay, .withTime]
        let stamp = formatter.string(from: date)
        let suffixMillis = String(format: "%03d", ((milliseconds % 1000) + 1000) % 1000)
        return "metrickit-\(stamp)-\(suffixMillis)-\(token).json"
    }

    private static func applyBackupExclusion(to url: URL) throws {
        #if canImport(Darwin)
        var mutableURL = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = DeviceBackupFileRole.diagnosticsArchive.isExcludedFromBackup
        try mutableURL.setResourceValues(values)
        #else
        _ = url
        #endif
    }
}
