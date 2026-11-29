import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Shift handoff summary ("Za smenu") showing latest observations and last 24h entries.
/// Strictly excludes private `Dnevna nega` care logs and free-text notes.
public struct ShiftHandoffSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var copiedConfirmation: Bool = false
    @State private var copyResetTask: Task<Void, Never>?

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    public var body: some View {
        let timeZone = store.currentTimeZone
        let now = store.currentNow
        let unit = store.babyProfile.volumeUnit
        let nicknameCandidate = store.babyProfile.nickname ?? store.preferences.optionalBabyNickname
        let shareNickname =
            store.preferences.includeNicknameInHandoffShare
            ? nicknameCandidate
            : nil
        let shareText = SerbianFormatter.formatShiftHandoffText(
            store.handoff,
            displayTimeZone: timeZone,
            locale: locale,
            optionalNickname: shareNickname,
            volumeUnit: unit
        )

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    latestSummaryLedger(now: now, timeZone: timeZone, unit: unit)
                    recentEntriesSection(now: now, timeZone: timeZone, unit: unit)
                    nicknameToggleSection(nicknameCandidate: nicknameCandidate)
                    disclaimerBanner
                    shareAndCopyActions(shareText: shareText)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenHandoffTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                copyResetTask?.cancel()
                copyResetTask = nil
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }
}

extension ShiftHandoffSheet {
    private func latestSummaryLedger(now: Date, timeZone: TimeZone, unit: VolumeUnit) -> some View {
        VStack(spacing: 0) {
            handoffRow(title: l10n.actionFeed, event: store.handoff.lastFeed, now: now, timeZone: timeZone, unit: unit)
            NotebookHairlineDivider(palette: palette)
            handoffRow(
                title: l10n.actionDiaper, event: store.handoff.lastDiaper, now: now, timeZone: timeZone, unit: unit
            )
            NotebookHairlineDivider(palette: palette)
            handoffRow(
                title: l10n.actionSleep, event: store.handoff.lastCompletedSleep,
                now: now, timeZone: timeZone, unit: unit
            )

            if store.handoff.isLocalSleepTimerRunning {
                NotebookHairlineDivider(palette: palette)
                Label(l10n.sleepInProgressTitle, systemImage: "moon.stars")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(NotebookSpacing.md)
            }

            if store.handoff.isLocalFeedTimerRunning {
                NotebookHairlineDivider(palette: palette)
                Label(l10n.handoffFeedInProgressLocal, systemImage: "timer")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(NotebookSpacing.md)
            }
        }
        .notebookLedgerSurface(palette: palette)
    }

    private func recentEntriesSection(now: Date, timeZone: TimeZone, unit: VolumeUnit) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.handoffRecentTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if store.handoff.recentLast24h.isEmpty {
                EmptyStateView(
                    state: .resting,
                    title: l10n.handoffNoRecord,
                    message: l10n.handoffNoRecent24h,
                    palette: palette,
                    compact: true
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.handoff.recentLast24h.enumerated()), id: \.element.id) { index, event in
                        if index > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        recentHandoffRow(event: event, now: now, timeZone: timeZone, unit: unit)
                    }
                }
                .notebookLedgerSurface(palette: palette)
            }
        }
    }

    @ViewBuilder
    private func nicknameToggleSection(nicknameCandidate: String?) -> some View {
        if let nick = nicknameCandidate, !nick.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Toggle(
                l10n.handoffIncludeNicknameLabel,
                isOn: Binding(
                    get: { store.preferences.includeNicknameInHandoffShare },
                    set: { next in
                        Task {
                            _ = await store.updatePreferences {
                                $0.includeNicknameInHandoffShare = next
                            }
                        }
                    }
                )
            )
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .nurseryCard(palette: palette)
        }
    }

    private var disclaimerBanner: some View {
        Text("\(l10n.handoffDisclaimer) \(l10n.handoffPrivateCareExcludedNote)")
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                    .fill(palette.elevatedSurface)
            )
    }

    private func shareAndCopyActions(shareText: String) -> some View {
        VStack(spacing: NotebookSpacing.sm) {
            ShareLink(item: shareText) {
                Label(l10n.handoffShareAction, systemImage: "square.and.arrow.up")
                    .titleRounded(.headline)
                    .foregroundStyle(palette.onAccentText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                    .padding(.horizontal, NotebookSpacing.md)
                    .padding(.vertical, NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.accent)
                    )
            }
            .buttonStyle(PressableButtonStyle())

            Button {
                #if canImport(UIKit)
                UIPasteboard.general.string = shareText
                #endif
                copiedConfirmation = true
                copyResetTask?.cancel()
                copyResetTask = Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2))
                    guard !Task.isCancelled else { return }
                    copiedConfirmation = false
                }
            } label: {
                Label(
                    copiedConfirmation ? l10n.commonCopiedConfirmation : l10n.handoffCopyAction,
                    systemImage: copiedConfirmation ? "checkmark" : "doc.on.doc"
                )
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.accent
                )
            )
        }
    }

    private func handoffRow(
        title: String,
        event: BabyEvent?,
        now: Date,
        timeZone: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if let event {
                Text(
                    SerbianFormatter.formatObservationTime(
                        event, now: now, displayTimeZone: timeZone, locale: locale
                    )
                )
                .number(.headline)
                .foregroundStyle(palette.primaryText)

                Text(SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: unit))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(l10n.handoffNoRecord)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func recentHandoffRow(
        event: BabyEvent,
        now: Date,
        timeZone: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        let timeText = SerbianFormatter.formatObservationTime(
            event, now: now, displayTimeZone: timeZone, locale: locale
        )
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: unit)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                Text(timeText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.trailing)
            }
            .padding(NotebookSpacing.md)
        }
    }
}
