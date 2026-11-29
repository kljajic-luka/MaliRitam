import LittleRhythmCore
import SwiftUI

/// Softened Pastel Day (warm cream + plum ink) and Night v3 (`Noćni mir`, `#101413` + `#D2CEC4`)
/// palettes (`ADR-031`, `ADR-034`), meeting >= 4.5:1 text and >= 3:1 chart contrast.
public struct NurseryPalette: Sendable {
    public let resolvedTheme: ResolvedTheme
    public let background: Color
    public let surface: Color
    public let elevatedSurface: Color
    public let floatingFallbackSurface: Color
    public let border: Color
    public let primaryText: Color
    public let secondaryText: Color
    public let accent: Color
    public let feedAccent: Color
    public let diaperAccent: Color
    public let sleepAccent: Color
    public let warningAccent: Color
    public let onAccentText: Color
    public let tonalActionFill: Color

    // Soft category tints (~12% solid blends toward `surface`, ADR-024 / ADR-034)
    public let tintFeed: Color
    public let tintFeedInk: Color
    public let tintDiaper: Color
    public let tintDiaperInk: Color
    public let tintSleep: Color
    public let tintSleepInk: Color
    // Butter "delight" highlight pair (age chip, morning bubble, active tab pill, ADR-034)
    public let tintDelight: Color
    public let tintDelightInk: Color

    // Thumb-zone log pad fills, edges, and inks (`ADR-034`, Spec §1)
    public let padFeedFill: Color
    public let padFeedEdge: Color
    public let padFeedInk: Color
    public let padDiaperFill: Color
    public let padDiaperEdge: Color
    public let padDiaperInk: Color
    public let padSleepFill: Color
    public let padSleepEdge: Color
    public let padSleepInk: Color

    // Hairline and Night L1/L2 surface rims (`ADR-034`, Spec §1 & §3)
    public let hairline: Color
    public let cardRim: Color
    public let sheetRim: Color

    // Disciplined data-visualization tones (`Ritam` charts only)
    public let chartDaySleep: Color
    public let chartNightSleep: Color
    public let chartFeedMarker: Color
    public let chartNightBand: Color
    public let chartDiaperWet: Color
    public let chartDiaperDirty: Color

    public var colorScheme: ColorScheme {
        resolvedTheme == .night ? .dark : .light
    }

    public static let day = NurseryPalette(
        resolvedTheme: .day,
        background: Color(hex: 0xFFF7EE),
        surface: Color(hex: 0xFFFFFF),
        elevatedSurface: Color(hex: 0xF7EDE1),
        floatingFallbackSurface: Color(hex: 0xFFFBF6),
        border: Color(hex: 0xE6D8CA),
        primaryText: Color(hex: 0x2D2433),
        secondaryText: Color(hex: 0x5E5168),
        accent: Color(hex: 0x5A3D6B),
        feedAccent: Color(hex: 0x7A3518),
        diaperAccent: Color(hex: 0x1F5B45),
        sleepAccent: Color(hex: 0x4B3F78),
        warningAccent: Color(hex: 0x9E3B2B),
        onAccentText: Color(hex: 0xFFFFFF),
        tonalActionFill: Color(hex: 0xECE8F5),
        tintFeed: Color(hex: 0xFBE6DA),
        tintFeedInk: Color(hex: 0x7A3518),
        tintDiaper: Color(hex: 0xE1EFE7),
        tintDiaperInk: Color(hex: 0x1F5B45),
        tintSleep: Color(hex: 0xECE8F5),
        tintSleepInk: Color(hex: 0x4B3F78),
        tintDelight: Color(hex: 0xF7EED4),
        tintDelightInk: Color(hex: 0x6B4E00),
        padFeedFill: Color(hex: 0xF8DACA),
        padFeedEdge: Color(hex: 0xECC0A8),
        padFeedInk: Color(hex: 0x7A3518),
        padDiaperFill: Color(hex: 0xCDE6D7),
        padDiaperEdge: Color(hex: 0xA8D2B9),
        padDiaperInk: Color(hex: 0x1F5B45),
        padSleepFill: Color(hex: 0xDFD8F0),
        padSleepEdge: Color(hex: 0xC3B8E2),
        padSleepInk: Color(hex: 0x4B3F78),
        hairline: Color(hex: 0x2D2433, alpha: 0.10),
        cardRim: Color(hex: 0x2D2433, alpha: 0.14),
        sheetRim: Color(hex: 0x2D2433, alpha: 0.10),
        chartDaySleep: Color(hex: 0x7A6CAE),
        chartNightSleep: Color(hex: 0x4B3F78),
        chartFeedMarker: Color(hex: 0xB0603A),
        chartNightBand: Color(hex: 0x4B3F78, alpha: 0.10),
        chartDiaperWet: Color(hex: 0x3F7D64),
        chartDiaperDirty: Color(hex: 0xA0643C)
    )

    public static let night = NurseryPalette(
        resolvedTheme: .night,
        background: Color(hex: 0x101413),
        surface: Color(hex: 0x1A1F1E),
        elevatedSurface: Color(hex: 0x232927),
        floatingFallbackSurface: Color(hex: 0x232927),
        border: Color(hex: 0x2C3532),
        primaryText: Color(hex: 0xD2CEC4),
        secondaryText: Color(hex: 0xA8A59E),
        accent: Color(hex: 0xBDB3DA),
        feedAccent: Color(hex: 0xE5C3A6),
        diaperAccent: Color(hex: 0xA9C9B4),
        sleepAccent: Color(hex: 0xBDB3DA),
        warningAccent: Color(hex: 0xE08A79),
        onAccentText: Color(hex: 0x101413),
        tonalActionFill: Color(hex: 0x201E29),
        tintFeed: Color(hex: 0x2A2420),
        tintFeedInk: Color(hex: 0xE5C3A6),
        tintDiaper: Color(hex: 0x1B2420),
        tintDiaperInk: Color(hex: 0xA9C9B4),
        tintSleep: Color(hex: 0x201E29),
        tintSleepInk: Color(hex: 0xBDB3DA),
        tintDelight: Color(hex: 0x23211B),
        tintDelightInk: Color(hex: 0xE8D9A8),
        padFeedFill: Color(hex: 0x2A2420),
        padFeedEdge: Color(hex: 0xE5C3A6),
        padFeedInk: Color(hex: 0xE5C3A6),
        padDiaperFill: Color(hex: 0x1B2420),
        padDiaperEdge: Color(hex: 0xA9C9B4),
        padDiaperInk: Color(hex: 0xA9C9B4),
        padSleepFill: Color(hex: 0x26223A),
        padSleepEdge: Color(hex: 0xCFC6EA),
        padSleepInk: Color(hex: 0xCFC6EA),
        hairline: Color(hex: 0xE4E6E1, alpha: 0.07),
        cardRim: Color(hex: 0xE4E6E1, alpha: 0.07),
        sheetRim: Color(hex: 0xE4E6E1, alpha: 0.10),
        chartDaySleep: Color(hex: 0xBDB3DA),
        chartNightSleep: Color(hex: 0x958BB8),
        chartFeedMarker: Color(hex: 0xE5C3A6),
        chartNightBand: Color(hex: 0x958BB8, alpha: 0.12),
        chartDiaperWet: Color(hex: 0xA9C9B4),
        chartDiaperDirty: Color(hex: 0xD4A584)
    )

    public static func palette(for theme: ResolvedTheme) -> NurseryPalette {
        theme == .day ? .day : .night
    }

    public func accent(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return feedAccent
        case .diaper: return diaperAccent
        case .sleep: return sleepAccent
        case .tummyTime: return accent
        }
    }

    public func tint(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return tintFeed
        case .diaper: return tintDiaper
        case .sleep: return tintSleep
        case .tummyTime: return tintDelight
        }
    }

    public func tintInk(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return tintFeedInk
        case .diaper: return tintDiaperInk
        case .sleep: return tintSleepInk
        case .tummyTime: return tintDelightInk
        }
    }

    public func padFill(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return padFeedFill
        case .diaper: return padDiaperFill
        case .sleep: return padSleepFill
        case .tummyTime: return tintDelight
        }
    }

    public func padEdge(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return padFeedEdge
        case .diaper: return padDiaperEdge
        case .sleep: return padSleepEdge
        case .tummyTime: return tintDelightInk
        }
    }

    public func padInk(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return padFeedInk
        case .diaper: return padDiaperInk
        case .sleep: return padSleepInk
        case .tummyTime: return tintDelightInk
        }
    }
}

/// Strict spacing, hit-target, and concentric corner-radius scale (`ADR-024`, `ADR-034`).
public enum NotebookSpacing {
    public static let xxs: CGFloat = 4
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let screenInset: CGFloat = 20
    public static let lg: CGFloat = 24
    public static let xl: CGFloat = 32

    public static let actionRowMinHeight: CGFloat = 52
    public static let minHitTarget: CGFloat = 44
    public static let heroCornerRadius: CGFloat = 26
    public static let tileCornerRadius: CGFloat = 24
    public static let padCornerRadius: CGFloat = 22
    public static let surfaceCornerRadius: CGFloat = 20
    public static let controlCornerRadius: CGFloat = 12
    public static let dividerHeight: CGFloat = 1
}

extension Color {
    public init(hex: UInt32, alpha: Double = 1.0) {
        let redChannel = Double((hex >> 16) & 0xFF) / 255.0
        let greenChannel = Double((hex >> 8) & 0xFF) / 255.0
        let blueChannel = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: redChannel, green: greenChannel, blue: blueChannel, opacity: alpha)
    }
}
