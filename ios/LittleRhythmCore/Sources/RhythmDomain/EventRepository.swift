import Foundation

/// Persistence errors surfaced by `EventRepository` and `CareRepository` implementations.
public enum StorageError: Error, Equatable, Sendable {
    case openFailed(String)
    case migrationFailed(version: Int, detail: String)
    case queryFailed(String)
    case eventNotFound(UUID)
    case activeSleepAlreadyRunning
    case noActiveSleepDraft
    case activeFeedAlreadyRunning
    case noActiveFeedDraft
    case babyNotFound(UUID)
    case careItemNotFound(UUID)
    case careEntryNotFound(UUID)
    case duplicateCareIdempotencyKey(String)
    case fileProtectionFailed(String)
    case backupExclusionFailed(String)
}

public struct BackupMergeStats: Equatable, Sendable {
    public let insertedBabies: Int
    public let updatedBabies: Int
    public let insertedEvents: Int
    public let updatedEvents: Int
    public let insertedCareItems: Int
    public let updatedCareItems: Int
    public let insertedCareEntries: Int
    public let updatedCareEntries: Int

    public init(
        insertedBabies: Int = 0,
        updatedBabies: Int = 0,
        insertedEvents: Int = 0,
        updatedEvents: Int = 0,
        insertedCareItems: Int = 0,
        updatedCareItems: Int = 0,
        insertedCareEntries: Int = 0,
        updatedCareEntries: Int = 0
    ) {
        self.insertedBabies = insertedBabies
        self.updatedBabies = updatedBabies
        self.insertedEvents = insertedEvents
        self.updatedEvents = updatedEvents
        self.insertedCareItems = insertedCareItems
        self.updatedCareItems = updatedCareItems
        self.insertedCareEntries = insertedCareEntries
        self.updatedCareEntries = updatedCareEntries
    }
}

public struct ImportedBatchResult: Equatable, Sendable {
    public let insertedEvents: Int
    public let duplicateEvents: Int
    public let insertedCareItems: Int
    public let insertedCareEntries: Int
    public let duplicateCareEntries: Int

    public init(
        insertedEvents: Int = 0,
        duplicateEvents: Int = 0,
        insertedCareItems: Int = 0,
        insertedCareEntries: Int = 0,
        duplicateCareEntries: Int = 0
    ) {
        self.insertedEvents = insertedEvents
        self.duplicateEvents = duplicateEvents
        self.insertedCareItems = insertedCareItems
        self.insertedCareEntries = insertedCareEntries
        self.duplicateCareEntries = duplicateCareEntries
    }
}

/// Abstract persistence contract separating UI/domain logic from SQLite (and future v1.1 sync).
public protocol EventRepository: Sendable {
    func saveNewEvent(_ event: BabyEvent) async throws
    func updateEvent(_ event: BabyEvent) async throws -> BabyEvent
    func softDeleteEvent(id: UUID, at deletedAt: Date) async throws -> BabyEvent
    func restoreEvent(id: UUID, at restoredAt: Date) async throws -> BabyEvent

    func fetchActiveEvents(
        kind: EventKind?,
        from startDate: Date?,
        to endDate: Date?
    ) async throws -> [BabyEvent]

    func fetchActiveEvents(
        babyId: UUID?,
        kind: EventKind?,
        from startDate: Date?,
        to endDate: Date?
    ) async throws -> [BabyEvent]

    func fetchEvent(id: UUID, includeDeleted: Bool) async throws -> BabyEvent?
    func fetchEvent(byLegacySourceId legacySourceId: String, babyId: UUID) async throws -> BabyEvent?
    func fetchLatestEvent(kind: EventKind) async throws -> BabyEvent?
    func fetchLatestBreastSide() async throws -> BreastSideMemory?

    func fetchActiveBaby() async throws -> BabyProfile
    func fetchBabies() async throws -> [BabyProfile]
    func saveBabyProfile(_ baby: BabyProfile) async throws -> BabyProfile

    func fetchActiveSleepDraft() async throws -> ActiveSleepDraft?
    func saveActiveSleepDraft(_ draft: ActiveSleepDraft) async throws
    func updateActiveSleepDraft(_ draft: ActiveSleepDraft) async throws
    func clearActiveSleepDraft() async throws
    func commitActiveSleep(
        occurredAtUtc: Date?,
        endedAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent

    func fetchActiveFeedDraft() async throws -> ActiveFeedDraft?
    func saveActiveFeedDraft(_ draft: ActiveFeedDraft) async throws
    func updateActiveFeedDraft(_ draft: ActiveFeedDraft) async throws
    func clearActiveFeedDraft() async throws
    func commitActiveFeed(
        details: FeedDetails,
        occurredAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent

    func loadPreferences() async throws -> UserPreferences
    func savePreferences(_ preferences: UserPreferences) async throws

    func fetchPendingOutboxOps() async throws -> [OutboxOp]
    func clearOutboxOps() async throws

    func fetchAllEvents(includeDeleted: Bool) async throws -> [BabyEvent]
    func fetchExistingLegacySourceIds(babyId: UUID) async throws -> Set<String>
    func importBatchAtomically(
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry],
        babyProfilePatch: BabyProfile?
    ) async throws -> ImportedBatchResult

    func replaceAllDataAtomically(
        babies: [BabyProfile],
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry],
        preferences: UserPreferences
    ) async throws

    func mergeBackupDataAtomically(
        babies: [BabyProfile],
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry]
    ) async throws -> BackupMergeStats

    func eraseAllData() async throws
    func schemaVersion() async throws -> Int
    func hasAppliedIntentOp(id: UUID) async throws -> Bool
    func markIntentOpApplied(id: UUID, at appliedAtUtc: Date) async throws

    func resumeRecentEventAsTimer(
        eventId: UUID,
        now: Date,
        monotonic: MonotonicSample?
    ) async throws -> ResumedTimerDraft

    func setResumedTimerGapIncluded(
        kind: ResumedTimerKind,
        includeGap: Bool,
        now: Date,
        monotonic: MonotonicSample?
    ) async throws -> ResumedTimerDraft

    func discardActiveFeedDraft(at now: Date) async throws -> BabyEvent?
    func discardActiveSleepDraft(at now: Date) async throws -> BabyEvent?

    /// Discards the running timer only if it is still `draftId`; returns whether it did.
    func discardActiveSleepDraft(ifId draftId: UUID, at now: Date) async throws -> Bool
    func discardActiveFeedDraft(ifId draftId: UUID, at now: Date) async throws -> Bool
}

extension EventRepository {
    public func commitActiveSleep(
        endedAtUtc: Date,
        newEventId: UUID,
        now: Date
    ) async throws -> BabyEvent {
        try await commitActiveSleep(
            occurredAtUtc: nil,
            endedAtUtc: endedAtUtc,
            newEventId: newEventId,
            now: now
        )
    }

    public func hasAppliedIntentOp(id: UUID) async throws -> Bool {
        _ = id
        return false
    }

    public func markIntentOpApplied(id: UUID, at appliedAtUtc: Date) async throws {
        _ = (id, appliedAtUtc)
    }

    public func resumeRecentEventAsTimer(
        eventId: UUID,
        now: Date,
        monotonic: MonotonicSample?
    ) async throws -> ResumedTimerDraft {
        _ = (now, monotonic)
        throw TimerResumeError.eventNotResumable(eventId)
    }

    public func setResumedTimerGapIncluded(
        kind: ResumedTimerKind,
        includeGap: Bool,
        now: Date,
        monotonic: MonotonicSample?
    ) async throws -> ResumedTimerDraft {
        _ = (includeGap, now, monotonic)
        throw TimerResumeError.noResumedTimerMeta(kind)
    }

    public func discardActiveFeedDraft(at now: Date) async throws -> BabyEvent? {
        _ = now
        try await clearActiveFeedDraft()
        return nil
    }

    public func discardActiveSleepDraft(at now: Date) async throws -> BabyEvent? {
        _ = now
        try await clearActiveSleepDraft()
        return nil
    }
}

/// Strictly private local-only repository contract for Nega i terapija.
public protocol CareRepository: Sendable {
    func fetchCareItems(babyId: UUID, includeArchived: Bool) async throws -> [CareItem]
    func fetchCareItem(id: UUID) async throws -> CareItem?
    func saveCareItem(_ item: CareItem) async throws -> CareItem
    func updateCareItem(_ item: CareItem) async throws -> CareItem

    func fetchCareEntries(
        babyId: UUID,
        itemId: UUID?,
        from startDate: Date?,
        to endDate: Date?,
        includeDeleted: Bool
    ) async throws -> [CareEntry]
    func fetchCareEntry(id: UUID, includeDeleted: Bool) async throws -> CareEntry?
    func fetchLatestCareEntry(babyId: UUID, itemId: UUID) async throws -> CareEntry?
    func saveCareEntry(_ entry: CareEntry) async throws -> CareEntry
    func updateCareEntry(_ entry: CareEntry) async throws -> CareEntry
    func softDeleteCareEntry(id: UUID, at deletedAt: Date) async throws -> CareEntry
    func restoreCareEntry(id: UUID, at restoredAt: Date) async throws -> CareEntry
}
