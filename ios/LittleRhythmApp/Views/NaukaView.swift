import LittleRhythmCore
import SwiftUI

/// Tab 3 (`Nauka` / `Science`):
/// - Layer-2 general developmental science reader (strictly non-diagnostic)
/// - Interactive Dr. Mark Blumberg "Da li je ovo normalno?" decoder
/// - Scannable list of peer-reviewed articles with neutral age tags opening `NaukaArticleDetailView`
/// - Always-visible non-medical reminders and verified peer-reviewed citations
public struct NaukaView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onToggleTheme: () -> Void

    @State private var selectedArticleId: ScienceArticleID?

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in },
        onToggleTheme: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.onOpenUtility = onOpenUtility
        self.onToggleTheme = onToggleTheme
    }

    private var locale: AppLocale { store.preferences.preferredLocale }
    private var articles: [ScienceArticle] { ScienceCatalog.articles }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                RitamTabHeader(
                    title: store.l10n.tabScience,
                    l10n: store.l10n,
                    palette: palette,
                    onToggleTheme: onToggleTheme,
                    onOpenUtility: onOpenUtility
                )
                headerSection

                NaukaBlumbergDecoderSection(
                    l10n: store.l10n,
                    locale: locale,
                    palette: palette,
                    selectedDecoderId: $store.naukaSelectedDecoderId
                )

                researchArticlesSection
                footerDisclaimer
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs)
            .padding(.bottom, NotebookSpacing.md)
        }
        .onAppear {
            if store.naukaSelectedDecoderId.isEmpty {
                store.naukaSelectedDecoderId = ScienceCatalog.blumbergDecoderItems.first?.id ?? "twitch"
            }
        }
        .ritamCanvasBackground(palette: palette)
        .navigationDestination(item: $selectedArticleId) { articleId in
            if let article = articles.first(where: { $0.id == articleId }) {
                NaukaArticleDetailView(
                    article: article,
                    l10n: store.l10n,
                    locale: locale,
                    palette: palette
                )
            }
        }
        .onAppear {
            handleFocusedArticle(store.focusedScienceArticleId)
        }
        .onChange(of: store.focusedScienceArticleId) { _, newValue in
            handleFocusedArticle(newValue)
        }
    }

    // MARK: - 1. Header & Layer-2 Disclaimer

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(store.l10n.scienceHeaderTitle)
                .titleRounded(.title2)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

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
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .notebookLedgerSurface(palette: palette)
        }
    }

    // MARK: - 2. Scannable Peer-Reviewed Articles List

    private var researchArticlesSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(store.l10n.scienceArticlesSectionTitle)
                .titleRounded(.headline)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            if articles.isEmpty {
                VStack(spacing: NotebookSpacing.xs) {
                    MascotView(state: .reading, palette: palette, size: 88)
                    Text(store.l10n.scienceEmptyArticles)
                        .font(.body)
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(articles.enumerated()), id: \.element.id) { idx, article in
                        if idx > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        NaukaArticleCard(article: article, l10n: store.l10n, locale: locale, palette: palette) {
                            selectedArticleId = article.id
                        }
                    }
                }
                .notebookLedgerSurface(palette: palette)
            }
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

    private func handleFocusedArticle(_ targetId: ScienceArticleID?) {
        guard let targetId else { return }
        selectedArticleId = targetId
        store.clearFocusedScienceArticle()
    }
}
