import LittleRhythmCore
import SwiftUI

struct EventEditDateSection: View {
    let isSleep: Bool
    @Binding var occurredAtUtc: Date
    @Binding var sleepEndedAtUtc: Date
    let maxAllowedDate: Date
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if isSleep {
            VStack(spacing: 0) {
                dateRow(title: l10n.sleepStartLabel, selection: $occurredAtUtc)
                NotebookHairlineDivider(palette: palette)
                dateRow(title: l10n.sleepEndLabel, selection: $sleepEndedAtUtc)
            }
            .notebookLedgerSurface(palette: palette)
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.timeSectionTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                DatePicker(
                    l10n.timeSectionTitle,
                    selection: $occurredAtUtc,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)
        }
    }

    @ViewBuilder
    private func dateRow(title: String, selection: Binding<Date>) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                DatePicker(
                    title,
                    selection: selection,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
                DatePicker(
                    title,
                    selection: selection,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .padding(NotebookSpacing.md)
        }
    }
}

struct EventEditSleepSection: View {
    @Binding var sleepTags: Set<SleepTag>
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(locale == .srLatn ? "Oznake spavanja (opciono)" : "Sleep tags (optional)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)],
                spacing: NotebookSpacing.xs
            ) {
                ForEach(SleepTag.allCases, id: \.rawValue) { tag in
                    let isSelected = sleepTags.contains(tag)
                    Button(sleepTagLabel(tag)) {
                        if isSelected {
                            sleepTags.remove(tag)
                        } else {
                            sleepTags.insert(tag)
                        }
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: isSelected,
                            accent: palette.accent
                        )
                    )
                }
            }
        }
    }

    private func sleepTagLabel(_ tag: SleepTag) -> String {
        switch tag {
        case .crib: return l10n.sleepTagCrib
        case .contact: return l10n.sleepTagContact
        case .stroller: return l10n.sleepTagStroller
        case .activeTwitchy: return l10n.sleepTagActive
        }
    }
}

struct EventEditTummyTimeSection: View {
    @Binding var tummyDurationMinutes: Int
    let locale: AppLocale
    let palette: NurseryPalette

    private let tummyPresets = [3, 5, 10, 15]

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(locale == .srLatn ? "Trajanje (min)" : "Duration (min)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 84), spacing: NotebookSpacing.xs)],
                spacing: NotebookSpacing.xs
            ) {
                ForEach(tummyPresets, id: \.self) { mins in
                    Button("\(mins) min") {
                        tummyDurationMinutes = mins
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: tummyDurationMinutes == mins,
                            accent: palette.accent
                        )
                    )
                }
            }

            Stepper(
                value: $tummyDurationMinutes,
                in: EventValidator.minTummyTimeMinutes...EventValidator.maxTummyTimeMinutes,
                step: 1
            ) {
                Text("\(tummyDurationMinutes) min")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
            .nurseryCard(palette: palette)
        }
    }
}

struct EventEditNoteSection: View {
    @Binding var noteDraft: String
    let locale: AppLocale
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack {
                Text(locale == .srLatn ? "Kratka beleška (opciono)" : "Short note (optional)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("\(noteDraft.count)/\(EventValidator.maxNoteLength)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(
                        noteDraft.count > EventValidator.maxNoteLength
                            ? palette.warningAccent
                            : palette.secondaryText
                    )
            }

            notebookTextField(
                locale == .srLatn ? "Npr. mirno, bez žurbe..." : "e.g. calm, unhurried...",
                text: $noteDraft,
                palette: palette,
                axis: .vertical
            )
            .lineLimit(1...3)
        }
    }
}
