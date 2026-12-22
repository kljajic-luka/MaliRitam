import Foundation
import LittleRhythmCore

private struct AssertionFailure: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

private func check(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw AssertionFailure(message: message)
    }
}

private func checkEqual<T: Equatable>(_ lhs: T, _ rhs: T, _ label: String = "") throws {
    if lhs != rhs {
        let prefix = label.isEmpty ? "" : "\(label): "
        throw AssertionFailure(message: "\(prefix)Expected \(rhs), got \(lhs)")
    }
}

private func expectThrows<E: Error & Equatable>(
    _ expected: E,
    _ label: String,
    _ block: () throws -> Void
) throws {
    do {
        try block()
        throw AssertionFailure(message: "\(label): expected error \(expected) but succeeded")
    } catch let error as E {
        try checkEqual(error, expected, label)
    } catch {
        throw AssertionFailure(message: "\(label): expected \(expected), got \(error)")
    }
}

private func expectAsyncThrows<E: Error & Equatable>(
    _ expected: E,
    _ label: String,
    _ block: () async throws -> Void
) async throws {
    do {
        try await block()
        throw AssertionFailure(message: "\(label): expected error \(expected) but succeeded")
    } catch let error as E {
        try checkEqual(error, expected, label)
    } catch {
        throw AssertionFailure(message: "\(label): expected \(expected), got \(error)")
    }
}

private final class MutableTestClock: Clock, @unchecked Sendable {
    private let lock = NSLock()
    private var _now: Date
    private var _timeZone: TimeZone

    init(now: Date, timeZone: TimeZone) {
        self._now = now
        self._timeZone = timeZone
    }

    var now: Date {
        lock.lock()
        defer { lock.unlock() }
        return _now
    }

    var timeZone: TimeZone {
        lock.lock()
        defer { lock.unlock() }
        return _timeZone
    }

    func setNow(_ date: Date) {
        lock.lock()
        _now = date
        lock.unlock()
    }

    func advance(by seconds: TimeInterval) {
        lock.lock()
        _now = _now.addingTimeInterval(seconds)
        lock.unlock()
    }
}

private enum Fixtures {
    static let gmt = TimeZone.gmt
    static let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? TimeZone.gmt
    static let newYork = TimeZone(identifier: "America/New_York") ?? TimeZone.gmt

    static func date(
        in tz: TimeZone,
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int = 0
    ) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        return cal.date(from: DateComponents(
            timeZone: tz,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: 0
        )) ?? Date(timeIntervalSince1970: 0)
    }

    static func makeEvent(
        id: UUID = UUID(),
        occurredAtUtc: Date,
        tz: TimeZone = belgrade,
        payload: EventPayload,
        deletedAtUtc: Date? = nil
    ) -> BabyEvent {
        BabyEvent(
            id: id,
            occurredAtUtc: occurredAtUtc,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: occurredAtUtc),
            payload: payload,
            createdAtUtc: occurredAtUtc,
            updatedAtUtc: occurredAtUtc,
            deletedAtUtc: deletedAtUtc,
            revision: 1
        )
    }

    static func makeTempDB() -> (dir: URL, dbURL: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LittleRhythmCLI-\(UUID().uuidString)", isDirectory: true)
        return (dir, dir.appendingPathComponent("little-rhythm.sqlite"))
    }
}

private enum CoreTestRunner {
    private static func writeSeedStore(
        dbURL: URL,
        event: BabyEvent,
        draft: ActiveSleepDraft,
        prefs: UserPreferences
    ) async throws {
        let store = try SQLiteEventStore(databaseURL: dbURL)
        try await store.saveNewEvent(event)
        try await store.saveActiveSleepDraft(draft)
        try await store.savePreferences(prefs)
    }

    static func run() async {
        var tests: [(String, @Sendable () async throws -> Void)] = []

        func register(_ name: String, _ body: @escaping @Sendable () async throws -> Void) {
            tests.append((name, body))
        }

        // MARK: - 1. EventValidator (6 checks)
        let validator = EventValidator()
        let baseNow = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 14, minute: 30)

        register("validator_sparse_feed_diaper_valid") {
            try validator.validateNewEvent(
                occurredAtUtc: baseNow,
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                payload: .feed(FeedDetails()),
                now: baseNow
            )
            try validator.validateNewEvent(
                occurredAtUtc: baseNow,
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                payload: .diaper(DiaperDetails()),
                now: baseNow
            )
        }

        register("validator_future_skew_boundaries") {
            let maxSkew = TimeInterval(EventValidator.maxFutureSkewSeconds)
            try validator.validateNewEvent(
                occurredAtUtc: baseNow.addingTimeInterval(maxSkew),
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                payload: .diaper(DiaperDetails(diaperType: .wet)),
                now: baseNow
            )
            try expectThrows(
                ValidationError.futureTimestamp(maxAllowedSkewSeconds: EventValidator.maxFutureSkewSeconds),
                "skew+1"
            ) {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow.addingTimeInterval(maxSkew + 1),
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .diaper(DiaperDetails(diaperType: .wet)),
                    now: baseNow
                )
            }
        }

        register("validator_sleep_order_and_24h_limit") {
            let start = baseNow.addingTimeInterval(-3600)
            try expectThrows(ValidationError.sleepEndBeforeOrEqualStart, "equal") {
                try validator.validateNewEvent(
                    occurredAtUtc: start,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .sleep(SleepDetails(endedAtUtc: start)),
                    now: baseNow
                )
            }
            try expectThrows(ValidationError.sleepEndBeforeOrEqualStart, "before") {
                try validator.validateNewEvent(
                    occurredAtUtc: start,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .sleep(SleepDetails(endedAtUtc: start.addingTimeInterval(-60))),
                    now: baseNow
                )
            }
            try validator.validateNewEvent(
                occurredAtUtc: baseNow.addingTimeInterval(-24 * 3600),
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                payload: .sleep(SleepDetails(endedAtUtc: baseNow)),
                now: baseNow
            )
            try expectThrows(ValidationError.sleepDurationExceedsMaximum(maxHours: 24), ">24h") {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow.addingTimeInterval(-(24 * 3600 + 60)),
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .sleep(SleepDetails(endedAtUtc: baseNow)),
                    now: baseNow
                )
            }
        }

        register("validator_bottle_volume_and_cross_fields") {
            for ml in [1, 120, 500] {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .feed(FeedDetails(method: .bottle, volumeMl: ml)),
                    now: baseNow
                )
            }
            for ml in [0, -15, 501] {
                try expectThrows(ValidationError.invalidVolumeMl(min: 1, max: 500), "ml \(ml)") {
                    try validator.validateNewEvent(
                        occurredAtUtc: baseNow,
                        enteredTimeZoneId: Fixtures.belgrade.identifier,
                        payload: .feed(FeedDetails(method: .bottle, volumeMl: ml)),
                        now: baseNow
                    )
                }
            }
            try expectThrows(ValidationError.breastSideRequiresBreastFeed, "bottle+side") {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .feed(FeedDetails(method: .bottle, breastSide: .left)),
                    now: baseNow
                )
            }
            try expectThrows(ValidationError.volumeRequiresBottleFeed, "breast+ml") {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .feed(FeedDetails(method: .breast, volumeMl: 90)),
                    now: baseNow
                )
            }
        }

        register("validator_invalid_timezone_rejected") {
            try expectThrows(ValidationError.invalidTimeZone("Mars/Olympus"), "invalid tz") {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow,
                    enteredTimeZoneId: "Mars/Olympus",
                    payload: .diaper(DiaperDetails()),
                    now: baseNow
                )
            }
        }

        register("validator_sanitize_nickname") {
            try check(try validator.sanitizeNickname(nil) == nil, "nil")
            try check(try validator.sanitizeNickname("  \n\t ") == nil, "blank")
            try checkEqual(try validator.sanitizeNickname("  Sunce  "), "Sunce", "trimmed")
            let maxNick = String(repeating: "a", count: EventValidator.maxNicknameLength)
            try checkEqual(try validator.sanitizeNickname(maxNick), maxNick, "max32")
            let overNick = String(repeating: "a", count: EventValidator.maxNicknameLength + 1)
            try expectThrows(ValidationError.invalidNicknameLength(max: 32), "over32") {
                _ = try validator.sanitizeNickname(overNick)
            }
        }

        // MARK: - 2. SQLiteEventStore (4 checks)

        register("sqlite_schema_v3_and_backup_policy") {
            func isExcluded(_ url: URL) throws -> Bool? {
                var target = url
                target.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
                return try target.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
            }

            let (dir, dbURL) = Fixtures.makeTempDB()
            defer { try? FileManager.default.removeItem(at: dir) }
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 30, hour: 2, minute: 30)
            _ = try CLIFrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)

            do {
                let store = try SQLiteEventStore(databaseURL: dbURL)
                try checkEqual(try await store.schemaVersion(), 3, "schemaVersion")
                let durability = try await store.durabilityStatus()
                try checkEqual(durability.journalMode.lowercased(), "wal", "live WAL mode")
                try checkEqual(durability.synchronousMode, 2, "live PRAGMA synchronous = FULL")
                try await store.saveNewEvent(
                    Fixtures.makeEvent(occurredAtUtc: now, payload: .diaper(DiaperDetails(diaperType: .wet)))
                )
                try checkEqual(try isExcluded(dbURL), false, "ADR-032 primary DB included")
                try check(FileManager.default.fileExists(atPath: dbURL.path + "-wal"), "ADR-032 WAL sidecar exists")
                for suffix in ["-wal", "-shm"] {
                    let sidecar = URL(fileURLWithPath: dbURL.path + suffix)
                    if FileManager.default.fileExists(atPath: sidecar.path) {
                        try checkEqual(try isExcluded(sidecar), false, "ADR-032 sidecar \(suffix) included")
                    }
                }
            }

            let (crashDir, crashDBURL) = Fixtures.makeTempDB()
            defer { try? FileManager.default.removeItem(at: crashDir) }
            do {
                let legacy = try SQLiteEventStore(databaseURL: dbURL, excludeFromBackup: true)
                let legacyEvent = Fixtures.makeEvent(
                    occurredAtUtc: now.addingTimeInterval(60),
                    payload: .diaper(DiaperDetails(diaperType: .dirty))
                )
                try await legacy.saveNewEvent(legacyEvent)
                try check(FileManager.default.fileExists(atPath: dbURL.path + "-wal"), "legacy WAL exists while open")
                try FileManager.default.createDirectory(at: crashDir, withIntermediateDirectories: true)
                for suffix in ["", "-wal", "-shm"] {
                    let src = URL(fileURLWithPath: dbURL.path + suffix)
                    let dst = URL(fileURLWithPath: crashDBURL.path + suffix)
                    if FileManager.default.fileExists(atPath: src.path) {
                        try FileManager.default.copyItem(at: src, to: dst)
                        // The attribute itself, not URLResourceValues: see LegacyBackupFlagFixture in the tests.
                        let mark = try PropertyListSerialization.data(
                            fromPropertyList: "com.apple.backupd", format: .binary, options: 0
                        )
                        let status = mark.withUnsafeBytes { bytes in
                            setxattr(
                                dst.path, "com.apple.metadata:com_apple_backup_excludeItem",
                                bytes.baseAddress, bytes.count, 0, 0
                            )
                        }
                        try checkEqual(status, 0, "legacy mark\(suffix) written")
                        try checkEqual(try isExcluded(dst), true, "legacy pre-crash\(suffix) excluded")
                    }
                }
            }
            let reopened = try SQLiteEventStore(databaseURL: crashDBURL)
            try checkEqual(try await reopened.schemaVersion(), 3, "post-crash schemaVersion")
            try checkEqual(try isExcluded(crashDBURL), false, "ADR-032 reopen clears legacy DB exclusion")
            try check(FileManager.default.fileExists(atPath: crashDBURL.path + "-wal"), "post-crash WAL preserved")
            for suffix in ["-wal", "-shm"] {
                let sidecar = URL(fileURLWithPath: crashDBURL.path + suffix)
                if FileManager.default.fileExists(atPath: sidecar.path) {
                    try checkEqual(try isExcluded(sidecar), false, "ADR-032 reopen clears legacy \(suffix) exclusion")
                }
            }

            let snapURL = SQLiteEventStore.preMigrationSnapshotURL(for: dbURL, fromVersion: 1)
            try checkEqual(try isExcluded(snapURL), true, "ADR-032 pre-migration snapshot excluded")

            let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
            try await PendingIntentSpool.shared(for: spoolURL).append(PendingIntentOp(kind: .logDiaper, queuedAtUtc: now))
            try checkEqual(try isExcluded(spoolURL), true, "ADR-032 PendingIntentOps.jsonl excluded")
            let lockURL = dir.appendingPathComponent("PendingIntentOps.lock", isDirectory: false)
            try checkEqual(try isExcluded(lockURL), true, "ADR-032 PendingIntentOps.lock excluded")

            let widgetURL = dir.appendingPathComponent("WidgetProjection.json", isDirectory: false)
            try await WidgetProjectionStore(fileURL: widgetURL).write(
                WidgetProjection(
                    locale: .srLatn, babyId: BabyProfile.defaultBabyId, lastFeedUtc: nil, lastDiaperUtc: now,
                    lastCompletedSleepStartUtc: nil, lastCompletedSleepEndUtc: nil, updatedAtUtc: now
                )
            )
            try checkEqual(try isExcluded(widgetURL), true, "ADR-032 WidgetProjection.json excluded")
        }

        register("sqlite_persistence_across_reopen") {
            let (dir, dbURL) = Fixtures.makeTempDB()
            defer { try? FileManager.default.removeItem(at: dir) }

            let t0 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 2, minute: 15)
            let feed = Fixtures.makeEvent(
                occurredAtUtc: t0,
                payload: .feed(FeedDetails(method: .breast, breastSide: .left))
            )
            let draft = ActiveSleepDraft(
                startedAtUtc: t0.addingTimeInterval(600),
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                enteredUtcOffsetSeconds: Fixtures.belgrade.secondsFromGMT(for: t0),
                createdAtUtc: t0.addingTimeInterval(600)
            )
            let prefs = UserPreferences(
                hasCompletedOnboarding: true,
                themePreference: .night,
                autoNightHoursEnabled: true,
                hapticsEnabled: false,
                momNotesEnabled: true,
                sleepLiveActivityEnabled: true,
                optionalBabyNickname: "Malo Sunce",
                includeNicknameInHandoffShare: false,
                preferredLocale: .srLatn
            )

            try await writeSeedStore(dbURL: dbURL, event: feed, draft: draft, prefs: prefs)

            let reopened = try SQLiteEventStore(databaseURL: dbURL)
            let events = try await reopened.fetchActiveEvents(kind: nil, from: nil, to: nil)
            try checkEqual(events, [feed], "events reopened")
            try checkEqual(try await reopened.fetchActiveSleepDraft(), draft, "draft reopened")
            try checkEqual(try await reopened.loadPreferences(), prefs, "prefs reopened")
        }

        register("sqlite_atomic_sleep_commit_and_double_stop") {
            let store = try SQLiteEventStore(inMemory: true)
            let start = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 1, minute: 0)
            let draft = ActiveSleepDraft(
                startedAtUtc: start,
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                enteredUtcOffsetSeconds: 3600,
                createdAtUtc: start
            )

            try await store.saveActiveSleepDraft(draft)
            try await expectAsyncThrows(StorageError.activeSleepAlreadyRunning, "duplicate draft") {
                try await store.saveActiveSleepDraft(draft)
            }
            try await expectAsyncThrows(ValidationError.sleepEndBeforeOrEqualStart, "invalid end") {
                _ = try await store.commitActiveSleep(endedAtUtc: start, newEventId: UUID(), now: start)
            }
            try check(try await store.fetchActiveSleepDraft() != nil, "draft preserved on invalid end")

            let end = start.addingTimeInterval(3600)
            let committedId = UUID()
            let event = try await store.commitActiveSleep(endedAtUtc: end, newEventId: committedId, now: end)
            try checkEqual(event.id, committedId, "committed id")
            try check(try await store.fetchActiveSleepDraft() == nil, "draft cleared")

            try await expectAsyncThrows(StorageError.noActiveSleepDraft, "double stop") {
                _ = try await store.commitActiveSleep(endedAtUtc: end.addingTimeInterval(60), newEventId: UUID(), now: end)
            }
            let sleeps = try await store.fetchActiveEvents(kind: .sleep, from: nil, to: nil)
            try checkEqual(sleeps.count, 1, "single sleep committed")
        }

        register("sqlite_edit_soft_delete_restore_erase_all") {
            let (dir, dbURL) = Fixtures.makeTempDB()
            defer { try? FileManager.default.removeItem(at: dir) }

            let t0 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 3, minute: 10)
            let original = Fixtures.makeEvent(
                occurredAtUtc: t0,
                payload: .feed(FeedDetails(method: .bottle, volumeMl: 80))
            )

            let store = try SQLiteEventStore(databaseURL: dbURL)
            try await store.saveNewEvent(original)

            var edited = original
            let tEdited = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 2, minute: 55)
            edited.occurredAtUtc = tEdited
            edited.payload = .feed(FeedDetails(method: .bottle, volumeMl: 95))
            edited.updatedAtUtc = t0.addingTimeInterval(300)

            let updated = try await store.updateEvent(edited)
            try checkEqual(updated.revision, 2, "edit revision")
            let afterEdit = try await store.fetchActiveEvents(kind: nil, from: nil, to: nil)
            try checkEqual(afterEdit.count, 1, "single row after edit")
            try checkEqual(afterEdit.first?.occurredAtUtc, tEdited, "edited timestamp")

            let deleted = try await store.softDeleteEvent(id: original.id, at: t0.addingTimeInterval(400))
            try check(deleted.isDeleted, "soft deleted")
            try checkEqual(deleted.revision, 3, "delete revision")
            try check(try await store.fetchActiveEvents(kind: nil, from: nil, to: nil).isEmpty, "hidden after delete")

            let restored = try await store.restoreEvent(id: original.id, at: t0.addingTimeInterval(410))
            try check(!restored.isDeleted, "restored")
            try checkEqual(restored.revision, 4, "restore revision")
            try checkEqual(try await store.fetchActiveEvents(kind: nil, from: nil, to: nil).count, 1, "visible after restore")

            try await store.savePreferences(UserPreferences(hasCompletedOnboarding: true, optionalBabyNickname: "Beba"))
            try await store.eraseAllData()

            let reopened = try SQLiteEventStore(databaseURL: dbURL)
            try check(try await reopened.fetchActiveEvents(kind: nil, from: nil, to: nil).isEmpty, "active empty after erase")
            try check(try await reopened.fetchEvent(id: original.id, includeDeleted: true) == nil, "tombstone gone after erase")
            try checkEqual(try await reopened.loadPreferences(), UserPreferences(), "prefs reset after erase")
        }

        // MARK: - 3. EventService & Snapshots (9 checks)

        register("service_double_tap_dedupe_and_distinct") {
            let t0 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 3, minute: 0)
            let clock = MutableTestClock(now: t0, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
            clock.advance(by: 1.0)
            try await expectAsyncThrows(ValidationError.duplicateSubmission, "double tap 1s") {
                _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
            }
            _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .right))
            clock.advance(by: 3.0)
            _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .right))

            let feeds = try await service.fetchHistory(kind: .feed)
            try checkEqual(feeds.count, 3, "feed count")
        }

        register("service_home_snapshot_occurrence_and_last_side") {
            let t0 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
            let clock = MutableTestClock(now: t0, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            let newer = try await service.logFeed(
                offset: .minutesAgo(30),
                details: FeedDetails(method: .breast, breastSide: .right)
            )
            clock.advance(by: 10)
            _ = try await service.logFeed(
                offset: .custom(t0.addingTimeInterval(-4 * 3600)),
                details: FeedDetails(method: .bottle, volumeMl: 90)
            )

            let home = try await service.homeSnapshot()
            try checkEqual(home.lastFeed?.id, newer.id, "latest by occurrence")
            try checkEqual(home.lastBreastSideMemory?.side, .right, "last breast side")
            try check(home.lastDiaper == nil, "no diaper")
            try check(home.lastCompletedSleep == nil, "no sleep")
        }

        register("service_three_day_gap_calm_behavior") {
            let day1 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 18, hour: 22, minute: 14)
            let clock = MutableTestClock(now: day1, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            let oldFeed = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
            clock.advance(by: 72 * 3600)

            let home = try await service.homeSnapshot()
            try checkEqual(home.lastFeed?.id, oldFeed.id, "old feed retained on Home")

            let checkup = try await service.checkupSnapshot(range: .last24Hours)
            try check(checkup.isEmpty, "24h checkup empty")
            try checkEqual(checkup.totalRecordedCount, 0, "totalRecordedCount")

            let handoff = try await service.shiftHandoffSnapshot()
            try checkEqual(handoff.lastFeed?.id, oldFeed.id, "handoff keeps last feed")
            try check(handoff.recentLast24h.isEmpty, "handoff 24h empty")
        }

        register("service_shift_handoff_cap_and_active_timer") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
            let clock = MutableTestClock(now: now.addingTimeInterval(-36 * 3600), timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            let oldDiaper = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .wet))

            clock.setNow(now.addingTimeInterval(-6 * 3600))
            _ = try await service.logFeed(offset: .now, details: FeedDetails(method: .bottle, volumeMl: 70))
            clock.advance(by: 3600)
            _ = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .dirty))
            clock.advance(by: 3600)
            let f2 = try await service.logFeed(offset: .now, details: FeedDetails(method: .breast, breastSide: .left))
            clock.advance(by: 3600)
            let d2 = try await service.logDiaper(offset: .now, details: DiaperDetails(diaperType: .both))
            clock.advance(by: 1800)
            _ = try await service.startSleepTimer()

            clock.setNow(now)
            let handoff = try await service.shiftHandoffSnapshot()
            try check(handoff.isLocalSleepTimerRunning, "running sleep timer flagged")
            try checkEqual(handoff.lastFeed?.id, f2.id, "lastFeed")
            try checkEqual(handoff.lastDiaper?.id, d2.id, "lastDiaper")
            try check(handoff.lastDiaper?.id != oldDiaper.id, "not old diaper")
            try checkEqual(handoff.recentLast24h.count, 3, "capped at 3")
            try checkEqual(handoff.recentLast24h.first?.id, d2.id, "newest recent first")
        }

        register("service_midnight_sleep_once_in_checkup") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
            let clock = MutableTestClock(now: now, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            let midnightSleep = try await service.logCompletedSleep(
                startedAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 23, minute: 30),
                endedAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 2, minute: 15)
            )
            let edgeSleep = try await service.logCompletedSleep(
                startedAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 18, hour: 22, minute: 45),
                endedAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 19, hour: 1, minute: 15)
            )

            let checkup = try await service.checkupSnapshot(range: .lastThreeLocalDates)
            try checkEqual(checkup.totalRecordedCount, 2, "total count")
            let flat = checkup.groups.flatMap(\.events)
            try checkEqual(flat.filter { $0.id == midnightSleep.id }.count, 1, "midnight sleep once")
            try checkEqual(flat.filter { $0.id == edgeSleep.id }.count, 1, "edge sleep once")
            try checkEqual(
                checkup.groups.first(where: { $0.localDateKey == "2026-11-20" })?.events.first?.id,
                midnightSleep.id,
                "midnight grouped on start date"
            )
            try checkEqual(
                checkup.groups.first(where: { $0.localDateKey == "2026-11-19" })?.events.first?.id,
                edgeSleep.id,
                "edge grouped on first overlap day"
            )
        }

        register("service_belgrade_dst_spring_and_fall") {
            let springStart = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 3, day: 29, hour: 1, minute: 30)
            let springEnd = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 3, day: 29, hour: 3, minute: 30)

            let clock = MutableTestClock(now: springEnd, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            let springSleep = try await service.logCompletedSleep(startedAtUtc: springStart, endedAtUtc: springEnd)
            try checkEqual(springSleep.sleepDurationSeconds, 3600, "spring forward 1h")

            let utcFallStart = Fixtures.date(in: Fixtures.gmt, year: 2026, month: 10, day: 24, hour: 23, minute: 30)
            let utcFallEnd = Fixtures.date(in: Fixtures.gmt, year: 2026, month: 10, day: 25, hour: 1, minute: 30)

            clock.setNow(utcFallEnd)
            let fallSleep = try await service.logCompletedSleep(startedAtUtc: utcFallStart, endedAtUtc: utcFallEnd)
            try checkEqual(fallSleep.sleepDurationSeconds, 7200, "fall back 2h")
            try checkEqual(fallSleep.enteredUtcOffsetSeconds, 7200, "CEST offset")
        }

        register("draft_clock_rollback_and_long_running_threshold") {
            let start = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 2, minute: 0)
            let draft = ActiveSleepDraft(
                startedAtUtc: start,
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                enteredUtcOffsetSeconds: 3600,
                createdAtUtc: start
            )

            let rolledBack = start.addingTimeInterval(-600)
            try check(draft.hasClockRollback(at: rolledBack), "rollback detected")
            try checkEqual(draft.elapsedSeconds(at: rolledBack), 0, "clamped at 0")

            let before8h = start.addingTimeInterval(7 * 3600 + 59 * 60)
            try check(!draft.hasClockRollback(at: before8h), "not rolled back")
            try check(!draft.isLongRunning(at: before8h), "under 8h")

            let at8h = start.addingTimeInterval(8 * 3600)
            try check(draft.isLongRunning(at: at8h), "at 8h")
        }

        register("theme_resolver_all_modes_and_night_hours") {
            let tz = Fixtures.belgrade
            let d2059 = Fixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 20, minute: 59)
            let d2100 = Fixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 21, minute: 0)
            let d0629 = Fixtures.date(in: tz, year: 2026, month: 11, day: 22, hour: 6, minute: 29)
            let d0630 = Fixtures.date(in: tz, year: 2026, month: 11, day: 22, hour: 6, minute: 30)

            try checkEqual(ThemeResolver.resolve(preference: .day, autoNightHoursEnabled: true, systemIsDark: true, now: d2100, timeZone: tz), .day)
            try checkEqual(ThemeResolver.resolve(preference: .night, autoNightHoursEnabled: false, systemIsDark: false, now: d2059, timeZone: tz), .night)
            try checkEqual(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: false, systemIsDark: true, now: d0630, timeZone: tz), .night)
            try checkEqual(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: false, systemIsDark: false, now: d2100, timeZone: tz), .day)
            try checkEqual(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d2059, timeZone: tz), .day)
            try checkEqual(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d2100, timeZone: tz), .night)
            try checkEqual(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d0629, timeZone: tz), .night)
            try checkEqual(ThemeResolver.resolve(preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: d0630, timeZone: tz), .day)
        }

        register("service_save_preferences_sanitizes_nickname") {
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store)

            try await service.savePreferences(UserPreferences(optionalBabyNickname: "  Zvezda  "))
            let loaded = try await service.loadPreferences()
            try checkEqual(loaded.optionalBabyNickname, "Zvezda")

            try await service.savePreferences(UserPreferences(optionalBabyNickname: "   "))
            let cleared = try await service.loadPreferences()
            try check(cleared.optionalBabyNickname == nil, "blank cleared")
        }

        // MARK: - 4. Formatting, CSV & Copy Safety (5 checks)

        register("formatter_serbian_three_form_plurals") {
            let minCases: [(Int, String)] = [
                (0, "0 minuta"), (1, "1 minut"), (2, "2 minuta"), (3, "3 minuta"),
                (4, "4 minuta"), (5, "5 minuta"), (11, "11 minuta"), (12, "12 minuta"),
                (14, "14 minuta"), (21, "21 minut"), (22, "22 minuta"), (25, "25 minuta")
            ]
            for (n, expected) in minCases {
                try checkEqual(
                    SerbianFormatter.formatPlural(count: n, one: "minut", few: "minuta", many: "minuta"),
                    expected,
                    "min \(n)"
                )
            }
            try checkEqual(SerbianFormatter.formatPlural(count: 1, one: "sat", few: "sata", many: "sati"), "1 sat")
            try checkEqual(SerbianFormatter.formatPlural(count: 2, one: "sat", few: "sata", many: "sati"), "2 sata")
            try checkEqual(SerbianFormatter.formatPlural(count: 5, one: "sat", few: "sata", many: "sati"), "5 sati")
            try checkEqual(SerbianFormatter.formatPlural(count: 11, one: "sat", few: "sata", many: "sati"), "11 sati")
            try checkEqual(SerbianFormatter.formatPlural(count: 21, one: "sat", few: "sata", many: "sati"), "21 sat")
        }

        register("formatter_observation_time_and_travel_offset") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 15, minute: 0)

            let today = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 2, minute: 14),
                payload: .diaper(DiaperDetails(diaperType: .wet))
            )
            try checkEqual(
                SerbianFormatter.formatObservationTime(today, now: now, displayTimeZone: Fixtures.belgrade),
                "danas u 02:14"
            )

            let yesterday = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 22, minute: 14),
                payload: .feed(FeedDetails())
            )
            try checkEqual(
                SerbianFormatter.formatObservationTime(yesterday, now: now, displayTimeZone: Fixtures.belgrade),
                "juče u 22:14"
            )

            let olderSameYear = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 18, hour: 8, minute: 5),
                payload: .diaper(DiaperDetails())
            )
            try checkEqual(
                SerbianFormatter.formatObservationTime(olderSameYear, now: now, displayTimeZone: Fixtures.belgrade),
                "18. nov u 08:05"
            )

            let priorYear = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2025, month: 12, day: 31, hour: 23, minute: 50),
                payload: .diaper(DiaperDetails())
            )
            try checkEqual(
                SerbianFormatter.formatObservationTime(priorYear, now: now, displayTimeZone: Fixtures.belgrade),
                "31.12.2025. u 23:50"
            )

            let nyEvent = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.newYork, year: 2026, month: 11, day: 21, hour: 8, minute: 0),
                tz: Fixtures.newYork,
                payload: .feed(FeedDetails(method: .bottle, volumeMl: 100))
            )
            let formattedNy = SerbianFormatter.formatObservationTime(nyEvent, now: now, displayTimeZone: Fixtures.belgrade)
            try check(formattedNy.contains("(UTC-05:00)"), "NY travel offset labeled")

            let summerBg = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 7, day: 15, hour: 10, minute: 0),
                tz: Fixtures.belgrade,
                payload: .diaper(DiaperDetails(diaperType: .wet))
            )
            let formattedSummer = SerbianFormatter.formatObservationTime(summerBg, now: now, displayTimeZone: Fixtures.belgrade)
            try check(!formattedSummer.contains("UTC"), "summer Belgrade no false travel badge")
        }

        register("formatter_shift_handoff_sr_and_en") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 7, minute: 15)
            let feed = Fixtures.makeEvent(
                occurredAtUtc: now.addingTimeInterval(-95 * 60),
                payload: .feed(FeedDetails(method: .breast, breastSide: .left))
            )
            let snapshot = ShiftHandoffSnapshot(
                lastFeed: feed,
                lastDiaper: nil,
                lastCompletedSleep: nil,
                isLocalSleepTimerRunning: true,
                recentLast24h: [feed],
                generatedAtUtc: now
            )

            let srDefault = SerbianFormatter.formatShiftHandoffText(snapshot, displayTimeZone: Fixtures.belgrade, locale: .srLatn)
            try check(srDefault.contains("Mali Ritam · Za smenu (07:15)"), "SR header")
            try check(srDefault.contains("Dojenje, leva"), "SR feed detail")
            try check(srDefault.contains("tajmer aktivan na ovom telefonu"), "SR timer notice")
            try check(srDefault.contains("Ovo su samo zabeleženi unosi, ne ceo pregled dana."), "SR disclaimer")
            try check(!srDefault.contains("Sunce"), "nickname omitted")

            let srNick = SerbianFormatter.formatShiftHandoffText(
                snapshot,
                displayTimeZone: Fixtures.belgrade,
                locale: .srLatn,
                optionalNickname: "Sunce"
            )
            try check(srNick.contains("Mali Ritam · Za smenu (07:15) · Sunce"), "SR with nick")

            let enText = SerbianFormatter.formatShiftHandoffText(snapshot, displayTimeZone: Fixtures.belgrade, locale: .en)
            try check(enText.contains("Little Rhythm · Shift handoff (07:15)"), "EN header")
            try check(enText.contains("Breastfeed, left"), "EN feed detail")
            try check(enText.contains("Sleep in progress"), "EN timer notice")
        }

        register("csv_export_schema_order_and_formula_safety") {
            let t1 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 21, minute: 0)
            let t2 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 1, minute: 30)
            let t3 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 3, minute: 15)

            let e3 = Fixtures.makeEvent(occurredAtUtc: t3, payload: .diaper(DiaperDetails(diaperType: .both)))
            let e1 = Fixtures.makeEvent(occurredAtUtc: t1, payload: .sleep(SleepDetails(endedAtUtc: t2)))
            let e2 = Fixtures.makeEvent(occurredAtUtc: t2, payload: .feed(FeedDetails(method: .bottle, volumeMl: 110)))
            let deleted = Fixtures.makeEvent(
                occurredAtUtc: t2.addingTimeInterval(60),
                payload: .diaper(DiaperDetails(diaperType: .wet)),
                deletedAtUtc: t3
            )

            let result = CSVExporter.export(events: [e3, deleted, e1, e2], exportedAt: t3, timeZone: Fixtures.belgrade, locale: .srLatn)
            try checkEqual(result.filename, "mali-ritam-zapisi-2026-11-21.csv")
            try checkEqual(result.rowCount, 3)

            let lines = result.content.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
            try checkEqual(lines.count, 4)
            try checkEqual(
                lines[0],
                "schema_version,occurred_at_utc,utc_offset,entered_tz,kind,ended_at_utc,feed_method,breast_side,left_duration_sec,right_duration_sec,bottle_content,volume_ml,volume_display,diaper_type,stool_note,sleep_tags,tummy_time_min,note"
            )
            try check(lines[1].hasPrefix("2,"), "schema version 2")
            try check(lines[1].contains(",sleep,"), "row 1 sleep")
            try check(lines[2].contains(",feed,,bottle,,,,,110,110 ml,"), "row 2 bottle")
            try check(lines[3].contains(",diaper,,,,,,,,,both,"), "row 3 diaper")
            try check(!result.content.contains(e1.id.uuidString), "no uuid 1")
            try check(!result.content.contains(e2.id.uuidString), "no uuid 2")

            try checkEqual(CSVExporter.sanitizeFormulaCell("=CMD|'/C calc'!A0"), "'=CMD|'/C calc'!A0")
            try checkEqual(CSVExporter.sanitizeFormulaCell("+1+1"), "'+1+1")
            try checkEqual(CSVExporter.sanitizeFormulaCell("-2"), "'-2")
            try checkEqual(CSVExporter.sanitizeFormulaCell("@SUM(A1:A2)"), "'@SUM(A1:A2)")
            try checkEqual(CSVExporter.sanitizeFormulaCell("\t=1"), "'\t=1")
            try checkEqual(CSVExporter.sanitizeFormulaCell("\r=1"), "'\r=1")
            try checkEqual(CSVExporter.sanitizeFormulaCell("\n=1+1"), "'\n=1+1")
            try checkEqual(CSVExporter.sanitizeFormulaCell("\r\n=1+1"), "'\r\n=1+1")
            try checkEqual(CSVExporter.escapeCSVField("a,b"), "\"a,b\"")
            try checkEqual(CSVExporter.escapeCSVField("=1,2"), "\"'=1,2\"")
            try checkEqual(CSVExporter.escapeCSVField("\n=1+1"), "\"'\n=1+1\"")
            try checkEqual(CSVExporter.escapeCSVField("\r\n=1+1"), "\"'\r\n=1+1\"")

            let enResult = CSVExporter.export(events: [], exportedAt: t3, timeZone: Fixtures.belgrade, locale: .en)
            try checkEqual(enResult.filename, "little-rhythm-records-2026-11-21.csv")
            try checkEqual(enResult.rowCount, 0)
        }

        register("mom_support_catalog_zero_forbidden_words") {
            let forbiddenWords: Set<String> = [
                "spavao", "spavala", "jeo", "jela", "dečak", "devojčica",
                "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
                "dobio", "dobila", "hidratacija", "doza", "terapija",
                "dijagnoza", "lek", "hydrated", "he", "she", "his", "her",
                "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
                "streak"
            ]
            let forbiddenPhrases = [
                "sve je u redu", "siguran dokaz", "dovoljno mleka",
                "dovoljno sna", "odlično napreduje", "zdrav ritam",
                "preporučena strana", "prozor budnosti", "trening sna",
                "moraš danas", "enough milk", "all is well", "healthy rhythm"
            ]
            try check(MomSupportCatalog.allNotes.count >= 10, "at least 10 notes")
            for note in MomSupportCatalog.allNotes {
                let sr = note.textSr.lowercased()
                let en = note.textEn.lowercased()
                try check(!sr.isEmpty && !en.isEmpty, "non-empty note \(note.id)")

                let srWithoutNegatedMust = sr.replacingOccurrences(of: "ne moraš", with: "")
                let srWords = Set(srWithoutNegatedMust.split { !$0.isLetter }.map(String.init))
                try check(!srWords.contains("moraš"), "SR unnegated 'moraš' in \(note.id)")

                let enWords = Set(en.split { !$0.isLetter }.map(String.init))
                for word in forbiddenWords {
                    try check(!srWords.contains(word), "SR forbidden word '\(word)' in \(note.id)")
                    try check(!enWords.contains(word), "EN forbidden word '\(word)' in \(note.id)")
                }
                for phrase in forbiddenPhrases {
                    try check(!sr.contains(phrase), "SR forbidden phrase '\(phrase)' in \(note.id)")
                    try check(!en.contains(phrase), "EN forbidden phrase '\(phrase)' in \(note.id)")
                }
            }
        }

        // MARK: - 5. M2 Localization & UI Copy Safety (2 checks)

        let iosRootURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // CoreTestRunner
            .deletingLastPathComponent() // Tools
            .deletingLastPathComponent() // LittleRhythmCore
            .deletingLastPathComponent() // ios

        let m2ForbiddenWords: Set<String> = [
            "spavao", "spavala", "jeo", "jela", "dečak", "devojčica",
            "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
            "dobio", "dobila", "hidratacija", "doza", "terapija",
            "dijagnoza", "lek", "leka", "leku", "lekom", "lekovi", "lekova", "lekove",
            "hydrated", "he", "she", "his", "her",
            "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
            "streak", "niz", "obavezno", "cilj",
            "terapije", "terapiju", "terapijom", "terapiji", "terapijama", "therapy"
        ]
        let m2LocalizableOnlyForbiddenWords: Set<String> = ["medication", "medications"]
        let m2ForbiddenPhrases = [
            "sve je u redu", "siguran dokaz", "dovoljno mleka",
            "dovoljno sna", "odlično napreduje", "zdrav ritam",
            "preporučena strana", "prozor budnosti", "trening sna",
            "moraš danas", "enough milk", "all is well", "healthy rhythm",
            "netflix", "hidratacija potvrđena",
            "nega i terapija", "care & therapy", "care &amp; therapy", "care and therapy"
        ]

        // Post-ADR-022 lexical scrub: all user-facing "terapija" / "therapy" / "lek" / "medication"
        // labels are strictly forbidden across Localizable.xcstrings and Swift UI/content sources.
        // Internal Swift identifiers (`CareTherapyService`, `CareCategory.medication`) remain intact.
        @Sendable func m2Words(_ lower: String) -> Set<String> {
            let scrubbed = lower.replacingOccurrences(of: "ne moraš", with: "")
            return Set(scrubbed.split { !$0.isLetter }.map(String.init))
        }
        @Sendable func m2HasQuotedMedicationLiteral(_ source: String) -> Bool {
            let scrubbed = source.replacingOccurrences(
                of: #"\.medication\b"#,
                with: "",
                options: .regularExpression
            )
            return scrubbed.lowercased().range(of: #"\bmedications?\b"#, options: .regularExpression) != nil
        }

        // Executed inside `m2_swift_sources_zero_forbidden_copy` (keeps the harness at 41 named checks).
        @Sendable func m2AssertTherapyScopingContract() throws {
            // Approved neutral daily-care labels and internal Swift symbols pass.
            for approved in [
                "Dnevna nega",
                "Dnevna nega · Opciono · Dodaj stavku",
                "Daily care notes",
                "CareTherapyService.templateDraft(for: key)",
                "case .medication: return pick(\"Lična beleška\", \"Custom note\")",
                "let prev = \"Other\"\ncase .medication: return pick(\"Lična beleška\", \"Custom note\")"
            ] {
                let lower = approved.lowercased()
                let words = m2Words(lower)
                try check(words.isDisjoint(with: m2ForbiddenWords), "approved neutral label rejected: '\(approved)'")
                try check(!m2HasQuotedMedicationLiteral(approved), "approved enum case rejected: '\(approved)'")
            }
            // Legacy clinical UI labels and standalone clinical usages must all be caught.
            for violation in [
                "Nega i terapija",
                "Care & therapy",
                "Terapija za bebu",
                "Preporučena terapija danas",
                "Start therapy now",
                "Nega bebe i terapija",
                "Preporučen lek za bebu",
                "case .medication: return pick(\"Lek\", \"Medication\")",
                "Text(\"Prefix \\(flag ? \"Medication\" : \"Other\")\")",
                "\"\"\"\nDaily medication schedule\n\"\"\""
            ] {
                let lower = violation.lowercased()
                let words = m2Words(lower)
                let hitsWord = !words.isDisjoint(with: m2ForbiddenWords)
                let hitsPhrase = m2ForbiddenPhrases.contains { lower.contains($0) }
                let hitsMedicationLiteral = m2HasQuotedMedicationLiteral(violation)
                try check(
                    hitsWord || hitsPhrase || hitsMedicationLiteral,
                    "clinical UI regression not caught: '\(violation)'"
                )
            }
            // MomSupportCatalog & ScienceCatalog: strictly forbidden, no exceptions.
            let strictCatalogWords = m2ForbiddenWords.union(m2LocalizableOnlyForbiddenWords)
            for note in MomSupportCatalog.allNotes {
                for text in [note.textSr, note.textEn] {
                    let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
                    try check(words.isDisjoint(with: strictCatalogWords), "forbidden wording in MomSupportCatalog \(note.id)")
                }
            }
            for article in ScienceCatalog.articles {
                let texts = [article.titleSr, article.titleEn, article.summarySr, article.summaryEn]
                    + article.paragraphsSr + article.paragraphsEn
                for text in texts {
                    let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
                    try check(words.isDisjoint(with: strictCatalogWords), "forbidden wording in ScienceCatalog \(article.id)")
                }
            }
        }

        register("m2_localizable_xcstrings_glossary_and_copy_safety") {
            let catalogURL = iosRootURL
                .appendingPathComponent("LittleRhythmApp/Resources/Localizable.xcstrings")
            let data = try Data(contentsOf: catalogURL)
            let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            try check(root != nil, "Localizable.xcstrings valid JSON object")
            try checkEqual(root?["version"] as? String, "1.0", "xcstrings version")
            try checkEqual(root?["sourceLanguage"] as? String, "sr-Latn", "xcstrings sourceLanguage")

            let strings = root?["strings"] as? [String: Any] ?? [:]
            let requiredGlossaryKeys: [(String, String)] = [
                ("app.name", "Mali Ritam"),
                ("theme.day.name", "Jutarnji lan"),
                ("theme.night.name", "Noćni mir"),
                ("tab.home", "Početna"),
                ("tab.history", "Zapisi"),
                ("screen.handoff.title", "Za smenu"),
                ("screen.checkup.title", "Za pregled"),
                ("screen.settings.title", "Podešavanja"),
                ("onboarding.cta", "Počni bez naloga"),
                ("onboarding.subtitle", "Zapiši samo ono što želiš da zapamtiš."),
                ("onboarding.privacyDisclosure.title", "Kako se čuvaju podaci?"),
                ("home.ledger.title", "Poslednji zapisi"),
                ("home.lastFeed.prefix", "Poslednje zabeleženo hranjenje"),
                ("home.lastDiaper.prefix", "Poslednja zabeležena pelena"),
                ("home.lastSleep.prefix", "Poslednje zabeleženo spavanje"),
                ("home.empty.feed", "Još nema zapisa za hranjenje."),
                ("home.empty.diaper", "Još nema zapisa za pelenu."),
                ("home.empty.sleep", "Još nema zapisa za spavanje."),
                ("care.section.title", "Dnevna nega"),
                ("care.optionalAddPrompt", "Dnevna nega · Opciono · Dodaj stavku"),
                ("feed.lastSide.memory", "Poslednje zabeleženo:"),
                ("capture.recordNow", "Zabeleži sada"),
                ("capture.time.earlier", "Unesi ranije vreme"),
                ("diaper.type.unspecifiedSave", "Zabeleži sada (bez detalja)"),
                ("sleep.mode.timer", "Pokreni tajmer"),
                ("sleep.mode.completed", "Unesi vreme spavanja"),
                ("sleep.stop", "Zaustavi tajmer"),
                ("sleep.longRunning.notice", "Tajmer je još uključen. Možeš da ispraviš vreme ili odbaciš tajmer."),
                ("sleep.clockRollback.notice", "Vreme na uređaju se promenilo od pokretanja tajmera. Proveri ili ispravi početak spavanja."),
                ("handoff.disclaimer", "Ovo su samo zabeleženi unosi, ne ceo pregled dana."),
                ("checkup.disclaimer", "Prikaz sadrži samo ono što je zabeleženo."),
                ("health.disclaimer", "Aplikacija čuva zapise, ali ne procenjuje zdravlje bebe. Ako te nešto brine, obrati se pedijatru ili patronažnoj sestri.")
            ]

            for (key, expectedSr) in requiredGlossaryKeys {
                let entry = strings[key] as? [String: Any]
                let locs = entry?["localizations"] as? [String: Any]
                let srVal = ((locs?["sr-Latn"] as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String
                let enVal = ((locs?["en"] as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String
                try checkEqual(srVal, expectedSr, "sr-Latn value for \(key)")
                try check(!(enVal ?? "").isEmpty, "en value non-empty for \(key)")
            }

            let catalogForbiddenWords = m2ForbiddenWords.union(m2LocalizableOnlyForbiddenWords)
            for (key, rawEntry) in strings {
                let locs = (rawEntry as? [String: Any])?["localizations"] as? [String: Any] ?? [:]
                for (lang, locRaw) in locs {
                    let value = (((locRaw as? [String: Any])?["stringUnit"] as? [String: Any])?["value"] as? String) ?? ""
                    let lower = value.lowercased()
                    let words = m2Words(lower)
                    try check(!words.contains("moraš"), "unnegated moraš in \(key) [\(lang)]")
                    for word in catalogForbiddenWords {
                        try check(!words.contains(word), "forbidden word '\(word)' in \(key) [\(lang)]")
                    }
                    for phrase in m2ForbiddenPhrases {
                        try check(!lower.contains(phrase), "forbidden phrase '\(phrase)' in \(key) [\(lang)]")
                    }
                }
            }
        }

        register("m2_swift_sources_zero_forbidden_copy") {
            let dirs = [
                iosRootURL.appendingPathComponent("LittleRhythmApp"),
                iosRootURL.appendingPathComponent("LittleRhythmWidgets")
            ]
            var swiftFiles: [URL] = []
            for dir in dirs {
                if let enumerator = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil) {
                    while let item = enumerator.nextObject() as? URL {
                        if item.pathExtension == "swift" {
                            swiftFiles.append(item)
                        }
                    }
                }
            }
            try check(swiftFiles.count >= 12, "expected at least 12 M2 Swift files, found \(swiftFiles.count)")
            try m2AssertTherapyScopingContract()
            for fileURL in swiftFiles {
                let source = try String(contentsOf: fileURL, encoding: .utf8)
                let lower = source.lowercased()
                let words = m2Words(lower)
                try check(!words.contains("moraš"), "unnegated moraš in \(fileURL.lastPathComponent)")
                for word in m2ForbiddenWords {
                    try check(!words.contains(word), "forbidden word '\(word)' in \(fileURL.lastPathComponent)")
                }
                try check(
                    !m2HasQuotedMedicationLiteral(lower),
                    "forbidden UI string literal containing 'medication' in \(fileURL.lastPathComponent)"
                )
                for phrase in m2ForbiddenPhrases {
                    try check(!lower.contains(phrase), "forbidden phrase '\(phrase)' in \(fileURL.lastPathComponent)")
                }
            }
        }

        register("m2_databaselocator_temp_csv_and_cleanup") {
            DatabaseLocator.purgeTemporaryExportFiles()
            let sample = CSVExportResult(
                filename: "mali-ritam-zapisi-2026-11-21.csv",
                content: "\(CSVExporter.header)\n",
                rowCount: 0
            )
            let fileURL = try DatabaseLocator.writeTemporaryCSVFile(sample)
            try check(FileManager.default.fileExists(atPath: fileURL.path), "temp CSV file exists")
            let loaded = try String(contentsOf: fileURL, encoding: .utf8)
            try checkEqual(loaded, sample.content, "temp CSV content matches")

            let resourceValues = try fileURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
            try checkEqual(resourceValues.isExcludedFromBackup, true, "temp CSV excluded from backup")

            DatabaseLocator.purgeTemporaryExportFiles()
            try check(!FileManager.default.fileExists(atPath: fileURL.path), "temp CSV file purged")
            try check(
                !FileManager.default.fileExists(atPath: DatabaseLocator.exportTempDirectoryURL().path),
                "temp CSV export directory purged"
            )
        }

        register("m2_undo_copy_and_live_activity_stop_contract") {
            let catalogURL = iosRootURL.appendingPathComponent("LittleRhythmApp/Resources/Localizable.xcstrings")
            let catalogText = try String(contentsOf: catalogURL, encoding: .utf8)
            for token in [
                "Poništi",
                "Sačuvano",
                "Vrati",
                "Zapis je obrisan",
                "Poslednji zapisi",
                "Zabeleži sada",
                "Zabeleži sada (bez detalja)",
                "Pokreni tajmer",
                "Zaustavi tajmer",
                "Unesi ranije vreme",
                "Unesi vreme spavanja",
                "Zaustavi"
            ] {
                try check(catalogText.contains(token), "Localizable.xcstrings missing '\(token)'")
            }

            let designDirURL = iosRootURL.appendingPathComponent("LittleRhythmApp/Design")
            let designFiles = try FileManager.default.contentsOfDirectory(
                at: designDirURL,
                includingPropertiesForKeys: nil
            ).filter { $0.pathExtension == "swift" }
            let themeText = try designFiles
                .map { try String(contentsOf: $0, encoding: .utf8) }
                .joined(separator: "\n")
            for token in [
                "public struct InlineErrorBanner: View",
                "undoCreatedBannerText",
                "undoCreatedAction",
                "Poništi",
                "Vrati",
                "diaperUnspecifiedSave",
                "Poslednji zapisi",
                "Zabeleži sada",
                "Zabeleži sada (bez detalja)",
                "Pokreni tajmer",
                "Zaustavi tajmer",
                "Unesi ranije vreme",
                "Unesi vreme spavanja",
                "actionRowMinHeight: CGFloat = 52",
                "minHitTarget: CGFloat = 44",
                "minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget"
            ] {
                try check(themeText.contains(token), "LittleRhythmApp/Design missing '\(token)'")
            }

            let storeURL = iosRootURL.appendingPathComponent("LittleRhythmApp/State/AppStore.swift")
            let storeText = try String(contentsOf: storeURL, encoding: .utf8)
            for token in [
                "public enum UndoBannerState: Equatable, Sendable",
                ".created(savedEvent)",
                ".deleted(deleted)",
                "public func performUndo() async",
                "postAccessibilityAnnouncement"
            ] {
                try check(storeText.contains(token), "AppStore.swift missing '\(token)'")
            }

            let viewsDirURL = iosRootURL.appendingPathComponent("LittleRhythmApp/Views")
            let viewFiles = try FileManager.default.contentsOfDirectory(
                at: viewsDirURL,
                includingPropertiesForKeys: nil
            ).filter { $0.pathExtension == "swift" }
            let captureText = try viewFiles
                .map { try String(contentsOf: $0, encoding: .utf8) }
                .joined(separator: "\n")
            for token in [
                "InlineErrorBanner",
                "instantDiaperButton",
                "l10n.diaperUnspecifiedSave",
                "minHeight: 52"
            ] {
                try check(captureText.contains(token), "LittleRhythmApp/Views missing '\(token)'")
            }

            let rootURL = iosRootURL.appendingPathComponent("LittleRhythmApp/Views/RootView.swift")
            let rootText = try String(contentsOf: rootURL, encoding: .utf8)
            for token in [
                "NavigationStack",
                ".toolbar",
                ".presentationDetents([.medium, .large], selection:",
                ".presentationDragIndicator(.visible)",
                "UndoToastHost"
            ] {
                try check(rootText.contains(token), "RootView.swift missing '\(token)'")
            }

            let tabHeaderURL = iosRootURL.appendingPathComponent(
                "LittleRhythmApp/Views/Components/RitamTabHeader.swift"
            )
            let tabHeaderText = try String(contentsOf: tabHeaderURL, encoding: .utf8)
            for token in [
                "struct RitamTabHeader: View",
                "frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)"
            ] {
                try check(tabHeaderText.contains(token), "RitamTabHeader.swift missing '\(token)'")
            }

            let undoBannerURL = iosRootURL.appendingPathComponent("LittleRhythmApp/Views/Components/UndoBannerView.swift")
            let undoBannerText = try String(contentsOf: undoBannerURL, encoding: .utf8)
            for token in [
                "struct UndoToastHost: View",
                "frame(minWidth: 56, minHeight: NotebookSpacing.minHitTarget)"
            ] {
                try check(undoBannerText.contains(token), "UndoBannerView.swift missing '\(token)'")
            }

            let intentURL = iosRootURL.appendingPathComponent("LittleRhythmApp/LiveActivity/StopSleepLiveActivityIntent.swift")
            let intentText = try String(contentsOf: intentURL, encoding: .utf8)
            for token in [
                "public struct StopSleepLiveActivityIntent: LiveActivityIntent",
                ".requiresAuthentication",
                // ADR-022: iOS 26 `supportedModes` replaces the deprecated `openAppWhenRun = false` (#46).
                "supportedModes: IntentModes { .background }",
                "stopSleepTimer()"
            ] {
                try check(intentText.contains(token), "StopSleepLiveActivityIntent.swift missing '\(token)'")
            }
            try check(
                !intentText.contains("openAppWhenRun: Bool = true") && !intentText.contains(".foreground"),
                "StopSleepLiveActivityIntent.swift must never foreground the app from the Lock Screen"
            )

            let widgetURL = iosRootURL.appendingPathComponent("LittleRhythmWidgets/SleepLiveActivityWidget.swift")
            let widgetText = try String(contentsOf: widgetURL, encoding: .utf8)
            for token in [
                "neutralStopLabel",
                "Button(intent: StopSleepLiveActivityIntent())",
                "frame(minWidth: 44, minHeight: 44)",
                "timerInterval:",
                "resolvedDisplayPhase",
                "compactTrailingMinWidth"
            ] {
                try check(widgetText.contains(token), "SleepLiveActivityWidget.swift missing '\(token)'")
            }

            let livePhaseURL = iosRootURL.appendingPathComponent(
                "LittleRhythmCore/Sources/RhythmSharedBridge/LiveActivityPhase.swift"
            )
            let livePhaseText = try String(contentsOf: livePhaseURL, encoding: .utf8)
            for token in [
                "mascot_liveactivity_sleep",
                "Završi san",
                "više od 8 h",
                "Tačno vreme vidiš u aplikaciji"
            ] {
                try check(livePhaseText.contains(token), "LiveActivityPhase.swift missing '\(token)'")
            }

            // v2 (M3/M4) surface contract: dual Live Activities, privacy-safe widget, zero-PII diagnostics,
            // Ritam radial clock, Nauka, private Nega i terapija, encrypted backup/import, family postcard.
            let v2Contracts: [(String, [String])] = [
                ("LittleRhythmWidgets/FeedLiveActivityWidget.swift", [
                    "public struct FeedLiveActivityWidget: Widget",
                    "Button(intent: SwitchBreastSideLiveActivityIntent())",
                    "Button(intent: StopFeedLiveActivityIntent())",
                    "frame(minWidth: 44, minHeight: 44)"
                ]),
                ("LittleRhythmApp/LiveActivity/FeedLiveActivityIntents.swift", [
                    "public struct SwitchBreastSideLiveActivityIntent: LiveActivityIntent",
                    "public struct PauseResumeFeedLiveActivityIntent: LiveActivityIntent",
                    "public struct StopFeedLiveActivityIntent: LiveActivityIntent",
                    ".requiresAuthentication"
                ]),
                ("LittleRhythmWidgets/LatestLedgerWidget.swift", [
                    "public struct LatestLedgerWidget: Widget",
                    "kind: String = \"LatestLedgerWidget\"",
                    "WidgetProjectionStore().read()",
                    ".systemSmall",
                    ".systemMedium"
                ]),
                ("LittleRhythmWidgets/LittleRhythmWidgetsBundle.swift", [
                    "SleepLiveActivityWidget()",
                    "FeedLiveActivityWidget()",
                    "LatestLedgerWidget()"
                ]),
                ("LittleRhythmApp/Diagnostics", [
                    "public final class DiagnosticsManager",
                    "public static let subsystem = \"com.kljaja.littlerhythm\"",
                    "MXMetricManagerSubscriber",
                    "buildZeroPIIDiagnosticBundle",
                    "prepareZeroPIIDiagnosticBundle"
                ]),
                ("LittleRhythmApp/Views/RhythmRadialClockView.swift", [
                    "public struct RhythmRadialClockView: View",
                    "Canvas"
                ]),
                ("LittleRhythmApp/Views/NaukaView.swift", [
                    "public struct NaukaView: View",
                    "ScienceCatalog.blumbergDecoderItems",
                    "ScienceCatalog.articles"
                ]),
                ("LittleRhythmApp/Views/CareTherapyViews.swift", [
                    "public struct CareItemsManagementSheet: View"
                ]),
                ("LittleRhythmApp/Views/BackupImportSheets.swift", [
                    "public struct BackupImportSheet: View",
                    "BackupCrypto.minPassphraseLength",
                    "importCareTherapy"
                ]),
                ("LittleRhythmApp/Views/FamilyPostcardSheet.swift", [
                    "public struct FamilyPostcardSheet: View",
                    "FamilyPostcardFormatter.format("
                ]),
                ("LittleRhythmApp/Design", [
                    "Sačuvano samo na ovom telefonu · Lična evidencija",
                    "aplikacija ne daje doze niti rasporede"
                ])
            ]
            for (relativePath, tokens) in v2Contracts {
                let targetURL = iosRootURL.appendingPathComponent(relativePath)
                let isDirectory = (try? targetURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
                let text: String
                if isDirectory {
                    let swiftFiles = try FileManager.default.contentsOfDirectory(
                        at: targetURL,
                        includingPropertiesForKeys: nil
                    ).filter { $0.pathExtension == "swift" }
                    text = try swiftFiles
                        .map { try String(contentsOf: $0, encoding: .utf8) }
                        .joined(separator: "\n")
                } else {
                    text = try String(contentsOf: targetURL, encoding: .utf8)
                }
                for token in tokens {
                    try check(text.contains(token), "\(targetURL.lastPathComponent) missing '\(token)'")
                }
            }
        }

        // MARK: - 6. Core v2 W1 + W2 Checks (13 checks)

        register("sqlite_migration_v1_to_v2_lossless") {
            let (dir, dbURL) = Fixtures.makeTempDB()
            defer { try? FileManager.default.removeItem(at: dir) }

            let seeded = try CLIFrozenV1MigrationFixture.seedStandardV1Database(at: dbURL)
            let store = try SQLiteEventStore(databaseURL: dbURL)
            try checkEqual(try await store.schemaVersion(), 3, "upgraded schemaVersion")
            try checkEqual(try await store.fetchActiveEvents().count, 4, "4 active events preserved")
            let tombstone = try await store.fetchEvent(id: seeded.deletedTombstoneId, includeDeleted: true)
            try checkEqual(tombstone?.revision, 3, "tombstone revision preserved")
            try check(tombstone?.isDeleted == true, "tombstone remains deleted")
            let draft = try await store.fetchActiveSleepDraft()
            try checkEqual(draft?.id, seeded.activeSleepDraftId, "active sleep draft preserved")
            let baby = try await store.fetchActiveBaby()
            try checkEqual(baby.nickname, "Malo Sunce", "nickname migrated to babies")
        }

        register("sqlite_migration_future_version_99_rejected") {
            let (dir, dbURL) = Fixtures.makeTempDB()
            defer { try? FileManager.default.removeItem(at: dir) }

            try CLIFrozenV1MigrationFixture.seedFutureSchemaDatabase(at: dbURL, version: 99)
            try expectThrows(
                StorageError.migrationFailed(version: 99, detail: "Unsupported newer schema version 99"),
                "future schema 99"
            ) {
                _ = try SQLiteEventStore(databaseURL: dbURL)
            }
        }

        register("validator_v2_tummy_time_stool_note_and_care") {
            try validator.validateNewEvent(
                occurredAtUtc: baseNow,
                enteredTimeZoneId: Fixtures.belgrade.identifier,
                payload: .tummyTime(TummyTimeDetails(durationMinutes: 5)),
                now: baseNow
            )
            try expectThrows(ValidationError.invalidTummyTimeDurationMinutes(min: 1, max: 120), "tummy 0") {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .tummyTime(TummyTimeDetails(durationMinutes: 0)),
                    now: baseNow
                )
            }
            try expectThrows(ValidationError.stoolNoteRequiresDirtyOrBoth, "stool on wet") {
                try validator.validateNewEvent(
                    occurredAtUtc: baseNow,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    payload: .diaper(DiaperDetails(diaperType: .wet, stoolNote: .mustard)),
                    now: baseNow
                )
            }
            let careVal = CareValidator()
            try expectThrows(CareValidationError.emptyItemName, "empty care name") {
                _ = try careVal.validateItem(name: " ", pediatricianNote: nil)
            }
        }

        register("service_v2_active_feed_draft_tummy_time_and_entitlements") {
            let clock = MutableTestClock(now: baseNow, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            let ent = await service.entitlementSnapshot()
            try checkEqual(ent.isProUnlocked, false, "free core R1")

            _ = try await service.startFeedTimer(side: .left)
            clock.advance(by: 90)
            _ = try await service.switchFeedTimerSide(to: .right)
            clock.advance(by: 60)
            let feedEvent = try await service.stopFeedTimer(note: "Mirno")
            if case let .feed(d) = feedEvent.payload {
                try checkEqual(d.leftDurationSeconds, 90, "left seconds")
                try checkEqual(d.rightDurationSeconds, 60, "right seconds")
                try checkEqual(d.breastSide, .both, "both sides")
            } else {
                throw AssertionFailure(message: "Expected feed payload")
            }

            _ = try await service.logTummyTime(details: TummyTimeDetails(durationMinutes: 4))
            let home = try await service.homeSnapshot()
            try checkEqual(home.todayTummyTimeMinutes, 4, "today tummy minutes")
            try checkEqual(home.lastFeed?.id, feedEvent.id, "tummy did not clobber lastFeed")
        }

        register("care_therapy_crud_duplicate_guard_and_privacy_isolation") {
            let clock = MutableTestClock(now: baseNow, timeZone: Fixtures.belgrade)
            let store = try SQLiteEventStore(inMemory: true)
            let eventService = EventService(repository: store, clock: clock)
            let careService = CareTherapyService(repository: store, eventRepository: store, clock: clock)

            let item = try await careService.createItem(
                name: "SecretRxItem",
                category: .medication,
                actionVerb: .giving,
                pediatricianNote: "SecretDrNote"
            )
            let entry = try await careService.logEntry(itemId: item.id, loggedByName: "Ana", note: "SecretCareNote")
            try await expectAsyncThrows(
                CareValidationError.recentDuplicateEntry(itemId: item.id, lastRecordedAtUtc: entry.recordedAtUtc),
                "30m guard"
            ) {
                _ = try await careService.logEntry(itemId: item.id)
            }
            _ = try await careService.logEntry(itemId: item.id, bypassDuplicateGuard: true)

            let handoffText = SerbianFormatter.formatShiftHandoffText(
                try await eventService.shiftHandoffSnapshot(),
                displayTimeZone: Fixtures.belgrade
            )
            let postcardText = FamilyPostcardFormatter.format(snapshot: try await eventService.familyPostcardSnapshot())
            for secret in ["SecretRxItem", "SecretDrNote", "SecretCareNote"] {
                try check(!handoffText.contains(secret), "Care leaked into Shift Handoff")
                try check(!postcardText.contains(secret), "Care leaked into Family Postcard")
            }
        }

        register("widget_projection_allowlist_and_immediate_wipe") {
            let dir = FileManager.default.temporaryDirectory
                .appendingPathComponent("WidgetCLI-\(UUID().uuidString)", isDirectory: true)
            let widgetURL = dir.appendingPathComponent("WidgetProjection.json")
            defer { try? FileManager.default.removeItem(at: dir) }

            let store = try SQLiteEventStore(inMemory: true)
            let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
            let service = EventService(repository: store, widgetProjectionStore: widgetStore)

            try await service.savePreferences(UserPreferences(optionalBabyNickname: "SecretNick", homeWidgetEnabled: true))
            _ = try await service.logDiaper(details: DiaperDetails(diaperType: .wet, note: "SecretNote"))
            let raw = try String(contentsOf: widgetURL, encoding: .utf8)
            try check(!raw.contains("SecretNick") && !raw.contains("SecretNote"), "No PII in widget projection")

            try await service.eraseAllData()
            try check(!FileManager.default.fileExists(atPath: widgetURL.path), "Widget wiped on erase")
        }

        register("rhythm_engine_midnight_overlap_and_sparse_days") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
            let sleep = Fixtures.makeEvent(
                occurredAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 23, minute: 0),
                payload: .sleep(SleepDetails(endedAtUtc: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 21, hour: 7, minute: 30)))
            )
            let days = RhythmEngine.computeSevenDayRhythm(events: [sleep], now: now, timeZone: Fixtures.belgrade)
            try checkEqual(days.count, 7, "7 days")
            try checkEqual(days[0].nightSleepMinutes, 390, "Nov 21 night 00:00-06:30")
            try checkEqual(days[0].daySleepMinutes, 60, "Nov 21 day 06:30-07:30")
            try checkEqual(days[1].nightSleepMinutes, 60, "Nov 20 night 23:00-24:00")
            try checkEqual(days[2].hasAnyRecords, false, "sparse day false")
        }

        register("science_catalog_bilingual_parity_and_forbidden_copy") {
            try checkEqual(ScienceCatalog.articles.count, 5, "5 articles")
            try checkEqual(ScienceCatalog.blumbergDecoderItems.count, 5, "5 decoder items")
            for a in ScienceCatalog.articles {
                let texts = [a.titleSr, a.titleEn, a.summarySr, a.summaryEn] + a.paragraphsSr + a.paragraphsEn
                for text in texts {
                    let lower = text.lowercased()
                    try check(!lower.contains("netflix") && !lower.contains("prozor budnosti"), "clean science copy")
                    let words = Set(lower.replacingOccurrences(of: "ne moraš", with: "").split { !$0.isLetter }.map(String.init))
                    for w in m2ForbiddenWords {
                        try check(!words.contains(w), "forbidden word '\(w)' in ScienceCatalog \(a.id)")
                    }
                }
            }
        }

        register("family_postcard_gender_neutral_sparse_and_no_care") {
            let empty = FamilyPostcardSnapshot.build(events: [], now: baseNow)
            let emptyText = FamilyPostcardFormatter.format(snapshot: empty, locale: .srLatn)
            try check(emptyText.contains("još nema zabeleženih unosa"), "empty postcard")
            try check(!emptyText.contains("0 pelena"), "no fake 0 pelena")

            let shortSleep = Fixtures.makeEvent(
                occurredAtUtc: baseNow.addingTimeInterval(-120),
                payload: .sleep(SleepDetails(endedAtUtc: baseNow.addingTimeInterval(-75)))
            )
            let shortSnap = FamilyPostcardSnapshot.build(events: [shortSleep], now: baseNow)
            let shortText = FamilyPostcardFormatter.format(snapshot: shortSnap, locale: .srLatn)
            try check(!shortText.contains(": ."), "no trailing ': .' on <60s sleep")
        }

        register("serbian_formatter_24_sata_and_volume_units") {
            try checkEqual(SerbianFormatter.formatHoursCount(24, locale: .srLatn), "24 sata", "24 sata")
            try checkEqual(SerbianFormatter.formatVolume(ml: 90, unit: .oz, locale: .en), "3.0 oz", "oz format")
            try checkEqual(SerbianFormatter.formatBabyAge(birthDateIso: "2026-11-21", now: baseNow, timeZone: Fixtures.belgrade, locale: .srLatn), "Danas rođena beba", "gender-neutral age")
        }

        register("backup_crypto_roundtrip_and_wrong_passphrase") {
            let store = try SQLiteEventStore(inMemory: true)
            try await store.saveNewEvent(Fixtures.makeEvent(occurredAtUtc: baseNow, payload: .diaper(DiaperDetails(diaperType: .wet))))
            let encrypted = try await JSONBackupCodec.exportBackup(from: store, now: baseNow, passphrase: "sigurna-lozinka")
            try check(BackupCrypto.isEncryptedBackup(encrypted), "encrypted envelope")
            try expectThrows(BackupCryptoError.authenticationFailed, "wrong passphrase") {
                _ = try JSONBackupCodec.decodeAndValidate(encrypted, passphrase: "los-password", now: baseNow)
            }
            let envelope = try JSONDecoder().decode(EncryptedBackupEnvelope.self, from: encrypted)
            for maliciousIter in [6_000_000, 5_000_000_000] {
                let badEnv = EncryptedBackupEnvelope(
                    format: envelope.format,
                    version: envelope.version,
                    kdf: envelope.kdf,
                    iterations: maliciousIter,
                    saltB64: envelope.saltB64,
                    nonceB64: envelope.nonceB64,
                    ciphertextB64: envelope.ciphertextB64,
                    tagB64: envelope.tagB64
                )
                let badData = try JSONEncoder().encode(badEnv)
                try expectThrows(
                    BackupCryptoError.invalidEnvelope("Unsupported or corrupted envelope parameters"),
                    "iterations \(maliciousIter) rejected"
                ) {
                    _ = try BackupCrypto.decrypt(encryptedData: badData, passphrase: "sigurna-lozinka")
                }
            }
            let preview = try JSONBackupCodec.decodeAndValidate(encrypted, passphrase: "sigurna-lozinka", now: baseNow)
            try checkEqual(preview.eventCount, 1, "decrypted event count")
        }

        register("legacy_web_importer_sample_skip_vitd_dedupe_and_rollback") {
            let baseMs: Double = 1_795_200_000_000
            let json = """
            {"app":"mali-ritam","version":1,"logs":[{"id":"demo_1","kind":"diaper","time":\(baseMs),"diaperType":"wet","isSample":true},{"id":"w1","kind":"care","time":\(baseMs),"careType":"tummy_time","durationMin":4},{"id":"vd1","kind":"care","time":\(baseMs),"careType":"vitamin_d"}],"careTherapy":{"items":[],"entries":[],"deletedLegacyLogIds":["vd1"]}}
            """
            let store = try SQLiteEventStore(inMemory: true)
            let preview = try LegacyWebImporter.prepareImport(
                from: Data(json.utf8),
                options: LegacyWebImportOptions(includeSampleData: false, importCareTherapy: true),
                timeZone: Fixtures.belgrade,
                now: Date(timeIntervalSince1970: baseMs / 1000.0 + 60)
            )
            try checkEqual(preview.sampleSkippedCount, 1, "sample skipped")
            try checkEqual(preview.mappedEventCount, 1, "tummy time mapped")
            try checkEqual(preview.mappedCareEntryCount, 0, "deleted vitD skipped")
            let res = try await LegacyWebImporter.commitImport(preview, into: store)
            try checkEqual(res.insertedEvents, 1, "committed 1 event")

            // Reject missing/orphaned itemId, blank snapshots/keys, and forged future exportedAt
            let year2090Ms: Double = 3_786_912_000_000
            let badJson = """
            {
              "app": "mali-ritam",
              "version": 1,
              "exportedAt": "2099-01-01T00:00:00Z",
              "logs": [
                { "id": "log_2090", "kind": "diaper", "time": \(year2090Ms), "diaperType": "wet" }
              ],
              "careTherapy": {
                "items": [
                  { "id": "ci_1", "name": "Vitamin D", "category": "dodatak_ishrani", "actionVerb": "davanje", "createdAt": \(baseMs), "updatedAt": \(baseMs) }
                ],
                "entries": [
                  { "id": "ce_missing", "itemId": "missing_id", "itemNameSnapshot": "Orphan", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k1" },
                  { "id": "ce_empty_itemid", "itemId": "", "itemNameSnapshot": "Orphan", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k2" },
                  { "id": "ce_empty_name", "itemId": "ci_1", "itemNameSnapshot": " ", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k3" },
                  { "id": "", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k4" },
                  { "id": "ce_empty_key", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "" },
                  { "id": "ce_2090", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "actionVerb": "davanje", "recordedAt": \(year2090Ms), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k6" }
                ],
                "deletedLegacyLogIds": []
              }
            }
            """
            let badPreview = try LegacyWebImporter.prepareImport(
                from: Data(badJson.utf8),
                options: LegacyWebImportOptions(importCareTherapy: true),
                timeZone: Fixtures.belgrade,
                now: Date(timeIntervalSince1970: baseMs / 1000.0 + 60)
            )
            try checkEqual(badPreview.mappedEventCount, 0, "future log rejected")
            try checkEqual(badPreview.mappedCareEntryCount, 0, "all bad care entries rejected")
            try checkEqual(badPreview.invalidRowCount, 7, "7 invalid rows flagged")
            try await expectAsyncThrows(
                LegacyWebImportError.invalidRows(badPreview.invalidRowMessages),
                "commit fails on invalid rows"
            ) {
                _ = try await LegacyWebImporter.commitImport(badPreview, into: store, failOnInvalidRows: true)
            }
            try checkEqual(try await store.fetchCareEntries(babyId: BabyProfile.defaultBabyId, includeDeleted: true).count, 0, "store care entries unchanged")
        }

        register("nara_huckleberry_csv_importer_dedupe_and_rollback") {
            let csv = "Type,Start,End,Duration,Start Condition,Start Location,End Condition,Notes\nFeed,2026-11-21 10:00,,00:10,Formula,,3 oz,Bottle\nMedication,2026-11-21 11:00,,,Drops,,,Skip\n"
            let store = try SQLiteEventStore(inMemory: true)
            let preview = try NaraHuckleberryCSVImporter.prepareImport(
                from: Data(csv.utf8),
                defaultTimeZone: Fixtures.belgrade,
                now: baseNow
            )
            try checkEqual(preview.detectedSource, .huckleberry, "detected huckleberry")
            try checkEqual(preview.mappedCount, 1, "1 mapped")
            try checkEqual(preview.skippedUnsupportedCount, 1, "1 skipped")
            _ = try await NaraHuckleberryCSVImporter.commitImport(preview, into: store)
            let existing = try await store.fetchExistingLegacySourceIds(babyId: BabyProfile.defaultBabyId)
            let preview2 = try NaraHuckleberryCSVImporter.prepareImport(
                from: Data(csv.utf8),
                existingLegacySourceIds: existing,
                defaultTimeZone: Fixtures.belgrade,
                now: baseNow
            )
            try checkEqual(preview2.duplicateCount, 1, "deduped on re-import")

            let crlfCsv = "\u{FEFF}Type,Start Time,End Time,Feed Type,Diaper Type,Side,Left Duration,Right Duration,Amount,Unit,Notes\r\nSleep,2026-11-21 13:00,2026-11-21 14:00,,,,,,,,\"San\r\nč ć š ž đ\"\r\nGrowth,2026-11-21 15:00,,,,,,,,,Skip\r\n"
            let crlfPreview = try NaraHuckleberryCSVImporter.prepareImport(
                from: Data(crlfCsv.utf8),
                defaultTimeZone: Fixtures.belgrade,
                now: baseNow
            )
            try checkEqual(crlfPreview.detectedSource, .naraBaby, "CRLF detected naraBaby")
            try checkEqual(crlfPreview.mappedCount, 1, "CRLF 1 mapped")
            try checkEqual(crlfPreview.skippedUnsupportedCount, 1, "CRLF 1 skipped")
        }

        // MARK: - 7. CRAFT-006..008 3 a.m. Forgiveness & Prompt Isolation (5 checks)

        register("craft006_resume_recent_event_note_preservation_and_cancel_restore") {
            let store = try SQLiteEventStore(inMemory: true)
            let clock = MutableTestClock(
                now: Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 26, hour: 3, minute: 0),
                timeZone: Fixtures.belgrade
            )
            let service = EventService(repository: store, clock: clock)

            _ = try await service.startFeedTimer(side: .right)
            clock.advance(by: 600)
            let savedFeed = try await service.stopFeedTimer(note: "mirno dojenje")

            clock.advance(by: 240)
            try check(
                ResumableTimerResolver.isEligibleFeed(
                    savedFeed, babyId: BabyProfile.defaultBabyId, activeFeed: nil, now: clock.now
                ),
                "feed eligible within 20m"
            )
            try check(
                !ResumableTimerResolver.isEligibleFeed(
                    savedFeed,
                    babyId: BabyProfile.defaultBabyId,
                    activeFeed: nil,
                    now: clock.now.addingTimeInterval(1_201)
                ),
                "feed ineligible after 20m"
            )
            let resumedFeed = try await service.resumeRecentEventAsTimer(eventId: savedFeed.id)
            if case let .feed(draft, meta) = resumedFeed {
                try checkEqual(draft.activeSide, .right, "resumed feed side")
                try checkEqual(meta.includeGap, false, "feed skips gap by default")
                try checkEqual(meta.originalNote, "mirno dojenje", "feed original note stored")
            } else {
                throw AssertionFailure(message: "Expected resumed feed draft")
            }
            clock.advance(by: 120)
            let committedFeed = try await service.stopFeedTimer(note: nil)
            if case let .feed(details) = committedFeed.payload {
                try checkEqual(details.note, "mirno dojenje", "feed original note preserved")
            } else {
                throw AssertionFailure(message: "Expected feed payload")
            }
            try check(try await store.loadPreferences().resumedFeedMeta == nil, "resumedFeedMeta cleared")

            _ = try await service.startSleepTimer(tags: [.crib])
            clock.advance(by: 1_800)
            let savedSleep = try await service.stopSleepTimer(note: "dubok san")
            clock.advance(by: 180)
            _ = try await service.resumeRecentEventAsTimer(eventId: savedSleep.id)
            try check(try await store.fetchEvent(id: savedSleep.id, includeDeleted: false) == nil, "original sleep hidden")

            let restoredSleep = try await service.discardSleepTimer()
            try checkEqual(restoredSleep?.id, savedSleep.id, "cancel-resume restored sleep id")
            try check(restoredSleep?.deletedAtUtc == nil, "cancel-resume restored deletedAtUtc nil")
            try check(try await store.fetchActiveSleepDraft() == nil, "sleep draft cleared on discard")
            try check(try await store.loadPreferences().resumedSleepMeta == nil, "resumedSleepMeta cleared on discard")
        }

        register("craft006_cross_surface_feed_end_anchor_and_clamping") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 26, hour: 10, minute: 40)
            let manualAtNow = Fixtures.makeEvent(
                occurredAtUtc: now,
                payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 900, endedAtUtc: nil))
            )
            try checkEqual(
                FeedTimestampAnchor.end.effectiveDate(for: manualAtNow, now: now),
                now,
                "manual duration clamped <= now"
            )

            let start = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 26, hour: 10, minute: 0)
            let end = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 26, hour: 10, minute: 35)
            let timedFeed = Fixtures.makeEvent(
                occurredAtUtc: start,
                payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 2_100, endedAtUtc: end))
            )
            let clock = FixedClock(now: now, timeZone: Fixtures.belgrade)
            let home = HomeSnapshot.build(
                events: [timedFeed], activeSleep: nil, activeFeed: nil, now: now, timeZone: Fixtures.belgrade
            )
            let danas = HomeDanasSummary.build(
                home: home, events: [timedFeed], clock: clock, babyId: BabyProfile.defaultBabyId, feedTimestampAnchor: .end
            )
            let widget = WidgetProjectionStore.buildProjection(
                from: home, babyId: BabyProfile.defaultBabyId, locale: .srLatn, now: now, feedTimestampAnchor: .end
            )
            let handoff = ShiftHandoffSnapshot.build(
                events: [timedFeed], activeSleep: nil, activeFeed: nil, now: now, feedTimestampAnchor: .end
            )
            let handoffText = SerbianFormatter.formatShiftHandoffText(
                handoff, displayTimeZone: Fixtures.belgrade, locale: .srLatn
            )
            try checkEqual(danas.lastFeed?.effectiveDateUtc, end, "HomeDanasSummary end anchor")
            try checkEqual(danas.lastFeed?.elapsedSeconds, 300, "HomeDanasSummary elapsed 300s")
            try checkEqual(widget.lastFeedUtc, end, "WidgetProjection end anchor")
            try checkEqual(handoff.lastFeedEffectiveUtc, end, "ShiftHandoffSnapshot end anchor")
            try check(handoffText.contains("10:35"), "ShiftHandoff text uses end time")
        }

        register("craft006_prompt_isolation_ignores_imported_csv_events") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 26, hour: 14, minute: 0)
            let imported: [BabyEvent] = (0..<30).map { dayOffset in
                let ts = now.addingTimeInterval(-TimeInterval(dayOffset * 86_400 + 3_600))
                return BabyEvent(
                    occurredAtUtc: ts,
                    enteredTimeZoneId: Fixtures.belgrade.identifier,
                    enteredUtcOffsetSeconds: Fixtures.belgrade.secondsFromGMT(for: ts),
                    payload: .feed(FeedDetails(method: .bottle, volumeMl: 120)),
                    createdAtUtc: now,
                    updatedAtUtc: now,
                    legacySourceId: "nara-csv-\(dayOffset)"
                )
            }
            let prefs = UserPreferences()
            let reviewCtx = ReviewPromptInput(
                activeLoggedDays: 0,
                totalActiveEvents: 0,
                now: now,
                timeZone: Fixtures.belgrade,
                hasActiveTimers: false,
                hoursSinceLastFrictionOrError: nil,
                daysSinceLastPrompt: nil,
                lastPromptedVersion: nil,
                currentVersion: "1.0.0",
                isTestFlightOrDebug: false
            )
            try checkEqual(FeedbackPromptEligibility.countActiveLoggedDays(events: imported, timeZone: Fixtures.belgrade), 0, "imported feedback days 0")
            try check(!FeedbackPromptEligibility.isEligible(events: imported, preferences: prefs, now: now, timeZone: Fixtures.belgrade), "imported feedback ineligible")
            try checkEqual(ReviewPromptEligibility.countNativeActiveEvents(imported), 0, "imported native count 0")
            try check(!ReviewPromptEligibility.isEligible(events: imported, context: reviewCtx), "imported review ineligible")

            var mixed = imported
            for dayOffset in 0..<7 {
                for idx in 0..<3 {
                    let ts = now.addingTimeInterval(-TimeInterval(dayOffset * 86_400 + (idx + 1) * 1_800))
                    mixed.append(Fixtures.makeEvent(occurredAtUtc: ts, payload: .diaper(DiaperDetails(diaperType: .wet))))
                }
            }
            try check(FeedbackPromptEligibility.isEligible(events: mixed, preferences: prefs, now: now, timeZone: Fixtures.belgrade), "native feedback eligible")
            try check(ReviewPromptEligibility.isEligible(events: mixed, context: reviewCtx), "native review eligible")
        }

        register("craft006_backfill_scrubber_bounds_and_sleep_order") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 26, hour: 0, minute: 12)
            try checkEqual(BackfillScrubberMath.clampedMinutesAgo(-25), 0, "clamp min 0")
            try checkEqual(BackfillScrubberMath.clampedMinutesAgo(900), 720, "clamp max 720")
            try checkEqual(BackfillScrubberMath.minutesAgo(forNormalizedDistance: 0.45, stepMinutes: 5), 60, "45% split = 60m")
            try checkEqual(BackfillScrubberMath.minutesAgo(forTrackPosition: 1.2, stepMinutes: 1), 0, "future unreachable")
            try checkEqual(BackfillScrubberMath.date(forMinutesAgo: -10, now: now), now, "date clamped to now")

            let sleepEnd = now.addingTimeInterval(-300)
            let clampedStart = BackfillScrubberMath.clampedSleepStart(now, end: sleepEnd, now: now)
            try check(clampedStart < sleepEnd, "sleep start < end")
            let sleepStart = now.addingTimeInterval(-1_800)
            let clampedEnd = BackfillScrubberMath.clampedSleepEnd(now.addingTimeInterval(600), start: sleepStart, now: now)
            try check(clampedEnd <= now && clampedEnd > sleepStart, "sleep start < end <= now")
        }

        register("craft006_opposite_breast_resolver_alternation") {
            try checkEqual(OppositeBreastResolver.nextSide(after: .left), .right, "left -> right")
            try checkEqual(OppositeBreastResolver.nextSide(after: .right), .left, "right -> left")
            try check(OppositeBreastResolver.nextSide(after: .both) == nil, "both -> nil")
            try check(OppositeBreastResolver.nextSide(after: nil) == nil, "nil -> nil")
        }

        // MARK: - 8. ADR-027 WOW-001..004 Contract Checks (4 checks)

        register("wow_circadian_welcome_and_onboarding_night_override") {
            let night0317 = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 27, hour: 3, minute: 17)
            let defaults = UserPreferences()
            try checkEqual(defaults.autoNightHoursEnabled, true, "FD #23 new-install autoNightHoursEnabled default")
            try checkEqual(CircadianWelcomeResolver.period(for: night0317, in: Fixtures.belgrade), .lateNight, "03:17 lateNight")
            try checkEqual(CircadianWelcomeResolver.formattedLocalTime(night0317, in: Fixtures.belgrade), "03:17", "formatted 03:17")
            try checkEqual(
                ThemeResolver.resolve(
                    preference: defaults.themePreference,
                    autoNightHoursEnabled: defaults.autoNightHoursEnabled,
                    systemIsDark: false,
                    now: night0317,
                    timeZone: Fixtures.belgrade,
                    hasCompletedOnboarding: true
                ),
                .night,
                "FD #23 post-onboarding stays night on fresh install"
            )
            let toggleToDay = ThemeResolver.toggledOverride(
                preferences: UserPreferences(hasCompletedOnboarding: true),
                systemIsDark: false,
                now: night0317,
                timeZone: Fixtures.belgrade
            )
            try checkEqual(toggleToDay?.theme, .day, "moon/sun toggle overrides fresh-install night to day")
            try checkEqual(
                ThemeResolver.resolve(
                    preference: .system,
                    autoNightHoursEnabled: false,
                    systemIsDark: false,
                    now: night0317,
                    timeZone: Fixtures.belgrade,
                    hasCompletedOnboarding: false
                ),
                .night,
                "3 a.m. onboarding forces night even when autoNight is off"
            )
            try checkEqual(
                ThemeResolver.resolve(
                    preference: .system,
                    autoNightHoursEnabled: false,
                    systemIsDark: false,
                    now: night0317,
                    timeZone: Fixtures.belgrade,
                    hasCompletedOnboarding: true
                ),
                .day,
                "explicit autoNight off stays light post-onboarding"
            )
        }

        register("wow_world_day_label_1_to_100_and_fallback") {
            let now = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 27, hour: 12)
            try checkEqual(
                SerbianFormatter.formatWorldDayLabel(birthDateIso: "2026-11-27", now: now, timeZone: Fixtures.belgrade, locale: .srLatn),
                "Dan 1 na ovom svetu",
                "day 1 sr"
            )
            try checkEqual(
                SerbianFormatter.formatWorldDayLabel(birthDateIso: "2026-11-14", now: now, timeZone: Fixtures.belgrade, locale: .en),
                "Day 14 in this world",
                "day 14 en"
            )
            try check(
                SerbianFormatter.formatWorldDayLabel(birthDateIso: "2027-01-01", now: now, timeZone: Fixtures.belgrade, locale: .srLatn) == nil,
                "future date nil"
            )
        }

        register("wow_solar_ephemeris_belgrade_polar_and_unknown_tz") {
            let solstice = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 6, day: 21, hour: 12)
            let belgradeWindow = SolarEphemeris.compute(date: solstice, timeZone: Fixtures.belgrade)
            try check(belgradeWindow?.kind == .normal, "belgrade normal")
            try check(abs((belgradeWindow?.sunriseMinute ?? 0) - 292.0) <= 10.0, "belgrade summer sunrise +-10m")

            let arcticTZ = TimeZone(identifier: "Arctic/Longyearbyen") ?? Fixtures.gmt
            let arcticJun = Fixtures.date(in: arcticTZ, year: 2026, month: 6, day: 21, hour: 12)
            try checkEqual(SolarEphemeris.compute(date: arcticJun, timeZone: arcticTZ)?.kind, .polarDay, "arctic polar day")

            let fixedOffset = TimeZone(secondsFromGMT: 7_200) ?? Fixtures.gmt
            try check(SolarEphemeris.compute(date: solstice, timeZone: fixedOffset) == nil, "unknown tz nil")
        }

        register("wow_ritam_export_builder_privacy_vault") {
            let dayDate = Fixtures.date(in: Fixtures.belgrade, year: 2026, month: 11, day: 20, hour: 12)
            let day = RhythmDaySummary(
                dateKey: "2026-11-20",
                date: dayDate,
                dayIndex: 0,
                sleepArcs: [RhythmSleepArc(startMinuteOfDay: 60, endMinuteOfDay: 240, isNight: true, isActive: false)],
                feedPoints: [RhythmFeedPoint(minuteOfDay: 300, method: .breast, occurredAtUtc: dayDate)],
                daySleepMinutes: 60,
                nightSleepMinutes: 480,
                daySleepHours: 1.0,
                nightSleepHours: 8.0,
                totalSleepHours: 9.0,
                feedCount: 3,
                bottleVolumeMl: 0,
                wetDiapers: 4,
                dirtyDiapers: 0,
                totalDiapers: 4,
                tummyTimeMinutes: 5,
                tummyTimeCount: 1,
                hasAnyRecords: true
            )
            let profile = BabyProfile(nickname: "Malo Sunce", birthDateIso: "2026-11-07")
            var stickerOpts = RitamExportOptions.defaultOptions(for: .sticker, theme: .night)
            stickerOpts.includeNickname = true
            let stickerPayload = RitamExportBuilder.build(
                day: day,
                babyProfile: profile,
                timeZone: Fixtures.belgrade,
                locale: .srLatn,
                options: stickerOpts
            )
            try check(stickerPayload.displayHeader == nil, "sticker forces nickname nil")
            try check(stickerPayload.countsLine == nil, "sticker defaults counts nil")
            try checkEqual(stickerPayload.headlineLine, "Dan 14 na ovom svetu", "sticker day as of day.date")
        }

        var passed = 0
        var failed = 0
        for (name, body) in tests {
            do {
                try await body()
                print("[PASS] \(name)")
                passed += 1
            } catch {
                print("[FAIL] \(name): \(error)")
                failed += 1
            }
        }
        print("Summary: \(passed)/\(tests.count) passed")
        exit(failed > 0 ? 1 : 0)
    }
}

await CoreTestRunner.run()
