import LittleRhythmCore
import SwiftUI

/// Tab 3 (`Nauka` / `Science`):
/// - Layer-2 general developmental science reader (strictly non-diagnostic)
/// - Interactive Dr. Mark Blumberg "Da li je ovo normalno?" decoder
/// - 5 expandable peer-reviewed research cards in a shared Calm Premium ledger
/// - Safe sleep rules, pediatrician contact checklist, and verified external links
public struct NaukaView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @State private var selectedDecoderId: String = ScienceCatalog.blumbergDecoderItems.first?.id ?? "twitch"
    @State private var expandedArticleIds: Set<ScienceArticleID> = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var locale: AppLocale { store.preferences.preferredLocale }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                    headerSection

                    NaukaBlumbergDecoderSection(
                        l10n: store.l10n,
                        locale: locale,
                        palette: palette,
                        selectedDecoderId: $selectedDecoderId
                    )

                    researchCardsSection
                    footerDisclaimer
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .onAppear {
                handleFocusedArticle(store.focusedScienceArticleId, proxy: proxy)
            }
            .onChange(of: store.focusedScienceArticleId) { _, newValue in
                handleFocusedArticle(newValue, proxy: proxy)
            }
        }
    }

    // MARK: - 1. Header & Layer-2 Disclaimer

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(store.l10n.scienceHeaderTitle)
                .titleRounded(.title2)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                if !dynamicTypeSize.isAccessibilitySize {
                    MascotView(state: .reading, palette: palette, size: 52)
                }

                HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                    Image(systemName: "info.circle")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.accent)
                        .padding(.top, 2)
                        .accessibilityHidden(true)

                    Text(store.l10n.scienceDisclaimer)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .notebookLedgerSurface(palette: palette)
        }
    }

    // MARK: - 2. Five Expandable Peer-Reviewed Research Cards

    private var researchCardsSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(store.l10n.scienceArticlesSectionTitle)
                .titleRounded(.headline)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(Array(ScienceCatalog.articles.enumerated()), id: \.element.id) { idx, article in
                    if idx > 0 {
                        NotebookHairlineDivider(palette: palette)
                    }
                    NaukaArticleCard(
                        article: article,
                        isExpanded: expandedArticleIds.contains(article.id),
                        l10n: store.l10n,
                        locale: locale,
                        palette: palette
                    ) {
                        toggleArticle(article.id)
                    }
                    .id(article.id)
                }
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    // MARK: - 3. Footer Disclaimer

    private var footerDisclaimer: some View {
        Text(store.l10n.healthDisclaimer)
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, NotebookSpacing.xs)
    }

    // MARK: - Helpers

    private func toggleArticle(_ id: ScienceArticleID) {
        let resolved = MotionResolver.resolve(.appear, reduceMotion: reduceMotion, clock: clock)
        withAnimation(resolved.animation) {
            if expandedArticleIds.contains(id) {
                expandedArticleIds.remove(id)
            } else {
                expandedArticleIds.insert(id)
            }
        }
    }

    private func handleFocusedArticle(_ targetId: ScienceArticleID?, proxy: ScrollViewProxy) {
        guard let targetId else { return }
        let resolved = MotionResolver.resolve(.appear, reduceMotion: reduceMotion, clock: clock)
        withAnimation(resolved.animation) {
            expandedArticleIds.insert(targetId)
            proxy.scrollTo(targetId, anchor: .top)
        }
        store.clearFocusedScienceArticle()
    }
}
