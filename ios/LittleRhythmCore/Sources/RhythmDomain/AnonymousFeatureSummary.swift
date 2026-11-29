import Foundation

/// Boolean-only local usage signals for optional anonymous feedback summaries.
/// Strictly zero timestamps, zero counts, zero baby data, and zero `Dnevna nega` content.
public struct FeedbackFeatureUsage: Equatable, Codable, Sendable {
    public var usedNursingTimer: Bool
    public var usedSleepTimer: Bool
    public var usedLiveActivity: Bool
    public var usedHomeWidget: Bool
    public var usedRitam: Bool
    public var usedNauka: Bool
    public var usedHandoff: Bool
    public var usedCheckup: Bool
    public var usedBackup: Bool

    public init(
        usedNursingTimer: Bool = false,
        usedSleepTimer: Bool = false,
        usedLiveActivity: Bool = false,
        usedHomeWidget: Bool = false,
        usedRitam: Bool = false,
        usedNauka: Bool = false,
        usedHandoff: Bool = false,
        usedCheckup: Bool = false,
        usedBackup: Bool = false
    ) {
        self.usedNursingTimer = usedNursingTimer
        self.usedSleepTimer = usedSleepTimer
        self.usedLiveActivity = usedLiveActivity
        self.usedHomeWidget = usedHomeWidget
        self.usedRitam = usedRitam
        self.usedNauka = usedNauka
        self.usedHandoff = usedHandoff
        self.usedCheckup = usedCheckup
        self.usedBackup = usedBackup
    }

    private enum CodingKeys: String, CodingKey {
        case usedNursingTimer
        case usedSleepTimer
        case usedLiveActivity
        case usedHomeWidget
        case usedRitam
        case usedNauka
        case usedHandoff
        case usedCheckup
        case usedBackup
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.usedNursingTimer = try container.decodeIfPresent(Bool.self, forKey: .usedNursingTimer) ?? false
        self.usedSleepTimer = try container.decodeIfPresent(Bool.self, forKey: .usedSleepTimer) ?? false
        self.usedLiveActivity = try container.decodeIfPresent(Bool.self, forKey: .usedLiveActivity) ?? false
        self.usedHomeWidget = try container.decodeIfPresent(Bool.self, forKey: .usedHomeWidget) ?? false
        self.usedRitam = try container.decodeIfPresent(Bool.self, forKey: .usedRitam) ?? false
        self.usedNauka = try container.decodeIfPresent(Bool.self, forKey: .usedNauka) ?? false
        self.usedHandoff = try container.decodeIfPresent(Bool.self, forKey: .usedHandoff) ?? false
        self.usedCheckup = try container.decodeIfPresent(Bool.self, forKey: .usedCheckup) ?? false
        self.usedBackup = try container.decodeIfPresent(Bool.self, forKey: .usedBackup) ?? false
    }

    /// Marks a feature flag as used. Returns `true` only if the state transitioned from `false` to `true`.
    @discardableResult
    public mutating func markUsed(_ flag: FeedbackFeatureFlag) -> Bool {
        let flagKeyPaths: [FeedbackFeatureFlag: WritableKeyPath<Self, Bool>] = [
            .nursingTimer: \.usedNursingTimer,
            .sleepTimer: \.usedSleepTimer,
            .liveActivity: \.usedLiveActivity,
            .homeWidget: \.usedHomeWidget,
            .ritam: \.usedRitam,
            .nauka: \.usedNauka,
            .handoff: \.usedHandoff,
            .checkup: \.usedCheckup,
            .backup: \.usedBackup,
        ]
        guard let keyPath = flagKeyPaths[flag], !self[keyPath: keyPath] else {
            return false
        }
        self[keyPath: keyPath] = true
        return true
    }
}

/// Identifies one boolean-only feature flag tracked locally for optional feedback summaries.
public enum FeedbackFeatureFlag: String, CaseIterable, Hashable, Sendable {
    case nursingTimer
    case sleepTimer
    case liveActivity
    case homeWidget
    case ritam
    case nauka
    case handoff
    case checkup
    case backup
}

/// Boolean-only indicator of whether active sleep or nursing drafts are currently running.
public struct FeedbackActiveTimers: Equatable, Sendable {
    public let hasActiveSleep: Bool
    public let hasActiveFeed: Bool

    public init(hasActiveSleep: Bool = false, hasActiveFeed: Bool = false) {
        self.hasActiveSleep = hasActiveSleep
        self.hasActiveFeed = hasActiveFeed
    }
}

/// Strictly zero-PII optional feature snapshot previewed by the caregiver before sharing.
/// Contains zero baby names, zero timestamps/dates, zero free-text notes, and zero `Dnevna nega` content.
public struct AnonymousFeatureSummary: Equatable, Sendable {
    public let appVersion: String
    public let locale: AppLocale
    public let themeMode: ThemePreference
    public let activeDaysBucket: ActiveDaysBucket
    public let usedNursingTimer: Bool
    public let usedSleepTimer: Bool
    public let usedLiveActivity: Bool
    public let usedHomeWidget: Bool
    public let usedRitam: Bool
    public let usedNauka: Bool
    public let usedHandoff: Bool
    public let usedCheckup: Bool
    public let usedBackup: Bool
    public let uxFriction: UXFrictionTotals

    public init(
        appVersion: String,
        locale: AppLocale,
        themeMode: ThemePreference,
        activeDaysBucket: ActiveDaysBucket,
        usedNursingTimer: Bool,
        usedSleepTimer: Bool,
        usedLiveActivity: Bool,
        usedHomeWidget: Bool,
        usedRitam: Bool,
        usedNauka: Bool,
        usedHandoff: Bool,
        usedCheckup: Bool,
        usedBackup: Bool,
        uxFriction: UXFrictionTotals = .empty
    ) {
        self.appVersion = appVersion
        self.locale = locale
        self.themeMode = themeMode
        self.activeDaysBucket = activeDaysBucket
        self.usedNursingTimer = usedNursingTimer
        self.usedSleepTimer = usedSleepTimer
        self.usedLiveActivity = usedLiveActivity
        self.usedHomeWidget = usedHomeWidget
        self.usedRitam = usedRitam
        self.usedNauka = usedNauka
        self.usedHandoff = usedHandoff
        self.usedCheckup = usedCheckup
        self.usedBackup = usedBackup
        self.uxFriction = uxFriction
    }

    /// Derives a strictly zero-PII summary from preferences and non-deleted observation events.
    /// Never reads nicknames, event notes, timestamps, or `Dnevna nega` entries.
    public static func build(
        appVersion: String,
        preferences: UserPreferences,
        events: [BabyEvent],
        activeTimers: FeedbackActiveTimers = FeedbackActiveTimers(),
        timeZone: TimeZone,
        now: Date = Date(),
        uxFrictionOverride: UXFrictionTotals? = nil
    ) -> AnonymousFeatureSummary {
        let activeDays = FeedbackPromptEligibility.countActiveLoggedDays(events: events, timeZone: timeZone)
        let usage = preferences.feedbackFeatureUsage
        let hasRecordedNursingDuration = events.contains { event in
            guard !event.isDeleted, case .feed(let details) = event.payload else {
                return false
            }
            return (details.leftDurationSeconds ?? 0) > 0 || (details.rightDurationSeconds ?? 0) > 0
        }

        return AnonymousFeatureSummary(
            appVersion: appVersion,
            locale: preferences.preferredLocale,
            themeMode: preferences.themePreference,
            activeDaysBucket: ActiveDaysBucket.from(activeLoggedDays: activeDays),
            usedNursingTimer: usage.usedNursingTimer || activeTimers.hasActiveFeed || hasRecordedNursingDuration,
            usedSleepTimer: usage.usedSleepTimer || activeTimers.hasActiveSleep,
            usedLiveActivity: usage.usedLiveActivity
                || preferences.sleepLiveActivityEnabled
                || preferences.feedLiveActivityEnabled,
            usedHomeWidget: usage.usedHomeWidget || preferences.homeWidgetEnabled,
            usedRitam: usage.usedRitam,
            usedNauka: usage.usedNauka,
            usedHandoff: usage.usedHandoff,
            usedCheckup: usage.usedCheckup,
            usedBackup: usage.usedBackup || preferences.lastBackupExportedAtUtc != nil,
            uxFriction: uxFrictionOverride ?? preferences.uxFrictionTracker.totals(asOf: now, timeZone: timeZone)
        )
    }
}
