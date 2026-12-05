import LittleRhythmCore
import SwiftUI

/// Home banners shown when a partner hug arrives or two running timers resolved to the earliest start (D10, D19).
struct ZajednoHomeBanner: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let timeZone: TimeZone

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    private var bannerLayout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: NotebookSpacing.xs))
        }
        return AnyLayout(HStackLayout(alignment: .center, spacing: NotebookSpacing.sm))
    }

    var body: some View {
        let incomingHug = ZajednoPresentation.latestUnseenIncomingHug(
            hugs: store.zajedno.unseenHugs,
            state: store.zajedno.state
        )
        let conflict = store.zajedno.activeTimerConflict

        if conflict != nil || incomingHug != nil {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                if let conflict {
                    timerConflictCard(conflict)
                        .transition(.opacity)
                }
                if let incomingHug {
                    incomingHugCard(incomingHug)
                        .transition(.opacity)
                }
            }
            .motion(.select, value: incomingHug?.hug.id)
            .motion(.select, value: conflict != nil)
        }
    }

    private func timerConflictCard(_ conflict: ZajednoTimerConflictNotice) -> some View {
        let clockText = ZajednoPresentation.formatClock24(conflict.keptStartedAtUtc, in: timeZone)
        let message = l10n.zajednoTimerConflictNotice(kind: conflict.kind, clock: clockText)

        return bannerLayout {
            conflictTextContent(message)
            conflictDismissButton
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .ritamCardSurface(palette: palette)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("zajedno.timerConflict.banner")
    }

    private func conflictTextContent(_ message: String) -> some View {
        HStack(alignment: .top, spacing: NotebookSpacing.xs) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.warningAccent)
                .accessibilityHidden(true)

            Text(message)
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var conflictDismissButton: some View {
        Button {
            store.dismissZajednoTimerConflict()
        } label: {
            Text(l10n.dismissAction)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
        .accessibilityLabel(l10n.zajednoDismissConflictLabel)
        .accessibilityInputLabels([l10n.dismissAction, l10n.zajednoDismissConflictLabel])
        .accessibilityIdentifier("zajedno.timerConflict.dismiss")
    }

    private func incomingHugCard(_ incoming: ZajednoIncomingHugSummary) -> some View {
        let clockText = ZajednoPresentation.formatClock24(incoming.hug.sentAtUtc, in: timeZone)
        let message = l10n.zajednoHugReceived(senderName: incoming.senderDisplayName, clock: clockText)

        return bannerLayout {
            if dynamicTypeSize < .accessibility3 {
                ZajednoHugHedgehogBadge(palette: palette)
            }
            Text(message)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            hugAcknowledgeButton
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .ritamCardSurface(palette: palette)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("zajedno.hug.received")
    }

    private var hugAcknowledgeButton: some View {
        Button {
            Task { await store.acknowledgeIncomingHug() }
        } label: {
            Text(l10n.zajednoHugAcknowledgeAction)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
        .accessibilityLabel(l10n.zajednoAcknowledgeHugLabel)
        .accessibilityInputLabels([l10n.zajednoHugAcknowledgeAction, l10n.zajednoAcknowledgeHugLabel])
        .accessibilityIdentifier("zajedno.hug.acknowledge")
    }
}

/// Hedgehog holding a small heart badge for incoming hugs (`D19`), statically posed so Home keeps max 1 loop.
private struct ZajednoHugHedgehogBadge: View {
    let palette: NurseryPalette

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            MascotView(
                state: palette.resolvedTheme == .night ? .sleeping : .idle,
                palette: palette,
                size: 56,
                suppressContinuousMotion: true
            )
            ZStack {
                Circle()
                    .fill(palette.tintFeed)
                Circle()
                    .strokeBorder(palette.tintFeedInk.opacity(0.28), lineWidth: 0.5)
                Image(systemName: "heart.fill")
                    .font(.footnote.weight(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(palette.tintFeedInk)
                    .accessibilityHidden(true)
            }
            .frame(width: 24, height: 24)
            .offset(x: 2, y: 2)
        }
        .frame(width: 58, height: 58)
        .accessibilityHidden(true)
    }
}
