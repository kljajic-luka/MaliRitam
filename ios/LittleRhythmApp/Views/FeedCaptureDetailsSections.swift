import LittleRhythmCore
import SwiftUI

struct FeedBreastDetailsSection: View {
    @Binding var breastSide: BreastSide?
    @Binding var showManualSideDurations: Bool
    @Binding var leftDurationMinutes: Int
    @Binding var rightDurationMinutes: Int
    let palette: NurseryPalette
    let l10n: L10n

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            CaptureSectionLabel(text: l10n.feedSideTitle, palette: palette)

            sideChipGroup
                .haptic(.selection, trigger: breastSide)
                .motion(.select, value: breastSide)

            manualDurationsDisclosure
        }
    }

    @ViewBuilder
    private var sideChipGroup: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                sideChip(.left, title: l10n.sideLeft)
                sideChip(.right, title: l10n.sideRight)
                sideChip(.both, title: l10n.sideBoth)
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                sideChip(.left, title: l10n.sideLeft)
                sideChip(.right, title: l10n.sideRight)
                sideChip(.both, title: l10n.sideBoth)
            }
        }
    }

    private var manualDurationsDisclosure: some View {
        DisclosureGroup(isExpanded: $showManualSideDurations) {
            VStack(spacing: NotebookSpacing.xs) {
                Stepper(value: $leftDurationMinutes, in: 0...120, step: 1) {
                    stepperLabel("\(l10n.sideLeft): \(leftDurationMinutes) min", value: leftDurationMinutes)
                }
                .haptic(.selection, trigger: leftDurationMinutes)
                Stepper(value: $rightDurationMinutes, in: 0...120, step: 1) {
                    stepperLabel("\(l10n.sideRight): \(rightDurationMinutes) min", value: rightDurationMinutes)
                }
                .haptic(.selection, trigger: rightDurationMinutes)
            }
            .padding(.top, NotebookSpacing.xs)
        } label: {
            Text(l10n.feedManualDurationsTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
    }

    private func stepperLabel(_ text: String, value: Int) -> some View {
        Text(text)
            .number(.subheadline, weight: .semibold)
            .foregroundStyle(palette.primaryText)
            .contentTransition(allowsNumericTransition ? .numericText() : .identity)
            .motion(.number, value: value)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func sideChip(_ side: BreastSide, title: String) -> some View {
        Button {
            breastSide = breastSide == side ? nil : side
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: breastSide == side,
                accent: palette.accent
            )
        )
    }
}

struct FeedBottleDetailsSection: View {
    @Binding var bottleContent: BottleContent?
    @Binding var volumeMl: Int?
    let caption: String?
    let usualMl: Int
    let volumeUnit: VolumeUnit
    let palette: NurseryPalette
    let l10n: L10n

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            bottleContentSection
            BottleAmountControl(
                volumeMl: $volumeMl, caption: caption, startMl: usualMl, volumeUnit: volumeUnit, l10n: l10n,
                palette: palette)
        }
    }

    private var bottleContentSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            CaptureSectionLabel(text: l10n.feedBottleContentTitle, palette: palette)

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
        }
        .haptic(.selection, trigger: bottleContent)
        .motion(.select, value: bottleContent)
    }

    private func bottleContentChip(_ content: BottleContent, title: String) -> some View {
        Button {
            bottleContent = bottleContent == content ? nil : content
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: bottleContent == content,
                accent: palette.accent
            )
        )
    }
}
