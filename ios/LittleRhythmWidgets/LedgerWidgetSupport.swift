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

    func hero(_ projection: WidgetProjection) -> LedgerWidgetHero {
        LedgerWidgetHero.sinceLastFeed(
            lastFeedUtc: projection.lastFeedUtc,
            now: now,
            timeZone: timeZone,
            locale: locale
        )
    }

    func stamp(_ date: Date?) -> String {
        LedgerWidgetStamp.stamp(date, now: now, timeZone: timeZone, locale: locale)
    }

    /// What VoiceOver says for an empty value instead of reading the dash.
    func spoken(_ value: String) -> String {
        LedgerWidgetStamp.spoken(value, locale: locale)
    }

    func sleepStamp(_ projection: WidgetProjection) -> String {
        LedgerWidgetStamp.sleep(
            start: projection.lastCompletedSleepStartUtc,
            end: projection.lastCompletedSleepEndUtc,
            now: now,
            timeZone: timeZone,
            locale: locale
        )
    }

    func value(_ category: LedgerWidgetCategory, _ projection: WidgetProjection) -> String {
        switch category {
        case .feed: return stamp(projection.lastFeedUtc)
        case .diaper: return stamp(projection.lastDiaperUtc)
        case .sleep: return sleepStamp(projection)
        }
    }
}

/// The widget hedgehog: colour art in full colour, the template silhouette in Tinted / Clear
/// (accented, never a white blob). Decorative, so hidden from VoiceOver.
struct LedgerMascotImage: View {
    let art: LedgerWidgetMascotArt

    var body: some View {
        artwork.accessibilityIgnoresInvertColors()
    }

    @ViewBuilder
    private var artwork: some View {
        switch art {
        case .color:
            Image("mascot_widget_idle")
                .resizable()
                .accessibilityHidden(true)
                .scaledToFit()
        case .silhouette:
            if #available(iOS 18.0, *) {
                Image("mascot_widget_idle_tinted")
                    .resizable()
                    .widgetAccentedRenderingMode(.accented)
                    .accessibilityHidden(true)
                    .scaledToFit()
            } else {
                Image("mascot_widget_idle_tinted")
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

/// Medium tile: icon + label on top, the value on its own line so ranges never truncate.
struct LedgerFactTile: View {
    let category: LedgerWidgetCategory
    let text: LedgerWidgetText
    let value: String
    let style: LedgerWidgetStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                LedgerCategoryIcon(category: category, style: style)
                Text(text.label(category))
                    .foregroundStyle(style.secondaryText)
                    .lineLimit(1)
            }
            .font(.caption2)
            LedgerValueText(value: value, style: style, minimumScale: 0.6)
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(style.tile(category))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(text.label(category)), \(text.spoken(value))")
    }
}

private struct LedgerCategoryIcon: View {
    let category: LedgerWidgetCategory
    let style: LedgerWidgetStyle

    var body: some View {
        Image(systemName: category.symbolName)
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
