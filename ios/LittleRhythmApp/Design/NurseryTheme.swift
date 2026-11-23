import LittleRhythmCore
import SwiftUI

/// Quiet Bedside Notebook visual palette for Day (`Jutarnji lan`) and
/// Night (`Noćni mir`), meeting >= 4.5:1 text and >= 3:1 UI contrast.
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
        secondaryText: Color(hex: 0x4D615D),
        accent: Color(hex: 0x216052),
        feedAccent: Color(hex: 0x216052),
        diaperAccent: Color(hex: 0x216052),
        sleepAccent: Color(hex: 0x216052),
        warningAccent: Color(hex: 0x9E3B2B),
        onAccentText: Color(hex: 0xFFFFFF),
        chartDaySleep: Color(hex: 0x216052),
        chartNightSleep: Color(hex: 0x3B505C),
        chartFeedMarker: Color(hex: 0xA85832),
        chartNightBand: Color(hex: 0x3B505C, alpha: 0.10),
        chartDiaperWet: Color(hex: 0x216052),
        chartDiaperDirty: Color(hex: 0xA85832)
    )

    public static let night = NurseryPalette(
        resolvedTheme: .night,
        background: Color(hex: 0x121817),
        surface: Color(hex: 0x171F1D),
        elevatedSurface: Color(hex: 0x1E2826),
        border: Color(hex: 0x2B3835),
        primaryText: Color(hex: 0xE6EEE9),
        secondaryText: Color(hex: 0xA1B3AA),
        accent: Color(hex: 0x9FD9C2),
        feedAccent: Color(hex: 0x9FD9C2),
        diaperAccent: Color(hex: 0x9FD9C2),
        sleepAccent: Color(hex: 0x9FD9C2),
        warningAccent: Color(hex: 0xE08A79),
        onAccentText: Color(hex: 0x121817),
        chartDaySleep: Color(hex: 0x9FD9C2),
        chartNightSleep: Color(hex: 0x8BA9BC),
        chartFeedMarker: Color(hex: 0xE29E78),
        chartNightBand: Color(hex: 0x8BA9BC, alpha: 0.12),
        chartDiaperWet: Color(hex: 0x9FD9C2),
        chartDiaperDirty: Color(hex: 0xE29E78)
    )

    public static func palette(for theme: ResolvedTheme) -> NurseryPalette {
        switch theme {
        case .day:
            return .day
        case .night:
            return .night
        }
    }

    public func accent(for kind: EventKind) -> Color {
        switch kind {
        case .feed:
            return feedAccent
        case .diaper:
            return diaperAccent
        case .sleep:
            return sleepAccent
        case .tummyTime:
            return accent
        }
    }
}

/// Strict spacing and hit-target scale (4, 8, 12, 16, 20, 24, 32 pt).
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
    public static let surfaceCornerRadius: CGFloat = 16
    public static let controlCornerRadius: CGFloat = 14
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
