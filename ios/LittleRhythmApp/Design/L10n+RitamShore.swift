import LittleRhythmCore

/// Words of the Still Water dial in Ritam (`FD #32`, `FL-R1`).
extension L10n {
    var ritamSleepLogged: String { pick("Zabeležen san", "Sleep logged") }
    var ritamSlideHint: String { pick("Prevuci po satu", "Slide around the clock") }
    var ritamEarlierEntry: String { pick("Raniji zapis", "Earlier entry") }
    var ritamLaterEntry: String { pick("Kasniji zapis", "Later entry") }
    var ritamAcrossMidnight: String { pick("preko ponoći", "across midnight") }
    var ritamBackToSummary: String { pick("Dodirni za povratak na pregled", "Tap to go back to the summary") }
    func ritamFeedsLegend(_ count: Int) -> String { pick("Hranjenja \(count)", "Feeds \(count)") }
    func ritamDiapersLegend(_ count: Int) -> String { pick("Pelene \(count)", "Diapers \(count)") }
}
