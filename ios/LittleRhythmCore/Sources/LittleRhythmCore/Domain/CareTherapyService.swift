import Foundation

/// Strictly private, local-only service for `Nega i terapija` records.
/// Never shared with widgets, Shift Handoff, Family Postcard, or checkup exports.
public actor CareTherapyService {
    private let repository: any CareRepository
    private let eventRepository: (any EventRepository)?
    private let clock: any Clock
    private let validator: CareValidator

    public init(
        repository: any CareRepository,
        eventRepository: (any EventRepository)? = nil,
        clock: any Clock = SystemClock(),
        validator: CareValidator = CareValidator()
    ) {
        self.repository = repository
        self.eventRepository = eventRepository
        self.clock = clock
        self.validator = validator
    }

    public static func templateDraft(
        for key: CareTemplateKey,
        locale: AppLocale
    ) -> (name: String, category: CareCategory, actionVerb: CareActionVerb) {
        switch (key, locale) {
        case (.vitaminD, .srLatn):
            return ("Vitamin D", .supplement, .giving)
        case (.vitaminD, .en):
            return ("Vitamin D", .supplement, .giving)
        case (.diaperCream, .srLatn):
            return ("Pelenska krema", .skinCare, .applying)
        case (.diaperCream, .en):
            return ("Diaper cream", .skinCare, .applying)
        case (.salineNose, .srLatn):
            return ("Fiziološki za nos", .drops, .applying)
        case (.salineNose, .en):
            return ("Saline nasal drops", .drops, .applying)
        }
    }

    // MARK: - Items

    public func fetchItems(babyId: UUID? = nil, includeArchived: Bool = false) async throws -> [CareItem] {
        let resolvedBabyId = try await resolveBabyId(babyId)
        return try await repository.fetchCareItems(babyId: resolvedBabyId, includeArchived: includeArchived)
    }

    @discardableResult
    public func createItem(
        babyId: UUID? = nil,
        name: String,
        category: CareCategory? = nil,
        actionVerb: CareActionVerb = .giving,
        pediatricianNote: String? = nil,
        isPinned: Bool = true,
        templateKey: CareTemplateKey? = nil
    ) async throws -> CareItem {
        let resolvedBabyId = try await resolveBabyId(babyId)
        let validated = try validator.validateItem(name: name, pediatricianNote: pediatricianNote)
        let now = clock.now

        let item = CareItem(
            id: UUID(),
            babyId: resolvedBabyId,
            name: validated.name,
            category: category,
            actionVerb: actionVerb,
            pediatricianNote: validated.pediatricianNote,
            isPinned: isPinned,
            isArchived: false,
            templateKey: templateKey,
            createdAtUtc: now,
            updatedAtUtc: now,
            revision: 1
        )
        return try await repository.saveCareItem(item)
    }

    @discardableResult
    public func updateItem(_ item: CareItem) async throws -> CareItem {
        let validated = try validator.validateItem(name: item.name, pediatricianNote: item.pediatricianNote)
        var copy = item
        copy.name = validated.name
        copy.pediatricianNote = validated.pediatricianNote
        copy.updatedAtUtc = clock.now
        return try await repository.updateCareItem(copy)
    }

    @discardableResult
    public func setPinned(_ itemId: UUID, isPinned: Bool) async throws -> CareItem {
        guard var item = try await repository.fetchCareItem(id: itemId) else {
            throw StorageError.careItemNotFound(itemId)
        }
        item.isPinned = isPinned
        item.updatedAtUtc = clock.now
        return try await repository.updateCareItem(item)
    }

    @discardableResult
    public func setArchived(_ itemId: UUID, isArchived: Bool) async throws -> CareItem {
        guard var item = try await repository.fetchCareItem(id: itemId) else {
            throw StorageError.careItemNotFound(itemId)
        }
        item.isArchived = isArchived
        if isArchived {
            item.isPinned = false
        }
        item.updatedAtUtc = clock.now
        return try await repository.updateCareItem(item)
    }

    // MARK: - Entries

    @discardableResult
    public func logEntry(
        itemId: UUID,
        offset: QuickTimeOffset = .now,
        loggedByName: String? = nil,
        note: String? = nil,
        bypassDuplicateGuard: Bool = false,
        idempotencyKey: String? = nil
    ) async throws -> CareEntry {
        guard let item = try await repository.fetchCareItem(id: itemId) else {
            throw StorageError.careItemNotFound(itemId)
        }

        let now = clock.now
        let tz = clock.timeZone
        let recordedAt = offset.resolve(relativeTo: now)
        let latestForItem = try await repository.fetchLatestCareEntry(babyId: item.babyId, itemId: item.id)

        let validated = try validator.validateEntry(
            recordedAtUtc: recordedAt,
            enteredTimeZoneId: tz.identifier,
            loggedByName: loggedByName,
            note: note,
            lastEntryForItem: latestForItem,
            bypassDuplicateGuard: bypassDuplicateGuard,
            now: now
        )

        let entry = CareEntry(
            id: UUID(),
            babyId: item.babyId,
            itemId: item.id,
            itemNameSnapshot: item.name,
            categorySnapshot: item.category,
            actionVerb: item.actionVerb,
            recordedAtUtc: recordedAt,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: recordedAt),
            loggedByName: validated.loggedByName,
            note: validated.note,
            idempotencyKey: idempotencyKey ?? UUID().uuidString,
            createdAtUtc: now,
            updatedAtUtc: now,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: nil,
            legacySourceId: nil
        )
        return try await repository.saveCareEntry(entry)
    }

    @discardableResult
    public func editEntry(
        id: UUID,
        recordedAtUtc: Date,
        loggedByName: String?,
        note: String?
    ) async throws -> CareEntry {
        guard var existing = try await repository.fetchCareEntry(id: id, includeDeleted: false) else {
            throw StorageError.careEntryNotFound(id)
        }
        let now = clock.now
        let validated = try validator.validateEntry(
            recordedAtUtc: recordedAtUtc,
            enteredTimeZoneId: existing.enteredTimeZoneId,
            loggedByName: loggedByName,
            note: note,
            lastEntryForItem: nil,
            bypassDuplicateGuard: true,
            now: now
        )
        existing.recordedAtUtc = recordedAtUtc
        if let tz = TimeZone(identifier: existing.enteredTimeZoneId) {
            existing.enteredUtcOffsetSeconds = tz.secondsFromGMT(for: recordedAtUtc)
        }
        existing.loggedByName = validated.loggedByName
        existing.note = validated.note
        existing.updatedAtUtc = now
        return try await repository.updateCareEntry(existing)
    }

    @discardableResult
    public func softDeleteEntry(id: UUID) async throws -> CareEntry {
        try await repository.softDeleteCareEntry(id: id, at: clock.now)
    }

    @discardableResult
    public func restoreEntry(id: UUID) async throws -> CareEntry {
        try await repository.restoreCareEntry(id: id, at: clock.now)
    }

    public func fetchEntries(
        babyId: UUID? = nil,
        itemId: UUID? = nil,
        from: Date? = nil,
        to: Date? = nil
    ) async throws -> [CareEntry] {
        let resolvedBabyId = try await resolveBabyId(babyId)
        return try await repository.fetchCareEntries(
            babyId: resolvedBabyId,
            itemId: itemId,
            from: from,
            to: to,
            includeDeleted: false
        )
    }

    public func latestEntry(forItemId itemId: UUID) async throws -> CareEntry? {
        guard let item = try await repository.fetchCareItem(id: itemId) else {
            return nil
        }
        return try await repository.fetchLatestCareEntry(babyId: item.babyId, itemId: item.id)
    }

    private func resolveBabyId(_ explicit: UUID?) async throws -> UUID {
        if let explicit {
            return explicit
        }
        if let eventRepository {
            let prefs = try await eventRepository.loadPreferences()
            return prefs.activeBabyId
        }
        return BabyProfile.defaultBabyId
    }
}
