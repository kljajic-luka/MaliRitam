import LittleRhythmCore
import SwiftUI

struct FeedActiveSideButtons: View {
    @Bindable var store: AppStore
    let draft: ActiveFeedDraft
    let leftSeconds: Int
    let rightSeconds: Int
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Namespace private var sideSelectionNamespace

    private var l10n: L10n { store.l10n }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    leftButton
                    rightButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    leftButton
                    rightButton
                }
            }
        }
        .padding(NotebookSpacing.xxs)
        .notebookLedgerSurface(palette: palette)
        .haptic(.selection, trigger: draft.activeSide)
        .motion(.select, value: draft.activeSide)
    }

    private var leftButton: some View {
        FeedLiveSideButton(
            store: store,
            side: .left,
            title: l10n.feedLeftSideButton,
            seconds: leftSeconds,
            draft: draft,
            palette: palette,
            selectionNamespace: sideSelectionNamespace
        )
    }

    private var rightButton: some View {
        FeedLiveSideButton(
            store: store,
            side: .right,
            title: l10n.feedRightSideButton,
            seconds: rightSeconds,
            draft: draft,
            palette: palette,
            selectionNamespace: sideSelectionNamespace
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
    let selectionNamespace: Namespace.ID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var isActive: Bool { draft.activeSide == side }
    private var isRunning: Bool { isActive && !draft.isPaused }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    private var accessibilityValueText: String {
        let spokenDuration = SerbianFormatter.formatDuration(seconds: TimeInterval(seconds), locale: locale)
        if isActive && draft.isPaused {
            return "\(spokenDuration), \(store.l10n.feedPausedBadge)"
        }
        return spokenDuration
    }

    var body: some View {
        let foregroundColor = isActive ? palette.onAccentText : palette.primaryText
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        let formattedSeconds = formatMinutesSeconds(seconds)

        Button {
            toggleOrSwitchSide()
        } label: {
            sideButtonLabel(formattedSeconds: formattedSeconds)
                .foregroundStyle(foregroundColor)
                .padding(NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background {
                    if isActive {
                        shape
                            .fill(palette.accent)
                            .matchedGeometryEffect(
                                id: reduceMotion ? side.rawValue : "nursingActiveSidePill",
                                in: selectionNamespace
                            )
                    } else {
                        shape.fill(Color.clear)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSubmitting)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(accessibilityValueText)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func sideButtonLabel(formattedSeconds: String) -> some View {
        VStack(spacing: NotebookSpacing.xxs) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            Text(formattedSeconds)
                .heroNumber(.title2, weight: .bold)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: formattedSeconds)
            if isRunning {
                Circle()
                    .fill(palette.onAccentText)
                    .frame(width: 6, height: 6)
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
    var isLastRecordedSide: Bool = false
    var onStarted: () -> Void = {}

    private var lastRecordedBadgeText: String? {
        isLastRecordedSide ? store.l10n.feedLastSideBadge(side) : nil
    }

    private var buttonAccessibilityLabel: String {
        let base =
            startOffset == .now
            ? title
            : "\(title), \(startOffset.title(store.l10n))"
        guard let badge = lastRecordedBadgeText else { return base }
        return "\(base), \(badge)"
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        Button {
            Task {
                let startedAt = startOffset.resolve(relativeTo: store.currentNow)
                let didStart = await store.startFeedTimer(side: side, startedAtUtc: startedAt)
                if didStart {
                    onStarted()
                }
            }
        } label: {
            VStack(spacing: NotebookSpacing.xxs) {
                Text(title)
                    .titleRounded(.headline, weight: .semibold)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                if startOffset != .now {
                    Text(startOffset.title(store.l10n))
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let badge = lastRecordedBadgeText {
                    Text(badge)
                        .calmCaption(.caption2, weight: .semibold)
                        .multilineTextAlignment(.center)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, NotebookSpacing.xs)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(palette.onAccentText.opacity(0.18)))
                }
            }
            .foregroundStyle(palette.onAccentText)
            .padding(.horizontal, NotebookSpacing.md)
            .padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(shape.fill(palette.accent))
            .contentShape(shape)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSubmitting)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(buttonAccessibilityLabel)
        .accessibilityIdentifier("feed.timer.start.\(side.rawValue)")
    }
}

func formatMinutesSeconds(_ seconds: Int) -> String {
    let total = max(0, seconds)
    return String(format: "%02d:%02d", total / 60, total % 60)
}
