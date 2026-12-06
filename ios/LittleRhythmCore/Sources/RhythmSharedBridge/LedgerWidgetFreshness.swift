import Foundation
import RhythmContent
import RhythmDomain

/// Pure Zajedno partner widget freshness & hug indicator math (`D15`, `D19`).
public struct LedgerWidgetFreshness: Equatable, Sendable {
    public static let staleThresholdSeconds: TimeInterval = 30 * 60

    public let syncedAtUtc: Date
    public let isStale: Bool

    public init(syncedAtUtc: Date, isStale: Bool) {
        self.syncedAtUtc = syncedAtUtc
        self.isStale = isStale
    }

    public static func resolve(projection: WidgetProjection, now: Date) -> LedgerWidgetFreshness? {
        guard let syncedAt = projection.zajednoSyncedAtUtc else { return nil }
        let elapsed = now.timeIntervalSince(syncedAt)
        return LedgerWidgetFreshness(
            syncedAtUtc: syncedAt,
            isStale: elapsed > staleThresholdSeconds
        )
    }

    public func label(now: Date, timeZone: TimeZone, locale: AppLocale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let clock = SerbianFormatter.formatClock24(syncedAtUtc, in: timeZone)
        if calendar.isDate(syncedAtUtc, inSameDayAs: now) {
            return locale == .srLatn ? "Ažurirano u \(clock)" : "Updated at \(clock)"
        }
        let stamp = LedgerWidgetStamp.stamp(syncedAtUtc, now: now, timeZone: timeZone, locale: locale)
        return locale == .srLatn ? "Ažurirano · \(stamp)" : "Updated · \(stamp)"
    }

    public static func hugIndicatorText(locale: AppLocale) -> String {
        locale == .srLatn ? "Stigao je zagrljaj" : "Hug received"
    }
}
