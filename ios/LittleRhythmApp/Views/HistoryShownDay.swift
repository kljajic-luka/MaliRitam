import LittleRhythmCore
import SwiftUI

/// What the map shows: a day and the entry picked on it. Picking only looks; nothing here can write or open an editor.
/// Only the map and the picked row read it, so neither a new day nor a slide rebuilds the whole list.
@MainActor
@Observable
final class HistoryShownDay {
    /// `nil` while the list rests at its top: then the map follows the newest day.
    private(set) var dateKey: String?
    /// Kept after a delete, so Undo brings the entry back picked.
    private(set) var pickedId: UUID?
    @ObservationIgnored var newestKey: String?
    @ObservationIgnored var listTop: CGFloat = 0
    @ObservationIgnored var rowTops: [UUID: CGFloat] = [:]
    @ObservationIgnored private var followsListFrom = ContinuousClock.now

    /// Rows that move without a finger on the list must not change the day: a jump to a day or to the picked entry, and
    /// rows that close up after a delete.
    func holdDay() { followsListFrom = .now + .milliseconds(600) }

    /// For the day arrows and a new filter. The pick ends here.
    func show(_ dateKey: String?) {
        follow(dateKey)
        pickedId = nil
    }

    /// For a picked entry whose new time lies on another day.
    func follow(_ dateKey: String?) {
        holdDay()
        self.dateKey = dateKey
    }

    func pick(_ id: UUID) { pickedId = id }

    func rowMoved(to frame: CGRect, of dateKey: String?) {
        let isAtTop = frame.minY <= listTop + 20 && frame.maxY > listTop + 20
        guard isAtTop, dateKey != self.dateKey, ContinuousClock.now >= followsListFrom else { return }
        if (dateKey ?? newestKey) != (self.dateKey ?? newestKey) { pickedId = nil }
        self.dateKey = dateKey
    }

    /// The shown day, or the next older one once its last entry is gone.
    func index(in sections: [HistoryDaySection]) -> Int {
        guard let dateKey else { return 0 }
        return sections.firstIndex { $0.dateKey <= dateKey } ?? max(0, sections.count - 1)
    }
}

/// The tint of the picked row. It reads the pick by itself, so a slide redraws these backgrounds and not the list.
struct HistoryPickedRow: ViewModifier {
    let event: BabyEvent?  // `nil` for private care, which can never be picked.
    let shownDay: HistoryShownDay
    let palette: NurseryPalette

    func body(content: Content) -> some View {
        let picked = event.flatMap { $0.id == shownDay.pickedId ? $0.kind : nil }
        content
            .background {
                if let picked {
                    palette.tint(for: picked).opacity(0.55)
                        .overlay(alignment: .leading) { palette.tintInk(for: picked).frame(width: 4) }
                }
            }
            .onGlobalFrame { if let event { shownDay.rowTops[event.id] = $0.minY } }
            .accessibilityAddTraits(picked == nil ? [] : .isSelected)
    }
}
