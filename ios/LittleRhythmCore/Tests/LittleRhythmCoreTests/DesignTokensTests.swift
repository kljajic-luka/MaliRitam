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
                for background in bgs {
                    #expect(contrastRatio(foreground, background) >= 4.5)
                }
            }
            #expect(contrastRatio(tokens.tintDelightInk, tokens.tintDelight) >= 4.5)
        }
    }

    @Test func cardSurfaceUsesPlumShadowsInDayAndZeroShadowsAtNight() {
        let dayFeed = RitamSurfaceStyleResolver.cardStyle(theme: .day, category: .feed)
        #expect(dayFeed.fillHex == 0xFFFFFF && dayFeed.edgeHex == 0x7A3518 && dayFeed.edgeLineWidth == 0.5)
        #expect(dayFeed.edgeOpacity >= 0.14 && dayFeed.edgeOpacity <= 0.18)
        #expect(dayFeed.contactShadow == RitamShadowLayer(hex: 0x2D2433, opacity: 0.05, radius: 2, offsetY: 1))
        #expect(dayFeed.ambientShadow == RitamShadowLayer(hex: 0x2D2433, opacity: 0.06, radius: 24, offsetY: 10))

        let nightCard = RitamSurfaceStyleResolver.cardStyle(theme: .night, category: .sleep, level: .card)
        #expect(nightCard.fillHex == 0x1A1F1E && nightCard.edgeHex == 0xE4E6E1 && nightCard.edgeOpacity == 0.07)
        #expect(nightCard.edgeLineWidth == 0.5 && nightCard.contactShadow == nil && nightCard.ambientShadow == nil)

        let nightSheet = RitamSurfaceStyleResolver.cardStyle(theme: .night, level: .sheet, increasedContrast: true)
        #expect(nightSheet.fillHex == 0x232927 && nightSheet.edgeLineWidth == 1.0 && nightSheet.contactShadow == nil)
    }

    @Test func floatingSurfaceAndPaperGrainRespectReduceTransparencyAndNight() {
        let dayGlass = RitamSurfaceStyleResolver.floatingStyle(
            theme: .day, isIOS26Available: true, reduceTransparency: false
        )
        #expect(dayGlass.usesLiquidGlass && dayGlass.fallbackFillHex == 0xFFFBF6)
        #expect(dayGlass.contactShadow == RitamShadowLayer(hex: 0x2D2433, opacity: 0.08, radius: 4, offsetY: 2))
        #expect(dayGlass.ambientShadow == RitamShadowLayer(hex: 0x2D2433, opacity: 0.12, radius: 28, offsetY: 12))

        let dayReduced = RitamSurfaceStyleResolver.floatingStyle(
            theme: .day, isIOS26Available: true, reduceTransparency: true
        )
        #expect(!dayReduced.usesLiquidGlass)

        let nightFallback = RitamSurfaceStyleResolver.floatingStyle(
            theme: .night, isIOS26Available: false, reduceTransparency: false
        )
        #expect(!nightFallback.usesLiquidGlass && nightFallback.fallbackFillHex == 0x232927)
        #expect(nightFallback.contactShadow == nil && nightFallback.ambientShadow == nil)

        let dayGrain = RitamSurfaceStyleResolver.paperGrain(theme: .day, reduceTransparency: false)
        let reducedGrain = RitamSurfaceStyleResolver.paperGrain(theme: .day, reduceTransparency: true)
        let nightGrain = RitamSurfaceStyleResolver.paperGrain(theme: .night, reduceTransparency: false)
        #expect(dayGrain == RitamPaperGrainSpec(isEnabled: true, intensity: 0.025))
        #expect(reducedGrain == RitamPaperGrainSpec(isEnabled: false, intensity: 0.0))
        #expect(nightGrain == RitamPaperGrainSpec(isEnabled: false, intensity: 0.0))
    }

    private func relativeLuminance(_ hex: UInt32) -> Double {
        func linear(_ byte: UInt32) -> Double {
            let channel = Double(byte) / 255.0
            return channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear((hex >> 16) & 0xFF)
            + 0.7152 * linear((hex >> 8) & 0xFF)
            + 0.0722 * linear(hex & 0xFF)
    }

    private func contrastRatio(_ first: UInt32, _ second: UInt32) -> Double {
        let lumA = relativeLuminance(first)
        let lumB = relativeLuminance(second)
        return (max(lumA, lumB) + 0.05) / (min(lumA, lumB) + 0.05)
    }
}
