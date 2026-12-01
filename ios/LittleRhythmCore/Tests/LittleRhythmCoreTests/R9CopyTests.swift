import Foundation
import LittleRhythmCore
import Testing

struct R9CopyTests {
    @Test(arguments: [1, 2, 5, 11, 12, 21, 22])
    func morningCopyUsesSerbianPluralCategories(_ count: Int) {
        let summary = MorningSummary(wakingsCount: count, longestSleepSeconds: 3_600, nightFeedCount: 0)
        let noun = [1, 21].contains(count) ? "buđenje" : "buđenja"
        #expect(
            SerbianFormatter.formatMorningBubble(summary, locale: .srLatn)
                == "Dobro jutro. Noćas \(count) \(noun), najduži san 1 h."
        )
        let feedsOnly = MorningSummary(wakingsCount: 0, longestSleepSeconds: nil, nightFeedCount: count)
        let feeding = [1, 21].contains(count) ? "hranjenje" : "hranjenja"
        #expect(SerbianFormatter.formatMorningBubble(feedsOnly) == "Dobro jutro. Noćas \(count) \(feeding).")
    }

    @Test func copyLookupUsesSelectedLanguageAndSafeFallback() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).bundle")
        defer { try? FileManager.default.removeItem(at: root) }
        for (locale, text) in [(AppLocale.srLatn, "Hranjenje"), (.en, "Feed")] {
            let folder = root.appendingPathComponent("\(locale.rawValue).lproj")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try "\"action\" = \"\(text)\";".write(
                to: folder.appendingPathComponent("Localizable.strings"), atomically: true, encoding: .utf8
            )
        }
        let bundle = try #require(Bundle(url: root))
        #expect(AppLocale.srLatn.localizedCopy("action", fallback: "fallback", bundle: bundle) == "Hranjenje")
        #expect(AppLocale.en.localizedCopy("action", fallback: "fallback", bundle: bundle) == "Feed")
        #expect(AppLocale.en.localizedCopy("unknown", fallback: "fallback", bundle: bundle) == "fallback")
    }
}
