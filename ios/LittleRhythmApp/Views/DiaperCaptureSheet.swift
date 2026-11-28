import LittleRhythmCore
import SwiftUI

/// 2-tap instant diaper capture sheet with optional stool appearance note and free-text note.
public struct DiaperCaptureSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var showEarlierTime = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customDate: Date
    @State private var selectedStoolNote: StoolNote?
    @State private var noteText = ""
    @State private var isFinishingSave = false

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._customDate = State(initialValue: store.currentNow)
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    private var stoolGridColumns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)]
    }

    public var body: some View {
        CaptureSheetScaffold(store: store, palette: palette, title: l10n.actionDiaper, didCommit: isFinishingSave) {
            diaperTypeSection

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

            stoolNoteSection

            CaptureNoteInputSection(
                title: l10n.noteOptionalTitle,
                placeholder: l10n.notePlaceholder,
                text: $noteText,
                palette: palette
            )
        }
    }

    private var diaperTypeSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            CaptureSectionLabel(text: l10n.diaperTypeTitle, palette: palette)

            instantDiaperButton(
                title: l10n.diaperWet,
                diaperType: .wet,
                isFilledPrimary: false
            )
            instantDiaperButton(
                title: l10n.diaperDirty,
                diaperType: .dirty,
                isFilledPrimary: false
            )
            instantDiaperButton(
                title: l10n.diaperBoth,
                diaperType: .both,
                isFilledPrimary: false
            )
            instantDiaperButton(
                title: l10n.diaperUnspecifiedSave,
                diaperType: nil,
                isFilledPrimary: true
            )
        }
    }

    private var stoolNoteSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            CaptureSectionLabel(text: l10n.stoolNoteTitle, palette: palette)

            LazyVGrid(columns: stoolGridColumns, alignment: .leading, spacing: NotebookSpacing.xs) {
                ForEach(StoolNote.allCases, id: \.self) { stool in
                    let info = SerbianFormatter.formatStoolNote(stool, locale: locale)
                    Button {
                        selectedStoolNote = selectedStoolNote == stool ? nil : stool
                    } label: {
                        Text(info.label)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: selectedStoolNote == stool,
                            accent: palette.accent
                        )
                    )
                }
            }

            if let selectedStoolNote {
                let info = SerbianFormatter.formatStoolNote(selectedStoolNote, locale: locale)
                Text(info.observationNote)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(NotebookSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
            }
        }
        .haptic(.selection, trigger: selectedStoolNote)
        .motion(.select, value: selectedStoolNote)
    }

    private func instantDiaperButton(
        title: String,
        diaperType: DiaperType?,
        isFilledPrimary: Bool
    ) -> some View {
        SaveMomentButton(
            title: title,
            palette: palette,
            variant: isFilledPrimary ? .primary : .secondary,
            alignment: isFilledPrimary ? .center : .leading,
            isDisabled: store.isSubmitting || isFinishingSave,
            onCommit: { await commitDiaper(type: diaperType) },
            onCommittedDismiss: { dismiss() }
        )
    }

    @MainActor
    private func commitDiaper(type diaperType: DiaperType?) async -> Bool {
        let allowsStool = diaperType == .dirty || diaperType == .both
        let details = DiaperDetails(
            diaperType: diaperType,
            stoolNote: allowsStool ? selectedStoolNote : nil,
            note: sanitizeCaptureNote(noteText)
        )
        let didSave = await store.logDiaper(
            offset: offsetChoice.toQuickTimeOffset(customDate: customDate),
            details: details
        )
        if didSave {
            isFinishingSave = true
        }
        return didSave
    }
}
