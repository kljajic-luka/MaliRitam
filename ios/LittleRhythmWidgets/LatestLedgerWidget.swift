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
            let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: now)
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
                background: Color(red: 18.0 / 255.0, green: 24.0 / 255.0, blue: 23.0 / 255.0), // #121817
                surface: Color(red: 23.0 / 255.0, green: 31.0 / 255.0, blue: 29.0 / 255.0), // #171F1D
                primaryText: Color(red: 230.0 / 255.0, green: 238.0 / 255.0, blue: 233.0 / 255.0), // #E6EEE9
                secondaryText: Color(red: 161.0 / 255.0, green: 179.0 / 255.0, blue: 170.0 / 255.0), // #A1B3AA
                accent: Color(red: 159.0 / 255.0, green: 217.0 / 255.0, blue: 194.0 / 255.0), // #9FD9C2
                border: Color(red: 43.0 / 255.0, green: 56.0 / 255.0, blue: 53.0 / 255.0) // #2B3835
            )
        }
        return WidgetNotebookPalette(
            background: Color(red: 247.0 / 255.0, green: 244.0 / 255.0, blue: 239.0 / 255.0), // #F7F4EF
            surface: Color(red: 252.0 / 255.0, green: 251.0 / 255.0, blue: 248.0 / 255.0), // #FCFBF8
            primaryText: Color(red: 33.0 / 255.0, green: 43.0 / 255.0, blue: 42.0 / 255.0), // #212B2A
            secondaryText: Color(red: 59.0 / 255.0, green: 77.0 / 255.0, blue: 73.0 / 255.0), // #3B4D49
            accent: Color(red: 33.0 / 255.0, green: 96.0 / 255.0, blue: 82.0 / 255.0), // #216052
            border: Color(red: 221.0 / 255.0, green: 213.0 / 255.0, blue: 199.0 / 255.0) // #DDD5C7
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

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: family == .systemSmall ? 6 : 8) {
            HStack(spacing: 6) {
                Image(systemName: "book.closed")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.accent)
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
        let tz = TimeZone.current
        let clock = SerbianFormatter.formatClock24(date, in: tz)
        if family == .systemSmall {
            let relative = SerbianFormatter.formatRelativeFreshness(from: date, to: entry.date, locale: locale)
            let dayHeading = localizedDayHeading(for: date, timeZone: tz)
            if dayHeading == (locale == .srLatn ? "Danas" : "Today") {
                return clock
            }
            return relative.count <= 14 ? relative : "\(dayHeading) · \(clock)"
        }
        let dayHeading = localizedDayHeading(for: date, timeZone: tz)
        return "\(dayHeading) · \(clock)"
    }

    private func formattedSleepTimestamp(start: Date?, end: Date?) -> String {
        guard let anchor = end ?? start else { return "—" }
        let tz = TimeZone.current
        if family == .systemMedium, let start, let end {
            let dayHeading = localizedDayHeading(for: end, timeZone: tz)
            let startClock = SerbianFormatter.formatClock24(start, in: tz)
            let endClock = SerbianFormatter.formatClock24(end, in: tz)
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
