import LittleRhythmCore
import SwiftUI

/// Calm Premium (v3, ADR-024) visual palette for Day (`Jutarnji lan`) and
/// Night v3 (`Noćni mir`), meeting >= 4.5:1 text and >= 3:1 UI/tint contrast.
public struct NurseryPalette: Sendable {
    public let resolvedTheme: ResolvedTheme
    public let background: Color
    public let surface: Color
    public let elevatedSurface: Color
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

    // Soft category tints (~12% solid blends toward `surface`, ADR-024)
    public let tintFeed: Color
    public let tintFeedInk: Color
    public let tintDiaper: Color
    public let tintDiaperInk: Color
    public let tintSleep: Color
    public let tintSleepInk: Color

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
        background: Color(hex: 0xF7F4EF),
        surface: Color(hex: 0xFCFBF8),
        elevatedSurface: Color(hex: 0xEFEAE1),
        border: Color(hex: 0xDDD5C7),
        primaryText: Color(hex: 0x212B2A),
        secondaryText: Color(hex: 0x3B4D49),
        accent: Color(hex: 0x216052),
        feedAccent: Color(hex: 0x216052),
        diaperAccent: Color(hex: 0x216052),
        sleepAccent: Color(hex: 0x216052),
        warningAccent: Color(hex: 0x9E3B2B),
        onAccentText: Color(hex: 0xFFFFFF),
        tonalActionFill: Color(hex: 0xE2ECE7),
        tintFeed: Color(hex: 0xF2E7E0),
        tintFeedInk: Color(hex: 0x944926),
        tintDiaper: Color(hex: 0xE2ECE7),
        tintDiaperInk: Color(hex: 0x216052),
        tintSleep: Color(hex: 0xE4E9EE),
        tintSleepInk: Color(hex: 0x3B505C),
        chartDaySleep: Color(hex: 0x4F8F7A),
        chartNightSleep: Color(hex: 0x3B505C),
        chartFeedMarker: Color(hex: 0xA85832),
        chartNightBand: Color(hex: 0x3B505C, alpha: 0.10),
        chartDiaperWet: Color(hex: 0x216052),
        chartDiaperDirty: Color(hex: 0xA85832)
    )

    public static let night = NurseryPalette(
        resolvedTheme: .night,
        background: Color(hex: 0x101413),
        surface: Color(hex: 0x161B1A),
        elevatedSurface: Color(hex: 0x1D2422),
        border: Color(hex: 0x2C3532),
        primaryText: Color(hex: 0xE4E6E1),
        secondaryText: Color(hex: 0xA3AEA7),
        accent: Color(hex: 0x98D1BA),
        feedAccent: Color(hex: 0x98D1BA),
        diaperAccent: Color(hex: 0x98D1BA),
        sleepAccent: Color(hex: 0x98D1BA),
        warningAccent: Color(hex: 0xE08A79),
        onAccentText: Color(hex: 0x101413),
        tonalActionFill: Color(hex: 0x1E352E),
        tintFeed: Color(hex: 0x2E2B25),
        tintFeedInk: Color(hex: 0xE29E78),
        tintDiaper: Color(hex: 0x26312D),
        tintDiaperInk: Color(hex: 0x98D1BA),
        tintSleep: Color(hex: 0x232B30),
        tintSleepInk: Color(hex: 0x8BA9BC),
        chartDaySleep: Color(hex: 0x98D1BA),
        chartNightSleep: Color(hex: 0x8BA9BC),
        chartFeedMarker: Color(hex: 0xE29E78),
        chartNightBand: Color(hex: 0x8BA9BC, alpha: 0.12),
        chartDiaperWet: Color(hex: 0x98D1BA),
        chartDiaperDirty: Color(hex: 0xE29E78)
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
        case .tummyTime: return elevatedSurface
        }
    }

    public func tintInk(for kind: EventKind) -> Color {
        switch kind {
        case .feed: return tintFeedInk
        case .diaper: return tintDiaperInk
        case .sleep: return tintSleepInk
        case .tummyTime: return accent
        }
    }
}

/// Strict spacing, hit-target, and two-radius scale (`20 pt` containers / `12 pt` controls, ADR-024).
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
