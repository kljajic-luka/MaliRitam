import Foundation

/// Pure Build #1 surface and updated-token hex specification (`ADR-034`, Spec §1 & §3).
public struct RitamSurfaceTokens: Sendable, Equatable {
    public let background, surface, elevatedSurface, floatingFallbackSurface: UInt32
    public let primaryText, secondaryText: UInt32
    public let tintFeedInk, tintDiaperInk, tintSleepInk, tintDelight, tintDelightInk: UInt32
    public let padFeedFill, padFeedEdge, padFeedHighContrastEdge: UInt32
    public let padDiaperFill, padDiaperEdge, padDiaperHighContrastEdge: UInt32
    public let padSleepFill, padSleepEdge, padSleepHighContrastEdge: UInt32
    public let hairlineHex, cardRimHex: UInt32
    public let hairlineOpacity, cardRimOpacity, sheetRimOpacity: Double

    public static let day = RitamSurfaceTokens(
        background: 0xFFF7EE, surface: 0xFFFFFF, elevatedSurface: 0xF7EDE1, floatingFallbackSurface: 0xFFFBF6,
        primaryText: 0x2D2433, secondaryText: 0x5E5168, tintFeedInk: 0x7A3518, tintDiaperInk: 0x1F5B45,
        tintSleepInk: 0x4B3F78, tintDelight: 0xF7EED4, tintDelightInk: 0x6B4E00,
        padFeedFill: 0xF8DACA, padFeedEdge: 0xECC0A8, padFeedHighContrastEdge: 0x7A3518,
        padDiaperFill: 0xCDE6D7, padDiaperEdge: 0xA8D2B9, padDiaperHighContrastEdge: 0x1F5B45,
        padSleepFill: 0xDFD8F0, padSleepEdge: 0xC3B8E2, padSleepHighContrastEdge: 0x4B3F78,
        hairlineHex: 0x2D2433, cardRimHex: 0x2D2433,
        hairlineOpacity: 0.10, cardRimOpacity: 0.14, sheetRimOpacity: 0.10
    )

    public static let night = RitamSurfaceTokens(
        background: 0x101413, surface: 0x1A1F1E, elevatedSurface: 0x232927, floatingFallbackSurface: 0x232927,
        primaryText: 0xD2CEC4, secondaryText: 0xA8A59E, tintFeedInk: 0xE5C3A6, tintDiaperInk: 0xA9C9B4,
        tintSleepInk: 0xBDB3DA, tintDelight: 0x23211B, tintDelightInk: 0xE8D9A8,
        padFeedFill: 0x2A2420, padFeedEdge: 0xE5C3A6, padFeedHighContrastEdge: 0xE5C3A6,
        padDiaperFill: 0x1B2420, padDiaperEdge: 0xA9C9B4, padDiaperHighContrastEdge: 0xA9C9B4,
        padSleepFill: 0x26223A, padSleepEdge: 0xCFC6EA, padSleepHighContrastEdge: 0xCFC6EA,
        hairlineHex: 0xE4E6E1, cardRimHex: 0xE4E6E1,
        hairlineOpacity: 0.07, cardRimOpacity: 0.07, sheetRimOpacity: 0.10
    )

    public static func tokens(for theme: ResolvedTheme) -> RitamSurfaceTokens { theme == .day ? .day : .night }

    public func categoryEdgeHex(for category: EventKind) -> UInt32 {
        switch category {
        case .feed: return tintFeedInk
        case .diaper: return tintDiaperInk
        case .sleep: return tintSleepInk
        case .tummyTime: return tintDelightInk
        }
    }

    public func padEdgeHex(for category: EventKind, increasedContrast: Bool = false) -> UInt32 {
        switch category {
        case .feed: return increasedContrast ? padFeedHighContrastEdge : padFeedEdge
        case .diaper: return increasedContrast ? padDiaperHighContrastEdge : padDiaperEdge
        case .sleep: return increasedContrast ? padSleepHighContrastEdge : padSleepEdge
        case .tummyTime: return tintDelightInk
        }
    }
}

public enum RitamSurfaceLevel: Sendable, Equatable { case card, sheet }

public struct RitamShadowLayer: Sendable, Equatable {
    public let hex: UInt32
    public let opacity, radius, offsetY: Double
    public init(hex: UInt32, opacity: Double, radius: Double, offsetY: Double) {
        (self.hex, self.opacity, self.radius, self.offsetY) = (hex, opacity, radius, offsetY)
    }
}

public struct RitamCardStyleSpec: Sendable, Equatable {
    public let fillHex, edgeHex: UInt32
    public let edgeOpacity, edgeLineWidth: Double
    public let contactShadow, ambientShadow: RitamShadowLayer?
}

public struct RitamFloatingStyleSpec: Sendable, Equatable {
    public let usesLiquidGlass: Bool
    public let fallbackFillHex, edgeHex: UInt32
    public let edgeOpacity, edgeLineWidth: Double
    public let contactShadow, ambientShadow: RitamShadowLayer?
}

public struct RitamPaperGrainSpec: Sendable, Equatable {
    public let isEnabled: Bool
    public let intensity: Double
    public init(isEnabled: Bool, intensity: Double) { (self.isEnabled, self.intensity) = (isEnabled, intensity) }
}

/// Pure resolver for Build #1 card/sheet depth, floating glass/fallback, and Day paper grain.
public enum RitamSurfaceStyleResolver {
    public static let dayPaperGrainIntensity: Double = 0.025
    public static let dayIncreasedContrastEdgeOpacity: Double = 0.70
    public static let nightIncreasedContrastEdgeOpacity: Double = 0.50

    public static func cardStyle(
        theme: ResolvedTheme, category: EventKind? = nil, level: RitamSurfaceLevel = .card,
        increasedContrast: Bool = false
    ) -> RitamCardStyleSpec {
        let tokens = RitamSurfaceTokens.tokens(for: theme)
        guard theme == .day else {
            let fillHex = level == .sheet ? tokens.elevatedSurface : tokens.surface
            let base = level == .sheet ? tokens.sheetRimOpacity : tokens.cardRimOpacity
            let opacity = increasedContrast ? nightIncreasedContrastEdgeOpacity : base
            return RitamCardStyleSpec(
                fillHex: fillHex, edgeHex: tokens.cardRimHex, edgeOpacity: opacity,
                edgeLineWidth: increasedContrast ? 1.0 : 0.5, contactShadow: nil, ambientShadow: nil
            )
        }
        let edgeHex = category.map { tokens.categoryEdgeHex(for: $0) } ?? tokens.primaryText
        let base = category == nil ? tokens.cardRimOpacity : 0.16
        let opacity = increasedContrast ? dayIncreasedContrastEdgeOpacity : base
        return RitamCardStyleSpec(
            fillHex: tokens.surface, edgeHex: edgeHex, edgeOpacity: opacity,
            edgeLineWidth: increasedContrast ? 1.0 : 0.5,
            contactShadow: .init(hex: tokens.primaryText, opacity: 0.05, radius: 2, offsetY: 1),
            ambientShadow: .init(hex: tokens.primaryText, opacity: 0.06, radius: 24, offsetY: 10)
        )
    }

    public static func floatingStyle(
        theme: ResolvedTheme, isIOS26Available: Bool, reduceTransparency: Bool, increasedContrast: Bool = false
    ) -> RitamFloatingStyleSpec {
        let tokens = RitamSurfaceTokens.tokens(for: theme)
        let isDay = theme == .day
        let hiOpacity = isDay ? dayIncreasedContrastEdgeOpacity : nightIncreasedContrastEdgeOpacity
        let opacity = increasedContrast ? hiOpacity : (isDay ? tokens.hairlineOpacity : tokens.sheetRimOpacity)
        return RitamFloatingStyleSpec(
            usesLiquidGlass: isIOS26Available && !reduceTransparency, fallbackFillHex: tokens.floatingFallbackSurface,
            edgeHex: isDay ? tokens.hairlineHex : tokens.cardRimHex, edgeOpacity: opacity,
            edgeLineWidth: increasedContrast ? 1.0 : 0.5,
            contactShadow: isDay ? .init(hex: tokens.primaryText, opacity: 0.08, radius: 4, offsetY: 2) : nil,
            ambientShadow: isDay ? .init(hex: tokens.primaryText, opacity: 0.12, radius: 28, offsetY: 12) : nil
        )
    }

    public static func paperGrain(theme: ResolvedTheme, reduceTransparency: Bool) -> RitamPaperGrainSpec {
        let enabled = theme == .day && !reduceTransparency
        return RitamPaperGrainSpec(isEnabled: enabled, intensity: enabled ? dayPaperGrainIntensity : 0.0)
    }
}
