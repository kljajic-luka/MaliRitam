import LittleRhythmCore
import SwiftUI

/// Night polish (`FD #25`): a source link that never flashes a bright Safari page at night.
/// By day it opens the URL exactly like `Link`. In Night Calm it first shows a dark in-app card with the source
/// and an explicit "Otvori u Safariju" / "Open in Safari" action, so Safari (which may be bright) opens only on choice.
struct NightSafeLink<Label: View>: View {
    let url: URL
    let title: String
    var detail: String?
    let palette: NurseryPalette
    let l10n: L10n
    @ViewBuilder let label: () -> Label

    @Environment(\.openURL) private var openURL
    @State private var showsNightCard = false

    var body: some View {
        Button {
            if palette.resolvedTheme == .night {
                showsNightCard = true
            } else {
                openURL(url)
            }
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isLink)
        .sheet(isPresented: $showsNightCard) {
            NightSourceCard(url: url, title: title, detail: detail, palette: palette, l10n: l10n) {
                showsNightCard = false
            }
        }
    }
}

/// The dark in-app source card shown at night instead of jumping straight into Safari.
private struct NightSourceCard: View {
    let url: URL
    let title: String
    let detail: String?
    let palette: NurseryPalette
    let l10n: L10n
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                Text(title)
                    .font(.headline).foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let detail {
                    Text(detail)
                        .font(.subheadline).foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(url.host() ?? url.absoluteString)
                    .font(.footnote).foregroundStyle(palette.secondaryText)
                    .textSelection(.enabled)
                Text(l10n.nightSourceSafariNote)
                    .font(.footnote).foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    onClose()
                    openURL(url)
                } label: {
                    Text(l10n.nightSourceOpenInSafariAction).frame(maxWidth: .infinity)
                }
                .buttonStyle(NotebookSecondaryActionRowStyle(palette: palette, foregroundColor: palette.accent))
                .accessibilityIdentifier("nightSource.openInSafari")
                Button(l10n.closeAction, action: onClose)
                    .buttonStyle(NotebookSecondaryActionRowStyle(palette: palette))
                    .accessibilityIdentifier("nightSource.close")
            }
            .padding(NotebookSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(palette.sheetBackground.ignoresSafeArea())
        .presentationDetents([.medium, .large])
        .presentationBackground(palette.sheetBackground)
        .preferredColorScheme(palette.colorScheme)
        .accessibilityIdentifier("nightSource.card")
    }
}
