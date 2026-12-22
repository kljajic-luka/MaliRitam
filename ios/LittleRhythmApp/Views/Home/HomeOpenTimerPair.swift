import LittleRhythmCore
import SwiftUI

/// Two running timers side by side on the open scene, with no card and no divider (`FD #32`). `•••` stays under each
/// readout and the pads alone stop the timers (Q4). Large text keeps the rows of `HomeLiveTimerSurface` instead.
struct HomeOpenTimerPair: View {
    let sleep: ActiveSleepDraft
    let feed: ActiveFeedDraft
    let store: AppStore
    let palette: NurseryPalette
    let timeZone: TimeZone
    let locale: AppLocale
    let onOpenMore: (HomeLiveTimerMenuKind) -> Void
    let onOpenEditActiveSleep: () -> Void

    private var l10n: L10n { store.l10n }

    var body: some View {
        let nursing = l10n.liveTimerNursingTitle
        HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            column(.sleep, title: l10n.homeHeroSleepingTitle, startedAt: sleep.startedAtUtc) {
                LiveSleepElapsedText(
                    draft: sleep, store: store, palette: palette, locale: locale, digits: 32, onScene: true)
            }
            column(
                .feed, title: feed.isPaused ? "\(nursing) · \(l10n.feedPausedBadge)" : nursing,
                startedAt: feed.startedAtUtc
            ) {
                LiveFeedActiveSideElapsedText(
                    draft: feed, store: store, palette: palette, locale: locale, digits: 32, onScene: true)
            }
        }
        .padding(.top, NotebookSpacing.xs).padding(.bottom, NotebookSpacing.sm)
    }

    private func column<Digits: View>(
        _ kind: HomeLiveTimerMenuKind, title: String, startedAt: Date, @ViewBuilder digits: () -> Digits
    ) -> some View {
        VStack(spacing: NotebookSpacing.xxs) {
            Text(title).titleRounded(.subheadline, weight: .semibold).multilineTextAlignment(.center)
            digits()
            Text("\(l10n.liveTimerSincePrefix) \(SerbianFormatter.formatClock24(startedAt, in: timeZone))")
                .font(.subheadline).monospacedDigit()
            Button {
                onOpenMore(kind)
            } label: {
                Image(systemName: "ellipsis").font(.headline.weight(.semibold))
                    .frame(minWidth: 56, minHeight: 30)
                    .background(Capsule().fill(palette.background.opacity(0.62)))
                    .frame(minWidth: 64, minHeight: NotebookSpacing.minHitTarget).contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel("\(l10n.liveTimerMoreOptionsLabel), \(title)")
            .accessibilityIdentifier("home.timer.\(kind.rawValue).more")
            .sleepTimerActions(store: store, isOn: kind == .sleep, onOpenEditActiveSleep: onOpenEditActiveSleep)
        }
        .foregroundStyle(palette.sceneLabel)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}
