import Foundation
import RhythmDomain
import RhythmSharedBridge

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

private final class UXFrictionStoreRegistry: @unchecked Sendable {
    static let shared = UXFrictionStoreRegistry()
    private let lock = NSLock()
    private var storesByPath: [String: UXFrictionStore] = [:]

    func store(for fileURL: URL) -> UXFrictionStore {
        let canonicalKey = fileURL.standardizedFileURL.path
        lock.lock()
        defer { lock.unlock() }
        if let existing = storesByPath[canonicalKey] {
            return existing
        }
        let created = UXFrictionStore(fileURL: fileURL)
        storesByPath[canonicalKey] = created
        return created
    }
}

/// On-device rolling 14-day aggregate friction counter store persisted in private Application Support
/// (`UXFrictionCounters.json`, `0o700` dir, `0o600` file, `FileProtectionType.complete`, excluded from backup,
/// wiped on `eraseAllData()`, `ADR-029`). Stores aggregate counts only — zero PII, notes, or exact timestamps.
public actor UXFrictionStore {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public init() throws {
        self.fileURL = try DatabaseLocator.defaultUXFrictionStoreURL()
    }

    public static func shared(for fileURL: URL) -> UXFrictionStore {
        UXFrictionStoreRegistry.shared.store(for: fileURL)
    }

    public static func defaultShared() throws -> UXFrictionStore {
        let defaultURL = try DatabaseLocator.defaultUXFrictionStoreURL()
        return shared(for: defaultURL)
    }

    /// Loads the stored tracker, returning an empty tracker if missing or corrupt so logging is never blocked.
    public func load() -> UXFrictionTracker {
        guard FileManager.default.fileExists(atPath: fileURL.path),
            let data = try? Data(contentsOf: fileURL),
            let decoded = try? makeDecoder().decode(UXFrictionTracker.self, from: data)
        else {
            return UXFrictionTracker()
        }
        return decoded
    }

    /// Records a friction signal, prunes buckets older than 14 local days, and persists atomically.
    @discardableResult
    public func record(
        _ kind: UXFrictionKind,
        at now: Date,
        timeZone: TimeZone
    ) throws -> UXFrictionTracker {
        var tracker = load()
        tracker.record(kind, at: now, timeZone: timeZone)
        try persistAtomically(tracker)
        return tracker
    }

    /// One-time migration helper for legacy buckets stored inside `UserPreferences`.
    @discardableResult
    public func mergeLegacyIfNeeded(
        _ legacy: UXFrictionTracker,
        asOf now: Date,
        timeZone: TimeZone
    ) throws -> UXFrictionTracker {
        var tracker = load()
        guard !legacy.isEmpty else { return tracker }
        tracker.merge(from: legacy, asOf: now, timeZone: timeZone)
        try persistAtomically(tracker)
        return tracker
    }

    /// Returns rolling 14-day aggregate totals as of `now` in `timeZone`.
    public func totals(asOf now: Date, timeZone: TimeZone) -> UXFrictionTotals {
        load().totals(asOf: now, timeZone: timeZone)
    }

    /// Permanently deletes `UXFrictionCounters.json` and any staging file (invoked on Erase).
    public func purge() {
        let fileManager = FileManager.default
        let stagingURL = Self.stagingURL(for: fileURL)
        for target in [fileURL, stagingURL] where fileManager.fileExists(atPath: target.path) {
            try? fileManager.removeItem(at: target)
        }
    }

    // MARK: - Atomic Protected File I/O

    private func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private func makeDecoder() -> JSONDecoder {
        JSONDecoder()
    }

    private static func stagingURL(for targetURL: URL) -> URL {
        targetURL
            .deletingLastPathComponent()
            .appendingPathComponent(targetURL.lastPathComponent + ".tmp", isDirectory: false)
    }

    private func persistAtomically(_ tracker: UXFrictionTracker) throws {
        let dirURL = fileURL.deletingLastPathComponent()
        try ensurePrivateParentDirectory(at: dirURL)

        let payload = try makeEncoder().encode(tracker)
        let tempURL = Self.stagingURL(for: fileURL)

        try writeAndSyncFile(payload, to: tempURL)
        try applySecurityAttributes(to: tempURL)

        guard rename(tempURL.path, fileURL.path) == 0 else {
            let code = errno
            try? FileManager.default.removeItem(at: tempURL)
            throw StorageError.queryFailed("UXFrictionCounters rename failed (errno \(code))")
        }

        try applySecurityAttributes(to: fileURL)
        bestEffortSyncDirectory(at: dirURL)
    }

    private func ensurePrivateParentDirectory(at directoryURL: URL) throws {
        var attributes: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        attributes[.protectionKey] = FileProtectionType.complete
        #endif
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true,
            attributes: attributes
        )
        _ = chmod(directoryURL.path, 0o700)
    }

    private func writeAndSyncFile(_ data: Data, to destinationURL: URL) throws {
        let fileDescriptor = open(destinationURL.path, O_WRONLY | O_CREAT | O_TRUNC, 0o600)
        guard fileDescriptor >= 0 else {
            let code = errno
            throw StorageError.openFailed("UXFrictionCounters open failed (errno \(code))")
        }
        defer { _ = close(fileDescriptor) }

        try data.withUnsafeBytes { rawBuffer in
            guard let baseAddress = rawBuffer.baseAddress else { return }
            var totalWritten = 0
            while totalWritten < rawBuffer.count {
                let written = write(
                    fileDescriptor,
                    baseAddress.advanced(by: totalWritten),
                    rawBuffer.count - totalWritten
                )
                if written < 0 {
                    if errno == EINTR { continue }
                    throw StorageError.queryFailed("UXFrictionCounters write failed (errno \(errno))")
                }
                if written == 0 {
                    throw StorageError.queryFailed("UXFrictionCounters short write")
                }
                totalWritten += written
            }
        }

        _ = fchmod(fileDescriptor, 0o600)
        #if canImport(Darwin)
        if fcntl(fileDescriptor, F_FULLFSYNC) != 0 && fsync(fileDescriptor) != 0 {
            throw StorageError.queryFailed("UXFrictionCounters fsync failed (errno \(errno))")
        }
        #else
        guard fsync(fileDescriptor) == 0 else {
            throw StorageError.queryFailed("UXFrictionCounters fsync failed (errno \(errno))")
        }
        #endif
    }

    private func applySecurityAttributes(to targetURL: URL) throws {
        _ = chmod(targetURL.path, 0o600)
        #if canImport(Darwin)
        var mutableURL = targetURL
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        do {
            try mutableURL.setResourceValues(resourceValues)
        } catch {
            throw StorageError.backupExclusionFailed(error.localizedDescription)
        }
        #endif

        #if os(iOS)
        do {
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete],
                ofItemAtPath: targetURL.path
            )
        } catch {
            throw StorageError.fileProtectionFailed(error.localizedDescription)
        }
        #endif
    }

    private func bestEffortSyncDirectory(at directoryURL: URL) {
        let dirDescriptor = open(directoryURL.path, O_RDONLY)
        guard dirDescriptor >= 0 else { return }
        _ = fsync(dirDescriptor)
        _ = close(dirDescriptor)
    }
}
