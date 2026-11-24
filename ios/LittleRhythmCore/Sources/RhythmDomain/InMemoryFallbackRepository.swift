import Foundation

/// Non-throwing pure-Swift in-memory fallback repository used only if disk and in-memory SQLite both fail.
public actor InMemoryFallbackRepository: EventRepository {
    private var babies: [UUID: BabyProfile]
    private var events: [UUID: BabyEvent] = [:]
    private var activeSleepDraft: ActiveSleepDraft?
    private var activeFeedDraft: ActiveFeedDraft?
    private var preferences = UserPreferences()
    var careItems: [UUID: CareItem] = [:]
    var careEntries: [UUID: CareEntry] = [:]

    public init(now: Date = Date()) {
        let defaultBaby = BabyProfile(id: BabyProfile.defaultBabyId, createdAtUtc: now, updatedAtUtc: now)
        self.babies = [defaultBaby.id: defaultBaby]
    }

    public func saveNewEvent(_ event: BabyEvent) async throws {
        events[event.id] = event
    }

    public func updateEvent(_ event: BabyEvent) async throws -> BabyEvent {
        guard let existing = events[event.id] else { throw StorageError.eventNotFound(event.id) }
        var updated = event
        updated.revision = existing.revision + 1
        events[event.id] = updated
        return updated
    }

    public func softDeleteEvent(id: UUID, at deletedAt: Date) async throws -> BabyEvent {
        guard var existing = events[id] else { throw StorageError.eventNotFound(id) }
        existing.deletedAtUtc = deletedAt
        existing.updatedAtUtc = deletedAt
        existing.revision += 1
        events[id] = existing
        return existing
    }

    public func restoreEvent(id: UUID, at restoredAt: Date) async throws -> BabyEvent {
        guard var existing = events[id] else { throw StorageError.eventNotFound(id) }
        existing.deletedAtUtc = nil
        existing.updatedAtUtc = restoredAt
        existing.revision += 1
        events[id] = existing
        return existing
    }

    public func fetchActiveEvents(
        kind: EventKind?,
        from startDate: Date?,
        to endDate: Date?
    ) async throws -> [BabyEvent] {
        try await fetchActiveEvents(babyId: nil, kind: kind, from: startDate, to: endDate)
    }

    public func fetchActiveEvents(
        babyId: UUID?,
        kind: EventKind?,
        from startDate: Date?,
        to endDate: Date?
    ) async throws -> [BabyEvent] {
        events.values
            .filter { event in
                !event.isDeleted
                    && (babyId == nil || event.babyId == babyId)
                    && (kind == nil || event.kind == kind)
                    && (startDate == nil || event.occurredAtUtc >= startDate ?? .distantPast)
                    && (endDate == nil || event.occurredAtUtc <= endDate ?? .distantFuture)
            }
            .sorted { $0.occurredAtUtc > $1.occurredAtUtc }
    }

    public func fetchEvent(id: UUID, includeDeleted: Bool) async throws -> BabyEvent? {
        guard let event = events[id] else { return nil }
        return (includeDeleted || !event.isDeleted) ? event : nil
    }

    public func fetchEvent(byLegacySourceId legacySourceId: String, babyId: UUID) async throws -> BabyEvent? {
        events.values.first { $0.legacySourceId == legacySourceId && $0.babyId == babyId }
    }

    public func fetchLatestEvent(kind: EventKind) async throws -> BabyEvent? {
        try await fetchActiveEvents(kind: kind, from: nil, to: nil).first
    }

    public func fetchLatestBreastSide() async throws -> BreastSideMemory? {
        for event in try await fetchActiveEvents(kind: .feed, from: nil, to: nil) {
            if case .feed(let details) = event.payload, let side = details.breastSide {
                return BreastSideMemory(
                    side: side,
                    occurredAtUtc: event.occurredAtUtc,
                    enteredTimeZoneId: event.enteredTimeZoneId,
                    enteredUtcOffsetSeconds: event.enteredUtcOffsetSeconds
                )
            }
        }
        return nil
    }

    public func fetchActiveBaby() async throws -> BabyProfile {
        if let profile = babies[BabyProfile.defaultBabyId] { return profile }
        if let first = babies.values.first { return first }
        let fallback = BabyProfile(id: BabyProfile.defaultBabyId)
        babies[fallback.id] = fallback
        return fallback
    }

    public func fetchBabies() async throws -> [BabyProfile] {
        Array(babies.values).sorted { $0.createdAtUtc < $1.createdAtUtc }
    }

    public func saveBabyProfile(_ baby: BabyProfile) async throws -> BabyProfile {
        babies[baby.id] = baby
        return baby
    }

    public func fetchActiveSleepDraft() async throws -> ActiveSleepDraft? { activeSleepDraft }

    public func saveActiveSleepDraft(_ draft: ActiveSleepDraft) async throws {
        guard activeSleepDraft == nil else { throw StorageError.activeSleepAlreadyRunning }
        activeSleepDraft = draft
    }

    public func updateActiveSleepDraft(_ draft: ActiveSleepDraft) async throws {
        guard activeSleepDraft != nil else { throw StorageError.noActiveSleepDraft }
        activeSleepDraft = draft
    }

    public func clearActiveSleepDraft() async throws { activeSleepDraft = nil }

    public func commitActiveSleep(
        occurredAtUtc: Date? = nil,
        endedAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        guard let draft = activeSleepDraft else { throw StorageError.noActiveSleepDraft }
        let startInstant = occurredAtUtc ?? draft.startedAtUtc
        let event = BabyEvent(
            id: newEventId,
            babyId: draft.babyId,
            occurredAtUtc: startInstant,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
            payload: .sleep(SleepDetails(endedAtUtc: endedAtUtc, tags: draft.tags)),
            createdAtUtc: now,
            updatedAtUtc: now
        )
        events[event.id] = event
        activeSleepDraft = nil
        return event
    }

    public func fetchActiveFeedDraft() async throws -> ActiveFeedDraft? { activeFeedDraft }

    public func saveActiveFeedDraft(_ draft: ActiveFeedDraft) async throws {
        guard activeFeedDraft == nil else { throw StorageError.activeFeedAlreadyRunning }
        activeFeedDraft = draft
    }

    public func updateActiveFeedDraft(_ draft: ActiveFeedDraft) async throws {
        guard activeFeedDraft != nil else { throw StorageError.noActiveFeedDraft }
        activeFeedDraft = draft
    }

    public func clearActiveFeedDraft() async throws { activeFeedDraft = nil }

    public func commitActiveFeed(
        details: FeedDetails,
        occurredAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        guard let draft = activeFeedDraft else { throw StorageError.noActiveFeedDraft }
        let event = BabyEvent(
            id: newEventId,
            babyId: draft.babyId,
            occurredAtUtc: occurredAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            enteredUtcOffsetSeconds: draft.enteredUtcOffsetSeconds,
            payload: .feed(details),
            createdAtUtc: now,
            updatedAtUtc: now
        )
        events[event.id] = event
        activeFeedDraft = nil
        return event
    }

    public func loadPreferences() async throws -> UserPreferences { preferences }

    public func savePreferences(_ preferences: UserPreferences) async throws { self.preferences = preferences }

    public func fetchPendingOutboxOps() async throws -> [OutboxOp] { [] }

    public func clearOutboxOps() async throws {}

    public func fetchAllEvents(includeDeleted: Bool) async throws -> [BabyEvent] {
        events.values.filter { includeDeleted || !$0.isDeleted }.sorted { $0.occurredAtUtc > $1.occurredAtUtc }
    }

    public func fetchExistingLegacySourceIds(babyId: UUID) async throws -> Set<String> {
        Set(events.values.filter { $0.babyId == babyId }.compactMap(\.legacySourceId))
    }

    public func importBatchAtomically(
        events newEvents: [BabyEvent],
        careItems newItems: [CareItem],
        careEntries newEntries: [CareEntry],
        babyProfilePatch: BabyProfile?
    ) async throws -> ImportedBatchResult {
        if let patch = babyProfilePatch { babies[patch.id] = patch }
        for item in newItems { careItems[item.id] = item }
        for event in newEvents { events[event.id] = event }
        for entry in newEntries { careEntries[entry.id] = entry }
        return ImportedBatchResult(
            insertedEvents: newEvents.count,
            insertedCareItems: newItems.count,
            insertedCareEntries: newEntries.count
        )
    }

    public func replaceAllDataAtomically(
        babies newBabies: [BabyProfile],
        events newEvents: [BabyEvent],
        careItems newItems: [CareItem],
        careEntries newEntries: [CareEntry],
        preferences newPreferences: UserPreferences
    ) async throws {
        babies = Dictionary(uniqueKeysWithValues: newBabies.map { ($0.id, $0) })
        if babies.isEmpty {
            let fallback = BabyProfile(id: BabyProfile.defaultBabyId)
            babies[fallback.id] = fallback
        }
        events = Dictionary(uniqueKeysWithValues: newEvents.map { ($0.id, $0) })
        careItems = Dictionary(uniqueKeysWithValues: newItems.map { ($0.id, $0) })
        careEntries = Dictionary(uniqueKeysWithValues: newEntries.map { ($0.id, $0) })
        preferences = newPreferences
        activeSleepDraft = nil
        activeFeedDraft = nil
    }

    public func mergeBackupDataAtomically(
        babies newBabies: [BabyProfile],
        events newEvents: [BabyEvent],
        careItems newItems: [CareItem],
        careEntries newEntries: [CareEntry]
    ) async throws -> BackupMergeStats {
        for baby in newBabies { babies[baby.id] = baby }
        for item in newItems { careItems[item.id] = item }
        for event in newEvents { events[event.id] = event }
        for entry in newEntries { careEntries[entry.id] = entry }
        return BackupMergeStats(
            insertedBabies: newBabies.count,
            insertedEvents: newEvents.count,
            insertedCareItems: newItems.count,
            insertedCareEntries: newEntries.count
        )
    }

    public func eraseAllData() async throws {
        events.removeAll()
        careItems.removeAll()
        careEntries.removeAll()
        activeSleepDraft = nil
        activeFeedDraft = nil
        preferences = UserPreferences()
        let fallback = BabyProfile(id: BabyProfile.defaultBabyId)
        babies = [fallback.id: fallback]
    }

    public func schemaVersion() async throws -> Int { 3 }
}
