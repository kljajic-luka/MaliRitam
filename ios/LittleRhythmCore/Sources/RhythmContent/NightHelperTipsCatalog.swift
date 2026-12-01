import Foundation
import RhythmDomain

/// Bilingual, non-clinical guidance for opt-in Home Widget and hands-free Siri/Action Button shortcuts.
public struct NightHelperTipsCatalog: Identifiable, Equatable, Sendable {
    public let id: String
    public let symbolName: String
    public let title: String
    public let detail: String
    public let phrases: [String]

    public static let expectedTipCount = 2
    public static let expectedShortcutCount = 6

    public static func tips(for locale: AppLocale) -> [NightHelperTipsCatalog] {
        let isSerbian = locale == .srLatn
        return [
            NightHelperTipsCatalog(
                id: "home-widget",
                symbolName: "rectangle.grid.1x2",
                title: isSerbian ? "Vidžet na početnom ekranu" : "Home Screen widget",
                detail: isSerbian
                    ? """
                    Podrazumevano je isključen. Ako ga uključiš iznad, dodaješ ga na početni ekran \
                    telefona — deli samo poslednja vremena, početak spavanja koje traje i današnji broj \
                    zapisa (hranjenje, pelena, spavanje), bez \
                    imena bebe, beleški i Dnevne nege.
                    """
                    : """
                    Off by default. Once turned on above, add it to your Home Screen — it shares \
                    only the latest times, the running sleep's start and today's counts (feed, diaper, sleep), \
                    with zero baby name, notes, \
                    or daily care items.
                    """,
                phrases: []
            ),
            NightHelperTipsCatalog(
                id: "siri-shortcuts",
                symbolName: "mic",
                title: isSerbian
                    ? "Siri i Action Button (6 prečica bez ruku)"
                    : "Siri & Action Button (6 hands-free shortcuts)",
                detail: isSerbian
                    ? """
                    U aplikaciji Prečice (Shortcuts) ili na Action Button možeš dodeliti neku od \
                    6 radnji, ili reći Siri:
                    """
                    : "Assign any of these 6 actions in Apple Shortcuts or the Action Button, or say to Siri:",
                phrases: shortcutPhrases(for: locale)
            ),
        ]
    }

    public static func shortcutPhrases(for locale: AppLocale) -> [String] {
        if locale == .srLatn {
            return [
                "Zabeleži hranjenje u Mali Ritam",
                "Zabeleži pelenu u Mali Ritam",
                "Pokreni spavanje u Mali Ritam",
                "Zaustavi spavanje u Mali Ritam",
                "Pokreni dojenje u Mali Ritam",
                "Zaustavi dojenje u Mali Ritam",
            ]
        }
        return [
            "Log feed in Little Rhythm",
            "Log diaper in Little Rhythm",
            "Start sleep in Little Rhythm",
            "Stop sleep in Little Rhythm",
            "Start nursing in Little Rhythm",
            "Stop nursing in Little Rhythm",
        ]
    }
}
