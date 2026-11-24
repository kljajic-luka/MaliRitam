import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("PendingIntentOps Class C Spool & 3 a.m. Lock-Screen Durability")
struct PendingIntentSpoolTests {
    private func utcDate(year: Int, month: Int, day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SyntheticFixtures.gmtTZ
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: components))
    }

    private actor CallRecorder {
        private(set) var wasCalled = false
        func record() { wasCalled = true }
    }

    @Test("Locked protected-data state and SQLite open/auth errors enqueue durably into PendingIntentOps.jsonl")
    func lockedStateAndOpenAuthErrorsEnqueueWhileDoubleFailureThrows() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool(fileURL: spoolURL)
        let now = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 10)

        let recorder = CallRecorder()
        let op1 = PendingIntentOp(kind: .stopSleep, queuedAtUtc: now, enteredTimeZoneId: "Europe/Belgrade")
        let lockedOutcome = try await PendingIntentDispatcher.executeOrSpool(
            op: op1,
            isProtectedDataAvailable: { false },
            spool: spool,
            commit: {
                await recorder.record()
                return "committed"
            }
        )
        #expect(await recorder.wasCalled == false)
        if case .spooled(let spooledOp) = lockedOutcome {
            #expect(spooledOp.id == op1.id)
        } else {
            Issue.record("Expected .spooled when protected data is unavailable")
        }

        // Simulate 10-second Class A eviction race: isProtectedDataAvailable was true, then SQLite denies auth.
        let op2 = PendingIntentOp(kind: .logDiaper, queuedAtUtc: now.addingTimeInterval(30), diaperType: .wet)
        let raceOutcome = try await PendingIntentDispatcher.executeOrSpool(
            op: op2,
            isProtectedDataAvailable: { true },
            spool: spool,
            commit: { () async throws -> String in
                throw StorageError.openFailed("authorization denied (23)")
            }
        )
        if case .spooled(let spooledOp) = raceOutcome {
            #expect(spooledOp.id == op2.id)
        } else {
            Issue.record("Expected .spooled when Class A SQLite throws open/auth error")
        }

        // Domain state errors on an unlocked DB must NOT be spooled.
        let op3 = PendingIntentOp(kind: .stopSleep, queuedAtUtc: now.addingTimeInterval(60))
        await #expect(throws: StorageError.noActiveSleepDraft) {
            _ = try await PendingIntentDispatcher.executeOrSpool(
                op: op3,
                isProtectedDataAvailable: { true },
                spool: spool,
                commit: { () async throws -> String in
                    throw StorageError.noActiveSleepDraft
                }
            )
        }
        let pending = try await spool.readPending()
        #expect(pending.operations.map(\.id) == [op1.id, op2.id])

        // Critical invariant: if BOTH SQLite AND spool fail, executeOrSpool MUST throw so Live Activity stays alive.
        let blockerFile = dir.appendingPathComponent("not-a-directory", isDirectory: false)
        try Data("x".utf8).write(to: blockerFile)
        let unwritableSpool = PendingIntentSpool(
            fileURL: blockerFile.appendingPathComponent("PendingIntentOps.jsonl", isDirectory: false)
        )
        await #expect(throws: (any Error).self) {
            _ = try await PendingIntentDispatcher.executeOrSpool(
                op: op3,
                isProtectedDataAvailable: { false },
                spool: unwritableSpool,
                commit: {
                    "unreachable"
                }
            )
        }
    }

    @Test(
        "Spooled 3 a.m. stopSleep replays at 7 a.m. unlock with exact monotonic timestamp and updates WidgetProjection")
    func spooledStopSleepPreservesMonotonicTimestampAcrossUnlock() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let widgetURL = dir.appendingPathComponent("WidgetProjection.json", isDirectory: false)
        let spool = PendingIntentSpool(fileURL: spoolURL)
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)

        let sleepStart = try utcDate(year: 2026, month: 11, day: 24, hour: 1, minute: 0)
        let clock = TestClock(
            now: sleepStart,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-nightstand-1",
            monotonicSeconds: 1_000.0
        )
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(
            repository: store,
            clock: clock,
            widgetProjectionStore: widgetStore,
            intentSpool: spool
        )

        var prefs = try await service.loadPreferences()
        prefs.homeWidgetEnabled = true
        try await service.savePreferences(prefs)
        _ = try await service.startSleepTimer(tags: [.crib])

        // 2h15m (8,100s) real sleep elapses; NTP shifts wall clock +20m; parent taps Stop at 3:15 a.m. while locked.
        clock.advance(by: 8_100)
        clock.jumpWallClock(by: 1_200)
        let stopOp = PendingIntentOp(
            kind: .stopSleep,
            queuedAtUtc: clock.now,
            enteredTimeZoneId: clock.timeZone.identifier,
            monotonicSample: clock.monotonicSample()
        )
        try await spool.append(stopOp)

        // Parent unlocks phone hours later at 7:00 a.m.
        clock.advance(by: 13_500)
        let replayedCount = try await service.replayPendingIntentSpool()
        #expect(replayedCount == 1)
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))

        let saved = try #require(try await store.fetchEvent(id: stopOp.id, includeDeleted: false))
        let duration = try #require(saved.sleepDurationSeconds)
        #expect(abs(duration - 8_100.0) < 0.01)
        #expect(saved.occurredAtUtc == sleepStart)

        let projection = try #require(try await widgetStore.read())
        #expect(projection.lastCompletedSleepStartUtc == sleepStart)
        #expect(projection.lastCompletedSleepEndUtc == sleepStart.addingTimeInterval(8_100))
    }

    @Test(
        "Multi-step locked nursing sequence (switchSide -> pause -> resume -> stopFeed) replays accurately and idempotently"
    )
    func multiStepLockedNursingReplayAndCrashIdempotency() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool(fileURL: spoolURL)
        let start = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 0)
        let clock = TestClock(
            now: start,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-feed-1",
            monotonicSeconds: 5_000.0
        )
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock, intentSpool: spool)

        _ = try await service.startFeedTimer(side: .left)

        // 8m (480s) on left -> switch to right while locked.
        clock.advance(by: 480)
        try await spool.append(
            PendingIntentOp(
                kind: .switchBreastSide,
                queuedAtUtc: clock.now,
                enteredTimeZoneId: clock.timeZone.identifier,
                monotonicSample: clock.monotonicSample(),
                breastSide: .right
            )
        )

        // 6m (360s) on right -> pause for 2m -> resume -> 4m (240s) more on right -> stopFeed.
        clock.advance(by: 360)
        try await spool.append(
            PendingIntentOp(
                kind: .togglePauseFeed,
                queuedAtUtc: clock.now,
                enteredTimeZoneId: clock.timeZone.identifier,
                monotonicSample: clock.monotonicSample()
            )
        )
        clock.advance(by: 120)
        try await spool.append(
            PendingIntentOp(
                kind: .togglePauseFeed,
                queuedAtUtc: clock.now,
                enteredTimeZoneId: clock.timeZone.identifier,
                monotonicSample: clock.monotonicSample()
            )
        )
        clock.advance(by: 240)
        let stopFeedOp = PendingIntentOp(
            kind: .stopFeed,
            queuedAtUtc: clock.now,
            enteredTimeZoneId: clock.timeZone.identifier,
            monotonicSample: clock.monotonicSample()
        )
        try await spool.append(stopFeedOp)

        let rawSpoolSnapshot = try Data(contentsOf: spoolURL)
        clock.advance(by: 7_200)

        let firstReplay = try await service.replayPendingIntentSpool()
        #expect(firstReplay == 4)

        let savedFeed = try #require(try await store.fetchEvent(id: stopFeedOp.id, includeDeleted: false))
        if case .feed(let details) = savedFeed.payload {
            #expect(details.breastSide == .both)
            #expect(details.leftDurationSeconds == 480)
            #expect(details.rightDurationSeconds == 600)
        } else {
            Issue.record("Expected breastfeed payload")
        }

        // Simulate crash before spool cleanup: restore raw PendingIntentOps.jsonl and replay again.
        try rawSpoolSnapshot.write(to: spoolURL)
        let secondReplay = try await service.replayPendingIntentSpool()
        #expect(secondReplay == 0)
        let history = try await service.fetchHistory(kind: .feed)
        #expect(history.count == 1)
    }

    @Test("Malformed or truncated JSONL lines are skipped without losing surrounding 3 a.m. operations")
    func malformedLinesAreSkippedAndCleanedUp() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool(fileURL: spoolURL)
        let base = try utcDate(year: 2026, month: 11, day: 24, hour: 2, minute: 30)
        let clock = TestClock(now: base.addingTimeInterval(600), timeZone: SyntheticFixtures.belgradeTZ)

        let opFeed = PendingIntentOp(kind: .logFeed, queuedAtUtc: base, feedMethod: .bottle)
        let opDiaper = PendingIntentOp(
            kind: .logDiaper,
            queuedAtUtc: base.addingTimeInterval(60),
            diaperType: .both
        )
        let line1 = try PendingIntentSpool.encodeLine(opFeed)
        let line2 = #"{"id":"truncated-json-line"#
        let line3 = try PendingIntentSpool.encodeLine(opDiaper)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let corruptedPayload = [line1, line2, line3].joined(separator: "\n") + "\n"
        try Data(corruptedPayload.utf8).write(to: spoolURL)

        let readResult = try await spool.readPending()
        #expect(readResult.malformedLineCount == 1)
        #expect(readResult.operations.count == 2)

        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock, intentSpool: spool)
        let applied = try await service.replayPendingIntentSpool()
        #expect(applied == 2)
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))

        let events = try await service.fetchHistory(kind: nil)
        #expect(events.count == 2)
    }

    @Test("eraseAllData() on EventService and SQLiteEventStore completely wipes PendingIntentOps.jsonl")
    func eraseAllDataPurgesSpoolCompletely() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool(fileURL: spoolURL)
        let now = try utcDate(year: 2026, month: 11, day: 24, hour: 4, minute: 0)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: TestClock(now: now), intentSpool: spool)

        try await spool.append(PendingIntentOp(kind: .startSleep, queuedAtUtc: now))
        #expect(FileManager.default.fileExists(atPath: spoolURL.path))

        try await service.eraseAllData()
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))

        // Also verify direct repository.eraseAllData() wipes PendingIntentOps.jsonl even without EventService.
        try await spool.append(PendingIntentOp(kind: .logFeed, queuedAtUtc: now))
        #expect(FileManager.default.fileExists(atPath: spoolURL.path))
        try await store.eraseAllData()
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))
        #expect(try await store.schemaVersion() == 3)
    }
}
