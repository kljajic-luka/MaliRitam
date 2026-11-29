import Foundation

/// Persistent SQLite storage availability state for the main app coordinator.
///
/// Enforces the P0-1 durability invariant: normal caregiver writes, timers, and Undo
/// operations are permitted ONLY when connected to persistent on-disk SQLite storage.
public enum StorageConnectionState: Equatable, Sendable {
    /// Connected to on-disk persistent SQLite storage; all writes are durable.
    case persistent
    /// Protected data is temporarily unavailable (device locked / Class A lock error).
    /// Normal UI writes wait for unlock while Lock Screen intents queue in `PendingIntentSpool`.
    case deferredUnlock
    /// Hard open, migration, corruption, or disk failure. Existing on-disk files are left
    /// untouched, normal UI writes are blocked, and the calm recovery screen is presented.
    case unavailable

    public var allowsUserWrites: Bool {
        self == .persistent
    }

    public var isUnavailable: Bool {
        self == .unavailable
    }

    public var isDeferredUnlock: Bool {
        self == .deferredUnlock
    }

    /// Maps launch storage availability and any open error into the deterministic connection state.
    ///
    /// When protected data is unavailable (`isProtectedDataAvailable == false`), returns `.deferredUnlock`
    /// so the app waits for device unlock while Lock Screen intents queue in `PendingIntentSpool`.
    /// When the device is already unlocked (`isProtectedDataAvailable == true`), any persistent DB
    /// open/migration error (including `StorageError.openFailed` on disk-full or broken directory)
    /// resolves to `.unavailable` so the caregiver sees `StorageUnavailableView` ("Try again" +
    /// "Share diagnostics") instead of hanging on the splash screen.
    public static func resolveLaunchState(
        hasDatabaseURL: Bool,
        isProtectedDataAvailable: Bool,
        openError: (any Error)?
    ) -> StorageConnectionState {
        guard hasDatabaseURL else {
            return .unavailable
        }
        guard isProtectedDataAvailable else {
            return .deferredUnlock
        }
        guard openError == nil else {
            return .unavailable
        }
        return .persistent
    }
}

/// Pure zero-PII diagnostic formatting helpers shared between core tests and app diagnostics.
public enum DiagnosticsFormatting {
    public static func schemaVersionString(_ schemaVersion: Int?) -> String {
        guard let schemaVersion, schemaVersion > 0 else {
            return "unknown"
        }
        return String(schemaVersion)
    }
}
