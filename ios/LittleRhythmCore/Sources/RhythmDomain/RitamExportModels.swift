import Foundation

/// Visual or plain-text export formats inside `FamilyPostcardSheet` (`ADR-027`).
public enum RitamExportFormat: String, Codable, CaseIterable, Equatable, Sendable {
    case sticker
    case postcard
    case text
}

/// Configuration for building a privacy-safe visual export payload.
public struct RitamExportOptions: Equatable, Sendable {
    public var format: RitamExportFormat
    public var theme: ResolvedTheme
    public var includeCounts: Bool
    public var includeNickname: Bool

    public init(
        format: RitamExportFormat,
        theme: ResolvedTheme,
        includeCounts: Bool,
        includeNickname: Bool
    ) {
        self.format = format
        self.theme = theme
        self.includeCounts = includeCounts
        self.includeNickname = includeNickname
    }

    public static func defaultOptions(
        for format: RitamExportFormat,
        theme: ResolvedTheme
    ) -> RitamExportOptions {
        switch format {
        case .sticker:
            return RitamExportOptions(
                format: .sticker,
                theme: theme,
                includeCounts: false,
                includeNickname: false
            )
        case .postcard:
            return RitamExportOptions(
                format: .postcard,
                theme: theme,
                includeCounts: true,
                includeNickname: false
            )
        case .text:
            return RitamExportOptions(
                format: .text,
                theme: theme,
                includeCounts: true,
                includeNickname: false
            )
        }
    }
}

/// Pure, privacy-sanitized payload consumed by `RitamStickerExportView` and `RitamPostcardExportView`.
/// Strictly excludes `Dnevna nega`, free-text notes, raw `birthDateIso`, city/timezone text,
/// and (on `.sticker`) baby nickname.
public struct RitamExportPayload: Equatable, Sendable {
    public let dateKey: String
    public let format: RitamExportFormat
    public let theme: ResolvedTheme
    public let sleepArcs: [RhythmSleepArc]
    public let feedPoints: [RhythmFeedPoint]
    public let solarWindow: SolarDaylightWindow?
    public let headlineLine: String?
    public let countsLine: String?
    public let displayHeader: String?
    public let watermarkText: String
    public let hasAnyRecords: Bool

    public init(
        dateKey: String,
        format: RitamExportFormat,
        theme: ResolvedTheme,
        sleepArcs: [RhythmSleepArc],
        feedPoints: [RhythmFeedPoint],
        solarWindow: SolarDaylightWindow?,
        headlineLine: String?,
        countsLine: String?,
        displayHeader: String?,
        watermarkText: String,
        hasAnyRecords: Bool
    ) {
        self.dateKey = dateKey
        self.format = format
        self.theme = theme
        self.sleepArcs = sleepArcs
        self.feedPoints = feedPoints
        self.solarWindow = solarWindow
        self.headlineLine = headlineLine
        self.countsLine = countsLine
        self.displayHeader = displayHeader
        self.watermarkText = watermarkText
        self.hasAnyRecords = hasAnyRecords
    }
}
