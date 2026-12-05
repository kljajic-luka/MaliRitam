import LittleRhythmCore
import SwiftUI

/// Home banners shown when a partner hug arrives or two running timers resolved to the earliest start (D10, D19).
struct ZajednoHomeBanner: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let timeZone: TimeZone

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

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
                }
                if let incomingHug {
                    incomingHugCard(incomingHug)
                }
            }
        }
    }

    private func timerConflictCard(_ conflict: ZajednoTimerConflictNotice) -> some View {
        let clockText = ZajednoPresentation.formatClock24(conflict.keptStartedAtUtc, in: timeZone)
        let message = l10n.zajednoTimerConflictNotice(kind: conflict.kind, clock: clockText)

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    conflictTextContent(message)
                    conflictDismissButton
                }
            } else {
                HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                    conflictTextContent(message)
                    conflictDismissButton
                }
            }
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
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier("zajedno.timerConflict.dismiss")
    }

    private func incomingHugCard(_ incoming: ZajednoIncomingHugSummary) -> some View {
        let clockText = ZajednoPresentation.formatClock24(incoming.hug.sentAtUtc, in: timeZone)
        let message = l10n.zajednoHugReceived(senderName: incoming.senderDisplayName, clock: clockText)

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(message)
                        .font(.subheadline.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    hugAcknowledgeButton
                }
            } else {
                HStack(alignment: .center, spacing: NotebookSpacing.sm) {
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
            }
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

/// Fixed-content one-tap hug action on Home (`D4`, `D19`): only rendered when two phones are sharing.
struct ZajednoSendHugRow: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    private var l10n: L10n { store.l10n }

    private var isSharingWithPartner: Bool {
        guard case .sharing(let summary) = store.zajedno.state else { return false }
        return summary.participants.count >= 2
    }

    var body: some View {
        if isSharingWithPartner {
            let sent = store.zajedno.hugSentConfirmation
            Button {
                Task { await store.sendZajednoHug() }
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    ZStack {
                        Circle()
                            .fill(palette.tintFeed)
                        Image(systemName: sent ? "checkmark" : "heart.fill")
                            .font(.subheadline.weight(.semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(palette.tintFeedInk)
                            .accessibilityHidden(true)
                    }
                    .frame(width: 32, height: 32)

                    Text(sent ? l10n.zajednoHugSentConfirmation : l10n.zajednoHugButton)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: .leading)
                .ritamCardSurface(palette: palette)
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(store.zajedno.isSendingHug)
            .motion(.select, value: sent)
            .accessibilityIdentifier("zajedno.hug.send")
        }
    }
}

/// Quiet caption line showing who logged an entry when sharing (`Marko · 02:41`).
struct ZajednoAuthorLineView: View {
    let authorLine: String?
    let palette: NurseryPalette

    var body: some View {
        if let authorLine {
            Text(authorLine)
                .calmCaption()
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("zajedno.authorLine")
        }
    }
}
