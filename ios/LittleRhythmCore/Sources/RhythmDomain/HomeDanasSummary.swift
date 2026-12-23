import Foundation

/// Typed Layer 1 observation of the most recently recorded feed (no copy strings).
public struct HomeLastFeedSummary: Equatable, Sendable {
    public let occurredAtUtc: Date
    public let effectiveDateUtc: Date
    public let elapsedSeconds: TimeInterval
    public let method: FeedMethod?
    public let breastSide: BreastSide?
    public let volumeMl: Int?
    public let anchorUsed: FeedTimestampAnchor
    public let hasTimedDuration: Bool

    public init(
        occurredAtUtc: Date,
        effectiveDateUtc: Date? = nil,
        elapsedSeconds: TimeInterval,
        method: FeedMethod?,
        breastSide: BreastSide?,
        volumeMl: Int? = nil,
        anchorUsed: FeedTimestampAnchor = .start,
        hasTimedDuration: Bool = false
    ) {
        self.occurredAtUtc = occurredAtUtc
        self.effectiveDateUtc = effectiveDateUtc ?? occurredAtUtc
        self.elapsedSeconds = elapsedSeconds
        self.method = method
        self.breastSide = breastSide
        self.volumeMl = volumeMl
        self.anchorUsed = anchorUsed
        self.hasTimedDuration = hasTimedDuration
    }
}

/// Typed Layer 1 observation of the most recently recorded diaper (no copy strings).
public struct HomeLastDiaperSummary: Equatable, Sendable {
    public let occurredAtUtc: Date
    public let elapsedSeconds: TimeInterval
    public let diaperType: DiaperType?

    public init(occurredAtUtc: Date, elapsedSeconds: TimeInterval, diaperType: DiaperType?) {
        self.occurredAtUtc = occurredAtUtc
        self.elapsedSeconds = elapsedSeconds
        self.diaperType = diaperType
    }
}

/// Typed Layer 1 sleep state for Početna (`nil` when no active or completed sleep exists).
public enum HomeSleepState: Equatable, Sendable {
    case active(startedAtUtc: Date, elapsedSeconds: TimeInterval)
    case lastEnded(
        startedAtUtc: Date, endedAtUtc: Date,
        elapsedSinceEndedSeconds: TimeInterval, durationSeconds: TimeInterval
    )
}

/// Sparse-honest local-day totals for "Danas" (`nil` when no observations of that kind exist today).
public struct HomeTodayCounts: Equatable, Sendable {
    public let feedCount: Int?
    public let diaperCount: Int?
    public let wetDiaperCount: Int?
    public let totalSleepSeconds: TimeInterval?
    public let tummyTimeMinutes: Int?

    public var isEmpty: Bool {
        feedCount == nil && diaperCount == nil && wetDiaperCount == nil
            && totalSleepSeconds == nil && tummyTimeMinutes == nil
    }

    public init(
        feedCount: Int? = nil, diaperCount: Int? = nil, wetDiaperCount: Int? = nil,
        totalSleepSeconds: TimeInterval? = nil, tummyTimeMinutes: Int? = nil
    ) {
        self.feedCount = feedCount
        self.diaperCount = diaperCount
        self.wetDiaperCount = wetDiaperCount
        self.totalSleepSeconds = totalSleepSeconds
        self.tummyTimeMinutes = tummyTimeMinutes
    }
}

/// Pure hero display mode for Početna's last-feed telemetry (`D1` stale `> 24 h` rule).
public enum HomeFeedHeroPresentation: Equatable, Sendable {
    case empty
    case relative(elapsedSeconds: TimeInterval, anchorQualifier: FeedTimestampAnchor?)
    case staleAbsolute(effectiveDateUtc: Date)
    /// Night Calm: a still clock time ("Poslednje hranjenje u 02:14") instead of a ticking interval. The time already
    /// follows the caregiver's start/end anchor setting, so no "od početka" qualifier is shown next to it.
    case nightClock(effectiveDateUtc: Date)

    public var isStale: Bool {
        if case .staleAbsolute = self { return true }
        return false
    }
}

/// Pure, clock-injected, sparse-honest "Danas" observational summary for Početna.
/// Reuses `HomeSnapshot` and monotonic draft math; excludes `Dnevna nega` (`CareItem`/`CareEntry`) by type.
public struct HomeDanasSummary: Equatable, Sendable {
    public static let staleFeedThresholdSeconds: TimeInterval = 24 * 3_600

    public let generatedAtUtc: Date
    public let lastFeed: HomeLastFeedSummary?
    public let lastRecordedBreastSide: BreastSide?
    public let lastDiaper: HomeLastDiaperSummary?
    public let sleepState: HomeSleepState?
    public let today: HomeTodayCounts
    public let isEmpty: Bool

    public init(
        generatedAtUtc: Date, lastFeed: HomeLastFeedSummary? = nil,
        lastRecordedBreastSide: BreastSide? = nil, lastDiaper: HomeLastDiaperSummary? = nil,
        sleepState: HomeSleepState? = nil, today: HomeTodayCounts = HomeTodayCounts(), isEmpty: Bool = true
    ) {
        self.generatedAtUtc = generatedAtUtc
        self.lastFeed = lastFeed
        self.lastRecordedBreastSide = lastRecordedBreastSide
        self.lastDiaper = lastDiaper
        self.sleepState = sleepState
        self.today = today
        self.isEmpty = isEmpty
    }

    /// Resolves whether Početna's last-feed hero should display an empty dash, a relative interval (`<= 24 h`),
    /// or a quiet absolute date (`> 24 h`, hiding the start/end anchor qualifier).
    public static func feedHeroPresentation(
        for lastFeed: HomeLastFeedSummary?,
        staleThresholdSeconds: TimeInterval = staleFeedThresholdSeconds,
        nightClock: Bool = false
    ) -> HomeFeedHeroPresentation {
        guard let lastFeed else { return .empty }
        if lastFeed.elapsedSeconds > staleThresholdSeconds {
            return .staleAbsolute(effectiveDateUtc: lastFeed.effectiveDateUtc)
        }
        if nightClock {
            return .nightClock(effectiveDateUtc: lastFeed.effectiveDateUtc)
        }
        return .relative(
            elapsedSeconds: lastFeed.elapsedSeconds,
            anchorQualifier: lastFeed.hasTimedDuration ? lastFeed.anchorUsed : nil
        )
    }

    /// `nightClock` is true in Night Calm so the hero reads a still clock time instead of a counter.
    public func feedHeroPresentation(nightClock: Bool = false) -> HomeFeedHeroPresentation {
        Self.feedHeroPresentation(for: lastFeed, nightClock: nightClock)
    }

    /// Builds a `HomeDanasSummary` directly from events and optional active timer drafts.
    public static func build(
        events: [BabyEvent], activeSleep: ActiveSleepDraft? = nil, activeFeed: ActiveFeedDraft? = nil,
        clock: any Clock, calendar: Calendar? = nil, babyId: UUID? = nil,
        feedTimestampAnchor: FeedTimestampAnchor = .start
    ) -> HomeDanasSummary {
        let resolvedCal = resolveCalendar(calendar, timeZone: clock.timeZone)
        let activeEvents = events.filter { !$0.isDeleted && (babyId == nil || $0.babyId == babyId) }
        let scopedSleep = activeSleep.flatMap { (babyId == nil || $0.babyId == babyId) ? $0 : nil }
        let scopedFeed = activeFeed.flatMap { (babyId == nil || $0.babyId == babyId) ? $0 : nil }
        let home = HomeSnapshot.build(
            events: activeEvents, activeSleep: scopedSleep, activeFeed: scopedFeed,
            now: clock.now, timeZone: resolvedCal.timeZone
        )
        return build(
            home: home, events: activeEvents, clock: clock, calendar: resolvedCal,
            babyId: babyId, feedTimestampAnchor: feedTimestampAnchor
        )
    }

    /// Builds a `HomeDanasSummary` reusing `HomeSnapshot` without duplicating latest-event or side-memory logic.
    public static func build(
        home: HomeSnapshot, events: [BabyEvent], clock: any Clock, calendar: Calendar? = nil,
        babyId: UUID? = nil, feedTimestampAnchor: FeedTimestampAnchor = .start
    ) -> HomeDanasSummary {
        let now = clock.now
        let monotonic = clock.monotonicSample()
        let resolvedCal = resolveCalendar(calendar, timeZone: clock.timeZone)
        let activeEvents = events.filter { !$0.isDeleted && (babyId == nil || $0.babyId == babyId) }
        let scopedSleep = home.activeSleep.flatMap { (babyId == nil || $0.babyId == babyId) ? $0 : nil }
        let scopedFeed = home.activeFeed.flatMap { (babyId == nil || $0.babyId == babyId) ? $0 : nil }
        let todayStart = resolvedCal.startOfDay(for: now)
        let tomorrowStart = resolvedCal.date(byAdding: .day, value: 1, to: todayStart) ?? now.addingTimeInterval(86_400)

        let lastFeed: HomeLastFeedSummary? = home.lastFeed.flatMap { event in
            guard case .feed(let details) = event.payload else { return nil }
            let effectiveDate = feedTimestampAnchor.effectiveDate(for: event, now: now)
            return HomeLastFeedSummary(
                occurredAtUtc: event.occurredAtUtc,
                effectiveDateUtc: effectiveDate,
                elapsedSeconds: max(0, now.timeIntervalSince(effectiveDate)),
                method: details.method,
                breastSide: details.breastSide,
                volumeMl: details.volumeMl,
                anchorUsed: feedTimestampAnchor,
                hasTimedDuration: FeedTimestampAnchor.isTimedFeed(event)
            )
        }
        let lastDiaper: HomeLastDiaperSummary? = home.lastDiaper.flatMap { event in
            guard case .diaper(let details) = event.payload else { return nil }
            return HomeLastDiaperSummary(
                occurredAtUtc: event.occurredAtUtc, elapsedSeconds: max(0, now.timeIntervalSince(event.occurredAtUtc)),
                diaperType: details.diaperType
            )
        }
        let sleepState = buildSleepState(
            activeSleep: scopedSleep, lastCompletedSleep: home.lastCompletedSleep, now: now, monotonic: monotonic
        )
        let todayWindow = DateInterval(start: todayStart, end: tomorrowStart)
        let activeSpan = scopedSleep.map { draft -> (start: Date, end: Date) in
            let span = draft.resolvedCommitInterval(at: now, monotonic: monotonic)
            return (start: span.startedAtUtc, end: span.endedAtUtc)
        }
        let today = buildTodayCounts(
            events: activeEvents, activeSleepSpan: activeSpan, window: todayWindow, sleepWindow: todayWindow
        )
        let isEmpty =
            lastFeed == nil && lastDiaper == nil && sleepState == nil
            && today.isEmpty && home.lastTummyTime == nil && scopedFeed == nil

        return HomeDanasSummary(
            generatedAtUtc: now, lastFeed: lastFeed, lastRecordedBreastSide: home.lastBreastSideMemory?.side,
            lastDiaper: lastDiaper, sleepState: sleepState, today: today, isEmpty: isEmpty
        )
    }

    private static func resolveCalendar(_ calendar: Calendar?, timeZone: TimeZone) -> Calendar {
        if let calendar { return calendar }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        return gregorian
    }

    private static func buildSleepState(
        activeSleep: ActiveSleepDraft?, lastCompletedSleep: BabyEvent?, now: Date, monotonic: MonotonicSample?
    ) -> HomeSleepState? {
        if let activeSleep {
            return .active(
                startedAtUtc: activeSleep.startedAtUtc,
                elapsedSeconds: activeSleep.elapsedSeconds(at: now, monotonic: monotonic)
            )
        }
        guard let lastCompletedSleep, case .sleep(let details) = lastCompletedSleep.payload else { return nil }
        return .lastEnded(
            startedAtUtc: lastCompletedSleep.occurredAtUtc, endedAtUtc: details.endedAtUtc,
            elapsedSinceEndedSeconds: max(0, now.timeIntervalSince(details.endedAtUtc)),
            durationSeconds: max(0, details.endedAtUtc.timeIntervalSince(lastCompletedSleep.occurredAtUtc))
        )
    }

    /// Today's counts for `WidgetProjection`: excludes any sleep covered by a running sleep's start
    /// onward so the widget can add `now - max(activeStart, todayStart)` live without double-counting.
    public static func buildWidgetTodayCounts(
        events: [BabyEvent], activeSleep: ActiveSleepDraft? = nil,
        clock: any Clock, calendar: Calendar? = nil, babyId: UUID? = nil
    ) -> HomeTodayCounts {
        let now = clock.now
        let resolvedCal = resolveCalendar(calendar, timeZone: clock.timeZone)
        let activeEvents = events.filter { !$0.isDeleted && (babyId == nil || $0.babyId == babyId) }
        let scopedSleep = activeSleep.flatMap { (babyId == nil || $0.babyId == babyId) ? $0 : nil }
        let todayStart = resolvedCal.startOfDay(for: now)
        let tomorrowStart = resolvedCal.date(byAdding: .day, value: 1, to: todayStart) ?? now.addingTimeInterval(86_400)
        let todayWindow = DateInterval(start: todayStart, end: tomorrowStart)
        let sleepWindow: DateInterval?
        if let scopedSleep {
            let cutoff = min(max(scopedSleep.startedAtUtc, todayStart), tomorrowStart)
            sleepWindow = cutoff > todayStart ? DateInterval(start: todayStart, end: cutoff) : nil
        } else {
            sleepWindow = todayWindow
        }
        return buildTodayCounts(
            events: activeEvents, activeSleepSpan: nil, window: todayWindow, sleepWindow: sleepWindow
        )
    }

    private static func buildTodayCounts(
        events: [BabyEvent], activeSleepSpan: (start: Date, end: Date)?,
        window: DateInterval, sleepWindow: DateInterval?
    ) -> HomeTodayCounts {
        var feeds = 0
        var diapers = 0
        var wetDiapers = 0
        var sleepSpans: [(start: Date, end: Date)] = []
        var tummyCount = 0
        var tummyMin = 0

        for event in events {
            let inToday = event.occurredAtUtc >= window.start && event.occurredAtUtc < window.end
            switch event.payload {
            case .feed where inToday: feeds += 1
            case .diaper(let details) where inToday:
                diapers += 1
                if details.diaperType == .wet || details.diaperType == .both { wetDiapers += 1 }
            case .tummyTime(let details) where inToday:
                tummyCount += 1
                tummyMin += max(0, details.durationMinutes)
            case .sleep(let details):
                sleepSpans.append((start: event.occurredAtUtc, end: details.endedAtUtc))
            case .feed, .diaper, .tummyTime:
                break
            }
        }
        if let activeSleepSpan {
            sleepSpans.append(activeSleepSpan)
        }
        let sleepSec =
            sleepWindow.map { SleepIntervals.totalSeconds(SleepIntervals.merge(sleepSpans, clippedTo: $0)) } ?? 0
        return HomeTodayCounts(
            feedCount: feeds > 0 ? feeds : nil,
            diaperCount: diapers > 0 ? diapers : nil,
            wetDiaperCount: wetDiapers > 0 ? wetDiapers : nil,
            totalSleepSeconds: sleepSec > 0 ? sleepSec : nil,
            tummyTimeMinutes: tummyCount > 0 ? tummyMin : nil
        )
    }
}
