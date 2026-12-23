import Foundation

/// Quiet factual memory of the most recently logged breastfeeding side.
public struct BreastSideMemory: Equatable, Sendable {
    public let side: BreastSide
    public let occurredAtUtc: Date
    public let enteredTimeZoneId: String
    public let enteredUtcOffsetSeconds: Int

    public init(
        side: BreastSide,
        occurredAtUtc: Date,
        enteredTimeZoneId: String,
        enteredUtcOffsetSeconds: Int
    ) {
        self.side = side
        self.occurredAtUtc = occurredAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
    }
}

/// Factual Home screen summary answering "What was last recorded?"
public struct HomeSnapshot: Equatable, Sendable {
    public let lastFeed: BabyEvent?
    public let lastDiaper: BabyEvent?
    public let lastCompletedSleep: BabyEvent?
    public let activeSleep: ActiveSleepDraft?
    public let activeFeed: ActiveFeedDraft?
    public let lastBreastSideMemory: BreastSideMemory?
    public let lastTummyTime: BabyEvent?
    public let todayTummyTimeMinutes: Int?
    public let generatedAtUtc: Date

    public init(
        lastFeed: BabyEvent?,
        lastDiaper: BabyEvent?,
        lastCompletedSleep: BabyEvent?,
        activeSleep: ActiveSleepDraft?,
        activeFeed: ActiveFeedDraft? = nil,
        lastBreastSideMemory: BreastSideMemory?,
        lastTummyTime: BabyEvent? = nil,
        todayTummyTimeMinutes: Int? = nil,
        generatedAtUtc: Date
    ) {
        self.lastFeed = lastFeed
        self.lastDiaper = lastDiaper
        self.lastCompletedSleep = lastCompletedSleep
        self.activeSleep = activeSleep
        self.activeFeed = activeFeed
        self.lastBreastSideMemory = lastBreastSideMemory
        self.lastTummyTime = lastTummyTime
        self.todayTummyTimeMinutes = todayTummyTimeMinutes
        self.generatedAtUtc = generatedAtUtc
    }

    public static func build(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft?,
        activeFeed: ActiveFeedDraft? = nil,
        now: Date,
        timeZone: TimeZone = .current
    ) -> HomeSnapshot {
        let sortedActive =
            events
            .filter { !$0.isDeleted }
            .sorted(by: SnapshotSorting.newestFirst)

        let lastFeed = sortedActive.first { $0.kind == .feed }
        let lastDiaper = sortedActive.first { $0.kind == .diaper }
        let lastCompletedSleep = sortedActive.first { $0.kind == .sleep }
        let lastTummyTime = sortedActive.first { $0.kind == .tummyTime }

        var breastMemory: BreastSideMemory?
        for event in sortedActive where event.kind == .feed {
            if case .feed(let details) = event.payload,
                details.method == .breast,
                let side = details.breastSide
            {
                breastMemory = BreastSideMemory(
                    side: side,
                    occurredAtUtc: event.occurredAtUtc,
                    enteredTimeZoneId: event.enteredTimeZoneId,
                    enteredUtcOffsetSeconds: event.enteredUtcOffsetSeconds
                )
                break
            }
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let todayStart = calendar.startOfDay(for: now)
        let tomorrowStart = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? now.addingTimeInterval(24 * 3600)

        var tummyCountToday = 0
        var tummyMinutesToday = 0
        for event in sortedActive where event.kind == .tummyTime {
            if event.occurredAtUtc >= todayStart && event.occurredAtUtc < tomorrowStart,
                case .tummyTime(let details) = event.payload
            {
                tummyCountToday += 1
                tummyMinutesToday += max(0, details.durationMinutes)
            }
        }

        return HomeSnapshot(
            lastFeed: lastFeed,
            lastDiaper: lastDiaper,
            lastCompletedSleep: lastCompletedSleep,
            activeSleep: activeSleep,
            activeFeed: activeFeed,
            lastBreastSideMemory: breastMemory,
            lastTummyTime: lastTummyTime,
            todayTummyTimeMinutes: tummyCountToday > 0 ? tummyMinutesToday : nil,
            generatedAtUtc: now
        )
    }
}

/// Same-phone / Share Sheet handoff snapshot ("Za smenu"). Strictly excludes Nega i terapija.
public struct ShiftHandoffSnapshot: Equatable, Sendable {
    public let lastFeed: BabyEvent?
    public let lastDiaper: BabyEvent?
    public let lastCompletedSleep: BabyEvent?
    public let isLocalSleepTimerRunning: Bool
    public let isLocalFeedTimerRunning: Bool
    public let recentLast24h: [BabyEvent]
    public let generatedAtUtc: Date
    public let feedTimestampAnchor: FeedTimestampAnchor

    public var lastFeedEffectiveUtc: Date? {
        lastFeed.map { feedTimestampAnchor.effectiveDate(for: $0, now: generatedAtUtc) }
    }

    public init(
        lastFeed: BabyEvent?,
        lastDiaper: BabyEvent?,
        lastCompletedSleep: BabyEvent?,
        isLocalSleepTimerRunning: Bool,
        isLocalFeedTimerRunning: Bool = false,
        recentLast24h: [BabyEvent],
        generatedAtUtc: Date,
        feedTimestampAnchor: FeedTimestampAnchor = .start
    ) {
        self.lastFeed = lastFeed
        self.lastDiaper = lastDiaper
        self.lastCompletedSleep = lastCompletedSleep
        self.isLocalSleepTimerRunning = isLocalSleepTimerRunning
        self.isLocalFeedTimerRunning = isLocalFeedTimerRunning
        self.recentLast24h = recentLast24h
        self.generatedAtUtc = generatedAtUtc
        self.feedTimestampAnchor = feedTimestampAnchor
    }

    public static func build(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft?,
        activeFeed: ActiveFeedDraft? = nil,
        now: Date,
        feedTimestampAnchor: FeedTimestampAnchor = .start
    ) -> ShiftHandoffSnapshot {
        let sortedActive =
            events
            .filter { !$0.isDeleted }
            .sorted(by: SnapshotSorting.newestFirst)

        let windowStart = now.addingTimeInterval(-24 * 3600)
        let recent = sortedActive.filter { event in
            switch event.payload {
            case .feed, .diaper:
                return event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now
            case .sleep(let details):
                return details.endedAtUtc >= windowStart && event.occurredAtUtc <= now
            case .tummyTime:
                return false
            }
        }

        return ShiftHandoffSnapshot(
            lastFeed: sortedActive.first { $0.kind == .feed },
            lastDiaper: sortedActive.first { $0.kind == .diaper },
            lastCompletedSleep: sortedActive.first { $0.kind == .sleep },
            isLocalSleepTimerRunning: activeSleep != nil,
            isLocalFeedTimerRunning: activeFeed != nil,
            recentLast24h: Array(recent.prefix(3)),
            generatedAtUtc: now,
            feedTimestampAnchor: feedTimestampAnchor
        )
    }
}

/// Supported time windows for the Checkup ("Za pregled") view.
public enum CheckupRange: String, CaseIterable, Sendable {
    case last24Hours
    case lastThreeLocalDates
}

/// A single local calendar day group of chronological factual events.
public struct CheckupDayGroup: Equatable, Sendable {
    public let localDateKey: String
    public let events: [BabyEvent]

    public init(localDateKey: String, events: [BabyEvent]) {
        self.localDateKey = localDateKey
        self.events = events
    }
}

/// Factual pediatric / visiting-nurse checkup timeline ("Za pregled").
/// Day groups are ordered newest-day-first; events within each day are chronological.
public struct CheckupSnapshot: Equatable, Sendable {
    public let range: CheckupRange
    public let groups: [CheckupDayGroup]
    public let totalRecordedCount: Int

    public var isEmpty: Bool {
        totalRecordedCount == 0
    }

    public init(
        range: CheckupRange,
        groups: [CheckupDayGroup],
        totalRecordedCount: Int
    ) {
        self.range = range
        self.groups = groups
        self.totalRecordedCount = totalRecordedCount
    }

    public static func build(
        events: [BabyEvent],
        range: CheckupRange,
        now: Date,
        timeZone: TimeZone
    ) -> CheckupSnapshot {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let windowStart: Date
        let windowEnd: Date

        switch range {
        case .last24Hours:
            windowStart = now.addingTimeInterval(-24 * 3600)
            windowEnd = now.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
        case .lastThreeLocalDates:
            let todayStart = calendar.startOfDay(for: now)
            windowStart = calendar.date(byAdding: .day, value: -2, to: todayStart) ?? todayStart
            windowEnd = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? now
        }

        let activeEvents = events.filter { !$0.isDeleted }
        var grouped: [String: [BabyEvent]] = [:]

        for event in activeEvents {
            let groupDate: Date?
            switch event.payload {
            case .feed, .diaper, .tummyTime:
                if event.occurredAtUtc >= windowStart && event.occurredAtUtc < windowEnd {
                    groupDate = event.occurredAtUtc
                } else {
                    groupDate = nil
                }
            case .sleep(let details):
                if details.endedAtUtc > windowStart && event.occurredAtUtc < windowEnd {
                    groupDate = max(event.occurredAtUtc, windowStart)
                } else {
                    groupDate = nil
                }
            }

            if let groupDate {
                let key = Self.localDateKey(for: groupDate, calendar: calendar)
                grouped[key, default: []].append(event)
            }
        }

        let sortedKeys = grouped.keys.sorted(by: >)
        var groups: [CheckupDayGroup] = []
        var total = 0

        for key in sortedKeys {
            let dayEvents = (grouped[key] ?? []).sorted(by: SnapshotSorting.oldestFirst)
            total += dayEvents.count
            groups.append(CheckupDayGroup(localDateKey: key, events: dayEvents))
        }

        return CheckupSnapshot(
            range: range,
            groups: groups,
            totalRecordedCount: total
        )
    }

    public static func localDateKey(for date: Date, calendar: Calendar) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 1970
        let month = comps.month ?? 1
        let day = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }
}

public enum SnapshotSorting {
    public static func newestFirst(_ lhs: BabyEvent, _ rhs: BabyEvent) -> Bool {
        if lhs.occurredAtUtc != rhs.occurredAtUtc {
            return lhs.occurredAtUtc > rhs.occurredAtUtc
        }
        return lhs.id.uuidString > rhs.id.uuidString
    }

    public static func oldestFirst(_ lhs: BabyEvent, _ rhs: BabyEvent) -> Bool {
        if lhs.occurredAtUtc != rhs.occurredAtUtc {
            return lhs.occurredAtUtc < rhs.occurredAtUtc
        }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
