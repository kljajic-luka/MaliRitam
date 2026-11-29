import LittleRhythmCore
import SwiftUI

private extension View {
    func ritamPlumShadows(contact: RitamShadowLayer?, ambient: RitamShadowLayer?) -> some View {
        self
            .shadow(
                color: contact.map { Color(hex: $0.hex, alpha: $0.opacity) } ?? .clear,
                radius: contact.map { CGFloat($0.radius) } ?? 0, x: 0,
                y: contact.map { CGFloat($0.offsetY) } ?? 0
            )
            .shadow(
                color: ambient.map { Color(hex: $0.hex, alpha: $0.opacity) } ?? .clear,
                radius: ambient.map { CGFloat($0.radius) } ?? 0, x: 0,
                y: ambient.map { CGFloat($0.offsetY) } ?? 0
            )
    }
}

/// Build #1 card depth surface (`ADR-034`, Spec §3):
/// Day uses two-layer warm plum shadows + 0.5 pt inner edge; Night uses tonal L1/L2 + 0.5 pt rim.
public struct RitamCardSurfaceModifier: ViewModifier {
    let palette: NurseryPalette
    var category: EventKind?
    var level: RitamSurfaceLevel = .card
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var overrideStrokeColor: Color?

    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let spec = RitamSurfaceStyleResolver.cardStyle(
            theme: palette.resolvedTheme, category: category, level: level,
            increasedContrast: colorSchemeContrast == .increased
        )
        let edgeColor = overrideStrokeColor ?? Color(hex: spec.edgeHex, alpha: spec.edgeOpacity)

        content
            .background {
                shape.fill(Color(hex: spec.fillHex))
                    .ritamPlumShadows(contact: spec.contactShadow, ambient: spec.ambientShadow)
            }
            .overlay { shape.strokeBorder(edgeColor, lineWidth: CGFloat(spec.edgeLineWidth)) }
    }
}

/// Build #1 floating chrome surface for the tab bar and Undo pill (`ADR-034`, Spec §3).
public struct RitamFloatingSurfaceModifier<FloatingShape: InsettableShape>: ViewModifier {
    let palette: NurseryPalette
    let shape: FloatingShape

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.displayScale) private var displayScale

    public func body(content: Content) -> some View {
        let isIOS26: Bool
        if #available(iOS 26, *) { isIOS26 = true } else { isIOS26 = false }
        let spec = RitamSurfaceStyleResolver.floatingStyle(
            theme: palette.resolvedTheme, isIOS26Available: isIOS26,
            reduceTransparency: reduceTransparency, increasedContrast: colorSchemeContrast == .increased
        )
        if #available(iOS 26, *), spec.usesLiquidGlass {
            content.glassEffect(.regular, in: shape)
        } else {
            let lineWidth = colorSchemeContrast == .increased ? CGFloat(1.0) : (1.0 / max(displayScale, 1.0))
            content
                .background {
                    shape.fill(Color(hex: spec.fallbackFillHex))
                        .ritamPlumShadows(contact: spec.contactShadow, ambient: spec.ambientShadow)
                }
                .overlay {
                    shape.strokeBorder(Color(hex: spec.edgeHex, alpha: spec.edgeOpacity), lineWidth: lineWidth)
                }
        }
    }
}

/// Screen-locked warm Day paper grain (`~2.5%` noise via Metal `.colorEffect`),
/// off at Night and with Reduce Transparency (`ADR-034`, Spec §3).
public struct RitamPaperGrainModifier: ViewModifier {
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public func body(content: Content) -> some View {
        let spec = RitamSurfaceStyleResolver.paperGrain(
            theme: palette.resolvedTheme, reduceTransparency: reduceTransparency
        )
        content.colorEffect(ShaderLibrary.paperGrain(.float(Float(spec.intensity))), isEnabled: spec.isEnabled)
    }
}

extension View {
    public func ritamCardSurface(
        palette: NurseryPalette,
        category: EventKind? = nil,
        level: RitamSurfaceLevel = .card,
        cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius,
        strokeColor: Color? = nil
    ) -> some View {
        modifier(
            RitamCardSurfaceModifier(
                palette: palette, category: category, level: level,
                cornerRadius: cornerRadius, overrideStrokeColor: strokeColor
            )
        )
    }

    public func ritamFloatingSurface<FloatingShape: InsettableShape>(
        palette: NurseryPalette,
        in shape: FloatingShape = Capsule()
    ) -> some View {
        modifier(RitamFloatingSurfaceModifier(palette: palette, shape: shape))
    }

    public func ritamPaperGrain(palette: NurseryPalette) -> some View {
        modifier(RitamPaperGrainModifier(palette: palette))
    }

    public func ritamCanvasBackground(palette: NurseryPalette) -> some View {
        background(palette.background.ignoresSafeArea().ritamPaperGrain(palette: palette))
    }
}
