import Foundation
import RhythmSharedBridge
import SwiftUI
import WidgetKit

/// The three facts the widget may show; meaning is always icon + label, never colour alone.
enum LedgerWidgetCategory {
    case feed
    case diaper
    case sleep

    var symbolName: String {
        switch self {
        case .feed: return "drop.fill"
        case .diaper: return "leaf.fill"
        case .sleep: return "moon.zzz.fill"
        }
    }
}

/// Colours per rendering mode: tokens in full colour; `.primary` / `.secondary` hierarchy in
/// Tinted, Clear, vibrant and StandBy, so the system tint always reads (Spec §6.6).
struct LedgerWidgetStyle {
    let palette: WidgetNotebookPalette
    let presentation: LedgerWidgetPresentation

    private var tinted: Bool { presentation.usesCategoryTints }

    var primaryText: Color { tinted ? palette.primaryText : .primary }
    var secondaryText: Color { tinted ? palette.secondaryText : .secondary }

    func ink(_ category: LedgerWidgetCategory) -> Color {
        guard tinted else { return .primary }
        switch category {
        case .feed: return palette.tintFeedInk
        case .diaper: return palette.tintDiaperInk
        case .sleep: return palette.tintSleepInk
        }
    }

    func tile(_ category: LedgerWidgetCategory) -> Color {
        guard tinted else { return Color.primary.opacity(0.08) }
        switch category {
        case .feed: return palette.tintFeed
        case .diaper: return palette.tintDiaper
        case .sleep: return palette.tintSleep
        }
    }
}

/// Bilingual copy and timestamps for the widget (`sr-Latn` Ekavica + `en`).
struct LedgerWidgetText {
    let locale: AppLocale
    let now: Date
    let timeZone: TimeZone

    func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    func label(_ category: LedgerWidgetCategory) -> String {
        switch category {
        case .feed: return pick("Hranjenje", "Feed")
        case .diaper: return pick("Pelena", "Diaper")
        case .sleep: return pick("Spavanje", "Sleep")
        }
    }

    func freshness(_ projection: WidgetProjection) -> LedgerWidgetFreshness? {
        LedgerWidgetFreshness.resolve(projection: projection, now: now)
    }

    func isStale(_ projection: WidgetProjection) -> Bool {
        freshness(projection)?.isStale == true
    }

    func heroTitle(_ projection: WidgetProjection) -> String {
        LedgerWidgetHero.title(locale: locale, isStale: isStale(projection))
    }

    func hero(_ projection: WidgetProjection) -> LedgerWidgetHero {
        LedgerWidgetHero.sinceLastFeed(
            lastFeedUtc: projection.lastFeedUtc,
            now: now,
            timeZone: timeZone,
            locale: locale,
            isStale: isStale(projection)
        )
    }

    func stamp(_ date: Date?) -> String {
        LedgerWidgetStamp.stamp(date, now: now, timeZone: timeZone, locale: locale)
    }

    /// What VoiceOver says for an empty value instead of reading the dash.
    func spoken(_ value: String) -> String {
        LedgerWidgetStamp.spoken(value, locale: locale)
    }

    /// Today's counts, or `nil` for a projection from another day (shown as dashes).
    func today(_ projection: WidgetProjection) -> LedgerWidgetTodayCounts? {
        LedgerWidgetToday.counts(projection: projection, now: now, timeZone: timeZone)
    }

    func sleepRunning(_ projection: WidgetProjection) -> LedgerWidgetSleepRunning? {
        let stale = isStale(projection)
        return projection.activeSleepStartedAtUtc.map {
            LedgerWidgetSleepRunning.make(
                startedAtUtc: $0,
                now: now,
                timeZone: timeZone,
                locale: locale,
                isStale: stale
            )
        }
    }

    func mascotPose(_ projection: WidgetProjection) -> LedgerWidgetMascotPose {
        LedgerWidgetMascotPose.resolve(projection: projection, isStale: isStale(projection))
    }

    func hugIndicator(_ projection: WidgetProjection) -> String? {
        guard !isStale(projection), projection.lastPartnerHugAtUtc != nil else { return nil }
        return LedgerWidgetFreshness.hugIndicatorText(locale: locale)
    }

    func padLabel(_ pad: LedgerWidgetPad) -> String {
        switch pad {
        case .feed: return pick("Hranjenje", "Feed")
        case .diaper: return pick("Pelena", "Diaper")
        case .startSleep: return pick("Spavanje", "Sleep")
        case .endSleep: return pick("Završi san", "End sleep")
        }
    }

    func padHint(_ pad: LedgerWidgetPad) -> String {
        switch pad {
        case .feed, .diaper: return pick("Beleži sada", "Logs now")
        case .startSleep: return pick("Pokreće tajmer spavanja", "Starts the sleep timer")
        case .endSleep: return pick("Čuva spavanje", "Saves the sleep")
        }
    }
}

/// The widget hedgehog: colour art in full colour, the template silhouette in Tinted / Clear
/// (accented, never a white blob). Decorative, so hidden from VoiceOver.
struct LedgerMascotImage: View {
    let art: LedgerWidgetMascotArt
    var pose: LedgerWidgetMascotPose = .idle
    var isStale: Bool = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            artwork
                .accessibilityIgnoresInvertColors()
            if art == .silhouette && pose == .heart {
                Image(systemName: "heart.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.primary)
                    .widgetAccentable()
                    .accessibilityHidden(true)
            }
        }
        .animation(isStale ? nil : .smooth(duration: 0.35), value: pose)
    }

    @ViewBuilder
    private var artwork: some View {
        let name = art.assetName(for: pose)
        switch art {
        case .color:
            Image(name)
                .resizable()
                .accessibilityHidden(true)
                .scaledToFit()
        case .silhouette:
            if #available(iOS 18.0, *) {
                Image(name)
                    .resizable()
                    .widgetAccentedRenderingMode(.accented)
                    .accessibilityHidden(true)
                    .scaledToFit()
            } else {
                Image(name)
                    .resizable()
                    .renderingMode(.template)
                    .accessibilityHidden(true)
                    .scaledToFit()
                    .widgetAccentable()
            }
        }
    }
}

/// One fact row: icon + label + time; read as a single VoiceOver element.
struct LedgerFactRow: View {
    let category: LedgerWidgetCategory
    let text: LedgerWidgetText
    let value: String
    let style: LedgerWidgetStyle
    var font: Font = .caption2

    var body: some View {
        HStack(spacing: 4) {
            LedgerCategoryIcon(category: category, style: style)
            Text(text.label(category))
                .foregroundStyle(style.secondaryText)
                .lineLimit(1)
            Spacer(minLength: 4)
            LedgerValueText(value: value, style: style)
        }
        .font(font)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(text.label(category)), \(text.spoken(value))")
    }
}

private struct LedgerCategoryIcon: View {
    let category: LedgerWidgetCategory
    let style: LedgerWidgetStyle

    var body: some View {
        Image(systemName: category.symbolName)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(style.ink(category))
            .widgetAccentable()
            .accessibilityHidden(true)
    }
}

private struct LedgerValueText: View {
    let value: String
    let style: LedgerWidgetStyle
    var minimumScale: CGFloat = 0.75

    var body: some View {
        Text(value)
            .fontWeight(.semibold)
            .monospacedDigit()
            .foregroundStyle(value == LedgerWidgetStamp.empty ? style.secondaryText : style.primaryText)
            .lineLimit(1)
            .minimumScaleFactor(minimumScale)
    }
}
