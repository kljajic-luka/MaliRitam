import Foundation

/// Canonical public HTTPS URLs for Mali Ritam / Little Rhythm (`maliritam.com`).
public enum LittleRhythmPublicLinks {
    public static let domain = "maliritam.com"
    public static let supportEmail = "support@maliritam.com"
    public static let feedbackBoardFallbackURLString = "https://maliritam.com/feedback"
    public static let privacyPolicyURLString = "https://maliritam.com/privacy"
    public static let termsOfUseURLString = "https://maliritam.com/terms"

    public static var feedbackBoardFallbackURL: URL? {
        URL(string: feedbackBoardFallbackURLString)
    }

    public static var privacyPolicyURL: URL? {
        URL(string: privacyPolicyURLString)
    }

    public static var termsOfUseURL: URL? {
        URL(string: termsOfUseURLString)
    }

    /// Resolves an optional `Info.plist` URL string, ignoring empty values, unexpanded
    /// Xcode build placeholders, or non-HTTPS URLs, and falling back safely to `maliritam.com`.
    public static func resolveFeedbackBoardURL(
        rawInfoPlistValue: String?,
        fallbackURLString: String = feedbackBoardFallbackURLString
    ) -> URL? {
        if let rawInfoPlistValue {
            let trimmed = rawInfoPlistValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty,
                !trimmed.contains("$("),
                !trimmed.contains("[FEEDBACK_BOARD_URL]"),
                let configured = URL(string: trimmed),
                configured.scheme?.lowercased() == "https",
                let host = configured.host,
                !host.isEmpty
            {
                return configured
            }
        }
        return URL(string: fallbackURLString)
    }

    /// Resolves an optional numeric App Store Connect Apple ID (`Info.plist` `LittleRhythmAppStoreID`)
    /// into Apple's canonical `?action=write-review` URL. Returns `nil` when empty, unexpanded, or
    /// non-numeric so TestFlight builds hide the Settings review row instead of showing a dead link.
    public static func appStoreWriteReviewURL(rawAppStoreID: String?) -> URL? {
        guard let rawAppStoreID else { return nil }
        let trimmed = rawAppStoreID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 6,
            !trimmed.contains("$("),
            trimmed.allSatisfy({ $0.isASCII && $0.isNumber })
        else {
            return nil
        }
        return URL(string: "https://apps.apple.com/app/id\(trimmed)?action=write-review")
    }
}
