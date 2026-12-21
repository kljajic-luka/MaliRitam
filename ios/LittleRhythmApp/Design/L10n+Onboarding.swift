import LittleRhythmCore

extension L10n {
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
}
