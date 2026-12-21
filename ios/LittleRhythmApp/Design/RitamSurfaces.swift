import LittleRhythmCore
import SwiftUI

private extension View {
    func ritamPlumShadows(contact: RitamShadowLayer?, ambient: RitamShadowLayer?) -> some View {
        shadow(
            color: contact.map { Color(hex: $0.hex, alpha: $0.opacity) } ?? .clear,
            radius: contact.map { CGFloat($0.radius) } ?? 0, x: 0, y: contact.map { CGFloat($0.offsetY) } ?? 0
        )
        .shadow(
            color: ambient.map { Color(hex: $0.hex, alpha: $0.opacity) } ?? .clear,
            radius: ambient.map { CGFloat($0.radius) } ?? 0, x: 0, y: ambient.map { CGFloat($0.offsetY) } ?? 0
        )
    }
}

/// Build #1 card depth (`ADR-034`, Spec §3): Day plum 2-layer shadows + 0.5 pt edge; Night L1/L2 + rim.
public struct RitamCardSurfaceModifier: ViewModifier {
    let palette: NurseryPalette
    var category: EventKind?
    var level: RitamSurfaceLevel = .card
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var overrideStrokeColor: Color?
    @Environment(\.colorSchemeContrast) private var contrast

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let spec = RitamSurfaceStyleResolver.cardStyle(
            theme: palette.resolvedTheme, category: category, level: level, increasedContrast: contrast == .increased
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

/// Build #1 floating chrome surface for tab bar and Undo pill (`ADR-034`, Spec §3).
public struct RitamFloatingSurfaceModifier<FloatingShape: InsettableShape>: ViewModifier {
    let palette: NurseryPalette
    let shape: FloatingShape
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.displayScale) private var displayScale

    /// Evaluated outside `body`: a statement-form `if #available` inside the implicit
    /// `@ViewBuilder` is parsed as a view (`buildLimitedAvailability`) and fails to compile.
    private static var isIOS26Available: Bool {
        if #available(iOS 26, *) { return true }
        return false
    }

    public func body(content: Content) -> some View {
        let spec = RitamSurfaceStyleResolver.floatingStyle(
            theme: palette.resolvedTheme, isIOS26Available: Self.isIOS26Available,
            reduceTransparency: reduceTransparency, increasedContrast: contrast == .increased
        )
        if #available(iOS 26, *), spec.usesLiquidGlass {
            content.glassEffect(.regular, in: shape)
        } else {
            let lineWidth = contrast == .increased ? CGFloat(1.0) : (1.0 / max(displayScale, 1.0))
            content
                .background {
                    shape.fill(Color(hex: spec.fallbackFillHex))
                        .ritamPlumShadows(contact: spec.contactShadow, ambient: spec.ambientShadow)
                }
                .overlay { shape.strokeBorder(Color(hex: spec.edgeHex, alpha: spec.edgeOpacity), lineWidth: lineWidth) }
        }
    }
}

/// Screen-locked Day paper grain (`~2.5%` Metal `.colorEffect`), off at Night and with Reduce Transparency.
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

/// Night L2 (`#232927` + `0.5 pt` `#E4E6E1 @ 10%` top rim) sheet presentation (`ADR-034`, Spec §1 & §3).
public struct RitamSheetPresentationModifier: ViewModifier {
    let palette: NurseryPalette
    @Environment(\.colorSchemeContrast) private var contrast

    public func body(content: Content) -> some View {
        let spec = RitamSurfaceStyleResolver.cardStyle(
            theme: palette.resolvedTheme, level: .sheet, increasedContrast: contrast == .increased
        )
        let fill = palette.resolvedTheme == .night ? Color(hex: spec.fillHex) : palette.background
        content.presentationBackground {
            fill.overlay(alignment: .top) {
                if palette.resolvedTheme == .night {
                    let rim = Color(hex: spec.edgeHex, alpha: spec.edgeOpacity)
                    Rectangle().fill(rim).frame(height: CGFloat(spec.edgeLineWidth))
                }
            }
        }
    }
}

extension View {
    public func ritamCardSurface(
        palette: NurseryPalette, category: EventKind? = nil, level: RitamSurfaceLevel = .card,
        cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius, strokeColor: Color? = nil
    ) -> some View {
        modifier(
            RitamCardSurfaceModifier(
                palette: palette, category: category, level: level,
                cornerRadius: cornerRadius, overrideStrokeColor: strokeColor
            )
        )
    }
    public func ritamFloatingSurface<FloatingShape: InsettableShape>(
        palette: NurseryPalette, in shape: FloatingShape = Capsule()
    ) -> some View { modifier(RitamFloatingSurfaceModifier(palette: palette, shape: shape)) }
    /// Fades a floating surface in place. Liquid Glass ignores a plain `.opacity`, so it popped in early at full
    /// strength; inside a glass container the whole surface fades.
    @ViewBuilder
    public func ritamFloatingFade(isVisible: Bool) -> some View {
        if #available(iOS 26, *) {
            GlassEffectContainer { self }.opacity(isVisible ? 1 : 0)
        } else {
            opacity(isVisible ? 1 : 0)
        }
    }
    public func ritamPaperGrain(palette: NurseryPalette) -> some View {
        modifier(RitamPaperGrainModifier(palette: palette))
    }
    public func ritamCanvasBackground(palette: NurseryPalette) -> some View {
        background(palette.background.ignoresSafeArea().ritamPaperGrain(palette: palette))
    }
    public func ritamSheetPresentation(palette: NurseryPalette) -> some View {
        modifier(RitamSheetPresentationModifier(palette: palette))
    }
}
