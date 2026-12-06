import LittleRhythmCore
import SwiftUI

/// Streamlined feed capture sheet:
/// - Breastfeeding = 1-tap live timer (Left / Right) + quiet "Log without timer" fallback
/// - Bottle = 1-tap instant log with remembered volume (no timer)
/// - Optional volume/time/note details tucked cleanly inside a collapsible disclosure.
public struct FeedCaptureSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var showMoreDetails = false
    @State private var showEarlierTime = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customDate: Date
    @State private var detailMethod: FeedMethod
    @State private var breastSide: BreastSide?
    @State private var showManualSideDurations = false
    @State private var leftDurationMinutes = 0
    @State private var rightDurationMinutes = 0
    @State private var bottleContent: BottleContent?
    @State private var volumeMl: Int?
    @State private var noteText = ""
    @State private var isFinishingSave = false

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        let defaultMethod: FeedMethod =
            switch store.babyProfile.feedingMode {
            case .formula: .bottle
            case .combo: store.preferences.lastComboFeedMethod ?? .breast
            case .breastfeeding: .breast
            }
        self._customDate = State(initialValue: store.currentNow)
        self._detailMethod = State(initialValue: defaultMethod)
        self._breastSide = State(initialValue: store.suggestedNextBreastSide)
        self._bottleContent = State(initialValue: store.preferences.lastBottleContent)
        self._volumeMl = State(initialValue: Int(store.preferences.effectiveDefaultBottleVolumeMl.rounded()))
    }

    private var l10n: L10n { store.l10n }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var defaultBottleAmountMl: Int { Int(store.preferences.effectiveDefaultBottleVolumeMl.rounded()) }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        CaptureSheetScaffold(
            store: store,
            palette: palette,
            title: l10n.actionFeed,
            didCommit: isFinishingSave || store.home.activeFeed != nil
        ) {
            if store.home.activeFeed != nil {
                FeedNursingTimerSection(store: store, palette: palette) {
                    isFinishingSave = true
                }
            } else {
                idleFeedContent
                    .disabled(store.isSubmitting || isFinishingSave)
            }
        }
    }

    // MARK: - Idle Feed Content

    @ViewBuilder
    private var idleFeedContent: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            if store.babyProfile.feedingMode == .formula {
                bottleInstantButton(variant: .primary)
            } else {
                breastTimerSection
                NotebookHairlineDivider(palette: palette)
                bottleInstantButton(variant: .quiet)
            }

            moreDetailsDisclosure
        }
    }

    private var breastTimerSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            if let memory = store.home.lastBreastSideMemory {
                HStack(spacing: NotebookSpacing.xs) {
                    Image(systemName: "drop.fill")
                        .font(.footnote.weight(.semibold))
                        .symbolRenderingMode(.hierarchical)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(palette.tintFeedInk)
                        .accessibilityHidden(true)
                    Text("\(l10n.feedLastSideMemory) \(l10n.sideName(memory.side))")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            startSideButtons

            Text(l10n.feedTimerStartsNowHelper)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)

            quickButton(l10n.feedLogWithoutTimerAction, id: "recordNow", variant: .quiet) {
                await commitQuickFeed(
                    details: FeedDetails(method: .breast, breastSide: store.suggestedNextBreastSide)
                )
            }
        }
    }

    @ViewBuilder
    private var startSideButtons: some View {
        let onStarted: () -> Void = {
            isFinishingSave = true
            dismiss()
        }
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.sm) {
                FeedStartSideButton(
                    store: store, side: .left, title: l10n.feedLeftSideButton,
                    startOffset: .now, palette: palette,
                    isLastRecordedSide: store.lastRecordedSingleBreastSide == .left,
                    onStarted: onStarted
                )
                FeedStartSideButton(
                    store: store, side: .right, title: l10n.feedRightSideButton,
                    startOffset: .now, palette: palette,
                    isLastRecordedSide: store.lastRecordedSingleBreastSide == .right,
                    onStarted: onStarted
                )
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                FeedStartSideButton(
                    store: store, side: .left, title: l10n.feedLeftSideButton,
                    startOffset: .now, palette: palette,
                    isLastRecordedSide: store.lastRecordedSingleBreastSide == .left,
                    onStarted: onStarted
                )
                FeedStartSideButton(
                    store: store, side: .right, title: l10n.feedRightSideButton,
                    startOffset: .now, palette: palette,
                    isLastRecordedSide: store.lastRecordedSingleBreastSide == .right,
                    onStarted: onStarted
                )
            }
        }
    }

    private func bottleInstantButton(variant: SaveMomentVariant) -> some View {
        let amount = defaultBottleAmountMl
        let formattedVolume = SerbianFormatter.formatVolume(ml: amount, unit: volumeUnit, locale: locale)
        return quickButton(l10n.feedQuickBottleAmount(formattedVolume), id: "quickBottle", variant: variant) {
            await commitQuickFeed(details: FeedDetails(method: .bottle, volumeMl: amount))
        }
    }

    // MARK: - Optional Details Disclosure

    private var moreDetailsDisclosure: some View {
        DisclosureGroup(isExpanded: $showMoreDetails) {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                EarlierTimeDisclosureSection(
                    isExpanded: $showEarlierTime,
                    choice: $offsetChoice,
                    customDate: $customDate,
                    now: store.currentNow,
                    maxDate: maxAllowedDate,
                    stepMinutes: store.preferences.manualTimeStepMinutes,
                    timeZone: store.currentTimeZone,
                    palette: palette,
                    l10n: l10n,
                    haptics: store.haptics,
                    hapticsEnabled: store.preferences.hapticsEnabled
                )

                if store.babyProfile.feedingMode != .formula {
                    Picker("", selection: $detailMethod) {
                        Text(l10n.feedMethodBreast).tag(FeedMethod.breast)
                        Text(l10n.feedMethodBottle).tag(FeedMethod.bottle)
                    }
                    .pickerStyle(.segmented)
                    .haptic(.selection, trigger: detailMethod)
                }

                if detailMethod == .breast {
                    FeedBreastDetailsSection(
                        breastSide: $breastSide,
                        showManualSideDurations: $showManualSideDurations,
                        leftDurationMinutes: $leftDurationMinutes,
                        rightDurationMinutes: $rightDurationMinutes,
                        palette: palette,
                        l10n: l10n
                    )
                } else {
                    FeedBottleDetailsSection(
                        bottleContent: $bottleContent,
                        volumeMl: $volumeMl,
                        volumeUnit: volumeUnit,
                        locale: locale,
                        palette: palette,
                        l10n: l10n
                    )
                }

                CaptureNoteInputSection(
                    title: l10n.noteOptionalTitle,
                    placeholder: l10n.notePlaceholder,
                    text: $noteText,
                    palette: palette
                )

                quickButton(l10n.saveAction, id: "saveDetails") {
                    await commitDetailedFeed()
                }
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            Text(l10n.feedMoreDetailsAction)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(.horizontal, NotebookSpacing.sm)
        .padding(.vertical, NotebookSpacing.xs)
        .notebookLedgerSurface(palette: palette)
        .motion(.select, value: showMoreDetails)
    }

    // MARK: - Save Helpers

    @MainActor
    private func commitDetailedFeed() async -> Bool {
        let details: FeedDetails
        if detailMethod == .breast {
            details = FeedDetails(
                method: .breast,
                breastSide: breastSide,
                leftDurationSeconds: leftDurationMinutes > 0 ? leftDurationMinutes * 60 : nil,
                rightDurationSeconds: rightDurationMinutes > 0 ? rightDurationMinutes * 60 : nil
            )
        } else {
            details = FeedDetails(
                method: .bottle,
                bottleContent: bottleContent,
                volumeMl: volumeMl
            )
        }
        return await commitQuickFeed(details: details)
    }

    @MainActor
    private func commitQuickFeed(details: FeedDetails) async -> Bool {
        dismissActiveKeyboard()
        var details = details
        details.note = sanitizeCaptureNote(noteText)
        let didSave = await store.logFeed(
            offset: offsetChoice.toQuickTimeOffset(customDate: customDate), details: details
        )
        if didSave {
            isFinishingSave = true
            if store.babyProfile.feedingMode == .combo, let method = details.method {
                await store.recordLastComboFeedMethod(method)
            }
            if details.method == .bottle, let content = details.bottleContent {
                await store.recordLastBottleContent(content)
            }
        }
        return didSave
    }

    private func quickButton(
        _ title: String, id: String, variant: SaveMomentVariant = .primary,
        commit: @escaping @MainActor () async -> Bool
    ) -> some View {
        SaveMomentButton(
            title: title, palette: palette, variant: variant, idleSymbol: nil,
            isDisabled: store.isSubmitting || isFinishingSave,
            onCommit: commit, onCommittedDismiss: { dismiss() }
        )
        .accessibilityIdentifier("feed.sheet.\(id)")
    }
}
