import LittleRhythmCore
import SwiftUI

struct EventEditBottleVolumePicker: View {
    @Binding var volumeMl: Int?
    let volumeUnit: VolumeUnit
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette

    private let mlPresets = [30, 60, 90, 120, 150, 180]
    private let ozPresets: [Double] = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]

    private var unspecifiedTitle: String {
        if volumeUnit == .oz {
            return locale == .srLatn ? "Bez unosa oz" : "No oz"
        }
        return l10n.feedVolumeUnspecified
    }

    var body: some View {
        presetGrid
        volumeStepper
    }

    private var presetGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 88), spacing: NotebookSpacing.xs)],
            spacing: NotebookSpacing.xs
        ) {
            Button(unspecifiedTitle) { volumeMl = nil }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: volumeMl == nil,
                        accent: palette.accent
                    )
                )

            if volumeUnit == .oz {
                ForEach(ozPresets, id: \.self) { oz in
                    let targetMl = VolumeUnit.ozToMl(oz)
                    let label = SerbianFormatter.formatVolume(ml: targetMl, unit: .oz, locale: locale)
                    Button(label) {
                        volumeMl = (volumeMl == targetMl) ? nil : targetMl
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: volumeMl == targetMl,
                            accent: palette.accent
                        )
                    )
                }
            } else {
                ForEach(mlPresets, id: \.self) { ml in
                    Button("\(ml) ml") { volumeMl = (volumeMl == ml) ? nil : ml }
                        .buttonStyle(
                            NurseryChipButtonStyle(
                                palette: palette,
                                isSelected: volumeMl == ml,
                                accent: palette.accent
                            )
                        )
                }
            }
        }
    }

    @ViewBuilder
    private var volumeStepper: some View {
        if volumeUnit == .oz {
            Stepper(
                value: Binding(
                    get: {
                        if let volumeMl {
                            return SerbianFormatter.mlToOz(volumeMl)
                        }
                        return 3.0
                    },
                    set: { newOz in
                        let clamped = min(16.5, max(0.5, newOz))
                        volumeMl = min(
                            EventValidator.maxVolumeMl,
                            max(EventValidator.minVolumeMl, VolumeUnit.ozToMl(clamped))
                        )
                    }
                ),
                in: 0.5...16.5,
                step: 0.5
            ) {
                Text(
                    volumeMl.map { SerbianFormatter.formatVolume(ml: $0, unit: .oz, locale: locale) }
                        ?? unspecifiedTitle
                )
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
            }
        } else {
            Stepper(
                value: Binding(
                    get: { volumeMl ?? 90 },
                    set: { volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, $0)) }
                ),
                in: EventValidator.minVolumeMl...EventValidator.maxVolumeMl,
                step: 5
            ) {
                Text(volumeMl.map { "\($0) ml" } ?? unspecifiedTitle)
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
        }
    }
}
