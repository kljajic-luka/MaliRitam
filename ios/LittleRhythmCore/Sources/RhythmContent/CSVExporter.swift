import Foundation
import RhythmDomain

/// Generated CSV payload ready for preview and user-initiated Share Sheet export.
public struct CSVExportResult: Equatable, Sendable {
    public let filename: String
    public let content: String
    public let rowCount: Int

    public init(filename: String, content: String, rowCount: Int) {
        self.filename = filename
        self.content = content
        self.rowCount = rowCount
    }
}

/// Formula-safe, versioned CSV exporter containing strictly factual recorded columns
/// (no internal UUIDs, identities, optional nicknames, or Dnevna nega rows).
public enum CSVExporter {
    public static let schemaVersion = "2"
    public static let header =
        "schema_version,occurred_at_utc,utc_offset,entered_tz,kind,ended_at_utc,feed_method,breast_side,left_duration_sec,right_duration_sec,bottle_content,volume_ml,volume_display,diaper_type,stool_note,sleep_tags,tummy_time_min,note"

    public static func export(
        events: [BabyEvent],
        exportedAt: Date,
        timeZone: TimeZone,
        locale: AppLocale = .srLatn,
        volumeUnit: VolumeUnit = .ml
    ) -> CSVExportResult {
        let chronological =
            events
            .filter { !$0.isDeleted }
            .sorted(by: SnapshotSorting.oldestFirst)

        var lines: [String] = [header]

        for event in chronological {
            let occurredIso = formatIso8601Utc(event.occurredAtUtc)
            let offsetStr = SerbianFormatter.formatUtcOffset(event.enteredUtcOffsetSeconds)

            var endedIso = ""
            var feedMethod = ""
            var breastSide = ""
            var leftDurationSec = ""
            var rightDurationSec = ""
            var bottleContent = ""
            var volumeMl = ""
            var volumeDisplay = ""
            var diaperType = ""
            var stoolNote = ""
            var sleepTags = ""
            var tummyTimeMin = ""
            var note = ""

            switch event.payload {
            case .feed(let d):
                if let end = d.endedAtUtc {
                    endedIso = formatIso8601Utc(end)
                }
                feedMethod = d.method?.rawValue ?? ""
                breastSide = d.breastSide?.rawValue ?? ""
                leftDurationSec = d.leftDurationSeconds.map(String.init) ?? ""
                rightDurationSec = d.rightDurationSeconds.map(String.init) ?? ""
                bottleContent = d.bottleContent?.rawValue ?? ""
                if let ml = d.volumeMl {
                    volumeMl = String(ml)
                    volumeDisplay = SerbianFormatter.formatVolume(ml: ml, unit: volumeUnit, locale: locale)
                }
                note = d.note ?? ""

            case .diaper(let d):
                diaperType = d.diaperType?.rawValue ?? ""
                stoolNote = d.stoolNote?.rawValue ?? ""
                note = d.note ?? ""

            case .sleep(let d):
                endedIso = formatIso8601Utc(d.endedAtUtc)
                sleepTags = d.tags.map(\.rawValue).joined(separator: "|")
                note = d.note ?? ""

            case .tummyTime(let d):
                tummyTimeMin = String(d.durationMinutes)
                note = d.note ?? ""
            }

            let fields = [
                schemaVersion,
                occurredIso,
                offsetStr,
                event.enteredTimeZoneId,
                event.kind.rawValue,
                endedIso,
                feedMethod,
                breastSide,
                leftDurationSec,
                rightDurationSec,
                bottleContent,
                volumeMl,
                volumeDisplay,
                diaperType,
                stoolNote,
                sleepTags,
                tummyTimeMin,
                note,
            ].map(escapeCSVField)

            lines.append(fields.joined(separator: ","))
        }

        let prefix = locale == .srLatn ? "mali-ritam-zapisi" : "little-rhythm-records"
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let dateKey = CheckupSnapshot.localDateKey(for: exportedAt, calendar: calendar)
        let filename = "\(prefix)-\(dateKey).csv"

        return CSVExportResult(
            filename: filename,
            content: lines.joined(separator: "\n") + "\n",
            rowCount: chronological.count
        )
    }

    private static let formulaTriggerScalars: Set<Unicode.Scalar> = [
        "=", "+", "-", "@", "\t", "\r", "\n",
    ]
    private static let csvQuotingScalars: Set<Unicode.Scalar> = [
        ",", "\"", "\n", "\r",
    ]

    /// Protects external spreadsheet tools against CSV formula injection by prefixing
    /// a single quote if the raw value starts with `=`, `+`, `-`, `@`, `\t`, `\r`, or `\n`.
    public static func sanitizeFormulaCell(_ value: String) -> String {
        guard let first = value.unicodeScalars.first else { return value }
        if formulaTriggerScalars.contains(first) {
            return "'" + value
        }
        return value
    }

    public static func escapeCSVField(_ raw: String) -> String {
        let safe = sanitizeFormulaCell(raw)
        if safe.unicodeScalars.contains(where: { csvQuotingScalars.contains($0) }) {
            let escaped = safe.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return safe
    }

    private static func formatIso8601Utc(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return String(
            format: "%04d-%02d-%02dT%02d:%02d:%02dZ",
            c.year ?? 1970,
            c.month ?? 1,
            c.day ?? 1,
            c.hour ?? 0,
            c.minute ?? 0,
            c.second ?? 0
        )
    }
}
