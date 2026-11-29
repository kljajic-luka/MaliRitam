import Foundation
import LittleRhythmCore
import Testing

struct DesignTokensTests {
    @Test func spec1UpdatedTokensMatchBuild1ValuesAndMeetWCAGAA() {
        let day = RitamSurfaceTokens.day
        let night = RitamSurfaceTokens.night
        #expect(day.background == 0xFFF7EE && day.surface == 0xFFFFFF && day.floatingFallbackSurface == 0xFFFBF6)
        #expect(day.tintFeedInk == 0x7A3518 && day.tintDelight == 0xF7EED4)
        #expect(night.background == 0x101413 && night.surface == 0x1A1F1E && night.elevatedSurface == 0x232927)
        #expect(night.primaryText == 0xD2CEC4 && night.secondaryText == 0xA8A59E && night.tintDiaperInk == 0xA9C9B4)
        #expect(night.tintDelight == 0x23211B && night.tintDelightInk == 0xE8D9A8)
        #expect(night.cardRimHex == 0xE4E6E1 && night.cardRimOpacity == 0.07 && night.sheetRimOpacity == 0.10)
        for tokens in [day, night] {
            let fgs = [
                tokens.primaryText, tokens.secondaryText, tokens.tintFeedInk,
                tokens.tintDiaperInk, tokens.tintSleepInk,
            ]
            let bgs = [tokens.background, tokens.surface, tokens.elevatedSurface, tokens.floatingFallbackSurface]
            for foreground in fgs {
                for background in bgs { #expect(contrastRatio(foreground, background) >= 4.5) }
            }
            #expect(contrastRatio(tokens.tintDelightInk, tokens.tintDelight) >= 4.5)
        }
    }

    @Test func cardAndSheetSurfaceStylesRespectDayShadowsAndNightTonalSteps() {
        let dayFeed = RitamSurfaceStyleResolver.cardStyle(theme: .day, category: .feed)
        #expect(dayFeed.fillHex == 0xFFFFFF && dayFeed.edgeHex == 0x7A3518 && dayFeed.edgeLineWidth == 0.5)
        #expect(dayFeed.edgeOpacity >= 0.14 && dayFeed.edgeOpacity <= 0.18)
        #expect(dayFeed.contactShadow == RitamShadowLayer(hex: 0x2D2433, opacity: 0.05, radius: 2, offsetY: 1))
        #expect(dayFeed.ambientShadow == RitamShadowLayer(hex: 0x2D2433, opacity: 0.06, radius: 24, offsetY: 10))
        let nightCard = RitamSurfaceStyleResolver.cardStyle(theme: .night, category: .sleep, level: .card)
        #expect(nightCard.fillHex == 0x1A1F1E && nightCard.edgeHex == 0xE4E6E1 && nightCard.edgeOpacity == 0.07)
        #expect(nightCard.edgeLineWidth == 0.5 && nightCard.contactShadow == nil && nightCard.ambientShadow == nil)
        let nightSheet = RitamSurfaceStyleResolver.cardStyle(theme: .night, level: .sheet)
        #expect(nightSheet.fillHex == 0x232927 && nightSheet.edgeOpacity == 0.10 && nightSheet.contactShadow == nil)
    }

    @Test func increasedContrastEdgesMeetWCAG3To1CompositedInSRGB() {
        let categories: [EventKind?] = [nil, .feed, .diaper, .sleep, .tummyTime]
        for theme in [ResolvedTheme.day, .night] {
            let tokens = RitamSurfaceTokens.tokens(for: theme)
            for level in [RitamSurfaceLevel.card, .sheet] {
                for category in categories {
                    let spec = RitamSurfaceStyleResolver.cardStyle(
                        theme: theme, category: category, level: level, increasedContrast: true
                    )
                    #expect(spec.edgeLineWidth == 1.0)
                    let overSurface = compositeSRGB(spec.edgeHex, over: spec.fillHex, alpha: spec.edgeOpacity)
                    let overCanvas = compositeSRGB(spec.edgeHex, over: tokens.background, alpha: spec.edgeOpacity)
                    #expect(contrastRatio(overSurface, spec.fillHex) >= 3.0)
                    #expect(contrastRatio(overCanvas, tokens.background) >= 3.0)
                }
            }
            let floating = RitamSurfaceStyleResolver.floatingStyle(
                theme: theme, isIOS26Available: false, reduceTransparency: true, increasedContrast: true
            )
            let edge = compositeSRGB(floating.edgeHex, over: floating.fallbackFillHex, alpha: floating.edgeOpacity)
            #expect(contrastRatio(edge, floating.fallbackFillHex) >= 3.0)
            let pads: [(EventKind, UInt32)] = [
                (.feed, tokens.padFeedFill), (.diaper, tokens.padDiaperFill), (.sleep, tokens.padSleepFill),
            ]
            for (kind, fill) in pads {
                let hiEdge = tokens.padEdgeHex(for: kind, increasedContrast: true)
                #expect(tokens.padEdgeHex(for: kind) != fill)
                #expect(contrastRatio(hiEdge, fill) >= 3.0 && contrastRatio(hiEdge, tokens.background) >= 3.0)
            }
        }
    }

    @Test func floatingSurfaceAndPaperGrainRespectReduceTransparencyAndNight() {
        typealias Resolver = RitamSurfaceStyleResolver
        let dayGlass = Resolver.floatingStyle(theme: .day, isIOS26Available: true, reduceTransparency: false)
        let dayRed = Resolver.floatingStyle(theme: .day, isIOS26Available: true, reduceTransparency: true)
        let night = Resolver.floatingStyle(theme: .night, isIOS26Available: false, reduceTransparency: false)
        #expect(dayGlass.usesLiquidGlass && dayGlass.fallbackFillHex == 0xFFFBF6 && !dayRed.usesLiquidGlass)
        #expect(dayGlass.contactShadow == .init(hex: 0x2D2433, opacity: 0.08, radius: 4, offsetY: 2))
        #expect(dayGlass.ambientShadow == .init(hex: 0x2D2433, opacity: 0.12, radius: 28, offsetY: 12))
        #expect(!night.usesLiquidGlass && night.fallbackFillHex == 0x232927 && night.contactShadow == nil)
        let off = RitamPaperGrainSpec(isEnabled: false, intensity: 0.0)
        #expect(Resolver.paperGrain(theme: .day, reduceTransparency: false) == .init(isEnabled: true, intensity: 0.025))
        #expect(Resolver.paperGrain(theme: .day, reduceTransparency: true) == off)
        #expect(Resolver.paperGrain(theme: .night, reduceTransparency: false) == off)
    }

    private func compositeSRGB(_ foreground: UInt32, over background: UInt32, alpha: Double) -> UInt32 {
        func blend(_ shift: UInt32) -> UInt32 {
            let fgCh = Double((foreground >> shift) & 0xFF)
            let bgCh = Double((background >> shift) & 0xFF)
            return UInt32((fgCh * alpha + bgCh * (1.0 - alpha)).rounded())
        }
        return (blend(16) << 16) | (blend(8) << 8) | blend(0)
    }

    private func contrastRatio(_ first: UInt32, _ second: UInt32) -> Double {
        func lum(_ hex: UInt32) -> Double {
            func lin(_ byte: UInt32) -> Double {
                let channel = Double(byte) / 255.0
                return channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * lin((hex >> 16) & 0xFF) + 0.7152 * lin((hex >> 8) & 0xFF) + 0.0722 * lin(hex & 0xFF)
        }
        let (lumA, lumB) = (lum(first), lum(second))
        return (max(lumA, lumB) + 0.05) / (min(lumA, lumB) + 0.05)
    }
}
