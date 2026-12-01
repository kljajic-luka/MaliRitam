import Foundation

/// Normalized log line value type converted from `OSLogEntryLog` or synthetic tests.
public struct DiagnosticLogEntry: Equatable, Sendable {
    public let timestamp: Date
    public let level: String
    public let category: String
    public let message: String

    public init(timestamp: Date, level: String, category: String, message: String) {
        self.timestamp = timestamp
        self.level = level
        self.category = category
        self.message = message
    }
}

/// Filters and caps recent redacted OSLog entries to the last 24h and max 500 lines.
public enum DiagnosticsLogExcerptFormatter {
    public static func format(
        entries: [DiagnosticLogEntry],
        windowEnd: Date,
        windowSeconds: TimeInterval = DiagnosticsArchiveLimits.logWindowSeconds,
        maxLines: Int = DiagnosticsArchiveLimits.maxLogLines
    ) -> [String] {
        guard maxLines > 0 else { return [] }
        let cutoff = windowEnd.addingTimeInterval(-max(0, windowSeconds))
        let upperBound = windowEnd.addingTimeInterval(60)
        let filtered =
            entries
            .filter { $0.timestamp >= cutoff && $0.timestamp <= upperBound }
            .sorted { $0.timestamp < $1.timestamp }
            .suffix(maxLines)

        let iso = ISO8601DateFormatter()
        iso.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        iso.formatOptions = [.withInternetDateTime]

        return filtered.map { entry in
            let level = sanitizeField(entry.level, fallback: "info", maxLength: 16)
            let category = sanitizeField(entry.category, fallback: "app", maxLength: 32)
            let message = sanitizeField(entry.message, fallback: "-", maxLength: 300)
            return "\(iso.string(from: entry.timestamp)) [\(level)] [\(category)] \(message)"
        }
    }

    private static func sanitizeField(_ raw: String, fallback: String, maxLength: Int) -> String {
        let flattened =
            raw
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard !flattened.isEmpty else { return fallback }
        return String(flattened.prefix(maxLength))
    }
}
