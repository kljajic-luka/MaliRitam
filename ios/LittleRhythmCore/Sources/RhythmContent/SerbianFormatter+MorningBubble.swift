import Foundation
import RhythmDomain

extension SerbianFormatter {
    /// Formats a factual morning summary in the selected in-app language.
    public static func formatMorningBubble(_ summary: MorningSummary, locale: AppLocale = .srLatn) -> String {
        if let longest = summary.longestSleepSeconds {
            let duration = formatCompactDuration(seconds: longest)
            if summary.wakingsCount > 0 {
                let waking = morningCount(
                    summary.wakingsCount, key: "waking", locale: locale,
                    serbian: ("buđenje", "buđenja"), english: ("waking", "wakings")
                )
                let fallback =
                    locale == .srLatn
                    ? "Dobro jutro. Noćas %1$@, najduži san %2$@."
                    : "Good morning. Last night: %1$@, longest sleep %2$@."
                let format = locale.localizedCopy("home.morningBubble.wakingsAndSleep", fallback: fallback)
                return String(format: format, waking, duration)
            }
            let fallback =
                locale == .srLatn
                ? "Dobro jutro. Noćas najduži san %@." : "Good morning. Last night's longest sleep: %@."
            let format = locale.localizedCopy("home.morningBubble.longestSleepOnly", fallback: fallback)
            return String(format: format, duration)
        }
        let feeds = morningCount(
            summary.nightFeedCount, key: "feed", locale: locale,
            serbian: ("hranjenje", "hranjenja"), english: ("feed", "feeds")
        )
        let fallback = locale == .srLatn ? "Dobro jutro. Noćas %@." : "Good morning. Last night: %@."
        let format = locale.localizedCopy("home.morningBubble.feedsOnly", fallback: fallback)
        return String(format: format, feeds)
    }

    private static func morningCount(
        _ count: Int, key: String, locale: AppLocale, serbian: (one: String, plural: String),
        english: (one: String, plural: String)
    ) -> String {
        let form =
            locale == .srLatn
            ? pluralForm(count: count, one: "one", few: "few", many: "other") : (count == 1 ? "one" : "other")
        let nouns = locale == .srLatn ? serbian : english
        let fallback = "%lld " + (form == "one" ? nouns.one : nouns.plural)
        let format = locale.localizedCopy("home.morningBubble.\(key).\(form)", fallback: fallback)
        return String(format: format, Int64(count))
    }
}
