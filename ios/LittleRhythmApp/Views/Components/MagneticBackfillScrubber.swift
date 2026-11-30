import LittleRhythmCore
import SwiftUI

/// Hybrid 1-thumb magnetic backfill scrubber (`0..720` min ago, `Now` right-anchored)
/// with 1-tap quick chips, Night-clamped whisper detents, VoiceOver adjustable actions,
/// and an explicit bounded `DatePicker` escape hatch for `> 12h` timestamps (`CRAFT-008`).
struct MagneticBackfillScrubber: View {
    @Binding var date: Date
    let now: Date
    var minDate: Date?
    var maxDate: Date?
    var pickerMaxDate: Date?
    let stepMinutes: Int
    let timeZone: TimeZone
    let palette: NurseryPalette
    let l10n: L10n
    let haptics: NurseryHaptics
    let hapticsEnabled: Bool
    var onQuickChipSelected: ((Int) -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var isDragging = false
    @State private var lastSnappedMinutes: Int?
    @State private var showOlderDatePicker: Bool
    @State private var quickChipTapCount = 0

    private let quickPresets = [0, 5, 15, 30]
    private let rulerTicks = [720, 360, 180, 60, 30, 0]

    init(
        date: Binding<Date>,
        now: Date,
        minDate: Date? = nil,
        maxDate: Date? = nil,
        pickerMaxDate: Date? = nil,
        stepMinutes: Int,
        timeZone: TimeZone,
        palette: NurseryPalette,
        l10n: L10n,
        haptics: NurseryHaptics,
        hapticsEnabled: Bool,
        onQuickChipSelected: ((Int) -> Void)? = nil
    ) {
        self._date = date
        self.now = now
        self.minDate = minDate
        self.maxDate = maxDate
        self.pickerMaxDate = pickerMaxDate
        self.stepMinutes = stepMinutes
        self.timeZone = timeZone
        self.palette = palette
        self.l10n = l10n
        self.haptics = haptics
        self.hapticsEnabled = hapticsEnabled
        self.onQuickChipSelected = onQuickChipSelected
        self._showOlderDatePicker = State(
            initialValue: !BackfillScrubberMath.isWithinScrubberWindow(date.wrappedValue, now: now)
        )
    }

    private var clampedStep: Int { BackfillScrubberMath.clampedStepMinutes(stepMinutes) }
    private var effectiveMaxDate: Date { maxDate.map { min($0, now) } ?? now }
    private var effectivePickerMaxDate: Date { pickerMaxDate ?? effectiveMaxDate }
    private var currentMinutesAgo: Int { BackfillScrubberMath.minutesAgo(for: date, now: now) }
    private var isWithinWindow: Bool { BackfillScrubberMath.isWithinScrubberWindow(date, now: now) }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            quickChipsRow
            rulerSection
            olderDateEscapeHatch
        }
        .haptic(.selection, trigger: quickChipTapCount, enabled: hapticsEnabled)
    }

    @ViewBuilder
    private var quickChipsRow: some View {
        if dynamicTypeSize.isAccessibilitySize {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: NotebookSpacing.xs) {
                ForEach(quickPresets, id: \.self) { quickChip(minutes: $0) }
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                ForEach(quickPresets, id: \.self) { quickChip(minutes: $0) }
            }
        }
    }

    private func quickChip(minutes: Int) -> some View {
        let candidate = BackfillScrubberMath.date(forMinutesAgo: minutes, now: now)
        let isOutOfBounds = (minDate.map { candidate < $0 } ?? false) || candidate > effectiveMaxDate
        let isSelected = isWithinWindow && abs(currentMinutesAgo - minutes) == 0
        return Button {
            date = clampToBounds(candidate)
            lastSnappedMinutes = BackfillScrubberMath.minutesAgo(for: date, now: now)
            quickChipTapCount += 1
            onQuickChipSelected?(minutes)
        } label: {
            Text(l10n.scrubberQuickChipLabel(minutes)).monospacedDigit().frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: isSelected, accent: palette.accent))
        .disabled(isOutOfBounds)
        .opacity(isOutOfBounds ? 0.45 : 1.0)
    }

    private var rulerSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(readoutText)
                .titleRounded(.footnote, weight: .semibold).monospacedDigit()
                .foregroundStyle(isDragging ? palette.accent : palette.secondaryText)
                .opacity(isDragging ? 0 : 1)
                .lineLimit(nil).fixedSize(horizontal: false, vertical: true)

            GeometryReader { proxy in
                let width = max(1, proxy.size.width)
                let thumbRatio = BackfillScrubberMath.trackPosition(forMinutesAgo: currentMinutesAgo)
                let thumbX: CGFloat = CGFloat(thumbRatio) * width
                let pillX = min(max(thumbX, 76), max(76, width - 76))
                let thumbScale: CGFloat = (isDragging && !reduceMotion) ? 1.08 : 1.0
                let pressMotion = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)

                ZStack(alignment: .leading) {
                    Capsule().fill(palette.border).frame(height: 4)
                    Capsule().fill(palette.accent).frame(width: max(0, width - thumbX), height: 4).offset(x: thumbX)
                    ForEach(rulerTicks, id: \.self) { tickMinutes in
                        let tickRatio = BackfillScrubberMath.trackPosition(forMinutesAgo: tickMinutes)
                        let tickX: CGFloat = CGFloat(tickRatio) * width
                        Rectangle()
                            .fill(palette.secondaryText.opacity(tickMinutes == 60 ? 0.65 : 0.35))
                            .frame(width: tickMinutes == 60 ? 2 : 1, height: tickMinutes == 60 ? 18 : 12)
                            .position(x: tickX, y: 32)
                    }
                    Circle()
                        .fill(palette.surface).overlay(Circle().stroke(palette.accent, lineWidth: 2.5))
                        .frame(width: 28, height: 28).scaleEffect(thumbScale).position(x: thumbX, y: 32)
                        .animation(
                            reduceMotion ? nil : pressMotion.pressAnimation(isPressed: isDragging),
                            value: isDragging
                        )
                    if isDragging {
                        Text(readoutText)
                            .titleRounded(.footnote, weight: .semibold).monospacedDigit()
                            .foregroundStyle(palette.onAccentText)
                            .padding(.horizontal, NotebookSpacing.sm).padding(.vertical, 6)
                            .background(Capsule().fill(palette.accent))
                            .position(x: pillX, y: -4)
                    }
                }
                .frame(height: 64)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in handleDrag(locationX: value.location.x, width: width) }
                        .onEnded { _ in isDragging = false }
                )
            }
            .frame(height: 64)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l10n.scrubberAccessibilityLabel)
            .accessibilityValue(readoutText)
            .accessibilityAdjustableAction { adjustByAccessibility(direction: $0) }
        }
    }

    private var olderDateEscapeHatch: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Button {
                showOlderDatePicker.toggle()
            } label: {
                HStack(spacing: NotebookSpacing.xs) {
                    Image(systemName: "calendar")
                        .font(.footnote.weight(.medium)).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .accessibilityHidden(true)
                    Text(showOlderDatePicker ? l10n.scrubberHideOlderDateAction : l10n.scrubberOlderDateAction)
                        .font(.footnote.weight(.semibold)).multilineTextAlignment(.leading)
                        .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())

            if showOlderDatePicker { boundedDatePicker }
        }
        .motion(.select, value: showOlderDatePicker)
    }

    @ViewBuilder
    private var boundedDatePicker: some View {
        if let minDate, minDate <= effectivePickerMaxDate {
            DatePicker(
                l10n.timeSectionTitle, selection: $date,
                in: minDate...effectivePickerMaxDate, displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact).labelsHidden().tint(palette.accent).monospacedDigit()
        } else {
            DatePicker(
                l10n.timeSectionTitle, selection: $date,
                in: ...effectivePickerMaxDate, displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact).labelsHidden().tint(palette.accent).monospacedDigit()
        }
    }

    private var readoutText: String {
        let clockText = SerbianFormatter.formatClock24(date, in: timeZone)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now) ?? now
        let dayPrefix = calendar.isDate(date, inSameDayAs: yesterday) ? "\(l10n.scrubberYesterdayPrefix) " : ""
        let relative =
            currentMinutesAgo == 0 && isWithinWindow
            ? l10n.offsetNow
            : SerbianFormatter.formatRelativeFreshness(from: date, to: now, locale: l10n.locale)
        return "\(dayPrefix)\(clockText) · \(relative)"
    }

    private func handleDrag(locationX: CGFloat, width: CGFloat) {
        isDragging = true
        let position = Double(min(max(locationX / width, 0), 1))
        let minutes = BackfillScrubberMath.minutesAgo(forTrackPosition: position, stepMinutes: clampedStep)
        let candidate = clampToBounds(BackfillScrubberMath.date(forMinutesAgo: minutes, now: now))
        let resolvedMinutes = BackfillScrubberMath.minutesAgo(for: candidate, now: now)
        if resolvedMinutes != lastSnappedMinutes {
            lastSnappedMinutes = resolvedMinutes
            date = candidate
            haptics.playScrubberDetent(enabled: hapticsEnabled, clock: clock)
        }
    }

    private func adjustByAccessibility(direction: AccessibilityAdjustmentDirection) {
        let delta = direction == .increment ? -clampedStep : clampedStep
        let nextMinutes = BackfillScrubberMath.clampedMinutesAgo(currentMinutesAgo + delta)
        let candidate = clampToBounds(BackfillScrubberMath.date(forMinutesAgo: nextMinutes, now: now))
        date = candidate
        lastSnappedMinutes = BackfillScrubberMath.minutesAgo(for: candidate, now: now)
    }

    private func clampToBounds(_ candidate: Date) -> Date {
        let windowMin = now.addingTimeInterval(-TimeInterval(BackfillScrubberMath.maxMinutes * 60))
        let lowerBound = minDate.map { max($0, windowMin) } ?? windowMin
        let upperBound = max(lowerBound, effectiveMaxDate)
        return min(max(candidate, lowerBound), upperBound)
    }
}
