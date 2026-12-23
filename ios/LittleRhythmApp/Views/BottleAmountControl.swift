import LittleRhythmCore
import SwiftUI

/// The amount of one bottle (`FD #32`, Q11): a large number with a fine step on each side and six presets below.
/// No amount is its own choice and never reads as zero.
struct BottleAmountControl: View {
    @Binding var volumeMl: Int?
    /// One quiet line under the number. Its space is always kept, so nothing moves when it appears.
    var caption: String?
    /// The amount the sheet opened with. Ounce steps come back to it exactly.
    var startMl: Int?
    let volumeUnit: VolumeUnit
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @ScaledMetric(relativeTo: .largeTitle) private var digitSize: CGFloat = 56
    @ScaledMetric(relativeTo: .subheadline) private var captionHeight: CGFloat = 40

    var body: some View {
        VStack(spacing: NotebookSpacing.xs) {
            header
            if dynamicTypeSize.isAccessibilitySize {
                value
                HStack(spacing: NotebookSpacing.xs) {
                    stepButton(up: false)
                    stepButton(up: true)
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    stepButton(up: false)
                    value
                    stepButton(up: true)
                }
                .frame(minHeight: 72)
            }
            Text(caption ?? " ")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: captionHeight, alignment: .top)
                .accessibilityHidden(caption == nil)
            presets
                .padding(.top, NotebookSpacing.xs)
        }
        .haptic(.selection, trigger: volumeMl)
    }

    // MARK: - Title and no amount

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: NotebookSpacing.sm) {
                title
                Spacer(minLength: NotebookSpacing.sm)
                noAmountButton
            }
            VStack(alignment: .leading, spacing: 0) {
                title.fixedSize(horizontal: false, vertical: true)
                noAmountButton
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var title: some View {
        Text(l10n.feedVolumeUnitTitle(unit: volumeUnit))
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.secondaryText)
    }

    private var noAmountButton: some View {
        Button {
            volumeMl = nil
        } label: {
            Text(l10n.feedVolumeUnspecified(unit: volumeUnit))
                .font(.subheadline.weight(.semibold))
                .underline(volumeMl == nil)
                .foregroundStyle(palette.accent)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(volumeMl == nil ? .isSelected : [])
        .accessibilityIdentifier("bottle.amount.none")
    }

    // MARK: - Number and steps

    private var value: some View {
        valueText
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .contentTransition(
                MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
                    ? .numericText() : .identity
            )
            .motion(.number, value: volumeMl)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l10n.feedVolumeUnitTitle(unit: volumeUnit))
            .accessibilityValue(volumeMl.map(formatted) ?? l10n.feedVolumeUnspecified(unit: volumeUnit))
            .accessibilityAdjustableAction { step(up: $0 == .increment) }
            .accessibilityIdentifier("bottle.amount.value")
    }

    private var valueText: Text {
        guard let volumeMl else {
            return Text(l10n.feedVolumeUnspecified(unit: volumeUnit))
                .font(.titleRounded(.title))
                .foregroundStyle(palette.secondaryText)
        }
        let size = min(digitSize, 88)
        let number = formatted(volumeMl).split(separator: " ").first.map(String.init) ?? ""
        return Text(number)
            .font(.system(size: size, weight: .bold, design: .rounded).monospacedDigit())
            .foregroundStyle(palette.sceneDigits)
            + Text(" \(volumeUnit.rawValue)")
            .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
            .foregroundStyle(palette.secondaryText)
    }

    private func stepButton(up isUp: Bool) -> some View {
        let isAvailable = stepped(up: isUp) != nil
        let isWide = dynamicTypeSize.isAccessibilitySize
        let shape = RoundedRectangle(cornerRadius: isWide ? NotebookSpacing.controlCornerRadius : 30)
        return Button {
            step(up: isUp)
        } label: {
            Text((isUp ? "+" : "\u{2212}") + stepNumber)
                .number(.title3)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(palette.primaryText)
                .frame(minWidth: 60, maxWidth: isWide ? .infinity : 60, minHeight: 60)
                .background(shape.fill(palette.elevatedSurface))
                .overlay(shape.strokeBorder(palette.border, lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!isAvailable)
        .opacity(isAvailable ? 1 : 0.4)
        .accessibilityLabel(
            isUp
                ? l10n.bottleAmountMore("\(stepNumber) \(volumeUnit.rawValue)")
                : l10n.bottleAmountLess("\(stepNumber) \(volumeUnit.rawValue)")
        )
        .accessibilityIdentifier(isUp ? "bottle.amount.more" : "bottle.amount.less")
    }

    private var stepNumber: String { l10n.bottleAmountStep(unit: volumeUnit) }

    private func step(up isUp: Bool) {
        guard let next = stepped(up: isUp) else { return }
        volumeMl = next
    }

    private func stepped(up isUp: Bool) -> Int? {
        BottleAmountRule.stepped(volumeMl, up: isUp, unit: volumeUnit, startingFrom: startMl)
    }

    // MARK: - Presets

    private var presets: some View {
        let count = dynamicTypeSize.isAccessibilitySize ? 2 : dynamicTypeSize >= .xxLarge ? 3 : 6
        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: NotebookSpacing.xs), count: count),
            spacing: NotebookSpacing.xs
        ) {
            ForEach(Array(BottleAmountRule.presetsMl(for: volumeUnit).enumerated()), id: \.element) { index, preset in
                presetButton(preset, title: volumeUnit == .ml ? "\(preset)" : "\(index + 1)")
            }
        }
    }

    private func presetButton(_ preset: Int, title: String) -> some View {
        let isSelected = volumeMl == preset
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button {
            volumeMl = preset
        } label: {
            Text(title)
                .number(.callout, weight: isSelected ? .semibold : .medium)
                .foregroundStyle(isSelected ? palette.onAccentText : palette.primaryText)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(shape.fill(isSelected ? palette.accent : palette.elevatedSurface))
                .overlay(shape.strokeBorder(isSelected ? palette.accent : palette.border, lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(formatted(preset))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func formatted(_ volumeMl: Int) -> String {
        SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale)
    }
}
