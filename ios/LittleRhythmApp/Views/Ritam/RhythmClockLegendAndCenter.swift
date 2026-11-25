import LittleRhythmCore
import SwiftUI

struct RhythmClockCenterSummary: View {
    let selectedDay: RhythmDaySummary?
    let palette: NurseryPalette
    let locale: AppLocale
    let timeZone: TimeZone
    let holeDiameter: CGFloat

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    var body: some View {
        VStack(spacing: 2) {
            if let day = selectedDay {
                Text(RhythmDayFormatters.chipTitle(for: day, timeZone: timeZone, locale: locale))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if day.sleepArcs.isEmpty {
                    Text("—")
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                    Text(pick("Nema sna", "No sleep"))
                        .font(.caption2)
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                } else {
                    Text(formattedSleepHours(day.totalSleepHours))
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(pick("sna", "sleep"))
                        .font(.caption2)
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                }
            } else {
                Text("—")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .padding(.horizontal, NotebookSpacing.xxs)
        .frame(width: holeDiameter, height: holeDiameter)
        .allowsHitTesting(false)
    }

    private func formattedSleepHours(_ hours: Double) -> String {
        let formatted = String(format: "%.1f", hours)
        let localized = locale == .srLatn ? formatted.replacingOccurrences(of: ".", with: ",") : formatted
        return "\(localized) h"
    }
}

struct RhythmLegendItem: Identifiable {
    let color: Color
    let title: String

    var id: String { title }
}

struct RhythmLegendRow: View {
    let items: [RhythmLegendItem]
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                ForEach(items) { item in
                    legendBadge(color: item.color, title: item.title)
                }
            }
        } else {
            HStack(spacing: NotebookSpacing.md) {
                ForEach(items) { item in
                    legendBadge(color: item.color, title: item.title)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func legendBadge(color: Color, title: String) -> some View {
        HStack(spacing: NotebookSpacing.xs) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.secondaryText)
        }
    }
}
