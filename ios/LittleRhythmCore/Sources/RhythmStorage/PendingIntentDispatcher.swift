import Foundation
import RhythmDomain

/// Result of routing a Lock Screen Live Activity or Shortcut mutation across Class A SQLite and Class C spool.
public enum PendingIntentOutcome<Value: Sendable>: Sendable {
    case committed(Value)
    case spooled(PendingIntentOp)
}

/// Coordinates direct Class A SQLite execution when unlocked and falls back to the Class C
/// `PendingIntentOps.jsonl` spool whenever protected data is unavailable or SQLite throws a lock/auth/open error.
///
/// Guarantees an intent only succeeds when EITHER durable SQLite commit OR durable `fsync` spool succeeds.
public enum PendingIntentDispatcher {
    public static func executeOrSpool<Value: Sendable>(
        operation: PendingIntentOp,
        isProtectedDataAvailable: @Sendable () async -> Bool,
        spool: PendingIntentSpool,
        commit: @Sendable () async throws -> Value
    ) async throws -> PendingIntentOutcome<Value> {
        if await isProtectedDataAvailable() {
            do {
                let committedValue = try await commit()
                return .committed(committedValue)
            } catch {
                guard isDatabaseLockOrAccessError(error) else {
                    throw error
                }
            }
        }

        try await spool.append(operation)
        return .spooled(operation)
    }

    /// Distinguishes Class A lock/auth/open/I/O failures from normal domain validation or state errors.
    public static func isDatabaseLockOrAccessError(_ error: any Error) -> Bool {
        if let storageError = error as? StorageError {
            return isStorageAccessFailure(storageError)
        }
        if error is ValidationError || error is CareValidationError {
            return false
        }
        return isSystemPermissionOrIOFailure(error as NSError)
    }

    private static func isStorageAccessFailure(_ error: StorageError) -> Bool {
        switch error {
        case .openFailed, .fileProtectionFailed:
            return true
        case .queryFailed(let detail):
            let lower = detail.lowercased()
            let lockTokens = [
                "authorization denied",
                "not authorized",
                "unable to open",
                "disk i/o error",
                "readonly",
                "read-only",
                "operation not permitted",
                "permission denied",
                "database is locked",
                "busy",
            ]
            return lockTokens.contains { lower.contains($0) }
        case .migrationFailed,
            .eventNotFound,
            .activeSleepAlreadyRunning,
            .noActiveSleepDraft,
            .activeFeedAlreadyRunning,
            .noActiveFeedDraft,
            .babyNotFound,
            .careItemNotFound,
            .careEntryNotFound,
            .duplicateCareIdempotencyKey,
            .backupExclusionFailed:
            return false
        }
    }

    private static func isSystemPermissionOrIOFailure(_ nsError: NSError) -> Bool {
        if nsError.domain == NSCocoaErrorDomain {
            let permissionCodes: Set<Int> = [
                NSFileReadNoPermissionError,
                NSFileWriteNoPermissionError,
                NSFileReadUnknownError,
                NSFileWriteUnknownError,
            ]
            return permissionCodes.contains(nsError.code)
        }
        if nsError.domain == NSPOSIXErrorDomain {
            // EPERM (1), EIO (5), EACCES (13), EBUSY (16), EROFS (30)
            let posixLockCodes: Set<Int> = [1, 5, 13, 16, 30]
            return posixLockCodes.contains(nsError.code)
        }
        return false
    }
}
