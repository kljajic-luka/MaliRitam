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
    /// A larger size for the open scene in place of `textStyle`.
    var digits: CGFloat?
    /// On the Home scene the digits take its own colour, a warm cream at night.
    var onScene = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let elapsed = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let elapsedText = formatHMS(elapsed)
            let spokenDuration = SerbianFormatter.formatDuration(seconds: elapsed, locale: locale)

            Text(elapsedText)
                .modifier(HomeSceneDigits(size: digits, style: textStyle))
                .foregroundStyle(onScene ? palette.sceneDigits : palette.primaryText)
                .lineLimit(1)
                .fixedSize(horizontal: digits == nil, vertical: false)
                .layoutPriority(1)
                .contentTransition(.identity)
                .accessibilityValue(spokenDuration)
        }
    }

    private func formatHMS(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
}

/// Lightweight ADR-025 leaf view isolating `1.0 s` active-side nursing digits on `HomeActiveFeedStrip` (R1).
struct LiveFeedActiveSideElapsedText: View {
    let draft: ActiveFeedDraft
    let store: AppStore
    let palette: NurseryPalette
    let locale: AppLocale
    var textStyle: Font.TextStyle = .largeTitle
    /// A larger size for the open scene in place of `textStyle`.
    var digits: CGFloat?
    /// On the Home scene the digits take its own colour, a warm cream at night.
    var onScene = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: draft.isPaused ? 60.0 : 1.0)) { context in
            let counts = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let activeSeconds = draft.activeSide == .right ? counts.right : counts.left
            let activeClockText = formatMinutesSeconds(activeSeconds)
            let spokenActive = SerbianFormatter.formatDuration(seconds: TimeInterval(activeSeconds), locale: locale)

            Text(activeClockText)
                .modifier(HomeSceneDigits(size: digits, style: textStyle))
                .foregroundStyle(onScene ? palette.sceneDigits : palette.primaryText)
                .lineLimit(1)
                .fixedSize(horizontal: digits == nil, vertical: false)
                .layoutPriority(1)
                .contentTransition(.identity)
                .accessibilityValue(spokenActive)
        }
    }
}

/// Lightweight ADR-025 leaf view isolating `1.0 s` total nursing readout in the compact row header.
struct LiveFeedTrailingMetaText: View {
    let draft: ActiveFeedDraft
    let store: AppStore
    let palette: NurseryPalette
    let startedClock: String

    var body: some View {
        TimelineView(.periodic(from: .now, by: draft.isPaused ? 60.0 : 1.0)) { context in
            let counts = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let totalClockText = formatMinutesSeconds(counts.total)

            Text(
                "\(store.l10n.liveTimerSincePrefix) \(startedClock) · "
                    + "\(store.l10n.liveTimerTotalPrefix) \(totalClockText)"
            )
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(palette.sceneLabel)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.identity)
        }
    }
}

/// Lightweight ADR-025 leaf view isolating `1.0 s` total nursing ticks inside `FeedNursingTimerSection`.
struct LiveFeedTotalElapsedText: View {
    let draft: ActiveFeedDraft
    let store: AppStore
    let palette: NurseryPalette
    let locale: AppLocale

    var body: some View {
        TimelineView(.periodic(from: .now, by: draft.isPaused ? 60.0 : 1.0)) { context in
            let counts = draft.elapsedSeconds(at: context.date, monotonic: store.currentMonotonicSample())
            let formattedTotal = formatMinutesSeconds(counts.total)
            let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

            Text(formattedTotal)
                .heroNumber(.largeTitle, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .contentTransition(.identity)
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
                .calmCaption(.caption2, weight: .semibold)
                .foregroundStyle(tint)
                .padding(.horizontal, NotebookSpacing.xs)
                .padding(.vertical, 2)
                .background(Capsule().fill(palette.elevatedSurface))
                .overlay(Capsule().stroke(tint.opacity(0.45), lineWidth: 1 / max(displayScale, 1)))
        }
    }
}
