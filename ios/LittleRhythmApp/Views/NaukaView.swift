import LittleRhythmCore
import SwiftUI

/// Tab 3 (`Nauka` / `Science`):
/// - Layer-2 general developmental science reader (strictly non-diagnostic)
/// - Interactive Dr. Mark Blumberg "Da li je ovo normalno?" decoder
/// - 5 expandable peer-reviewed research cards with deep-link scroll support
/// - Safe sleep rules, pediatrician red-flag checklist, and verified external links
public struct NaukaView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @State private var selectedDecoderId: String = ScienceCatalog.blumbergDecoderItems.first?.id ?? "twitch"
    @State private var expandedArticleIds: Set<ScienceArticleID> = []

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    private var selectedDecoderItem: BlumbergDecoderItem {
        ScienceCatalog.blumbergDecoderItems.first(where: { $0.id == selectedDecoderId })
            ?? ScienceCatalog.blumbergDecoderItems[0]
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                    headerSection
                    blumbergDecoderSection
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
                .font(.title2.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                Image(systemName: "info.circle")
                    .foregroundStyle(palette.accent)
                    .padding(.top, 2)

                Text(store.l10n.scienceDisclaimer)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                    .stroke(palette.border, lineWidth: 1)
            )
        }
    }

    // MARK: - 2. Interactive Blumberg Decoder

    private var blumbergDecoderSection: some View {
        let item = selectedDecoderItem

        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(store.l10n.scienceDecoderTitle)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .accessibilityAddTraits(.isHeader)

                Text(pick(
                    "Dr Mark Blumberg, University of Iowa · Česta ponašanja u ranom snu",
                    "Dr. Mark Blumberg, University of Iowa · Common early sleep behaviors"
                ))
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    ForEach(ScienceCatalog.blumbergDecoderItems) { decoderItem in
                        decoderChipButton(for: decoderItem, fullWidth: true)
                    }
                }
            } else {
                ScienceFlowLayout(spacing: NotebookSpacing.xs) {
                    ForEach(ScienceCatalog.blumbergDecoderItems) { decoderItem in
                        decoderChipButton(for: decoderItem, fullWidth: false)
                    }
                }
            }

            // Bordered reading panel for selected behavior
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(item.calmSummary(for: locale))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(item.explanation(for: locale))
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Label {
                        Text(pick("Kada proveriti sa pedijatrom", "When to check with a pediatrician"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.warningAccent)
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(palette.warningAccent)
                    }

                    Text(item.whenToCheck(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                    .stroke(palette.accent.opacity(0.6), lineWidth: 1)
            )
        }
    }

    private func decoderChipButton(for decoderItem: BlumbergDecoderItem, fullWidth: Bool) -> some View {
        let isSelected = decoderItem.id == selectedDecoderId
        return Button {
            if reduceMotion {
                selectedDecoderId = decoderItem.id
            } else {
                withAnimation(.easeInOut(duration: 0.18)) {
                    selectedDecoderId = decoderItem.id
                }
            }
        } label: {
            Text(decoderItem.label(for: locale))
                .multilineTextAlignment(fullWidth ? .leading : .center)
                .frame(maxWidth: fullWidth ? .infinity : nil, alignment: fullWidth ? .leading : .center)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: isSelected,
                accent: palette.accent
            )
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - 3. Five Expandable Peer-Reviewed Research Cards

    private var researchCardsSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(pick("Istraživanja o ranom razvoju", "Early development research"))
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: NotebookSpacing.sm) {
                ForEach(ScienceCatalog.articles) { article in
                    articleCard(article)
                        .id(article.id)
                }
            }
        }
    }

    private func articleCard(_ article: ScienceArticle) -> some View {
        let isExpanded = expandedArticleIds.contains(article.id)

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                toggleArticle(article.id)
            } label: {
                HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(article.title(for: locale))
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(article.attribution(for: locale))
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(article.summary(for: locale))
                            .font(.subheadline)
                            .foregroundStyle(palette.primaryText)
                            .lineSpacing(3)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.accent)
                        .frame(minWidth: 28, minHeight: NotebookSpacing.minHitTarget, alignment: .topTrailing)
                }
                .padding(NotebookSpacing.md)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(
                isExpanded
                    ? pick("Prošireno", "Expanded")
                    : pick("Sažeto", "Collapsed")
            )
            .accessibilityHint(
                isExpanded
                    ? pick("Dodirni da zatvoriš članak", "Tap to collapse article")
                    : pick("Dodirni da pročitaš ceo članak", "Tap to read full article")
            )

            if isExpanded {
                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    ForEach(Array(article.paragraphs(for: locale).enumerated()), id: \.offset) { _, paragraph in
                        Text(paragraph)
                            .font(.body)
                            .foregroundStyle(palette.primaryText)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    // Key-takeaway callout in elevatedSurface with 3 pt left accent bar
                    HStack(alignment: .top, spacing: 0) {
                        Rectangle()
                            .fill(palette.accent)
                            .frame(width: 3)

                        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                            Text(pick("Ukratko", "Key takeaway"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.accent)

                            Text(article.takeaway(for: locale))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.primaryText)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, NotebookSpacing.sm)
                        .padding(.vertical, NotebookSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous))

                    if article.id == .safeSleep {
                        safeSleepAndRedFlagsBlock
                    }

                    if !article.externalLinks.isEmpty {
                        externalLinksBlock(article.externalLinks)
                    }
                }
                .padding(NotebookSpacing.md)
            }
        }
        .notebookLedgerSurface(palette: palette)
    }

    private var safeSleepAndRedFlagsBlock: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(pick("Osnovna pravila bezbednog sna", "Core safe-sleep rules"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)

                VStack(spacing: 0) {
                    ForEach(Array(ScienceCatalog.safeSleepRules.enumerated()), id: \.element.id) { idx, rule in
                        if idx > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                            Text(rule.title(for: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accent)
                            Text(rule.detail(for: locale))
                                .font(.footnote)
                                .foregroundStyle(palette.primaryText)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(NotebookSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
            }

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Label {
                    Text(pick("Kada se odmah javiti pedijatru", "When to contact a pediatrician promptly"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.warningAccent)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(palette.warningAccent)
                }

                VStack(spacing: 0) {
                    ForEach(Array(ScienceCatalog.redFlagItems.enumerated()), id: \.element.id) { idx, flag in
                        if idx > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                            Text(flag.title(for: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.primaryText)
                            Text(flag.detail(for: locale))
                                .font(.footnote)
                                .foregroundStyle(palette.secondaryText)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(NotebookSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                        .stroke(palette.warningAccent.opacity(0.6), lineWidth: 1)
                )
            }
        }
    }

    private func externalLinksBlock(_ links: [ScienceExternalLink]) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Zvanični izvori", "Official references"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.secondaryText)

            ForEach(links) { linkItem in
                if let url = URL(string: linkItem.url) {
                    Link(destination: url) {
                        HStack(spacing: NotebookSpacing.xs) {
                            Text(linkItem.title(for: locale))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.accent)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: NotebookSpacing.xs)
                            Image(systemName: "arrow.up.right.square")
                                .font(.subheadline)
                                .foregroundStyle(palette.accent)
                        }
                        .padding(.horizontal, NotebookSpacing.sm)
                        .padding(.vertical, NotebookSpacing.xs)
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                                .fill(palette.elevatedSurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: NotebookSpacing.sm, style: .continuous)
                                .stroke(palette.border, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    // MARK: - 4. Footer Disclaimer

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
        let update = {
            if expandedArticleIds.contains(id) {
                expandedArticleIds.remove(id)
            } else {
                expandedArticleIds.insert(id)
            }
        }
        if reduceMotion {
            update()
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                update()
            }
        }
    }

    private func handleFocusedArticle(_ targetId: ScienceArticleID?, proxy: ScrollViewProxy) {
        guard let targetId else { return }
        expandedArticleIds.insert(targetId)
        if reduceMotion {
            proxy.scrollTo(targetId, anchor: .top)
        } else {
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(targetId, anchor: .top)
            }
        }
        store.clearFocusedScienceArticle()
    }
}

/// Wrapping flow layout for selectable decoder chips with full multi-line width clamping.
private struct ScienceFlowLayout: Layout {
    let spacing: CGFloat

    init(spacing: CGFloat = 8) {
        self.spacing = spacing
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        let rows = computeRows(maxWidth: maxWidth, subviews: subviews)
        let totalHeight = rows.reduce(CGFloat(0)) { partial, row in
            partial + row.height
        } + CGFloat(max(0, rows.count - 1)) * spacing
        return CGSize(width: maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for item in row.items {
                let itemSize = item.subview.sizeThatFits(
                    ProposedViewSize(width: min(item.size.width, bounds.width), height: nil)
                )
                item.subview.place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: itemSize.width, height: itemSize.height)
                )
                x += itemSize.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct RowItem {
        let subview: LayoutSubview
        let size: CGSize
    }

    private struct Row {
        var items: [RowItem] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func computeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()

        for subview in subviews {
            let clampedProposal = ProposedViewSize(width: maxWidth, height: nil)
            let size = subview.sizeThatFits(clampedProposal)
            let needed = current.items.isEmpty ? size.width : current.width + spacing + size.width
            if !current.items.isEmpty && needed > maxWidth {
                rows.append(current)
                current = Row()
            }
            current.items.append(RowItem(subview: subview, size: size))
            current.width = current.items.count == 1 ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
        }

        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}
