import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func fetchActiveBaby() async throws -> BabyProfile {
        let prefs = try await loadPreferences()
        if let match = try fetchBabySync(id: prefs.activeBabyId) {
            return match
        }
        if let first = try fetchBabiesSync().first {
            return first
        }
        let now = Date()
        let fallback = BabyProfile(
            id: BabyProfile.defaultBabyId,
            createdAtUtc: now,
            updatedAtUtc: now
        )
        try withTransaction {
            try upsertBabyRowSync(fallback)
        }
        return fallback
    }

    public func fetchBabies() async throws -> [BabyProfile] {
        try fetchBabiesSync()
    }

    public func saveBabyProfile(_ baby: BabyProfile) async throws -> BabyProfile {
        try withTransaction {
            try upsertBabyRowSync(baby)
            try maybeEnqueueOutbox(
                OutboxMutation(
                    entityType: "baby",
                    entityId: baby.id,
                    baseRevision: 1,
                    opKind: .upsert,
                    payload: baby,
                    timestamp: baby.updatedAtUtc
                )
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return baby
    }

    public func loadPreferences() async throws -> UserPreferences {
        try loadPreferencesSync()
    }

    public func savePreferences(_ preferences: UserPreferences) async throws {
        try withTransaction {
            try savePreferencesSync(preferences)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    func loadPreferencesSync() throws -> UserPreferences {
        let query = "SELECT payload_json FROM preferences WHERE singleton_id = 1 LIMIT 1;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }

        let loaded = try fetchSingleRow(statement) { row -> UserPreferences in
            guard let jsonText = columnText(row, index: 0),
                let data = jsonText.data(using: .utf8)
            else {
                throw StorageError.queryFailed("Malformed preferences payload")
            }
            do {
                return try JSONDecoder().decode(UserPreferences.self, from: data)
            } catch {
                throw StorageError.queryFailed("Failed to decode preferences: \(error.localizedDescription)")
            }
        }
        return loaded ?? UserPreferences()
    }

    func savePreferencesSync(_ preferences: UserPreferences) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(preferences)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Failed to encode preferences UTF-8")
        }

        let query = """
            INSERT INTO preferences (singleton_id, payload_json, updated_at_utc)
            VALUES (1, ?, ?)
            ON CONFLICT(singleton_id) DO UPDATE SET
                payload_json = excluded.payload_json,
                updated_at_utc = excluded.updated_at_utc;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(jsonString, at: 1, stmt: statement)
        try bindDouble(Date().timeIntervalSince1970, at: 2, stmt: statement)
        try stepDone(statement)
    }

    func fetchBabiesSync() throws -> [BabyProfile] {
        let query = """
            SELECT id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
                   created_at_utc, updated_at_utc, archived_at_utc
            FROM babies
            WHERE archived_at_utc IS NULL
            ORDER BY created_at_utc ASC, id ASC;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        return try collectRows(statement) { try decodeBabyRow($0) }
    }

    func fetchBabySync(id: UUID) throws -> BabyProfile? {
        let query = """
            SELECT id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
                   created_at_utc, updated_at_utc, archived_at_utc
            FROM babies
            WHERE id = ?
            LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(id.uuidString, at: 1, stmt: statement)
        return try fetchSingleRow(statement) { try decodeBabyRow($0) }
    }

    func decodeBabyRow(_ statement: OpaquePointer) throws -> BabyProfile {
        guard let idString = columnText(statement, index: 0),
            let id = UUID(uuidString: idString),
            let modeString = columnText(statement, index: 4),
            let mode = FeedingMode(rawValue: modeString),
            let unitString = columnText(statement, index: 5),
            let unit = VolumeUnit(rawValue: unitString)
        else {
            throw StorageError.queryFailed("Malformed baby profile row")
        }
        let archivedAt = columnOptionalDouble(statement, index: 8).map {
            Date(timeIntervalSince1970: $0)
        }
        return BabyProfile(
            id: id,
            nickname: columnText(statement, index: 1),
            birthDateIso: columnText(statement, index: 2),
            manualStage: columnText(statement, index: 3).flatMap(DevelopmentalStage.init(rawValue:)),
            feedingMode: mode,
            volumeUnit: unit,
            createdAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 6)),
            updatedAtUtc: Date(timeIntervalSince1970: sqlite3_column_double(statement, 7)),
            archivedAtUtc: archivedAt
        )
    }

    func upsertBabyRowSync(_ baby: BabyProfile) throws {
        let query = """
            INSERT INTO babies (
                id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
                created_at_utc, updated_at_utc, archived_at_utc
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET
                nickname = excluded.nickname,
                birth_date_iso = excluded.birth_date_iso,
                manual_stage = excluded.manual_stage,
                feeding_mode = excluded.feeding_mode,
                volume_unit = excluded.volume_unit,
                updated_at_utc = excluded.updated_at_utc,
                archived_at_utc = excluded.archived_at_utc;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(baby.id.uuidString, at: 1, stmt: statement)
        try bindOptionalText(baby.nickname, at: 2, stmt: statement)
        try bindOptionalText(baby.birthDateIso, at: 3, stmt: statement)
        try bindOptionalText(baby.manualStage?.rawValue, at: 4, stmt: statement)
        try bindText(baby.feedingMode.rawValue, at: 5, stmt: statement)
        try bindText(baby.volumeUnit.rawValue, at: 6, stmt: statement)
        try bindDouble(baby.createdAtUtc.timeIntervalSince1970, at: 7, stmt: statement)
        try bindDouble(baby.updatedAtUtc.timeIntervalSince1970, at: 8, stmt: statement)
        try bindOptionalDouble(baby.archivedAtUtc?.timeIntervalSince1970, at: 9, stmt: statement)
        try stepDone(statement)
    }
}
