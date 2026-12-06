import LittleRhythmCore
import SwiftUI

/// Compact Settings row linking into `ZajednoDetailView` (`Podešavanja → Zajedno`).
public struct ZajednoSettingsSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }

    private var statusSubtitle: String {
        switch store.zajedno.state {
        case .off:
            return l10n.zajednoStatusOff
        case .unavailable:
            return l10n.zajednoStatusUnavailable
        case .waitingForPartner:
            return l10n.zajednoStatusWaiting
        case .sharing(let summary):
            let names = summary.participants
                .map { ZajednoDisplayName.sanitized($0.displayName) }
                .filter { !$0.isEmpty }
            if names.isEmpty {
                return l10n.zajednoConnectedPhonesCount(summary.participants.count)
            }
            return names.joined(separator: " · ")
        }
    }

    public var body: some View {
        NavigationLink {
            ZajednoDetailView(store: store, palette: palette)
        } label: {
            HStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "person.2")
                    .font(.headline.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(palette.accent)
                    .frame(width: dynamicTypeSize.isAccessibilitySize ? 34 : 28, alignment: .center)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.zajednoTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(statusSubtitle)
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: NotebookSpacing.xs)

                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, NotebookSpacing.md)
            .padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .notebookLedgerSurface(palette: palette)
        .accessibilityIdentifier("settings.zajedno.row")
    }
}
