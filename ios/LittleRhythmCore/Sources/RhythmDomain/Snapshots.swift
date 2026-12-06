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
public enum CheckupRange: String, Codable, CaseIterable, Sendable {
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
        let y = comps.year ?? 1970
        let m = comps.month ?? 1
        let d = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", y, m, d)
    }
}

/// Strictly factual, sparse-safe 24-hour snapshot for Family Postcard ("Dnevna razglednica").
/// Strictly excludes Nega i terapija (`CareItem`/`CareEntry`).
public struct FamilyPostcardSnapshot: Equatable, Sendable {
    public let generatedAtUtc: Date
    public let totalSleepSeconds24h: TimeInterval
    public let longestCompletedSleepSeconds24h: TimeInterval?
    public let isSleepActive: Bool
    public let feedCount24h: Int
    public let bottleVolumeMl24h: Int
    public let wetDiaperCount24h: Int
    public let dirtyDiaperCount24h: Int
    public let unspecifiedDiaperCount24h: Int
    public let diaperChangeCount24h: Int
    public let tummyTimeMinutes24h: Int
    public let hasAnyRecords: Bool

    public init(
        generatedAtUtc: Date,
        totalSleepSeconds24h: TimeInterval,
        isSleepActive: Bool,
        feedCount24h: Int,
        bottleVolumeMl24h: Int,
        wetDiaperCount24h: Int,
        dirtyDiaperCount24h: Int,
        unspecifiedDiaperCount24h: Int,
        tummyTimeMinutes24h: Int,
        hasAnyRecords: Bool,
        diaperChangeCount24h: Int,
        longestCompletedSleepSeconds24h: TimeInterval? = nil
    ) {
        self.generatedAtUtc = generatedAtUtc
        self.totalSleepSeconds24h = totalSleepSeconds24h
        self.longestCompletedSleepSeconds24h = longestCompletedSleepSeconds24h
        self.isSleepActive = isSleepActive
        self.feedCount24h = feedCount24h
        self.bottleVolumeMl24h = bottleVolumeMl24h
        self.wetDiaperCount24h = wetDiaperCount24h
        self.dirtyDiaperCount24h = dirtyDiaperCount24h
        self.unspecifiedDiaperCount24h = unspecifiedDiaperCount24h
        self.diaperChangeCount24h = diaperChangeCount24h
        self.tummyTimeMinutes24h = tummyTimeMinutes24h
        self.hasAnyRecords = hasAnyRecords
    }

    public static func build(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft? = nil,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) -> FamilyPostcardSnapshot {
        let windowStart = now.addingTimeInterval(-24 * 3600)
        var totalSleepSeconds: TimeInterval = 0
        var longestCompletedSleep: TimeInterval = 0
        var isSleepActive = false
        var feedCount = 0
        var bottleVolumeMl = 0
        var wetDiapers = 0
        var dirtyDiapers = 0
        var unspecifiedDiapers = 0
        var diaperChanges = 0
        var tummyMinutes = 0

        for event in events where !event.isDeleted {
            switch event.payload {
            case .sleep(let details):
                let s = max(event.occurredAtUtc, windowStart)
                let e = min(details.endedAtUtc, now)
                if e > s {
                    let duration = e.timeIntervalSince(s)
                    totalSleepSeconds += duration
                    longestCompletedSleep = max(longestCompletedSleep, duration)
                }
            case .feed(let details):
                if event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now {
                    feedCount += 1
                    if let ml = details.volumeMl, ml > 0 {
                        bottleVolumeMl += ml
                    }
                }
            case .diaper(let details):
                if event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now {
                    diaperChanges += 1
                    switch details.diaperType {
                    case .wet:
                        wetDiapers += 1
                    case .dirty:
                        dirtyDiapers += 1
                    case .both:
                        wetDiapers += 1
                        dirtyDiapers += 1
                    case nil:
                        unspecifiedDiapers += 1
                    }
                }
            case .tummyTime(let details):
                if event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now {
                    tummyMinutes += max(0, details.durationMinutes)
                }
            }
        }

        if let activeSleep {
            isSleepActive = true
            let interval = activeSleep.resolvedCommitInterval(at: now, monotonic: monotonic)
            let s = max(interval.startedAtUtc, windowStart)
            let e = min(interval.endedAtUtc, now)
            if e > s {
                totalSleepSeconds += e.timeIntervalSince(s)
            }
        }

        let hasAny =
            totalSleepSeconds > 0
            || isSleepActive
            || feedCount > 0
            || wetDiapers > 0
            || dirtyDiapers > 0
            || unspecifiedDiapers > 0
            || tummyMinutes > 0

        return FamilyPostcardSnapshot(
            generatedAtUtc: now,
            totalSleepSeconds24h: totalSleepSeconds,
            isSleepActive: isSleepActive,
            feedCount24h: feedCount,
            bottleVolumeMl24h: bottleVolumeMl,
            wetDiaperCount24h: wetDiapers,
            dirtyDiaperCount24h: dirtyDiapers,
            unspecifiedDiaperCount24h: unspecifiedDiapers,
            tummyTimeMinutes24h: tummyMinutes,
            hasAnyRecords: hasAny,
            diaperChangeCount24h: diaperChanges,
            longestCompletedSleepSeconds24h: longestCompletedSleep > 0 ? longestCompletedSleep : nil
        )
    }
}

/// Structured checkup report model decoupled from any PDF renderer (Release 1.0 boundary).
public struct CheckupReportData: Equatable, Sendable {
    public let babyNickname: String?
    public let birthDateIso: String?
    public let developmentalStage: DevelopmentalStage?
    public let feedingMode: FeedingMode
    public let volumeUnit: VolumeUnit
    public let range: CheckupRange
    public let checkup: CheckupSnapshot
    public let displayTimeZoneId: String
    public let generatedAtUtc: Date

    public init(
        babyNickname: String?,
        birthDateIso: String?,
        developmentalStage: DevelopmentalStage?,
        feedingMode: FeedingMode,
        volumeUnit: VolumeUnit,
        range: CheckupRange,
        checkup: CheckupSnapshot,
        displayTimeZoneId: String,
        generatedAtUtc: Date
    ) {
        self.babyNickname = babyNickname
        self.birthDateIso = birthDateIso
        self.developmentalStage = developmentalStage
        self.feedingMode = feedingMode
        self.volumeUnit = volumeUnit
        self.range = range
        self.checkup = checkup
        self.displayTimeZoneId = displayTimeZoneId
        self.generatedAtUtc = generatedAtUtc
    }
}

public enum ReportDataBuilder {
    public static func buildCheckupReport(
        events: [BabyEvent],
        baby: BabyProfile?,
        range: CheckupRange,
        now: Date,
        timeZone: TimeZone
    ) -> CheckupReportData {
        let checkup = CheckupSnapshot.build(
            events: events,
            range: range,
            now: now,
            timeZone: timeZone
        )
        let stage = DevelopmentalStage.resolve(
            birthDateIso: baby?.birthDateIso,
            manualStage: baby?.manualStage,
            now: now,
            timeZone: timeZone
        )
        return CheckupReportData(
            babyNickname: baby?.nickname,
            birthDateIso: baby?.birthDateIso,
            developmentalStage: stage,
            feedingMode: baby?.feedingMode ?? .combo,
            volumeUnit: baby?.volumeUnit ?? .ml,
            range: range,
            checkup: checkup,
            displayTimeZoneId: timeZone.identifier,
            generatedAtUtc: now
        )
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
