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

/// Atomic, `fsync`-backed Class C (`completeUntilFirstUserAuthentication`) JSONL spool inside
/// the private `0o700` Application Support directory (`ADR-022`).
///
/// Primary SQLite remains strictly Class A (`FileProtectionType.complete`, `ADR-004`).
public actor PendingIntentSpool {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public init() throws {
        self.fileURL = try DatabaseLocator.defaultPendingIntentSpoolURL()
    }

    /// Atomically appends `op` (idempotent on `op.id`) and `fsync`s before returning.
    public func append(_ op: PendingIntentOp) throws {
        try Self.ensureParentDirectoryExists(for: fileURL)
        let current = try readPending()
        if current.operations.contains(where: { $0.id == op.id }) {
            return
        }

        let existingLines = try Self.readRawNonEmptyLines(from: fileURL)
        let encodedLine = try Self.encodeLine(op)
        var nextLines = existingLines
        nextLines.append(encodedLine)
        try Self.writeLinesAtomicallyAndSync(nextLines, to: fileURL)
    }

    /// Reads all valid queued operations in FIFO order, skipping any malformed/truncated lines.
    public func readPending() throws -> PendingSpoolReadResult {
        let rawLines = try Self.readRawNonEmptyLines(from: fileURL)
        if rawLines.isEmpty {
            return PendingSpoolReadResult(operations: [], malformedLineCount: 0)
        }

        let decoder = Self.makeDecoder()
        var operations: [PendingIntentOp] = []
        var seenIds = Set<UUID>()
        var malformedCount = 0

        for line in rawLines {
            guard let data = line.data(using: .utf8),
                let decoded = try? decoder.decode(PendingIntentOp.self, from: data)
            else {
                malformedCount += 1
                continue
            }
            if seenIds.insert(decoded.id).inserted {
                operations.append(decoded)
            }
        }
        return PendingSpoolReadResult(operations: operations, malformedLineCount: malformedCount)
    }

    /// Atomically removes replayed operation IDs while preserving any newly appended concurrent ops.
    public func acknowledge(processedIds: Set<UUID>, dropMalformedLines: Bool = true) throws {
        let rawLines = try Self.readRawNonEmptyLines(from: fileURL)
        if rawLines.isEmpty {
            Self.purgeFile(at: fileURL)
            return
        }

        let decoder = Self.makeDecoder()
        var remainingLines: [String] = []
        for line in rawLines {
            guard let data = line.data(using: .utf8),
                let decoded = try? decoder.decode(PendingIntentOp.self, from: data)
            else {
                if !dropMalformedLines {
                    remainingLines.append(line)
                }
                continue
            }
            if !processedIds.contains(decoded.id) {
                remainingLines.append(line)
            }
        }

        if remainingLines.isEmpty {
            Self.purgeFile(at: fileURL)
        } else {
            try Self.writeLinesAtomicallyAndSync(remainingLines, to: fileURL)
        }
    }

    /// Completely wipes `PendingIntentOps.jsonl` and any temporary staging files.
    public func purge() {
        Self.purgeFile(at: fileURL)
    }

    public static func purgeFile(at fileURL: URL) {
        let fm = FileManager.default
        if fm.fileExists(atPath: fileURL.path) {
            try? fm.removeItem(at: fileURL)
        }
        let dirURL = fileURL.deletingLastPathComponent()
        let stagingPrefix = "\(fileURL.lastPathComponent).tmp."
        guard
            let items = try? fm.contentsOfDirectory(
                at: dirURL,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
        else {
            return
        }
        for item in items where item.lastPathComponent.hasPrefix(stagingPrefix) {
            try? fm.removeItem(at: item)
        }
    }
}
