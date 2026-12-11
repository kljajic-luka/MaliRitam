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

    /// One entry per minute keeps "Od hranjenja" accurate without a 1 Hz timer (Spec §6.6).
    /// The app still reloads all timelines on every save, so new logs show at once.
    public func getTimeline(
        in context: Context,
        completion: @escaping @Sendable (Timeline<LatestLedgerEntry>) -> Void
    ) {
        Task {
            let projection = try? await WidgetProjectionStore().read()
            let entries = LedgerWidgetSchedule.entryDates(
                from: Date(),
                zajednoSyncedAtUtc: projection?.zajednoSyncedAtUtc
            ).map {
                LatestLedgerEntry(date: $0, projection: projection)
            }
            completion(Timeline(entries: entries, policy: .atEnd))
        }
    }
}

/// Widget copy of the `NurseryTheme` tokens; `scripts/lint-copy.py` fails on any drift.
/// Order matters for the lint: the night palette first, then the day palette.
struct WidgetNotebookPalette {
    let background: Color
    let surface: Color
    let primaryText: Color
    let secondaryText: Color
    let accent: Color
    let border: Color
    let tintFeed: Color
    let tintFeedInk: Color
    let tintDiaper: Color
    let tintDiaperInk: Color
    let tintSleep: Color
    let tintSleepInk: Color

    static func resolve(for colorScheme: ColorScheme) -> WidgetNotebookPalette {
        if colorScheme == .dark {
            return WidgetNotebookPalette(
                background: Color(red: 16.0 / 255.0, green: 20.0 / 255.0, blue: 19.0 / 255.0),  // #101413
                surface: Color(red: 26.0 / 255.0, green: 31.0 / 255.0, blue: 30.0 / 255.0),  // #1A1F1E
                primaryText: Color(red: 210.0 / 255.0, green: 206.0 / 255.0, blue: 196.0 / 255.0),  // #D2CEC4
                secondaryText: Color(red: 168.0 / 255.0, green: 165.0 / 255.0, blue: 158.0 / 255.0),  // #A8A59E
                accent: Color(red: 189.0 / 255.0, green: 179.0 / 255.0, blue: 218.0 / 255.0),  // #BDB3DA
                border: Color(red: 44.0 / 255.0, green: 53.0 / 255.0, blue: 50.0 / 255.0),  // #2C3532
                tintFeed: Color(red: 42.0 / 255.0, green: 36.0 / 255.0, blue: 32.0 / 255.0),  // #2A2420
                tintFeedInk: Color(red: 229.0 / 255.0, green: 195.0 / 255.0, blue: 166.0 / 255.0),  // #E5C3A6
                tintDiaper: Color(red: 27.0 / 255.0, green: 36.0 / 255.0, blue: 32.0 / 255.0),  // #1B2420
                tintDiaperInk: Color(red: 169.0 / 255.0, green: 201.0 / 255.0, blue: 180.0 / 255.0),  // #A9C9B4
                tintSleep: Color(red: 32.0 / 255.0, green: 30.0 / 255.0, blue: 41.0 / 255.0),  // #201E29
                tintSleepInk: Color(red: 189.0 / 255.0, green: 179.0 / 255.0, blue: 218.0 / 255.0)  // #BDB3DA
            )
        }
        return WidgetNotebookPalette(
            background: Color(red: 255.0 / 255.0, green: 247.0 / 255.0, blue: 238.0 / 255.0),  // #FFF7EE
            surface: Color(red: 255.0 / 255.0, green: 255.0 / 255.0, blue: 255.0 / 255.0),  // #FFFFFF
            primaryText: Color(red: 45.0 / 255.0, green: 36.0 / 255.0, blue: 51.0 / 255.0),  // #2D2433
            secondaryText: Color(red: 94.0 / 255.0, green: 81.0 / 255.0, blue: 104.0 / 255.0),  // #5E5168
            accent: Color(red: 90.0 / 255.0, green: 61.0 / 255.0, blue: 107.0 / 255.0),  // #5A3D6B
            border: Color(red: 230.0 / 255.0, green: 216.0 / 255.0, blue: 202.0 / 255.0),  // #E6D8CA
            tintFeed: Color(red: 251.0 / 255.0, green: 230.0 / 255.0, blue: 218.0 / 255.0),  // #FBE6DA
            tintFeedInk: Color(red: 122.0 / 255.0, green: 53.0 / 255.0, blue: 24.0 / 255.0),  // #7A3518
            tintDiaper: Color(red: 225.0 / 255.0, green: 239.0 / 255.0, blue: 231.0 / 255.0),  // #E1EFE7
            tintDiaperInk: Color(red: 31.0 / 255.0, green: 91.0 / 255.0, blue: 69.0 / 255.0),  // #1F5B45
            tintSleep: Color(red: 236.0 / 255.0, green: 232.0 / 255.0, blue: 245.0 / 255.0),  // #ECE8F5
            tintSleepInk: Color(red: 75.0 / 255.0, green: 63.0 / 255.0, blue: 120.0 / 255.0)  // #4B3F78
        )
    }
}

/// Root view: picks the layout from the widget family, rendering mode and StandBy (Spec §6.6).
/// Data comes only from the sanitized `WidgetProjection` (no name, notes, photos or `Dnevna nega`).
public struct LatestLedgerWidgetEntryView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsContainerBackground

    let entry: LatestLedgerEntry

    private var surface: LedgerWidgetSurface {
        if renderingMode == .accented { return .accented }
        if renderingMode == .vibrant { return .vibrant }
        return .fullColor
    }

    private var style: LedgerWidgetStyle {
        LedgerWidgetStyle(
            palette: WidgetNotebookPalette.resolve(for: colorScheme),
            presentation: LedgerWidgetPresentation.resolve(
                surface: surface,
                showsContainerBackground: showsContainerBackground
            )
        )
    }

    private var text: LedgerWidgetText {
        let locale: AppLocale
        if let projection = entry.projection {
            locale = projection.locale
        } else if let first = Locale.preferredLanguages.first, first.lowercased().hasPrefix("en") {
            locale = .en
        } else {
            locale = .srLatn
        }
        return LedgerWidgetText(locale: locale, now: entry.date, timeZone: .current)
    }

    public var body: some View {
        content
            .fontDesign(.rounded)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(for: .widget) {
                style.palette.background
            }
    }

    @ViewBuilder
    private var content: some View {
        if let projection = entry.projection {
            if style.presentation.isStandBy {
                LedgerStandByView(projection: projection, text: text, style: style)
            } else if family == .systemMedium {
                LedgerMediumView(projection: projection, text: text, style: style)
            } else {
                LedgerSmallView(projection: projection, text: text, style: style)
            }
        } else {
            LedgerDisabledView(text: text, style: style, isSmall: family == .systemSmall)
        }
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
        .description("Poslednja vremena, današnji broj zapisa i brzo beleženje, bez imena bebe i beleški.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
