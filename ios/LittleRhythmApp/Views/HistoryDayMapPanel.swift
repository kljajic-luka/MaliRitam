import LittleRhythmCore
import SwiftUI

/// Date, totals, map and picked entry of one day, above the Zapisi list (`FL-Z1`, `FL-Z2`).
struct HistoryDayMapPanel: View {
    let sections: [HistoryDaySection]
    let filter: HistoryFilter
    let shownDay: HistoryShownDay
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let volumeUnit: VolumeUnit
    let onShowDay: (Int) -> Void
    let onReveal: (BabyEvent) -> Void

    @State private var isSliding = false
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.hapticsEnabled) private var hapticsEnabled
    @Environment(\.motionClock) private var clock
    @ScaledMetric(relativeTo: .footnote) private var hoursHeight: CGFloat = 18

    private static let laneHeight: CGFloat = 25
    private static let ringRoom: CGFloat = 5  // Beside the map, for the ring of a picked mark at midnight.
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
        let index = shownDay.index(in: sections)
        // A sleep lasts 24 hours at most, so none reaches here from more than two days back.
        let events = sections.dropFirst(index).prefix(3).flatMap(\.items).compactMap(\.event)
        let pickedEvent = shownDay.pickedId.flatMap { id in
            sections.lazy.flatMap(\.items).compactMap(\.event).first { $0.id == id }
        }
        if sections.indices.contains(index),
            let map = HistoryDayMap(dateKey: sections[index].dateKey, events: events, timeZone: timeZone)
        {
            let picked = map.marks.first { $0.id == shownDay.pickedId }
            VStack(spacing: NotebookSpacing.xxs) {
                HStack(spacing: 0) {
                    dayArrow("chevron.left", to: index + 1, l10n.dayMapOlderDay, identifier: "zapisi.day.older")
                    heading(title(of: index), map.facts, sliding: isSliding ? picked.map { readout($0, map) } : nil)
                    dayArrow("chevron.right", to: index - 1, l10n.dayMapNewerDay, identifier: "zapisi.day.newer")
                }
                if map.marks.isEmpty {
                    // An empty day and a day with private care only look and sound the same here.
                    Text(l10n.historyEmptyDayPlaceholder).foregroundStyle(palette.secondaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: lanesHeight + hoursHeight + NotebookSpacing.xxs + NotebookSpacing.minHitTarget)
                        .accessibilityLabel(l10n.dayMapNoMarks)
                } else {
                    plot(map, picked: picked)
                    readoutRow(map, picked: picked)
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .onChange(of: pickedEvent) { _, event in
                // A new pick, a new time for it, or its return after Undo: the map and the list go to the entry.
                guard let event else { return }
                if picked == nil {
                    shownDay.follow(sections.first { $0.items.contains { $0.event?.id == event.id } }?.dateKey)
                }
                shownDay.holdDay()
                onReveal(event)
            }
        }
    }

    private func title(of index: Int) -> String {
        SerbianFormatter.formatDayHeading(
            for: sections[index].dateKey, now: now, timeZone: timeZone, locale: l10n.locale)
    }

    /// While a finger slides, its hand covers the readout below the map, so the picked entry shows here instead.
    private func heading(_ title: String, _ facts: HistoryDayFacts, sliding: String?) -> some View {
        // Under Sve the line keeps to feeds, diapers and sleep; tummy time has its marks and the spoken totals.
        let short = HistoryDayFacts(
            feedCount: facts.feedCount, diaperCount: facts.diaperCount, sleepSeconds: facts.sleepSeconds)
        // Breaks only after a dot, so "10 h 35 min sna" stays whole.
        let line = (filter == .all && !short.isEmpty ? short : facts).formattedSummary(locale: l10n.locale)?
            .replacingOccurrences(of: " ", with: "\u{A0}").replacingOccurrences(of: "·\u{A0}", with: "· ")
        return VStack(spacing: 2) {
            Text(title).titleRounded(.headline, weight: .semibold).foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("zapisi.day.title")
            Text(line ?? " ").foregroundStyle(palette.secondaryText).opacity(sliding == nil ? 1 : 0)
                .overlay {
                    Text(sliding ?? "").fontWeight(.semibold).foregroundStyle(palette.accent)
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
                .font(.footnote).monospacedDigit()
                .accessibilityHidden(true)  // The map speaks the totals and the picked entry.
        }
        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
    }

    private func dayArrow(_ symbol: String, to index: Int, _ label: String, identifier: String) -> some View {
        arrow(symbol, label, identifier: identifier, isEnabled: sections.indices.contains(index)) {
            onShowDay(index)
            AccessibilityNotification.Announcement(title(of: index)).post()
        }
    }

    private func arrow(
        _ symbol: String, _ label: String, identifier: String, isEnabled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.body.weight(.semibold)).foregroundStyle(palette.accent)
                .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!isEnabled).opacity(isEnabled ? 1 : 0.28)
        .accessibilityLabel(label).accessibilityIdentifier(identifier)
    }

    /// One picture that VoiceOver steps through entry by entry. The rows below hold every entry.
    private func plot(_ map: HistoryDayMap, picked: HistoryDayMap.Mark?) -> some View {
        HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            VStack(spacing: 0) {
                ForEach(lanes, id: \.self) { kind in
                    Image(systemName: kind == .sleep ? "moon.fill" : HistoryEventRow.symbolName(for: kind))
                        .font(.system(size: 13, weight: .semibold)).foregroundStyle(palette.tintInk(for: kind))
                        .frame(width: 20, height: Self.laneHeight)
                }
            }
            Canvas { context, size in
                context.translateBy(x: Self.ringRoom, y: 0)
                let width = size.width - 2 * Self.ringRoom
                drawHours(map.hours, in: context, width: width)
                if let start = picked?.span.lowerBound {
                    let line = Path(CGRect(x: start * width - 0.75, y: 0, width: 1.5, height: lanesHeight))
                    context.fill(line, with: .color(palette.accent))
                }
                for mark in map.marks { draw(mark, isPicked: mark.id == picked?.id, in: context, width: width) }
            }
            .frame(height: lanesHeight + hoursHeight).padding(.horizontal, -Self.ringRoom)
            .overlay { GeometryReader { touch(map, width: $0.size.width) } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(l10n.dayMapLabel)
        .accessibilityValue(picked.map { readout($0, map) } ?? map.facts.formattedSummary(locale: l10n.locale) ?? "")
        .accessibilityAdjustableAction { pick(map.neighbour(of: picked?.id, step: $0 == .increment ? 1 : -1)) }
        .accessibilityIdentifier("zapisi.map")
    }

    private func touch(_ map: HistoryDayMap, width: CGFloat) -> some View {
        HistoryMapTouch { point, start, slides in
            // The lane under the first touch: a thumb that slides sideways drifts up and down.
            let lane = Int(start.y / Self.laneHeight)
            let touched = lanes.indices.contains(lane) ? lanes[lane] : nil
            pick(map.nearest(to: point.x / width, touched: touched))
            if isSliding != slides { isSliding = slides }
        }
    }

    private func pick(_ mark: HistoryDayMap.Mark?) {
        guard let mark, mark.id != shownDay.pickedId else { return }
        shownDay.pickedId = mark.id
        NurseryHaptics.shared.playScrubberDetent(enabled: hapticsEnabled, clock: clock)  // Softer in Night Calm.
    }

    private func readoutRow(_ map: HistoryDayMap, picked: HistoryDayMap.Mark?) -> some View {
        HStack(spacing: 0) {
            entryArrow(step: -1, map, picked: picked)
            Text(picked.map { readout($0, map) } ?? l10n.dayMapHint)
                .font(.subheadline.weight(picked == nil ? .regular : .semibold)).monospacedDigit()
                .foregroundStyle(picked == nil ? palette.secondaryText : palette.accent)
                .lineLimit(1).minimumScaleFactor(0.75).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier(picked == nil ? "zapisi.map.hint" : "zapisi.map.readout")
                .accessibilityHidden(picked == nil)  // Only a finger can slide; VoiceOver steps instead.
            entryArrow(step: 1, map, picked: picked)
        }
    }

    private func entryArrow(step: Int, _ map: HistoryDayMap, picked: HistoryDayMap.Mark?) -> some View {
        let next = map.neighbour(of: picked?.id, step: step)
        let isLater = step > 0
        return arrow(
            isLater ? "chevron.right" : "chevron.left", isLater ? l10n.dayMapLaterEntry : l10n.dayMapEarlierEntry,
            identifier: isLater ? "zapisi.map.later" : "zapisi.map.earlier", isEnabled: next != nil
        ) {
            pick(next)
            if let next { AccessibilityNotification.Announcement(readout(next, map)).post() }
        }
    }

    /// Time and words of one entry. The place among entries of the same minute comes first, so long words never cut it.
    private func readout(_ mark: HistoryDayMap.Mark, _ map: HistoryDayMap) -> String {
        var parts = [SerbianFormatter.formatClock24(mark.event.occurredAtUtc, in: timeZone)]
        let mates = map.sameMinute(as: mark)
        if mates.count > 1, let place = mates.firstIndex(of: mark) {
            parts.append(l10n.dayMapPosition(place + 1, of: mates.count))
        }
        if case .sleep(let details) = mark.event.payload {
            let seconds = details.endedAtUtc.timeIntervalSince(mark.event.occurredAtUtc)
            let duration = SerbianFormatter.formatDuration(seconds: seconds, locale: l10n.locale)
            parts.append("\(l10n.historyFilterSleep) \(duration)")
        } else {
            parts.append(SerbianFormatter.formatEventSummary(mark.event, locale: l10n.locale, volumeUnit: volumeUnit))
        }
        return parts.joined(separator: " · ")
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

    private func draw(
        _ mark: HistoryDayMap.Mark, isPicked: Bool, in context: GraphicsContext, width: CGFloat
    ) {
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
        let ink = palette.tintInk(for: mark.kind)
        let isFull = isPicked || contrast == .increased
        let room = CGRect(x: 0, y: 0, width: width, height: lanesHeight)
        var day = context
        day.clip(to: Path(room))
        day.fill(Path(roundedRect: bar, cornerRadius: 4.5), with: .color(ink.opacity(isFull ? 1 : 0.78)))
        if isPicked {
            let ring = Path(roundedRect: bar.intersection(room).insetBy(dx: -3.1, dy: -3.1), cornerRadius: 7.6)
            context.stroke(ring, with: .color(ink), lineWidth: 1.8)
        }
    }
}
