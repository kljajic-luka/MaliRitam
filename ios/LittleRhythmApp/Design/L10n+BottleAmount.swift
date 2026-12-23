import LittleRhythmCore

/// Words of the bottle amount and the rows below it (`FD #32`, Q11).
/// Proofreader flag (sr): `bottleAmountChanged`, `bottleAmountNext`, `bottleAmountLess` and `bottleAmountMore` are new
/// sentences.
extension L10n {
    func bottleAmountChanged(from original: String, usual: String) -> String {
        pick(
            "Bilo je \(original). Sledeća flašica ostaje \(usual).",
            "It was \(original). The next bottle stays \(usual).")
    }
    /// Under a new bottle with another amount than the usual one: saving it sets the usual amount.
    func bottleAmountNext(_ usual: String) -> String {
        pick("Sledeća flašica biće \(usual).", "The next bottle will be \(usual).")
    }
    func bottleAmountStep(unit: VolumeUnit) -> String {
        unit == .ml ? "\(BottleAmountRule.stepMl)" : pick("0,5", "\(BottleAmountRule.stepOz)")
    }
    func bottleAmountLess(_ step: String) -> String { pick("Manje za \(step)", "\(step) less") }
    func bottleAmountMore(_ step: String) -> String { pick("Više za \(step)", "\(step) more") }

    var editRowContents: String { pick("Sadržaj flašice", "Bottle contents") }
    var editRowMethod: String { pick("Način", "Method") }
    var editRowNote: String { pick("Beleška", "Note") }
    var editRowUnset: String { pick("Bez unosa", "Not set") }
    /// VoiceOver value of a row: what it holds, then whether it is open.
    func editRowSpoken(_ value: String, isOpen: Bool) -> String {
        "\(value), \(homeNightLinkValue(isRevealed: isOpen))"
    }
}
