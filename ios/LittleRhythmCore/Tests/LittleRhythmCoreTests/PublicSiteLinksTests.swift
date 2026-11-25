import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Canonical Public Site Links & Release Configuration Locks")
struct PublicSiteLinksTests {
    @Test("Canonical maliritam.com legal and feedback URLs resolve safely over HTTPS")
    func publicSiteLinksAndFallbackResolution() {
        #expect(LittleRhythmPublicLinks.domain == "maliritam.com")
        #expect(LittleRhythmPublicLinks.supportEmail == "support@maliritam.com")
        #expect(LittleRhythmPublicLinks.privacyPolicyURL?.absoluteString == "https://maliritam.com/privacy")
        #expect(LittleRhythmPublicLinks.termsOfUseURL?.absoluteString == "https://maliritam.com/terms")
        #expect(LittleRhythmPublicLinks.feedbackBoardFallbackURL?.absoluteString == "https://maliritam.com/feedback")

        let invalidInputs: [String?] = [
            nil, "", "   ", "$(LR_FEEDBACK_BOARD_URL)", "[FEEDBACK_BOARD_URL]",
            "http://maliritam.com/feedback", "https://",
        ]
        for rawValue in invalidInputs {
            let resolved = LittleRhythmPublicLinks.resolveFeedbackBoardURL(rawInfoPlistValue: rawValue)
            #expect(resolved?.absoluteString == "https://maliritam.com/feedback")
        }

        let overrideURL = LittleRhythmPublicLinks.resolveFeedbackBoardURL(
            rawInfoPlistValue: "  https://maliritam.com/ideas  "
        )
        #expect(overrideURL?.absoluteString == "https://maliritam.com/ideas")
    }

    @Test("Release xcconfig, AppStore fallback, and Settings legal links target maliritam.com")
    func releaseConfigAndSettingsLegalLinkLocks() throws {
        let iosRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let releaseXcconfig = try String(
            contentsOf: iosRoot.appendingPathComponent("Config/Release.xcconfig"),
            encoding: .utf8
        )
        #expect(releaseXcconfig.contains("LR_FEEDBACK_BOARD_URL = https:/$()/maliritam.com/feedback"))

        let feedbackState = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/State/AppStore+Feedback.swift"),
            encoding: .utf8
        )
        #expect(feedbackState.contains("https://maliritam.com/feedback"))
        #expect(!feedbackState.contains("littlerhythm.app"))

        let legalSection = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/Views/SettingsLegalLinksSection.swift"),
            encoding: .utf8
        )
        #expect(legalSection.contains("LittleRhythmPublicLinks.privacyPolicyURL"))
        #expect(legalSection.contains("LittleRhythmPublicLinks.termsOfUseURL"))

        let utilitySheets = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/Views/UtilitySheets.swift"),
            encoding: .utf8
        )
        #expect(utilitySheets.contains("SettingsLegalLinksSection("))

        let catalog = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/Resources/Localizable.xcstrings"),
            encoding: .utf8
        )
        #expect(catalog.contains("\"settings.legal.section\""))
        #expect(catalog.contains("\"settings.legal.privacy\""))
        #expect(catalog.contains("\"settings.legal.terms\""))
    }
}
