import Foundation

#if canImport(OSLog)
import OSLog
#endif

/// Zero-PII core observability logger guarded by `#if canImport(OSLog)` so Linux builds stay identical.
/// All dynamic values are marked `privacy: .private`; never logs baby names, notes, dates, or volumes.
enum CoreDiagnosticsLog {
    private static let subsystem = "com.kljaja.littlerhythm"

    #if canImport(OSLog)
    private static let storage = Logger(subsystem: subsystem, category: "storage")
    private static let migration = Logger(subsystem: subsystem, category: "migration")
    private static let timers = Logger(subsystem: subsystem, category: "timers")
    private static let backup = Logger(subsystem: subsystem, category: "backup")
    private static let sync = Logger(subsystem: subsystem, category: "sync")
    #endif

    static func databaseOpened(schemaVersion: Int, excludeFromBackup: Bool) {
        #if canImport(OSLog)
        storage.info(
            "sqlite_open mode=disk schema=\(schemaVersion, privacy: .private) exclude_backup=\(excludeFromBackup, privacy: .private)"
        )
        #else
        _ = (schemaVersion, excludeFromBackup)
        #endif
    }

    static func databaseOpenFailed(error: any Error) {
        #if canImport(OSLog)
        let nsError = error as NSError
        let kind = String(describing: type(of: error))
        storage.error(
            "sqlite_open_failed type=\(kind, privacy: .private) domain=\(nsError.domain, privacy: .private) code=\(nsError.code, privacy: .private)"
        )
        #else
        _ = error
        #endif
    }

    static func migrationCompleted(fromVersion: Int, toVersion: Int) {
        #if canImport(OSLog)
        migration.info(
            "sqlite_migrate_ok from=\(fromVersion, privacy: .private) to=\(toVersion, privacy: .private)"
        )
        #else
        _ = (fromVersion, toVersion)
        #endif
    }

    static func migrationFailed(targetVersion: Int, error: any Error) {
        #if canImport(OSLog)
        let nsError = error as NSError
        let kind = String(describing: type(of: error))
        migration.error(
            "sqlite_migrate_failed target=\(targetVersion, privacy: .private) type=\(kind, privacy: .private) domain=\(nsError.domain, privacy: .private) code=\(nsError.code, privacy: .private)"
        )
        #else
        _ = (targetVersion, error)
        #endif
    }

    static func preMigrationSnapshotCreated(fromVersion: Int) {
        #if canImport(OSLog)
        migration.info("sqlite_snapshot_created from=\(fromVersion, privacy: .private)")
        #else
        _ = fromVersion
        #endif
    }

    static func preMigrationSnapshotRestored() {
        #if canImport(OSLog)
        migration.notice("sqlite_snapshot_restored")
        #endif
    }

    static func backupReplaceAllRestored(eventsCount: Int, careItemsCount: Int, careEntriesCount: Int) {
        #if canImport(OSLog)
        backup.info(
            "backup_restore mode=replace events=\(eventsCount, privacy: .private) care_items=\(careItemsCount, privacy: .private) care_entries=\(careEntriesCount, privacy: .private)"
        )
        #else
        _ = (eventsCount, careItemsCount, careEntriesCount)
        #endif
    }

    static func backupMergeRestored(
        insertedEvents: Int,
        updatedEvents: Int,
        insertedCareEntries: Int,
        updatedCareEntries: Int
    ) {
        #if canImport(OSLog)
        backup.info(
            "backup_restore mode=merge ins_events=\(insertedEvents, privacy: .private) upd_events=\(updatedEvents, privacy: .private) ins_care=\(insertedCareEntries, privacy: .private) upd_care=\(updatedCareEntries, privacy: .private)"
        )
        #else
        _ = (insertedEvents, updatedEvents, insertedCareEntries, updatedCareEntries)
        #endif
    }

    /// A legacy `isExcludedFromBackup` flag could not be verified clear after bounded retries (`ADR-032`, `ADR-039`).
    static func backupInclusionUnverified(role: String) {
        #if canImport(OSLog)
        backup.error("backup_inclusion_unverified role=\(role, privacy: .private)")
        #else
        _ = role
        #endif
    }

    static func databaseErased() {
        #if canImport(OSLog)
        storage.notice("sqlite_erased")
        #endif
    }

    static func intentSpoolReplayed(queuedCount: Int, appliedCount: Int, malformedCount: Int) {
        #if canImport(OSLog)
        timers.info(
            "spool_replay_ok queued=\(queuedCount, privacy: .private) applied=\(appliedCount, privacy: .private) malformed=\(malformedCount, privacy: .private)"
        )
        #else
        _ = (queuedCount, appliedCount, malformedCount)
        #endif
    }

    static func intentSpoolReplayPaused(processedCount: Int, error: any Error) {
        #if canImport(OSLog)
        let nsError = error as NSError
        timers.notice(
            "spool_replay_paused processed=\(processedCount, privacy: .private) domain=\(nsError.domain, privacy: .private) code=\(nsError.code, privacy: .private)"
        )
        #else
        _ = (processedCount, error)
        #endif
    }

    static func sleepTimerStopped(durationSeconds: Int, fromSpoolReplay: Bool) {
        #if canImport(OSLog)
        timers.info(
            "timer_stop kind=sleep dur_s=\(durationSeconds, privacy: .private) spool=\(fromSpoolReplay, privacy: .private)"
        )
        #else
        _ = (durationSeconds, fromSpoolReplay)
        #endif
    }

    static func feedTimerStopped(durationSeconds: Int, fromSpoolReplay: Bool) {
        #if canImport(OSLog)
        timers.info(
            "timer_stop kind=feed dur_s=\(durationSeconds, privacy: .private) spool=\(fromSpoolReplay, privacy: .private)"
        )
        #else
        _ = (durationSeconds, fromSpoolReplay)
        #endif
    }

    static func sleepTimerDiscarded(restoredPrevious: Bool) {
        #if canImport(OSLog)
        timers.info("timer_discard kind=sleep restored=\(restoredPrevious, privacy: .private)")
        #else
        _ = restoredPrevious
        #endif
    }

    static func feedTimerDiscarded(restoredPrevious: Bool) {
        #if canImport(OSLog)
        timers.info("timer_discard kind=feed restored=\(restoredPrevious, privacy: .private)")
        #else
        _ = restoredPrevious
        #endif
    }

    static func syncEnabled(isOwner: Bool, seedCount: Int) {
        #if canImport(OSLog)
        sync.info(
            "zajedno_enabled owner=\(isOwner, privacy: .private) seeded=\(seedCount, privacy: .private)"
        )
        #else
        _ = (isOwner, seedCount)
        #endif
    }

    static func syncStopped() {
        #if canImport(OSLog)
        sync.notice("zajedno_stopped")
        #endif
    }

    static func syncBatchPrepared(wireCount: Int, filteredCount: Int) {
        #if canImport(OSLog)
        sync.info(
            "zajedno_batch wire=\(wireCount, privacy: .private) filtered=\(filteredCount, privacy: .private)"
        )
        #else
        _ = (wireCount, filteredCount)
        #endif
    }

    static func syncRemoteApplied(recordCount: Int, changeCount: Int, didMutate: Bool) {
        #if canImport(OSLog)
        sync.info(
            "zajedno_remote records=\(recordCount, privacy: .private) changes=\(changeCount, privacy: .private) mutated=\(didMutate, privacy: .private)"
        )
        #else
        _ = (recordCount, changeCount, didMutate)
        #endif
    }

    static func syncError(operation: String, error: any Error) {
        #if canImport(OSLog)
        let nsError = error as NSError
        sync.error(
            "zajedno_error op=\(operation, privacy: .private) domain=\(nsError.domain, privacy: .private) code=\(nsError.code, privacy: .private)"
        )
        #else
        _ = (operation, error)
        #endif
    }
}
