import LittleRhythmCore
import SwiftUI

/// The day on the map; `nil` is the newest one. Only the map reads it, so a new day never rebuilds the whole list.
@MainActor
@Observable
final class HistoryShownDay {
    private(set) var dateKey: String?
    @ObservationIgnored var listTop: CGFloat = 0
    @ObservationIgnored private var followsListFrom = ContinuousClock.now

    /// For a move that takes the list along: rows that pass its top on the way must not change the day again.
    func show(_ dateKey: String?) {
        followsListFrom = .now + .milliseconds(600)
        self.dateKey = dateKey
    }

    func rowMoved(to frame: CGRect, of dateKey: String?) {
        let isAtTop = frame.minY <= listTop + 20 && frame.maxY > listTop + 20
        if isAtTop, dateKey != self.dateKey, ContinuousClock.now >= followsListFrom { self.dateKey = dateKey }
    }
}

/// Date, totals and map of one day, above the Zapisi list (`FL-Z1`).
struct HistoryDayMapPanel: View {
    let sections: [HistoryDaySection]
    let filter: HistoryFilter
    let shownDay: HistoryShownDay
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let onShowDay: (Int) -> Void

    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .footnote) private var hoursHeight: CGFloat = 18

    private static let laneHeight: CGFloat = 25
    private var lanesHeight: CGFloat { CGFloat(lanes.count) * Self.laneHeight }
    private var lanes: [EventKind] {
        switch filter {
        case .all, .care: return HistoryDayMap.lanes
        case .sleep: return [.sleep]
        case .feed: return [.feed]
        case .diaper: return [.diaper]
        case .tummyTime: return [.tummyTime]
        }
    }

    var body: some View {
        let index = shownDay.dateKey.flatMap { key in sections.firstIndex { $0.dateKey == key } } ?? 0
        // A sleep lasts 24 hours at most, so none reaches here from more than two days back.
        let events = sections.dropFirst(index).prefix(3).flatMap(\.items).compactMap(\.event)
        if sections.indices.contains(index),
            let map = HistoryDayMap(dateKey: sections[index].dateKey, events: events, timeZone: timeZone)
        {
            VStack(spacing: NotebookSpacing.xxs) {
                HStack(spacing: 0) {
                    arrow("chevron.left", to: index + 1, l10n.dayMapOlderDay, identifier: "zapisi.day.older")
                    heading(title(of: index), map.facts)
                    arrow("chevron.right", to: index - 1, l10n.dayMapNewerDay, identifier: "zapisi.day.newer")
                }
                if map.marks.isEmpty {
                    // An empty day and a day with private care only look and sound the same here.
                    Text(l10n.historyEmptyDayPlaceholder).foregroundStyle(palette.secondaryText)
                        .frame(maxWidth: .infinity).frame(height: lanesHeight + hoursHeight)
                        .accessibilityLabel(l10n.dayMapNoMarks)
                } else {
                    plot(map)
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.bottom, NotebookSpacing.xs)
        }
    }

    private func title(of index: Int) -> String {
        SerbianFormatter.formatDayHeading(
            for: sections[index].dateKey, now: now, timeZone: timeZone, locale: l10n.locale)
    }

    private func heading(_ title: String, _ facts: HistoryDayFacts) -> some View {
        // Under Sve the line keeps to feeds, diapers and sleep; tummy time has its marks and the spoken totals.
        let short = HistoryDayFacts(
            feedCount: facts.feedCount, diaperCount: facts.diaperCount, sleepSeconds: facts.sleepSeconds)
        let line = (filter == .all && !short.isEmpty ? short : facts).formattedSummary(locale: l10n.locale)
        return VStack(spacing: 2) {
            Text(title).titleRounded(.headline, weight: .semibold).foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("zapisi.day.title")
            Text(line ?? " ").font(.footnote).monospacedDigit().foregroundStyle(palette.secondaryText)
                .accessibilityHidden(true)  // The map speaks the totals.
        }
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
    }

    private func arrow(_ symbol: String, to index: Int, _ label: String, identifier: String) -> some View {
        let isEnabled = sections.indices.contains(index)
        return Button {
            onShowDay(index)
            AccessibilityNotification.Announcement(title(of: index)).post()
        } label: {
            Image(systemName: symbol).font(.body.weight(.semibold)).foregroundStyle(palette.accent)
                .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!isEnabled).opacity(isEnabled ? 1 : 0.28)
        .accessibilityLabel(label).accessibilityIdentifier(identifier)
    }

    /// One picture and one spoken summary. The rows below hold every entry.
    private func plot(_ map: HistoryDayMap) -> some View {
        HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            VStack(spacing: 0) {
                ForEach(lanes, id: \.self) { kind in
                    Image(systemName: kind == .sleep ? "moon.fill" : HistoryEventRow.symbolName(for: kind))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(palette.tintInk(for: kind))
                        .frame(width: 20, height: Self.laneHeight)
                }
            }
            Canvas { context, size in
                drawHours(map.hours, in: context, width: size.width)
                context.clip(to: Path(CGRect(origin: .zero, size: size)))
                for mark in map.marks { draw(mark, in: context, width: size.width) }
            }
            .frame(height: lanesHeight + hoursHeight)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(l10n.dayMapLabel)
        .accessibilityValue(map.facts.formattedSummary(locale: l10n.locale) ?? "")
        .accessibilityIdentifier("zapisi.map")
    }

    private func drawHours(_ hours: [Double], in context: GraphicsContext, width: CGFloat) {
        for lane in lanes.indices {
            let line = CGRect(x: 0, y: CGFloat(lane + 1) * Self.laneHeight - 1, width: width, height: 1)
            context.fill(Path(line), with: .color(palette.hairline))
        }
        let style: Font.TextStyle = palette.resolvedTheme == .night ? .footnote : .caption
        for (place, hour) in zip(hours, ["00", "06", "12", "18", "24"]) {
            let label = Text(verbatim: hour).font(.system(style, design: .rounded, weight: .medium)).monospacedDigit()
            let anchor: UnitPoint = place == 0 ? .topLeading : (place == 1 ? .topTrailing : .top)
            context.draw(
                label.foregroundStyle(palette.secondaryText), at: CGPoint(x: place * width, y: lanesHeight + 2),
                anchor: anchor)
        }
    }

    private func draw(_ mark: HistoryDayMap.Mark, in context: GraphicsContext, width: CGFloat) {
        guard let lane = lanes.firstIndex(of: mark.kind) else { return }
        let isSleep = mark.kind == .sleep
        let length = max(isSleep ? 5 : 7, (mark.span.upperBound - mark.span.lowerBound) * width)
        let left = mark.span.lowerBound * width - (isSleep ? 0 : length / 2)
        var bar = CGRect(
            x: min(width - length, max(0, left)), y: (CGFloat(lane) + 0.5) * Self.laneHeight - 4.5,
            width: length, height: 9)
        // Over midnight the bar runs on past the edge, so its cut end is flat.
        if mark.isCutAtStart { bar = bar.union(bar.offsetBy(dx: -9, dy: 0)) }
        if mark.isCutAtEnd { bar = bar.union(bar.offsetBy(dx: 9, dy: 0)) }
        let ink = palette.tintInk(for: mark.kind).opacity(contrast == .increased ? 1 : 0.78)
        context.fill(Path(roundedRect: bar, cornerRadius: 4.5), with: .color(ink))
    }
}
