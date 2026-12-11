import Foundation
import Testing

@testable import LittleRhythmCore

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

@Suite("ADR-032 Device Backup Inclusion & Cross-Device Restore Safety")
struct DeviceBackupPolicyAndRestoreTests {
    @Test("ADR-032 per-file backup policy includes only primary DB and excludes all auxiliary files")
    func adr032BackupPolicyMatrixMatchesAllFileRoles() {
        #expect(DeviceBackupFileRole.primaryDatabase.isExcludedFromBackup == false)
        #expect(DeviceBackupFileRole.preMigrationSnapshot.isExcludedFromBackup == true)
        #expect(DeviceBackupFileRole.pendingIntentSpool.isExcludedFromBackup == true)
        #expect(DeviceBackupFileRole.widgetProjection.isExcludedFromBackup == true)
        #expect(DeviceBackupFileRole.temporaryExport.isExcludedFromBackup == true)
        #expect(DeviceBackupFileRole.diagnosticsArchive.isExcludedFromBackup == true)
    }

    @Test("Primary DB + WAL/SHM keep 0o700, WAL, FULL sync & backup inclusion while auxiliary files stay excluded")
    func primaryDBIncludedWithDurabilityAndAllAuxiliaryFilesExcluded() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        _ = try FrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        #expect(store.excludeFromBackup == false)

        let now = belgradeDate(day: 30, hour: 2, minute: 30)
        try await store.saveNewEvent(
            SyntheticFixtures.makeEvent(occurredAtUtc: now, payload: .diaper(DiaperDetails(diaperType: .wet)))
        )

        let dirPerms = try FileManager.default.attributesOfItem(atPath: dir.path)[.posixPermissions] as? NSNumber
        #expect((dirPerms?.intValue ?? 0) & 0o777 == 0o700)
        let durability = try await store.durabilityStatus()
        #expect(durability.journalMode.lowercased() == "wal")
        #expect(durability.synchronousMode == 2)
        #expect(FileManager.default.fileExists(atPath: dbURL.path + "-wal"))

        let auxURLs = try await writeAuxiliaryFiles(for: dbURL, in: dir, at: now)
        // Foundation reads a missing file as "not excluded", so first make sure every file is there.
        for auxURL in auxURLs { #expect(FileManager.default.fileExists(atPath: auxURL.path)) }
        #if canImport(Darwin)
        #expect(try backupExcludedFlag(at: dbURL) == false)
        try assertSidecarsBackupFlag(for: dbURL, expectedExcluded: false, requireWALExists: true)
        for excludedURL in auxURLs { #expect(try backupExcludedFlag(at: excludedURL) == true) }
        #endif
    }

    @Test("Legacy pre-S4 excluded install clears isExcludedFromBackup on DB, WAL/SHM & parent dir idempotently")
    func legacyExcludedInstallClearsFlagIdempotentlyOnLaunch() async throws {
        let (legacyDir, legacyDBURL) = SyntheticFixtures.makeTempDatabaseURL()
        let (crashDir, crashDBURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: legacyDir) }
        defer { try? FileManager.default.removeItem(at: crashDir) }

        let now = belgradeDate(day: 30, hour: 3, minute: 10)
        let seeded = SyntheticFixtures.makeEvent(
            occurredAtUtc: now, payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )

        // Copy DB + uncheckpointed WAL/SHM while legacyStore is STILL open (simulates iOS termination).
        do {
            let legacyStore = try SQLiteEventStore(databaseURL: legacyDBURL, excludeFromBackup: true)
            try await legacyStore.saveNewEvent(seeded)
            #expect(FileManager.default.fileExists(atPath: legacyDBURL.path + "-wal"))
            try copyDatabaseFilesForDeviceRestore(from: legacyDBURL, to: crashDBURL)
            #if canImport(Darwin)
            try markLegacyExcludedTree(dir: crashDir, dbURL: crashDBURL)
            #endif
        }

        // Confirm pre-existing uncheckpointed -wal survives on disk before S4 read-only launch.
        #expect(FileManager.default.fileExists(atPath: crashDBURL.path + "-wal"))
        do {
            let upgraded = try SQLiteEventStore(databaseURL: crashDBURL)
            #expect(upgraded.excludeFromBackup == false)
            #expect(try await upgraded.fetchActiveEvents().map(\.id) == [seeded.id])
            #expect(FileManager.default.fileExists(atPath: crashDBURL.path + "-wal"))
            #if canImport(Darwin)
            try assertLegacyFlagsCleared(dir: crashDir, dbURL: crashDBURL, context: "first reopen")
            #endif
        }

        // Second launch must be idempotent and leave database integrity intact.
        let secondLaunch = try SQLiteEventStore(databaseURL: crashDBURL)
        #expect(try await secondLaunch.fetchActiveEvents().map(\.id) == [seeded.id])
        #expect(try queryIntegrityCheck(at: crashDBURL) == "ok")
        #if canImport(Darwin)
        #expect(try backupExcludedFlag(at: crashDBURL) == false)
        try assertSidecarsBackupFlag(for: crashDBURL, expectedExcluded: false, requireWALExists: false)
        #endif
    }

    @Test("Restoring backup onto a new iPhone reconciles running Sleep and Feed timers via ADR-021 fallback")
    func deviceBackupRestoreOntoNewIPhoneReconcilesRunningTimersSafely() async throws {
        let (oldDir, oldDBURL) = SyntheticFixtures.makeTempDatabaseURL()
        let (newDir, newDBURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: oldDir) }
        defer { try? FileManager.default.removeItem(at: newDir) }

        let startTime = belgradeDate(day: 30, hour: 1, minute: 0)
        let oldClock = TestClock(
            now: startTime, timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "iphone-old-boot", monotonicSeconds: 60_000.0
        )
        let (historyEventId, careItemId) = try await seedOldDeviceBackupState(at: oldDBURL, clock: oldClock)
        try copyDatabaseFilesForDeviceRestore(from: oldDBURL, to: newDBURL)

        let restoreClock = TestClock(
            now: startTime.addingTimeInterval(2700), timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "iphone-new-boot", monotonicSeconds: 25.0
        )
        let restoredStore = try SQLiteEventStore(databaseURL: newDBURL)
        let service = EventService(repository: restoredStore, clock: restoreClock)
        let care = CareTherapyService(repository: restoredStore, eventRepository: restoredStore, clock: restoreClock)
        #expect(try await service.fetchHistory(kind: nil).map(\.id) == [historyEventId])
        #expect(try await care.fetchItems(includeArchived: true).map(\.id) == [careItemId])

        let sample = restoreClock.monotonicSample()
        let sleepDraft = try #require(try await restoredStore.fetchActiveSleepDraft())
        #expect(sleepDraft.hasValidMonotonicAnchor(for: sample) == false)
        #expect(sleepDraft.hasClockRollback(at: restoreClock.now, monotonic: sample) == false)
        #expect(abs(sleepDraft.elapsedSeconds(at: restoreClock.now, monotonic: sample) - 2700.0) < 0.01)
        let schedule = SleepLiveActivitySchedule.evaluate(draft: sleepDraft, at: restoreClock.now, monotonic: sample)
        #expect(schedule.phase == .live && abs(schedule.elapsedSeconds - 2700.0) < 0.01)

        let feedDraft = try #require(try await restoredStore.fetchActiveFeedDraft())
        #expect(feedDraft.hasValidMonotonicAnchor(for: sample) == false)
        let feedCounts = feedDraft.elapsedSeconds(at: restoreClock.now, monotonic: sample)
        #expect(feedCounts == (left: 180, right: 2220, total: 2400))

        let savedSleep = try await service.stopSleepTimer()
        #expect(abs((try #require(savedSleep.sleepDurationSeconds)) - 2700.0) < 0.01)
        let savedFeed = try await service.stopFeedTimer()
        guard case .feed(let details) = savedFeed.payload else {
            Issue.record("Expected committed breast feed event after device restore")
            return
        }
        #expect(details.breastSide == .both)
        #expect(details.leftDurationSeconds == 180 && details.rightDurationSeconds == 2220)
    }

    @Test("Restored running timers stay safe when new iPhone clock is behind or backup is 36 hours old")
    func restoredRunningTimersHandleClockBehindAndStaleBackupsSafely() async throws {
        let startTime = belgradeDate(day: 28, hour: 22, minute: 0)
        try await assertClockBehindRestoreSafety(startedAt: startTime)
        try await assertStale36HourRestoreSafety(startedAt: startTime)
    }
}

extension DeviceBackupPolicyAndRestoreTests {
    private func belgradeDate(day: Int, hour: Int, minute: Int) -> Date {
        SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: day, hour: hour, minute: minute
        )
    }

    private func writeAuxiliaryFiles(for dbURL: URL, in dir: URL, at now: Date) async throws -> [URL] {
        let snapshotURL = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 1)
        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let lockURL = dir.appendingPathComponent("PendingIntentOps.lock", isDirectory: false)
        let widgetURL = dir.appendingPathComponent("WidgetProjection.json", isDirectory: false)
        try await PendingIntentSpool.shared(for: spoolURL).append(PendingIntentOp(kind: .logDiaper, queuedAtUtc: now))
        try await WidgetProjectionStore(fileURL: widgetURL).write(
            WidgetProjection(
                locale: .srLatn, babyId: BabyProfile.defaultBabyId, lastFeedUtc: nil, lastDiaperUtc: now,
                lastCompletedSleepStartUtc: nil, lastCompletedSleepEndUtc: nil, updatedAtUtc: now
            )
        )
        let csv = CSVExportResult(
            filename: "mali-ritam-zapisi-2026-11-30.csv", content: "\(CSVExporter.header)\n", rowCount: 0
        )
        return [snapshotURL, spoolURL, lockURL, widgetURL, try DatabaseLocator.writeTemporaryCSVFile(csv, in: dir)]
    }

    private func assertClockBehindRestoreSafety(startedAt startTime: Date) async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        try await seedActiveTimers(at: dbURL, start: startTime, bootId: "old-a", monotonic: 40_000.0)
        let clock = TestClock(
            now: startTime.addingTimeInterval(-180), timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "new-a", monotonicSeconds: 10.0
        )
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock)
        let sample = clock.monotonicSample()
        let sleep = try #require(try await store.fetchActiveSleepDraft())
        let feed = try #require(try await store.fetchActiveFeedDraft())
        #expect(sleep.elapsedSeconds(at: clock.now, monotonic: sample) == 0)
        #expect(sleep.hasClockRollback(at: clock.now, monotonic: sample))
        #expect(feed.elapsedSeconds(at: clock.now, monotonic: sample) == (left: 0, right: 0, total: 0))
        #expect(feed.hasClockRollback(at: clock.now, monotonic: sample))
        await #expect(throws: ValidationError.sleepEndBeforeOrEqualStart) { _ = try await service.stopSleepTimer() }
        _ = try await service.discardSleepTimer()
        _ = try await service.stopFeedTimer()
    }

    private func assertStale36HourRestoreSafety(startedAt startTime: Date) async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        try await seedActiveTimers(at: dbURL, start: startTime, bootId: "old-b", monotonic: 40_000.0)
        let clock = TestClock(
            now: startTime.addingTimeInterval(36 * 3600), timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "new-b", monotonicSeconds: 30.0
        )
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock)
        let sample = clock.monotonicSample()
        let sleep = try #require(try await store.fetchActiveSleepDraft())
        let feed = try #require(try await store.fetchActiveFeedDraft())
        #expect(sleep.isLongRunning(at: clock.now, monotonic: sample))
        #expect(feed.isLongRunning(at: clock.now, monotonic: sample))
        #expect(SleepLiveActivitySchedule.evaluate(draft: sleep, at: clock.now, monotonic: sample).phase == .calmFinal)
        await #expect(throws: ValidationError.sleepDurationExceedsMaximum(maxHours: 24)) {
            _ = try await service.stopSleepTimer()
        }
        await #expect(throws: ValidationError.invalidFeedDurationSeconds(min: 0, max: 7200)) {
            _ = try await service.stopFeedTimer()
        }
        let recovered = try await service.stopSleepTimer(endedAtUtc: startTime.addingTimeInterval(5400))
        #expect(abs((try #require(recovered.sleepDurationSeconds)) - 5400.0) < 0.01)
        _ = try await service.discardFeedTimer()
        #expect(try await store.fetchActiveFeedDraft() == nil)
    }

    private func seedOldDeviceBackupState(at dbURL: URL, clock: TestClock) async throws -> (UUID, UUID) {
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock)
        let care = CareTherapyService(repository: store, eventRepository: store, clock: clock)
        let history = try await service.logDiaper(offset: .minutesAgo(15), details: DiaperDetails(diaperType: .wet))
        let careItem = try await care.createItem(name: "Vitamin D", category: .supplement, actionVerb: .giving)
        _ = try await care.logEntry(itemId: careItem.id)
        _ = try await service.startSleepTimer(tags: [.crib])
        clock.advance(by: 300)
        _ = try await service.startFeedTimer(side: .left)
        clock.advance(by: 180)
        _ = try await service.switchFeedTimerSide(to: .right)
        return (history.id, careItem.id)
    }

    private func seedActiveTimers(at dbURL: URL, start: Date, bootId: String, monotonic: Double) async throws {
        let clock = TestClock(
            now: start, timeZone: SyntheticFixtures.belgradeTZ, bootSessionId: bootId, monotonicSeconds: monotonic
        )
        let service = EventService(repository: try SQLiteEventStore(databaseURL: dbURL), clock: clock)
        _ = try await service.startSleepTimer()
        _ = try await service.startFeedTimer(side: .left)
    }

    private func copyDatabaseFilesForDeviceRestore(from sourceDBURL: URL, to destinationDBURL: URL) throws {
        let fileManager = FileManager.default
        let destDir = destinationDBURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: destDir, withIntermediateDirectories: true)
        for suffix in ["", "-wal", "-shm"] {
            let src = URL(fileURLWithPath: sourceDBURL.path + suffix)
            let dst = URL(fileURLWithPath: destinationDBURL.path + suffix)
            if fileManager.fileExists(atPath: src.path) { try fileManager.copyItem(at: src, to: dst) }
        }
    }

    #if canImport(Darwin)
    private func backupExcludedFlag(at url: URL) throws -> Bool? {
        var freshURL = url
        freshURL.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
        return try freshURL.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
    }

    private func markLegacyExcludedTree(dir: URL, dbURL: URL) throws {
        let targets = [dir, dbURL] + ["-wal", "-shm"].map { URL(fileURLWithPath: dbURL.path + $0) }
        for target in targets where FileManager.default.fileExists(atPath: target.path) {
            var mutableURL = target
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try mutableURL.setResourceValues(values)
            #expect(try backupExcludedFlag(at: target) == true)
        }
        try assertSidecarsBackupFlag(for: dbURL, expectedExcluded: true, requireWALExists: true)
    }

    /// Directory, DB and existing `-wal`/`-shm` must all read not excluded. On failure the issue lists each flag and a
    /// re-read 300 ms later, so one red run shows whether the OS state lagged or the flag never cleared.
    private func assertLegacyFlagsCleared(dir: URL, dbURL: URL, context: String) throws {
        var targets: [(name: String, url: URL)] = [(name: "dir", url: dir), (name: "db", url: dbURL)]
        for suffix in ["-wal", "-shm"] where FileManager.default.fileExists(atPath: dbURL.path + suffix) {
            targets.append((name: suffix, url: URL(fileURLWithPath: dbURL.path + suffix)))
        }
        var flags: [Bool?] = []
        for target in targets { flags.append(try backupExcludedFlag(at: target.url)) }
        guard flags.contains(where: { $0 != false }) else { return }
        Thread.sleep(forTimeInterval: 0.3)
        var later: [Bool?] = []
        for target in targets { later.append(try backupExcludedFlag(at: target.url)) }
        let names = targets.map(\.name)
        Issue.record(
            "ADR-032 \(context): legacy exclusion not cleared for \(names). now \(flags); after 300 ms \(later)"
        )
    }

    private func assertSidecarsBackupFlag(for dbURL: URL, expectedExcluded: Bool, requireWALExists: Bool) throws {
        if requireWALExists { #expect(FileManager.default.fileExists(atPath: dbURL.path + "-wal")) }
        for suffix in ["-wal", "-shm"] {
            let sidecarURL = URL(fileURLWithPath: dbURL.path + suffix)
            if FileManager.default.fileExists(atPath: sidecarURL.path) {
                #expect(try backupExcludedFlag(at: sidecarURL) == expectedExcluded)
            }
        }
    }
    #endif

    private func queryIntegrityCheck(at dbURL: URL) throws -> String {
        var database: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { if let database { sqlite3_close_v2(database) } }
        var stmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(database, "PRAGMA integrity_check;", -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        #expect(sqlite3_step(stmt) == SQLITE_ROW)
        return String(cString: sqlite3_column_text(stmt, 0))
    }
}
