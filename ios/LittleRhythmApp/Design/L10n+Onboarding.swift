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
                "Sve ostaje na tvom telefonu. Bez naloga, bez reklama.",
                "Everything stays on your phone. No accounts, no ads."
            )
        )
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
