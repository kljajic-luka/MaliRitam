import CryptoKit
import Foundation
import RhythmDomain

public enum ExternalCSVSource: String, Codable, CaseIterable, Sendable {
    case naraBaby = "nara_baby"
    case huckleberry = "huckleberry"
}

public enum ExternalCSVImportError: Error, Equatable, Sendable {
    case payloadTooLarge(maxBytes: Int)
    case emptyInput
    case malformedCSV(String)
    case unrecognizedFormat
}

public struct CSVImportPreview: Equatable, Sendable {
    public let detectedSource: ExternalCSVSource
    public let mappedEvents: [BabyEvent]
    public let mappedCount: Int
    public let skippedUnsupportedCount: Int
    public let invalidRowCount: Int
    public let duplicateCount: Int

    public init(
        detectedSource: ExternalCSVSource,
        mappedEvents: [BabyEvent],
        mappedCount: Int,
        skippedUnsupportedCount: Int,
        invalidRowCount: Int,
        duplicateCount: Int
    ) {
        self.detectedSource = detectedSource
        self.mappedEvents = mappedEvents
        self.mappedCount = mappedCount
        self.skippedUnsupportedCount = skippedUnsupportedCount
        self.invalidRowCount = invalidRowCount
        self.duplicateCount = duplicateCount
    }
}

/// Free, local-only RFC-4180 CSV importer supporting Nara Baby and Huckleberry exports.
/// Maps Sleep, Feed (breast & bottle with oz->ml conversion), and Diaper while skipping
/// unsupported clinical/medication/pump/solid rows and deduplicating by SHA-256 `legacySourceId`.
public enum NaraHuckleberryCSVImporter {
    public static let maxImportBytes = BackupCrypto.maxInputBytes

    public static func prepareImport(
        from data: Data,
        existingLegacySourceIds: Set<String> = [],
        targetBabyId: UUID = BabyProfile.defaultBabyId,
        defaultTimeZone: TimeZone = .current,
        now: Date = Date()
    ) throws -> CSVImportPreview {
        guard data.count <= maxImportBytes else {
            throw ExternalCSVImportError.payloadTooLarge(maxBytes: maxImportBytes)
        }
        guard var content = String(data: data, encoding: .utf8) else {
            throw ExternalCSVImportError.malformedCSV("File is not valid UTF-8")
        }
        if content.unicodeScalars.first == UnicodeScalar(0xFEFF) {
            content = String(content.unicodeScalars.dropFirst())
        }
        let rows = try parseRFC4180CSV(content)
        guard let headerRow = rows.first, !headerRow.isEmpty else {
            throw ExternalCSVImportError.emptyInput
        }

        let normalizedHeaders = headerRow.map(normalizeHeader)
        let source = try detectSource(headers: normalizedHeaders)

        var seenIds = existingLegacySourceIds
        let validator = EventValidator()
        var mappedEvents: [BabyEvent] = []
        var skippedUnsupported = 0
        var invalidRows = 0
        var duplicates = 0

        for row in rows.dropFirst() {
            if row.allSatisfy({ $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                continue
            }
            var columns: [String: String] = [:]
            for (idx, key) in normalizedHeaders.enumerated() where idx < row.count {
                columns[key] = row[idx].trimmingCharacters(in: .whitespacesAndNewlines)
            }

            let mappingOutcome: RowMappingOutcome
            switch source {
            case .huckleberry:
                mappingOutcome = mapHuckleberryRow(
                    columns,
                    babyId: targetBabyId,
                    timeZone: defaultTimeZone
                )
            case .naraBaby:
                mappingOutcome = mapNaraRow(
                    columns,
                    babyId: targetBabyId,
                    timeZone: defaultTimeZone
                )
            }

            switch mappingOutcome {
            case .unsupported:
                skippedUnsupported += 1
            case .invalid:
                invalidRows += 1
            case .mapped(let event):
                if let legacyId = event.legacySourceId, seenIds.contains(legacyId) {
                    duplicates += 1
                    continue
                }
                do {
                    try validator.validateEvent(event, now: now)
                    if let legacyId = event.legacySourceId {
                        seenIds.insert(legacyId)
                    }
                    mappedEvents.append(event)
                } catch {
                    invalidRows += 1
                }
            }
        }

        return CSVImportPreview(
            detectedSource: source,
            mappedEvents: mappedEvents,
            mappedCount: mappedEvents.count,
            skippedUnsupportedCount: skippedUnsupported,
            invalidRowCount: invalidRows,
            duplicateCount: duplicates
        )
    }

    public static func commitImport(
        _ preview: CSVImportPreview,
        into repository: any EventRepository
    ) async throws -> ImportedBatchResult {
        try await repository.importBatchAtomically(
            events: preview.mappedEvents,
            careItems: [],
            careEntries: [],
            babyProfilePatch: nil
        )
    }

    // MARK: - RFC-4180 Parser

    static func parseRFC4180CSV(_ text: String) throws -> [[String]] {
        let quoteScalar: Unicode.Scalar = "\""
        let commaScalar: Unicode.Scalar = ","
        let crScalar: Unicode.Scalar = "\r"
        let lfScalar: Unicode.Scalar = "\n"

        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = String.UnicodeScalarView()
        var inQuotes = false
        let scalars = Array(text.unicodeScalars)
        var i = 0

        while i < scalars.count {
            let scalar = scalars[i]
            if inQuotes {
                if scalar == quoteScalar {
                    if i + 1 < scalars.count && scalars[i + 1] == quoteScalar {
                        currentField.append(quoteScalar)
                        i += 2
                        continue
                    } else {
                        inQuotes = false
                        i += 1
                        continue
                    }
                } else {
                    currentField.append(scalar)
                    i += 1
                    continue
                }
            } else {
                if scalar == quoteScalar && currentField.isEmpty {
                    inQuotes = true
                    i += 1
                    continue
                } else if scalar == commaScalar {
                    currentRow.append(String(currentField))
                    currentField.removeAll(keepingCapacity: true)
                    i += 1
                    continue
                } else if scalar == crScalar {
                    if i + 1 < scalars.count && scalars[i + 1] == lfScalar {
                        i += 1
                    }
                    currentRow.append(String(currentField))
                    rows.append(currentRow)
                    currentRow = []
                    currentField.removeAll(keepingCapacity: true)
                    i += 1
                    continue
                } else if scalar == lfScalar {
                    currentRow.append(String(currentField))
                    rows.append(currentRow)
                    currentRow = []
                    currentField.removeAll(keepingCapacity: true)
                    i += 1
                    continue
                } else {
                    currentField.append(scalar)
                    i += 1
                    continue
                }
            }
        }

        if inQuotes {
            throw ExternalCSVImportError.malformedCSV("Unterminated quoted CSV field")
        }

        if !currentField.isEmpty || !currentRow.isEmpty {
            currentRow.append(String(currentField))
            rows.append(currentRow)
        }
        return rows
    }

    // MARK: - Source Detection & Row Mapping

    private enum RowMappingOutcome {
        case mapped(BabyEvent)
        case unsupported
        case invalid
    }

    private static func normalizeHeader(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    private static func detectSource(headers: [String]) throws -> ExternalCSVSource {
        let headerSet = Set(headers)
        if headerSet.contains("type") && headerSet.contains("start")
            && (headerSet.contains("start condition") || headerSet.contains("end condition") || headerSet.contains("start location")) {
            return .huckleberry
        }
        if (headerSet.contains("start time") || headerSet.contains("date/time"))
            && (headerSet.contains("type") || headerSet.contains("activity") || headerSet.contains("feed type") || headerSet.contains("diaper type")) {
            return .naraBaby
        }
        if headerSet.contains("type") && headerSet.contains("start") && headerSet.contains("end") {
            return .huckleberry
        }
        throw ExternalCSVImportError.unrecognizedFormat
    }

    private static func mapHuckleberryRow(
        _ cols: [String: String],
        babyId: UUID,
        timeZone: TimeZone
    ) -> RowMappingOutcome {
        let typeRaw = (cols["type"] ?? "").lowercased()
        let startStr = cols["start"] ?? ""
        let endStr = cols["end"] ?? ""
        let startCondition = cols["start condition"] ?? ""
        let startLocation = cols["start location"] ?? ""
        let endCondition = cols["end condition"] ?? ""
        let durationStr = cols["duration"] ?? ""
        let note = sanitizeNote(cols["notes"] ?? cols["note"])

        guard let occurred = parseTimestamp(startStr, timeZone: timeZone) else {
            return .invalid
        }

        let canonicalKey = "huckleberry|\(typeRaw)|\(startStr)|\(endStr)|\(startCondition)|\(startLocation)|\(endCondition)|\(durationStr)"
        let legacyId = makeLegacyId(source: .huckleberry, canonicalKey: canonicalKey)

        if typeRaw.contains("sleep") {
            let ended: Date?
            if let parsedEnd = parseTimestamp(endStr, timeZone: timeZone) {
                ended = parsedEnd
            } else if let durSec = parseDurationSeconds(durationStr), durSec > 0 {
                ended = occurred.addingTimeInterval(TimeInterval(durSec))
            } else {
                ended = nil
            }
            guard let ended, ended > occurred else { return .invalid }
            return .mapped(makeEvent(
                babyId: babyId,
                occurredAt: occurred,
                timeZone: timeZone,
                payload: .sleep(SleepDetails(endedAtUtc: ended, tags: [], note: note)),
                legacySourceId: legacyId
            ))
        }

        if typeRaw.contains("feed") || typeRaw.contains("breast") || typeRaw.contains("nursing") || typeRaw.contains("bottle") {
            let condLower = startCondition.lowercased()
            let isBottle = typeRaw.contains("bottle") || condLower.contains("formula") || condLower.contains("ml") || condLower.contains("oz") || endCondition.lowercased().contains("ml") || endCondition.lowercased().contains("oz")

            if isBottle {
                let ml = parseVolumeMl(endCondition) ?? parseVolumeMl(startCondition) ?? parseVolumeMl(durationStr)
                let content: BottleContent?
                if condLower.contains("formula") {
                    content = .formula
                } else if condLower.contains("breast") {
                    content = .breastMilk
                } else {
                    content = nil
                }
                return .mapped(makeEvent(
                    babyId: babyId,
                    occurredAt: occurred,
                    timeZone: timeZone,
                    payload: .feed(FeedDetails(
                        method: .bottle,
                        bottleContent: content,
                        volumeMl: ml,
                        note: note
                    )),
                    legacySourceId: legacyId
                ))
            } else {
                let side = parseBreastSide(startLocation.isEmpty ? startCondition : startLocation)
                let ended = parseTimestamp(endStr, timeZone: timeZone)
                return .mapped(makeEvent(
                    babyId: babyId,
                    occurredAt: occurred,
                    timeZone: timeZone,
                    payload: .feed(FeedDetails(
                        method: .breast,
                        breastSide: side,
                        endedAtUtc: ended,
                        note: note
                    )),
                    legacySourceId: legacyId
                ))
            }
        }

        if typeRaw.contains("diaper") {
            let combined = "\(startCondition) \(endCondition)".lowercased()
            let diaperType = parseDiaperType(combined)
            return .mapped(makeEvent(
                babyId: babyId,
                occurredAt: occurred,
                timeZone: timeZone,
                payload: .diaper(DiaperDetails(diaperType: diaperType, note: note)),
                legacySourceId: legacyId
            ))
        }

        return .unsupported
    }

    private static func mapNaraRow(
        _ cols: [String: String],
        babyId: UUID,
        timeZone: TimeZone
    ) -> RowMappingOutcome {
        let typeRaw = (cols["type"] ?? cols["activity"] ?? "").lowercased()
        let startStr = cols["start time"] ?? cols["date/time"] ?? ""
        let endStr = cols["end time"] ?? ""
        let feedType = cols["feed type"] ?? ""
        let diaperTypeRaw = cols["diaper type"] ?? ""
        let sideRaw = cols["side"] ?? ""
        let leftDurStr = cols["left duration"] ?? ""
        let rightDurStr = cols["right duration"] ?? ""
        let amountStr = cols["amount"] ?? cols["volume"] ?? ""
        let unitStr = cols["unit"] ?? ""
        let note = sanitizeNote(cols["notes"] ?? cols["note"])

        guard let occurred = parseTimestamp(startStr, timeZone: timeZone) else {
            return .invalid
        }

        let canonicalKey = "nara|\(typeRaw)|\(startStr)|\(endStr)|\(feedType)|\(diaperTypeRaw)|\(sideRaw)|\(amountStr)|\(unitStr)"
        let legacyId = makeLegacyId(source: .naraBaby, canonicalKey: canonicalKey)

        if typeRaw.contains("sleep") {
            guard let ended = parseTimestamp(endStr, timeZone: timeZone), ended > occurred else {
                return .invalid
            }
            return .mapped(makeEvent(
                babyId: babyId,
                occurredAt: occurred,
                timeZone: timeZone,
                payload: .sleep(SleepDetails(endedAtUtc: ended, tags: [], note: note)),
                legacySourceId: legacyId
            ))
        }

        if typeRaw.contains("feed") || !feedType.isEmpty {
            let feedLower = "\(typeRaw) \(feedType)".lowercased()
            if feedLower.contains("bottle") || !amountStr.isEmpty {
                let ml = parseVolumeMl(amountStr, unitHint: unitStr)
                let content: BottleContent?
                if feedLower.contains("formula") {
                    content = .formula
                } else if feedLower.contains("breast") || feedLower.contains("milk") {
                    content = .breastMilk
                } else {
                    content = nil
                }
                return .mapped(makeEvent(
                    babyId: babyId,
                    occurredAt: occurred,
                    timeZone: timeZone,
                    payload: .feed(FeedDetails(
                        method: .bottle,
                        bottleContent: content,
                        volumeMl: ml,
                        note: note
                    )),
                    legacySourceId: legacyId
                ))
            } else {
                let leftSec = parseDurationSeconds(leftDurStr)
                let rightSec = parseDurationSeconds(rightDurStr)
                var side = parseBreastSide(sideRaw)
                if side == nil {
                    if (leftSec ?? 0) > 0 && (rightSec ?? 0) > 0 { side = .both }
                    else if (leftSec ?? 0) > 0 { side = .left }
                    else if (rightSec ?? 0) > 0 { side = .right }
                }
                let ended = parseTimestamp(endStr, timeZone: timeZone)
                return .mapped(makeEvent(
                    babyId: babyId,
                    occurredAt: occurred,
                    timeZone: timeZone,
                    payload: .feed(FeedDetails(
                        method: .breast,
                        breastSide: side,
                        leftDurationSeconds: leftSec,
                        rightDurationSeconds: rightSec,
                        endedAtUtc: ended,
                        note: note
                    )),
                    legacySourceId: legacyId
                ))
            }
        }

        if typeRaw.contains("diaper") || !diaperTypeRaw.isEmpty {
            let diaperType = parseDiaperType(diaperTypeRaw.lowercased())
            return .mapped(makeEvent(
                babyId: babyId,
                occurredAt: occurred,
                timeZone: timeZone,
                payload: .diaper(DiaperDetails(diaperType: diaperType, note: note)),
                legacySourceId: legacyId
            ))
        }

        return .unsupported
    }

    // MARK: - Field Parsers

    private static func parseTimestamp(_ raw: String, timeZone: TimeZone) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: trimmed) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: trimmed) { return d }

        let formats = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm",
            "MM/dd/yyyy HH:mm:ss",
            "MM/dd/yyyy HH:mm",
            "M/d/yyyy h:mm a",
            "MM/dd/yyyy h:mm a"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        for format in formats {
            formatter.dateFormat = format
            if let d = formatter.date(from: trimmed) {
                return d
            }
        }
        return nil
    }

    private static func parseDurationSeconds(_ raw: String) -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let parts = trimmed.split(separator: ":").compactMap { Int($0) }
        if parts.count == 2 {
            return parts[0] * 60 + parts[1]
        } else if parts.count == 3 {
            return parts[0] * 3600 + parts[1] * 60 + parts[2]
        }
        let lower = trimmed.lowercased()
        if let num = extractLeadingNumber(lower) {
            if lower.contains("min") || lower.contains("m") {
                return Int((num * 60).rounded())
            }
            return Int(num.rounded())
        }
        return nil
    }

    private static func parseVolumeMl(_ raw: String, unitHint: String = "") -> Int? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty, let val = extractLeadingNumber(trimmed) else { return nil }
        let hint = unitHint.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.contains("oz") || hint.contains("oz") {
            return VolumeUnit.ozToMl(val)
        }
        return Int(val.rounded())
    }

    private static func extractLeadingNumber(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ",", with: ".")
        var buffer = ""
        for ch in cleaned {
            if ch.isNumber || (ch == "." && !buffer.contains(".")) {
                buffer.append(ch)
            } else if !buffer.isEmpty {
                break
            }
        }
        return Double(buffer)
    }

    private static func parseBreastSide(_ raw: String) -> BreastSide? {
        let lower = raw.lowercased()
        let hasLeft = lower.contains("left") || lower == "l"
        let hasRight = lower.contains("right") || lower == "r"
        if lower.contains("both") || (hasLeft && hasRight) { return .both }
        if hasLeft { return .left }
        if hasRight { return .right }
        return nil
    }

    private static func parseDiaperType(_ lower: String) -> DiaperType? {
        let isWet = lower.contains("wet") || lower.contains("pee")
        let isDirty = lower.contains("dirty") || lower.contains("poo") || lower.contains("bm") || lower.contains("stool")
        if lower.contains("both") || (isWet && isDirty) { return .both }
        if isWet { return .wet }
        if isDirty { return .dirty }
        return nil
    }

    private static func sanitizeNote(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(EventValidator.maxNoteLength))
    }

    private static func makeLegacyId(source: ExternalCSVSource, canonicalKey: String) -> String {
        let digest = SHA256.hash(data: Data(canonicalKey.utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return "csv:\(source.rawValue):\(hex)"
    }

    private static func makeEvent(
        babyId: UUID,
        occurredAt: Date,
        timeZone: TimeZone,
        payload: EventPayload,
        legacySourceId: String
    ) -> BabyEvent {
        let digest = SHA256.hash(data: Data(legacySourceId.utf8))
        var bytes = Array(digest.prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x40
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        let deterministicId = UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))

        return BabyEvent(
            id: deterministicId,
            babyId: babyId,
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurredAt),
            payload: payload,
            createdAtUtc: occurredAt,
            updatedAtUtc: occurredAt,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: nil,
            legacySourceId: legacySourceId
        )
    }
}
