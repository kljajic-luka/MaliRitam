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
            locale.localizedCopy("profile.feeding.combined", fallback: pick("Kombinovano", "Combo"))
        }
    }

    // MARK: - 3-Screen Progressive Onboarding

    var onboardingCoverHeadline: String {
        pick("Miran prostor za ritam tvoje bebe.", "A quiet space for your baby's rhythm.")
    }

    var onboardingCoverPrivacy: String {
        pick(
            "Podaci ostaju samo na ovom iPhone-u i u tvojoj rezervnoj kopiji. Bez naloga i praćenja.",
            "Records stay only on this iPhone and in your own device backup. No account, no tracking."
        )
    }

    var onboardingSkipShortAction: String {
        pick("Preskoči", "Skip")
    }

    var onboardingStartGentlyAction: String {
        pick("Započni polako", "Start gently")
    }

    var onboardingQuickFeedAction: String {
        pick("Ubeleži hranjenje odmah", "Log a feed now")
    }

    var onboardingImportCSVShort: String {
        pick("Prelaziš iz druge aplikacije? Uvezi CSV", "Switching from another app? Import CSV")
    }

    var onboardingStep2Title: String {
        pick("Koga upoznajemo?", "Who are we getting to know?")
    }

    var onboardingNamePrompt: String {
        pick("Ime ili nadimak bebe (opciono)", "Baby's name or nickname (optional)")
    }

    func onboardingGreetingEcho(_ name: String) -> String {
        pick("Zdravo, \(name)", "Hello, \(name)")
    }

    func onboardingStepProgress(current: Int, total: Int) -> String {
        pick("Korak \(current) od \(total)", "Step \(current) of \(total)")
    }

    var onboardingStep3Title: String {
        pick("Kako se beba trenutno hrani?", "How do you feed right now?")
    }

    var onboardingStep3Subtitle: String {
        pick(
            "Prilagođava brzi unos hranjenja. Lako se menja.",
            "Tailors your one-tap feed sheet. Change anytime."
        )
    }

    var onboardingOpenNotebookAction: String {
        pick("Otvori svesku", "Open notebook")
    }

    func feedingFocusSubtitle(_ mode: FeedingMode) -> String {
        switch mode {
        case .breastfeeding:
            pick("Brzi tajmer za levu i desnu stranu", "Quick left and right side timer")
        case .formula:
            pick("Unos količine u jednom koraku", "One-step volume logging")
        case .combo:
            pick("Dojenje i flašica na dohvat palca", "Nursing and bottle side by side")
        }
    }
}
