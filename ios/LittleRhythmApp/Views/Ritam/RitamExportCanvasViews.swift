import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Subtle matte checkerboard transparency backdrop shown strictly inside `FamilyPostcardSheet`'s
/// Sticker preview container (never baked into the exported transparent PNG).
struct CheckerboardBackdropView: View {
    let theme: ResolvedTheme

    var body: some View {
        Canvas { context, size in
            let lightTile = theme == .night ? Color(hex: 0x1D2422) : Color(hex: 0xF7F4EF)
            let darkTile = theme == .night ? Color(hex: 0x161B1A) : Color(hex: 0xEFEAE1)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(darkTile))

            let step: CGFloat = 12.0
            let cols = Int(ceil(size.width / step))
            let rows = Int(ceil(size.height / step))
            for row in 0..<rows {
                for col in 0..<cols where (row + col).isMultiple(of: 2) {
                    let rect = CGRect(
                        x: CGFloat(col) * step,
                        y: CGFloat(row) * step,
                        width: step,
                        height: step
                    )
                    context.fill(Path(rect), with: .color(lightTile))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Pure SwiftUI + `Canvas` transparent `"Ritam Sticker"` (`1080 × 1080 px` at `scale = 3.0`,
/// `isOpaque = false`, zero `.glassEffect()`, zero `.ultraThinMaterial`).
struct RitamStickerExportView: View {
    let payload: RitamExportPayload
    var themeSuffix: String { payload.theme == .night ? "night" : "day" }

    var body: some View {
        let exportPalette = NurseryPalette.palette(for: payload.theme)
        let daySummary = payload.asRingSummary
        let ringSize: CGFloat = 228

        VStack(spacing: NotebookSpacing.sm) {
            Spacer(minLength: NotebookSpacing.xs)
            ZStack {
                RitamExportRingCanvas(
                    day: daySummary,
                    solarWindow: payload.solarWindow,
                    palette: exportPalette,
                    ringDiameter: ringSize
                )
                .frame(width: ringSize, height: ringSize)

                if let headline = payload.headlineLine {
                    Text(headline)
                        .titleRounded(.caption, weight: .semibold)
                        .foregroundStyle(exportPalette.primaryText)
                        .multilineTextAlignment(.center)
                        .frame(width: ringSize * 0.56)
                }
            }

            if let counts = payload.countsLine {
                Text(counts)
                    .font(.number(.footnote, weight: .semibold))
                    .foregroundStyle(exportPalette.primaryText)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: NotebookSpacing.xs) {
                RitamStaticExportHedgehog(themeSuffix: themeSuffix, palette: exportPalette)
                Text(payload.watermarkText)
                    .titleRounded(.subheadline, weight: .semibold)
                    .foregroundStyle(exportPalette.secondaryText)
            }
            Spacer(minLength: NotebookSpacing.xs)
        }
        .padding(NotebookSpacing.md)
        .frame(width: 360, height: 360)
        .background(Color.clear)
    }
}

/// Pure SwiftUI + `Canvas` opaque matte `"Ritam Razglednica"` (`1080 × 1350 px` 4:5 at `scale = 3.0`,
/// `isOpaque = true`, zero `.glassEffect()`, zero `.ultraThinMaterial`).
struct RitamPostcardExportView: View {
    let payload: RitamExportPayload
    var themeSuffix: String { payload.theme == .night ? "night" : "day" }

    var body: some View {
        let exportPalette = NurseryPalette.palette(for: payload.theme)
        let daySummary = payload.asRingSummary
        let ringSize: CGFloat = 252
        let cardShape = RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)

        VStack(spacing: NotebookSpacing.md) {
            Spacer(minLength: NotebookSpacing.sm)
            VStack(spacing: NotebookSpacing.xxs) {
                if let header = payload.displayHeader {
                    Text(header)
                        .titleRounded(.title3, weight: .bold)
                        .foregroundStyle(exportPalette.primaryText)
                }
                if let headline = payload.headlineLine {
                    Text(headline)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(exportPalette.secondaryText)
                }
            }
            .multilineTextAlignment(.center)

            RitamExportRingCanvas(
                day: daySummary,
                solarWindow: payload.solarWindow,
                palette: exportPalette,
                ringDiameter: ringSize
            )
            .frame(width: ringSize, height: ringSize)

            if let counts = payload.countsLine {
                Text(counts)
                    .font(.number(.subheadline, weight: .semibold))
                    .foregroundStyle(exportPalette.primaryText)
                    .multilineTextAlignment(.center)
            }

            Spacer(minLength: 0)

            HStack(spacing: NotebookSpacing.xs) {
                RitamStaticExportHedgehog(themeSuffix: themeSuffix, palette: exportPalette)
                Text(payload.watermarkText)
                    .titleRounded(.footnote, weight: .semibold)
                    .foregroundStyle(exportPalette.secondaryText)
            }
            .padding(.bottom, NotebookSpacing.xs)
        }
        .padding(NotebookSpacing.lg)
        .frame(width: 360, height: 450)
        .background(exportPalette.background)
        .overlay(
            cardShape
                .stroke(exportPalette.border.opacity(0.65), lineWidth: 1)
                .padding(NotebookSpacing.md)
        )
    }
}

private struct RitamExportRingCanvas: View {
    let day: RhythmDaySummary
    let solarWindow: SolarDaylightWindow?
    let palette: NurseryPalette
    let ringDiameter: CGFloat

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let center = CGPoint(x: side / 2.0, y: side / 2.0)
            let radius = side * 0.37
            let rimInner = radius + 8.5
            let rimOuter = rimInner + 3.5

            RhythmRingRenderer.drawSolarTwilightRim(
                in: context,
                spec: SolarRimSpec(
                    center: center,
                    innerRadius: rimInner,
                    outerRadius: rimOuter,
                    solarTimes: solarWindow,
                    increasedContrast: false
                ),
                palette: palette
            )
            RhythmRingRenderer.drawSingleDayRing(
                in: context,
                spec: SingleDayRingSpec(
                    center: center,
                    radius: radius,
                    lineWidth: 8.0,
                    day: day,
                    isSelected: true,
                    drawObservations: true
                ),
                palette: palette
            )
            drawCardinalTicks(in: context, center: center, rimOuter: rimOuter)
        }
        .accessibilityHidden(true)
    }

    private func drawCardinalTicks(in context: GraphicsContext, center: CGPoint, rimOuter: CGFloat) {
        let labelRadius = rimOuter + 12.0
        for hour in [0, 6, 12, 18] {
            let rad = RhythmClockGeometry.angle(forMinute: Double(hour) * 60.0).radians
            let cosA = cos(rad)
            let verticalFactor = cos(rad - (.pi / 2.0))
            let point = CGPoint(x: center.x + cosA * labelRadius, y: center.y + verticalFactor * labelRadius)
            let text = Text(String(format: "%02d", hour))
                .font(.number(.caption2, weight: .medium))
                .foregroundStyle(palette.secondaryText.opacity(0.85))
            context.draw(text, at: point, anchor: .center)
        }
    }
}

private struct RitamStaticExportHedgehog: View {
    let themeSuffix: String
    let palette: NurseryPalette

    var body: some View {
        let assetName = "mascot_resting_\(themeSuffix)"
        Group {
            #if canImport(UIKit)
            if UIImage(named: assetName) != nil {
                Image(decorative: assetName).resizable().scaledToFit()
            } else {
                Image(systemName: "moon.stars.fill")
                    .font(.title3).foregroundStyle(palette.accent)
            }
            #else
            Image(systemName: "moon.stars.fill")
                .font(.title3).foregroundStyle(palette.accent)
            #endif
        }
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
    }
}

extension RitamExportPayload {
    fileprivate var asRingSummary: RhythmDaySummary {
        RhythmDaySummary(
            dateKey: dateKey,
            date: Date(timeIntervalSince1970: 0),
            dayIndex: 0,
            sleepArcs: sleepArcs,
            feedPoints: feedPoints,
            daySleepMinutes: 0,
            nightSleepMinutes: 0,
            daySleepHours: 0,
            nightSleepHours: 0,
            totalSleepHours: 0,
            feedCount: 0,
            bottleVolumeMl: 0,
            wetDiapers: 0,
            dirtyDiapers: 0,
            totalDiapers: 0,
            tummyTimeMinutes: 0,
            tummyTimeCount: 0,
            hasAnyRecords: hasAnyRecords
        )
    }
}
