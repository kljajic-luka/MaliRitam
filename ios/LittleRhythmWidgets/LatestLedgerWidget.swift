import Foundation
import RhythmSharedBridge
import SwiftUI
import WidgetKit

public struct LatestLedgerEntry: TimelineEntry, Sendable {
    public let date: Date
    public let projection: WidgetProjection?

    public init(date: Date, projection: WidgetProjection?) {
        self.date = date
        self.projection = projection
    }
}

public struct LatestLedgerProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> LatestLedgerEntry {
        LatestLedgerEntry(date: Date(), projection: nil)
    }

    public func getSnapshot(
        in context: Context,
        completion: @escaping @Sendable (LatestLedgerEntry) -> Void
    ) {
        Task {
            let projection = try? await WidgetProjectionStore().read()
            completion(LatestLedgerEntry(date: Date(), projection: projection))
        }
    }

    public func getTimeline(
        in context: Context,
        completion: @escaping @Sendable (Timeline<LatestLedgerEntry>) -> Void
    ) {
        Task {
            let now = Date()
            let projection = try? await WidgetProjectionStore().read()
            let entry = LatestLedgerEntry(date: now, projection: projection)
            let nextRefresh =
                Calendar.current.date(byAdding: .minute, value: 15, to: now)
                ?? now.addingTimeInterval(15 * 60)
            completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }
}

private struct WidgetNotebookPalette {
    let background: Color
    let surface: Color
    let primaryText: Color
    let secondaryText: Color
    let accent: Color
    let border: Color

    static func resolve(for colorScheme: ColorScheme) -> WidgetNotebookPalette {
        if colorScheme == .dark {
            return WidgetNotebookPalette(
                background: Color(red: 16.0 / 255.0, green: 20.0 / 255.0, blue: 19.0 / 255.0),  // #101413
                surface: Color(red: 22.0 / 255.0, green: 27.0 / 255.0, blue: 26.0 / 255.0),  // #161B1A
                primaryText: Color(red: 228.0 / 255.0, green: 230.0 / 255.0, blue: 225.0 / 255.0),  // #E4E6E1
                secondaryText: Color(red: 163.0 / 255.0, green: 174.0 / 255.0, blue: 167.0 / 255.0),  // #A3AEA7
                accent: Color(red: 189.0 / 255.0, green: 179.0 / 255.0, blue: 218.0 / 255.0),  // #BDB3DA
                border: Color(red: 44.0 / 255.0, green: 53.0 / 255.0, blue: 50.0 / 255.0)  // #2C3532
            )
        }
        return WidgetNotebookPalette(
            background: Color(red: 255.0 / 255.0, green: 247.0 / 255.0, blue: 238.0 / 255.0),  // #FFF7EE
            surface: Color(red: 255.0 / 255.0, green: 252.0 / 255.0, blue: 248.0 / 255.0),  // #FFFCF8
            primaryText: Color(red: 45.0 / 255.0, green: 36.0 / 255.0, blue: 51.0 / 255.0),  // #2D2433
            secondaryText: Color(red: 94.0 / 255.0, green: 81.0 / 255.0, blue: 104.0 / 255.0),  // #5E5168
            accent: Color(red: 90.0 / 255.0, green: 61.0 / 255.0, blue: 107.0 / 255.0),  // #5A3D6B
            border: Color(red: 230.0 / 255.0, green: 216.0 / 255.0, blue: 202.0 / 255.0)  // #E6D8CA
        )
    }
}

public struct LatestLedgerWidgetEntryView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var family

    let entry: LatestLedgerEntry

    private var palette: WidgetNotebookPalette {
        WidgetNotebookPalette.resolve(for: colorScheme)
    }

    private var locale: AppLocale {
        if let projection = entry.projection {
            return projection.locale
        }
        if let first = Locale.preferredLanguages.first, first.lowercased().hasPrefix("en") {
            return .en
        }
        return .srLatn
    }

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            HStack(spacing: 6) {
                Image(systemName: "book.closed")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                Text(pick("Poslednji zapisi", "Latest records"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
            }

            if let projection = entry.projection {
                VStack(spacing: 0) {
                    ledgerRow(
                        label: pick("Hranjenje", "Feed"),
                        icon: "drop",
                        timestampText: formattedTimestamp(date: projection.lastFeedUtc)
                    )

                    Rectangle()
                        .fill(palette.border)
                        .frame(height: 1)

                    ledgerRow(
                        label: pick("Pelena", "Diaper"),
                        icon: "leaf",
                        timestampText: formattedTimestamp(date: projection.lastDiaperUtc)
                    )

                    Rectangle()
                        .fill(palette.border)
                        .frame(height: 1)

                    ledgerRow(
                        label: pick("Spavanje", "Sleep"),
                        icon: "moon.zzz",
                        timestampText: formattedSleepTimestamp(
                            start: projection.lastCompletedSleepStartUtc,
                            end: projection.lastCompletedSleepEndUtc
                        )
                    )
                }
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
            } else {
                Spacer(minLength: 2)
                Text(pick("Uključi vidžet u Podešavanjima", "Enable widget in Settings"))
                    .font(family == .systemSmall ? .caption : .subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(palette.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(palette.border, lineWidth: 1)
                    )
                Spacer(minLength: 2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) {
            palette.background
        }
    }

    @ViewBuilder
    private func ledgerRow(label: String, icon: String, timestampText: String) -> some View {
        HStack(spacing: 6) {
            if family == .systemMedium {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(palette.secondaryText)
                    .accessibilityHidden(true)
            }
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)

            Spacer(minLength: 4)

            Text(timestampText)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(timestampText == "—" ? palette.secondaryText : palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, family == .systemSmall ? 8 : 10)
        .padding(.vertical, family == .systemSmall ? 5 : 6)
    }

    private func formattedTimestamp(date: Date?) -> String {
        guard let date else { return "—" }
        let timeZone = TimeZone.current
        let clock = SerbianFormatter.formatClock24(date, in: timeZone)
        if family == .systemSmall {
            let relative = SerbianFormatter.formatRelativeFreshness(from: date, to: entry.date, locale: locale)
            let dayHeading = localizedDayHeading(for: date, timeZone: timeZone)
            if dayHeading == (locale == .srLatn ? "Danas" : "Today") {
                return clock
            }
            return relative.count <= 14 ? relative : "\(dayHeading) · \(clock)"
        }
        let dayHeading = localizedDayHeading(for: date, timeZone: timeZone)
        return "\(dayHeading) · \(clock)"
    }

    private func formattedSleepTimestamp(start: Date?, end: Date?) -> String {
        guard let anchor = end ?? start else { return "—" }
        let timeZone = TimeZone.current
        if family == .systemMedium, let start, let end {
            let dayHeading = localizedDayHeading(for: end, timeZone: timeZone)
            let startClock = SerbianFormatter.formatClock24(start, in: timeZone)
            let endClock = SerbianFormatter.formatClock24(end, in: timeZone)
            return "\(dayHeading) · \(startClock)–\(endClock)"
        }
        return formattedTimestamp(date: anchor)
    }

    private func localizedDayHeading(for date: Date, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let key = String(
            format: "%04d-%02d-%02d",
            comps.year ?? 1970,
            comps.month ?? 1,
            comps.day ?? 1
        )
        return SerbianFormatter.formatDayHeading(
            for: key,
            now: entry.date,
            timeZone: timeZone,
            locale: locale
        )
    }
}

public struct LatestLedgerWidget: Widget {
    public let kind: String = "LatestLedgerWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LatestLedgerProvider()) { entry in
            LatestLedgerWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Poslednji zapisi")
        .description("Prikazuje samo do 3 poslednja vremena (hranjenje, pelena, spavanje) bez imena bebe i beleški.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
