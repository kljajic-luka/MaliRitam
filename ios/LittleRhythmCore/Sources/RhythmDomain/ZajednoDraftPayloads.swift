import Foundation

/// Outbox envelope for active timer drafts (`active_sleep_draft` / `active_feed_draft`) carrying LWW metadata
/// without adding SQLite DDL columns (`ADR-040`).
public struct ZajednoDraftOutboxEnvelope<Draft: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    public let draftId: UUID
    public let babyId: UUID
    public let draft: Draft?
    public let isActive: Bool
    public let updatedAtUtc: Date
    public let revision: Int
    public let originDeviceId: String?

    public init(
        draftId: UUID,
        babyId: UUID,
        draft: Draft?,
        isActive: Bool,
        updatedAtUtc: Date,
        revision: Int,
        originDeviceId: String?
    ) {
        self.draftId = draftId
        self.babyId = babyId
        self.draft = draft
        self.isActive = isActive
        self.updatedAtUtc = updatedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
    }
}

/// Shared running sleep draft payload (strips device-local monotonic boot anchors).
public struct ZajednoSleepDraftPayload: Equatable, Codable, Sendable {
    public let draftId: UUID
    public let sharedBabyId: UUID
    public let isActive: Bool
    public let startedAtUtc: Date?
    public let enteredTimeZoneId: String?
    public let enteredUtcOffsetSeconds: Int?
    public let tags: [SleepTag]
    public let createdAtUtc: Date?
    public let updatedAtUtc: Date
    public let revision: Int
    public let originDeviceId: String?

    public init(
        draftId: UUID,
        sharedBabyId: UUID,
        isActive: Bool,
        startedAtUtc: Date?,
        enteredTimeZoneId: String?,
        enteredUtcOffsetSeconds: Int?,
        tags: [SleepTag] = [],
        createdAtUtc: Date?,
        updatedAtUtc: Date,
        revision: Int,
        originDeviceId: String?
    ) {
        self.draftId = draftId
        self.sharedBabyId = sharedBabyId
        self.isActive = isActive
        self.startedAtUtc = startedAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.tags = tags
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
    }

    public func toActiveSleepDraft(localBabyId: UUID) -> ActiveSleepDraft? {
        guard isActive,
            let startedAtUtc,
            let enteredTimeZoneId,
            let enteredUtcOffsetSeconds,
            let createdAtUtc
        else {
            return nil
        }
        return ActiveSleepDraft(
            id: draftId,
            babyId: localBabyId,
            startedAtUtc: startedAtUtc,
            enteredTimeZoneId: enteredTimeZoneId,
            enteredUtcOffsetSeconds: enteredUtcOffsetSeconds,
            tags: tags,
            createdAtUtc: createdAtUtc,
            bootSessionId: nil,
            startedMonotonicSeconds: nil
        )
    }
}

/// Shared running breastfeeding draft payload (strips device-local monotonic boot anchors).
public struct ZajednoFeedDraftPayload: Equatable, Codable, Sendable {
    public let draftId: UUID
    public let sharedBabyId: UUID
    public let isActive: Bool
    public let startedAtUtc: Date?
    public let enteredTimeZoneId: String?
    public let enteredUtcOffsetSeconds: Int?
    public let activeSide: BreastSide?
    public let isPaused: Bool
    public let lastResumedAtUtc: Date?
    public let leftAccumulatedSeconds: Int
    public let rightAccumulatedSeconds: Int
    public let createdAtUtc: Date?
    public let updatedAtUtc: Date
    public let revision: Int
    public let originDeviceId: String?

    public init(
        draftId: UUID,
        sharedBabyId: UUID,
        isActive: Bool,
        startedAtUtc: Date?,
        enteredTimeZoneId: String?,
        enteredUtcOffsetSeconds: Int?,
        activeSide: BreastSide?,
        isPaused: Bool,
        lastResumedAtUtc: Date?,
        leftAccumulatedSeconds: Int,
        rightAccumulatedSeconds: Int,
        createdAtUtc: Date?,
        updatedAtUtc: Date,
        revision: Int,
        originDeviceId: String?
    ) {
        self.draftId = draftId
        self.sharedBabyId = sharedBabyId
        self.isActive = isActive
        self.startedAtUtc = startedAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.activeSide = activeSide
        self.isPaused = isPaused
        self.lastResumedAtUtc = lastResumedAtUtc
        self.leftAccumulatedSeconds = leftAccumulatedSeconds
        self.rightAccumulatedSeconds = rightAccumulatedSeconds
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
    }

    public func toActiveFeedDraft(localBabyId: UUID) -> ActiveFeedDraft? {
        guard isActive,
            let startedAtUtc,
            let enteredTimeZoneId,
            let enteredUtcOffsetSeconds,
            let activeSide,
            let createdAtUtc
        else {
            return nil
        }
        return ActiveFeedDraft(
            id: draftId,
            babyId: localBabyId,
            startedAtUtc: startedAtUtc,
            enteredTimeZoneId: enteredTimeZoneId,
            enteredUtcOffsetSeconds: enteredUtcOffsetSeconds,
            activeSide: activeSide,
            isPaused: isPaused,
            lastResumedAtUtc: lastResumedAtUtc,
            leftAccumulatedSeconds: leftAccumulatedSeconds,
            rightAccumulatedSeconds: rightAccumulatedSeconds,
            createdAtUtc: createdAtUtc,
            bootSessionId: nil,
            lastResumedMonotonicSeconds: nil
        )
    }
}
