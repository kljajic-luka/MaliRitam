import LittleRhythmCore
import SwiftUI

struct RitamArrow {
    let label: String
    let identifier: String
    let isEnabled: Bool
    let action: () -> Void
}

/// Words between two arrows (`FL-R1`): the day above the dial and the picked entry below it. At accessibility sizes
/// the words get the full width and the arrows stand under them.
struct RitamArrowRow<Words: View>: View {
    let earlier: RitamArrow
    let later: RitamArrow
    let palette: NurseryPalette
    let l10n: L10n
    var onShare: (() -> Void)?
    @ViewBuilder let words: Words

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 0) {
                words.multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: NotebookSpacing.lg) {
                    button(earlier, symbol: "chevron.left")
                    button(later, symbol: "chevron.right")
                    shareButton
                }
            }
            .frame(maxWidth: .infinity)
        } else {
            HStack(spacing: 0) {
                if onShare != nil { Color.clear.frame(width: NotebookSpacing.minHitTarget, height: 1) }
                button(earlier, symbol: "chevron.left")
                words.lineLimit(1).minimumScaleFactor(0.75).frame(maxWidth: .infinity)
                button(later, symbol: "chevron.right")
                shareButton
            }
        }
    }

    private func button(_ arrow: RitamArrow, symbol: String) -> some View {
        Button(action: arrow.action) { icon(symbol, weight: .semibold) }
            .buttonStyle(PressableButtonStyle())
            .disabled(!arrow.isEnabled).opacity(arrow.isEnabled ? 1 : 0.28)
            .accessibilityLabel(arrow.label).accessibilityIdentifier(arrow.identifier)
    }

    @ViewBuilder
    private var shareButton: some View {
        if let onShare {
            Button(action: onShare) { icon("square.and.arrow.up", weight: .medium) }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(l10n.rhythmShareAction).accessibilityIdentifier("ritam.share")
        }
    }

    private func icon(_ symbol: String, weight: Font.Weight) -> some View {
        Image(systemName: symbol).font(.body.weight(weight)).foregroundStyle(palette.accent)
            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}

/// The day on the dial between arrows to older and newer ones. At night the overnight window comes before today.
struct RitamDayRow: View {
    let mode: RhythmConceptCDisplayMode
    let hasTonight: Bool
    let title: (RhythmConceptCDisplayMode) -> String
    let palette: NurseryPalette
    let l10n: L10n
    let onShow: (RhythmConceptCDisplayMode) -> Void
    let onShare: () -> Void

    private var modes: [RhythmConceptCDisplayMode] {
        (hasTonight ? [.tonight] : []) + (0..<7).map(RhythmConceptCDisplayMode.calendarDay)
    }

    var body: some View {
        let index = modes.firstIndex(of: mode) ?? 0
        RitamArrowRow(
            earlier: arrow(to: index + 1, label: l10n.dayMapOlderDay, identifier: "ritam.day.older"),
            later: arrow(to: index - 1, label: l10n.dayMapNewerDay, identifier: "ritam.day.newer"),
            palette: palette, l10n: l10n, onShare: onShare
        ) {
            Text(title(mode))
                .titleRounded(.subheadline, weight: .semibold).foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("ritam.day.title")
        }
    }

    private func arrow(to target: Int, label: String, identifier: String) -> RitamArrow {
        RitamArrow(label: label, identifier: identifier, isEnabled: modes.indices.contains(target)) {
            guard modes.indices.contains(target) else { return }
            onShow(modes[target])
            AccessibilityNotification.Announcement(title(modes[target])).post()
        }
    }
}

/// Night, day and longest sleep of the window, or since when the baby sleeps.
struct RitamSplitLine: View {
    let snapshot: RhythmConceptCSnapshot
    let palette: NurseryPalette
    let l10n: L10n
    let timeZone: TimeZone

    var body: some View {
        if snapshot.totalSleepMinutes > 0 || snapshot.activeSleepStartedAtUtc != nil {
            Text(l10n.ritamSplitSummaryLine(snapshot: snapshot, timeZone: timeZone))
                .font(.number(.subheadline, weight: .medium)).foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("ritam.day.split")
        }
    }
}

/// The painted shore in the lower half of the ring, with the hedgehog on its grass. One still picture: no timer, no
/// motion, and nothing about the baby. It leaves while an entry's facts stand there.
struct RitamShoreRingArt: View {
    let diameter: CGFloat
    let palette: NurseryPalette

    @Environment(\.colorSchemeContrast) private var contrast
    /// Inverted colours would turn the painting into a negative, so there the paper stays plain, as on Home.
    @Environment(\.accessibilityInvertColors) private var invertsColors

    private var night: Bool { palette.resolvedTheme == .night }

    var body: some View {
        let painting = diameter * 1.7  // Tall enough that the grass runs out under the ring's soft edge.
        let hedgehog = diameter * 0.4
        let ground = diameter * 0.84
        ZStack(alignment: .topLeading) {
            ShorePainting(night: night, showsMoon: false)
                .frame(width: painting, height: painting)
                .offset(x: (diameter - painting) * 0.8, y: ground - painting * ShorePainting.grassLine)
                .frame(width: diameter, height: diameter, alignment: .topLeading).clipped()
                .mask {
                    LinearGradient(
                        stops: [.init(color: .clear, location: 0.32), .init(color: .black, location: 0.66)],
                        startPoint: .top, endPoint: .bottom)
                }
                .opacity(contrast == .increased ? 0.4 : (night ? 0.74 : 0.95))
            Image(decorative: MascotArt.rig(night ? "sleep" : "idle", night: night)).resizable().scaledToFit()
                .frame(width: hedgehog, height: hedgehog)
                .colorMultiply(Color(white: night ? 0.78 : 1))
                .position(x: diameter * 0.5, y: ground - hedgehog * (MascotArt.floorY - 0.5))
        }
        .frame(width: diameter, height: diameter)
        .mask {
            RadialGradient(
                stops: [.init(color: .black, location: 0.72), .init(color: .clear, location: 1)],
                center: .center, startRadius: 0, endRadius: diameter / 2)
        }
        .opacity(invertsColors ? 0 : 1)
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
