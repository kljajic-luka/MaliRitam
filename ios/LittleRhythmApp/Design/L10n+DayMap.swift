import LittleRhythmCore

/// Words of the day map in Zapisi (`FD #32`, `FL-Z1`, `FL-Z2`).
extension L10n {
    var dayMapLabel: String { pick("Mapa dana", "Day map") }
    var dayMapOlderDay: String { pick("Prethodni dan", "Previous day") }
    var dayMapNewerDay: String { pick("Sledeći dan", "Next day") }
    /// The same words for a day without entries and for one with private care only.
    var dayMapNoMarks: String { pick("Nema zapisa na mapi za ovaj dan", "Nothing on the map for this day") }
    var dayMapNoSleepBegan: String { pick("Nijedan san nije počeo ovog dana", "No sleep began on this day") }
    var dayMapHint: String { pick("Prevuci preko mape", "Slide across the map") }
    var dayMapEarlierEntry: String { pick("Raniji zapis", "Earlier entry") }
    var dayMapLaterEntry: String { pick("Kasniji zapis", "Later entry") }
    func dayMapPosition(_ index: Int, of count: Int) -> String { pick("\(index) od \(count)", "\(index) of \(count)") }
}
