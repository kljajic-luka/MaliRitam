import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Night Helper Tips Catalog & Bilingual Guardrails")
struct NightHelperTipsTests {
    @Test("Both locales return exact tip & shortcut counts with non-empty bilingual parity")
    func bilingualParityAndExactCounts() {
        let srTips = NightHelperTipsCatalog.tips(for: .srLatn)
        let enTips = NightHelperTipsCatalog.tips(for: .en)
        #expect(srTips.count == NightHelperTipsCatalog.expectedTipCount)
        #expect(enTips.count == NightHelperTipsCatalog.expectedTipCount)
        #expect(srTips.map(\.id) == ["home-widget", "siri-shortcuts"])
        #expect(srTips.map(\.id) == enTips.map(\.id))
        #expect(srTips.map(\.symbolName) == enTips.map(\.symbolName))
        for (srTip, enTip) in zip(srTips, enTips) {
            #expect(!srTip.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!enTip.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!srTip.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!enTip.detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        let srPhrases = NightHelperTipsCatalog.shortcutPhrases(for: .srLatn)
        let enPhrases = NightHelperTipsCatalog.shortcutPhrases(for: .en)
        #expect(srPhrases.count == NightHelperTipsCatalog.expectedShortcutCount)
        #expect(enPhrases.count == NightHelperTipsCatalog.expectedShortcutCount)
        #expect(srTips[1].phrases == srPhrases)
        #expect(enTips[1].phrases == enPhrases)
        #expect(srTips[0].detail.contains("početak spavanja koje traje i današnji broj"))
        #expect(enTips[0].detail.contains("Off by default"))
        #expect(enTips[0].detail.contains("running sleep's start and today's counts"))
    }

    @Test("Serbian guidance uses Ekavica diacritics and zero clinical or jargon strings")
    func serbianEkavicaDiacriticsAndZeroForbiddenStrings() {
        let forbiddenWords: Set<String> = [
            "corehaptics", "netflix", "terapija", "therapy", "medication", "lek",
            "doza", "dose", "dijagnoza", "diagnosis", "streak", "niz", "cilj",
            "obavezno", "moraš", "dečak", "devojčica", "spavao", "spavala",
            "jeo", "jela", "he", "she", "his", "her", "boy", "girl",
        ]
        let srText = Self.joinedText(for: .srLatn)
        let enText = Self.joinedText(for: .en)
        #expect(srText.contains("č") && srText.contains("ć") && srText.contains("š") && srText.contains("ž"))
        #expect(srText.contains("vremena") && srText.contains("beleški") && srText.contains("Zabeleži"))
        #expect(!srText.contains("vrijeme") && !srText.contains("bilješki") && !srText.contains("Zabilježi"))
        for combined in [srText, enText] {
            #expect(!combined.localizedCaseInsensitiveContains("CoreHaptics"))
            let tokens = Set(combined.lowercased().split { !$0.isLetter }.map(String.init))
            #expect(tokens.isDisjoint(with: forbiddenWords))
        }
    }

    private static func joinedText(for locale: AppLocale) -> String {
        NightHelperTipsCatalog.tips(for: locale)
            .flatMap { [$0.title, $0.detail] + $0.phrases }
            .joined(separator: " ")
    }
}
