import Foundation
import RhythmDomain

/// Gender-neutral, sparse-first formatter for Family Postcard ("Dnevna razglednica").
/// Strictly omits zero categories, contains zero adequacy judgments, and strictly excludes `Dnevna nega`.
public enum FamilyPostcardFormatter {
    public static func format(
        snapshot: FamilyPostcardSnapshot,
        locale: AppLocale = .srLatn,
        volumeUnit: VolumeUnit = .ml,
        optionalNickname: String? = nil,
        optionalAgeLabel: String? = nil
    ) -> String {
        let cleanNick = optionalNickname?.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAge = optionalAgeLabel?.trimmingCharacters(in: .whitespacesAndNewlines)

        let subjectSr: String
        let subjectEn: String
        if let cleanNick, !cleanNick.isEmpty {
            subjectSr = "za bebu \(cleanNick)"
            subjectEn = "for \(cleanNick)"
        } else {
            subjectSr = "za našu bebu"
            subjectEn = "from us"
        }

        let ageSuffix: String
        if let cleanAge, !cleanAge.isEmpty {
            ageSuffix = " (\(cleanAge))"
        } else {
            ageSuffix = ""
        }

        if !snapshot.hasAnyRecords {
            switch locale {
            case .srLatn:
                return
                    "Pozdrav od nas! Kratki pregled \(subjectSr)\(ageSuffix) za poslednja 24 sata: još nema zabeleženih unosa."
            case .en:
                return
                    "Warm hello from us! A brief note \(subjectEn)\(ageSuffix) for the last 24 hours: no recorded entries yet."
            }
        }

        var parts: [String] = []

        if snapshot.totalSleepSeconds24h >= 60 {
            let dur = SerbianFormatter.formatDuration(seconds: snapshot.totalSleepSeconds24h, locale: locale)
            switch locale {
            case .srLatn:
                parts.append("zabeleženo \(dur) sna")
            case .en:
                parts.append("\(dur) of recorded sleep")
            }
        } else if snapshot.isSleepActive {
            switch locale {
            case .srLatn:
                parts.append("spavanje trenutno traje")
            case .en:
                parts.append("sleep currently in progress")
            }
        } else if snapshot.totalSleepSeconds24h > 0 {
            let dur = SerbianFormatter.formatDuration(seconds: snapshot.totalSleepSeconds24h, locale: locale)
            switch locale {
            case .srLatn:
                parts.append("zabeleženo \(dur) sna")
            case .en:
                parts.append("\(dur) of recorded sleep")
            }
        }

        if snapshot.feedCount24h > 0 {
            let feedPart: String
            switch locale {
            case .srLatn:
                feedPart = SerbianFormatter.formatPlural(
                    count: snapshot.feedCount24h,
                    one: "zabeleženo hranjenje",
                    few: "zabeležena hranjenja",
                    many: "zabeleženih hranjenja"
                )
            case .en:
                feedPart =
                    snapshot.feedCount24h == 1
                    ? "1 recorded feed"
                    : "\(snapshot.feedCount24h) recorded feeds"
            }
            if snapshot.bottleVolumeMl24h > 0 {
                let volStr = SerbianFormatter.formatVolume(
                    ml: snapshot.bottleVolumeMl24h, unit: volumeUnit, locale: locale)
                let bottleSuffix = locale == .srLatn ? "\(volStr) na flašicu" : "\(volStr) by bottle"
                parts.append("\(feedPart) (\(bottleSuffix))")
            } else {
                parts.append(feedPart)
            }
        }

        var diaperClauses: [String] = []
        if snapshot.wetDiaperCount24h > 0 {
            switch locale {
            case .srLatn:
                diaperClauses.append(
                    SerbianFormatter.formatPlural(
                        count: snapshot.wetDiaperCount24h,
                        one: "mokra pelena",
                        few: "mokre pelene",
                        many: "mokrih pelena"
                    ))
            case .en:
                diaperClauses.append(
                    snapshot.wetDiaperCount24h == 1 ? "1 wet diaper" : "\(snapshot.wetDiaperCount24h) wet diapers")
            }
        }
        if snapshot.dirtyDiaperCount24h > 0 {
            switch locale {
            case .srLatn:
                diaperClauses.append(
                    SerbianFormatter.formatPlural(
                        count: snapshot.dirtyDiaperCount24h,
                        one: "prljava pelena",
                        few: "prljave pelene",
                        many: "prljavih pelena"
                    ))
            case .en:
                diaperClauses.append(
                    snapshot.dirtyDiaperCount24h == 1
                        ? "1 dirty diaper" : "\(snapshot.dirtyDiaperCount24h) dirty diapers")
            }
        }
        if snapshot.unspecifiedDiaperCount24h > 0 && diaperClauses.isEmpty {
            switch locale {
            case .srLatn:
                diaperClauses.append(
                    SerbianFormatter.formatPlural(
                        count: snapshot.unspecifiedDiaperCount24h,
                        one: "zabeležena pelena",
                        few: "zabeležene pelene",
                        many: "zabeleženih pelena"
                    ))
            case .en:
                diaperClauses.append(
                    snapshot.unspecifiedDiaperCount24h == 1
                        ? "1 recorded diaper" : "\(snapshot.unspecifiedDiaperCount24h) recorded diapers")
            }
        }
        if !diaperClauses.isEmpty {
            parts.append(diaperClauses.joined(separator: locale == .srLatn ? " i " : " and "))
        }

        if snapshot.tummyTimeMinutes24h > 0 {
            switch locale {
            case .srLatn:
                parts.append("\(snapshot.tummyTimeMinutes24h) min na stomaku")
            case .en:
                parts.append("\(snapshot.tummyTimeMinutes24h) min of tummy time")
            }
        }

        if parts.isEmpty {
            switch locale {
            case .srLatn:
                return
                    "Pozdrav od nas! Kratki pregled \(subjectSr)\(ageSuffix) za poslednja 24 sata: još nema zabeleženih unosa."
            case .en:
                return
                    "Warm hello from us! A brief note \(subjectEn)\(ageSuffix) for the last 24 hours: no recorded entries yet."
            }
        }

        let summary = parts.joined(separator: ", ")
        switch locale {
        case .srLatn:
            return "Pozdrav od nas! Kratki pregled \(subjectSr)\(ageSuffix) u poslednja 24 sata: \(summary)."
        case .en:
            return "Warm hello from us! A brief note \(subjectEn)\(ageSuffix) over the last 24 hours: \(summary)."
        }
    }
}
