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

        let settingsSheet = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/Views/Settings/SettingsSheet.swift"),
            encoding: .utf8
        )
        #expect(settingsSheet.contains("SettingsLegalLinksSection("))

        let catalog = try String(
            contentsOf: iosRoot.appendingPathComponent("LittleRhythmApp/Resources/Localizable.xcstrings"),
            encoding: .utf8
        )
        #expect(catalog.contains("\"settings.legal.section\""))
        #expect(catalog.contains("\"settings.legal.privacy\""))
        #expect(catalog.contains("\"settings.legal.terms\""))
    }

    @Test("App Store write-review URL hides cleanly until numeric App Store ID is configured")
    func appStoreWriteReviewURLResolution() {
        let unconfiguredInputs: [String?] = [
            nil, "", "   ", "$(LR_APP_STORE_ID)", "id6740123456", "abc123456", "12345", "67401 23456",
        ]
        for rawID in unconfiguredInputs {
            #expect(LittleRhythmPublicLinks.appStoreWriteReviewURL(rawAppStoreID: rawID) == nil)
        }

        let resolved = LittleRhythmPublicLinks.appStoreWriteReviewURL(rawAppStoreID: "  6740123456  ")
        #expect(resolved?.absoluteString == "https://apps.apple.com/app/id6740123456?action=write-review")
    }

    private func readIOSFile(_ relativePath: String) throws -> String {
        let iosRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: iosRoot.appendingPathComponent(relativePath), encoding: .utf8)
    }

    @Test("CRAFT-005 Info.plist, Settings support rows, Feedback UX health, and StoreKit review locks")
    func craft005SupportAndReviewWiringLocks() throws {
        let infoPlist = try readIOSFile("LittleRhythmApp/Info.plist")
        #expect(infoPlist.contains("<key>LittleRhythmAppStoreID</key>"))
        #expect(infoPlist.contains("<string>$(LR_APP_STORE_ID)</string>"))
        #expect(infoPlist.contains("<key>ITSAppUsesNonExemptEncryption</key>"))

        let releaseXcconfig = try readIOSFile("Config/Release.xcconfig")
        #expect(releaseXcconfig.contains("LR_APP_STORE_ID ="))

        let supportSection = try readIOSFile("LittleRhythmApp/Views/SettingsSupportSection.swift")
        #expect(supportSection.contains("l10n.settingsFeedbackRowTitle"))
        #expect(supportSection.contains("l10n.settingsRateAppStoreTitle"))
        #expect(supportSection.contains("if let reviewURL = appStoreWriteReviewURL"))

        let feedbackSheet = try readIOSFile("LittleRhythmApp/Views/FeedbackSheet.swift")
        #expect(feedbackSheet.contains("FeedbackMessageBuilder.uxHealthLine("))
        #expect(feedbackSheet.contains("feedback.uxHealthLine"))

        let reviewModifier = try readIOSFile("LittleRhythmApp/Views/Components/CalmReviewPromptModifier.swift")
        #expect(reviewModifier.contains("import StoreKit"))
        #expect(reviewModifier.contains("@Environment(\\.requestReview)"))
        #expect(reviewModifier.contains("Task.sleep(for: .seconds(2))"))
        #expect(reviewModifier.contains("store.shouldRequestAppStoreReview(at:"))
        #expect(reviewModifier.contains("store.recordAppStoreReviewPrompted(at:"))

        let rootView = try readIOSFile("LittleRhythmApp/Views/RootView.swift")
        #expect(rootView.contains(".calmDaytimeReviewPrompt("))

        let catalog = try readIOSFile("LittleRhythmApp/Resources/Localizable.xcstrings")
        #expect(catalog.contains("\"feedback.uxHealthPreviewTitle\""))
        #expect(catalog.contains("\"feedback.settingsRateAppStoreTitle\""))
        #expect(catalog.contains("\"feedback.settingsRateAppStoreSubtitle\""))
    }
}
