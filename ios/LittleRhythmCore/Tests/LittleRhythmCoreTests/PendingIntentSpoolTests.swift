import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("PendingIntentOps Class C Spool & 3 a.m. Lock-Screen Durability")
struct PendingIntentSpoolTests {
    private actor CallRecorder {
        private(set) var wasCalled = false
        func record() { wasCalled = true }
    }

    private func utcDate(year: Int, month: Int, day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SyntheticFixtures.gmtTZ
        let components = DateComponents(year: year, month: day == 0 ? 1 : month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: components))
    }

    @Test("Locked protected-data state and SQLite open/auth errors enqueue durably into PendingIntentOps.jsonl")
    func lockedStateAndOpenAuthErrorsEnqueueDurably() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spool = PendingIntentSpool.shared(for: DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL))
        let now = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 10)
        let recorder = CallRecorder()
        let firstOp = PendingIntentOp(kind: .stopSleep, queuedAtUtc: now, enteredTimeZoneId: "Europe/Belgrade")

        let lockedOutcome = try await PendingIntentDispatcher.executeOrSpool(
            operation: firstOp,
            isProtectedDataAvailable: { false },
            spool: spool,
            commit: {
                await recorder.record()
                return "committed"
            }
        )
        #expect(await recorder.wasCalled == false)
        if case .spooled(let spooledOp) = lockedOutcome {
            #expect(spooledOp.id == firstOp.id)
        } else {
            Issue.record("Expected .spooled when protected data is unavailable")
        }

        let secondOp = PendingIntentOp(kind: .logDiaper, queuedAtUtc: now.addingTimeInterval(30), diaperType: .wet)
        let raceOutcome = try await PendingIntentDispatcher.executeOrSpool(
            operation: secondOp,
            isProtectedDataAvailable: { true },
            spool: spool,
            commit: { () async throws -> String in
                throw StorageError.openFailed("authorization denied (23)")
            }
        )
        if case .spooled(let spooledOp) = raceOutcome {
            #expect(spooledOp.id == secondOp.id)
        } else {
            Issue.record("Expected .spooled when Class A SQLite throws open/auth error")
        }
        let pending = try await spool.readPending()
        #expect(pending.operations.map(\.id) == [firstOp.id, secondOp.id])
    }

    @Test("Unlocked domain errors rethrow without spooling, and double failure throws to preserve Live Activity")
    func domainErrorsDoNotSpoolAndDoubleFailureThrows() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let spool = PendingIntentSpool(fileURL: DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL))
        let now = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 12)
        let domainOp = PendingIntentOp(kind: .stopSleep, queuedAtUtc: now)

        await #expect(throws: StorageError.noActiveSleepDraft) {
            _ = try await PendingIntentDispatcher.executeOrSpool(
                operation: domainOp,
                isProtectedDataAvailable: { true },
                spool: spool,
                commit: { () async throws -> String in
                    throw StorageError.noActiveSleepDraft
                }
            )
        }
        #expect(try await spool.readPending().operations.isEmpty)

        let blockerFile = dir.appendingPathComponent("not-a-directory", isDirectory: false)
        try Data("x".utf8).write(to: blockerFile)
        let unwritableSpool = PendingIntentSpool(
            fileURL: blockerFile.appendingPathComponent("PendingIntentOps.jsonl", isDirectory: false)
        )
        await #expect(throws: (any Error).self) {
            _ = try await PendingIntentDispatcher.executeOrSpool(
                operation: domainOp,
                isProtectedDataAvailable: { false },
                spool: unwritableSpool,
                commit: { "unreachable" }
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
        let spool = PendingIntentSpool.shared(for: spoolURL)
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

        clock.advance(by: 8_100)
        clock.jumpWallClock(by: 1_200)
        let stopOp = PendingIntentOp(
            kind: .stopSleep,
            queuedAtUtc: clock.now,
            enteredTimeZoneId: clock.timeZone.identifier,
            monotonicSample: clock.monotonicSample()
        )
        try await spool.append(stopOp)

        clock.advance(by: 13_500)
        #expect(try await service.replayPendingIntentSpool() == 1)
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))

        let saved = try #require(try await store.fetchEvent(id: stopOp.id, includeDeleted: false))
        #expect(abs((try #require(saved.sleepDurationSeconds)) - 8_100.0) < 0.01)
        let projection = try #require(try await widgetStore.read())
        #expect(projection.lastCompletedSleepEndUtc == sleepStart.addingTimeInterval(8_100))
    }

    @Test("Malformed or truncated JSONL lines are skipped without losing surrounding 3 a.m. operations")
    func malformedLinesAreSkippedAndCleanedUp() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let base = try utcDate(year: 2026, month: 11, day: 24, hour: 2, minute: 30)
        let clock = TestClock(now: base.addingTimeInterval(600), timeZone: SyntheticFixtures.belgradeTZ)

        let feedLine = try PendingIntentSpool.encodeLine(
            PendingIntentOp(kind: .logFeed, queuedAtUtc: base, feedMethod: .bottle)
        )
        let diaperLine = try PendingIntentSpool.encodeLine(
            PendingIntentOp(kind: .logDiaper, queuedAtUtc: base.addingTimeInterval(60), diaperType: .both)
        )
        let corruptedPayload = [feedLine, #"{"id":"truncated-json-line"#, diaperLine].joined(separator: "\n") + "\n"
        try Data(corruptedPayload.utf8).write(to: spoolURL)

        let readResult = try await spool.readPending()
        #expect(readResult.malformedLineCount == 1)
        #expect(readResult.operations.count == 2)

        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock, intentSpool: spool)
        #expect(try await service.replayPendingIntentSpool() == 2)
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))
        #expect(try await service.fetchHistory(kind: nil).count == 2)
    }

    @Test("eraseAllData() on EventService and SQLiteEventStore completely wipes PendingIntentOps.jsonl")
    func eraseAllDataPurgesSpoolCompletely() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let now = try utcDate(year: 2026, month: 11, day: 24, hour: 4, minute: 0)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: TestClock(now: now), intentSpool: spool)

        try await spool.append(PendingIntentOp(kind: .startSleep, queuedAtUtc: now))
        #expect(FileManager.default.fileExists(atPath: spoolURL.path))
        try await service.eraseAllData()
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))

        try await spool.append(PendingIntentOp(kind: .logFeed, queuedAtUtc: now))
        #expect(FileManager.default.fileExists(atPath: spoolURL.path))
        try await store.eraseAllData()
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))
        #expect(try await store.schemaVersion() == 3)
    }
}
