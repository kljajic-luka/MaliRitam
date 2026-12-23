import LittleRhythmCore
import SwiftUI

struct EventEditFeedSection: View {
    @Binding var draft: EventEditDraft
    let volumeUnit: VolumeUnit
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.feedMethodTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            methodPicker

            if draft.feedMethod == .breast {
                EventEditBreastDetails(draft: $draft, locale: locale, l10n: l10n, palette: palette)
            }

            if draft.feedMethod == .bottle {
                bottleDetailsSection
            }
        }
    }

    @ViewBuilder
    private var methodPicker: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                breastMethodButton
                bottleMethodButton
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                breastMethodButton
                bottleMethodButton
            }
        }
    }

    @ViewBuilder
    private var bottleDetailsSection: some View {
        Text(pick("Sadržaj flašice (opciono)", "Bottle content (optional)"))
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.secondaryText)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                bottleContentChip(.breastMilk, title: l10n.feedBottleBreastMilk)
                bottleContentChip(.formula, title: l10n.feedBottleFormula)
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                bottleContentChip(.breastMilk, title: l10n.feedBottleBreastMilk)
                bottleContentChip(.formula, title: l10n.feedBottleFormula)
            }
        }

        BottleAmountControl(volumeMl: $draft.volumeMl, volumeUnit: volumeUnit, l10n: l10n, palette: palette)
    }

    private var breastMethodButton: some View {
        Button {
            if draft.feedMethod == .breast {
                draft.feedMethod = nil
                draft.breastSide = nil
                draft.leftDurationSeconds = nil
                draft.rightDurationSeconds = nil
            } else {
                draft.feedMethod = .breast
                draft.bottleContent = nil
                draft.volumeMl = nil
            }
        } label: {
            Text(l10n.feedMethodBreast)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: draft.feedMethod == .breast,
                accent: palette.accent
            )
        )
    }

    private var bottleMethodButton: some View {
        Button {
            if draft.feedMethod == .bottle {
                draft.feedMethod = nil
                draft.bottleContent = nil
                draft.volumeMl = nil
            } else {
                draft.feedMethod = .bottle
                draft.breastSide = nil
                draft.leftDurationSeconds = nil
                draft.rightDurationSeconds = nil
            }
        } label: {
            Text(l10n.feedMethodBottle)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: draft.feedMethod == .bottle,
                accent: palette.accent
            )
        )
    }

    private func bottleContentChip(_ content: BottleContent, title: String) -> some View {
        Button {
            draft.bottleContent = (draft.bottleContent == content) ? nil : content
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: draft.bottleContent == content,
                accent: palette.accent
            )
        )
    }
}

/// Side and durations of one nursing entry, in its own sheet and in a bottle entry switched to nursing.
struct EventEditBreastDetails: View {
    @Binding var draft: EventEditDraft
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    @ViewBuilder
    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                sideButton(.left, title: l10n.sideLeft)
                sideButton(.right, title: l10n.sideRight)
                sideButton(.both, title: l10n.sideBoth)
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                sideButton(.left, title: l10n.sideLeft)
                sideButton(.right, title: l10n.sideRight)
                sideButton(.both, title: l10n.sideBoth)
            }
        }

        VStack(spacing: 0) {
            durationStepperRow(
                title: pick("Trajanje · leva", "Duration · left"),
                seconds: $draft.leftDurationSeconds
            )
            NotebookHairlineDivider(palette: palette)
            durationStepperRow(
                title: pick("Trajanje · desna", "Duration · right"),
                seconds: $draft.rightDurationSeconds
            )
        }
        .notebookLedgerSurface(palette: palette)
    }

    private func durationStepperRow(title: String, seconds: Binding<Int?>) -> some View {
        let minutesValue = (seconds.wrappedValue ?? 0) / 60
        let displayText: String = {
            guard let sec = seconds.wrappedValue, sec > 0 else {
                return pick("Bez unosa", "Not set")
            }
            return SerbianFormatter.formatDuration(seconds: TimeInterval(sec), locale: locale)
        }()

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Stepper(
                value: Binding(
                    get: { minutesValue },
                    set: { nextMinutes in
                        let clamped = min(EventValidator.maxFeedDurationSeconds / 60, max(0, nextMinutes))
                        seconds.wrappedValue = clamped == 0 ? nil : clamped * 60
                    }
                ),
                in: 0...(EventValidator.maxFeedDurationSeconds / 60),
                step: 1
            ) {
                HStack(spacing: NotebookSpacing.xs) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                    Spacer(minLength: NotebookSpacing.xs)
                    Text(displayText)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                }
            }
        }
        .padding(NotebookSpacing.md)
    }

    private func sideButton(_ side: BreastSide, title: String) -> some View {
        Button {
            draft.breastSide = (draft.breastSide == side) ? nil : side
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: draft.breastSide == side,
                accent: palette.accent
            )
        )
    }
}
