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
        self._customDate = State(initialValue: store.currentNow)
        self._mode = State(initialValue: store.home.activeFeed != nil ? .timer : .quick)
    }

    private var l10n: L10n { store.l10n }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var hasModifiedOptions: Bool {
        showEarlierTime
            || offsetChoice != .now
            || method != nil
            || !noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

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
            .haptic(.selection, trigger: mode)

            Group {
                if mode == .quick {
                    quickLogContent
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

            primarySaveButton(title: hasModifiedOptions ? l10n.saveAction : l10n.recordNowAction)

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

            if let nextSide = store.suggestedNextBreastSide {
                oppositeSideQuickLogChip(side: nextSide)
            }

            methodPickerSection

            optionalMethodDetails

            CaptureNoteInputSection(
                title: l10n.noteOptionalTitle,
                placeholder: l10n.notePlaceholder,
                text: $noteText,
                palette: palette
            )

            if hasModifiedOptions {
                primarySaveButton(title: l10n.saveAction)
            }
        }
    }

    private func oppositeSideQuickLogChip(side: BreastSide) -> some View {
        SaveMomentButton(
            title: l10n.feedQuickLogOppositeSide(side),
            palette: palette,
            variant: .secondary,
            alignment: .leading,
            isDisabled: store.isSubmitting || isFinishingSave,
            onCommit: { await commitQuickFeed(overrideSide: side) },
            onCommittedDismiss: { dismiss() }
        )
        .accessibilityIdentifier("feed.sheet.quickOppositeSide")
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

    private func primarySaveButton(title: String) -> some View {
        SaveMomentButton(
            title: title,
            palette: palette,
            isDisabled: store.isSubmitting || isFinishingSave,
            onCommit: { await commitQuickFeed() },
            onCommittedDismiss: { dismiss() }
        )
    }

    @MainActor
    private func commitQuickFeed(overrideSide: BreastSide? = nil) async -> Bool {
        let resolvedMethod: FeedMethod? = overrideSide != nil ? .breast : method
        let resolvedSide: BreastSide? = overrideSide ?? (resolvedMethod == .breast ? breastSide : nil)
        let leftSec =
            (overrideSide == nil && resolvedMethod == .breast && leftDurationMinutes > 0)
            ? leftDurationMinutes * 60 : nil
        let rightSec =
            (overrideSide == nil && resolvedMethod == .breast && rightDurationMinutes > 0)
            ? rightDurationMinutes * 60 : nil
        let details = FeedDetails(
            method: resolvedMethod,
            breastSide: resolvedSide,
            leftDurationSeconds: leftSec,
            rightDurationSeconds: rightSec,
            endedAtUtc: nil,
            bottleContent: resolvedMethod == .bottle ? bottleContent : nil,
            volumeMl: resolvedMethod == .bottle ? volumeMl : nil,
            note: sanitizeCaptureNote(noteText)
        )
        let didSave = await store.logFeed(
            offset: offsetChoice.toQuickTimeOffset(customDate: customDate), details: details)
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
