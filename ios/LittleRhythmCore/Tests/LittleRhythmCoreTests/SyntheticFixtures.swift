import Foundation
@testable import LittleRhythmCore

final class TestClock: Clock, @unchecked Sendable {
    private let lock = NSLock()
    private var _now: Date
    private var _timeZone: TimeZone

    init(
        now: Date,
        timeZone: TimeZone = SyntheticFixtures.belgradeTZ
    ) {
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

    func setNow(_ newDate: Date) {
        lock.lock()
        _now = newDate
        lock.unlock()
    }

    func setTimeZone(_ newTimeZone: TimeZone) {
        lock.lock()
        _timeZone = newTimeZone
        lock.unlock()
    }

    func advance(by seconds: TimeInterval) {
        lock.lock()
        _now = _now.addingTimeInterval(seconds)
        lock.unlock()
    }
}

enum SyntheticFixtures {
    static let belgradeTZ = TimeZone(identifier: "Europe/Belgrade")!
    static let newYorkTZ = TimeZone(identifier: "America/New_York")!
    static let gmtTZ = TimeZone(secondsFromGMT: 0)!

    static func date(
        in timeZone: TimeZone,
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int = 0,
        second: Int = 0
    ) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let comps = DateComponents(
            timeZone: timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: second
        )
        return cal.date(from: comps)!
    }

    static func makeEvent(
        id: UUID = UUID(),
        occurredAtUtc: Date,
        timeZone: TimeZone = belgradeTZ,
        payload: EventPayload,
        createdAtUtc: Date? = nil,
        updatedAtUtc: Date? = nil,
        deletedAtUtc: Date? = nil,
        revision: Int = 1
    ) -> BabyEvent {
        let created = createdAtUtc ?? occurredAtUtc
        let updated = updatedAtUtc ?? created
        return BabyEvent(
            id: id,
            occurredAtUtc: occurredAtUtc,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurredAtUtc),
            payload: payload,
            createdAtUtc: created,
            updatedAtUtc: updated,
            deletedAtUtc: deletedAtUtc,
            revision: revision
        )
    }

    /// Generates an isolated temporary SQLite URL for a single test and cleans up on teardown.
    static func makeTempDatabaseURL(fileName: String = "little-rhythm-test.sqlite") -> (dir: URL, dbURL: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LittleRhythmTests-\(UUID().uuidString)", isDirectory: true)
        let dbURL = dir.appendingPathComponent(fileName, isDirectory: false)
        return (dir, dbURL)
    }
}
