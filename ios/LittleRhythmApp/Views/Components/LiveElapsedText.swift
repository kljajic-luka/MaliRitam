import LittleRhythmCore
import SwiftUI

/// Lightweight ADR-025 leaf view isolating `1.0 s` sleep elapsed ticks so parent `ScrollView`s
/// stay at `60.0 s` cadence (`120 Hz` ProMotion scroll budget).
struct LiveSleepElapsedText: View {
    let draft: ActiveSleepDraft
    let store: AppStore
    let palette: NurseryPalette
    let locale: AppLocale
    var textStyle: Font.TextStyle = .title2

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let elapsed = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let elapsedText = formatHMS(elapsed)
            let spokenDuration = SerbianFormatter.formatDuration(seconds: elapsed, locale: locale)

            Text(elapsedText)
                .heroNumber(textStyle, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: elapsedText)
                .accessibilityValue(spokenDuration)
        }
    }

    private func formatHMS(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
}

/// Lightweight ADR-025 leaf view isolating `1.0 s` active nursing ticks on `HomeActiveFeedStrip`.
struct LiveFeedStripElapsedReadout: View {
    let draft: ActiveFeedDraft
    let store: AppStore
    let palette: NurseryPalette
    let locale: AppLocale
    let activeSideTitle: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: draft.isPaused ? 60.0 : 1.0)) { context in
            let counts = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let activeSeconds = draft.activeSide == .right ? counts.right : counts.left
            let activeClockText = formatMinutesSeconds(activeSeconds)
            let totalClockText = formatMinutesSeconds(counts.total)
            let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

            VStack(
                alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing,
                spacing: NotebookSpacing.xxs
            ) {
                Text("\(activeSideTitle): \(activeClockText)")
                    .number(.title3, weight: .semibold)
                    .foregroundStyle(palette.primaryText)
                    .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                    .motion(.number, value: activeClockText)
                Text("\(store.l10n.feedTotalLabel): \(totalClockText)")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                    .motion(.number, value: totalClockText)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                "\(activeSideTitle): \(activeClockText), \(store.l10n.feedTotalLabel): \(totalClockText)"
            )
            .accessibilityValue(spokenTotal)
        }
    }
}

/// Lightweight ADR-025 leaf view isolating `1.0 s` total nursing ticks inside `FeedNursingTimerSection`.
struct LiveFeedTotalElapsedText: View {
    let draft: ActiveFeedDraft
    let store: AppStore
    let palette: NurseryPalette
    let locale: AppLocale

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: draft.isPaused ? 60.0 : 1.0)) { context in
            let counts = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let formattedTotal = formatMinutesSeconds(counts.total)
            let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

            Text(formattedTotal)
                .heroNumber(.largeTitle, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: formattedTotal)
                .accessibilityValue(spokenTotal)
        }
    }
}

/// Static semantic active-timer badge rendered under `accessibilityReduceMotion` so active
/// sleep and nursing timers stay unmistakably live without pulsing opacity (`ADR-025`).
struct LiveActiveReduceMotionBadge: View {
    let title: String
    let tint: Color
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        if reduceMotion {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, NotebookSpacing.xs)
                .padding(.vertical, 2)
                .background(Capsule().fill(palette.elevatedSurface))
                .overlay(Capsule().stroke(tint.opacity(0.45), lineWidth: 1 / max(displayScale, 1)))
        }
    }
}
