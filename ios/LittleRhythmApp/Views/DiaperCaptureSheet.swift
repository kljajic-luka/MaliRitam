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
        CaptureSheetScaffold(store: store, palette: palette, title: l10n.actionDiaper) {
            EarlierTimeDisclosureSection(
                isExpanded: $showEarlierTime,
                choice: $offsetChoice,
                customDate: $customDate,
                maxDate: maxAllowedDate,
                palette: palette,
                l10n: l10n
            )

            diaperTypeSection

            NotebookHairlineDivider(palette: palette)

            stoolNoteSection

            CaptureNoteInputSection(title: l10n.noteOptionalTitle, text: $noteText, palette: palette)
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
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
            }
        }
    }

    @ViewBuilder
    private func instantDiaperButton(
        title: String,
        diaperType: DiaperType?,
        isFilledPrimary: Bool
    ) -> some View {
        let button = Button {
            saveDiaper(type: diaperType)
        } label: {
            Text(title)
                .frame(maxWidth: .infinity, alignment: isFilledPrimary ? .center : .leading)
        }
        .disabled(store.isSubmitting)

        if isFilledPrimary {
            button.buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: 52
                )
            )
        } else {
            button.buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: 52
                )
            )
        }
    }

    private func saveDiaper(type diaperType: DiaperType?) {
        Task {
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
            if didSave { dismiss() }
        }
    }
}
