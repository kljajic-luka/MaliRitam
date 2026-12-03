import Foundation

/// Verified, bounded-retry clearing of a legacy `isExcludedFromBackup` flag (`ADR-032`).
///
/// The primary database directory, `.sqlite`, `-wal` and `-shm` must NOT be excluded from device backup. A silent
/// failure to clear a flag inherited from a pre-S4 install would keep a caregiver's history out of iCloud/Finder
/// backup, so every clear is read back and retried a few times. The helper never throws: it reports whether the
/// flag was verified clear so callers can log privately and try again on the next write, without ever blocking a
/// 3 a.m. log entry (`ADR-039`).
public enum BackupFlagClearing {
    /// Maximum write + read-back attempts per clear (about 30 ms of pauses in the worst case).
    public static let defaultMaxAttempts = 4

    /// Outcome of one clear: whether a read-back confirmed `false`, and how many writes it took.
    public struct Result: Equatable, Sendable {
        public let isCleared: Bool
        public let attempts: Int

        public init(isCleared: Bool, attempts: Int) {
            self.isCleared = isCleared
            self.attempts = attempts
        }
    }

    /// Writes `false` and reads it back until the read-back confirms it or `maxAttempts` is reached.
    ///
    /// - Parameters:
    ///   - skipIfAlreadyClear: Reads first and returns immediately (zero writes) when the flag already reads `false`.
    ///   - write: Writes `isExcludedFromBackup = false`. A throw counts as a failed attempt.
    ///   - read: Reads a fresh `isExcludedFromBackup` value. A throw or `nil` counts as "not verified".
    ///   - pause: Called between attempts.
    public static func clear(
        maxAttempts: Int = defaultMaxAttempts,
        skipIfAlreadyClear: Bool = false,
        write: () throws -> Void,
        read: () throws -> Bool?,
        pause: () -> Void = { Thread.sleep(forTimeInterval: 0.01) }
    ) -> Result {
        if skipIfAlreadyClear, let state = try? read(), !state {
            return Result(isCleared: true, attempts: 0)
        }
        let limit = max(1, maxAttempts)
        for attempt in 1...limit {
            if attempt > 1 { pause() }
            do {
                try write()
            } catch {
                continue
            }
            if let state = try? read(), !state {
                return Result(isCleared: true, attempts: attempt)
            }
        }
        return Result(isCleared: false, attempts: limit)
    }
}
