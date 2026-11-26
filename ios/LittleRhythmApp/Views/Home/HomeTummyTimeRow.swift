import LittleRhythmCore
import SwiftUI

struct HomeTummyTimeRow: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let onCustomTummyTime: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    labelBlock
                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        quickButton
                        customButton
                    }
                }
            } else {
                HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                    labelBlock
                    Spacer(minLength: NotebookSpacing.xs)
                    quickButton
                    customButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, NotebookSpacing.sm)
    }

    private var subtitle: String? {
        if let todayMins = store.home.todayTummyTimeMinutes, todayMins > 0 {
            return "\(l10n.tummyTimeTodayPrefix) \(todayMins) min"
        }
        if let last = store.home.lastTummyTime {
            return SerbianFormatter.formatObservationTime(last, now: now, displayTimeZone: timeZone, locale: locale)
        }
        return nil
    }

    private var labelBlock: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.tummyTimeTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.primaryText)

            if let subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
            }
        }
    }

    private var quickButton: some View {
        Button {
            Task { _ = await store.logTummyTime(offset: .now, durationMinutes: 3) }
        } label: {
            Text(l10n.tummyTimeQuickAdd)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)
    }

    private var customButton: some View {
        Button {
            onCustomTummyTime()
        } label: {
            Text(l10n.offsetCustom)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)
    }
}
