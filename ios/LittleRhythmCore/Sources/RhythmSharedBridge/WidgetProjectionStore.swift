import Foundation
import RhythmDomain

/// Writes and purges the sanitized `WidgetProjection.json` in the App Group container: last
/// feed/diaper/sleep times, the running sleep start and today's three counts (`ADR-036`).
/// Never stores baby names, notes, stool notes, sleep tags, or `Dnevna nega` data.
public actor WidgetProjectionStore {
    private let fileURL: URL?

    public init(fileURL: URL?) {
        self.fileURL = fileURL
    }

    public init(appGroupIdentifier: String = DatabaseLocator.resolvedAppGroupIdentifier()) {
        self.fileURL = DatabaseLocator.widgetProjectionURL(appGroupIdentifier: appGroupIdentifier)
    }

    public func write(_ projection: WidgetProjection) throws {
        guard let fileURL else { return }

        let fileManager = FileManager.default
        let dirURL = fileURL.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: dirURL.path) {
            try fileManager.createDirectory(
                at: dirURL,
                withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700]
            )
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(projection)
        try data.write(to: fileURL, options: [.atomic])

        #if canImport(Darwin)
        var excludedURL = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = DeviceBackupFileRole.widgetProjection.isExcludedFromBackup
        do {
            try excludedURL.setResourceValues(values)
        } catch {
            throw StorageError.backupExclusionFailed(error.localizedDescription)
        }
        #endif

        #if os(iOS)
        do {
            try fileManager.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
                ofItemAtPath: fileURL.path
            )
        } catch {
            throw StorageError.fileProtectionFailed(error.localizedDescription)
        }
        #endif
    }

    public func read() throws -> WidgetProjection? {
        guard let fileURL else { return nil }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return nil
        }
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(WidgetProjection.self, from: data)
    }

    public func purge() throws {
        guard let fileURL else { return }
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }
    }

    public static func buildProjection(
        from home: HomeSnapshot,
        babyId: UUID,
        locale: AppLocale,
        now: Date,
        feedTimestampAnchor: FeedTimestampAnchor = .start,
        today: WidgetProjectionToday? = nil,
        zajednoSyncedAtUtc: Date? = nil,
        lastPartnerHugAtUtc: Date? = nil
    ) -> WidgetProjection {
        let sleepStart = home.lastCompletedSleep?.occurredAtUtc
        let sleepEnd: Date?
        if let sleep = home.lastCompletedSleep, case .sleep(let details) = sleep.payload {
            sleepEnd = details.endedAtUtc
        } else {
            sleepEnd = nil
        }

        let effectiveLastFeed = home.lastFeed.map {
            feedTimestampAnchor.effectiveDate(for: $0, now: now)
        }

        return WidgetProjection(
            locale: locale,
            babyId: babyId,
            lastFeedUtc: effectiveLastFeed,
            lastDiaperUtc: home.lastDiaper?.occurredAtUtc,
            lastCompletedSleepStartUtc: sleepStart,
            lastCompletedSleepEndUtc: sleepEnd,
            updatedAtUtc: now,
            activeSleepStartedAtUtc: home.activeSleep?.startedAtUtc,
            todayStartUtc: today?.startUtc,
            todayFeedCount: today?.counts.feedCount,
            todayDiaperCount: today?.counts.diaperCount,
            todayCompletedSleepSeconds: today?.counts.totalSleepSeconds.map { Int($0.rounded()) },
            zajednoSyncedAtUtc: zajednoSyncedAtUtc,
            lastPartnerHugAtUtc: lastPartnerHugAtUtc
        )
    }
}

/// Today's counts for the widget, tagged with the local midnight they belong to (`ADR-036`).
/// `counts` must exclude any sleep covered by the running sleep (the widget adds that part live).
public struct WidgetProjectionToday: Equatable, Sendable {
    public let startUtc: Date
    public let counts: HomeTodayCounts

    public init(startUtc: Date, counts: HomeTodayCounts) {
        self.startUtc = startUtc
        self.counts = counts
    }
}
