import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

/// Native zero-dependency SQLite store with WAL durability, atomic v1->v2 migration,
/// backup exclusion, complete iOS file protection, CareRepository, and dormant outbox support.
public actor SQLiteEventStore: EventRepository, CareRepository {
    private static let currentSchemaVersion = 2

    nonisolated(unsafe) private var db: OpaquePointer?
    private let databaseURL: URL?
    private let applyFileProtection: Bool
    private let excludeFromBackup: Bool
    private let recordOutboxMutations: Bool

    public init(
        databaseURL: URL,
        applyFileProtection: Bool = true,
        excludeFromBackup: Bool = true,
        recordOutboxMutations: Bool = false
    ) throws {
        self.databaseURL = databaseURL
        self.applyFileProtection = applyFileProtection
        self.excludeFromBackup = excludeFromBackup
        self.recordOutboxMutations = recordOutboxMutations

        try Self.ensurePrivateParentDirectory(for: databaseURL, applyFileProtection: applyFileProtection)

        var handle: OpaquePointer?
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let openResult = sqlite3_open_v2(databaseURL.path, &handle, flags, nil)
        guard openResult == SQLITE_OK, let openedDb = handle else {
            let msg = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "sqlite3_open_v2 failed (\(openResult))"
            if let handle { sqlite3_close_v2(handle) }
            throw StorageError.openFailed(msg)
        }
        self.db = openedDb

        do {
            try Self.configureConnection(openedDb)
            try Self.migrateIfNeeded(openedDb)
            try Self.applySecurityAttributes(
                to: databaseURL,
                applyFileProtection: applyFileProtection,
                excludeFromBackup: excludeFromBackup
            )
        } catch {
            sqlite3_close_v2(openedDb)
            self.db = nil
            throw error
        }
    }

    public init(inMemory: Bool = true, recordOutboxMutations: Bool = false) throws {
        self.databaseURL = nil
        self.applyFileProtection = false
        self.excludeFromBackup = false
        self.recordOutboxMutations = recordOutboxMutations

        var handle: OpaquePointer?
        let target = inMemory ? ":memory:" : ""
        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        let openResult = sqlite3_open_v2(target, &handle, flags, nil)
        guard openResult == SQLITE_OK, let openedDb = handle else {
            let msg = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "sqlite3_open_v2 failed (\(openResult))"
            if let handle { sqlite3_close_v2(handle) }
            throw StorageError.openFailed(msg)
        }
        self.db = openedDb

        do {
            try Self.executeRaw("PRAGMA foreign_keys = ON;", on: openedDb)
            try Self.migrateIfNeeded(openedDb)
        } catch {
            sqlite3_close_v2(openedDb)
            self.db = nil
            throw error
        }
    }

    deinit {
        if let db {
            sqlite3_close_v2(db)
        }
    }

    // MARK: - EventRepository

    public func schemaVersion() async throws -> Int {
        let db = try requireDb()
        return try Self.readUserVersion(db)
    }

    public func saveNewEvent(_ event: BabyEvent) async throws {
        try withTransaction {
            try insertEventRow(event)
            try maybeEnqueueOutbox(
                entityType: "event",
                entityId: event.id,
                baseRev: event.revision,
                opKind: .upsert,
                payload: event,
                now: event.updatedAtUtc
            )
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func updateEvent(_ event: BabyEvent) async throws -> BabyEvent {
        let updated = try withTransaction {
            guard let existing = try fetchEventSync(id: event.id, includeDeleted: false) else {
                throw StorageError.eventNotFound(event.id)
            }
            var next = event
            next.revision = existing.revision + 1
            next.deletedAtUtc = nil

            try updateEventRow(next)
            try maybeEnqueueOutbox(
                entityType: "event",
                entityId: next.id,
                baseRev: existing.revision,
                opKind: .upsert,
                payload: next,
                now: next.updatedAtUtc
            )
            return next
        }
        try reapplySidecarSecurityIfFileBacked()
        return updated
    }

    public func softDeleteEvent(id: UUID, at deletedAt: Date) async throws -> BabyEvent {
        let deleted = try withTransaction {
            guard var existing = try fetchEventSync(id: id, includeDeleted: false) else {
                throw StorageError.eventNotFound(id)
            }
            let baseRev = existing.revision
            existing.deletedAtUtc = deletedAt
            existing.updatedAtUtc = deletedAt
            existing.revision = baseRev + 1

            let sql = """
            UPDATE events
            SET deleted_at_utc = ?,
                updated_at_utc = ?,
                revision = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindDouble(deletedAt.timeIntervalSince1970, at: 1, stmt: stmt)
            try bindDouble(deletedAt.timeIntervalSince1970, at: 2, stmt: stmt)
            try bindInt(existing.revision, at: 3, stmt: stmt)
            try bindText(id.uuidString, at: 4, stmt: stmt)
            try stepDone(stmt)

            guard try changesCount() == 1 else {
                throw StorageError.eventNotFound(id)
            }
            try maybeEnqueueOutbox(
                entityType: "event",
                entityId: existing.id,
                baseRev: baseRev,
                opKind: .softDelete,
                payload: existing,
                now: deletedAt
            )
            return existing
        }
        try reapplySidecarSecurityIfFileBacked()
        return deleted
    }

    public func restoreEvent(id: UUID, at restoredAt: Date) async throws -> BabyEvent {
        let restored = try withTransaction {
            guard var existing = try fetchEventSync(id: id, includeDeleted: true) else {
                throw StorageError.eventNotFound(id)
            }
            if existing.deletedAtUtc == nil {
                return existing
            }
            let baseRev = existing.revision
            existing.deletedAtUtc = nil
            existing.updatedAtUtc = restoredAt
            existing.revision = baseRev + 1

            let sql = """
            UPDATE events
            SET deleted_at_utc = NULL,
                updated_at_utc = ?,
                revision = ?
            WHERE id = ?;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindDouble(restoredAt.timeIntervalSince1970, at: 1, stmt: stmt)
            try bindInt(existing.revision, at: 2, stmt: stmt)
            try bindText(id.uuidString, at: 3, stmt: stmt)
            try stepDone(stmt)

            try maybeEnqueueOutbox(
                entityType: "event",
                entityId: existing.id,
                baseRev: baseRev,
                opKind: .restore,
                payload: existing,
                now: restoredAt
            )
            return existing
        }
        try reapplySidecarSecurityIfFileBacked()
        return restored
    }

    public func fetchActiveEvents(
        kind: EventKind? = nil,
        from: Date? = nil,
        to: Date? = nil
    ) async throws -> [BabyEvent] {
        try await fetchActiveEvents(babyId: nil, kind: kind, from: from, to: to)
    }

    public func fetchActiveEvents(
        babyId: UUID? = nil,
        kind: EventKind? = nil,
        from: Date? = nil,
        to: Date? = nil
    ) async throws -> [BabyEvent] {
        let db = try requireDb()
        var clauses = ["deleted_at_utc IS NULL"]
        if babyId != nil { clauses.append("baby_id = ?") }
        if kind != nil { clauses.append("kind = ?") }
        if from != nil { clauses.append("occurred_at_utc >= ?") }
        if to != nil { clauses.append("occurred_at_utc <= ?") }

        let sql = """
        SELECT \(Self.eventSelectColumns)
        FROM events
        WHERE \(clauses.joined(separator: " AND "))
        ORDER BY occurred_at_utc DESC, id DESC;
        """

        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        var bindIdx: Int32 = 1
        if let babyId {
            try bindText(babyId.uuidString, at: bindIdx, stmt: stmt)
            bindIdx += 1
        }
        if let kind {
            try bindText(kind.rawValue, at: bindIdx, stmt: stmt)
            bindIdx += 1
        }
        if let from {
            try bindDouble(from.timeIntervalSince1970, at: bindIdx, stmt: stmt)
            bindIdx += 1
        }
        if let to {
            try bindDouble(to.timeIntervalSince1970, at: bindIdx, stmt: stmt)
        }

        var results: [BabyEvent] = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                results.append(try decodeEventRow(stmt))
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return results
    }

    public func fetchAllEvents(includeDeleted: Bool = false) async throws -> [BabyEvent] {
        let db = try requireDb()
        let whereClause = includeDeleted ? "" : "WHERE deleted_at_utc IS NULL"
        let sql = """
        SELECT \(Self.eventSelectColumns)
        FROM events
        \(whereClause)
        ORDER BY occurred_at_utc DESC, id DESC;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        var results: [BabyEvent] = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                results.append(try decodeEventRow(stmt))
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return results
    }

    public func fetchEvent(id: UUID, includeDeleted: Bool = false) async throws -> BabyEvent? {
        try fetchEventSync(id: id, includeDeleted: includeDeleted)
    }

    public func fetchEvent(byLegacySourceId legacySourceId: String, babyId: UUID) async throws -> BabyEvent? {
        let db = try requireDb()
        let sql = """
        SELECT \(Self.eventSelectColumns)
        FROM events
        WHERE baby_id = ? AND legacy_source_id = ?
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(babyId.uuidString, at: 1, stmt: stmt)
        try bindText(legacySourceId, at: 2, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeEventRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    public func fetchLatestEvent(kind: EventKind) async throws -> BabyEvent? {
        let db = try requireDb()
        let sql = """
        SELECT \(Self.eventSelectColumns)
        FROM events
        WHERE deleted_at_utc IS NULL AND kind = ?
        ORDER BY occurred_at_utc DESC, id DESC
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(kind.rawValue, at: 1, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeEventRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    public func fetchLatestBreastSide() async throws -> BreastSideMemory? {
        let db = try requireDb()
        let sql = """
        SELECT breast_side, occurred_at_utc, entered_tz, entered_offset_sec
        FROM events
        WHERE deleted_at_utc IS NULL
          AND kind = 'feed'
          AND feed_method = 'breast'
          AND breast_side IS NOT NULL
        ORDER BY occurred_at_utc DESC, id DESC
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            guard let sideRaw = columnText(stmt, index: 0),
                  let side = BreastSide(rawValue: sideRaw),
                  let tzId = columnText(stmt, index: 2) else {
                throw StorageError.queryFailed("Malformed breast side row")
            }
            let occurredAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 1))
            let offsetSec = Int(sqlite3_column_int(stmt, 3))
            return BreastSideMemory(
                side: side,
                occurredAtUtc: occurredAt,
                enteredTimeZoneId: tzId,
                enteredUtcOffsetSeconds: offsetSec
            )
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    // MARK: - Babies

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
                entityType: "baby",
                entityId: baby.id,
                baseRev: 1,
                opKind: .upsert,
                payload: baby,
                now: baby.updatedAtUtc
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return baby
    }

    // MARK: - Active Sleep Draft

    public func fetchActiveSleepDraft() async throws -> ActiveSleepDraft? {
        try fetchActiveSleepDraftSync()
    }

    public func saveActiveSleepDraft(_ draft: ActiveSleepDraft) async throws {
        try withTransaction {
            if try fetchActiveSleepDraftSync() != nil {
                throw StorageError.activeSleepAlreadyRunning
            }
            try insertActiveSleepDraftSync(draft)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func updateActiveSleepDraft(_ draft: ActiveSleepDraft) async throws {
        try withTransaction {
            guard try fetchActiveSleepDraftSync() != nil else {
                throw StorageError.noActiveSleepDraft
            }
            let tagsJson = try Self.encodeTagsJson(draft.tags)
            let sql = """
            UPDATE active_sleep_draft
            SET baby_id = ?,
                started_at_utc = ?,
                entered_tz = ?,
                entered_offset_sec = ?,
                tags_json = ?
            WHERE singleton_id = 1;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindText(draft.babyId.uuidString, at: 1, stmt: stmt)
            try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 2, stmt: stmt)
            try bindText(draft.enteredTimeZoneId, at: 3, stmt: stmt)
            try bindInt(draft.enteredUtcOffsetSeconds, at: 4, stmt: stmt)
            try bindText(tagsJson, at: 5, stmt: stmt)
            try stepDone(stmt)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func clearActiveSleepDraft() async throws {
        try withTransaction {
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
        }
    }

    public func commitActiveSleep(
        endedAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        let event = try withTransaction {
            guard let draft = try fetchActiveSleepDraftSync() else {
                throw StorageError.noActiveSleepDraft
            }
            guard endedAtUtc > draft.startedAtUtc else {
                throw ValidationError.sleepEndBeforeOrEqualStart
            }

            let completed = BabyEvent(
                id: newEventId,
                babyId: draft.babyId,
                occurredAtUtc: draft.startedAtUtc,
                enteredTimeZoneId: draft.enteredTimeZoneId,
                enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
                payload: .sleep(SleepDetails(endedAtUtc: endedAtUtc, tags: draft.tags)),
                createdAtUtc: now,
                updatedAtUtc: now,
                deletedAtUtc: nil,
                revision: 1
            )

            try insertEventRow(completed)
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
            try maybeEnqueueOutbox(
                entityType: "event",
                entityId: completed.id,
                baseRev: 1,
                opKind: .upsert,
                payload: completed,
                now: now
            )
            return completed
        }
        try reapplySidecarSecurityIfFileBacked()
        return event
    }

    // MARK: - Active Feed Draft

    public func fetchActiveFeedDraft() async throws -> ActiveFeedDraft? {
        try fetchActiveFeedDraftSync()
    }

    public func saveActiveFeedDraft(_ draft: ActiveFeedDraft) async throws {
        try withTransaction {
            if try fetchActiveFeedDraftSync() != nil {
                throw StorageError.activeFeedAlreadyRunning
            }
            try insertActiveFeedDraftSync(draft)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func updateActiveFeedDraft(_ draft: ActiveFeedDraft) async throws {
        try withTransaction {
            guard try fetchActiveFeedDraftSync() != nil else {
                throw StorageError.noActiveFeedDraft
            }
            let normalizedSide: BreastSide = (draft.activeSide == .right) ? .right : .left
            let sql = """
            UPDATE active_feed_draft
            SET baby_id = ?,
                started_at_utc = ?,
                entered_tz = ?,
                entered_offset_sec = ?,
                active_side = ?,
                is_paused = ?,
                last_resumed_at_utc = ?,
                left_accumulated_sec = ?,
                right_accumulated_sec = ?
            WHERE singleton_id = 1;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindText(draft.babyId.uuidString, at: 1, stmt: stmt)
            try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 2, stmt: stmt)
            try bindText(draft.enteredTimeZoneId, at: 3, stmt: stmt)
            try bindInt(draft.enteredUtcOffsetSeconds, at: 4, stmt: stmt)
            try bindText(normalizedSide.rawValue, at: 5, stmt: stmt)
            try bindInt(draft.isPaused ? 1 : 0, at: 6, stmt: stmt)
            try bindOptionalDouble(draft.lastResumedAtUtc?.timeIntervalSince1970, at: 7, stmt: stmt)
            try bindInt(max(0, draft.leftAccumulatedSeconds), at: 8, stmt: stmt)
            try bindInt(max(0, draft.rightAccumulatedSeconds), at: 9, stmt: stmt)
            try stepDone(stmt)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func clearActiveFeedDraft() async throws {
        try withTransaction {
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
        }
    }

    public func commitActiveFeed(
        details: FeedDetails,
        occurredAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        let event = try withTransaction {
            guard let draft = try fetchActiveFeedDraftSync() else {
                throw StorageError.noActiveFeedDraft
            }
            let completed = BabyEvent(
                id: newEventId,
                babyId: draft.babyId,
                occurredAtUtc: occurredAtUtc,
                enteredTimeZoneId: draft.enteredTimeZoneId,
                enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
                payload: .feed(details),
                createdAtUtc: now,
                updatedAtUtc: now,
                deletedAtUtc: nil,
                revision: 1
            )
            try insertEventRow(completed)
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
            try maybeEnqueueOutbox(
                entityType: "event",
                entityId: completed.id,
                baseRev: 1,
                opKind: .upsert,
                payload: completed,
                now: now
            )
            return completed
        }
        try reapplySidecarSecurityIfFileBacked()
        return event
    }

    // MARK: - CareRepository (Strictly Local-Only)

    public func fetchCareItems(babyId: UUID, includeArchived: Bool = false) async throws -> [CareItem] {
        let db = try requireDb()
        var clauses = ["baby_id = ?"]
        if !includeArchived {
            clauses.append("is_archived = 0")
        }
        let sql = """
        SELECT \(Self.careItemColumns)
        FROM care_items
        WHERE \(clauses.joined(separator: " AND "))
        ORDER BY is_pinned DESC, updated_at_utc DESC, id ASC;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(babyId.uuidString, at: 1, stmt: stmt)

        var items: [CareItem] = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                items.append(try decodeCareItemRow(stmt))
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return items
    }

    public func fetchCareItem(id: UUID) async throws -> CareItem? {
        try fetchCareItemSync(id: id)
    }

    public func saveCareItem(_ item: CareItem) async throws -> CareItem {
        try withTransaction {
            try insertCareItemSync(item)
            try maybeEnqueueOutbox(
                entityType: "care_item",
                entityId: item.id,
                baseRev: item.revision,
                opKind: .upsert,
                payload: item,
                now: item.updatedAtUtc
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return item
    }

    public func updateCareItem(_ item: CareItem) async throws -> CareItem {
        let updated = try withTransaction {
            guard let existing = try fetchCareItemSync(id: item.id) else {
                throw StorageError.careItemNotFound(item.id)
            }
            var next = item
            next.revision = existing.revision + 1
            try updateCareItemRowSync(next)
            try maybeEnqueueOutbox(
                entityType: "care_item",
                entityId: next.id,
                baseRev: existing.revision,
                opKind: .upsert,
                payload: next,
                now: next.updatedAtUtc
            )
            return next
        }
        try reapplySidecarSecurityIfFileBacked()
        return updated
    }

    public func fetchCareEntries(
        babyId: UUID,
        itemId: UUID? = nil,
        from: Date? = nil,
        to: Date? = nil,
        includeDeleted: Bool = false
    ) async throws -> [CareEntry] {
        let db = try requireDb()
        var clauses = ["baby_id = ?"]
        if !includeDeleted { clauses.append("deleted_at_utc IS NULL") }
        if itemId != nil { clauses.append("item_id = ?") }
        if from != nil { clauses.append("recorded_at_utc >= ?") }
        if to != nil { clauses.append("recorded_at_utc <= ?") }

        let sql = """
        SELECT \(Self.careEntryColumns)
        FROM care_entries
        WHERE \(clauses.joined(separator: " AND "))
        ORDER BY recorded_at_utc DESC, id DESC;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        var idx: Int32 = 1
        try bindText(babyId.uuidString, at: idx, stmt: stmt)
        idx += 1
        if let itemId {
            try bindText(itemId.uuidString, at: idx, stmt: stmt)
            idx += 1
        }
        if let from {
            try bindDouble(from.timeIntervalSince1970, at: idx, stmt: stmt)
            idx += 1
        }
        if let to {
            try bindDouble(to.timeIntervalSince1970, at: idx, stmt: stmt)
        }

        var results: [CareEntry] = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                results.append(try decodeCareEntryRow(stmt))
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return results
    }

    public func fetchCareEntry(id: UUID, includeDeleted: Bool = false) async throws -> CareEntry? {
        try fetchCareEntrySync(id: id, includeDeleted: includeDeleted)
    }

    public func fetchLatestCareEntry(babyId: UUID, itemId: UUID) async throws -> CareEntry? {
        let db = try requireDb()
        let sql = """
        SELECT \(Self.careEntryColumns)
        FROM care_entries
        WHERE baby_id = ? AND item_id = ? AND deleted_at_utc IS NULL
        ORDER BY recorded_at_utc DESC, id DESC
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(babyId.uuidString, at: 1, stmt: stmt)
        try bindText(itemId.uuidString, at: 2, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeCareEntryRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    public func saveCareEntry(_ entry: CareEntry) async throws -> CareEntry {
        try withTransaction {
            if try careEntryExistsByIdempotencyKeySync(entry.idempotencyKey) {
                throw StorageError.duplicateCareIdempotencyKey(entry.idempotencyKey)
            }
            try insertCareEntrySync(entry)
            try maybeEnqueueOutbox(
                entityType: "care_entry",
                entityId: entry.id,
                baseRev: entry.revision,
                opKind: .upsert,
                payload: entry,
                now: entry.updatedAtUtc
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return entry
    }

    public func updateCareEntry(_ entry: CareEntry) async throws -> CareEntry {
        let updated = try withTransaction {
            guard let existing = try fetchCareEntrySync(id: entry.id, includeDeleted: false) else {
                throw StorageError.careEntryNotFound(entry.id)
            }
            var next = entry
            next.revision = existing.revision + 1
            next.deletedAtUtc = nil

            let sql = """
            UPDATE care_entries
            SET item_name_snapshot = ?,
                category_snapshot = ?,
                action_verb = ?,
                recorded_at_utc = ?,
                entered_tz = ?,
                entered_offset_sec = ?,
                logged_by_name = ?,
                note = ?,
                updated_at_utc = ?,
                revision = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindText(next.itemNameSnapshot, at: 1, stmt: stmt)
            try bindOptionalText(next.categorySnapshot?.rawValue, at: 2, stmt: stmt)
            try bindText(next.actionVerb.rawValue, at: 3, stmt: stmt)
            try bindDouble(next.recordedAtUtc.timeIntervalSince1970, at: 4, stmt: stmt)
            try bindText(next.enteredTimeZoneId, at: 5, stmt: stmt)
            try bindInt(next.enteredUtcOffsetSeconds, at: 6, stmt: stmt)
            try bindOptionalText(next.loggedByName, at: 7, stmt: stmt)
            try bindOptionalText(next.note, at: 8, stmt: stmt)
            try bindDouble(next.updatedAtUtc.timeIntervalSince1970, at: 9, stmt: stmt)
            try bindInt(next.revision, at: 10, stmt: stmt)
            try bindText(next.id.uuidString, at: 11, stmt: stmt)
            try stepDone(stmt)
            guard try changesCount() == 1 else {
                throw StorageError.careEntryNotFound(entry.id)
            }
            try maybeEnqueueOutbox(
                entityType: "care_entry",
                entityId: next.id,
                baseRev: existing.revision,
                opKind: .upsert,
                payload: next,
                now: next.updatedAtUtc
            )
            return next
        }
        try reapplySidecarSecurityIfFileBacked()
        return updated
    }

    public func softDeleteCareEntry(id: UUID, at deletedAt: Date) async throws -> CareEntry {
        let deleted = try withTransaction {
            guard var existing = try fetchCareEntrySync(id: id, includeDeleted: false) else {
                throw StorageError.careEntryNotFound(id)
            }
            let baseRev = existing.revision
            existing.deletedAtUtc = deletedAt
            existing.updatedAtUtc = deletedAt
            existing.revision = baseRev + 1

            let sql = """
            UPDATE care_entries
            SET deleted_at_utc = ?,
                updated_at_utc = ?,
                revision = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindDouble(deletedAt.timeIntervalSince1970, at: 1, stmt: stmt)
            try bindDouble(deletedAt.timeIntervalSince1970, at: 2, stmt: stmt)
            try bindInt(existing.revision, at: 3, stmt: stmt)
            try bindText(id.uuidString, at: 4, stmt: stmt)
            try stepDone(stmt)

            try maybeEnqueueOutbox(
                entityType: "care_entry",
                entityId: existing.id,
                baseRev: baseRev,
                opKind: .softDelete,
                payload: existing,
                now: deletedAt
            )
            return existing
        }
        try reapplySidecarSecurityIfFileBacked()
        return deleted
    }

    public func restoreCareEntry(id: UUID, at restoredAt: Date) async throws -> CareEntry {
        let restored = try withTransaction {
            guard var existing = try fetchCareEntrySync(id: id, includeDeleted: true) else {
                throw StorageError.careEntryNotFound(id)
            }
            if existing.deletedAtUtc == nil {
                return existing
            }
            let baseRev = existing.revision
            existing.deletedAtUtc = nil
            existing.updatedAtUtc = restoredAt
            existing.revision = baseRev + 1

            let sql = """
            UPDATE care_entries
            SET deleted_at_utc = NULL,
                updated_at_utc = ?,
                revision = ?
            WHERE id = ?;
            """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            try bindDouble(restoredAt.timeIntervalSince1970, at: 1, stmt: stmt)
            try bindInt(existing.revision, at: 2, stmt: stmt)
            try bindText(id.uuidString, at: 3, stmt: stmt)
            try stepDone(stmt)

            try maybeEnqueueOutbox(
                entityType: "care_entry",
                entityId: existing.id,
                baseRev: baseRev,
                opKind: .restore,
                payload: existing,
                now: restoredAt
            )
            return existing
        }
        try reapplySidecarSecurityIfFileBacked()
        return restored
    }

    // MARK: - Preferences

    public func loadPreferences() async throws -> UserPreferences {
        try loadPreferencesSync()
    }

    public func savePreferences(_ preferences: UserPreferences) async throws {
        try withTransaction {
            try savePreferencesSync(preferences)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    // MARK: - Outbox

    public func fetchPendingOutboxOps() async throws -> [OutboxOp] {
        let db = try requireDb()
        let sql = """
        SELECT op_id, entity_type, entity_id, base_rev, op_kind, payload_json, state, attempt_count, created_at_utc, updated_at_utc
        FROM outbox_ops
        WHERE state = 'pending'
        ORDER BY created_at_utc ASC;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        var ops: [OutboxOp] = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                guard let opIdStr = columnText(stmt, index: 0),
                      let opId = UUID(uuidString: opIdStr),
                      let entityType = columnText(stmt, index: 1),
                      let entityIdStr = columnText(stmt, index: 2),
                      let entityId = UUID(uuidString: entityIdStr),
                      let opKindRaw = columnText(stmt, index: 4),
                      let opKind = OutboxOpKind(rawValue: opKindRaw),
                      let payloadJson = columnText(stmt, index: 5),
                      let stateRaw = columnText(stmt, index: 6),
                      let state = OutboxOpState(rawValue: stateRaw) else {
                    throw StorageError.queryFailed("Malformed outbox_ops row")
                }
                let baseRev = Int(sqlite3_column_int(stmt, 3))
                let attemptCount = Int(sqlite3_column_int(stmt, 7))
                let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 8))
                let updatedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 9))
                ops.append(OutboxOp(
                    opId: opId,
                    entityType: entityType,
                    entityId: entityId,
                    baseRev: baseRev,
                    opKind: opKind,
                    payloadJson: payloadJson,
                    state: state,
                    attemptCount: attemptCount,
                    createdAtUtc: createdAt,
                    updatedAtUtc: updatedAt
                ))
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return ops
    }

    public func clearOutboxOps() async throws {
        try withTransaction {
            try executeRaw("DELETE FROM outbox_ops;")
        }
    }

    // MARK: - Atomic Backup / Import Batch Operations

    public func fetchExistingLegacySourceIds(babyId: UUID) async throws -> Set<String> {
        let db = try requireDb()
        let sql = """
        SELECT legacy_source_id
        FROM events
        WHERE baby_id = ? AND legacy_source_id IS NOT NULL;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(babyId.uuidString, at: 1, stmt: stmt)

        var ids: Set<String> = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                if let val = columnText(stmt, index: 0) {
                    ids.insert(val)
                }
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return ids
    }

    public func importBatchAtomically(
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry],
        babyProfilePatch: BabyProfile?
    ) async throws -> ImportedBatchResult {
        let result = try withTransaction {
            if let patch = babyProfilePatch {
                try upsertBabyRowSync(patch)
            }

            var insertedEvents = 0
            var duplicateEvents = 0

            for event in events {
                if try fetchEventSync(id: event.id, includeDeleted: true) != nil {
                    duplicateEvents += 1
                    continue
                }
                if let legacyId = event.legacySourceId,
                   try eventExistsByLegacySourceIdSync(legacyId, babyId: event.babyId) {
                    duplicateEvents += 1
                    continue
                }
                try insertEventRow(event)
                insertedEvents += 1
            }

            var insertedCareItems = 0
            for item in careItems {
                if try fetchCareItemSync(id: item.id) == nil {
                    try insertCareItemSync(item)
                    insertedCareItems += 1
                }
            }

            var insertedCareEntries = 0
            var duplicateCareEntries = 0
            for entry in careEntries {
                if try fetchCareEntrySync(id: entry.id, includeDeleted: true) != nil
                    || (try careEntryExistsByIdempotencyKeySync(entry.idempotencyKey)) {
                    duplicateCareEntries += 1
                    continue
                }
                try insertCareEntrySync(entry)
                insertedCareEntries += 1
            }

            return ImportedBatchResult(
                insertedEvents: insertedEvents,
                duplicateEvents: duplicateEvents,
                insertedCareItems: insertedCareItems,
                insertedCareEntries: insertedCareEntries,
                duplicateCareEntries: duplicateCareEntries
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return result
    }

    public func replaceAllDataAtomically(
        babies: [BabyProfile],
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry],
        preferences: UserPreferences
    ) async throws {
        try withTransaction {
            try executeRaw("DELETE FROM outbox_ops;")
            try executeRaw("DELETE FROM sync_metadata;")
            try executeRaw("DELETE FROM care_entries;")
            try executeRaw("DELETE FROM care_items;")
            try executeRaw("DELETE FROM active_feed_draft;")
            try executeRaw("DELETE FROM active_sleep_draft;")
            try executeRaw("DELETE FROM events;")
            try executeRaw("DELETE FROM babies;")
            try executeRaw("DELETE FROM preferences;")

            if babies.isEmpty {
                let now = Date()
                try upsertBabyRowSync(BabyProfile(id: BabyProfile.defaultBabyId, createdAtUtc: now, updatedAtUtc: now))
            } else {
                for baby in babies {
                    try upsertBabyRowSync(baby)
                }
            }

            for event in events {
                try insertEventRow(event)
            }
            for item in careItems {
                try insertCareItemSync(item)
            }
            for entry in careEntries {
                try insertCareEntrySync(entry)
            }
            try savePreferencesSync(preferences)
        }
        try reapplySidecarSecurityIfFileBacked()
    }

    public func mergeBackupDataAtomically(
        babies: [BabyProfile],
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry]
    ) async throws -> BackupMergeStats {
        let stats = try withTransaction {
            var insertedBabies = 0
            var updatedBabies = 0
            var insertedEvents = 0
            var updatedEvents = 0
            var insertedCareItems = 0
            var updatedCareItems = 0
            var insertedCareEntries = 0
            var updatedCareEntries = 0

            for baby in babies {
                if let existing = try fetchBabySync(id: baby.id) {
                    if baby.updatedAtUtc > existing.updatedAtUtc {
                        try upsertBabyRowSync(baby)
                        updatedBabies += 1
                    }
                } else {
                    try upsertBabyRowSync(baby)
                    insertedBabies += 1
                }
            }

            for event in events {
                if let existing = try fetchEventSync(id: event.id, includeDeleted: true) {
                    let shouldOverwrite = event.revision > existing.revision
                        || (event.revision == existing.revision && event.updatedAtUtc > existing.updatedAtUtc)
                    if shouldOverwrite {
                        try upsertEventRowSync(event)
                        updatedEvents += 1
                    }
                } else {
                    try insertEventRow(event)
                    insertedEvents += 1
                }
            }

            for item in careItems {
                if let existing = try fetchCareItemSync(id: item.id) {
                    let shouldOverwrite = item.revision > existing.revision
                        || (item.revision == existing.revision && item.updatedAtUtc > existing.updatedAtUtc)
                    if shouldOverwrite {
                        try updateCareItemRowSync(item)
                        updatedCareItems += 1
                    }
                } else {
                    try insertCareItemSync(item)
                    insertedCareItems += 1
                }
            }

            for entry in careEntries {
                if let existing = try fetchCareEntrySync(id: entry.id, includeDeleted: true) {
                    let shouldOverwrite = entry.revision > existing.revision
                        || (entry.revision == existing.revision && entry.updatedAtUtc > existing.updatedAtUtc)
                    if shouldOverwrite {
                        try upsertCareEntryRowSync(entry)
                        updatedCareEntries += 1
                    }
                } else if try careEntryExistsByIdempotencyKeySync(entry.idempotencyKey) {
                    continue
                } else {
                    try insertCareEntrySync(entry)
                    insertedCareEntries += 1
                }
            }

            return BackupMergeStats(
                insertedBabies: insertedBabies,
                updatedBabies: updatedBabies,
                insertedEvents: insertedEvents,
                updatedEvents: updatedEvents,
                insertedCareItems: insertedCareItems,
                updatedCareItems: updatedCareItems,
                insertedCareEntries: insertedCareEntries,
                updatedCareEntries: updatedCareEntries
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        return stats
    }

    public func eraseAllData() async throws {
        try withTransaction {
            try executeRaw("DELETE FROM outbox_ops;")
            try executeRaw("DELETE FROM sync_metadata;")
            try executeRaw("DELETE FROM care_entries;")
            try executeRaw("DELETE FROM care_items;")
            try executeRaw("DELETE FROM active_feed_draft;")
            try executeRaw("DELETE FROM active_sleep_draft;")
            try executeRaw("DELETE FROM events;")
            try executeRaw("DELETE FROM babies;")
            try executeRaw("DELETE FROM preferences;")

            let now = Date()
            try upsertBabyRowSync(BabyProfile(
                id: BabyProfile.defaultBabyId,
                nickname: nil,
                birthDateIso: nil,
                manualStage: nil,
                feedingMode: .combo,
                volumeUnit: .ml,
                createdAtUtc: now,
                updatedAtUtc: now,
                archivedAtUtc: nil
            ))
        }
        try executeRaw("PRAGMA wal_checkpoint(TRUNCATE);")
        try executeRaw("VACUUM;")
        try reapplySidecarSecurityIfFileBacked()
    }

    // MARK: - Internal SQLite Helpers

    private static let eventSelectColumns = """
    id, baby_id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
    ended_at_utc, feed_method, breast_side, left_duration_sec, right_duration_sec,
    bottle_content, volume_ml, diaper_type, stool_note, sleep_tags_json,
    tummy_duration_min, note, created_at_utc, updated_at_utc, deleted_at_utc,
    revision, origin_device_id, legacy_source_id
    """

    private static let careItemColumns = """
    id, baby_id, name, category, action_verb, pediatrician_note,
    is_pinned, is_archived, template_key, created_at_utc, updated_at_utc, revision
    """

    private static let careEntryColumns = """
    id, baby_id, item_id, item_name_snapshot, category_snapshot, action_verb,
    recorded_at_utc, entered_tz, entered_offset_sec, logged_by_name, note,
    idempotency_key, created_at_utc, updated_at_utc, deleted_at_utc, revision,
    origin_device_id, legacy_source_id
    """

    private func requireDb() throws -> OpaquePointer {
        guard let db else {
            throw StorageError.openFailed("Database handle is closed")
        }
        return db
    }

    private func reapplySidecarSecurityIfFileBacked() throws {
        guard let databaseURL else { return }
        try Self.applySecurityAttributes(
            to: databaseURL,
            applyFileProtection: applyFileProtection,
            excludeFromBackup: excludeFromBackup
        )
    }

    private func loadPreferencesSync() throws -> UserPreferences {
        let db = try requireDb()
        let sql = "SELECT payload_json FROM preferences WHERE singleton_id = 1 LIMIT 1;"
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            guard let jsonText = columnText(stmt, index: 0),
                  let data = jsonText.data(using: .utf8) else {
                throw StorageError.queryFailed("Malformed preferences payload")
            }
            do {
                return try JSONDecoder().decode(UserPreferences.self, from: data)
            } catch {
                throw StorageError.queryFailed("Failed to decode preferences: \(error.localizedDescription)")
            }
        } else if rc == SQLITE_DONE {
            return UserPreferences()
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func savePreferencesSync(_ preferences: UserPreferences) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(preferences)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Failed to encode preferences UTF-8")
        }

        let sql = """
        INSERT INTO preferences (singleton_id, payload_json, updated_at_utc)
        VALUES (1, ?, ?)
        ON CONFLICT(singleton_id) DO UPDATE SET
            payload_json = excluded.payload_json,
            updated_at_utc = excluded.updated_at_utc;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(jsonString, at: 1, stmt: stmt)
        try bindDouble(Date().timeIntervalSince1970, at: 2, stmt: stmt)
        try stepDone(stmt)
    }

    private func fetchBabiesSync() throws -> [BabyProfile] {
        let db = try requireDb()
        let sql = """
        SELECT id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
               created_at_utc, updated_at_utc, archived_at_utc
        FROM babies
        WHERE archived_at_utc IS NULL
        ORDER BY created_at_utc ASC, id ASC;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        var babies: [BabyProfile] = []
        while true {
            let rc = sqlite3_step(stmt)
            if rc == SQLITE_ROW {
                babies.append(try decodeBabyRow(stmt))
            } else if rc == SQLITE_DONE {
                break
            } else {
                throw StorageError.queryFailed(lastError(on: db))
            }
        }
        return babies
    }

    private func fetchBabySync(id: UUID) throws -> BabyProfile? {
        let db = try requireDb()
        let sql = """
        SELECT id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
               created_at_utc, updated_at_utc, archived_at_utc
        FROM babies
        WHERE id = ?
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(id.uuidString, at: 1, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeBabyRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func decodeBabyRow(_ stmt: OpaquePointer) throws -> BabyProfile {
        guard let idStr = columnText(stmt, index: 0),
              let id = UUID(uuidString: idStr),
              let modeStr = columnText(stmt, index: 4),
              let mode = FeedingMode(rawValue: modeStr),
              let unitStr = columnText(stmt, index: 5),
              let unit = VolumeUnit(rawValue: unitStr) else {
            throw StorageError.queryFailed("Malformed baby profile row")
        }
        let nickname = columnText(stmt, index: 1)
        let birthDateIso = columnText(stmt, index: 2)
        let manualStage = columnText(stmt, index: 3).flatMap(DevelopmentalStage.init(rawValue:))
        let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 6))
        let updatedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 7))
        let archivedAt = columnOptionalDouble(stmt, index: 8).map { Date(timeIntervalSince1970: $0) }

        return BabyProfile(
            id: id,
            nickname: nickname,
            birthDateIso: birthDateIso,
            manualStage: manualStage,
            feedingMode: mode,
            volumeUnit: unit,
            createdAtUtc: createdAt,
            updatedAtUtc: updatedAt,
            archivedAtUtc: archivedAt
        )
    }

    private func upsertBabyRowSync(_ baby: BabyProfile) throws {
        let sql = """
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
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(baby.id.uuidString, at: 1, stmt: stmt)
        try bindOptionalText(baby.nickname, at: 2, stmt: stmt)
        try bindOptionalText(baby.birthDateIso, at: 3, stmt: stmt)
        try bindOptionalText(baby.manualStage?.rawValue, at: 4, stmt: stmt)
        try bindText(baby.feedingMode.rawValue, at: 5, stmt: stmt)
        try bindText(baby.volumeUnit.rawValue, at: 6, stmt: stmt)
        try bindDouble(baby.createdAtUtc.timeIntervalSince1970, at: 7, stmt: stmt)
        try bindDouble(baby.updatedAtUtc.timeIntervalSince1970, at: 8, stmt: stmt)
        try bindOptionalDouble(baby.archivedAtUtc?.timeIntervalSince1970, at: 9, stmt: stmt)
        try stepDone(stmt)
    }

    private func fetchEventSync(
        id: UUID,
        includeDeleted: Bool
    ) throws -> BabyEvent? {
        let db = try requireDb()
        let filter = includeDeleted ? "" : "AND deleted_at_utc IS NULL"
        let sql = """
        SELECT \(Self.eventSelectColumns)
        FROM events
        WHERE id = ? \(filter)
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(id.uuidString, at: 1, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeEventRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func eventExistsByLegacySourceIdSync(_ legacySourceId: String, babyId: UUID) throws -> Bool {
        let db = try requireDb()
        let sql = "SELECT 1 FROM events WHERE baby_id = ? AND legacy_source_id = ? LIMIT 1;"
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(babyId.uuidString, at: 1, stmt: stmt)
        try bindText(legacySourceId, at: 2, stmt: stmt)
        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW { return true }
        if rc == SQLITE_DONE { return false }
        throw StorageError.queryFailed(lastError(on: db))
    }

    private func fetchActiveSleepDraftSync() throws -> ActiveSleepDraft? {
        let db = try requireDb()
        let sql = """
        SELECT id, baby_id, started_at_utc, entered_tz, entered_offset_sec, tags_json, created_at_utc
        FROM active_sleep_draft
        WHERE singleton_id = 1
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            guard let idStr = columnText(stmt, index: 0),
                  let id = UUID(uuidString: idStr),
                  let babyIdStr = columnText(stmt, index: 1),
                  let babyId = UUID(uuidString: babyIdStr),
                  let tz = columnText(stmt, index: 3) else {
                throw StorageError.queryFailed("Malformed active_sleep_draft row")
            }
            let startedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 2))
            let offsetSec = Int(sqlite3_column_int(stmt, 4))
            let tagsJson = columnText(stmt, index: 5) ?? "[]"
            let tags = Self.decodeTagsJson(tagsJson)
            let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 6))
            return ActiveSleepDraft(
                id: id,
                babyId: babyId,
                startedAtUtc: startedAt,
                enteredTimeZoneId: tz,
                enteredUtcOffsetSeconds: offsetSec,
                tags: tags,
                createdAtUtc: createdAt
            )
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func insertActiveSleepDraftSync(_ draft: ActiveSleepDraft) throws {
        let tagsJson = try Self.encodeTagsJson(draft.tags)
        let sql = """
        INSERT INTO active_sleep_draft (
            singleton_id, id, baby_id, started_at_utc, entered_tz, entered_offset_sec, tags_json, created_at_utc
        ) VALUES (1, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(draft.id.uuidString, at: 1, stmt: stmt)
        try bindText(draft.babyId.uuidString, at: 2, stmt: stmt)
        try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 3, stmt: stmt)
        try bindText(draft.enteredTimeZoneId, at: 4, stmt: stmt)
        try bindInt(draft.enteredUtcOffsetSeconds, at: 5, stmt: stmt)
        try bindText(tagsJson, at: 6, stmt: stmt)
        try bindDouble(draft.createdAtUtc.timeIntervalSince1970, at: 7, stmt: stmt)
        try stepDone(stmt)
    }

    private func fetchActiveFeedDraftSync() throws -> ActiveFeedDraft? {
        let db = try requireDb()
        let sql = """
        SELECT id, baby_id, started_at_utc, entered_tz, entered_offset_sec,
               active_side, is_paused, last_resumed_at_utc, left_accumulated_sec,
               right_accumulated_sec, created_at_utc
        FROM active_feed_draft
        WHERE singleton_id = 1
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            guard let idStr = columnText(stmt, index: 0),
                  let id = UUID(uuidString: idStr),
                  let babyIdStr = columnText(stmt, index: 1),
                  let babyId = UUID(uuidString: babyIdStr),
                  let tz = columnText(stmt, index: 3),
                  let sideRaw = columnText(stmt, index: 5),
                  let side = BreastSide(rawValue: sideRaw) else {
                throw StorageError.queryFailed("Malformed active_feed_draft row")
            }
            let startedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 2))
            let offsetSec = Int(sqlite3_column_int(stmt, 4))
            let isPaused = sqlite3_column_int(stmt, 6) != 0
            let lastResumed = columnOptionalDouble(stmt, index: 7).map { Date(timeIntervalSince1970: $0) }
            let leftSec = Int(sqlite3_column_int(stmt, 8))
            let rightSec = Int(sqlite3_column_int(stmt, 9))
            let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 10))
            return ActiveFeedDraft(
                id: id,
                babyId: babyId,
                startedAtUtc: startedAt,
                enteredTimeZoneId: tz,
                enteredUtcOffsetSeconds: offsetSec,
                activeSide: side,
                isPaused: isPaused,
                lastResumedAtUtc: lastResumed,
                leftAccumulatedSeconds: leftSec,
                rightAccumulatedSeconds: rightSec,
                createdAtUtc: createdAt
            )
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func insertActiveFeedDraftSync(_ draft: ActiveFeedDraft) throws {
        let normalizedSide: BreastSide = (draft.activeSide == .right) ? .right : .left
        let sql = """
        INSERT INTO active_feed_draft (
            singleton_id, id, baby_id, started_at_utc, entered_tz, entered_offset_sec,
            active_side, is_paused, last_resumed_at_utc, left_accumulated_sec,
            right_accumulated_sec, created_at_utc
        ) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(draft.id.uuidString, at: 1, stmt: stmt)
        try bindText(draft.babyId.uuidString, at: 2, stmt: stmt)
        try bindDouble(draft.startedAtUtc.timeIntervalSince1970, at: 3, stmt: stmt)
        try bindText(draft.enteredTimeZoneId, at: 4, stmt: stmt)
        try bindInt(draft.enteredUtcOffsetSeconds, at: 5, stmt: stmt)
        try bindText(normalizedSide.rawValue, at: 6, stmt: stmt)
        try bindInt(draft.isPaused ? 1 : 0, at: 7, stmt: stmt)
        try bindOptionalDouble(draft.lastResumedAtUtc?.timeIntervalSince1970, at: 8, stmt: stmt)
        try bindInt(max(0, draft.leftAccumulatedSeconds), at: 9, stmt: stmt)
        try bindInt(max(0, draft.rightAccumulatedSeconds), at: 10, stmt: stmt)
        try bindDouble(draft.createdAtUtc.timeIntervalSince1970, at: 11, stmt: stmt)
        try stepDone(stmt)
    }

    private func insertEventRow(_ event: BabyEvent) throws {
        let sql = """
        INSERT INTO events (
            id, baby_id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
            ended_at_utc, feed_method, breast_side, left_duration_sec, right_duration_sec,
            bottle_content, volume_ml, diaper_type, stool_note, sleep_tags_json,
            tummy_duration_min, note, created_at_utc, updated_at_utc, deleted_at_utc,
            revision, origin_device_id, legacy_source_id
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let encoded = try encodePayload(event.payload)
        try bindText(event.id.uuidString, at: 1, stmt: stmt)
        try bindText(event.babyId.uuidString, at: 2, stmt: stmt)
        try bindText(event.kind.rawValue, at: 3, stmt: stmt)
        try bindDouble(event.occurredAtUtc.timeIntervalSince1970, at: 4, stmt: stmt)
        try bindText(event.enteredTimeZoneId, at: 5, stmt: stmt)
        try bindInt(event.enteredUtcOffsetSeconds, at: 6, stmt: stmt)
        try bindOptionalDouble(encoded.endedAtUtc?.timeIntervalSince1970, at: 7, stmt: stmt)
        try bindOptionalText(encoded.feedMethod?.rawValue, at: 8, stmt: stmt)
        try bindOptionalText(encoded.breastSide?.rawValue, at: 9, stmt: stmt)
        try bindOptionalInt(encoded.leftDurationSec, at: 10, stmt: stmt)
        try bindOptionalInt(encoded.rightDurationSec, at: 11, stmt: stmt)
        try bindOptionalText(encoded.bottleContent?.rawValue, at: 12, stmt: stmt)
        try bindOptionalInt(encoded.volumeMl, at: 13, stmt: stmt)
        try bindOptionalText(encoded.diaperType?.rawValue, at: 14, stmt: stmt)
        try bindOptionalText(encoded.stoolNote?.rawValue, at: 15, stmt: stmt)
        try bindText(encoded.sleepTagsJson, at: 16, stmt: stmt)
        try bindOptionalInt(encoded.tummyDurationMin, at: 17, stmt: stmt)
        try bindOptionalText(encoded.note, at: 18, stmt: stmt)
        try bindDouble(event.createdAtUtc.timeIntervalSince1970, at: 19, stmt: stmt)
        try bindDouble(event.updatedAtUtc.timeIntervalSince1970, at: 20, stmt: stmt)
        try bindOptionalDouble(event.deletedAtUtc?.timeIntervalSince1970, at: 21, stmt: stmt)
        try bindInt(event.revision, at: 22, stmt: stmt)
        try bindOptionalText(event.originDeviceId, at: 23, stmt: stmt)
        try bindOptionalText(event.legacySourceId, at: 24, stmt: stmt)

        try stepDone(stmt)
    }

    private func updateEventRow(_ updated: BabyEvent) throws {
        let sql = """
        UPDATE events
        SET baby_id = ?,
            kind = ?,
            occurred_at_utc = ?,
            entered_tz = ?,
            entered_offset_sec = ?,
            ended_at_utc = ?,
            feed_method = ?,
            breast_side = ?,
            left_duration_sec = ?,
            right_duration_sec = ?,
            bottle_content = ?,
            volume_ml = ?,
            diaper_type = ?,
            stool_note = ?,
            sleep_tags_json = ?,
            tummy_duration_min = ?,
            note = ?,
            updated_at_utc = ?,
            deleted_at_utc = NULL,
            revision = ?,
            origin_device_id = ?,
            legacy_source_id = ?
        WHERE id = ? AND deleted_at_utc IS NULL;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let encoded = try encodePayload(updated.payload)
        try bindText(updated.babyId.uuidString, at: 1, stmt: stmt)
        try bindText(updated.kind.rawValue, at: 2, stmt: stmt)
        try bindDouble(updated.occurredAtUtc.timeIntervalSince1970, at: 3, stmt: stmt)
        try bindText(updated.enteredTimeZoneId, at: 4, stmt: stmt)
        try bindInt(updated.enteredUtcOffsetSeconds, at: 5, stmt: stmt)
        try bindOptionalDouble(encoded.endedAtUtc?.timeIntervalSince1970, at: 6, stmt: stmt)
        try bindOptionalText(encoded.feedMethod?.rawValue, at: 7, stmt: stmt)
        try bindOptionalText(encoded.breastSide?.rawValue, at: 8, stmt: stmt)
        try bindOptionalInt(encoded.leftDurationSec, at: 9, stmt: stmt)
        try bindOptionalInt(encoded.rightDurationSec, at: 10, stmt: stmt)
        try bindOptionalText(encoded.bottleContent?.rawValue, at: 11, stmt: stmt)
        try bindOptionalInt(encoded.volumeMl, at: 12, stmt: stmt)
        try bindOptionalText(encoded.diaperType?.rawValue, at: 13, stmt: stmt)
        try bindOptionalText(encoded.stoolNote?.rawValue, at: 14, stmt: stmt)
        try bindText(encoded.sleepTagsJson, at: 15, stmt: stmt)
        try bindOptionalInt(encoded.tummyDurationMin, at: 16, stmt: stmt)
        try bindOptionalText(encoded.note, at: 17, stmt: stmt)
        try bindDouble(updated.updatedAtUtc.timeIntervalSince1970, at: 18, stmt: stmt)
        try bindInt(updated.revision, at: 19, stmt: stmt)
        try bindOptionalText(updated.originDeviceId, at: 20, stmt: stmt)
        try bindOptionalText(updated.legacySourceId, at: 21, stmt: stmt)
        try bindText(updated.id.uuidString, at: 22, stmt: stmt)

        try stepDone(stmt)
        guard try changesCount() == 1 else {
            throw StorageError.eventNotFound(updated.id)
        }
    }

    private func upsertEventRowSync(_ event: BabyEvent) throws {
        let sql = """
        UPDATE events
        SET baby_id = ?,
            kind = ?,
            occurred_at_utc = ?,
            entered_tz = ?,
            entered_offset_sec = ?,
            ended_at_utc = ?,
            feed_method = ?,
            breast_side = ?,
            left_duration_sec = ?,
            right_duration_sec = ?,
            bottle_content = ?,
            volume_ml = ?,
            diaper_type = ?,
            stool_note = ?,
            sleep_tags_json = ?,
            tummy_duration_min = ?,
            note = ?,
            updated_at_utc = ?,
            deleted_at_utc = ?,
            revision = ?,
            origin_device_id = ?,
            legacy_source_id = ?
        WHERE id = ?;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        let encoded = try encodePayload(event.payload)
        try bindText(event.babyId.uuidString, at: 1, stmt: stmt)
        try bindText(event.kind.rawValue, at: 2, stmt: stmt)
        try bindDouble(event.occurredAtUtc.timeIntervalSince1970, at: 3, stmt: stmt)
        try bindText(event.enteredTimeZoneId, at: 4, stmt: stmt)
        try bindInt(event.enteredUtcOffsetSeconds, at: 5, stmt: stmt)
        try bindOptionalDouble(encoded.endedAtUtc?.timeIntervalSince1970, at: 6, stmt: stmt)
        try bindOptionalText(encoded.feedMethod?.rawValue, at: 7, stmt: stmt)
        try bindOptionalText(encoded.breastSide?.rawValue, at: 8, stmt: stmt)
        try bindOptionalInt(encoded.leftDurationSec, at: 9, stmt: stmt)
        try bindOptionalInt(encoded.rightDurationSec, at: 10, stmt: stmt)
        try bindOptionalText(encoded.bottleContent?.rawValue, at: 11, stmt: stmt)
        try bindOptionalInt(encoded.volumeMl, at: 12, stmt: stmt)
        try bindOptionalText(encoded.diaperType?.rawValue, at: 13, stmt: stmt)
        try bindOptionalText(encoded.stoolNote?.rawValue, at: 14, stmt: stmt)
        try bindText(encoded.sleepTagsJson, at: 15, stmt: stmt)
        try bindOptionalInt(encoded.tummyDurationMin, at: 16, stmt: stmt)
        try bindOptionalText(encoded.note, at: 17, stmt: stmt)
        try bindDouble(event.updatedAtUtc.timeIntervalSince1970, at: 18, stmt: stmt)
        try bindOptionalDouble(event.deletedAtUtc?.timeIntervalSince1970, at: 19, stmt: stmt)
        try bindInt(event.revision, at: 20, stmt: stmt)
        try bindOptionalText(event.originDeviceId, at: 21, stmt: stmt)
        try bindOptionalText(event.legacySourceId, at: 22, stmt: stmt)
        try bindText(event.id.uuidString, at: 23, stmt: stmt)
        try stepDone(stmt)
    }

    private struct EncodedColumns {
        var endedAtUtc: Date?
        var feedMethod: FeedMethod?
        var breastSide: BreastSide?
        var leftDurationSec: Int?
        var rightDurationSec: Int?
        var bottleContent: BottleContent?
        var volumeMl: Int?
        var diaperType: DiaperType?
        var stoolNote: StoolNote?
        var sleepTagsJson: String
        var tummyDurationMin: Int?
        var note: String?
    }

    private func encodePayload(_ payload: EventPayload) throws -> EncodedColumns {
        switch payload {
        case .feed(let d):
            return EncodedColumns(
                endedAtUtc: d.endedAtUtc,
                feedMethod: d.method,
                breastSide: d.breastSide,
                leftDurationSec: d.leftDurationSeconds,
                rightDurationSec: d.rightDurationSeconds,
                bottleContent: d.bottleContent,
                volumeMl: d.volumeMl,
                diaperType: nil,
                stoolNote: nil,
                sleepTagsJson: "[]",
                tummyDurationMin: nil,
                note: d.note
            )
        case .diaper(let d):
            return EncodedColumns(
                endedAtUtc: nil,
                feedMethod: nil,
                breastSide: nil,
                leftDurationSec: nil,
                rightDurationSec: nil,
                bottleContent: nil,
                volumeMl: nil,
                diaperType: d.diaperType,
                stoolNote: d.stoolNote,
                sleepTagsJson: "[]",
                tummyDurationMin: nil,
                note: d.note
            )
        case .sleep(let d):
            return EncodedColumns(
                endedAtUtc: d.endedAtUtc,
                feedMethod: nil,
                breastSide: nil,
                leftDurationSec: nil,
                rightDurationSec: nil,
                bottleContent: nil,
                volumeMl: nil,
                diaperType: nil,
                stoolNote: nil,
                sleepTagsJson: try Self.encodeTagsJson(d.tags),
                tummyDurationMin: nil,
                note: d.note
            )
        case .tummyTime(let d):
            return EncodedColumns(
                endedAtUtc: nil,
                feedMethod: nil,
                breastSide: nil,
                leftDurationSec: nil,
                rightDurationSec: nil,
                bottleContent: nil,
                volumeMl: nil,
                diaperType: nil,
                stoolNote: nil,
                sleepTagsJson: "[]",
                tummyDurationMin: d.durationMinutes,
                note: d.note
            )
        }
    }

    private func decodeEventRow(_ stmt: OpaquePointer) throws -> BabyEvent {
        guard let idStr = columnText(stmt, index: 0),
              let id = UUID(uuidString: idStr),
              let babyIdStr = columnText(stmt, index: 1),
              let babyId = UUID(uuidString: babyIdStr),
              let kindStr = columnText(stmt, index: 2),
              let kind = EventKind(rawValue: kindStr),
              let tz = columnText(stmt, index: 4) else {
            throw StorageError.queryFailed("Malformed event metadata column")
        }

        let occurredAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 3))
        let offsetSec = Int(sqlite3_column_int(stmt, 5))
        let endedAt = columnOptionalDouble(stmt, index: 6).map { Date(timeIntervalSince1970: $0) }
        let feedMethod = columnText(stmt, index: 7).flatMap(FeedMethod.init(rawValue:))
        let breastSide = columnText(stmt, index: 8).flatMap(BreastSide.init(rawValue:))
        let leftSec = columnOptionalInt(stmt, index: 9)
        let rightSec = columnOptionalInt(stmt, index: 10)
        let bottleContent = columnText(stmt, index: 11).flatMap(BottleContent.init(rawValue:))
        let volumeMl = columnOptionalInt(stmt, index: 12)
        let diaperType = columnText(stmt, index: 13).flatMap(DiaperType.init(rawValue:))
        let stoolNote = columnText(stmt, index: 14).flatMap(StoolNote.init(rawValue:))
        let sleepTagsJson = columnText(stmt, index: 15) ?? "[]"
        let tummyDurationMin = columnOptionalInt(stmt, index: 16)
        let note = columnText(stmt, index: 17)
        let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 18))
        let updatedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 19))
        let deletedAt = columnOptionalDouble(stmt, index: 20).map { Date(timeIntervalSince1970: $0) }
        let revision = Int(sqlite3_column_int(stmt, 21))
        let originDeviceId = columnText(stmt, index: 22)
        let legacySourceId = columnText(stmt, index: 23)

        let payload: EventPayload
        switch kind {
        case .feed:
            payload = .feed(FeedDetails(
                method: feedMethod,
                breastSide: breastSide,
                leftDurationSeconds: leftSec,
                rightDurationSeconds: rightSec,
                endedAtUtc: endedAt,
                bottleContent: bottleContent,
                volumeMl: volumeMl,
                note: note
            ))
        case .diaper:
            payload = .diaper(DiaperDetails(
                diaperType: diaperType,
                stoolNote: stoolNote,
                note: note
            ))
        case .sleep:
            guard let endedAt else {
                throw StorageError.queryFailed("Sleep event missing ended_at_utc")
            }
            payload = .sleep(SleepDetails(
                endedAtUtc: endedAt,
                tags: Self.decodeTagsJson(sleepTagsJson),
                note: note
            ))
        case .tummyTime:
            guard let mins = tummyDurationMin else {
                throw StorageError.queryFailed("Tummy time event missing tummy_duration_min")
            }
            payload = .tummyTime(TummyTimeDetails(durationMinutes: mins, note: note))
        }

        return BabyEvent(
            id: id,
            babyId: babyId,
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz,
            enteredUtcOffsetSeconds: offsetSec,
            payload: payload,
            createdAtUtc: createdAt,
            updatedAtUtc: updatedAt,
            deletedAtUtc: deletedAt,
            revision: revision,
            originDeviceId: originDeviceId,
            legacySourceId: legacySourceId
        )
    }

    // MARK: - Care SQLite Helpers

    private func fetchCareItemSync(id: UUID) throws -> CareItem? {
        let db = try requireDb()
        let sql = """
        SELECT \(Self.careItemColumns)
        FROM care_items
        WHERE id = ?
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(id.uuidString, at: 1, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeCareItemRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func insertCareItemSync(_ item: CareItem) throws {
        let sql = """
        INSERT INTO care_items (
            id, baby_id, name, category, action_verb, pediatrician_note,
            is_pinned, is_archived, template_key, created_at_utc, updated_at_utc, revision
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(item.id.uuidString, at: 1, stmt: stmt)
        try bindText(item.babyId.uuidString, at: 2, stmt: stmt)
        try bindText(item.name, at: 3, stmt: stmt)
        try bindOptionalText(item.category?.rawValue, at: 4, stmt: stmt)
        try bindText(item.actionVerb.rawValue, at: 5, stmt: stmt)
        try bindOptionalText(item.pediatricianNote, at: 6, stmt: stmt)
        try bindInt(item.isPinned ? 1 : 0, at: 7, stmt: stmt)
        try bindInt(item.isArchived ? 1 : 0, at: 8, stmt: stmt)
        try bindOptionalText(item.templateKey?.rawValue, at: 9, stmt: stmt)
        try bindDouble(item.createdAtUtc.timeIntervalSince1970, at: 10, stmt: stmt)
        try bindDouble(item.updatedAtUtc.timeIntervalSince1970, at: 11, stmt: stmt)
        try bindInt(item.revision, at: 12, stmt: stmt)
        try stepDone(stmt)
    }

    private func updateCareItemRowSync(_ item: CareItem) throws {
        let sql = """
        UPDATE care_items
        SET name = ?,
            category = ?,
            action_verb = ?,
            pediatrician_note = ?,
            is_pinned = ?,
            is_archived = ?,
            template_key = ?,
            updated_at_utc = ?,
            revision = ?
        WHERE id = ?;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(item.name, at: 1, stmt: stmt)
        try bindOptionalText(item.category?.rawValue, at: 2, stmt: stmt)
        try bindText(item.actionVerb.rawValue, at: 3, stmt: stmt)
        try bindOptionalText(item.pediatricianNote, at: 4, stmt: stmt)
        try bindInt(item.isPinned ? 1 : 0, at: 5, stmt: stmt)
        try bindInt(item.isArchived ? 1 : 0, at: 6, stmt: stmt)
        try bindOptionalText(item.templateKey?.rawValue, at: 7, stmt: stmt)
        try bindDouble(item.updatedAtUtc.timeIntervalSince1970, at: 8, stmt: stmt)
        try bindInt(item.revision, at: 9, stmt: stmt)
        try bindText(item.id.uuidString, at: 10, stmt: stmt)
        try stepDone(stmt)
    }

    private func decodeCareItemRow(_ stmt: OpaquePointer) throws -> CareItem {
        guard let idStr = columnText(stmt, index: 0),
              let id = UUID(uuidString: idStr),
              let babyIdStr = columnText(stmt, index: 1),
              let babyId = UUID(uuidString: babyIdStr),
              let name = columnText(stmt, index: 2),
              let verbStr = columnText(stmt, index: 4),
              let verb = CareActionVerb(rawValue: verbStr) else {
            throw StorageError.queryFailed("Malformed care_items row")
        }
        let category = columnText(stmt, index: 3).flatMap(CareCategory.init(rawValue:))
        let pedNote = columnText(stmt, index: 5)
        let isPinned = sqlite3_column_int(stmt, 6) != 0
        let isArchived = sqlite3_column_int(stmt, 7) != 0
        let templateKey = columnText(stmt, index: 8).flatMap(CareTemplateKey.init(rawValue:))
        let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 9))
        let updatedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 10))
        let revision = Int(sqlite3_column_int(stmt, 11))

        return CareItem(
            id: id,
            babyId: babyId,
            name: name,
            category: category,
            actionVerb: verb,
            pediatricianNote: pedNote,
            isPinned: isPinned,
            isArchived: isArchived,
            templateKey: templateKey,
            createdAtUtc: createdAt,
            updatedAtUtc: updatedAt,
            revision: revision
        )
    }

    private func fetchCareEntrySync(id: UUID, includeDeleted: Bool) throws -> CareEntry? {
        let db = try requireDb()
        let filter = includeDeleted ? "" : "AND deleted_at_utc IS NULL"
        let sql = """
        SELECT \(Self.careEntryColumns)
        FROM care_entries
        WHERE id = ? \(filter)
        LIMIT 1;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(id.uuidString, at: 1, stmt: stmt)

        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            return try decodeCareEntryRow(stmt)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func careEntryExistsByIdempotencyKeySync(_ key: String) throws -> Bool {
        let db = try requireDb()
        let sql = "SELECT 1 FROM care_entries WHERE idempotency_key = ? LIMIT 1;"
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(key, at: 1, stmt: stmt)
        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW { return true }
        if rc == SQLITE_DONE { return false }
        throw StorageError.queryFailed(lastError(on: db))
    }

    private func insertCareEntrySync(_ entry: CareEntry) throws {
        let sql = """
        INSERT INTO care_entries (
            id, baby_id, item_id, item_name_snapshot, category_snapshot, action_verb,
            recorded_at_utc, entered_tz, entered_offset_sec, logged_by_name, note,
            idempotency_key, created_at_utc, updated_at_utc, deleted_at_utc, revision,
            origin_device_id, legacy_source_id
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(entry.id.uuidString, at: 1, stmt: stmt)
        try bindText(entry.babyId.uuidString, at: 2, stmt: stmt)
        try bindText(entry.itemId.uuidString, at: 3, stmt: stmt)
        try bindText(entry.itemNameSnapshot, at: 4, stmt: stmt)
        try bindOptionalText(entry.categorySnapshot?.rawValue, at: 5, stmt: stmt)
        try bindText(entry.actionVerb.rawValue, at: 6, stmt: stmt)
        try bindDouble(entry.recordedAtUtc.timeIntervalSince1970, at: 7, stmt: stmt)
        try bindText(entry.enteredTimeZoneId, at: 8, stmt: stmt)
        try bindInt(entry.enteredUtcOffsetSeconds, at: 9, stmt: stmt)
        try bindOptionalText(entry.loggedByName, at: 10, stmt: stmt)
        try bindOptionalText(entry.note, at: 11, stmt: stmt)
        try bindText(entry.idempotencyKey, at: 12, stmt: stmt)
        try bindDouble(entry.createdAtUtc.timeIntervalSince1970, at: 13, stmt: stmt)
        try bindDouble(entry.updatedAtUtc.timeIntervalSince1970, at: 14, stmt: stmt)
        try bindOptionalDouble(entry.deletedAtUtc?.timeIntervalSince1970, at: 15, stmt: stmt)
        try bindInt(entry.revision, at: 16, stmt: stmt)
        try bindOptionalText(entry.originDeviceId, at: 17, stmt: stmt)
        try bindOptionalText(entry.legacySourceId, at: 18, stmt: stmt)
        try stepDone(stmt)
    }

    private func upsertCareEntryRowSync(_ entry: CareEntry) throws {
        let sql = """
        UPDATE care_entries
        SET baby_id = ?,
            item_id = ?,
            item_name_snapshot = ?,
            category_snapshot = ?,
            action_verb = ?,
            recorded_at_utc = ?,
            entered_tz = ?,
            entered_offset_sec = ?,
            logged_by_name = ?,
            note = ?,
            updated_at_utc = ?,
            deleted_at_utc = ?,
            revision = ?,
            origin_device_id = ?,
            legacy_source_id = ?
        WHERE id = ?;
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(entry.babyId.uuidString, at: 1, stmt: stmt)
        try bindText(entry.itemId.uuidString, at: 2, stmt: stmt)
        try bindText(entry.itemNameSnapshot, at: 3, stmt: stmt)
        try bindOptionalText(entry.categorySnapshot?.rawValue, at: 4, stmt: stmt)
        try bindText(entry.actionVerb.rawValue, at: 5, stmt: stmt)
        try bindDouble(entry.recordedAtUtc.timeIntervalSince1970, at: 6, stmt: stmt)
        try bindText(entry.enteredTimeZoneId, at: 7, stmt: stmt)
        try bindInt(entry.enteredUtcOffsetSeconds, at: 8, stmt: stmt)
        try bindOptionalText(entry.loggedByName, at: 9, stmt: stmt)
        try bindOptionalText(entry.note, at: 10, stmt: stmt)
        try bindDouble(entry.updatedAtUtc.timeIntervalSince1970, at: 11, stmt: stmt)
        try bindOptionalDouble(entry.deletedAtUtc?.timeIntervalSince1970, at: 12, stmt: stmt)
        try bindInt(entry.revision, at: 13, stmt: stmt)
        try bindOptionalText(entry.originDeviceId, at: 14, stmt: stmt)
        try bindOptionalText(entry.legacySourceId, at: 15, stmt: stmt)
        try bindText(entry.id.uuidString, at: 16, stmt: stmt)
        try stepDone(stmt)
    }

    private func decodeCareEntryRow(_ stmt: OpaquePointer) throws -> CareEntry {
        guard let idStr = columnText(stmt, index: 0),
              let id = UUID(uuidString: idStr),
              let babyIdStr = columnText(stmt, index: 1),
              let babyId = UUID(uuidString: babyIdStr),
              let itemIdStr = columnText(stmt, index: 2),
              let itemId = UUID(uuidString: itemIdStr),
              let itemName = columnText(stmt, index: 3),
              let verbStr = columnText(stmt, index: 5),
              let verb = CareActionVerb(rawValue: verbStr),
              let tz = columnText(stmt, index: 7),
              let idempotencyKey = columnText(stmt, index: 11) else {
            throw StorageError.queryFailed("Malformed care_entries row")
        }

        let category = columnText(stmt, index: 4).flatMap(CareCategory.init(rawValue:))
        let recordedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 6))
        let offsetSec = Int(sqlite3_column_int(stmt, 8))
        let loggedByName = columnText(stmt, index: 9)
        let note = columnText(stmt, index: 10)
        let createdAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 12))
        let updatedAt = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 13))
        let deletedAt = columnOptionalDouble(stmt, index: 14).map { Date(timeIntervalSince1970: $0) }
        let revision = Int(sqlite3_column_int(stmt, 15))
        let originDeviceId = columnText(stmt, index: 16)
        let legacySourceId = columnText(stmt, index: 17)

        return CareEntry(
            id: id,
            babyId: babyId,
            itemId: itemId,
            itemNameSnapshot: itemName,
            categorySnapshot: category,
            actionVerb: verb,
            recordedAtUtc: recordedAt,
            enteredTimeZoneId: tz,
            enteredUtcOffsetSeconds: offsetSec,
            loggedByName: loggedByName,
            note: note,
            idempotencyKey: idempotencyKey,
            createdAtUtc: createdAt,
            updatedAtUtc: updatedAt,
            deletedAtUtc: deletedAt,
            revision: revision,
            originDeviceId: originDeviceId,
            legacySourceId: legacySourceId
        )
    }

    // MARK: - Outbox Enqueue Helper

    private func maybeEnqueueOutbox<T: Encodable>(
        entityType: String,
        entityId: UUID,
        baseRev: Int,
        opKind: OutboxOpKind,
        payload: T,
        now: Date
    ) throws {
        guard recordOutboxMutations else { return }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(payload)
        guard let payloadJson = String(data: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Outbox JSON encode failed")
        }

        let opId = UUID()
        let sql = """
        INSERT INTO outbox_ops (
            op_id, entity_type, entity_id, base_rev, op_kind, payload_json, state, attempt_count, created_at_utc, updated_at_utc
        ) VALUES (?, ?, ?, ?, ?, ?, 'pending', 0, ?, ?);
        """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        try bindText(opId.uuidString, at: 1, stmt: stmt)
        try bindText(entityType, at: 2, stmt: stmt)
        try bindText(entityId.uuidString, at: 3, stmt: stmt)
        try bindInt(baseRev, at: 4, stmt: stmt)
        try bindText(opKind.rawValue, at: 5, stmt: stmt)
        try bindText(payloadJson, at: 6, stmt: stmt)
        try bindDouble(now.timeIntervalSince1970, at: 7, stmt: stmt)
        try bindDouble(now.timeIntervalSince1970, at: 8, stmt: stmt)
        try stepDone(stmt)
    }

    private static func encodeTagsJson(_ tags: [SleepTag]) throws -> String {
        let data = try JSONEncoder().encode(tags)
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    private static func decodeTagsJson(_ json: String) -> [SleepTag] {
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([SleepTag].self, from: data) else {
            return []
        }
        return decoded
    }

    // MARK: - Connection, Migration & Security Setup

    private static func configureConnection(_ db: OpaquePointer) throws {
        try executeRaw("PRAGMA journal_mode = WAL;", on: db)
        try executeRaw("PRAGMA synchronous = FULL;", on: db)
        try executeRaw("PRAGMA foreign_keys = ON;", on: db)
        try executeRaw("PRAGMA busy_timeout = 5000;", on: db)
    }

    private static func readUserVersion(_ db: OpaquePointer) throws -> Int {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "PRAGMA user_version;", -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_step(stmt) == SQLITE_ROW else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        return Int(sqlite3_column_int(stmt, 0))
    }

    private static let v2TablesDDL = """
    CREATE TABLE IF NOT EXISTS babies (
        id TEXT PRIMARY KEY NOT NULL,
        nickname TEXT,
        birth_date_iso TEXT,
        manual_stage TEXT CHECK(manual_stage IS NULL OR manual_stage IN ('month_1', 'circadian_bridge', 'steady_rhythm')),
        feeding_mode TEXT NOT NULL DEFAULT 'combo' CHECK(feeding_mode IN ('breastfeeding', 'formula', 'combo')),
        volume_unit TEXT NOT NULL DEFAULT 'ml' CHECK(volume_unit IN ('ml', 'oz')),
        created_at_utc REAL NOT NULL,
        updated_at_utc REAL NOT NULL,
        archived_at_utc REAL
    );

    CREATE TABLE IF NOT EXISTS events (
        id TEXT PRIMARY KEY NOT NULL,
        baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
        kind TEXT NOT NULL CHECK(kind IN ('feed', 'diaper', 'sleep', 'tummy_time')),
        occurred_at_utc REAL NOT NULL,
        entered_tz TEXT NOT NULL,
        entered_offset_sec INTEGER NOT NULL,
        ended_at_utc REAL,
        feed_method TEXT CHECK(feed_method IS NULL OR feed_method IN ('breast', 'bottle')),
        breast_side TEXT CHECK(breast_side IS NULL OR breast_side IN ('left', 'right', 'both')),
        left_duration_sec INTEGER,
        right_duration_sec INTEGER,
        bottle_content TEXT CHECK(bottle_content IS NULL OR bottle_content IN ('breast_milk', 'formula')),
        volume_ml INTEGER,
        diaper_type TEXT CHECK(diaper_type IS NULL OR diaper_type IN ('wet', 'dirty', 'both')),
        stool_note TEXT CHECK(stool_note IS NULL OR stool_note IN ('mustard', 'yellow_green', 'seedy', 'brown')),
        sleep_tags_json TEXT NOT NULL DEFAULT '[]',
        tummy_duration_min INTEGER,
        note TEXT,
        created_at_utc REAL NOT NULL,
        updated_at_utc REAL NOT NULL,
        deleted_at_utc REAL,
        revision INTEGER NOT NULL DEFAULT 1,
        origin_device_id TEXT,
        legacy_source_id TEXT
    );

    CREATE INDEX IF NOT EXISTS idx_events_baby_active_order
        ON events (baby_id, deleted_at_utc, occurred_at_utc DESC, id DESC);

    CREATE INDEX IF NOT EXISTS idx_events_baby_kind_active
        ON events (baby_id, kind, deleted_at_utc, occurred_at_utc DESC, id DESC);

    CREATE INDEX IF NOT EXISTS idx_events_legacy_source
        ON events (baby_id, legacy_source_id) WHERE legacy_source_id IS NOT NULL;

    CREATE TABLE IF NOT EXISTS active_sleep_draft (
        singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
        id TEXT NOT NULL,
        baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
        started_at_utc REAL NOT NULL,
        entered_tz TEXT NOT NULL,
        entered_offset_sec INTEGER NOT NULL,
        tags_json TEXT NOT NULL DEFAULT '[]',
        created_at_utc REAL NOT NULL
    );

    CREATE TABLE IF NOT EXISTS active_feed_draft (
        singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
        id TEXT NOT NULL,
        baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
        started_at_utc REAL NOT NULL,
        entered_tz TEXT NOT NULL,
        entered_offset_sec INTEGER NOT NULL,
        active_side TEXT NOT NULL CHECK(active_side IN ('left', 'right')),
        is_paused INTEGER NOT NULL DEFAULT 0 CHECK(is_paused IN (0, 1)),
        last_resumed_at_utc REAL,
        left_accumulated_sec INTEGER NOT NULL DEFAULT 0,
        right_accumulated_sec INTEGER NOT NULL DEFAULT 0,
        created_at_utc REAL NOT NULL
    );

    CREATE TABLE IF NOT EXISTS care_items (
        id TEXT PRIMARY KEY NOT NULL,
        baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        category TEXT CHECK(category IS NULL OR category IN ('skin_care', 'drops', 'supplement', 'medication', 'other')),
        action_verb TEXT NOT NULL CHECK(action_verb IN ('giving', 'applying')),
        pediatrician_note TEXT,
        is_pinned INTEGER NOT NULL DEFAULT 0 CHECK(is_pinned IN (0, 1)),
        is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0, 1)),
        template_key TEXT CHECK(template_key IS NULL OR template_key IN ('vitamin_d', 'diaper_cream', 'saline_nose')),
        created_at_utc REAL NOT NULL,
        updated_at_utc REAL NOT NULL,
        revision INTEGER NOT NULL DEFAULT 1
    );

    CREATE INDEX IF NOT EXISTS idx_care_items_baby_active
        ON care_items (baby_id, is_archived, is_pinned DESC, updated_at_utc DESC);

    CREATE TABLE IF NOT EXISTS care_entries (
        id TEXT PRIMARY KEY NOT NULL,
        baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
        item_id TEXT NOT NULL REFERENCES care_items(id) ON DELETE CASCADE,
        item_name_snapshot TEXT NOT NULL,
        category_snapshot TEXT CHECK(category_snapshot IS NULL OR category_snapshot IN ('skin_care', 'drops', 'supplement', 'medication', 'other')),
        action_verb TEXT NOT NULL CHECK(action_verb IN ('giving', 'applying')),
        recorded_at_utc REAL NOT NULL,
        entered_tz TEXT NOT NULL,
        entered_offset_sec INTEGER NOT NULL,
        logged_by_name TEXT,
        note TEXT,
        idempotency_key TEXT NOT NULL UNIQUE,
        created_at_utc REAL NOT NULL,
        updated_at_utc REAL NOT NULL,
        deleted_at_utc REAL,
        revision INTEGER NOT NULL DEFAULT 1,
        origin_device_id TEXT,
        legacy_source_id TEXT
    );

    CREATE INDEX IF NOT EXISTS idx_care_entries_baby_active_order
        ON care_entries (baby_id, deleted_at_utc, recorded_at_utc DESC, id DESC);

    CREATE INDEX IF NOT EXISTS idx_care_entries_item_active_order
        ON care_entries (item_id, deleted_at_utc, recorded_at_utc DESC);

    CREATE TABLE IF NOT EXISTS outbox_ops (
        op_id TEXT PRIMARY KEY NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        base_rev INTEGER NOT NULL,
        op_kind TEXT NOT NULL CHECK(op_kind IN ('upsert', 'soft_delete', 'restore')),
        payload_json TEXT NOT NULL,
        state TEXT NOT NULL CHECK(state IN ('pending', 'in_flight', 'acked', 'failed')),
        attempt_count INTEGER NOT NULL DEFAULT 0,
        created_at_utc REAL NOT NULL,
        updated_at_utc REAL NOT NULL
    );

    CREATE TABLE IF NOT EXISTS sync_metadata (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL,
        updated_at_utc REAL NOT NULL
    );

    CREATE TABLE IF NOT EXISTS preferences (
        singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
        payload_json TEXT NOT NULL,
        updated_at_utc REAL NOT NULL
    );
    """

    private static func migrateIfNeeded(_ db: OpaquePointer) throws {
        let version = try readUserVersion(db)
        if version == currentSchemaVersion {
            return
        }
        if version > currentSchemaVersion {
            throw StorageError.migrationFailed(
                version: version,
                detail: "Unsupported newer schema version \(version)"
            )
        }

        let nowSec = Date().timeIntervalSince1970

        if version == 0 {
            try executeRaw("BEGIN IMMEDIATE;", on: db)
            do {
                try executeRaw(v2TablesDDL, on: db)
                try insertDefaultBaby(on: db, nickname: nil, timestamp: nowSec)
                try checkForeignKeys(on: db)
                try executeRaw("PRAGMA user_version = 2;", on: db)
                try executeRaw("COMMIT;", on: db)
            } catch {
                try? executeRaw("ROLLBACK;", on: db)
                throw StorageError.migrationFailed(version: 2, detail: "\(error)")
            }
            return
        }

        if version == 1 {
            // PRAGMA foreign_keys must be changed outside of a transaction in SQLite.
            try executeRaw("PRAGMA foreign_keys = OFF;", on: db)
            defer { try? executeRaw("PRAGMA foreign_keys = ON;", on: db) }

            try executeRaw("BEGIN IMMEDIATE;", on: db)
            do {
                var extractedNickname: String?
                if var prefs = try readV1PreferencesIfPresent(on: db) {
                    if let rawNick = prefs.optionalBabyNickname?.trimmingCharacters(in: .whitespacesAndNewlines),
                       !rawNick.isEmpty {
                        extractedNickname = String(rawNick.prefix(EventValidator.maxNicknameLength))
                        prefs.optionalBabyNickname = extractedNickname
                    } else {
                        prefs.optionalBabyNickname = nil
                        extractedNickname = nil
                    }
                    prefs.activeBabyId = BabyProfile.defaultBabyId
                    try writePreferencesStatic(prefs, on: db, timestamp: nowSec)
                }

                try executeRaw("""
                CREATE TABLE IF NOT EXISTS babies (
                    id TEXT PRIMARY KEY NOT NULL,
                    nickname TEXT,
                    birth_date_iso TEXT,
                    manual_stage TEXT CHECK(manual_stage IS NULL OR manual_stage IN ('month_1', 'circadian_bridge', 'steady_rhythm')),
                    feeding_mode TEXT NOT NULL DEFAULT 'combo' CHECK(feeding_mode IN ('breastfeeding', 'formula', 'combo')),
                    volume_unit TEXT NOT NULL DEFAULT 'ml' CHECK(volume_unit IN ('ml', 'oz')),
                    created_at_utc REAL NOT NULL,
                    updated_at_utc REAL NOT NULL,
                    archived_at_utc REAL
                );
                """, on: db)
                try insertDefaultBaby(on: db, nickname: extractedNickname, timestamp: nowSec)

                try executeRaw("""
                CREATE TABLE events_v2 (
                    id TEXT PRIMARY KEY NOT NULL,
                    baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
                    kind TEXT NOT NULL CHECK(kind IN ('feed', 'diaper', 'sleep', 'tummy_time')),
                    occurred_at_utc REAL NOT NULL,
                    entered_tz TEXT NOT NULL,
                    entered_offset_sec INTEGER NOT NULL,
                    ended_at_utc REAL,
                    feed_method TEXT CHECK(feed_method IS NULL OR feed_method IN ('breast', 'bottle')),
                    breast_side TEXT CHECK(breast_side IS NULL OR breast_side IN ('left', 'right', 'both')),
                    left_duration_sec INTEGER,
                    right_duration_sec INTEGER,
                    bottle_content TEXT CHECK(bottle_content IS NULL OR bottle_content IN ('breast_milk', 'formula')),
                    volume_ml INTEGER,
                    diaper_type TEXT CHECK(diaper_type IS NULL OR diaper_type IN ('wet', 'dirty', 'both')),
                    stool_note TEXT CHECK(stool_note IS NULL OR stool_note IN ('mustard', 'yellow_green', 'seedy', 'brown')),
                    sleep_tags_json TEXT NOT NULL DEFAULT '[]',
                    tummy_duration_min INTEGER,
                    note TEXT,
                    created_at_utc REAL NOT NULL,
                    updated_at_utc REAL NOT NULL,
                    deleted_at_utc REAL,
                    revision INTEGER NOT NULL DEFAULT 1,
                    origin_device_id TEXT,
                    legacy_source_id TEXT
                );
                """, on: db)

                let copyEventsSQL = """
                INSERT INTO events_v2 (
                    id, baby_id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
                    ended_at_utc, feed_method, breast_side, left_duration_sec, right_duration_sec,
                    bottle_content, volume_ml, diaper_type, stool_note, sleep_tags_json,
                    tummy_duration_min, note, created_at_utc, updated_at_utc, deleted_at_utc,
                    revision, origin_device_id, legacy_source_id
                )
                SELECT
                    id, ?, kind, occurred_at_utc, entered_tz, entered_offset_sec,
                    ended_at_utc, feed_method, breast_side, NULL, NULL,
                    NULL, volume_ml, diaper_type, NULL, '[]',
                    NULL, NULL, created_at_utc, updated_at_utc, deleted_at_utc,
                    revision, NULL, NULL
                FROM events;
                """
                try executeSingleBoundText(copyEventsSQL, value: BabyProfile.defaultBabyId.uuidString, on: db)

                try executeRaw("""
                DROP TABLE events;
                ALTER TABLE events_v2 RENAME TO events;

                CREATE INDEX IF NOT EXISTS idx_events_baby_active_order
                    ON events (baby_id, deleted_at_utc, occurred_at_utc DESC, id DESC);

                CREATE INDEX IF NOT EXISTS idx_events_baby_kind_active
                    ON events (baby_id, kind, deleted_at_utc, occurred_at_utc DESC, id DESC);

                CREATE INDEX IF NOT EXISTS idx_events_legacy_source
                    ON events (baby_id, legacy_source_id) WHERE legacy_source_id IS NOT NULL;
                """, on: db)

                try executeRaw("""
                CREATE TABLE active_sleep_draft_v2 (
                    singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
                    id TEXT NOT NULL,
                    baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
                    started_at_utc REAL NOT NULL,
                    entered_tz TEXT NOT NULL,
                    entered_offset_sec INTEGER NOT NULL,
                    tags_json TEXT NOT NULL DEFAULT '[]',
                    created_at_utc REAL NOT NULL
                );
                """, on: db)

                let copySleepDraftSQL = """
                INSERT INTO active_sleep_draft_v2 (
                    singleton_id, id, baby_id, started_at_utc, entered_tz, entered_offset_sec, tags_json, created_at_utc
                )
                SELECT
                    singleton_id, id, ?, started_at_utc, entered_tz, entered_offset_sec, '[]', created_at_utc
                FROM active_sleep_draft;
                """
                try executeSingleBoundText(copySleepDraftSQL, value: BabyProfile.defaultBabyId.uuidString, on: db)

                try executeRaw("""
                DROP TABLE active_sleep_draft;
                ALTER TABLE active_sleep_draft_v2 RENAME TO active_sleep_draft;
                """, on: db)

                // Create remaining v2 tables & indexes
                try executeRaw(v2TablesDDL, on: db)
                try checkForeignKeys(on: db)
                try executeRaw("PRAGMA user_version = 2;", on: db)
                try executeRaw("COMMIT;", on: db)
            } catch {
                try? executeRaw("ROLLBACK;", on: db)
                throw StorageError.migrationFailed(version: 2, detail: "\(error)")
            }
        }
    }

    private static func insertDefaultBaby(on db: OpaquePointer, nickname: String?, timestamp: Double) throws {
        let sql = """
        INSERT OR IGNORE INTO babies (
            id, nickname, birth_date_iso, manual_stage, feeding_mode, volume_unit,
            created_at_utc, updated_at_utc, archived_at_utc
        ) VALUES (?, ?, NULL, NULL, 'combo', 'ml', ?, ?, NULL);
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, BabyProfile.defaultBabyId.uuidString, -1, sqliteTransient)
        if let nickname {
            sqlite3_bind_text(stmt, 2, nickname, -1, sqliteTransient)
        } else {
            sqlite3_bind_null(stmt, 2)
        }
        sqlite3_bind_double(stmt, 3, timestamp)
        sqlite3_bind_double(stmt, 4, timestamp)
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    private static func readV1PreferencesIfPresent(on db: OpaquePointer) throws -> UserPreferences? {
        let sql = "SELECT payload_json FROM preferences WHERE singleton_id = 1 LIMIT 1;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            guard sqlite3_column_type(stmt, 0) != SQLITE_NULL,
                  let ptr = sqlite3_column_text(stmt, 0),
                  let data = String(cString: ptr).data(using: .utf8) else {
                return nil
            }
            return try JSONDecoder().decode(UserPreferences.self, from: data)
        } else if rc == SQLITE_DONE {
            return nil
        } else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    private static func writePreferencesStatic(_ prefs: UserPreferences, on db: OpaquePointer, timestamp: Double) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(prefs)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Failed to encode preferences UTF-8")
        }
        let sql = """
        INSERT INTO preferences (singleton_id, payload_json, updated_at_utc)
        VALUES (1, ?, ?)
        ON CONFLICT(singleton_id) DO UPDATE SET
            payload_json = excluded.payload_json,
            updated_at_utc = excluded.updated_at_utc;
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, jsonString, -1, sqliteTransient)
        sqlite3_bind_double(stmt, 2, timestamp)
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    private static func executeSingleBoundText(_ sql: String, value: String, on db: OpaquePointer) throws {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, value, -1, sqliteTransient)
        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    private static func checkForeignKeys(on db: OpaquePointer) throws {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "PRAGMA foreign_key_check;", -1, &stmt, nil) == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        let rc = sqlite3_step(stmt)
        if rc == SQLITE_ROW {
            throw StorageError.migrationFailed(version: 2, detail: "PRAGMA foreign_key_check failed during migration")
        } else if rc != SQLITE_DONE {
            throw StorageError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    private static func ensurePrivateParentDirectory(
        for databaseURL: URL,
        applyFileProtection: Bool
    ) throws {
        let dirURL = databaseURL.deletingLastPathComponent()
        var attrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        if applyFileProtection {
            attrs[.protectionKey] = FileProtectionType.complete
        }
        #endif
        try FileManager.default.createDirectory(
            at: dirURL,
            withIntermediateDirectories: true,
            attributes: attrs
        )
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dirURL.path)
    }

    private static func applySecurityAttributes(
        to databaseURL: URL,
        applyFileProtection: Bool,
        excludeFromBackup: Bool
    ) throws {
        let sidecars = [
            databaseURL,
            URL(fileURLWithPath: databaseURL.path + "-wal"),
            URL(fileURLWithPath: databaseURL.path + "-shm")
        ]

        for (index, fileURL) in sidecars.enumerated() {
            let exists = FileManager.default.fileExists(atPath: fileURL.path)
            if !exists {
                if index == 0 {
                    throw StorageError.openFailed("Database file missing at \(fileURL.path)")
                }
                continue
            }

            #if canImport(Darwin)
            if excludeFromBackup {
                var targetURL = fileURL
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                do {
                    try targetURL.setResourceValues(values)
                } catch {
                    throw StorageError.backupExclusionFailed(error.localizedDescription)
                }
            }
            #else
            _ = excludeFromBackup
            #endif

            #if os(iOS)
            if applyFileProtection {
                do {
                    try FileManager.default.setAttributes(
                        [.protectionKey: FileProtectionType.complete],
                        ofItemAtPath: fileURL.path
                    )
                } catch {
                    throw StorageError.fileProtectionFailed(error.localizedDescription)
                }
            }
            #endif
        }
    }

    private func withTransaction<T>(_ body: () throws -> T) throws -> T {
        let db = try requireDb()
        try Self.executeRaw("BEGIN IMMEDIATE;", on: db)
        do {
            let result = try body()
            try Self.executeRaw("COMMIT;", on: db)
            return result
        } catch {
            try? Self.executeRaw("ROLLBACK;", on: db)
            throw error
        }
    }

    private func executeRaw(_ sql: String) throws {
        let db = try requireDb()
        try Self.executeRaw(sql, on: db)
    }

    private func changesCount() throws -> Int {
        let db = try requireDb()
        return Int(sqlite3_changes(db))
    }

    private static func executeRaw(_ sql: String, on db: OpaquePointer) throws {
        var errMsg: UnsafeMutablePointer<CChar>?
        let rc = sqlite3_exec(db, sql, nil, nil, &errMsg)
        if rc != SQLITE_OK {
            let detail = errMsg.map { String(cString: $0) } ?? String(cString: sqlite3_errmsg(db))
            if let errMsg { sqlite3_free(errMsg) }
            throw StorageError.queryFailed(detail)
        }
    }

    private func prepare(_ sql: String) throws -> OpaquePointer {
        let db = try requireDb()
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let stmt else {
            throw StorageError.queryFailed(lastError(on: db))
        }
        return stmt
    }

    private func stepDone(_ stmt: OpaquePointer) throws {
        let db = try requireDb()
        let rc = sqlite3_step(stmt)
        guard rc == SQLITE_DONE else {
            throw StorageError.queryFailed(lastError(on: db))
        }
    }

    private func lastError(on db: OpaquePointer) -> String {
        String(cString: sqlite3_errmsg(db))
    }

    private func bindText(_ value: String, at index: Int32, stmt: OpaquePointer) throws {
        let rc = sqlite3_bind_text(stmt, index, value, -1, sqliteTransient)
        guard rc == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_text failed (\(rc))")
        }
    }

    private func bindOptionalText(_ value: String?, at index: Int32, stmt: OpaquePointer) throws {
        if let value {
            try bindText(value, at: index, stmt: stmt)
        } else {
            let rc = sqlite3_bind_null(stmt, index)
            guard rc == SQLITE_OK else {
                throw StorageError.queryFailed("sqlite3_bind_null failed (\(rc))")
            }
        }
    }

    private func bindDouble(_ value: Double, at index: Int32, stmt: OpaquePointer) throws {
        let rc = sqlite3_bind_double(stmt, index, value)
        guard rc == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_double failed (\(rc))")
        }
    }

    private func bindOptionalDouble(_ value: Double?, at index: Int32, stmt: OpaquePointer) throws {
        if let value {
            try bindDouble(value, at: index, stmt: stmt)
        } else {
            let rc = sqlite3_bind_null(stmt, index)
            guard rc == SQLITE_OK else {
                throw StorageError.queryFailed("sqlite3_bind_null failed (\(rc))")
            }
        }
    }

    private func bindInt(_ value: Int, at index: Int32, stmt: OpaquePointer) throws {
        let rc = sqlite3_bind_int64(stmt, index, sqlite3_int64(value))
        guard rc == SQLITE_OK else {
            throw StorageError.queryFailed("sqlite3_bind_int64 failed (\(rc))")
        }
    }

    private func bindOptionalInt(_ value: Int?, at index: Int32, stmt: OpaquePointer) throws {
        if let value {
            try bindInt(value, at: index, stmt: stmt)
        } else {
            let rc = sqlite3_bind_null(stmt, index)
            guard rc == SQLITE_OK else {
                throw StorageError.queryFailed("sqlite3_bind_null failed (\(rc))")
            }
        }
    }

    private func columnText(_ stmt: OpaquePointer, index: Int32) -> String? {
        guard sqlite3_column_type(stmt, index) != SQLITE_NULL,
              let ptr = sqlite3_column_text(stmt, index) else {
            return nil
        }
        return String(cString: ptr)
    }

    private func columnOptionalDouble(_ stmt: OpaquePointer, index: Int32) -> Double? {
        guard sqlite3_column_type(stmt, index) != SQLITE_NULL else {
            return nil
        }
        return sqlite3_column_double(stmt, index)
    }

    private func columnOptionalInt(_ stmt: OpaquePointer, index: Int32) -> Int? {
        guard sqlite3_column_type(stmt, index) != SQLITE_NULL else {
            return nil
        }
        return Int(sqlite3_column_int64(stmt, index))
    }
}
