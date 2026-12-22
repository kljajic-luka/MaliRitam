import LittleRhythmCore

/// Words of the day map in Zapisi (`FD #32`, `FL-Z1`).
extension L10n {
    var dayMapLabel: String { pick("Mapa dana", "Day map") }
    var dayMapOlderDay: String { pick("Prethodni dan", "Previous day") }
    var dayMapNewerDay: String { pick("Sledeći dan", "Next day") }
    /// The same words for a day without entries and for one with private care only.
    var dayMapNoMarks: String { pick("Nema zapisa na mapi za ovaj dan", "Nothing on the map for this day") }
}
