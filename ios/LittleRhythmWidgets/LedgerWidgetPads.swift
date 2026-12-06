import RhythmSharedBridge
import SwiftUI
import WidgetKit

/// The 1-tap pads (Spec §6.6, `ADR-036`). Each runs an app-process intent; the widget itself
/// never writes data. Meaning is icon + label, never colour alone.
enum LedgerWidgetPad {
    case feed
    case diaper
    case startSleep
    case endSleep

    var category: LedgerWidgetCategory {
        switch self {
        case .feed: return .feed
        case .diaper: return .diaper
        case .startSleep, .endSleep: return .sleep
        }
    }

    var symbolName: String {
        self == .endSleep ? "sunrise.fill" : category.symbolName
    }

    /// The sleep pad flips to "Završi san" while a sleep runs.
    static func sleep(isRunning: Bool) -> LedgerWidgetPad {
        isRunning ? .endSleep : .startSleep
    }
}

/// A ≥ 44 pt pad with a concentric 8 pt continuous corner inside the widget's rounded edge.
struct LedgerPadButton: View {
    let pad: LedgerWidgetPad
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        switch pad {
        case .feed: Button(intent: LedgerLogFeedWidgetIntent()) { label }.buttonStyle(.plain)
        case .diaper: Button(intent: LedgerLogDiaperWidgetIntent()) { label }.buttonStyle(.plain)
        case .startSleep: Button(intent: LedgerStartSleepWidgetIntent()) { label }.buttonStyle(.plain)
        case .endSleep: Button(intent: StopSleepLiveActivityIntent()) { label }.buttonStyle(.plain)
        }
    }

    private var label: some View {
        let title = text.padLabel(pad)
        return HStack(spacing: 4) {
            Image(systemName: pad.symbolName)
                .symbolRenderingMode(.hierarchical)
                .widgetAccentable()
                .accessibilityHidden(true)
            Text(title)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(style.ink(pad.category))
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(style.tile(pad.category))
        )
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint(text.padHint(pad))
        .accessibilityInputLabels([title])
    }
}

/// Medium column: today's count above its pad, so each number sits on the button it grows from.
struct LedgerCountPadColumn: View {
    let category: LedgerWidgetCategory
    let value: String
    let pad: LedgerWidgetPad
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
                Image(systemName: category.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(style.ink(category))
                    .widgetAccentable()
                    .accessibilityHidden(true)
                Text(value)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(value == LedgerWidgetStamp.empty ? style.secondaryText : style.primaryText)
                Text(text.pick("danas", "today"))
                    .foregroundStyle(style.secondaryText)
            }
            .font(.caption2)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                LedgerWidgetToday.spokenCount(label: text.label(category), value: value, locale: text.locale)
            )
            LedgerPadButton(pad: pad, text: text, style: style)
        }
        .frame(maxWidth: .infinity)
    }
}

/// "Spava 0:42" over "od 13:20", read as one VoiceOver element.
struct LedgerSleepRunningBlock: View {
    let running: LedgerWidgetSleepRunning
    let style: LedgerWidgetStyle
    var headlineFont: Font = .system(.title2, design: .rounded, weight: .bold)

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(running.headline)
                .font(headlineFont)
                .monospacedDigit()
                .foregroundStyle(style.ink(.sleep))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .widgetAccentable()
            if !running.detail.isEmpty {
                Text(running.detail)
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(style.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(running.accessibilityLabel)
    }
}
