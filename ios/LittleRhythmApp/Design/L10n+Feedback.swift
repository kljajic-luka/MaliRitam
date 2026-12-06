import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - Seamless Zero-SDK Feedback Loop

    public var feedbackSheetTitle: String {
        pick("Pošalji utisak", "Send feedback")
    }

    public var feedbackMakerHeaderTitle: String {
        pick("Piši direktno autoru aplikacije", "Write directly to the maker")
    }

    public var feedbackMakerHeaderBody: String {
        pick(
            """
            Svaku poruku čitam lično. Jedna rečenica je sasvim dovoljna i nalog nije potreban. \
            Molim te da u poruku ne upisuješ ime bebe ni beleške o nezi.
            """,
            """
            Every note is read personally by the maker. One sentence is plenty, and no account \
            is needed. Please never include baby names or care notes.
            """
        )
    }

    public var feedbackTopicSectionTitle: String {
        pick("Izaberi temu (dovoljan je jedan dodir)", "Pick a topic (one tap is enough)")
    }

    public func feedbackTopicTitle(_ topic: FeedbackTopic) -> String {
        FeedbackMessageBuilder.topicTitle(topic, locale: locale)
    }

    public var feedbackNoteSectionTitle: String {
        pick("Kratka poruka (opciono)", "Short note (optional)")
    }

    public var feedbackNotePlaceholder: String {
        pick("Jedna rečenica ili ostavi prazno...", "One sentence, or leave blank...")
    }

    public var feedbackAttachSummaryToggle: String {
        pick("Dodaj anonimni pregled korišćenih funkcija", "Attach anonymous feature summary")
    }

    public var feedbackAttachSummaryCaption: String {
        pick(
            """
            Samo verzija aplikacije, jezik, tema, grubi opseg aktivnih dana, oznake funkcija \
            i zbirni 14-dnevni brojači lakoće korišćenja — bez imena, datuma, beleški i Dnevne nege.
            """,
            """
            Only app version, language, theme, coarse active-days range, feature flags, and \
            aggregate 14-day UX health counters — zero names, dates, notes, or daily care items.
            """
        )
    }

    public var feedbackAttachDiagnosticsToggle: String {
        locale.localizedCopy(
            "feedback.attachDiagnosticsToggle",
            fallback: pick(
                "Dodaj tehničku dijagnostiku (zapisi rada i padovi)",
                "Attach technical diagnostics (logs & crash reports)"
            )
        )
    }

    public var feedbackAttachDiagnosticsCaption: String {
        locale.localizedCopy(
            "feedback.attachDiagnosticsCaption",
            fallback: pick(
                """
                Samo verzija aplikacije, tehnički zapisi rada u poslednja 24 sata (sa skrivenim \
                brojevima) i sažetak padova — bez imena, beleški i unosa o bebi.
                """,
                """
                Only app version, last 24h technical logs (with private values redacted), and \
                crash summaries — zero names, notes, or baby entries.
                """
            )
        )
    }

    public var diagnosticsPreparingBundle: String {
        locale.localizedCopy(
            "diagnostics.preparingBundle",
            fallback: pick("Priprema tehničkog izveštaja...", "Preparing technical report...")
        )
    }

    public var feedbackUxHealthPreviewTitle: String {
        pick(
            "14-dnevni pregled lakoće korišćenja (uključen u poruku)",
            "14-day UX health snapshot (included in note)"
        )
    }

    public var feedbackPreviewToggleTitle: String {
        pick("Prikaži tačan tekst koji se deli", "Preview exact text to share")
    }

    public var feedbackShareAction: String {
        pick("Podeli poruku (Viber, WhatsApp, Mail)", "Share note (Viber, WhatsApp, Mail)")
    }

    public var feedbackCopyAction: String {
        pick("Kopiraj poruku", "Copy note")
    }

    public var feedbackCopiedConfirmation: String {
        pick("Poruka je kopirana", "Note copied")
    }

    public var feedbackBoardLinkTitle: String {
        pick("Pregledaj i glasaj za ideje", "Browse & vote on feature ideas")
    }

    public var feedbackPrivacyRetentionNote: String {
        pick(
            "Poruke poslate podršci brišu se u roku od 90 dana.",
            "Support messages are deleted within 90 days."
        )
    }

    public var settingsFeedbackRowTitle: String {
        pick("Pošalji utisak autoru", "Share feedback with the maker")
    }

    public var settingsFeedbackRowSubtitle: String {
        pick(
            "15 sekundi, bez naloga — Viber, WhatsApp ili Mail",
            "15 seconds, no account — Viber, WhatsApp, or Mail"
        )
    }

    public var settingsRateAppStoreTitle: String {
        pick("Oceni aplikaciju u App Store-u", "Rate on the App Store")
    }

    public var settingsRateAppStoreSubtitle: String {
        pick(
            "Kratka ocena pomaže drugim porodicama da pronađu aplikaciju",
            "A short review helps other families discover the app"
        )
    }

    public var homeFeedbackCardTitle: String {
        pick("Kako ti Mali Ritam služi do sada?", "How is Little Rhythm feeling so far?")
    }

    public var homeFeedbackCardBody: String {
        pick(
            "Ako nešto smeta ili pomaže, jedna rečenica autoru puno znači — bez naloga i bez praćenja.",
            "If anything feels unclear or helpful, one sentence to the maker helps — no account, no tracking."
        )
    }

    public var homeFeedbackCardOpenAction: String {
        pick("Podeli utisak", "Share a thought")
    }

    public var homeFeedbackCardDismissAction: String {
        pick("Ne sada", "Not now")
    }
}
