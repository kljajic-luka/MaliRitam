import LittleRhythmCore
import SwiftUI

/// How the open Home shares its free height. Room above the hedgehog lowers it onto the shore; at night the rest goes
/// below it, so `Prikaži sve` rests just above the pads.
struct HomeHeroRoom: Equatable {
    var above: CGFloat = 0
    var below: CGFloat = 0
    var total: CGFloat { above + below }

    /// By day the pill keeps its room above the entries.
    static func day(free: CGFloat) -> HomeHeroRoom {
        HomeHeroRoom(above: min(150, max(0, free - HomePillRoom.needed)).rounded(.down))
    }

    static func night(free: CGFloat) -> HomeHeroRoom {
        let above = min(230, max(0, free) * 0.72).rounded(.down)
        return HomeHeroRoom(above: above, below: max(0, free - above).rounded(.down))
    }
}

/// What stands on the shore: the running timers, or the time since the last feed with the morning bubble under it.
struct HomeHeroSection: View {
    let store: AppStore
    let palette: NurseryPalette
    let summary: HomeDanasSummary
    let morningSummary: MorningSummary?
    let room: HomeHeroRoom
    let now: Date
    let isSettlingFirstLog: Bool
    let onEditActiveSleep: () -> Void

    var body: some View {
        let timeZone = store.currentTimeZone
        let locale = store.preferences.preferredLocale
        if store.home.activeSleep != nil || store.home.activeFeed != nil {
            HomeLiveTimerSurface(
                store: store, palette: palette, now: now, timeZone: timeZone, locale: locale, room: room,
                onOpenEditActiveSleep: onEditActiveSleep)
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HomeOpenHero(
                    summary: summary, volumeUnit: store.babyProfile.volumeUnit, timeZone: timeZone,
                    l10n: store.l10n, palette: palette, isSettlingFirstLog: isSettlingFirstLog,
                    recentCommit: store.recentlyCreatedEvent, room: room)
                if let morningSummary {
                    HomeMorningBubble(summary: morningSummary, locale: locale, palette: palette)
                }
            }
        }
    }
}
