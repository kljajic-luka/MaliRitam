import Foundation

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

    private struct PostcardAccumulator {
        var sleepSpans: [(start: Date, end: Date)] = []
        var longestCompletedSleep: TimeInterval = 0
        var feedCount = 0
        var bottleVolumeMl = 0
        var wetDiapers = 0
        var dirtyDiapers = 0
        var unspecifiedDiapers = 0
        var diaperChanges = 0
        var tummyMinutes = 0

        mutating func record(_ event: BabyEvent, windowStart: Date, now: Date) {
            switch event.payload {
            case .sleep(let details):
                sleepSpans.append((start: event.occurredAtUtc, end: details.endedAtUtc))
                let clippedStart = max(event.occurredAtUtc, windowStart)
                let clippedEnd = min(details.endedAtUtc, now)
                if clippedEnd > clippedStart {
                    longestCompletedSleep = max(longestCompletedSleep, clippedEnd.timeIntervalSince(clippedStart))
                }
            case .feed(let details) where event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now:
                feedCount += 1
                if let volumeMl = details.volumeMl, volumeMl > 0 { bottleVolumeMl += volumeMl }
            case .diaper(let details) where event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now:
                recordDiaper(details.diaperType)
            case .tummyTime(let details) where event.occurredAtUtc >= windowStart && event.occurredAtUtc <= now:
                tummyMinutes += max(0, details.durationMinutes)
            case .feed, .diaper, .tummyTime:
                break
            }
        }

        private mutating func recordDiaper(_ diaperType: DiaperType?) {
            diaperChanges += 1
            switch diaperType {
            case .wet: wetDiapers += 1
            case .dirty: dirtyDiapers += 1
            case .both:
                wetDiapers += 1
                dirtyDiapers += 1
            case nil: unspecifiedDiapers += 1
            }
        }
    }

    public static func build(
        events: [BabyEvent],
        activeSleep: ActiveSleepDraft? = nil,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) -> FamilyPostcardSnapshot {
        let windowStart = now.addingTimeInterval(-24 * 3_600)
        var totals = PostcardAccumulator()

        for event in events where !event.isDeleted {
            totals.record(event, windowStart: windowStart, now: now)
        }
        if let activeSleep {
            let interval = activeSleep.resolvedCommitInterval(at: now, monotonic: monotonic)
            totals.sleepSpans.append((start: interval.startedAtUtc, end: interval.endedAtUtc))
        }

        let mergedSleep = SleepIntervals.merge(totals.sleepSpans, clippedTo: DateInterval(start: windowStart, end: now))
        let totalSleepSeconds = SleepIntervals.totalSeconds(mergedSleep)
        let isSleepActive = activeSleep != nil
        let hasAny =
            totalSleepSeconds > 0 || isSleepActive || totals.feedCount > 0 || totals.wetDiapers > 0
            || totals.dirtyDiapers > 0 || totals.unspecifiedDiapers > 0 || totals.tummyMinutes > 0

        return FamilyPostcardSnapshot(
            generatedAtUtc: now,
            totalSleepSeconds24h: totalSleepSeconds,
            isSleepActive: isSleepActive,
            feedCount24h: totals.feedCount,
            bottleVolumeMl24h: totals.bottleVolumeMl,
            wetDiaperCount24h: totals.wetDiapers,
            dirtyDiaperCount24h: totals.dirtyDiapers,
            unspecifiedDiaperCount24h: totals.unspecifiedDiapers,
            tummyTimeMinutes24h: totals.tummyMinutes,
            hasAnyRecords: hasAny,
            diaperChangeCount24h: totals.diaperChanges,
            longestCompletedSleepSeconds24h: totals.longestCompletedSleep > 0 ? totals.longestCompletedSleep : nil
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
