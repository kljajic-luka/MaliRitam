import Foundation

/// Compact zero-PII technical summary extracted from a persisted `MXDiagnosticPayload` JSON blob.
public struct MetricKitDiagnosticSummary: Equatable, Sendable {
    public let recordedAtUtc: Date?
    public let crashCount: Int
    public let hangCount: Int
    public let cpuCount: Int
    public let diskWriteCount: Int
    public let appLaunchCount: Int
    public let signatures: [String]

    public init(
        recordedAtUtc: Date?,
        crashCount: Int,
        hangCount: Int,
        cpuCount: Int,
        diskWriteCount: Int,
        appLaunchCount: Int,
        signatures: [String]
    ) {
        self.recordedAtUtc = recordedAtUtc
        self.crashCount = crashCount
        self.hangCount = hangCount
        self.cpuCount = cpuCount
        self.diskWriteCount = diskWriteCount
        self.appLaunchCount = appLaunchCount
        self.signatures = signatures
    }

    public var totalDiagnosticCount: Int {
        crashCount + hangCount + cpuCount + diskWriteCount + appLaunchCount
    }
}

/// Parses Apple `MXDiagnosticPayload.jsonRepresentation()` dictionaries into redacted summaries
/// and actionable crash/hang signatures with zero personal data.
public enum MetricKitDiagnosticParser {
    private static let maxSignaturesPerPayload = 6

    public static func summarize(
        data: Data,
        fallbackDate: Date? = nil
    ) -> MetricKitDiagnosticSummary? {
        guard let object = try? JSONSerialization.jsonObject(with: data),
            let root = object as? [String: Any]
        else {
            return nil
        }

        let crashes = root["crashDiagnostics"] as? [[String: Any]] ?? []
        let hangs = root["hangDiagnostics"] as? [[String: Any]] ?? []
        let cpus = root["cpuExceptionDiagnostics"] as? [[String: Any]] ?? []
        let disks = root["diskWriteExceptionDiagnostics"] as? [[String: Any]] ?? []
        let launches = root["appLaunchDiagnostics"] as? [[String: Any]] ?? []

        let recordedAt = parseTimestamp(root["timeStampEnd"] as? String) ?? fallbackDate
        var signatures: [String] = []

        for item in crashes where signatures.count < maxSignaturesPerPayload {
            signatures.append(formatSignature(kind: "crash", item: item))
        }
        for item in hangs where signatures.count < maxSignaturesPerPayload {
            signatures.append(formatSignature(kind: "hang", item: item))
        }
        for item in cpus where signatures.count < maxSignaturesPerPayload {
            signatures.append(formatSignature(kind: "cpu", item: item))
        }
        for item in disks where signatures.count < maxSignaturesPerPayload {
            signatures.append(formatSignature(kind: "disk", item: item))
        }
        for item in launches where signatures.count < maxSignaturesPerPayload {
            signatures.append(formatSignature(kind: "launch", item: item))
        }

        return MetricKitDiagnosticSummary(
            recordedAtUtc: recordedAt,
            crashCount: crashes.count,
            hangCount: hangs.count,
            cpuCount: cpus.count,
            diskWriteCount: disks.count,
            appLaunchCount: launches.count,
            signatures: signatures
        )
    }

    public static func formatSummariesSection(
        _ summaries: [MetricKitDiagnosticSummary]
    ) -> [String] {
        guard !summaries.isEmpty else {
            return ["metrickit_reports: 0 (none recorded yet)"]
        }
        let totals = summaries.reduce(into: (crash: 0, hang: 0, cpu: 0, disk: 0, launch: 0)) { acc, item in
            acc.crash += item.crashCount
            acc.hang += item.hangCount
            acc.cpu += item.cpuCount
            acc.disk += item.diskWriteCount
            acc.launch += item.appLaunchCount
        }
        var lines: [String] = [
            "metrickit_reports: \(summaries.count) files "
                + "(crash=\(totals.crash) hang=\(totals.hang) cpu=\(totals.cpu) "
                + "disk=\(totals.disk) launch=\(totals.launch))"
        ]
        var emitted = 0
        for summary in summaries {
            let stamp = summary.recordedAtUtc.map(formatUTC) ?? "unknown"
            for signature in summary.signatures {
                guard emitted < 10 else { break }
                lines.append("metrickit_sig[\(stamp)]: \(signature)")
                emitted += 1
            }
            if emitted >= 10 { break }
        }
        return lines
    }

    private static let scalarSignatureFields: [(key: String, label: String)] = [
        ("osVersion", "os"),
        ("exceptionType", "exc"),
        ("signal", "sig"),
        ("exceptionCode", "code"),
        ("hangDuration", "hang"),
        ("launchDuration", "launch"),
        ("totalCPUTime", "cpu"),
        ("writesCaused", "writes"),
    ]

    private static func formatSignature(kind: String, item: [String: Any]) -> String {
        let meta = item["diagnosticMetaData"] as? [String: Any] ?? [:]
        var parts: [String] = [kind]

        if let appVer = scalarString(meta["appVersion"]) {
            let build = scalarString(meta["appBuildVersion"])
            parts.append(build.map { "ver=\(appVer)(\($0))" } ?? "ver=\(appVer)")
        }
        for field in scalarSignatureFields {
            if let value = scalarString(meta[field.key]) {
                let limit = field.key == "osVersion" ? 32 : 24
                parts.append("\(field.label)=\(sanitizeToken(value, maxLength: limit))")
            }
        }
        if let reason = scalarString(meta["terminationReason"]) {
            parts.append("reason=\"\(sanitizeReason(reason))\"")
        }
        if let frame = extractTopFrame(from: item["callStackTree"] as? [String: Any]) {
            parts.append("frame=\(frame)")
        }
        return parts.joined(separator: " ")
    }

    private static func extractTopFrame(from tree: [String: Any]?) -> String? {
        guard let stacks = tree?["callStacks"] as? [[String: Any]], !stacks.isEmpty else {
            return nil
        }
        let targetStack =
            stacks.first { ($0["threadAttributed"] as? Bool) == true }
            ?? stacks[0]
        guard let roots = targetStack["callStackRootFrames"] as? [[String: Any]], !roots.isEmpty else {
            return nil
        }

        var flattened: [[String: Any]] = []
        collectFrames(from: roots, into: &flattened, limit: 64)
        let preferred =
            flattened.first { frame in
                let binary = (frame["binaryName"] as? String) ?? ""
                return binary.contains("LittleRhythm") || binary.contains("Rhythm")
            } ?? flattened.first
        guard let preferred else { return nil }

        let binary = sanitizeToken((preferred["binaryName"] as? String) ?? "unknown", maxLength: 40)
        if let symbol = scalarString(preferred["symbolName"]) {
            return "\(binary):\(sanitizeToken(symbol, maxLength: 60))"
        }
        if let offset = scalarString(preferred["offsetIntoBinaryTextSegment"]) {
            return "\(binary)+\(sanitizeToken(offset, maxLength: 20))"
        }
        return binary
    }

    private static func collectFrames(
        from nodes: [[String: Any]],
        into output: inout [[String: Any]],
        limit: Int
    ) {
        for node in nodes {
            guard output.count < limit else { return }
            output.append(node)
            if let subFrames = node["subFrames"] as? [[String: Any]], !subFrames.isEmpty {
                collectFrames(from: subFrames, into: &output, limit: limit)
            }
        }
    }

    private static func scalarString(_ raw: Any?) -> String? {
        switch raw {
        case let str as String:
            let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case let num as NSNumber:
            return num.stringValue
        default:
            return nil
        }
    }

    private static func sanitizeToken(_ raw: String, maxLength: Int) -> String {
        let singleLine =
            raw
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(singleLine.prefix(maxLength))
    }

    private static func sanitizeReason(_ raw: String) -> String {
        let collapsed = sanitizeToken(raw, maxLength: 140)
        // Redact any file-system path segments just in case a termination string echoes a sandbox path.
        let cleaned = collapsed.replacingOccurrences(
            of: "/(?:Users|var|private)/[^\\s,;]+",
            with: "<path>",
            options: .regularExpression
        )
        return cleaned.replacingOccurrences(of: "\"", with: "'")
    }

    private static func parseTimestamp(_ raw: String?) -> Date? {
        guard let raw else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let parsedDate = iso.date(from: raw) { return parsedDate }
        iso.formatOptions = [.withInternetDateTime]
        if let parsedDate = iso.date(from: raw) { return parsedDate }
        let mxFormatter = DateFormatter()
        mxFormatter.locale = Locale(identifier: "en_US_POSIX")
        mxFormatter.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        mxFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        return mxFormatter.date(from: raw)
    }

    private static func formatUTC(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}
