import LittleRhythmCore
import SwiftUI

struct EventEditDiaperSection: View {
    @Binding var diaperType: DiaperType?
    @Binding var stoolNote: StoolNote?
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.diaperTypeTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            typeButtons

            if diaperType == .dirty || diaperType == .both {
                stoolNotePicker
            }
        }
    }

    @ViewBuilder
    private var typeButtons: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                diaperButton(.wet, title: l10n.diaperWet)
                diaperButton(.dirty, title: l10n.diaperDirty)
                diaperButton(.both, title: l10n.diaperBoth)
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                diaperButton(.wet, title: l10n.diaperWet)
                diaperButton(.dirty, title: l10n.diaperDirty)
                diaperButton(.both, title: l10n.diaperBoth)
            }
        }
    }

    @ViewBuilder
    private var stoolNotePicker: some View {
        Text(pick("Izgled stolice (opciona beleška)", "Stool appearance (optional note)"))
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.secondaryText)
            .padding(.top, NotebookSpacing.xs)

        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)],
            spacing: NotebookSpacing.xs
        ) {
            ForEach(StoolNote.allCases, id: \.rawValue) { note in
                let info = SerbianFormatter.formatStoolNote(note, locale: locale)
                Button(info.label) {
                    stoolNote = (stoolNote == note) ? nil : note
                }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: stoolNote == note,
                        accent: palette.accent
                    )
                )
            }
        }

        if let stoolNote {
            let info = SerbianFormatter.formatStoolNote(stoolNote, locale: locale)
            Text(info.observationNote)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func diaperButton(_ type: DiaperType, title: String) -> some View {
        Button {
            if diaperType == type {
                diaperType = nil
                stoolNote = nil
            } else {
                diaperType = type
                if type == .wet {
                    stoolNote = nil
                }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: diaperType == type,
                accent: palette.accent
            )
        )
    }
}
