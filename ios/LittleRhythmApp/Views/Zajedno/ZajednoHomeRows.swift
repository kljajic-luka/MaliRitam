import LittleRhythmCore
import SwiftUI

/// Fixed-content one-tap hug action on Home (`D4`, `D19`): only rendered when two phones are sharing.
struct ZajednoSendHugRow: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    var body: some View {
        if store.isZajednoSharingWithPartner {
            let sent = store.zajedno.hugSentConfirmation
            let badgeSize: CGFloat = dynamicTypeSize.isAccessibilitySize ? 40 : 32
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
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
                            .foregroundStyle(palette.tintFeedInk)
                            .accessibilityHidden(true)
                    }
                    .frame(width: badgeSize, height: badgeSize)

                    Text(sent ? l10n.zajednoHugSentConfirmation : l10n.zajednoHugButton)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: .leading)
                .ritamCardSurface(palette: palette)
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(store.zajedno.isSendingHug || sent)
            .motion(.select, value: sent)
            .accessibilityInputLabels([l10n.zajednoHugButton])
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
