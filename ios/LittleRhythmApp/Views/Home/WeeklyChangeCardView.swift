import LittleRhythmCore
import SwiftUI

/// Conditional Home slot evaluating whether this calendar week's calm change card should appear (`FD #27` D20).
/// Renders nothing during `20:00–08:59`, while timers run, when dismissed, or when zero observations qualify.
struct WeeklyChangeHomeSlot: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone

    var body: some View {
        let report = store.weeklyChangeReport(at: now)
        let hasActiveTimers = store.home.activeSleep != nil || store.home.activeFeed != nil
        let shouldShow = WeeklyChangeEvaluator.shouldShowHomeCard(
            report: report,
            cardState: store.preferences.weeklyChangeCardState,
            now: now,
            timeZone: timeZone,
            hasActiveTimers: hasActiveTimers
        )
        if shouldShow {
            WeeklyChangeCardView(
                report: report,
                l10n: store.l10n,
                palette: palette,
                onOpen: { store.openWeeklyChangeComparison(fromHomeCard: true, at: now) },
                onDismiss: { Task { await store.dismissWeeklyChangeCard(at: now) } }
            )
            .task(id: report.currentWeek.weekKey) {
                await store.markWeeklyChangeCardShown(weekKey: report.currentWeek.weekKey)
            }
        }
    }
}

/// Calm, neutral automatic Home card showing at most two weekly rhythm observations (`FD #27` spec §4).
struct WeeklyChangeCardView: View {
    let report: WeeklyChangeReport
    let l10n: L10n
    let palette: NurseryPalette
    let onOpen: () -> Void
    let onDismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var actionHapticCount = 0

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            HStack(spacing: NotebookSpacing.xs) {
                Image(systemName: "calendar")
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                Text(l10n.weeklyChangeTitle)
                    .titleRounded(.subheadline, weight: .semibold)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                ForEach(Array(report.observations.enumerated()), id: \.offset) { _, observation in
                    Text(l10n.weeklyChangeObservationText(observation))
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Text(l10n.weeklyChangeFooter)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    openButton
                    dismissButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    openButton
                    dismissButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
        .haptic(.selection, trigger: actionHapticCount)
        .accessibilityIdentifier("home.weeklyChangeCard")
    }

    private var openButton: some View {
        Button {
            actionHapticCount += 1
            onOpen()
        } label: {
            Text(l10n.weeklyChangeOpenAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: true, accent: palette.accent))
        .accessibilityIdentifier("home.weeklyChangeCard.open")
    }

    private var dismissButton: some View {
        Button {
            actionHapticCount += 1
            onDismiss()
        } label: {
            Text(l10n.weeklyChangeDismissAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
        .accessibilityLabel(l10n.weeklyChangeDismissA11yLabel)
        .accessibilityIdentifier("home.weeklyChangeCard.dismiss")
    }
}
