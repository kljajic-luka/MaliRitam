import Foundation

/// Zero-PII local UX friction categories tracked in a rolling 14-day window (ADR-025).
public enum UXFrictionKind: String, CaseIterable, Codable, Sendable {
    case rapidUndo, sheetAbandon, immediateEdit, doubleTapDebounce, nightFriction, appError
}

/// One local calendar day's aggregate friction counters (zero baby IDs, notes, or exact timestamps).
public struct UXFrictionDayBucket: Equatable, Codable, Sendable {
    public let dayEpoch: Int
    public var rapidUndo: Int = 0
    public var sheetAbandon: Int = 0
    public var immediateEdit: Int = 0
    public var doubleTapDebounce: Int = 0
    public var nightFriction: Int = 0

    public init(
        dayEpoch: Int, rapidUndo: Int = 0, sheetAbandon: Int = 0,
        immediateEdit: Int = 0, doubleTapDebounce: Int = 0, nightFriction: Int = 0
    ) {
        self.dayEpoch = dayEpoch
        self.rapidUndo = rapidUndo
        self.sheetAbandon = sheetAbandon
        self.immediateEdit = immediateEdit
        self.doubleTapDebounce = doubleTapDebounce
        self.nightFriction = nightFriction
    }
}

/// Rolling 14-day zero-PII UX Health totals previewed in FeedbackSheet and used for review suppression.
public struct UXFrictionTotals: Equatable, Sendable {
    public let rapidUndoCount: Int
    public let sheetAbandonCount: Int
    public let immediateEditCount: Int
    public let doubleTapDebounceCount: Int
    public let nightFrictionCount: Int
    public let lastFrictionDayEpoch: Int?
    public let lastFrictionHourEpoch: Int?

    public static let empty = UXFrictionTotals(
        rapidUndoCount: 0, sheetAbandonCount: 0, immediateEditCount: 0,
        doubleTapDebounceCount: 0, nightFrictionCount: 0, lastFrictionDayEpoch: nil, lastFrictionHourEpoch: nil
    )

    public init(
        rapidUndoCount: Int, sheetAbandonCount: Int, immediateEditCount: Int,
        doubleTapDebounceCount: Int, nightFrictionCount: Int,
        lastFrictionDayEpoch: Int?, lastFrictionHourEpoch: Int?
    ) {
        self.rapidUndoCount = rapidUndoCount
        self.sheetAbandonCount = sheetAbandonCount
        self.immediateEditCount = immediateEditCount
        self.doubleTapDebounceCount = doubleTapDebounceCount
        self.nightFrictionCount = nightFrictionCount
        self.lastFrictionDayEpoch = lastFrictionDayEpoch
        self.lastFrictionHourEpoch = lastFrictionHourEpoch
    }

    public func hoursSinceLastFriction(at now: Date) -> Int? {
        guard let lastFrictionHourEpoch else { return nil }
        return max(0, UXFrictionTracker.utcHourEpoch(for: now) - lastFrictionHourEpoch)
    }
}

/// Compact rolling 14-day local friction store persisted inside `UserPreferences` (wiped on `eraseAllData()`).
public struct UXFrictionTracker: Equatable, Codable, Sendable {
    public static let rollingWindowDays: Int = 14
    public var buckets: [UXFrictionDayBucket]
    public var lastFrictionDayEpoch: Int?
    public var lastFrictionHourEpoch: Int?

    public init(
        buckets: [UXFrictionDayBucket] = [],
        lastFrictionDayEpoch: Int? = nil,
        lastFrictionHourEpoch: Int? = nil
    ) {
        self.buckets = buckets
        self.lastFrictionDayEpoch = lastFrictionDayEpoch
        self.lastFrictionHourEpoch = lastFrictionHourEpoch
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.buckets = try container.decodeIfPresent([UXFrictionDayBucket].self, forKey: .buckets) ?? []
        self.lastFrictionDayEpoch = try container.decodeIfPresent(Int.self, forKey: .lastFrictionDayEpoch)
        self.lastFrictionHourEpoch = try container.decodeIfPresent(Int.self, forKey: .lastFrictionHourEpoch)
    }

    public static func localDayEpoch(for date: Date, timeZone: TimeZone) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let start = calendar.startOfDay(for: date)
        return Int(floor((start.timeIntervalSince1970 + Double(timeZone.secondsFromGMT(for: start))) / 86_400.0))
    }

    public static func utcHourEpoch(for date: Date) -> Int { Int(floor(date.timeIntervalSince1970 / 3_600.0)) }

    public mutating func record(_ kind: UXFrictionKind, at now: Date, timeZone: TimeZone) {
        let dayEpoch = Self.localDayEpoch(for: now, timeZone: timeZone)
        buckets.removeAll { $0.dayEpoch < dayEpoch - (Self.rollingWindowDays - 1) }
        lastFrictionDayEpoch = dayEpoch
        lastFrictionHourEpoch = Self.utcHourEpoch(for: now)
        guard kind != .appError else { return }

        if !buckets.contains(where: { $0.dayEpoch == dayEpoch }) {
            buckets.append(UXFrictionDayBucket(dayEpoch: dayEpoch))
        }
        guard let idx = buckets.firstIndex(where: { $0.dayEpoch == dayEpoch }) else { return }
        switch kind {
        case .rapidUndo: buckets[idx].rapidUndo += 1
        case .sheetAbandon: buckets[idx].sheetAbandon += 1
        case .immediateEdit: buckets[idx].immediateEdit += 1
        case .doubleTapDebounce: buckets[idx].doubleTapDebounce += 1
        case .nightFriction: buckets[idx].nightFriction += 1
        case .appError: break
        }
        if kind != .nightFriction && MotionResolver.isNightCalm(date: now, timeZone: timeZone) {
            buckets[idx].nightFriction += 1
        }
    }

    public func totals(asOf now: Date, timeZone: TimeZone) -> UXFrictionTotals {
        let minDay = Self.localDayEpoch(for: now, timeZone: timeZone) - (Self.rollingWindowDays - 1)
        let active = buckets.filter { $0.dayEpoch >= minDay }
        return UXFrictionTotals(
            rapidUndoCount: active.reduce(0) { $0 + $1.rapidUndo },
            sheetAbandonCount: active.reduce(0) { $0 + $1.sheetAbandon },
            immediateEditCount: active.reduce(0) { $0 + $1.immediateEdit },
            doubleTapDebounceCount: active.reduce(0) { $0 + $1.doubleTapDebounce },
            nightFrictionCount: active.reduce(0) { $0 + $1.nightFriction },
            lastFrictionDayEpoch: lastFrictionDayEpoch,
            lastFrictionHourEpoch: lastFrictionHourEpoch
        )
    }
}

/// Pure input snapshot for `ReviewPromptEligibility.isEligible(_:)`.
public struct ReviewPromptInput: Equatable, Sendable {
    public let activeLoggedDays: Int
    public let totalActiveEvents: Int
    public let now: Date
    public let timeZone: TimeZone
    public let hasActiveTimers: Bool
    public let hoursSinceLastFrictionOrError: Int?
    public let daysSinceLastPrompt: Int?
    public let lastPromptedVersion: String?
    public let currentVersion: String
    public let isTestFlightOrDebug: Bool

    public init(
        activeLoggedDays: Int, totalActiveEvents: Int, now: Date, timeZone: TimeZone,
        hasActiveTimers: Bool, hoursSinceLastFrictionOrError: Int?, daysSinceLastPrompt: Int?,
        lastPromptedVersion: String?, currentVersion: String, isTestFlightOrDebug: Bool
    ) {
        self.activeLoggedDays = activeLoggedDays
        self.totalActiveEvents = totalActiveEvents
        self.now = now
        self.timeZone = timeZone
        self.hasActiveTimers = hasActiveTimers
        self.hoursSinceLastFrictionOrError = hoursSinceLastFrictionOrError
        self.daysSinceLastPrompt = daysSinceLastPrompt
        self.lastPromptedVersion = lastPromptedVersion
        self.currentVersion = currentVersion
        self.isTestFlightOrDebug = isTestFlightOrDebug
    }
}

/// Pure App-Review-safe (Guidelines 5.6.1 / 3.2.2 / 5.6.3) eligibility rules for `@Environment(\.requestReview)`.
public enum ReviewPromptEligibility {
    public static let minimumActiveDays: Int = 7
    public static let minimumTotalActiveEvents: Int = 15
    public static let daytimeStartHour: Int = 9
    public static let daytimeEndHourExclusive: Int = 19
    public static let minimumFrictionFreeHours: Int = 48
    public static let minimumPromptCooldownDays: Int = 90

    public static func isDaytimeWindow(now: Date, timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: now)
        return hour >= daytimeStartHour && hour < daytimeEndHourExclusive
    }

    /// Counts non-deleted natively logged events (`legacySourceId == nil`), excluding CSV/legacy imports.
    public static func countNativeActiveEvents(_ events: [BabyEvent]) -> Int {
        events.reduce(into: 0) { count, event in
            if !event.isDeleted && event.legacySourceId == nil {
                count += 1
            }
        }
    }

    public static func isEligible(events: [BabyEvent], context: ReviewPromptInput) -> Bool {
        let activeLoggedDays = FeedbackPromptEligibility.countActiveLoggedDays(
            events: events, timeZone: context.timeZone
        )
        let totalActiveEvents = countNativeActiveEvents(events)
        return isEligible(
            ReviewPromptInput(
                activeLoggedDays: activeLoggedDays,
                totalActiveEvents: totalActiveEvents,
                now: context.now,
                timeZone: context.timeZone,
                hasActiveTimers: context.hasActiveTimers,
                hoursSinceLastFrictionOrError: context.hoursSinceLastFrictionOrError,
                daysSinceLastPrompt: context.daysSinceLastPrompt,
                lastPromptedVersion: context.lastPromptedVersion,
                currentVersion: context.currentVersion,
                isTestFlightOrDebug: context.isTestFlightOrDebug
            )
        )
    }

    public static func isEligible(_ input: ReviewPromptInput) -> Bool {
        guard !input.isTestFlightOrDebug, !input.hasActiveTimers,
            input.activeLoggedDays >= minimumActiveDays,
            input.totalActiveEvents >= minimumTotalActiveEvents,
            isDaytimeWindow(now: input.now, timeZone: input.timeZone)
        else { return false }
        if let hours = input.hoursSinceLastFrictionOrError, hours < minimumFrictionFreeHours { return false }
        if let days = input.daysSinceLastPrompt, days < minimumPromptCooldownDays { return false }
        if let lastPromptedVersion = input.lastPromptedVersion, lastPromptedVersion == input.currentVersion {
            return false
        }
        return true
    }
}
