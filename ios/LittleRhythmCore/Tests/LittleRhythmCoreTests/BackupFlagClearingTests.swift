import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("ADR-032 / ADR-039 verified legacy backup-flag clearing")
struct BackupFlagClearingTests {
    private struct FlagWriteFailed: Error {}

    @Test("A flag that clears on the first write is verified after one attempt with no pause")
    func verifiesOnFirstAttempt() {
        var excluded = true
        var writes = 0
        var pauses = 0
        let result = BackupFlagClearing.clear(
            write: {
                writes += 1
                excluded = false
            },
            read: { excluded },
            pause: { pauses += 1 }
        )
        #expect(result == BackupFlagClearing.Result(isCleared: true, attempts: 1))
        #expect(writes == 1 && pauses == 0)
    }

    @Test("A write that does not take on the first attempt is retried until the read-back confirms it")
    func retriesWhenReadBackStillReportsExcluded() {
        var reads = 0
        var writes = 0
        let result = BackupFlagClearing.clear(
            write: { writes += 1 },
            read: {
                reads += 1
                return reads < 3
            },
            pause: {}
        )
        #expect(result == BackupFlagClearing.Result(isCleared: true, attempts: 3))
        #expect(writes == 3)
    }

    @Test("A flag that never clears is reported unverified after the bounded attempts and never throws")
    func reportsUnverifiedAfterBoundedAttempts() {
        var writes = 0
        let result = BackupFlagClearing.clear(maxAttempts: 3, write: { writes += 1 }, read: { true }, pause: {})
        #expect(result == BackupFlagClearing.Result(isCleared: false, attempts: 3))
        #expect(writes == 3)
    }

    @Test("A throwing write is a failed attempt, a throwing or nil read never counts as cleared")
    func throwingWriteAndUnreadableFlagAreNotVerified() {
        let failedWrite = BackupFlagClearing.clear(
            maxAttempts: 2, write: { throw FlagWriteFailed() }, read: { false }, pause: {}
        )
        #expect(failedWrite == BackupFlagClearing.Result(isCleared: false, attempts: 2))

        let unreadable = BackupFlagClearing.clear(
            maxAttempts: 2, write: {}, read: { throw FlagWriteFailed() }, pause: {}
        )
        #expect(unreadable == BackupFlagClearing.Result(isCleared: false, attempts: 2))

        let nilFlag = BackupFlagClearing.clear(maxAttempts: 2, write: {}, read: { nil }, pause: {})
        #expect(nilFlag.isCleared == false)
    }

    @Test("A flag that already reads clear is left alone with zero writes when skipIfAlreadyClear is set")
    func skipsWriteWhenAlreadyClear() {
        var writes = 0
        let result = BackupFlagClearing.clear(
            skipIfAlreadyClear: true, write: { writes += 1 }, read: { false }, pause: {}
        )
        #expect(result == BackupFlagClearing.Result(isCleared: true, attempts: 0))
        #expect(writes == 0)

        let stillExcluded = BackupFlagClearing.clear(
            maxAttempts: 2, skipIfAlreadyClear: true, write: { writes += 1 }, read: { true }, pause: {}
        )
        #expect(stillExcluded.isCleared == false && writes == 2)
    }

    @Test("A directory flag that reappears after open is cleared again by the next write")
    func directoryFlagSelfHealsOnNextWrite() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try SQLiteEventStore(databaseURL: dbURL)
        #if canImport(Darwin)
        try setExcluded(true, at: dir)
        #expect(try isExcluded(at: dir) == true)
        let now = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 30, hour: 2, minute: 30
        )
        try await store.saveNewEvent(
            SyntheticFixtures.makeEvent(occurredAtUtc: now, payload: .diaper(DiaperDetails(diaperType: .wet)))
        )
        #expect(try isExcluded(at: dir) == false)
        #expect(try isExcluded(at: dbURL) == false)
        #else
        _ = store
        #endif
    }
}

#if canImport(Darwin)
extension BackupFlagClearingTests {
    private func setExcluded(_ excluded: Bool, at url: URL) throws {
        var target = URL(fileURLWithPath: url.path)
        var values = URLResourceValues()
        values.isExcludedFromBackup = excluded
        try target.setResourceValues(values)
    }

    private func isExcluded(at url: URL) throws -> Bool? {
        var fresh = URL(fileURLWithPath: url.path)
        fresh.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
        return try fresh.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
    }
}
#endif
