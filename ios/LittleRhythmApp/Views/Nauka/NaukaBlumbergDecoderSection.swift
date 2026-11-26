import LittleRhythmCore
import SwiftUI

/// Interactive Dr. Mark Blumberg "Da li je ovo normalno?" decoder section on `Nauka`.
struct NaukaBlumbergDecoderSection: View {
    let l10n: L10n
    let locale: AppLocale
    let palette: NurseryPalette
    @Binding var selectedDecoderId: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var selectedItem: BlumbergDecoderItem {
        ScienceCatalog.blumbergDecoderItems.first(where: { $0.id == selectedDecoderId })
            ?? ScienceCatalog.blumbergDecoderItems[0]
    }

    var body: some View {
        let item = selectedItem

        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(l10n.scienceDecoderTitle)
                    .titleRounded(.headline)
                    .foregroundStyle(palette.primaryText)
                    .accessibilityAddTraits(.isHeader)

                Text(
                    pick(
                        "Dr Mark Blumberg, University of Iowa · Česta ponašanja u ranom snu",
                        "Dr. Mark Blumberg, University of Iowa · Common early sleep behaviors"
                    )
                )
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            }

            decoderChipCollection
                .haptic(.selection, trigger: selectedDecoderId)

            readingPanel(for: item)
        }
    }

    @ViewBuilder
    private var decoderChipCollection: some View {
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
    }

    private func readingPanel(for item: BlumbergDecoderItem) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(item.calmSummary(for: locale))
                .titleRounded(.headline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(item.explanation(for: locale))
                .font(.body)
                .foregroundStyle(palette.primaryText)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            NotebookHairlineDivider(palette: palette)

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    Image(systemName: "exclamationmark.circle")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.warningAccent)
                        .accessibilityHidden(true)

                    Text(pick("Kada proveriti sa pedijatrom", "When to check with a pediatrician"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.warningAccent)
                        .fixedSize(horizontal: false, vertical: true)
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
        .notebookLedgerSurface(palette: palette)
    }

    private func decoderChipButton(for decoderItem: BlumbergDecoderItem, fullWidth: Bool) -> some View {
        let isSelected = decoderItem.id == selectedDecoderId
        return Button {
            let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
            withAnimation(resolved.animation) {
                selectedDecoderId = decoderItem.id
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
        let totalHeight =
            rows.reduce(CGFloat(0)) { partial, row in
                partial + row.height
            } + CGFloat(max(0, rows.count - 1)) * spacing
        return CGSize(width: maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(maxWidth: bounds.width, subviews: subviews)
        var originY = bounds.minY
        for row in rows {
            var originX = bounds.minX
            for item in row.items {
                let itemSize = item.subview.sizeThatFits(
                    ProposedViewSize(width: min(item.size.width, bounds.width), height: nil)
                )
                item.subview.place(
                    at: CGPoint(x: originX, y: originY),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: itemSize.width, height: itemSize.height)
                )
                originX += itemSize.width + spacing
            }
            originY += row.height + spacing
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
