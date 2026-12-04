import Foundation
import RhythmDomain

/// Gender-neutral postcard text with a factual highlight from the shared 24-hour window.
public enum FamilyPostcardFormatter {
    public static func format(
        snapshot: FamilyPostcardSnapshot,
        locale: AppLocale = .srLatn,
        volumeUnit: VolumeUnit = .ml,
        optionalNickname: String? = nil,
        optionalAgeLabel: String? = nil
    ) -> String {
        let cleanName = optionalNickname?.trimmingCharacters(in: .whitespacesAndNewlines)
        let subject = cleanName.flatMap { $0.isEmpty ? nil : $0 } ?? (locale == .srLatn ? "Naša beba" : "Our baby")
        let opening = openingLine(subject: subject, ageLabel: optionalAgeLabel, locale: locale)
        let highlight = snapshot.hasAnyRecords ? highlightText(snapshot: snapshot, locale: locale) : nil
        let firstLine = [opening, highlight].compactMap { $0 }.joined(separator: " ")
        let parts =
            snapshot.hasAnyRecords ? summaryParts(snapshot: snapshot, locale: locale, volumeUnit: volumeUnit) : []
        let lastDay = locale == .srLatn ? "Za 24 sata" : "Last 24 hours"
        let empty = locale == .srLatn ? "još nema zabeleženih unosa" : "no recorded entries yet"
        let summary = parts.isEmpty ? empty : parts.joined(separator: ", ")
        return "\(firstLine)\n\(lastDay): \(summary)."
    }

    private static func openingLine(subject: String, ageLabel: String?, locale: AppLocale) -> String {
        guard let age = ageLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !age.isEmpty else {
            return "\(subject)."
        }
        let postcardAge =
            locale == .en
            ? age.replacingOccurrences(of: " in this world", with: " in the world", options: [.anchored, .backwards])
            : age
        return "\(subject), \(postcardAge.prefix(1).lowercased())\(postcardAge.dropFirst())."
    }

    private static func highlightText(snapshot: FamilyPostcardSnapshot, locale: AppLocale) -> String? {
        if let seconds = snapshot.longestCompletedSleepSeconds24h, seconds > 0 {
            let duration = SerbianFormatter.formatCompactDuration(seconds: seconds)
            return locale == .srLatn ? "Najduži san: \(duration)." : "Longest sleep: \(duration)."
        }
        guard snapshot.feedCount24h > 0 else { return nil }
        return locale == .srLatn ? "Hranjenja: \(snapshot.feedCount24h)." : "Feeds: \(snapshot.feedCount24h)."
    }

    private static func summaryParts(
        snapshot: FamilyPostcardSnapshot,
        locale: AppLocale,
        volumeUnit: VolumeUnit
    ) -> [String] {
        var parts: [String] = []
        if snapshot.totalSleepSeconds24h > 0 {
            let duration = SerbianFormatter.formatCompactDuration(seconds: snapshot.totalSleepSeconds24h)
            parts.append(locale == .srLatn ? "\(duration) sna" : "\(duration) of sleep")
        } else if snapshot.isSleepActive {
            parts.append(locale == .srLatn ? "spavanje trenutno traje" : "sleep currently in progress")
        }
        if snapshot.feedCount24h > 0 {
            parts.append(feedClause(snapshot: snapshot, locale: locale, volumeUnit: volumeUnit))
        }
        if snapshot.diaperChangeCount24h > 0 {
            let count = snapshot.diaperChangeCount24h
            let text =
                locale == .srLatn
                ? SerbianFormatter.formatPlural(count: count, one: "pelena", few: "pelene", many: "pelena")
                : (count == 1 ? "1 diaper" : "\(count) diapers")
            parts.append(text)
        }
        if snapshot.tummyTimeMinutes24h > 0 {
            let minutes = snapshot.tummyTimeMinutes24h
            parts.append(locale == .srLatn ? "\(minutes) min na stomaku" : "\(minutes) min of tummy time")
        }
        return parts
    }

    private static func feedClause(
        snapshot: FamilyPostcardSnapshot, locale: AppLocale, volumeUnit: VolumeUnit
    ) -> String {
        let count = snapshot.feedCount24h
        let feedPart =
            locale == .srLatn
            ? SerbianFormatter.formatPlural(count: count, one: "hranjenje", few: "hranjenja", many: "hranjenja")
            : (count == 1 ? "1 feed" : "\(count) feeds")
        guard snapshot.bottleVolumeMl24h > 0 else { return feedPart }
        let volume = SerbianFormatter.formatVolume(ml: snapshot.bottleVolumeMl24h, unit: volumeUnit, locale: locale)
        let suffix = locale == .srLatn ? "\(volume) na flašicu" : "\(volume) by bottle"
        return "\(feedPart) (\(suffix))"
    }
}
