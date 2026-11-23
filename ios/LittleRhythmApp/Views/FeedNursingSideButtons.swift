import LittleRhythmCore
import SwiftUI

struct FeedActiveSideButtons: View {
    @Bindable var store: AppStore
    let draft: ActiveFeedDraft
    let leftSeconds: Int
    let rightSeconds: Int
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.sm) {
                leftButton
                rightButton
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                leftButton
                rightButton
            }
        }
    }

    private var leftButton: some View {
        FeedLiveSideButton(
            store: store,
            side: .left,
            title: l10n.feedLeftSideButton,
            seconds: leftSeconds,
            draft: draft,
            palette: palette
        )
    }

    private var rightButton: some View {
        FeedLiveSideButton(
            store: store,
            side: .right,
            title: l10n.feedRightSideButton,
            seconds: rightSeconds,
            draft: draft,
            palette: palette
        )
    }
}

struct FeedLiveSideButton: View {
    @Bindable var store: AppStore
    let side: BreastSide
    let title: String
    let seconds: Int
    let draft: ActiveFeedDraft
    let palette: NurseryPalette

    private var isActive: Bool { draft.activeSide == side }
    private var isRunning: Bool { isActive && !draft.isPaused }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var accessibilityValueText: String {
        let spokenDuration = SerbianFormatter.formatDuration(seconds: TimeInterval(seconds), locale: locale)
        if isActive && draft.isPaused {
            return "\(spokenDuration), \(store.l10n.feedPausedBadge)"
        }
        return spokenDuration
    }

    var body: some View {
        let backgroundColor = isActive ? palette.accent : palette.surface
        let foregroundColor = isActive ? palette.onAccentText : palette.primaryText
        let borderColor = isActive ? palette.accent : palette.border
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)

        Button {
            toggleOrSwitchSide()
        } label: {
            sideButtonLabel
                .foregroundStyle(foregroundColor)
                .padding(NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(shape.fill(backgroundColor))
                .overlay(shape.stroke(borderColor, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(store.isSubmitting)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(formatMinutesSeconds(seconds))")
        .accessibilityValue(accessibilityValueText)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private var sideButtonLabel: some View {
        VStack(spacing: NotebookSpacing.xxs) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            Text(formatMinutesSeconds(seconds))
                .font(.title3.weight(.semibold))
                .monospacedDigit()
            if isRunning {
                Text("●")
                    .font(.caption2)
                    .accessibilityHidden(true)
            }
        }
    }

    private func toggleOrSwitchSide() {
        Task {
            if isActive {
                _ = await store.togglePauseFeedTimer()
            } else {
                _ = await store.switchFeedTimerSide(to: side)
            }
        }
    }
}

struct FeedStartSideButton: View {
    @Bindable var store: AppStore
    let side: BreastSide
    let title: String
    let startOffset: FeedTimerStartOffset
    let palette: NurseryPalette

    var body: some View {
        Button {
            Task {
                let startedAt = startOffset.resolve(relativeTo: store.currentNow)
                _ = await store.startFeedTimer(side: side, startedAtUtc: startedAt)
            }
        } label: {
            VStack(spacing: NotebookSpacing.xxs) {
                Text(title)
                    .font(.headline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                Text(startOffset.title(store.l10n))
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: 64
            )
        )
        .disabled(store.isSubmitting)
    }
}

func formatMinutesSeconds(_ seconds: Int) -> String {
    let total = max(0, seconds)
    return String(format: "%02d:%02d", total / 60, total % 60)
}
