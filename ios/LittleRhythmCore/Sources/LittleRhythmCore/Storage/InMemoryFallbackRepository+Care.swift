import Foundation

extension InMemoryFallbackRepository: CareRepository {
    public func fetchCareItems(babyId: UUID, includeArchived: Bool) async throws -> [CareItem] {
        careItems.values
            .filter { $0.babyId == babyId && (includeArchived || !$0.isArchived) }
            .sorted { $0.createdAtUtc < $1.createdAtUtc }
    }

    public func fetchCareItem(id: UUID) async throws -> CareItem? { careItems[id] }

    public func saveCareItem(_ item: CareItem) async throws -> CareItem {
        careItems[item.id] = item
        return item
    }

    public func updateCareItem(_ item: CareItem) async throws -> CareItem {
        guard let existing = careItems[item.id] else { throw StorageError.careItemNotFound(item.id) }
        var updated = item
        updated.revision = existing.revision + 1
        careItems[item.id] = updated
        return updated
    }

    public func fetchCareEntries(
        babyId: UUID,
        itemId: UUID?,
        from startDate: Date?,
        to endDate: Date?,
        includeDeleted: Bool
    ) async throws -> [CareEntry] {
        careEntries.values
            .filter { entry in
                entry.babyId == babyId
                    && (includeDeleted || !entry.isDeleted)
                    && (itemId == nil || entry.itemId == itemId)
                    && (startDate == nil || entry.recordedAtUtc >= startDate ?? .distantPast)
                    && (endDate == nil || entry.recordedAtUtc <= endDate ?? .distantFuture)
            }
            .sorted { $0.recordedAtUtc > $1.recordedAtUtc }
    }

    public func fetchCareEntry(id: UUID, includeDeleted: Bool) async throws -> CareEntry? {
        guard let entry = careEntries[id] else { return nil }
        return (includeDeleted || !entry.isDeleted) ? entry : nil
    }

    public func fetchLatestCareEntry(babyId: UUID, itemId: UUID) async throws -> CareEntry? {
        try await fetchCareEntries(babyId: babyId, itemId: itemId, from: nil, to: nil, includeDeleted: false).first
    }

    public func saveCareEntry(_ entry: CareEntry) async throws -> CareEntry {
        careEntries[entry.id] = entry
        return entry
    }

    public func updateCareEntry(_ entry: CareEntry) async throws -> CareEntry {
        guard let existing = careEntries[entry.id] else { throw StorageError.careEntryNotFound(entry.id) }
        var updated = entry
        updated.revision = existing.revision + 1
        careEntries[entry.id] = updated
        return updated
    }

    public func softDeleteCareEntry(id: UUID, at deletedAt: Date) async throws -> CareEntry {
        guard var existing = careEntries[id] else { throw StorageError.careEntryNotFound(id) }
        existing.deletedAtUtc = deletedAt
        existing.updatedAtUtc = deletedAt
        existing.revision += 1
        careEntries[id] = existing
        return existing
    }

    public func restoreCareEntry(id: UUID, at restoredAt: Date) async throws -> CareEntry {
        guard var existing = careEntries[id] else { throw StorageError.careEntryNotFound(id) }
        existing.deletedAtUtc = nil
        existing.updatedAtUtc = restoredAt
        existing.revision += 1
        careEntries[id] = existing
        return existing
    }
}
