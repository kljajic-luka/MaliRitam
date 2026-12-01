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
                "Zapisi ostaju na ovom iPhone-u i u tvojoj rezervnoj kopiji, ako je koristiš.",
                "Your records stay on this iPhone and in your own device backup, if you use one."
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
}
