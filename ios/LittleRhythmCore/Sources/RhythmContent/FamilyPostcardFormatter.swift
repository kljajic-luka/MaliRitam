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
        let subject = resolveSubject(optionalNickname: optionalNickname, locale: locale)
        let ageSuffix = resolveAgeSuffix(optionalAgeLabel)

        guard snapshot.hasAnyRecords else {
            return formatEmptyMessage(subject: subject, ageSuffix: ageSuffix, locale: locale)
        }

        let parts = collectSummaryParts(snapshot: snapshot, locale: locale, volumeUnit: volumeUnit)
        guard !parts.isEmpty else {
            return formatEmptyMessage(subject: subject, ageSuffix: ageSuffix, locale: locale)
        }

        let summary = parts.joined(separator: ", ")
        switch locale {
        case .srLatn:
            return "Pozdrav od nas. Kratki pregled \(subject)\(ageSuffix) u poslednja 24 sata: \(summary)."
        case .en:
            return "A warm hello from us. A brief note \(subject)\(ageSuffix) over the last 24 hours: \(summary)."
        }
    }

    private static func resolveSubject(optionalNickname: String?, locale: AppLocale) -> String {
        if let clean = optionalNickname?.trimmingCharacters(in: .whitespacesAndNewlines), !clean.isEmpty {
            return locale == .srLatn ? "za bebu \(clean)" : "for \(clean)"
        }
        return locale == .srLatn ? "za našu bebu" : "from us"
    }

    private static func resolveAgeSuffix(_ optionalAgeLabel: String?) -> String {
        if let clean = optionalAgeLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !clean.isEmpty {
            return " (\(clean))"
        }
        return ""
    }

    private static func formatEmptyMessage(subject: String, ageSuffix: String, locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return
                "Pozdrav od nas. Kratki pregled \(subject)\(ageSuffix) za poslednja 24 sata: još nema zabeleženih unosa."
        case .en:
            return
                "A warm hello from us. A brief note \(subject)\(ageSuffix) for the last 24 hours: no recorded entries yet."
        }
    }

    private static func collectSummaryParts(
        snapshot: FamilyPostcardSnapshot,
        locale: AppLocale,
        volumeUnit: VolumeUnit
    ) -> [String] {
        var parts: [String] = []
        if let sleepClause = formatSleepClause(snapshot: snapshot, locale: locale) {
            parts.append(sleepClause)
        }
        if let feedClause = formatFeedClause(snapshot: snapshot, locale: locale, volumeUnit: volumeUnit) {
            parts.append(feedClause)
        }
        if let diaperClause = formatDiaperClause(snapshot: snapshot, locale: locale) {
            parts.append(diaperClause)
        }
        if snapshot.tummyTimeMinutes24h > 0 {
            let tummyClause =
                locale == .srLatn
                ? "\(snapshot.tummyTimeMinutes24h) min na stomaku"
                : "\(snapshot.tummyTimeMinutes24h) min of tummy time"
            parts.append(tummyClause)
        }
        return parts
    }

    private static func formatSleepClause(snapshot: FamilyPostcardSnapshot, locale: AppLocale) -> String? {
        if snapshot.totalSleepSeconds24h >= 60 {
            return formatSleepDuration(seconds: snapshot.totalSleepSeconds24h, locale: locale)
        }
        if snapshot.isSleepActive {
            return locale == .srLatn ? "spavanje trenutno traje" : "sleep currently in progress"
        }
        if snapshot.totalSleepSeconds24h > 0 {
            return formatSleepDuration(seconds: snapshot.totalSleepSeconds24h, locale: locale)
        }
        return nil
    }

    private static func formatSleepDuration(seconds: TimeInterval, locale: AppLocale) -> String {
        let dur = SerbianFormatter.formatDuration(seconds: seconds, locale: locale)
        return locale == .srLatn ? "zabeleženo \(dur) sna" : "\(dur) of recorded sleep"
    }

    private static func formatFeedClause(
        snapshot: FamilyPostcardSnapshot,
        locale: AppLocale,
        volumeUnit: VolumeUnit
    ) -> String? {
        guard snapshot.feedCount24h > 0 else { return nil }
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
            feedPart = snapshot.feedCount24h == 1 ? "1 recorded feed" : "\(snapshot.feedCount24h) recorded feeds"
        }
        guard snapshot.bottleVolumeMl24h > 0 else { return feedPart }
        let volStr = SerbianFormatter.formatVolume(ml: snapshot.bottleVolumeMl24h, unit: volumeUnit, locale: locale)
        let bottleSuffix = locale == .srLatn ? "\(volStr) na flašicu" : "\(volStr) by bottle"
        return "\(feedPart) (\(bottleSuffix))"
    }

    private static func formatDiaperClause(snapshot: FamilyPostcardSnapshot, locale: AppLocale) -> String? {
        var clauses: [String] = []
        if snapshot.wetDiaperCount24h > 0 {
            clauses.append(formatWetDiapers(snapshot.wetDiaperCount24h, locale: locale))
        }
        if snapshot.dirtyDiaperCount24h > 0 {
            clauses.append(formatDirtyDiapers(snapshot.dirtyDiaperCount24h, locale: locale))
        }
        if snapshot.unspecifiedDiaperCount24h > 0 && clauses.isEmpty {
            clauses.append(formatUnspecifiedDiapers(snapshot.unspecifiedDiaperCount24h, locale: locale))
        }
        guard !clauses.isEmpty else { return nil }
        return clauses.joined(separator: locale == .srLatn ? " i " : " and ")
    }

    private static func formatWetDiapers(_ count: Int, locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: count, one: "mokra pelena", few: "mokre pelene", many: "mokrih pelena"
            )
        case .en:
            return count == 1 ? "1 wet diaper" : "\(count) wet diapers"
        }
    }

    private static func formatDirtyDiapers(_ count: Int, locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: count, one: "prljava pelena", few: "prljave pelene", many: "prljavih pelena"
            )
        case .en:
            return count == 1 ? "1 dirty diaper" : "\(count) dirty diapers"
        }
    }

    private static func formatUnspecifiedDiapers(_ count: Int, locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: count, one: "zabeležena pelena", few: "zabeležene pelene", many: "zabeleženih pelena"
            )
        case .en:
            return count == 1 ? "1 recorded diaper" : "\(count) recorded diapers"
        }
    }
}
