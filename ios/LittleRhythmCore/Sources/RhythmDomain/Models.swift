import Foundation

/// The four observation categories supported in v2.
public enum EventKind: String, Codable, CaseIterable, Sendable {
    case feed
    case diaper
    case sleep
    case tummyTime = "tummy_time"
}

/// Feeding method (optional when logging a feed).
public enum FeedMethod: String, Codable, CaseIterable, Sendable {
    case breast
    case bottle
}

/// Breastfeeding side (optional when method is `.breast`).
public enum BreastSide: String, Codable, CaseIterable, Sendable {
    case left
    case right
    case both
}

/// Optional contents of a bottle feed.
public enum BottleContent: String, Codable, CaseIterable, Sendable {
    case breastMilk = "breast_milk"
    case formula
}

/// Optional sleep context tags (strictly factual, non-evaluative).
public enum SleepTag: String, Codable, CaseIterable, Hashable, Sendable {
    case crib
    case contact
    case stroller
    case activeTwitchy = "active_twitchy"
}

/// Observed diaper state (optional when logging a diaper).
public enum DiaperType: String, Codable, CaseIterable, Sendable {
    case wet
    case dirty
    case both
}

/// Optional non-diagnostic stool appearance observation tag.
public enum StoolNote: String, Codable, CaseIterable, Sendable {
    case mustard
    case yellowGreen = "yellow_green"
    case seedy
    case brown
}

/// User-selected display unit for bottle volume (canonical storage remains milliliters).
public enum VolumeUnit: String, Codable, CaseIterable, Sendable {
    case ml
    case oz

    public static let mlPerFluidOunce: Double = 29.5735295625

    public static func mlToOz(_ ml: Int) -> Double {
        Double(ml) / mlPerFluidOunce
    }

    public static func ozToMl(_ oz: Double) -> Int {
        Int((oz * mlPerFluidOunce).rounded())
    }
}

/// Feeding focus preference on BabyProfile.
public enum FeedingMode: String, Codable, CaseIterable, Sendable {
    case breastfeeding
    case formula
    case combo
}

/// Broad educational developmental stage windows for Rhythm & Science context (0–12m).
public enum DevelopmentalStage: String, Codable, CaseIterable, Sendable {
    case month1 = "month_1"
    case circadianBridge = "circadian_bridge"
    case steadyRhythm = "steady_rhythm"

    /// Resolves stage from `manualStage` override, or from `birthDateIso` (`YYYY-MM-DD`) in `timeZone`.
    public static func resolve(
        birthDateIso: String?,
        manualStage: DevelopmentalStage?,
        now: Date,
        timeZone: TimeZone
    ) -> DevelopmentalStage? {
        if let manualStage {
            return manualStage
        }
        guard let birthDateIso else { return nil }
        let trimmed = birthDateIso.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let birthDate = parseIsoCalendarDate(trimmed, in: timeZone) else {
            return nil
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let birthDayStart = calendar.startOfDay(for: birthDate)
        let nowDayStart = calendar.startOfDay(for: now)
        guard let days = calendar.dateComponents([.day], from: birthDayStart, to: nowDayStart).day,
            days >= 0
        else {
            return nil
        }

        if days < 77 {
            return .month1
        } else if days < 214 {
            return .circadianBridge
        } else {
            return .steadyRhythm
        }
    }

    public static func parseIsoCalendarDate(_ raw: String, in timeZone: TimeZone) -> Date? {
        let parts = raw.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
            parts[0].count == 4,
            parts[1].count == 2,
            parts[2].count == 2,
            let year = Int(parts[0]),
            let month = Int(parts[1]),
            let day = Int(parts[2]),
            (1...12).contains(month),
            (1...31).contains(day)
        else {
            return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var comps = DateComponents()
        comps.timeZone = timeZone
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = 12
        comps.minute = 0
        comps.second = 0
        guard let candidate = calendar.date(from: comps) else { return nil }
        let verify = calendar.dateComponents([.year, .month, .day], from: candidate)
        guard verify.year == year, verify.month == month, verify.day == day else {
            return nil
        }
        return candidate
    }
}

/// Local baby profile supporting optional nickname, optional birthdate, and unit preferences.
public struct BabyProfile: Identifiable, Equatable, Codable, Sendable {
    public static let defaultBabyId = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))

    public let id: UUID
    public var nickname: String?
    public var birthDateIso: String?
    public var manualStage: DevelopmentalStage?
    public var feedingMode: FeedingMode
    public var volumeUnit: VolumeUnit
    public let createdAtUtc: Date
    public var updatedAtUtc: Date
    public var archivedAtUtc: Date?

    public init(
        id: UUID = BabyProfile.defaultBabyId,
        nickname: String? = nil,
        birthDateIso: String? = nil,
        manualStage: DevelopmentalStage? = nil,
        feedingMode: FeedingMode = .combo,
        volumeUnit: VolumeUnit = .ml,
        createdAtUtc: Date = Date(),
        updatedAtUtc: Date = Date(),
        archivedAtUtc: Date? = nil
    ) {
        self.id = id
        self.nickname = nickname
        self.birthDateIso = birthDateIso
        self.manualStage = manualStage
        self.feedingMode = feedingMode
        self.volumeUnit = volumeUnit
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.archivedAtUtc = archivedAtUtc
    }
}

/// Optional structured details for a feeding observation.
public struct FeedDetails: Equatable, Codable, Sendable {
    public var method: FeedMethod?
    public var breastSide: BreastSide?
    public var leftDurationSeconds: Int?
    public var rightDurationSeconds: Int?
    public var endedAtUtc: Date?
    public var bottleContent: BottleContent?
    public var volumeMl: Int?
    public var note: String?

    public init(
        method: FeedMethod? = nil,
        breastSide: BreastSide? = nil,
        leftDurationSeconds: Int? = nil,
        rightDurationSeconds: Int? = nil,
        endedAtUtc: Date? = nil,
        bottleContent: BottleContent? = nil,
        volumeMl: Int? = nil,
        note: String? = nil
    ) {
        self.method = method
        self.breastSide = breastSide
        self.leftDurationSeconds = leftDurationSeconds
        self.rightDurationSeconds = rightDurationSeconds
        self.endedAtUtc = endedAtUtc
        self.bottleContent = bottleContent
        self.volumeMl = volumeMl
        self.note = note
    }
}

/// Optional structured details for a diaper observation.
public struct DiaperDetails: Equatable, Codable, Sendable {
    public var diaperType: DiaperType?
    public var stoolNote: StoolNote?
    public var note: String?

    public init(
        diaperType: DiaperType? = nil,
        stoolNote: StoolNote? = nil,
        note: String? = nil
    ) {
        self.diaperType = diaperType
        self.stoolNote = stoolNote
        self.note = note
    }
}

/// Completed sleep interval endpoint (start instant lives on `BabyEvent.occurredAtUtc`).
public struct SleepDetails: Equatable, Codable, Sendable {
    public var endedAtUtc: Date
    public var tags: [SleepTag]
    public var note: String?

    public init(
        endedAtUtc: Date,
        tags: [SleepTag] = [],
        note: String? = nil
    ) {
        self.endedAtUtc = endedAtUtc
        self.tags = tags
        self.note = note
    }

    private enum CodingKeys: String, CodingKey {
        case endedAtUtc
        case tags
        case note
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.endedAtUtc = try container.decode(Date.self, forKey: .endedAtUtc)
        self.tags = try container.decodeIfPresent([SleepTag].self, forKey: .tags) ?? []
        self.note = try container.decodeIfPresent(String.self, forKey: .note)
    }
}

/// Optional structured details for a tummy time motor-play observation.
public struct TummyTimeDetails: Equatable, Codable, Sendable {
    public var durationMinutes: Int
    public var note: String?

    public init(durationMinutes: Int = 3, note: String? = nil) {
        self.durationMinutes = durationMinutes
        self.note = note
    }
}

/// Typed payload discriminated by `EventKind`.
public enum EventPayload: Equatable, Codable, Sendable {
    case feed(FeedDetails)
    case diaper(DiaperDetails)
    case sleep(SleepDetails)
    case tummyTime(TummyTimeDetails)

    public var kind: EventKind {
        switch self {
        case .feed:
            return .feed
        case .diaper:
            return .diaper
        case .sleep:
            return .sleep
        case .tummyTime:
            return .tummyTime
        }
    }
}

/// A recorded infant care observation with baby binding and import/sync metadata.
public struct BabyEvent: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var babyId: UUID
    public var occurredAtUtc: Date
    public var enteredTimeZoneId: String
    public var enteredUtcOffsetSeconds: Int
    public var payload: EventPayload
    public let createdAtUtc: Date
    public var updatedAtUtc: Date
    public var deletedAtUtc: Date?
    public var revision: Int
    public var originDeviceId: String?
    public var legacySourceId: String?

    public init(
        id: UUID = UUID(),
        babyId: UUID = BabyProfile.defaultBabyId,
        occurredAtUtc: Date,
        enteredTimeZoneId: String,
        enteredUtcOffsetSeconds: Int,
        payload: EventPayload,
        createdAtUtc: Date,
        updatedAtUtc: Date,
        deletedAtUtc: Date? = nil,
        revision: Int = 1,
        originDeviceId: String? = nil,
        legacySourceId: String? = nil
    ) {
        self.id = id
        self.babyId = babyId
        self.occurredAtUtc = occurredAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.payload = payload
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.deletedAtUtc = deletedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
        self.legacySourceId = legacySourceId
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case babyId
        case occurredAtUtc
        case enteredTimeZoneId
        case enteredUtcOffsetSeconds
        case payload
        case createdAtUtc
        case updatedAtUtc
        case deletedAtUtc
        case revision
        case originDeviceId
        case legacySourceId
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.babyId = try container.decodeIfPresent(UUID.self, forKey: .babyId) ?? BabyProfile.defaultBabyId
        self.occurredAtUtc = try container.decode(Date.self, forKey: .occurredAtUtc)
        self.enteredTimeZoneId = try container.decode(String.self, forKey: .enteredTimeZoneId)
        self.enteredUtcOffsetSeconds = try container.decode(Int.self, forKey: .enteredUtcOffsetSeconds)
        self.payload = try container.decode(EventPayload.self, forKey: .payload)
        self.createdAtUtc = try container.decode(Date.self, forKey: .createdAtUtc)
        self.updatedAtUtc = try container.decode(Date.self, forKey: .updatedAtUtc)
        self.deletedAtUtc = try container.decodeIfPresent(Date.self, forKey: .deletedAtUtc)
        self.revision = try container.decodeIfPresent(Int.self, forKey: .revision) ?? 1
        self.originDeviceId = try container.decodeIfPresent(String.self, forKey: .originDeviceId)
        self.legacySourceId = try container.decodeIfPresent(String.self, forKey: .legacySourceId)
    }

    public var kind: EventKind {
        payload.kind
    }

    public var isDeleted: Bool {
        deletedAtUtc != nil
    }

    public var sleepDurationSeconds: TimeInterval? {
        guard case .sleep(let details) = payload else {
            return nil
        }
        return details.endedAtUtc.timeIntervalSince(occurredAtUtc)
    }
}

/// Persisted local start anchor for an in-progress sleep timer.
public struct ActiveSleepDraft: Equatable, Codable, Sendable {
    public let id: UUID
    public var babyId: UUID
    public var startedAtUtc: Date
    public var enteredTimeZoneId: String
    public var enteredUtcOffsetSeconds: Int
    public var tags: [SleepTag]
    public let createdAtUtc: Date
    public var bootSessionId: String?
    public var startedMonotonicSeconds: Double?

    public init(
        id: UUID = UUID(),
        babyId: UUID = BabyProfile.defaultBabyId,
        startedAtUtc: Date,
        enteredTimeZoneId: String,
        enteredUtcOffsetSeconds: Int,
        tags: [SleepTag] = [],
        createdAtUtc: Date,
        bootSessionId: String? = nil,
        startedMonotonicSeconds: Double? = nil
    ) {
        self.id = id
        self.babyId = babyId
        self.startedAtUtc = startedAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.tags = tags
        self.createdAtUtc = createdAtUtc
        self.bootSessionId = bootSessionId
        self.startedMonotonicSeconds = startedMonotonicSeconds
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case babyId
        case startedAtUtc
        case enteredTimeZoneId
        case enteredUtcOffsetSeconds
        case tags
        case createdAtUtc
        case bootSessionId
        case startedMonotonicSeconds
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.babyId = try container.decodeIfPresent(UUID.self, forKey: .babyId) ?? BabyProfile.defaultBabyId
        self.startedAtUtc = try container.decode(Date.self, forKey: .startedAtUtc)
        self.enteredTimeZoneId = try container.decode(String.self, forKey: .enteredTimeZoneId)
        self.enteredUtcOffsetSeconds = try container.decode(Int.self, forKey: .enteredUtcOffsetSeconds)
        self.tags = try container.decodeIfPresent([SleepTag].self, forKey: .tags) ?? []
        self.createdAtUtc = try container.decode(Date.self, forKey: .createdAtUtc)
        self.bootSessionId = try container.decodeIfPresent(String.self, forKey: .bootSessionId)
        self.startedMonotonicSeconds = try container.decodeIfPresent(Double.self, forKey: .startedMonotonicSeconds)
    }
}

/// Persisted local state for a live dual-side breastfeeding timer.
public struct ActiveFeedDraft: Equatable, Codable, Sendable {
    public let id: UUID
    public var babyId: UUID
    public var startedAtUtc: Date
    public var enteredTimeZoneId: String
    public var enteredUtcOffsetSeconds: Int
    public var activeSide: BreastSide
    public var isPaused: Bool
    public var lastResumedAtUtc: Date?
    public var leftAccumulatedSeconds: Int
    public var rightAccumulatedSeconds: Int
    public let createdAtUtc: Date
    public var bootSessionId: String?
    public var lastResumedMonotonicSeconds: Double?

    public init(
        id: UUID = UUID(),
        babyId: UUID = BabyProfile.defaultBabyId,
        startedAtUtc: Date,
        enteredTimeZoneId: String,
        enteredUtcOffsetSeconds: Int,
        activeSide: BreastSide = .left,
        isPaused: Bool = false,
        lastResumedAtUtc: Date? = nil,
        leftAccumulatedSeconds: Int = 0,
        rightAccumulatedSeconds: Int = 0,
        createdAtUtc: Date,
        bootSessionId: String? = nil,
        lastResumedMonotonicSeconds: Double? = nil
    ) {
        self.id = id
        self.babyId = babyId
        self.startedAtUtc = startedAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.activeSide = (activeSide == .right) ? .right : .left
        self.isPaused = isPaused
        self.lastResumedAtUtc = isPaused ? nil : (lastResumedAtUtc ?? startedAtUtc)
        self.leftAccumulatedSeconds = max(0, leftAccumulatedSeconds)
        self.rightAccumulatedSeconds = max(0, rightAccumulatedSeconds)
        self.createdAtUtc = createdAtUtc
        self.bootSessionId = bootSessionId
        self.lastResumedMonotonicSeconds = isPaused ? nil : lastResumedMonotonicSeconds
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case babyId
        case startedAtUtc
        case enteredTimeZoneId
        case enteredUtcOffsetSeconds
        case activeSide
        case isPaused
        case lastResumedAtUtc
        case leftAccumulatedSeconds
        case rightAccumulatedSeconds
        case createdAtUtc
        case bootSessionId
        case lastResumedMonotonicSeconds
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(UUID.self, forKey: .id)
        self.babyId = try container.decodeIfPresent(UUID.self, forKey: .babyId) ?? BabyProfile.defaultBabyId
        self.startedAtUtc = try container.decode(Date.self, forKey: .startedAtUtc)
        self.enteredTimeZoneId = try container.decode(String.self, forKey: .enteredTimeZoneId)
        self.enteredUtcOffsetSeconds = try container.decode(Int.self, forKey: .enteredUtcOffsetSeconds)
        let decodedSide = try container.decode(BreastSide.self, forKey: .activeSide)
        self.activeSide = (decodedSide == .right) ? .right : .left
        self.isPaused = try container.decode(Bool.self, forKey: .isPaused)
        let decodedResumed = try container.decodeIfPresent(Date.self, forKey: .lastResumedAtUtc)
        self.lastResumedAtUtc = self.isPaused ? nil : (decodedResumed ?? self.startedAtUtc)
        self.leftAccumulatedSeconds = max(
            0, try container.decodeIfPresent(Int.self, forKey: .leftAccumulatedSeconds) ?? 0)
        self.rightAccumulatedSeconds = max(
            0, try container.decodeIfPresent(Int.self, forKey: .rightAccumulatedSeconds) ?? 0)
        self.createdAtUtc = try container.decode(Date.self, forKey: .createdAtUtc)
        self.bootSessionId = try container.decodeIfPresent(String.self, forKey: .bootSessionId)
        let decodedMono = try container.decodeIfPresent(Double.self, forKey: .lastResumedMonotonicSeconds)
        self.lastResumedMonotonicSeconds = self.isPaused ? nil : decodedMono
    }
}

// MARK: - Private Nega i terapija Models (Strictly Local-Only)

public enum CareCategory: String, Codable, CaseIterable, Sendable {
    case skinCare = "skin_care"
    case drops
    case supplement
    case medication
    case other
}

public enum CareActionVerb: String, Codable, CaseIterable, Sendable {
    case giving
    case applying
}

public enum CareTemplateKey: String, Codable, CaseIterable, Sendable {
    case vitaminD = "vitamin_d"
    case diaperCream = "diaper_cream"
    case salineNose = "saline_nose"
}

public struct CareItem: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var babyId: UUID
    public var name: String
    public var category: CareCategory?
    public var actionVerb: CareActionVerb
    public var pediatricianNote: String?
    public var isPinned: Bool
    public var isArchived: Bool
    public var templateKey: CareTemplateKey?
    public let createdAtUtc: Date
    public var updatedAtUtc: Date
    public var revision: Int

    public init(
        id: UUID = UUID(),
        babyId: UUID = BabyProfile.defaultBabyId,
        name: String,
        category: CareCategory? = nil,
        actionVerb: CareActionVerb = .giving,
        pediatricianNote: String? = nil,
        isPinned: Bool = true,
        isArchived: Bool = false,
        templateKey: CareTemplateKey? = nil,
        createdAtUtc: Date,
        updatedAtUtc: Date,
        revision: Int = 1
    ) {
        self.id = id
        self.babyId = babyId
        self.name = name
        self.category = category
        self.actionVerb = actionVerb
        self.pediatricianNote = pediatricianNote
        self.isPinned = isPinned
        self.isArchived = isArchived
        self.templateKey = templateKey
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.revision = revision
    }
}

public struct CareEntry: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var babyId: UUID
    public var itemId: UUID
    public var itemNameSnapshot: String
    public var categorySnapshot: CareCategory?
    public var actionVerb: CareActionVerb
    public var recordedAtUtc: Date
    public var enteredTimeZoneId: String
    public var enteredUtcOffsetSeconds: Int
    public var loggedByName: String?
    public var note: String?
    public let idempotencyKey: String
    public let createdAtUtc: Date
    public var updatedAtUtc: Date
    public var deletedAtUtc: Date?
    public var revision: Int
    public var originDeviceId: String?
    public var legacySourceId: String?

    public init(
        id: UUID = UUID(),
        babyId: UUID = BabyProfile.defaultBabyId,
        itemId: UUID,
        itemNameSnapshot: String,
        categorySnapshot: CareCategory? = nil,
        actionVerb: CareActionVerb,
        recordedAtUtc: Date,
        enteredTimeZoneId: String,
        enteredUtcOffsetSeconds: Int,
        loggedByName: String? = nil,
        note: String? = nil,
        idempotencyKey: String = UUID().uuidString,
        createdAtUtc: Date,
        updatedAtUtc: Date,
        deletedAtUtc: Date? = nil,
        revision: Int = 1,
        originDeviceId: String? = nil,
        legacySourceId: String? = nil
    ) {
        self.id = id
        self.babyId = babyId
        self.itemId = itemId
        self.itemNameSnapshot = itemNameSnapshot
        self.categorySnapshot = categorySnapshot
        self.actionVerb = actionVerb
        self.recordedAtUtc = recordedAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.loggedByName = loggedByName
        self.note = note
        self.idempotencyKey = idempotencyKey
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.deletedAtUtc = deletedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
        self.legacySourceId = legacySourceId
    }

    public var isDeleted: Bool {
        deletedAtUtc != nil
    }
}

/// Quick relative time offset options in 3 A.M. capture sheets.
public enum QuickTimeOffset: Equatable, Sendable {
    case now
    case minutesAgo(Int)
    case custom(Date)

    public func resolve(relativeTo now: Date) -> Date {
        switch self {
        case .now:
            return now
        case .minutesAgo(let minutes):
            return now.addingTimeInterval(-TimeInterval(max(0, minutes) * 60))
        case .custom(let date):
            return date
        }
    }
}

/// User-selected appearance preference.
public enum ThemePreference: String, Codable, CaseIterable, Sendable {
    case system
    case day
    case night
}

/// Effective visual theme after resolving system mode and optional night hours.
public enum ResolvedTheme: String, Codable, Sendable {
    case day
    case night
}

/// Supported UI & formatting locales.
public enum AppLocale: String, Codable, CaseIterable, Sendable {
    case srLatn = "sr-Latn"
    case en = "en"
}

/// Local-only user preferences persisted alongside the store (backward-compatible v1 -> v2).
public struct UserPreferences: Equatable, Codable, Sendable {
    public var hasCompletedOnboarding: Bool
    public var themePreference: ThemePreference
    public var autoNightHoursEnabled: Bool
    public var hapticsEnabled: Bool
    public var momNotesEnabled: Bool
    public var sleepLiveActivityEnabled: Bool
    public var optionalBabyNickname: String?
    public var includeNicknameInHandoffShare: Bool
    public var preferredLocale: AppLocale

    // v2 fields
    public var feedLiveActivityEnabled: Bool
    public var homeWidgetEnabled: Bool
    public var brainInsightsEnabled: Bool
    public var showTummyTimeOnHome: Bool
    public var activeBabyId: UUID
    public var optionalCaregiverName: String?
    public var installDeviceId: String?
    public var lastBackupExportedAtUtc: Date?
    public var hasDismissedHomeFeedbackPrompt: Bool
    public var feedbackFeatureUsage: FeedbackFeatureUsage
    public var lastBottleVolumeMl: Double?
    public var uxFrictionTracker: UXFrictionTracker
    public var lastReviewPromptedDayEpoch: Int?
    public var lastReviewPromptedVersion: String?
    public var feedTimestampAnchor: FeedTimestampAnchor
    public var manualTimeStepMinutes: Int
    public var resumedFeedMeta: ResumedTimerSessionMeta?
    public var resumedSleepMeta: ResumedTimerSessionMeta?
    public var hasPlayedFirstLogSettle: Bool
    public var hasSeenFeedPadHint: Bool
    public var hasSeenRitamConceptCHint: Bool
    public var quickThemeOverride: QuickThemeOverride?
    public var backupReminderDismissedAtUtc: Date?
    public var weeklyChangeCardState: WeeklyChangeCardState
    public var zajednoAlerts: ZajednoAlertPreferences
    public var lastBottleContent: BottleContent?
    public var lastComboFeedMethod: FeedMethod?
    public var lastTummyTimeMinutes: Int?
    public var lastCheckupRange: CheckupRange?
    public var lastPostcardFormat: RitamExportFormat?
    public var stickerIncludeCounts: Bool?
    public var postcardIncludeCounts: Bool?
    public var postcardIncludeNickname: Bool?

    /// `Founder Decision #23`: new installs (and erase resets) start with automatic Night hours (`21:00–06:29`).
    public static let newInstallAutoNightHoursEnabled = true
    /// Decode fallback for saved payloads without the key: keep the pre-`FD #23` behaviour (off) so no existing
    /// install or older backup silently flips. Never change this to follow `newInstallAutoNightHoursEnabled`.
    public static let legacyAutoNightHoursEnabled = false

    public static let defaultBottleVolumeMl: Double = 90
    public static let minBottleVolumeMl: Double = 10
    public static let maxBottleVolumeMl: Double = 350

    public static func clampedBottleVolumeMl(_ raw: Double) -> Double {
        min(max(raw, minBottleVolumeMl), maxBottleVolumeMl)
    }

    public static func clampedManualTimeStepMinutes(_ raw: Int) -> Int {
        BackfillScrubberMath.clampedStepMinutes(raw)
    }

    public var effectiveDefaultBottleVolumeMl: Double {
        guard let lastBottleVolumeMl else { return Self.defaultBottleVolumeMl }
        return Self.clampedBottleVolumeMl(lastBottleVolumeMl)
    }

    /// Returns a copy with transient resumed-timer metadata and temporary theme overrides stripped for backups.
    public func strippedForBackup() -> UserPreferences {
        var copy = self
        copy.resumedFeedMeta = nil
        copy.resumedSleepMeta = nil
        copy.quickThemeOverride = nil
        copy.zajednoAlerts = ZajednoAlertPreferences()
        copy.lastCheckupRange = nil
        copy.lastPostcardFormat = nil
        copy.stickerIncludeCounts = nil
        copy.postcardIncludeCounts = nil
        copy.postcardIncludeNickname = nil
        return copy
    }

    public init(
        hasCompletedOnboarding: Bool = false,
        themePreference: ThemePreference = .system,
        autoNightHoursEnabled: Bool = UserPreferences.newInstallAutoNightHoursEnabled,
        hapticsEnabled: Bool = true,
        momNotesEnabled: Bool = true,
        sleepLiveActivityEnabled: Bool = false,
        optionalBabyNickname: String? = nil,
        includeNicknameInHandoffShare: Bool = false,
        preferredLocale: AppLocale = .srLatn,
        feedLiveActivityEnabled: Bool = false,
        homeWidgetEnabled: Bool = false,
        brainInsightsEnabled: Bool = true,
        showTummyTimeOnHome: Bool = true,
        activeBabyId: UUID = BabyProfile.defaultBabyId,
        optionalCaregiverName: String? = nil,
        installDeviceId: String? = nil,
        lastBackupExportedAtUtc: Date? = nil,
        hasDismissedHomeFeedbackPrompt: Bool = false,
        feedbackFeatureUsage: FeedbackFeatureUsage = FeedbackFeatureUsage(),
        lastBottleVolumeMl: Double? = nil,
        uxFrictionTracker: UXFrictionTracker = UXFrictionTracker(),
        lastReviewPromptedDayEpoch: Int? = nil,
        lastReviewPromptedVersion: String? = nil,
        feedTimestampAnchor: FeedTimestampAnchor = .start,
        manualTimeStepMinutes: Int = 5,
        resumedFeedMeta: ResumedTimerSessionMeta? = nil,
        resumedSleepMeta: ResumedTimerSessionMeta? = nil,
        hasPlayedFirstLogSettle: Bool = false,
        hasSeenFeedPadHint: Bool = false,
        hasSeenRitamConceptCHint: Bool = false,
        quickThemeOverride: QuickThemeOverride? = nil,
        backupReminderDismissedAtUtc: Date? = nil,
        weeklyChangeCardState: WeeklyChangeCardState = WeeklyChangeCardState(),
        zajednoAlerts: ZajednoAlertPreferences = ZajednoAlertPreferences(),
        lastBottleContent: BottleContent? = nil,
        lastComboFeedMethod: FeedMethod? = nil,
        lastTummyTimeMinutes: Int? = nil,
        lastCheckupRange: CheckupRange? = nil,
        lastPostcardFormat: RitamExportFormat? = nil,
        stickerIncludeCounts: Bool? = nil,
        postcardIncludeCounts: Bool? = nil,
        postcardIncludeNickname: Bool? = nil
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.themePreference = themePreference
        self.autoNightHoursEnabled = autoNightHoursEnabled
        self.hapticsEnabled = hapticsEnabled
        self.momNotesEnabled = momNotesEnabled
        self.sleepLiveActivityEnabled = sleepLiveActivityEnabled
        self.optionalBabyNickname = optionalBabyNickname
        self.includeNicknameInHandoffShare = includeNicknameInHandoffShare
        self.preferredLocale = preferredLocale
        self.feedLiveActivityEnabled = feedLiveActivityEnabled
        self.homeWidgetEnabled = homeWidgetEnabled
        self.brainInsightsEnabled = brainInsightsEnabled
        self.showTummyTimeOnHome = showTummyTimeOnHome
        self.activeBabyId = activeBabyId
        self.optionalCaregiverName = optionalCaregiverName
        self.installDeviceId = installDeviceId
        self.lastBackupExportedAtUtc = lastBackupExportedAtUtc
        self.hasDismissedHomeFeedbackPrompt = hasDismissedHomeFeedbackPrompt
        self.feedbackFeatureUsage = feedbackFeatureUsage
        self.lastBottleVolumeMl = lastBottleVolumeMl.map(Self.clampedBottleVolumeMl)
        self.uxFrictionTracker = uxFrictionTracker
        self.lastReviewPromptedDayEpoch = lastReviewPromptedDayEpoch
        self.lastReviewPromptedVersion = lastReviewPromptedVersion
        self.feedTimestampAnchor = feedTimestampAnchor
        self.manualTimeStepMinutes = Self.clampedManualTimeStepMinutes(manualTimeStepMinutes)
        self.resumedFeedMeta = resumedFeedMeta
        self.resumedSleepMeta = resumedSleepMeta
        self.hasPlayedFirstLogSettle = hasPlayedFirstLogSettle
        self.hasSeenFeedPadHint = hasSeenFeedPadHint
        self.hasSeenRitamConceptCHint = hasSeenRitamConceptCHint
        self.quickThemeOverride = quickThemeOverride
        self.backupReminderDismissedAtUtc = backupReminderDismissedAtUtc
        self.weeklyChangeCardState = weeklyChangeCardState
        self.zajednoAlerts = zajednoAlerts
        self.lastBottleContent = lastBottleContent
        self.lastComboFeedMethod = lastComboFeedMethod
        self.lastTummyTimeMinutes = lastTummyTimeMinutes.map { max(1, min($0, 240)) }
        self.lastCheckupRange = lastCheckupRange
        self.lastPostcardFormat = lastPostcardFormat
        self.stickerIncludeCounts = stickerIncludeCounts
        self.postcardIncludeCounts = postcardIncludeCounts
        self.postcardIncludeNickname = postcardIncludeNickname
    }

    private enum CodingKeys: String, CodingKey {
        case hasCompletedOnboarding
        case themePreference
        case autoNightHoursEnabled
        case hapticsEnabled
        case momNotesEnabled
        case sleepLiveActivityEnabled
        case optionalBabyNickname
        case includeNicknameInHandoffShare
        case preferredLocale
        case feedLiveActivityEnabled
        case homeWidgetEnabled
        case brainInsightsEnabled
        case showTummyTimeOnHome
        case activeBabyId
        case optionalCaregiverName
        case installDeviceId
        case lastBackupExportedAtUtc
        case hasDismissedHomeFeedbackPrompt
        case feedbackFeatureUsage
        case lastBottleVolumeMl
        case uxFrictionTracker
        case lastReviewPromptedDayEpoch
        case lastReviewPromptedVersion
        case feedTimestampAnchor
        case manualTimeStepMinutes
        case resumedFeedMeta
        case resumedSleepMeta
        case hasPlayedFirstLogSettle
        case hasSeenFeedPadHint
        case hasSeenRitamConceptCHint
        case quickThemeOverride
        case backupReminderDismissedAtUtc
        case weeklyChangeCardState
        case zajednoAlerts
        case lastBottleContent
        case lastComboFeedMethod
        case lastTummyTimeMinutes
        case lastCheckupRange
        case lastPostcardFormat
        case stickerIncludeCounts
        case postcardIncludeCounts
        case postcardIncludeNickname
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? false
        self.themePreference = try c.decodeIfPresent(ThemePreference.self, forKey: .themePreference) ?? .system
        self.autoNightHoursEnabled =
            try c.decodeIfPresent(Bool.self, forKey: .autoNightHoursEnabled) ?? Self.legacyAutoNightHoursEnabled
        self.hapticsEnabled = try c.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? true
        self.momNotesEnabled = try c.decodeIfPresent(Bool.self, forKey: .momNotesEnabled) ?? true
        self.sleepLiveActivityEnabled = try c.decodeIfPresent(Bool.self, forKey: .sleepLiveActivityEnabled) ?? false
        self.optionalBabyNickname = try c.decodeIfPresent(String.self, forKey: .optionalBabyNickname)
        self.includeNicknameInHandoffShare =
            try c.decodeIfPresent(Bool.self, forKey: .includeNicknameInHandoffShare) ?? false
        self.preferredLocale = try c.decodeIfPresent(AppLocale.self, forKey: .preferredLocale) ?? .srLatn
        self.feedLiveActivityEnabled = try c.decodeIfPresent(Bool.self, forKey: .feedLiveActivityEnabled) ?? false
        self.homeWidgetEnabled = try c.decodeIfPresent(Bool.self, forKey: .homeWidgetEnabled) ?? false
        self.brainInsightsEnabled = try c.decodeIfPresent(Bool.self, forKey: .brainInsightsEnabled) ?? true
        self.showTummyTimeOnHome = try c.decodeIfPresent(Bool.self, forKey: .showTummyTimeOnHome) ?? true
        self.activeBabyId = try c.decodeIfPresent(UUID.self, forKey: .activeBabyId) ?? BabyProfile.defaultBabyId
        self.optionalCaregiverName = try c.decodeIfPresent(String.self, forKey: .optionalCaregiverName)
        self.installDeviceId = try c.decodeIfPresent(String.self, forKey: .installDeviceId)
        self.lastBackupExportedAtUtc = try c.decodeIfPresent(Date.self, forKey: .lastBackupExportedAtUtc)
        self.hasDismissedHomeFeedbackPrompt =
            try c.decodeIfPresent(Bool.self, forKey: .hasDismissedHomeFeedbackPrompt) ?? false
        self.feedbackFeatureUsage =
            try c.decodeIfPresent(FeedbackFeatureUsage.self, forKey: .feedbackFeatureUsage)
            ?? FeedbackFeatureUsage()
        self.lastBottleVolumeMl = (try c.decodeIfPresent(Double.self, forKey: .lastBottleVolumeMl))
            .map(Self.clampedBottleVolumeMl)
        self.uxFrictionTracker =
            try c.decodeIfPresent(UXFrictionTracker.self, forKey: .uxFrictionTracker)
            ?? UXFrictionTracker()
        self.lastReviewPromptedDayEpoch = try c.decodeIfPresent(Int.self, forKey: .lastReviewPromptedDayEpoch)
        self.lastReviewPromptedVersion = try c.decodeIfPresent(String.self, forKey: .lastReviewPromptedVersion)
        self.feedTimestampAnchor =
            try c.decodeIfPresent(FeedTimestampAnchor.self, forKey: .feedTimestampAnchor) ?? .start
        let rawStep = try c.decodeIfPresent(Int.self, forKey: .manualTimeStepMinutes) ?? 5
        self.manualTimeStepMinutes = Self.clampedManualTimeStepMinutes(rawStep)
        self.resumedFeedMeta = try c.decodeIfPresent(ResumedTimerSessionMeta.self, forKey: .resumedFeedMeta)
        self.resumedSleepMeta = try c.decodeIfPresent(ResumedTimerSessionMeta.self, forKey: .resumedSleepMeta)
        self.hasPlayedFirstLogSettle = try c.decodeIfPresent(Bool.self, forKey: .hasPlayedFirstLogSettle) ?? false
        self.hasSeenFeedPadHint =
            try c.decodeIfPresent(Bool.self, forKey: .hasSeenFeedPadHint) ?? self.hasCompletedOnboarding
        self.hasSeenRitamConceptCHint = try c.decodeIfPresent(Bool.self, forKey: .hasSeenRitamConceptCHint) ?? false
        self.quickThemeOverride = try c.decodeIfPresent(QuickThemeOverride.self, forKey: .quickThemeOverride)
        self.backupReminderDismissedAtUtc = try c.decodeIfPresent(Date.self, forKey: .backupReminderDismissedAtUtc)
        self.weeklyChangeCardState =
            try c.decodeIfPresent(WeeklyChangeCardState.self, forKey: .weeklyChangeCardState)
            ?? WeeklyChangeCardState()
        self.zajednoAlerts =
            try c.decodeIfPresent(ZajednoAlertPreferences.self, forKey: .zajednoAlerts)
            ?? ZajednoAlertPreferences()
        self.lastBottleContent = try c.decodeIfPresent(BottleContent.self, forKey: .lastBottleContent)
        self.lastComboFeedMethod = try c.decodeIfPresent(FeedMethod.self, forKey: .lastComboFeedMethod)
        self.lastTummyTimeMinutes = (try c.decodeIfPresent(Int.self, forKey: .lastTummyTimeMinutes))
            .map { max(1, min($0, 240)) }
        self.lastCheckupRange = try c.decodeIfPresent(CheckupRange.self, forKey: .lastCheckupRange)
        self.lastPostcardFormat = try c.decodeIfPresent(RitamExportFormat.self, forKey: .lastPostcardFormat)
        self.stickerIncludeCounts = try c.decodeIfPresent(Bool.self, forKey: .stickerIncludeCounts)
        self.postcardIncludeCounts = try c.decodeIfPresent(Bool.self, forKey: .postcardIncludeCounts)
        self.postcardIncludeNickname = try c.decodeIfPresent(Bool.self, forKey: .postcardIncludeNickname)
    }
}

/// Strictly allowlisted 7-field projection shared to Home Screen Widgets when opted in.
/// Zero baby nickname, zero notes, zero stool/sleep tags, zero Nega i terapija.
public struct WidgetProjection: Equatable, Codable, Sendable {
    public let locale: AppLocale
    public let babyId: UUID
    public let lastFeedUtc: Date?
    public let lastDiaperUtc: Date?
    public let lastCompletedSleepStartUtc: Date?
    public let lastCompletedSleepEndUtc: Date?
    public let updatedAtUtc: Date
    /// R8b (`ADR-036`): start of the running sleep, so the widget can show "Spava 0:42 · od 13:20".
    /// Every field below is optional, so a pre-R8b `WidgetProjection.json` still decodes.
    public let activeSleepStartedAtUtc: Date?
    /// Local midnight (in the writer's time zone) that the three counts below belong to.
    public let todayStartUtc: Date?
    public let todayFeedCount: Int?
    public let todayDiaperCount: Int?
    /// Completed sleep overlapping today; the widget adds the running part itself.
    public let todayCompletedSleepSeconds: Int?

    public init(
        locale: AppLocale,
        babyId: UUID,
        lastFeedUtc: Date?,
        lastDiaperUtc: Date?,
        lastCompletedSleepStartUtc: Date?,
        lastCompletedSleepEndUtc: Date?,
        updatedAtUtc: Date,
        activeSleepStartedAtUtc: Date? = nil,
        todayStartUtc: Date? = nil,
        todayFeedCount: Int? = nil,
        todayDiaperCount: Int? = nil,
        todayCompletedSleepSeconds: Int? = nil
    ) {
        self.locale = locale
        self.babyId = babyId
        self.lastFeedUtc = lastFeedUtc
        self.lastDiaperUtc = lastDiaperUtc
        self.lastCompletedSleepStartUtc = lastCompletedSleepStartUtc
        self.lastCompletedSleepEndUtc = lastCompletedSleepEndUtc
        self.updatedAtUtc = updatedAtUtc
        self.activeSleepStartedAtUtc = activeSleepStartedAtUtc
        self.todayStartUtc = todayStartUtc
        self.todayFeedCount = todayFeedCount
        self.todayDiaperCount = todayDiaperCount
        self.todayCompletedSleepSeconds = todayCompletedSleepSeconds
    }
}

// MARK: - Frozen W2 Value Types (Rhythm & Science)

public struct RhythmSleepArc: Equatable, Sendable {
    public let startMinuteOfDay: Double
    public let endMinuteOfDay: Double
    public let isNight: Bool
    public let isActive: Bool

    public init(
        startMinuteOfDay: Double,
        endMinuteOfDay: Double,
        isNight: Bool,
        isActive: Bool
    ) {
        self.startMinuteOfDay = startMinuteOfDay
        self.endMinuteOfDay = endMinuteOfDay
        self.isNight = isNight
        self.isActive = isActive
    }
}

public struct RhythmFeedPoint: Equatable, Sendable {
    public let minuteOfDay: Double
    public let method: FeedMethod?
    public let occurredAtUtc: Date

    public init(minuteOfDay: Double, method: FeedMethod?, occurredAtUtc: Date) {
        self.minuteOfDay = minuteOfDay
        self.method = method
        self.occurredAtUtc = occurredAtUtc
    }
}

public struct RhythmDaySummary: Identifiable, Equatable, Sendable {
    public var id: String { dateKey }
    public let dateKey: String
    public let date: Date
    public let dayIndex: Int
    public let sleepArcs: [RhythmSleepArc]
    public let feedPoints: [RhythmFeedPoint]
    public let daySleepMinutes: Int
    public let nightSleepMinutes: Int
    public let daySleepHours: Double
    public let nightSleepHours: Double
    public let totalSleepHours: Double
    public let feedCount: Int
    public let bottleVolumeMl: Int
    public let wetDiapers: Int
    public let dirtyDiapers: Int
    public let totalDiapers: Int
    public let tummyTimeMinutes: Int
    public let tummyTimeCount: Int
    public let hasAnyRecords: Bool

    public init(
        dateKey: String,
        date: Date,
        dayIndex: Int,
        sleepArcs: [RhythmSleepArc],
        feedPoints: [RhythmFeedPoint],
        daySleepMinutes: Int,
        nightSleepMinutes: Int,
        daySleepHours: Double,
        nightSleepHours: Double,
        totalSleepHours: Double,
        feedCount: Int,
        bottleVolumeMl: Int,
        wetDiapers: Int,
        dirtyDiapers: Int,
        totalDiapers: Int,
        tummyTimeMinutes: Int,
        tummyTimeCount: Int,
        hasAnyRecords: Bool
    ) {
        self.dateKey = dateKey
        self.date = date
        self.dayIndex = dayIndex
        self.sleepArcs = sleepArcs
        self.feedPoints = feedPoints
        self.daySleepMinutes = daySleepMinutes
        self.nightSleepMinutes = nightSleepMinutes
        self.daySleepHours = daySleepHours
        self.nightSleepHours = nightSleepHours
        self.totalSleepHours = totalSleepHours
        self.feedCount = feedCount
        self.bottleVolumeMl = bottleVolumeMl
        self.wetDiapers = wetDiapers
        self.dirtyDiapers = dirtyDiapers
        self.totalDiapers = totalDiapers
        self.tummyTimeMinutes = tummyTimeMinutes
        self.tummyTimeCount = tummyTimeCount
        self.hasAnyRecords = hasAnyRecords
    }
}

public enum ScienceArticleID: String, Codable, CaseIterable, Sendable {
    case fenton
    case blumberg
    case spencer
    case lampl
    case safeSleep = "safe_sleep"
}

public struct ScienceExternalLink: Equatable, Identifiable, Sendable {
    public var id: String { url }
    public let titleSr: String
    public let titleEn: String
    public let url: String

    public init(titleSr: String, titleEn: String, url: String) {
        self.titleSr = titleSr
        self.titleEn = titleEn
        self.url = url
    }

    public func title(for locale: AppLocale) -> String {
        locale == .srLatn ? titleSr : titleEn
    }
}

public struct ScienceArticle: Equatable, Identifiable, Sendable {
    public let id: ScienceArticleID
    public let titleSr: String
    public let titleEn: String
    public let attributionSr: String
    public let attributionEn: String
    public let summarySr: String
    public let summaryEn: String
    public let paragraphsSr: [String]
    public let paragraphsEn: [String]
    public let takeawaySr: String
    public let takeawayEn: String
    public let externalLinks: [ScienceExternalLink]

    public init(
        id: ScienceArticleID,
        titleSr: String,
        titleEn: String,
        attributionSr: String,
        attributionEn: String,
        summarySr: String,
        summaryEn: String,
        paragraphsSr: [String],
        paragraphsEn: [String],
        takeawaySr: String,
        takeawayEn: String,
        externalLinks: [ScienceExternalLink] = []
    ) {
        self.id = id
        self.titleSr = titleSr
        self.titleEn = titleEn
        self.attributionSr = attributionSr
        self.attributionEn = attributionEn
        self.summarySr = summarySr
        self.summaryEn = summaryEn
        self.paragraphsSr = paragraphsSr
        self.paragraphsEn = paragraphsEn
        self.takeawaySr = takeawaySr
        self.takeawayEn = takeawayEn
        self.externalLinks = externalLinks
    }

    public func title(for locale: AppLocale) -> String { locale == .srLatn ? titleSr : titleEn }
    public func attribution(for locale: AppLocale) -> String { locale == .srLatn ? attributionSr : attributionEn }
    public func summary(for locale: AppLocale) -> String { locale == .srLatn ? summarySr : summaryEn }
    public func paragraphs(for locale: AppLocale) -> [String] { locale == .srLatn ? paragraphsSr : paragraphsEn }
    public func takeaway(for locale: AppLocale) -> String { locale == .srLatn ? takeawaySr : takeawayEn }
}

public struct BlumbergDecoderItem: Equatable, Identifiable, Sendable {
    public let id: String
    public let labelSr: String
    public let labelEn: String
    public let calmSummarySr: String
    public let calmSummaryEn: String
    public let explanationSr: String
    public let explanationEn: String
    public let whenToCheckSr: String
    public let whenToCheckEn: String

    public init(
        id: String,
        labelSr: String,
        labelEn: String,
        calmSummarySr: String,
        calmSummaryEn: String,
        explanationSr: String,
        explanationEn: String,
        whenToCheckSr: String,
        whenToCheckEn: String
    ) {
        self.id = id
        self.labelSr = labelSr
        self.labelEn = labelEn
        self.calmSummarySr = calmSummarySr
        self.calmSummaryEn = calmSummaryEn
        self.explanationSr = explanationSr
        self.explanationEn = explanationEn
        self.whenToCheckSr = whenToCheckSr
        self.whenToCheckEn = whenToCheckEn
    }

    public func label(for locale: AppLocale) -> String { locale == .srLatn ? labelSr : labelEn }
    public func calmSummary(for locale: AppLocale) -> String { locale == .srLatn ? calmSummarySr : calmSummaryEn }
    public func explanation(for locale: AppLocale) -> String { locale == .srLatn ? explanationSr : explanationEn }
    public func whenToCheck(for locale: AppLocale) -> String { locale == .srLatn ? whenToCheckSr : whenToCheckEn }
}

public struct SafeSleepRule: Equatable, Identifiable, Sendable {
    public let id: String
    public let titleSr: String
    public let titleEn: String
    public let detailSr: String
    public let detailEn: String

    public init(id: String, titleSr: String, titleEn: String, detailSr: String, detailEn: String) {
        self.id = id
        self.titleSr = titleSr
        self.titleEn = titleEn
        self.detailSr = detailSr
        self.detailEn = detailEn
    }

    public func title(for locale: AppLocale) -> String { locale == .srLatn ? titleSr : titleEn }
    public func detail(for locale: AppLocale) -> String { locale == .srLatn ? detailSr : detailEn }
}

public struct RedFlagItem: Equatable, Identifiable, Sendable {
    public let id: String
    public let titleSr: String
    public let titleEn: String
    public let detailSr: String
    public let detailEn: String

    public init(id: String, titleSr: String, titleEn: String, detailSr: String, detailEn: String) {
        self.id = id
        self.titleSr = titleSr
        self.titleEn = titleEn
        self.detailSr = detailSr
        self.detailEn = detailEn
    }

    public func title(for locale: AppLocale) -> String { locale == .srLatn ? titleSr : titleEn }
    public func detail(for locale: AppLocale) -> String { locale == .srLatn ? detailSr : detailEn }
}

public struct BrainMicroInsight: Equatable, Identifiable, Sendable {
    public let id: String
    public let articleId: ScienceArticleID
    public let researcherSr: String
    public let researcherEn: String
    public let institutionSr: String
    public let institutionEn: String
    public let contextBadgeSr: String
    public let contextBadgeEn: String
    public let titleSr: String
    public let titleEn: String
    public let bodySr: String
    public let bodyEn: String

    public init(
        id: String,
        articleId: ScienceArticleID,
        researcherSr: String,
        researcherEn: String,
        institutionSr: String,
        institutionEn: String,
        contextBadgeSr: String,
        contextBadgeEn: String,
        titleSr: String,
        titleEn: String,
        bodySr: String,
        bodyEn: String
    ) {
        self.id = id
        self.articleId = articleId
        self.researcherSr = researcherSr
        self.researcherEn = researcherEn
        self.institutionSr = institutionSr
        self.institutionEn = institutionEn
        self.contextBadgeSr = contextBadgeSr
        self.contextBadgeEn = contextBadgeEn
        self.titleSr = titleSr
        self.titleEn = titleEn
        self.bodySr = bodySr
        self.bodyEn = bodyEn
    }

    public func researcher(for locale: AppLocale) -> String { locale == .srLatn ? researcherSr : researcherEn }
    public func institution(for locale: AppLocale) -> String { locale == .srLatn ? institutionSr : institutionEn }
    public func contextBadge(for locale: AppLocale) -> String { locale == .srLatn ? contextBadgeSr : contextBadgeEn }
    public func title(for locale: AppLocale) -> String { locale == .srLatn ? titleSr : titleEn }
    public func body(for locale: AppLocale) -> String { locale == .srLatn ? bodySr : bodyEn }
}
