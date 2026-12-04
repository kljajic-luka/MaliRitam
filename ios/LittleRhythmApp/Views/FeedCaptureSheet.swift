import LittleRhythmCore
import SwiftUI

/// 2-tap quick feed capture sheet with optional breast/bottle details and live dual-side nursing timer.
public struct FeedCaptureSheet: View {
    private enum CaptureMode: Hashable {
        case quick
        case timer
    }

    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Keep the user's quick choice mounted while publishing the result of a save.
    @State private var lastFeed: FeedDetails?
    @State private var quickNextSide: BreastSide?
    @State private var mode: CaptureMode
    @State private var showEarlierTime = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customDate: Date
    @State private var method: FeedMethod?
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
        if let event = store.home.lastFeed, case .feed(let details) = event.payload {
            self._lastFeed = State(initialValue: details)
        } else {
            self._lastFeed = State(initialValue: nil)
        }
        self._quickNextSide = State(initialValue: store.suggestedNextBreastSide)
        self._customDate = State(initialValue: store.currentNow)
        self._mode = State(initialValue: store.home.activeFeed != nil ? .timer : .quick)
    }

    private var l10n: L10n { store.l10n }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }
    private var locale: AppLocale { store.preferences.preferredLocale }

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
            Picker("", selection: $mode) {
                Text(l10n.feedModeQuick).tag(CaptureMode.quick)
                Text(l10n.feedModeTimer).tag(CaptureMode.timer)
            }
            .pickerStyle(.segmented)
            .disabled(store.isSubmitting || isFinishingSave)
            .haptic(.selection, trigger: mode)

            Group {
                if mode == .quick {
                    quickLogContent
                        .disabled(store.isSubmitting || isFinishingSave)
                } else {
                    FeedNursingTimerSection(store: store, palette: palette) {
                        isFinishingSave = true
                    }
                }
            }
            .motion(.select, value: mode)
        }
    }

    // MARK: - Quick Log

    private var quickLogContent: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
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

            if method == nil {
                quickChoices
                quickButton(
                    offsetChoice == .now ? l10n.recordNowAction : l10n.saveAction, id: "recordNow", variant: .quiet
                ) {
                    await commitQuickFeed(details: FeedDetails())
                }
            } else {
                primarySaveButton()
            }

            NotebookHairlineDivider(palette: palette)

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

            Text(l10n.optionalDetailsNote)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)

            methodPickerSection

            optionalMethodDetails

            CaptureNoteInputSection(
                title: l10n.noteOptionalTitle,
                placeholder: l10n.notePlaceholder,
                text: $noteText,
                palette: palette
            )

            if method != nil { primarySaveButton(id: "saveDetailsBottom") }
        }
    }

    private var methodPickerSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            CaptureSectionLabel(text: l10n.feedMethodTitle, palette: palette)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    methodChip(.breast, title: l10n.feedMethodBreast)
                    methodChip(.bottle, title: l10n.feedMethodBottle)
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    methodChip(.breast, title: l10n.feedMethodBreast)
                    methodChip(.bottle, title: l10n.feedMethodBottle)
                }
            }
        }
        .haptic(.selection, trigger: method)
        .motion(.select, value: method)
    }

    @ViewBuilder
    private var optionalMethodDetails: some View {
        if method == .breast {
            FeedBreastDetailsSection(
                breastSide: $breastSide,
                showManualSideDurations: $showManualSideDurations,
                leftDurationMinutes: $leftDurationMinutes,
                rightDurationMinutes: $rightDurationMinutes,
                palette: palette,
                l10n: l10n
            )
        }

        if method == .bottle {
            FeedBottleDetailsSection(
                bottleContent: $bottleContent,
                volumeMl: $volumeMl,
                volumeUnit: volumeUnit,
                locale: locale,
                palette: palette,
                l10n: l10n
            )
        }
    }

    private func primarySaveButton(id: String = "saveDetails") -> some View {
        quickButton(l10n.saveAction, id: id) {
            await commitQuickFeed(
                details: FeedDetails(
                    method: method,
                    breastSide: method == .breast ? breastSide : nil,
                    leftDurationSeconds: method == .breast && leftDurationMinutes > 0 ? leftDurationMinutes * 60 : nil,
                    rightDurationSeconds: method == .breast && rightDurationMinutes > 0
                        ? rightDurationMinutes * 60 : nil,
                    bottleContent: method == .bottle ? bottleContent : nil,
                    volumeMl: method == .bottle ? volumeMl : nil
                ))
        }
    }

    @MainActor
    private func commitQuickFeed(details: FeedDetails) async -> Bool {
        var details = details
        details.note = sanitizeCaptureNote(noteText)
        let didSave = await store.logFeed(
            offset: offsetChoice.toQuickTimeOffset(customDate: customDate), details: details
        )
        if didSave { isFinishingSave = true }
        return didSave
    }

    private func methodChip(_ value: FeedMethod, title: String) -> some View {
        Button {
            toggleMethod(value)
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: method == value,
                accent: palette.accent
            )
        )
    }

    private func toggleMethod(_ value: FeedMethod) {
        if method == value {
            method = nil
            breastSide = nil
            leftDurationMinutes = 0
            rightDurationMinutes = 0
            bottleContent = nil
            volumeMl = nil
        } else {
            method = value
            if value == .breast {
                bottleContent = nil
                volumeMl = nil
                if breastSide == nil {
                    breastSide = store.suggestedNextBreastSide
                }
            } else {
                breastSide = nil
                leftDurationMinutes = 0
                rightDurationMinutes = 0
                if volumeMl == nil {
                    volumeMl = Int(store.preferences.effectiveDefaultBottleVolumeMl.rounded())
                }
            }
        }
    }
}

private extension FeedCaptureSheet {
    @ViewBuilder
    var quickChoices: some View {
        if lastFeed?.method == .bottle {
            let amount = Int(store.preferences.effectiveDefaultBottleVolumeMl.rounded())
            let volume = SerbianFormatter.formatVolume(ml: amount, unit: volumeUnit, locale: locale)
            quickButton(l10n.feedQuickBottleAmount(volume), id: "quickBottle") {
                await commitQuickFeed(details: FeedDetails(method: .bottle, volumeMl: amount))
            }
        } else if let lastFeed, lastFeed.method == .breast, let side = lastFeed.breastSide, side != .both,
            let nextSide = quickNextSide
        {
            quickButton(l10n.feedQuickLogOppositeSide(nextSide), id: "quickOppositeSide") {
                await commitQuickFeed(details: FeedDetails(method: .breast, breastSide: nextSide))
            }
        } else {
            profileQuickChoices
        }
    }

    @ViewBuilder
    var profileQuickChoices: some View {
        switch store.babyProfile.feedingMode {
        case .breastfeeding:
            quickNursingButton
            quickBottleButton(variant: .quiet)
        case .formula:
            quickBottleButton()
        case .combo:
            let layout =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
                : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
            layout {
                quickNursingButton
                quickBottleButton()
            }
        }
    }

    var quickNursingButton: some View {
        quickButton(l10n.feedQuickNursing, id: "quickNursing") {
            await commitQuickFeed(details: FeedDetails(method: .breast))
        }
    }

    func quickBottleButton(variant: SaveMomentVariant = .primary) -> some View {
        quickButton(l10n.feedMethodBottle, id: "quickBottle", variant: variant) {
            await commitQuickFeed(details: FeedDetails(method: .bottle))
        }
    }

    func quickButton(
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
