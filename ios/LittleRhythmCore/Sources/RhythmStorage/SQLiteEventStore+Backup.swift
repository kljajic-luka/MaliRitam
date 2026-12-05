import Foundation
import RhythmDomain
import RhythmSharedBridge

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    struct BatchCounts {
        var inserted = 0
        var secondary = 0
    }

    public func fetchExistingLegacySourceIds(babyId: UUID) async throws -> Set<String> {
        let query = """
            SELECT legacy_source_id
            FROM events
            WHERE baby_id = ? AND legacy_source_id IS NOT NULL;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(babyId.uuidString, at: 1, stmt: statement)
        let values = try collectRows(statement) { row in
            columnText(row, index: 0)
        }
        return Set(values.compactMap { $0 })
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
            let eventCounts = try importEventsSync(events)
            let insertedCareItems = try importCareItemsSync(careItems)
            let careEntryCounts = try importCareEntriesSync(careEntries)

            return ImportedBatchResult(
                insertedEvents: eventCounts.inserted,
                duplicateEvents: eventCounts.secondary,
                insertedCareItems: insertedCareItems,
                insertedCareEntries: careEntryCounts.inserted,
                duplicateCareEntries: careEntryCounts.secondary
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
            try clearAllTablesSync()

            if babies.isEmpty {
                let now = Date()
                try upsertBabyRowSync(
                    BabyProfile(id: BabyProfile.defaultBabyId, createdAtUtc: now, updatedAtUtc: now)
                )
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
        CoreDiagnosticsLog.backupReplaceAllRestored(
            eventsCount: events.count,
            careItemsCount: careItems.count,
            careEntriesCount: careEntries.count
        )
    }

    public func eraseAllData() async throws {
        try withTransaction {
            try clearAllTablesSync()

            let now = Date()
            try upsertBabyRowSync(
                BabyProfile(
                    id: BabyProfile.defaultBabyId,
                    nickname: nil,
                    birthDateIso: nil,
                    manualStage: nil,
                    feedingMode: .combo,
                    volumeUnit: .ml,
                    createdAtUtc: now,
                    updatedAtUtc: now,
                    archivedAtUtc: nil
                )
            )
        }
        try executeRaw("PRAGMA wal_checkpoint(TRUNCATE);")
        try executeRaw("VACUUM;")
        if let databaseURL {
            Self.purgePreMigrationSnapshots(for: databaseURL)
            PendingIntentSpool.purgeFile(
                at: DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: databaseURL)
            )
            DatabaseLocator.purgeDiagnosticsFiles(forDatabaseURL: databaseURL)
        }
        try reapplySidecarSecurityIfFileBacked()
        CoreDiagnosticsLog.databaseErased()
    }

    private func clearAllTablesSync() throws {
        try executeRaw("DELETE FROM outbox_ops;")
        try executeRaw("DELETE FROM sync_metadata;")
        try executeRaw("DELETE FROM care_entries;")
        try executeRaw("DELETE FROM care_items;")
        try executeRaw("DELETE FROM active_feed_draft;")
        try executeRaw("DELETE FROM active_sleep_draft;")
        try executeRaw("DELETE FROM events;")
        try executeRaw("DELETE FROM babies;")
        try executeRaw("DELETE FROM preferences;")
        recordOutboxMutations = false
    }

    private func importEventsSync(_ events: [BabyEvent]) throws -> BatchCounts {
        var counts = BatchCounts()
        for event in events {
            if try fetchEventSync(id: event.id, includeDeleted: true) != nil {
                counts.secondary += 1
                continue
            }
            if let legacyId = event.legacySourceId,
                try eventExistsByLegacySourceIdSync(legacyId, babyId: event.babyId)
            {
                counts.secondary += 1
                continue
            }
            try insertEventRow(event)
            counts.inserted += 1
        }
        return counts
    }

    private func importCareItemsSync(_ careItems: [CareItem]) throws -> Int {
        var inserted = 0
        for item in careItems {
            guard try fetchCareItemSync(id: item.id) == nil else {
                continue
            }
            try insertCareItemSync(item)
            inserted += 1
        }
        return inserted
    }

    private func importCareEntriesSync(_ careEntries: [CareEntry]) throws -> BatchCounts {
        var counts = BatchCounts()
        for entry in careEntries {
            let existsById = try fetchCareEntrySync(id: entry.id, includeDeleted: true) != nil
            let existsByKey = try careEntryExistsByIdempotencyKeySync(entry.idempotencyKey)
            if existsById || existsByKey {
                counts.secondary += 1
                continue
            }
            try insertCareEntrySync(entry)
            counts.inserted += 1
        }
        return counts
    }
}
