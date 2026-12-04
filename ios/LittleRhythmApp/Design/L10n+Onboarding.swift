import LittleRhythmCore

extension L10n {
    var onboardingGiftHeadline: String {
        locale.localizedCopy(
            "onboarding.gift.headline",
            fallback: pick("Mirno mesto za bebin ritam.", "A quiet home for your baby's rhythm.")
        )
    }

    var onboardingGiftPrivacy: String {
        locale.localizedCopy(
            "onboarding.gift.privacy",
            fallback: pick(
                "Podaci žive samo na ovom iPhone-u i u tvojoj rezervnoj kopiji.",
                "Records stay only on this iPhone and in your own device backup."
            )
        )
    }

    var onboardingGiftNoAccounts: String {
        locale.localizedCopy(
            "onboarding.gift.noAccounts", fallback: pick("Bez naloga, bez reklama.", "No accounts, no ads."))
    }

    var onboardingGiftName: String {
        locale.localizedCopy("onboarding.gift.name", fallback: pick("Ime (opciono)", "Name (optional)"))
    }

    public var onboardingBirthDateToggle: String {
        locale.localizedCopy(
            "onboarding.profile.birthDateToggle", fallback: pick("Datum rođenja (opciono)", "Birth date (optional)"))
    }

    public var onboardingStartAction: String {
        locale.localizedCopy("onboarding.start", fallback: pick("Počni", "Start"))
    }

    public var onboardingSkipAction: String {
        locale.localizedCopy("onboarding.skip", fallback: pick("Preskoči za sada", "Skip for now"))
    }

    var onboardingFeedingQuestion: String {
        locale.localizedCopy("onboarding.feeding.question", fallback: pick("Kako hranite bebu?", "How do you feed?"))
    }

    var onboardingFeedingSettingsNote: String {
        locale.localizedCopy(
            "onboarding.feeding.settingsNote",
            fallback: pick("Izbor možeš promeniti u podešavanjima.", "Change this anytime in Settings.")
        )
    }

    var onboardingImportHistory: String {
        locale.localizedCopy(
            "onboarding.importHistory",
            fallback: pick(
                "Prelaziš sa Nara ili Huckleberry? Uvezi istoriju", "Switching from Nara or Huckleberry? Import history"
            )
        )
    }

    func feedingFocusName(_ mode: FeedingMode) -> String {
        switch mode {
        case .breastfeeding:
            locale.localizedCopy("profile.feeding.breastfeeding", fallback: pick("Dojenje", "Breastfeeding"))
        case .formula:
            locale.localizedCopy("profile.feeding.bottle", fallback: pick("Flašica", "Bottle"))
        case .combo:
            locale.localizedCopy("profile.feeding.combined", fallback: pick("Kombinovano", "Combined"))
        }
    }
}
