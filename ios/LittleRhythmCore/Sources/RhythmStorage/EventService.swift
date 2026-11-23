import Foundation
import RhythmContent
import RhythmDomain
import RhythmSharedBridge

/// Coordinated domain service orchestrating validation, double-tap protection,
/// persistence, active timers, snapshots, widget projection, and exports.
public actor EventService {
    private let repository: any EventRepository
    private let clock: any Clock
    private let validator: EventValidator
    private var doubleTapGuard: DoubleTapGuard
    private let widgetProjectionStore: WidgetProjectionStore?
    private let entitlementService: any EntitlementProviding
    private let syncEngine: any SyncEngine

    public init(
        repository: any EventRepository,
        clock: any Clock = SystemClock(),
        validator: EventValidator = EventValidator(),
        doubleTapWindowSeconds: TimeInterval = 2.5,
        widgetProjectionStore: WidgetProjectionStore? = nil,
        entitlementService: any EntitlementProviding = FreeCoreEntitlementService(),
        syncEngine: any SyncEngine = LocalOnlySyncEngine()
    ) {
        self.repository = repository
        self.clock = clock
        self.validator = validator
        self.doubleTapGuard = DoubleTapGuard(windowSeconds: doubleTapWindowSeconds)
        self.widgetProjectionStore = widgetProjectionStore
        self.entitlementService = entitlementService
        self.syncEngine = syncEngine
    }

    // MARK: - Logging Actions

    @discardableResult
    public func logFeed(
        offset: QuickTimeOffset = .now,
        details: FeedDetails = FeedDetails()
    ) async throws -> BabyEvent {
        let now = clock.now
        let tz = clock.timeZone
        let occurredAt = offset.resolve(relativeTo: now)
        let sanitizedPayload = try validator.sanitizePayloadNotes(.feed(details))

        try validator.validateNewEvent(
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz.identifier,
            payload: sanitizedPayload,
            now: now
        )

        let fp = DoubleTapGuard.fingerprint(offset: offset, payload: sanitizedPayload)
        try doubleTapGuard.checkAndRecord(fingerprint: fp, at: now)

        let prefs = try await repository.loadPreferences()
        let event = BabyEvent(
            id: UUID(),
            babyId: prefs.activeBabyId,
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: occurredAt),
            payload: sanitizedPayload,
            createdAtUtc: now,
            updatedAtUtc: now,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: prefs.installDeviceId,
            legacySourceId: nil
        )
        try await repository.saveNewEvent(event)
        try? await syncWidgetProjection()
        return event
    }

    @discardableResult
    public func logDiaper(
        offset: QuickTimeOffset = .now,
        details: DiaperDetails = DiaperDetails()
    ) async throws -> BabyEvent {
        let now = clock.now
        let tz = clock.timeZone
        let occurredAt = offset.resolve(relativeTo: now)
        let sanitizedPayload = try validator.sanitizePayloadNotes(.diaper(details))

        try validator.validateNewEvent(
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz.identifier,
            payload: sanitizedPayload,
            now: now
        )

        let fp = DoubleTapGuard.fingerprint(offset: offset, payload: sanitizedPayload)
        try doubleTapGuard.checkAndRecord(fingerprint: fp, at: now)

        let prefs = try await repository.loadPreferences()
        let event = BabyEvent(
            id: UUID(),
            babyId: prefs.activeBabyId,
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: occurredAt),
            payload: sanitizedPayload,
            createdAtUtc: now,
            updatedAtUtc: now,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: prefs.installDeviceId,
            legacySourceId: nil
        )
        try await repository.saveNewEvent(event)
        try? await syncWidgetProjection()
        return event
    }

    @discardableResult
    public func logCompletedSleep(
        startedAtUtc: Date,
        endedAtUtc: Date,
        timeZone: TimeZone? = nil,
        tags: [SleepTag] = [],
        note: String? = nil
    ) async throws -> BabyEvent {
        let now = clock.now
        let tz = timeZone ?? clock.timeZone
        let sanitizedPayload = try validator.sanitizePayloadNotes(
            .sleep(SleepDetails(endedAtUtc: endedAtUtc, tags: tags, note: note))
        )

        try validator.validateNewEvent(
            occurredAtUtc: startedAtUtc,
            enteredTimeZoneId: tz.identifier,
            payload: sanitizedPayload,
            now: now
        )

        let fp = DoubleTapGuard.sleepFingerprint(startedAtUtc: startedAtUtc, endedAtUtc: endedAtUtc)
        try doubleTapGuard.checkAndRecord(fingerprint: fp, at: now)

        let prefs = try await repository.loadPreferences()
        let event = BabyEvent(
            id: UUID(),
            babyId: prefs.activeBabyId,
            occurredAtUtc: startedAtUtc,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: startedAtUtc),
            payload: sanitizedPayload,
            createdAtUtc: now,
            updatedAtUtc: now,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: prefs.installDeviceId,
            legacySourceId: nil
        )
        try await repository.saveNewEvent(event)
        try? await syncWidgetProjection()
        return event
    }

    @discardableResult
    public func logTummyTime(
        offset: QuickTimeOffset = .now,
        details: TummyTimeDetails = TummyTimeDetails()
    ) async throws -> BabyEvent {
        let now = clock.now
        let tz = clock.timeZone
        let occurredAt = offset.resolve(relativeTo: now)
        let sanitizedPayload = try validator.sanitizePayloadNotes(.tummyTime(details))

        try validator.validateNewEvent(
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz.identifier,
            payload: sanitizedPayload,
            now: now
        )

        let fp = DoubleTapGuard.fingerprint(offset: offset, payload: sanitizedPayload)
        try doubleTapGuard.checkAndRecord(fingerprint: fp, at: now)

        let prefs = try await repository.loadPreferences()
        let event = BabyEvent(
            id: UUID(),
            babyId: prefs.activeBabyId,
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: occurredAt),
            payload: sanitizedPayload,
            createdAtUtc: now,
            updatedAtUtc: now,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: prefs.installDeviceId,
            legacySourceId: nil
        )
        try await repository.saveNewEvent(event)
        try? await syncWidgetProjection()
        return event
    }

    // MARK: - Persistent Local Sleep Timer

    @discardableResult
    public func startSleepTimer(
        startedAtUtc: Date? = nil,
        tags: [SleepTag] = []
    ) async throws -> ActiveSleepDraft {
        let now = clock.now
        let tz = clock.timeZone
        let startInstant = startedAtUtc ?? now

        try validator.validateSleepStart(startInstant, enteredTimeZoneId: tz.identifier, now: now)
        let prefs = try await repository.loadPreferences()

        let draft = ActiveSleepDraft(
            id: UUID(),
            babyId: prefs.activeBabyId,
            startedAtUtc: startInstant,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: startInstant),
            tags: tags,
            createdAtUtc: now
        )
        try await repository.saveActiveSleepDraft(draft)
        return draft
    }

    @discardableResult
    public func updateActiveSleepDraft(
        startedAtUtc: Date,
        tags: [SleepTag]
    ) async throws -> ActiveSleepDraft {
        let now = clock.now
        guard var draft = try await repository.fetchActiveSleepDraft() else {
            throw StorageError.noActiveSleepDraft
        }
        try validator.validateSleepStart(startedAtUtc, enteredTimeZoneId: draft.enteredTimeZoneId, now: now)
        draft.startedAtUtc = startedAtUtc
        draft.tags = tags
        if let tz = TimeZone(identifier: draft.enteredTimeZoneId) {
            draft.enteredUtcOffsetSeconds = tz.secondsFromGMT(for: startedAtUtc)
        }
        try await repository.updateActiveSleepDraft(draft)
        return draft
    }

    @discardableResult
    public func stopSleepTimer(endedAtUtc: Date? = nil, note: String? = nil) async throws -> BabyEvent {
        let now = clock.now
        let endInstant = endedAtUtc ?? now

        guard let draft = try await repository.fetchActiveSleepDraft() else {
            throw StorageError.noActiveSleepDraft
        }

        let cleanNote = try validator.sanitizeNote(note)
        try validator.validateNewEvent(
            occurredAtUtc: draft.startedAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            payload: .sleep(SleepDetails(endedAtUtc: endInstant, tags: draft.tags, note: cleanNote)),
            now: now
        )

        var saved = try await repository.commitActiveSleep(
            endedAtUtc: endInstant,
            newEventId: UUID(),
            now: now
        )
        if cleanNote != nil {
            if case var .sleep(details) = saved.payload {
                details.note = cleanNote
                saved.payload = .sleep(details)
                saved = try await repository.updateEvent(saved)
            }
        }
        try? await syncWidgetProjection()
        return saved
    }

    public func discardSleepTimer() async throws {
        try await repository.clearActiveSleepDraft()
    }

    // MARK: - Persistent Local Dual-Side Breastfeeding Timer

    @discardableResult
    public func startFeedTimer(
        side: BreastSide = .left,
        startedAtUtc: Date? = nil
    ) async throws -> ActiveFeedDraft {
        let now = clock.now
        let tz = clock.timeZone
        let startInstant = startedAtUtc ?? now

        try validator.validateFeedStart(startInstant, enteredTimeZoneId: tz.identifier, now: now)
        let prefs = try await repository.loadPreferences()
        let activeSide: BreastSide = (side == .right) ? .right : .left

        let draft = ActiveFeedDraft(
            id: UUID(),
            babyId: prefs.activeBabyId,
            startedAtUtc: startInstant,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: startInstant),
            activeSide: activeSide,
            isPaused: false,
            lastResumedAtUtc: startInstant,
            leftAccumulatedSeconds: 0,
            rightAccumulatedSeconds: 0,
            createdAtUtc: now
        )
        try await repository.saveActiveFeedDraft(draft)
        return draft
    }

    @discardableResult
    public func switchFeedTimerSide(to side: BreastSide) async throws -> ActiveFeedDraft {
        let now = clock.now
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            throw StorageError.noActiveFeedDraft
        }
        let updated = draft.switchingSide(to: side, at: now)
        try await repository.updateActiveFeedDraft(updated)
        return updated
    }

    @discardableResult
    public func togglePauseFeedTimer() async throws -> ActiveFeedDraft {
        let now = clock.now
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            throw StorageError.noActiveFeedDraft
        }
        let updated = draft.isPaused ? draft.resuming(at: now) : draft.pausing(at: now)
        try await repository.updateActiveFeedDraft(updated)
        return updated
    }

    @discardableResult
    public func stopFeedTimer(note: String? = nil) async throws -> BabyEvent {
        let now = clock.now
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            throw StorageError.noActiveFeedDraft
        }

        let settled = draft.pausing(at: now)
        let counts = settled.elapsedSeconds(at: now)
        let resolvedSide = settled.resolvedBreastSide()
        let cleanNote = try validator.sanitizeNote(note)

        let details = FeedDetails(
            method: .breast,
            breastSide: resolvedSide,
            leftDurationSeconds: counts.left,
            rightDurationSeconds: counts.right,
            endedAtUtc: now,
            bottleContent: nil,
            volumeMl: nil,
            note: cleanNote
        )

        try validator.validateNewEvent(
            occurredAtUtc: draft.startedAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            payload: .feed(details),
            now: now
        )

        let event = try await repository.commitActiveFeed(
            details: details,
            occurredAtUtc: draft.startedAtUtc,
            newEventId: UUID(),
            now: now
        )
        try? await syncWidgetProjection()
        return event
    }

    public func discardFeedTimer() async throws {
        try await repository.clearActiveFeedDraft()
    }

    // MARK: - Edit / Delete / Undo

    @discardableResult
    public func editEvent(
        id: UUID,
        occurredAtUtc: Date,
        payload: EventPayload,
        enteredTimeZoneId: String? = nil,
        enteredUtcOffsetSeconds: Int? = nil
    ) async throws -> BabyEvent {
        let now = clock.now
        guard var existing = try await repository.fetchEvent(id: id, includeDeleted: false) else {
            throw StorageError.eventNotFound(id)
        }

        let targetTzId = enteredTimeZoneId ?? existing.enteredTimeZoneId
        let targetOffset: Int
        if let enteredUtcOffsetSeconds {
            targetOffset = enteredUtcOffsetSeconds
        } else if let tz = TimeZone(identifier: targetTzId) {
            targetOffset = tz.secondsFromGMT(for: occurredAtUtc)
        } else {
            targetOffset = existing.enteredUtcOffsetSeconds
        }

        let sanitizedPayload = try validator.sanitizePayloadNotes(payload)
        try validator.validateNewEvent(
            occurredAtUtc: occurredAtUtc,
            enteredTimeZoneId: targetTzId,
            payload: sanitizedPayload,
            now: now
        )

        existing.occurredAtUtc = occurredAtUtc
        existing.enteredTimeZoneId = targetTzId
        existing.enteredUtcOffsetSeconds = targetOffset
        existing.payload = sanitizedPayload
        existing.updatedAtUtc = now

        let updated = try await repository.updateEvent(existing)
        try? await syncWidgetProjection()
        return updated
    }

    @discardableResult
    public func deleteEvent(id: UUID) async throws -> BabyEvent {
        let deleted = try await repository.softDeleteEvent(id: id, at: clock.now)
        try? await syncWidgetProjection()
        return deleted
    }

    @discardableResult
    public func undoDeleteEvent(id: UUID) async throws -> BabyEvent {
        let restored = try await repository.restoreEvent(id: id, at: clock.now)
        try? await syncWidgetProjection()
        return restored
    }

    // MARK: - Baby Profile

    public func fetchBabyProfile() async throws -> BabyProfile {
        try await repository.fetchActiveBaby()
    }

    @discardableResult
    public func saveBabyProfile(_ profile: BabyProfile) async throws -> BabyProfile {
        let now = clock.now
        var validated = try validator.validateBabyProfile(profile, now: now, timeZone: clock.timeZone)
        validated.updatedAtUtc = now
        let saved = try await repository.saveBabyProfile(validated)

        var prefs = try await repository.loadPreferences()
        if prefs.activeBabyId == saved.id && prefs.optionalBabyNickname != saved.nickname {
            prefs.optionalBabyNickname = saved.nickname
            try await repository.savePreferences(prefs)
        }
        return saved
    }

    // MARK: - Reads, Snapshots & Export

    public func fetchHistory(kind: EventKind? = nil) async throws -> [BabyEvent] {
        let prefs = try await repository.loadPreferences()
        return try await repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: kind, from: nil, to: nil)
    }

    public func homeSnapshot() async throws -> HomeSnapshot {
        let prefs = try await repository.loadPreferences()
        async let eventsTask = repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)
        async let sleepDraftTask = repository.fetchActiveSleepDraft()
        async let feedDraftTask = repository.fetchActiveFeedDraft()
        let (events, sleepDraft, feedDraft) = try await (eventsTask, sleepDraftTask, feedDraftTask)
        return HomeSnapshot.build(
            events: events,
            activeSleep: sleepDraft,
            activeFeed: feedDraft,
            now: clock.now,
            timeZone: clock.timeZone
        )
    }

    public func shiftHandoffSnapshot() async throws -> ShiftHandoffSnapshot {
        let prefs = try await repository.loadPreferences()
        async let eventsTask = repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)
        async let sleepDraftTask = repository.fetchActiveSleepDraft()
        async let feedDraftTask = repository.fetchActiveFeedDraft()
        let (events, sleepDraft, feedDraft) = try await (eventsTask, sleepDraftTask, feedDraftTask)
        return ShiftHandoffSnapshot.build(
            events: events,
            activeSleep: sleepDraft,
            activeFeed: feedDraft,
            now: clock.now
        )
    }

    public func checkupSnapshot(range: CheckupRange) async throws -> CheckupSnapshot {
        let prefs = try await repository.loadPreferences()
        let events = try await repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)
        return CheckupSnapshot.build(
            events: events,
            range: range,
            now: clock.now,
            timeZone: clock.timeZone
        )
    }

    public func familyPostcardSnapshot() async throws -> FamilyPostcardSnapshot {
        let prefs = try await repository.loadPreferences()
        async let eventsTask = repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)
        async let sleepDraftTask = repository.fetchActiveSleepDraft()
        let (events, sleepDraft) = try await (eventsTask, sleepDraftTask)
        return FamilyPostcardSnapshot.build(
            events: events,
            activeSleep: sleepDraft,
            now: clock.now
        )
    }

    public func reportData(range: CheckupRange) async throws -> CheckupReportData {
        let prefs = try await repository.loadPreferences()
        async let eventsTask = repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)
        async let babyTask = repository.fetchActiveBaby()
        let (events, baby) = try await (eventsTask, babyTask)
        return ReportDataBuilder.buildCheckupReport(
            events: events,
            baby: baby,
            range: range,
            now: clock.now,
            timeZone: clock.timeZone
        )
    }

    public func entitlementSnapshot() async -> EntitlementSnapshot {
        await entitlementService.currentSnapshot()
    }

    public func syncWidgetProjection() async throws {
        guard let widgetProjectionStore else { return }
        let prefs = try await repository.loadPreferences()
        if !prefs.homeWidgetEnabled {
            try await widgetProjectionStore.purge()
            return
        }
        let home = try await homeSnapshot()
        let projection = WidgetProjectionStore.buildProjection(
            from: home,
            babyId: prefs.activeBabyId,
            locale: prefs.preferredLocale,
            now: clock.now
        )
        try await widgetProjectionStore.write(projection)
    }

    public func exportCSV(range: CheckupRange? = nil) async throws -> CSVExportResult {
        async let prefsTask = repository.loadPreferences()
        async let babyTask = repository.fetchActiveBaby()
        let (prefs, baby) = try await (prefsTask, babyTask)
        let allEvents = try await repository.fetchActiveEvents(babyId: prefs.activeBabyId, kind: nil, from: nil, to: nil)

        let eventsToExport: [BabyEvent]
        if let range {
            let checkup = CheckupSnapshot.build(
                events: allEvents,
                range: range,
                now: clock.now,
                timeZone: clock.timeZone
            )
            eventsToExport = checkup.groups.flatMap(\.events)
        } else {
            eventsToExport = allEvents
        }

        return CSVExporter.export(
            events: eventsToExport,
            exportedAt: clock.now,
            timeZone: clock.timeZone,
            locale: prefs.preferredLocale,
            volumeUnit: baby.volumeUnit
        )
    }

    public func eraseAllData() async throws {
        try await repository.eraseAllData()
        try? await widgetProjectionStore?.purge()
        try? await syncEngine.resetLocalSyncState()
    }

    public func loadPreferences() async throws -> UserPreferences {
        try await repository.loadPreferences()
    }

    public func savePreferences(_ preferences: UserPreferences) async throws {
        var sanitized = preferences
        sanitized.optionalBabyNickname = try validator.sanitizeNickname(preferences.optionalBabyNickname)
        try await repository.savePreferences(sanitized)

        var baby = try await repository.fetchActiveBaby()
        if baby.id == sanitized.activeBabyId && baby.nickname != sanitized.optionalBabyNickname {
            baby.nickname = sanitized.optionalBabyNickname
            baby.updatedAtUtc = clock.now
            _ = try await repository.saveBabyProfile(baby)
        }

        try? await syncWidgetProjection()
    }
}
