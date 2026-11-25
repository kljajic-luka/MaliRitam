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
    let volumeUnit: VolumeUnit
    let locale: AppLocale
    let palette: NurseryPalette
    let l10n: L10n

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private let mlPresets = [30, 60, 90, 120, 150, 180]
    private let ozPresets = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    private var presetColumns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.adaptive(minimum: 84), spacing: NotebookSpacing.xs)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            bottleContentSection
            volumeSection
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

    private var volumeSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            CaptureSectionLabel(text: l10n.feedVolumeUnitTitle(unit: volumeUnit), palette: palette)

            LazyVGrid(columns: presetColumns, spacing: NotebookSpacing.xs) {
                Button(l10n.feedVolumeUnspecified(unit: volumeUnit)) {
                    volumeMl = nil
                }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: volumeMl == nil,
                        accent: palette.accent
                    )
                )

                volumePresetChips
            }

            volumeStepper
        }
        .haptic(.selection, trigger: volumeMl)
    }

    @ViewBuilder
    private var volumePresetChips: some View {
        if volumeUnit == .ml {
            ForEach(mlPresets, id: \.self) { presetMl in
                Button("\(presetMl) ml") {
                    volumeMl = volumeMl == presetMl ? nil : presetMl
                }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: volumeMl == presetMl,
                        accent: palette.accent
                    )
                )
            }
        } else {
            ForEach(ozPresets, id: \.self) { ozValue in
                let targetMl = VolumeUnit.ozToMl(ozValue)
                let label = SerbianFormatter.formatVolume(ml: targetMl, unit: .oz, locale: locale)
                Button(label) {
                    volumeMl = volumeMl == targetMl ? nil : targetMl
                }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: volumeMl == targetMl,
                        accent: palette.accent
                    )
                )
            }
        }
    }

    @ViewBuilder
    private var volumeStepper: some View {
        if volumeUnit == .ml {
            Stepper(
                value: Binding(
                    get: { volumeMl ?? 90 },
                    set: {
                        volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, $0))
                    }
                ),
                in: EventValidator.minVolumeMl...EventValidator.maxVolumeMl,
                step: 5
            ) {
                volumeStepperLabel(
                    volumeMl.map { SerbianFormatter.formatVolume(ml: $0, unit: .ml, locale: locale) }
                        ?? l10n.feedVolumeUnspecified(unit: .ml)
                )
            }
            .padding(.top, NotebookSpacing.xxs)
        } else {
            Stepper(
                value: Binding(
                    get: { volumeMl.map { SerbianFormatter.mlToOz($0) } ?? 3.0 },
                    set: { newOz in
                        let clamped = min(16.5, max(0.5, newOz))
                        let convertedMl = VolumeUnit.ozToMl(clamped)
                        volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, convertedMl))
                    }
                ),
                in: 0.5...16.5,
                step: 0.5
            ) {
                volumeStepperLabel(
                    volumeMl.map { SerbianFormatter.formatVolume(ml: $0, unit: .oz, locale: locale) }
                        ?? l10n.feedVolumeUnspecified(unit: .oz)
                )
            }
            .padding(.top, NotebookSpacing.xxs)
        }
    }

    private func volumeStepperLabel(_ text: String) -> some View {
        Text(text)
            .number(.headline, weight: .semibold)
            .foregroundStyle(palette.primaryText)
            .contentTransition(allowsNumericTransition ? .numericText() : .identity)
            .motion(.number, value: volumeMl)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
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
