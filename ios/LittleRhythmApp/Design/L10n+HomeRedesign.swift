import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - Build #1 Home Redesign (R5, Spec §6.1)

    public var homeThemeSwitchToNightAction: String { pick("Prebaci na noćni izgled", "Switch to Night mode") }
    public var homeThemeSwitchToDayAction: String { pick("Prebaci na dnevni izgled", "Switch to Day mode") }
    public var homeHeroSinceFeedLabel: String { pick("Od hranjenja", "Since last feed") }
    /// Night Calm hero label above the still clock time (proofreader flag `home.hero.nightLastFeed`).
    public var homeHeroNightLastFeedLabel: String { pick("Poslednje hranjenje", "Last feed") }
    /// VoiceOver sentence for the Night Calm hero, e.g. "Poslednje hranjenje u 02:14" / "Last feed at 02:14".
    public func homeHeroNightLastFeedSentence(clock: String) -> String {
        pick("Poslednje hranjenje u \(clock)", "Last feed at \(clock)")
    }
    public var homeHeroSleepingTitle: String { pick("Spava", "Sleeping") }
    public var homeHeroBreastLabel: String { pick("Dojka", "Breast") }
    public var homeDanasSleepTileLabel: String { pick("Spavanje", "Sleep") }
    public var homeDanasFeedsTileEmptyLabel: String { pick("Hranjenja", "Feeds") }
    public var homeDanasWetDiapersTileEmptyLabel: String { pick("Mokre pelene", "Wet diapers") }
    public var homeAllEntriesAction: String { pick("Svi zapisi", "All entries") }
    public var homeSleepPadStopAction: String { pick("Završi san", "End sleep") }
    /// The Hranjenje pad while nursing runs (`ADR-042`, bedside spec §2 and §7; proofreader flag `home.nursingPad.stop`).
    public var homeNursingPadStopAction: String { pick("Završi podoj", "End feed") }
    /// VoiceOver and Voice Control action that opens a pad's full sheet (proofreader flag `home.pad.allOptions`).
    public var homePadAllOptionsAction: String { pick("Sve opcije", "All options") }
    /// VoiceOver hint on a pad whose tap opens choices (`FD #32` Q6; proofreader flag `home.pad.opensChoices`).
    /// It names no place: at the largest text the choices can open as a sheet.
    public var homePadOpensChoicesHint: String { pick("Otvara izbor.", "Opens choices.") }
    /// Bare Night Home link under the hero (`ADR-042`, bedside spec §3 and §7; proofreader flag `home.night.showAll`).
    public var homeNightShowAllAction: String { pick("Prikaži sve", "Show everything") }
    /// The same link once the content shows (proofreader flag `home.night.hide`).
    public var homeNightHideAction: String { pick("Sakrij", "Hide") }

    public var homePadFeedInputLabels: [String] {
        locale == .srLatn ? ["Hranjenje", "Podoj", "Flašica"] : ["Feed", "Feeding", "Bottle"]
    }
    public var homePadDiaperInputLabels: [String] {
        locale == .srLatn ? ["Pelena", "Pelene"] : ["Diaper", "Nappy"]
    }
    public var homePadSleepInputLabels: [String] {
        locale == .srLatn ? ["Spavanje", "San"] : ["Sleep", "Nap"]
    }
    public var homePadStopNursingInputLabels: [String] {
        [homeNursingPadStopAction] + (locale == .srLatn ? ["Hranjenje", "Podoj"] : ["Feed", "Feeding"])
    }
    public var homePadStopSleepInputLabels: [String] {
        locale == .srLatn ? ["Završi san", "Zaustavi san", "Spavanje"] : ["End sleep", "Stop sleep", "Sleep"]
    }

    public func homeDanasFeedTileLabel(count: Int) -> String {
        guard locale == .srLatn else { return count == 1 ? "Feed" : "Feeds" }
        return SerbianFormatter.pluralForm(count: count, one: "Hranjenje", few: "Hranjenja", many: "Hranjenja")
    }

    public func homeDanasWetDiaperTileLabel(count: Int) -> String {
        guard locale == .srLatn else { return count == 1 ? "Wet diaper" : "Wet diapers" }
        return SerbianFormatter.pluralForm(
            count: count, one: "Mokra pelena", few: "Mokre pelene", many: "Mokrih pelena")
    }

    public var homeFeedPadHint: String {
        locale.localizedCopy(
            "home.feedPadHint", fallback: pick("Dodirni „Hranjenje“ za prvi unos.", "Tap Feed to log your first feed.")
        )
    }

    public func homeDanasFeedCount(_ count: Int) -> String {
        "\(count) \(homeDanasFeedTileLabel(count: count).lowercased())"
    }
}
