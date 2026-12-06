import Foundation

/// How WidgetKit is drawing the Home Screen widget (Spec §6.6, `ADR-034`).
/// Mirrors `WidgetRenderingMode` so the layout rules can be tested on Linux.
public enum LedgerWidgetSurface: Sendable, Equatable {
    /// Normal Home Screen: tokens, category tints and the colour hedgehog.
    case fullColor
    /// Tinted / Clear Home Screen: the system tints accentable content.
    case accented
    /// Lock Screen and StandBy night (red) mode: luminance only.
    case vibrant
}

/// Which hedgehog asset the widget draws, if any.
public enum LedgerWidgetMascotArt: Sendable, Equatable {
    /// Full-colour widget art (`mascot_widget_*` Any + Dark appearances).
    case color
    /// Template silhouette (`mascot_widget_*_tinted`), never a white blob.
    case silhouette

    public func assetName(for pose: LedgerWidgetMascotPose = .idle) -> String {
        switch (self, pose) {
        case (.color, .idle):
            return "mascot_widget_idle"
        case (.color, .sleep):
            return "mascot_widget_sleep"
        case (.color, .heart):
            return "mascot_widget_heart"
        case (.silhouette, .sleep):
            return "mascot_widget_sleep_tinted"
        case (.silhouette, .idle), (.silhouette, .heart):
            return "mascot_widget_idle_tinted"
        }
    }
}

/// Pure hedgehog pose selection for the widget (Zajedno D15/D19 + running sleep).
public enum LedgerWidgetMascotPose: String, Sendable, Equatable {
    case idle
    case sleep
    case heart

    public static func resolve(projection: WidgetProjection, isStale: Bool) -> LedgerWidgetMascotPose {
        if isStale {
            return .idle
        }
        if projection.lastPartnerHugAtUtc != nil {
            return .heart
        }
        if projection.activeSleepStartedAtUtc != nil {
            return .sleep
        }
        return .idle
    }
}

/// Pure layout decision for the `LatestLedgerWidget` (Spec §6.6).
public struct LedgerWidgetPresentation: Sendable, Equatable {
    /// `nil` hides the hedgehog (StandBy: large numbers only).
    public let mascot: LedgerWidgetMascotArt?
    /// Category tints (feed / diaper / sleep) are drawn only in full colour.
    public let usesCategoryTints: Bool
    /// StandBy (no container background): large bold numbers, no hedgehog.
    public let isStandBy: Bool

    public init(mascot: LedgerWidgetMascotArt?, usesCategoryTints: Bool, isStandBy: Bool) {
        self.mascot = mascot
        self.usesCategoryTints = usesCategoryTints
        self.isStandBy = isStandBy
    }

    public static func resolve(
        surface: LedgerWidgetSurface,
        showsContainerBackground: Bool
    ) -> LedgerWidgetPresentation {
        let isStandBy = !showsContainerBackground
        let mascot: LedgerWidgetMascotArt?
        if isStandBy {
            mascot = nil
        } else {
            mascot = surface == .fullColor ? .color : .silhouette
        }
        return LedgerWidgetPresentation(
            mascot: mascot,
            usesCategoryTints: surface == .fullColor && !isStandBy,
            isStandBy: isStandBy
        )
    }
}

/// The "Od hranjenja" hero of the small widget: facts only, no targets or judgement.
public struct LedgerWidgetHero: Sendable, Equatable {
    /// Compact time since the last feed (`"45 min"`, `"2 h 10 min"`), or `nil`.
    public let elapsedText: String?
    /// The clock of the last feed (`"u 13:20"` / `"at 13:20"`) or the empty-state line.
    public let detailText: String
    /// Spelled-out elapsed time for VoiceOver (`"2 sata i 10 minuta"`), never `"h"` / `"<"`.
    public let spokenElapsedText: String?

    public init(elapsedText: String?, detailText: String, spokenElapsedText: String? = nil) {
        self.elapsedText = elapsedText
        self.detailText = detailText
        self.spokenElapsedText = spokenElapsedText
    }

    /// After this, a "since" figure stops being useful at a glance; show the day and clock instead.
    public static let elapsedCapSeconds: TimeInterval = 24 * 3600

    public static func sinceLastFeed(
        lastFeedUtc: Date?,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale,
        isStale: Bool = false
    ) -> LedgerWidgetHero {
        guard let lastFeedUtc else {
            return LedgerWidgetHero(
                elapsedText: nil,
                detailText: locale == .srLatn ? "Još nema hranjenja" : "No feed yet"
            )
        }
        let clock = SerbianFormatter.formatClock24(lastFeedUtc, in: timeZone)
        let elapsed = max(0, now.timeIntervalSince(lastFeedUtc))
        if isStale {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let isSameDay = calendar.isDate(lastFeedUtc, inSameDayAs: now)
            let detail =
                isSameDay
                ? (locale == .srLatn ? "u \(clock)" : "at \(clock)")
                : LedgerWidgetStamp.stamp(lastFeedUtc, now: now, timeZone: timeZone, locale: locale)
            return LedgerWidgetHero(elapsedText: nil, detailText: detail)
        }
        guard elapsed < elapsedCapSeconds else {
            let stamp = LedgerWidgetStamp.stamp(lastFeedUtc, now: now, timeZone: timeZone, locale: locale)
            return LedgerWidgetHero(elapsedText: nil, detailText: stamp)
        }
        let spoken =
            elapsed < 60
            ? (locale == .srLatn ? "manje od minuta" : "less than a minute")
            : SerbianFormatter.formatDuration(seconds: elapsed, locale: locale)
        return LedgerWidgetHero(
            elapsedText: SerbianFormatter.formatCompactDuration(seconds: elapsed),
            detailText: locale == .srLatn ? "u \(clock)" : "at \(clock)",
            spokenElapsedText: spoken
        )
    }

    /// Spoken form for VoiceOver ("Od hranjenja, 2 sata i 10 minuta, u 13:20").
    public func accessibilityLabel(locale: AppLocale, isStale: Bool = false) -> String {
        let title = LedgerWidgetHero.title(locale: locale, isStale: isStale)
        guard let spoken = spokenElapsedText ?? elapsedText else { return "\(title), \(detailText)" }
        return "\(title), \(spoken), \(detailText)"
    }

    public static func title(locale: AppLocale, isStale: Bool = false) -> String {
        if isStale {
            return locale == .srLatn ? "Poslednje hranjenje" : "Last feed"
        }
        return locale == .srLatn ? "Od hranjenja" : "Since last feed"
    }
}

/// Short widget timestamps: a full weekday heading never fits a widget row (Spec §6.6).
public enum LedgerWidgetStamp {
    /// Shown for a fact with no entry yet; VoiceOver says `spokenEmpty` instead.
    public static let empty = "—"

    /// `"13:20"` today, `"Juče · 13:20"` yesterday, `"pre 2 dana"` from two calendar days back.
    public static func stamp(_ date: Date?, now: Date, timeZone: TimeZone, locale: AppLocale) -> String {
        guard let date else { return empty }
        let clock = SerbianFormatter.formatClock24(date, in: timeZone)
        return dated(date, text: clock, now: now, timeZone: timeZone, locale: locale)
    }

    /// The last completed sleep: `"11:40–12:55"`, `"Juče · 11:40–12:55"`, or `"pre 2 dana"`.
    public static func sleep(start: Date?, end: Date?, now: Date, timeZone: TimeZone, locale: AppLocale) -> String {
        guard let start, let end else {
            return stamp(end ?? start, now: now, timeZone: timeZone, locale: locale)
        }
        let range =
            "\(SerbianFormatter.formatClock24(start, in: timeZone))–"
            + SerbianFormatter.formatClock24(end, in: timeZone)
        return dated(end, text: range, now: now, timeZone: timeZone, locale: locale)
    }

    /// What VoiceOver reads instead of the dash.
    public static func spoken(_ value: String, locale: AppLocale) -> String {
        guard value == empty else { return value }
        return locale == .srLatn ? "nema zapisa" : "no entry"
    }

    private static func dated(_ date: Date, text: String, now: Date, timeZone: TimeZone, locale: AppLocale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let days =
            calendar.dateComponents(
                [.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)
            ).day ?? 0
        switch days {
        case ...0:
            return text
        case 1:
            return locale == .srLatn ? "Juče · \(text)" : "Yesterday · \(text)"
        default:
            switch locale {
            case .srLatn:
                return "pre \(SerbianFormatter.formatPlural(count: days, one: "dan", few: "dana", many: "dana"))"
            case .en:
                return "\(days) days ago"
            }
        }
    }
}

/// Timeline entry dates so "Od hranjenja" stays minute-accurate without a 1 Hz timer.
public enum LedgerWidgetSchedule {
    /// One entry per minute for this many minutes, then WidgetKit reloads.
    public static let horizonMinutes = 60

    /// `now`, then every whole minute after it, up to `horizonMinutes` minutes, plus a boundary
    /// entry right when Zajedno freshness crosses `> 30 min` if within the horizon.
    public static func entryDates(
        from now: Date,
        zajednoSyncedAtUtc: Date? = nil
    ) -> [Date] {
        let nextMinute = (now.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60 + 60
        var dates = [now]
        for step in 0..<horizonMinutes {
            dates.append(Date(timeIntervalSinceReferenceDate: nextMinute + Double(step) * 60))
        }
        if let zajednoSyncedAtUtc {
            let staleBoundary = zajednoSyncedAtUtc.addingTimeInterval(
                LedgerWidgetFreshness.staleThresholdSeconds + 1
            )
            if let last = dates.last, staleBoundary > now, staleBoundary <= last, !dates.contains(staleBoundary) {
                dates.append(staleBoundary)
                dates.sort()
            }
        }
        return dates
    }
}
