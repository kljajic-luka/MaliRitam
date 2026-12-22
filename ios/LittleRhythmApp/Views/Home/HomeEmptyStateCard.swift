import LittleRhythmCore
import SwiftUI

/// The empty Home, which is also the first screen after install (`FD #32` FL-D2, `ADR-043`): title and privacy line
/// on the scene, the large hedgehog, then import and the legal links just above the pads. No card surface.
struct HomeEmptyState: View {
    let l10n: L10n
    let palette: NurseryPalette
    /// Height of Home above the pinned pads. The links rest at its lower edge and scroll when the text needs more.
    let visibleHeight: CGFloat
    let onImportHistory: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var top: CGFloat = 0

    private var isCentred: Bool { HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize) }
    private var fillHeight: CGFloat? {
        guard visibleHeight > 0, top > 0 else { return nil }
        return max(0, visibleHeight - top - NotebookSpacing.lg)
    }

    var body: some View {
        VStack(alignment: isCentred ? .center : .leading, spacing: NotebookSpacing.md) {
            words.endsHomeShoreWords()
            if isCentred {
                Spacer(minLength: 0)
                HeroHedgehogSlot(
                    state: palette.resolvedTheme == .night ? .sleeping : .idle, palette: palette,
                    size: HomeOpenHeroMetrics.emptyHedgehogSize)
            }
            Spacer(minLength: 0)
            links
        }
        .multilineTextAlignment(isCentred ? .center : .leading)
        .frame(maxWidth: .infinity, minHeight: fillHeight, alignment: isCentred ? .top : .topLeading)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .named(HomeBedsideCalmSpace.contentSpace)).minY
        } action: {
            top = $0
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.emptyState")
    }

    private var words: some View {
        VStack(alignment: isCentred ? .center : .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.firstEntryTitle)
                .titleRounded(.title, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .lineLimit(1).minimumScaleFactor(0.7)  // The whole title shows above the pads, also at AX5.
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("home.empty.title")
            Text(l10n.firstEntryPrivacy)
                .font(.subheadline.weight(.medium))
                // Readable over the blossoms, and by day also where a wide phone brings the trunk under the line.
                .foregroundStyle(palette.primaryText.opacity(palette.resolvedTheme == .day ? 1 : 0.88))
                .accessibilityIdentifier("home.empty.privacy")
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, dynamicTypeSize.isAccessibilitySize ? 0 : NotebookSpacing.md)
    }

    private var links: some View {
        VStack(alignment: isCentred ? .center : .leading, spacing: 0) {
            Button(action: onImportHistory) {
                linkLabel(l10n.firstEntryImportAction, font: .subheadline.weight(.semibold), color: palette.accent)
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("home.empty.import")
            if let privacyURL = LittleRhythmPublicLinks.privacyPolicyURL,
                let termsURL = LittleRhythmPublicLinks.termsOfUseURL
            {
                let row =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: isCentred ? .center : .leading, spacing: 0))
                    : AnyLayout(HStackLayout(spacing: NotebookSpacing.md))
                row {
                    legalLink(l10n.settingsPrivacyPolicyLink, privacyURL, id: "home.empty.privacyPolicy")
                    legalLink(l10n.settingsTermsOfUseLink, termsURL, id: "home.empty.terms")
                }
            }
        }
    }

    private func legalLink(_ title: String, _ url: URL, id: String) -> some View {
        NightSafeLink(url: url, title: title, palette: palette, l10n: l10n) {
            linkLabel(title, font: .footnote.weight(.medium), color: palette.accent)
                .background(Capsule().fill(palette.background))  // Small text stays off the paper grain.
        }
        .accessibilityIdentifier(id)
    }

    private func linkLabel(_ title: String, font: Font, color: Color) -> some View {
        Text(title)
            .font(font).underline()
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
            .contentShape(Rectangle())
    }
}
