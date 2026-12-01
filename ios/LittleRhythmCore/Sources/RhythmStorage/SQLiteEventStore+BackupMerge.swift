import Foundation
import RhythmDomain

extension SQLiteEventStore {
    public func mergeBackupDataAtomically(
        babies: [BabyProfile],
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry]
    ) async throws -> BackupMergeStats {
        let stats = try withTransaction {
            let babyCounts = try mergeBabiesSync(babies)
            let eventCounts = try mergeEventsSync(events)
            let careItemCounts = try mergeCareItemsSync(careItems)
            let careEntryCounts = try mergeCareEntriesSync(careEntries)

            return BackupMergeStats(
                insertedBabies: babyCounts.inserted,
                updatedBabies: babyCounts.secondary,
                insertedEvents: eventCounts.inserted,
                updatedEvents: eventCounts.secondary,
                insertedCareItems: careItemCounts.inserted,
                updatedCareItems: careItemCounts.secondary,
                insertedCareEntries: careEntryCounts.inserted,
                updatedCareEntries: careEntryCounts.secondary
            )
        }
        try reapplySidecarSecurityIfFileBacked()
        CoreDiagnosticsLog.backupMergeRestored(
            insertedEvents: stats.insertedEvents,
            updatedEvents: stats.updatedEvents,
            insertedCareEntries: stats.insertedCareEntries,
            updatedCareEntries: stats.updatedCareEntries
        )
        return stats
    }

    private func mergeBabiesSync(_ babies: [BabyProfile]) throws -> BatchCounts {
        var counts = BatchCounts()
        for baby in babies {
            if let existing = try fetchBabySync(id: baby.id) {
                if baby.updatedAtUtc > existing.updatedAtUtc {
                    try upsertBabyRowSync(baby)
                    counts.secondary += 1
                }
            } else {
                try upsertBabyRowSync(baby)
                counts.inserted += 1
            }
        }
        return counts
    }

    private func mergeEventsSync(_ events: [BabyEvent]) throws -> BatchCounts {
        var counts = BatchCounts()
        for event in events {
            if let existing = try fetchEventSync(id: event.id, includeDeleted: true) {
                let isNewer = Self.isNewerRevision(
                    incomingRev: event.revision,
                    incomingUpdatedAt: event.updatedAtUtc,
                    existingRev: existing.revision,
                    existingUpdatedAt: existing.updatedAtUtc
                )
                if isNewer {
                    try upsertEventRowSync(event)
                    counts.secondary += 1
                }
            } else {
                try insertEventRow(event)
                counts.inserted += 1
            }
        }
        return counts
    }

    private func mergeCareItemsSync(_ careItems: [CareItem]) throws -> BatchCounts {
        var counts = BatchCounts()
        for item in careItems {
            if let existing = try fetchCareItemSync(id: item.id) {
                let isNewer = Self.isNewerRevision(
                    incomingRev: item.revision,
                    incomingUpdatedAt: item.updatedAtUtc,
                    existingRev: existing.revision,
                    existingUpdatedAt: existing.updatedAtUtc
                )
                if isNewer {
                    try updateCareItemRowSync(item)
                    counts.secondary += 1
                }
            } else {
                try insertCareItemSync(item)
                counts.inserted += 1
            }
        }
        return counts
    }

    private func mergeCareEntriesSync(_ careEntries: [CareEntry]) throws -> BatchCounts {
        var counts = BatchCounts()
        for entry in careEntries {
            if let existing = try fetchCareEntrySync(id: entry.id, includeDeleted: true) {
                let isNewer = Self.isNewerRevision(
                    incomingRev: entry.revision,
                    incomingUpdatedAt: entry.updatedAtUtc,
                    existingRev: existing.revision,
                    existingUpdatedAt: existing.updatedAtUtc
                )
                if isNewer {
                    try upsertCareEntryRowSync(entry)
                    counts.secondary += 1
                }
            } else if try careEntryExistsByIdempotencyKeySync(entry.idempotencyKey) {
                continue
            } else {
                try insertCareEntrySync(entry)
                counts.inserted += 1
            }
        }
        return counts
    }

    private static func isNewerRevision(
        incomingRev: Int,
        incomingUpdatedAt: Date,
        existingRev: Int,
        existingUpdatedAt: Date
    ) -> Bool {
        incomingRev > existingRev
            || (incomingRev == existingRev && incomingUpdatedAt > existingUpdatedAt)
    }
}
