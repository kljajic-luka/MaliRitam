import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    static let eventSelectColumns = """
        id, baby_id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
        ended_at_utc, feed_method, breast_side, left_duration_sec, right_duration_sec,
        bottle_content, volume_ml, diaper_type, stool_note, sleep_tags_json,
        tummy_duration_min, note, created_at_utc, updated_at_utc, deleted_at_utc,
        revision, origin_device_id, legacy_source_id
        """

    func fetchEventSync(id: UUID, includeDeleted: Bool) throws -> BabyEvent? {
        let filter = includeDeleted ? "" : "AND deleted_at_utc IS NULL"
        let query = """
            SELECT \(Self.eventSelectColumns)
            FROM events
            WHERE id = ? \(filter)
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(id.uuidString, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { try decodeEventRow($0) }
    }

    func eventExistsByLegacySourceIdSync(
        _ legacySourceId: String,
        babyId: UUID
    ) throws -> Bool {
        let query = "SELECT 1 FROM events WHERE baby_id = ? AND legacy_source_id = ? LIMIT 1;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(babyId.uuidString, at: 1, stmt: statement)
        try bindText(legacySourceId, at: 2, stmt: statement)
        return try fetchSingleRow(statement) { _ in true } ?? false
    }

    func insertEventRow(_ event: BabyEvent) throws {
        let query = """
            INSERT INTO events (
                id, baby_id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
                ended_at_utc, feed_method, breast_side, left_duration_sec, right_duration_sec,
                bottle_content, volume_ml, diaper_type, stool_note, sleep_tags_json,
                tummy_duration_min, note, created_at_utc, updated_at_utc, deleted_at_utc,
                revision, origin_device_id, legacy_source_id
            ) VALUES (
                ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
                ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
            );
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }

        let encoded = try encodePayload(event.payload)
        try bindText(event.id.uuidString, at: 1, stmt: statement)
        try bindEventHeaderColumns(event, startingAt: 2, stmt: statement)
        try bindEncodedPayloadColumns(encoded, startingAt: 7, stmt: statement)
        try bindDouble(event.createdAtUtc.timeIntervalSince1970, at: 19, stmt: statement)
        try bindDouble(event.updatedAtUtc.timeIntervalSince1970, at: 20, stmt: statement)
        try bindOptionalDouble(event.deletedAtUtc?.timeIntervalSince1970, at: 21, stmt: statement)
        try bindInt(event.revision, at: 22, stmt: statement)
        try bindOptionalText(event.originDeviceId, at: 23, stmt: statement)
        try bindOptionalText(event.legacySourceId, at: 24, stmt: statement)
        try stepDone(statement)
    }

    func updateEventRow(_ updated: BabyEvent) throws {
        let query = """
            UPDATE events
            SET baby_id = ?, kind = ?, occurred_at_utc = ?, entered_tz = ?, entered_offset_sec = ?,
                ended_at_utc = ?, feed_method = ?, breast_side = ?, left_duration_sec = ?,
                right_duration_sec = ?, bottle_content = ?, volume_ml = ?, diaper_type = ?,
                stool_note = ?, sleep_tags_json = ?, tummy_duration_min = ?, note = ?,
                updated_at_utc = ?, deleted_at_utc = NULL, revision = ?,
                origin_device_id = ?, legacy_source_id = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }

        let encoded = try encodePayload(updated.payload)
        try bindEventHeaderColumns(updated, startingAt: 1, stmt: statement)
        try bindEncodedPayloadColumns(encoded, startingAt: 6, stmt: statement)
        try bindDouble(updated.updatedAtUtc.timeIntervalSince1970, at: 18, stmt: statement)
        try bindInt(updated.revision, at: 19, stmt: statement)
        try bindOptionalText(updated.originDeviceId, at: 20, stmt: statement)
        try bindOptionalText(updated.legacySourceId, at: 21, stmt: statement)
        try bindText(updated.id.uuidString, at: 22, stmt: statement)

        try stepDone(statement)
        guard try changesCount() == 1 else {
            throw StorageError.eventNotFound(updated.id)
        }
    }

    func upsertEventRowSync(_ event: BabyEvent) throws {
        let query = """
            UPDATE events
            SET baby_id = ?, kind = ?, occurred_at_utc = ?, entered_tz = ?, entered_offset_sec = ?,
                ended_at_utc = ?, feed_method = ?, breast_side = ?, left_duration_sec = ?,
                right_duration_sec = ?, bottle_content = ?, volume_ml = ?, diaper_type = ?,
                stool_note = ?, sleep_tags_json = ?, tummy_duration_min = ?, note = ?,
                updated_at_utc = ?, deleted_at_utc = ?, revision = ?,
                origin_device_id = ?, legacy_source_id = ?
            WHERE id = ?;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }

        let encoded = try encodePayload(event.payload)
        try bindEventHeaderColumns(event, startingAt: 1, stmt: statement)
        try bindEncodedPayloadColumns(encoded, startingAt: 6, stmt: statement)
        try bindDouble(event.updatedAtUtc.timeIntervalSince1970, at: 18, stmt: statement)
        try bindOptionalDouble(event.deletedAtUtc?.timeIntervalSince1970, at: 19, stmt: statement)
        try bindInt(event.revision, at: 20, stmt: statement)
        try bindOptionalText(event.originDeviceId, at: 21, stmt: statement)
        try bindOptionalText(event.legacySourceId, at: 22, stmt: statement)
        try bindText(event.id.uuidString, at: 23, stmt: statement)
        try stepDone(statement)
    }

    private func bindEventHeaderColumns(
        _ event: BabyEvent,
        startingAt offset: Int32,
        stmt statement: OpaquePointer
    ) throws {
        try bindText(event.babyId.uuidString, at: offset, stmt: statement)
        try bindText(event.kind.rawValue, at: offset + 1, stmt: statement)
        try bindDouble(event.occurredAtUtc.timeIntervalSince1970, at: offset + 2, stmt: statement)
        try bindText(event.enteredTimeZoneId, at: offset + 3, stmt: statement)
        try bindInt(event.enteredUtcOffsetSeconds, at: offset + 4, stmt: statement)
    }

    private func bindEncodedPayloadColumns(
        _ encoded: EncodedEventColumns,
        startingAt offset: Int32,
        stmt statement: OpaquePointer
    ) throws {
        try bindOptionalDouble(encoded.endedAtUtc?.timeIntervalSince1970, at: offset, stmt: statement)
        try bindOptionalText(encoded.feedMethod?.rawValue, at: offset + 1, stmt: statement)
        try bindOptionalText(encoded.breastSide?.rawValue, at: offset + 2, stmt: statement)
        try bindOptionalInt(encoded.leftDurationSec, at: offset + 3, stmt: statement)
        try bindOptionalInt(encoded.rightDurationSec, at: offset + 4, stmt: statement)
        try bindOptionalText(encoded.bottleContent?.rawValue, at: offset + 5, stmt: statement)
        try bindOptionalInt(encoded.volumeMl, at: offset + 6, stmt: statement)
        try bindOptionalText(encoded.diaperType?.rawValue, at: offset + 7, stmt: statement)
        try bindOptionalText(encoded.stoolNote?.rawValue, at: offset + 8, stmt: statement)
        try bindText(encoded.sleepTagsJson, at: offset + 9, stmt: statement)
        try bindOptionalInt(encoded.tummyDurationMin, at: offset + 10, stmt: statement)
        try bindOptionalText(encoded.note, at: offset + 11, stmt: statement)
    }
}
