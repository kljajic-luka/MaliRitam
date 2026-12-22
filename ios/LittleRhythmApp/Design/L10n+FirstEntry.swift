import LittleRhythmCore

/// Words on the first screen, the real empty Home (`FD #32` FL-D2, Q16).
extension L10n {
    var firstEntryTitle: String { pick("Prvi zapis", "Your first entry") }

    var firstEntryPrivacy: String {
        pick(
            "Podaci ostaju samo na ovom iPhone-u i u tvojoj rezervnoj kopiji. Bez naloga i praćenja.",
            "Records stay only on this iPhone and in your own device backup. No account, no tracking."
        )
    }

    /// Names the file type, so a parent knows which export works before the sheet opens.
    var firstEntryImportAction: String { pick("Uvezi zapise (CSV)", "Import history (CSV)") }
}
