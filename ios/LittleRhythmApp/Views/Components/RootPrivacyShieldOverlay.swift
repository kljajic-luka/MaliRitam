import SwiftUI

/// Full-screen privacy shield displayed while the app is inactive or backgrounded (`ADR-004`).
struct RootPrivacyShieldOverlay: View {
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "moon.stars").font(.title2.weight(.regular)).symbolRenderingMode(.hierarchical)
                    .imageScale(.large).foregroundStyle(palette.accent).accessibilityHidden(true)
                Text(l10n.appName).titleRounded(.title2).foregroundStyle(palette.primaryText)
                Text(l10n.privacyShieldSubtitle).font(.subheadline).foregroundStyle(palette.secondaryText)
            }
            .padding(NotebookSpacing.lg)
        }
        .accessibilityElement(children: .combine)
    }
}
