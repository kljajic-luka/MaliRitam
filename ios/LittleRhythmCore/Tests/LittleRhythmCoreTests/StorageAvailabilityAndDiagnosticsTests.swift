import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Storage Availability State Machine, Lock Classification & Diagnostics Schema Formatting")
struct StorageAvailabilityAndDiagnosticsTests {
    @Test("Lock and Class A access errors are distinguished from hard corruption, migration, and disk-full errors")
    func lockErrorClassificationSeparatesTransientLockFromHardFailures() {
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(StorageError.openFailed("unable to open")) == true
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(StorageError.fileProtectionFailed("locked")) == true
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(StorageError.queryFailed("database is locked")) == true
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(StorageError.queryFailed("authorization denied"))
                == true
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                NSError(domain: NSCocoaErrorDomain, code: NSFileReadNoPermissionError)
            ) == true
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                NSError(domain: NSPOSIXErrorDomain, code: 13)
            ) == true
        )

        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                StorageError.migrationFailed(version: 3, detail: "schema mismatch")
            ) == false
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                StorageError.queryFailed("file is not a database")
            ) == false
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                StorageError.queryFailed("database disk image is malformed")
            ) == false
        )
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                StorageError.backupExclusionFailed("resource value rejected")
            ) == false
        )
        #expect(PendingIntentDispatcher.isDatabaseLockOrAccessError(ValidationError.duplicateSubmission) == false)
        // ENOSPC (28) = no space left on device: hard disk failure, not a transient lock.
        #expect(
            PendingIntentDispatcher.isDatabaseLockOrAccessError(
                NSError(domain: NSPOSIXErrorDomain, code: 28)
            ) == false
        )
    }

    @Test("StorageConnectionState permits user writes exclusively when connected to persistent disk storage")
    func storageConnectionStateWriteGateInvariants() {
        #expect(StorageConnectionState.persistent.allowsUserWrites == true)
        #expect(StorageConnectionState.persistent.isUnavailable == false)
        #expect(StorageConnectionState.persistent.isDeferredUnlock == false)

        #expect(StorageConnectionState.deferredUnlock.allowsUserWrites == false)
        #expect(StorageConnectionState.deferredUnlock.isUnavailable == false)
        #expect(StorageConnectionState.deferredUnlock.isDeferredUnlock == true)

        #expect(StorageConnectionState.unavailable.allowsUserWrites == false)
        #expect(StorageConnectionState.unavailable.isUnavailable == true)
        #expect(StorageConnectionState.unavailable.isDeferredUnlock == false)
    }

    @Test("Launch state maps missing URL and unlocked open errors to unavailable, and locked Class A to deferredUnlock")
    func launchStateResolution() {
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: false,
                isProtectedDataAvailable: true,
                openError: nil
            ) == .unavailable
        )
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: false,
                openError: nil
            ) == .deferredUnlock
        )
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: true,
                openError: nil
            ) == .persistent
        )
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: true,
                openError: StorageError.queryFailed("database is locked")
            ) == .unavailable
        )
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: true,
                openError: StorageError.migrationFailed(version: 3, detail: "corrupt")
            ) == .unavailable
        )
    }

    @Test("Unlocked StorageError.openFailed resolves to unavailable while locked device resolves to deferredUnlock")
    func unlockedOpenFailedResolvesUnavailableWhileLockedResolvesDeferredUnlock() {
        let openFailed = StorageError.openFailed("unable to open database file (SQLITE_CANTOPEN)")
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: true,
                openError: openFailed
            ) == .unavailable
        )
        #expect(
            StorageConnectionState.resolveLaunchState(
                hasDatabaseURL: true,
                isProtectedDataAvailable: false,
                openError: openFailed
            ) == .deferredUnlock
        )
    }

    @Test("Corrupted on-disk database resolves to unavailable without modifying the original file")
    func corruptedOnDiskDatabasePreservesFileAndResolvesUnavailable() throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let originalBytes = Data("not-a-valid-sqlite-header-bytes".utf8)
        try originalBytes.write(to: dbURL, options: [.atomic])

        var caughtError: (any Error)?
        do {
            _ = try SQLiteEventStore(databaseURL: dbURL, applyFileProtection: false, excludeFromBackup: false)
        } catch {
            caughtError = error
        }

        let openError = try #require(caughtError)
        let resolvedState = StorageConnectionState.resolveLaunchState(
            hasDatabaseURL: true,
            isProtectedDataAvailable: true,
            openError: openError
        )
        #expect(resolvedState == .unavailable)
        #expect(resolvedState.allowsUserWrites == false)

        let afterBytes = try Data(contentsOf: dbURL)
        #expect(afterBytes == originalBytes)
    }

    @Test("Diagnostics schema version reports unknown when schema query fails or returns non-positive value")
    func diagnosticsSchemaVersionFormatting() {
        #expect(DiagnosticsFormatting.schemaVersionString(3) == "3")
        #expect(DiagnosticsFormatting.schemaVersionString(2) == "2")
        #expect(DiagnosticsFormatting.schemaVersionString(nil) == "unknown")
        #expect(DiagnosticsFormatting.schemaVersionString(0) == "unknown")
        #expect(DiagnosticsFormatting.schemaVersionString(-1) == "unknown")
    }
}
