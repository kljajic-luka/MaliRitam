import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    struct EncodedEventColumns {
        var endedAtUtc: Date?
        var feedMethod: FeedMethod?
        var breastSide: BreastSide?
        var leftDurationSec: Int?
        var rightDurationSec: Int?
        var bottleContent: BottleContent?
        var volumeMl: Int?
        var diaperType: DiaperType?
        var stoolNote: StoolNote?
        var sleepTagsJson = "[]"
        var tummyDurationMin: Int?
        var note: String?
    }

    func encodePayload(_ payload: EventPayload) throws -> EncodedEventColumns {
        switch payload {
        case .feed(let details):
            return EncodedEventColumns(
                endedAtUtc: details.endedAtUtc,
                feedMethod: details.method,
                breastSide: details.breastSide,
                leftDurationSec: details.leftDurationSeconds,
                rightDurationSec: details.rightDurationSeconds,
                bottleContent: details.bottleContent,
                volumeMl: details.volumeMl,
                note: details.note
            )
        case .diaper(let details):
            return EncodedEventColumns(
                diaperType: details.diaperType,
                stoolNote: details.stoolNote,
                note: details.note
            )
        case .sleep(let details):
            return EncodedEventColumns(
                endedAtUtc: details.endedAtUtc,
                sleepTagsJson: try Self.encodeTagsJson(details.tags),
                note: details.note
            )
        case .tummyTime(let details):
            return EncodedEventColumns(
                tummyDurationMin: details.durationMinutes,
                note: details.note
            )
        }
    }

    func decodeEventRow(_ statement: OpaquePointer) throws -> BabyEvent {
        guard let idString = columnText(statement, index: 0),
            let id = UUID(uuidString: idString),
            let babyIdString = columnText(statement, index: 1),
            let babyId = UUID(uuidString: babyIdString),
            let kindRaw = columnText(statement, index: 2),
            let kind = EventKind(rawValue: kindRaw),
            let timeZoneId = columnText(statement, index: 4)
        else {
            throw StorageError.queryFailed("Malformed event metadata column")
        }

        let payload = try decodeEventPayload(kind: kind, statement: statement)
        let deletedAt = columnOptionalDouble(statement, index: 20).map {
            Date(timeIntervalSince1970: $0)
        }
        return BabyEvent(
            id: id,
            babyId: babyId,
            occurredAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 3)),
            enteredTimeZoneId: timeZoneId,
            enteredUtcOffsetSeconds: Int(sqlite3_column_int(statement, 5)),
            payload: payload,
            createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 18)),
            updatedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 19)),
            deletedAtUtc: deletedAt,
            revision: Int(sqlite3_column_int(statement, 21)),
            originDeviceId: columnText(statement, index: 22),
            legacySourceId: columnText(statement, index: 23)
        )
    }

    private func decodeEventPayload(
        kind: EventKind,
        statement: OpaquePointer
    ) throws -> EventPayload {
        let endedAt = columnOptionalDouble(statement, index: 6).map { Date(timeIntervalSince1970: $0) }
        let note = columnText(statement, index: 17)
        switch kind {
        case .feed:
            return .feed(
                FeedDetails(
                    method: columnText(statement, index: 7).flatMap(FeedMethod.init(rawValue:)),
                    breastSide: columnText(statement, index: 8).flatMap(BreastSide.init(rawValue:)),
                    leftDurationSeconds: columnOptionalInt(statement, index: 9),
                    rightDurationSeconds: columnOptionalInt(statement, index: 10),
                    endedAtUtc: endedAt,
                    bottleContent: columnText(statement, index: 11).flatMap(BottleContent.init(rawValue:)),
                    volumeMl: columnOptionalInt(statement, index: 12),
                    note: note
                )
            )
        case .diaper:
            return .diaper(
                DiaperDetails(
                    diaperType: columnText(statement, index: 13).flatMap(DiaperType.init(rawValue:)),
                    stoolNote: columnText(statement, index: 14).flatMap(StoolNote.init(rawValue:)),
                    note: note
                )
            )
        case .sleep:
            guard let endedAt else {
                throw StorageError.queryFailed("Sleep event missing ended_at_utc")
            }
            let sleepTagsJson = columnText(statement, index: 15) ?? "[]"
            return .sleep(
                SleepDetails(endedAtUtc: endedAt, tags: Self.decodeTagsJson(sleepTagsJson), note: note)
            )
        case .tummyTime:
            guard let durationMinutes = columnOptionalInt(statement, index: 16) else {
                throw StorageError.queryFailed("Tummy time event missing tummy_duration_min")
            }
            return .tummyTime(TummyTimeDetails(durationMinutes: durationMinutes, note: note))
        }
    }

    static func encodeTagsJson(_ tags: [SleepTag]) throws -> String {
        let data = try JSONEncoder().encode(tags)
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    static func decodeTagsJson(_ json: String) -> [SleepTag] {
        guard let data = json.data(using: .utf8),
            let decoded = try? JSONDecoder().decode([SleepTag].self, from: data)
        else {
            return []
        }
        return decoded
    }
}
