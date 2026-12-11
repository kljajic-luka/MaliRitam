import LittleRhythmCore
import SwiftUI

/// Compact `•••` secondary-actions sheet for active sleep and nursing timers (`CALM-UX-003` REQ-4).
struct HomeLiveTimerMenuSheet: View {
    let kind: HomeLiveTimerMenuKind
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let timeZone: TimeZone
    let onOpenEditActiveSleep: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @State private var hasAppeared = false

    private var l10n: L10n { store.l10n }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                switch kind {
                case .sleep:
                    if let draft = store.home.activeSleep { sleepMenuContent(draft: draft) }
                case .feed:
                    if let draft = store.home.activeFeed { feedMenuContent(draft: draft) }
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.md)
            .padding(.bottom, NotebookSpacing.lg)
            .opacity(hasAppeared ? 1 : 0)
            .motion(.appear, value: hasAppeared)
        }
        .background(palette.background)
        .onAppear { hasAppeared = true }
    }

    private func sheetTitle(_ title: String, startedAt: Date) -> some View {
        let clockText = SerbianFormatter.formatClock24(startedAt, in: timeZone)
        return Text("\(title) · \(l10n.liveTimerSincePrefix) \(clockText)")
            .titleRounded(.headline, weight: .semibold).monospacedDigit()
            .foregroundStyle(palette.primaryText)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private func sleepMenuContent(draft: ActiveSleepDraft) -> some View {
        let isResumed = store.activeResumedSleepMeta != nil
        let columns =
            dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: NotebookSpacing.xs), GridItem(.flexible(), spacing: NotebookSpacing.xs)]

        return VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            sheetTitle(l10n.actionSleep, startedAt: draft.startedAtUtc)

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.sleepWhereLabel).font(.footnote).foregroundStyle(palette.secondaryText)
                LazyVGrid(columns: columns, spacing: NotebookSpacing.xs) {
                    ForEach(SleepTag.allCases, id: \.self) { sleepLocationChip(tag: $0, draft: draft) }
                }
            }

            Button {
                dismiss()
                onOpenEditActiveSleep()
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    Text(l10n.sleepAdjustStartTimeFullAction).font(.body.weight(.medium))
                        .foregroundStyle(palette.primaryText)
                    Spacer(minLength: NotebookSpacing.xs)
                    Image(systemName: "chevron.forward").font(.footnote.weight(.semibold))
                        .foregroundStyle(palette.secondaryText).accessibilityHidden(true)
                }
                .padding(.horizontal, NotebookSpacing.md)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("home.timer.sleep.menu.adjustStart")

            NotebookHairlineDivider(palette: palette)
            discardRowButton(
                title: isResumed ? l10n.cancelResumeKeepSavedAction : l10n.sleepDiscardTimerAction,
                identifier: "home.timer.sleep.menu.discard"
            ) {
                dismiss()
                Task { await store.discardSleep() }
            }
        }
    }

    private func sleepLocationChip(tag: SleepTag, draft: ActiveSleepDraft) -> some View {
        let isSelected = draft.tags.contains(tag)
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button {
            var nextTags = draft.tags
            if isSelected { nextTags.removeAll { $0 == tag } } else { nextTags.append(tag) }
            Task { _ = await store.updateActiveSleep(startedAtUtc: draft.startedAtUtc, tags: nextTags) }
        } label: {
            Text(l10n.sleepTagTitle(tag))
                .font(.subheadline.weight(isSelected ? .semibold : .medium)).foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.center).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.sm).padding(.vertical, NotebookSpacing.xs)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .background(shape.fill(palette.elevatedSurface))
                .overlay(
                    shape.strokeBorder(
                        isSelected ? palette.accent : palette.border.opacity(0.6),
                        lineWidth: isSelected ? 1 : (1 / max(displayScale, 1))
                    )
                )
        }
        .buttonStyle(PressableButtonStyle())
        .motion(.select, value: isSelected)
        .disabled(store.isSubmitting)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func feedMenuContent(draft: ActiveFeedDraft) -> some View {
        let isResumed = store.activeResumedFeedMeta != nil
        return VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            sheetTitle(l10n.liveTimerNursingTitle, startedAt: draft.startedAtUtc)

            Button {
                dismiss()
                Task { _ = await store.togglePauseFeedTimer() }
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: draft.isPaused ? "play.fill" : "pause.fill")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(palette.accent)
                        .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
                        .accessibilityHidden(true)
                    Text(draft.isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
                        .font(.body.weight(.medium)).foregroundStyle(palette.primaryText)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, NotebookSpacing.md)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(store.isSubmitting)
            .accessibilityIdentifier("home.timer.feed.menu.pauseToggle")

            NotebookHairlineDivider(palette: palette)
            discardRowButton(
                title: isResumed ? l10n.cancelResumeKeepSavedAction : l10n.feedDiscardTimerAction,
                identifier: "home.timer.feed.menu.discard"
            ) {
                dismiss()
                Task { await store.discardFeedTimer() }
            }
        }
    }

    private func discardRowButton(title: String, identifier: String, action: @escaping () -> Void) -> some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button(role: .destructive, action: action) {
            Text(title).font(.body.weight(.medium)).foregroundStyle(palette.warningAccent)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, NotebookSpacing.md)
                .background(shape.fill(palette.surface))
                .overlay(shape.strokeBorder(palette.border, lineWidth: 1 / max(displayScale, 1)))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSubmitting)
        .accessibilityIdentifier(identifier)
    }
}
