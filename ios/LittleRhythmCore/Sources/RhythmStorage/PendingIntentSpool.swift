import Foundation
import RhythmDomain
import RhythmSharedBridge

/// Operation types supported by the locked-device Class C `PendingIntentOps.jsonl` spool.
public enum PendingIntentOperationKind: String, Codable, Hashable, Sendable {
    case stopSleep
    case switchBreastSide
    case togglePauseFeed
    case stopFeed
    case startSleep
    case startFeed
    case logFeed
    case logDiaper
}

/// Sanitized, zero-PII queued intent mutation stored in `PendingIntentOps.jsonl` when Class A SQLite is locked.
/// Never stores baby names, free-text notes, or private care items.
public struct PendingIntentOp: Codable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let kind: PendingIntentOperationKind
    public let queuedAtUtc: Date
    public let enteredTimeZoneId: String
    public let bootSessionId: String?
    public let monotonicSeconds: Double?
    public let breastSide: BreastSide?
    public let feedMethod: FeedMethod?
    public let diaperType: DiaperType?

    public init(
        id: UUID = UUID(),
        kind: PendingIntentOperationKind,
        queuedAtUtc: Date,
        enteredTimeZoneId: String = TimeZone.current.identifier,
        monotonicSample: MonotonicSample? = nil,
        breastSide: BreastSide? = nil,
        feedMethod: FeedMethod? = nil,
        diaperType: DiaperType? = nil
    ) {
        self.id = id
        self.kind = kind
        self.queuedAtUtc = queuedAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.bootSessionId = monotonicSample?.bootSessionId
        self.monotonicSeconds = monotonicSample?.continuousSeconds
        self.breastSide = breastSide
        self.feedMethod = feedMethod
        self.diaperType = diaperType
    }

    public var monotonicSample: MonotonicSample? {
        guard let bootSessionId,
            let monotonicSeconds,
            !bootSessionId.isEmpty,
            monotonicSeconds.isFinite,
            monotonicSeconds >= 0
        else {
            return nil
        }
        return MonotonicSample(bootSessionId: bootSessionId, continuousSeconds: monotonicSeconds)
    }
}

/// Result of reading `PendingIntentOps.jsonl`, preserving valid entries even if a line was truncated.
public struct PendingSpoolReadResult: Equatable, Sendable {
    public let operations: [PendingIntentOp]
    public let malformedLineCount: Int

    public init(operations: [PendingIntentOp], malformedLineCount: Int) {
        self.operations = operations
        self.malformedLineCount = malformedLineCount
    }
}

private final class PendingSpoolRegistry: @unchecked Sendable {
    static let shared = PendingSpoolRegistry()
    private let lock = NSLock()
    private var spoolsByPath: [String: PendingIntentSpool] = [:]

    func spool(for fileURL: URL) -> PendingIntentSpool {
        let canonicalKey = fileURL.standardizedFileURL.path
        lock.lock()
        defer { lock.unlock() }
        if let existing = spoolsByPath[canonicalKey] {
            return existing
        }
        let created = PendingIntentSpool(fileURL: fileURL)
        spoolsByPath[canonicalKey] = created
        return created
    }
}

/// Atomic, `fsync`-backed Class C (`completeUntilFirstUserAuthentication`) JSONL spool inside
/// the private `0o700` Application Support directory (`ADR-022`).
///
/// Serializes both in-process callers (via `shared(for:)`) and cross-instance/process callers
/// (via an exclusive `flock` sibling lock file `PendingIntentOps.lock`).
public actor PendingIntentSpool {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public init() throws {
        self.fileURL = try DatabaseLocator.defaultPendingIntentSpoolURL()
    }

    public static func shared(for fileURL: URL) -> PendingIntentSpool {
        PendingSpoolRegistry.shared.spool(for: fileURL)
    }

    public static func defaultShared() throws -> PendingIntentSpool {
        let defaultURL = try DatabaseLocator.defaultPendingIntentSpoolURL()
        return shared(for: defaultURL)
    }

    /// Atomically appends `operation` (idempotent on `operation.id`) and `fsync`s before returning.
    public func append(_ operation: PendingIntentOp) throws {
        try Self.ensureParentDirectoryExists(for: fileURL)
        try Self.withExclusiveFileLock(for: fileURL) {
            let current = try Self.readPendingUnlocked(from: fileURL)
            if current.operations.contains(where: { $0.id == operation.id }) {
                return
            }
            var nextLines = try Self.readRawNonEmptyLines(from: fileURL)
            nextLines.append(try Self.encodeLine(operation))
            try Self.writeLinesAtomicallyAndSync(nextLines, to: fileURL)
        }
    }

    /// Reads all valid queued operations in FIFO order, skipping any malformed/truncated lines.
    public func readPending() throws -> PendingSpoolReadResult {
        guard FileManager.default.fileExists(atPath: fileURL.deletingLastPathComponent().path) else {
            return PendingSpoolReadResult(operations: [], malformedLineCount: 0)
        }
        return try Self.withExclusiveFileLock(for: fileURL) {
            try Self.readPendingUnlocked(from: fileURL)
        }
    }

    /// Atomically removes replayed operation IDs while preserving any newly appended concurrent operations.
    public func acknowledge(processedIds: Set<UUID>, dropMalformedLines: Bool = true) throws {
        guard FileManager.default.fileExists(atPath: fileURL.deletingLastPathComponent().path) else {
            return
        }
        try Self.withExclusiveFileLock(for: fileURL) {
            try Self.acknowledgeUnlocked(
                at: fileURL,
                processedIds: processedIds,
                dropMalformedLines: dropMalformedLines
            )
        }
    }

    /// Completely wipes `PendingIntentOps.jsonl` and any temporary staging files.
    public func purge() {
        Self.purgeFile(at: fileURL)
    }

    public static func purgeFile(at fileURL: URL) {
        let dirURL = fileURL.deletingLastPathComponent()
        guard FileManager.default.fileExists(atPath: dirURL.path) else {
            return
        }
        if (try? withExclusiveFileLock(for: fileURL, body: { removeSpoolAndStagingUnlocked(at: fileURL) })) == nil {
            removeSpoolAndStagingUnlocked(at: fileURL)
        }
    }
}
