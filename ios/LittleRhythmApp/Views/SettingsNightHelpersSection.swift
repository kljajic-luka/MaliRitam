import LittleRhythmCore
import SwiftUI

/// Bedside 3 a.m. timing preferences (feed timing anchor, manual time step) and collapsed-by-default
/// disclosure explaining opt-in Home Widget and 6 Siri/Action Button shortcuts.
public struct SettingsNightHelpersSection: View {
    let locale: AppLocale
    let title: String
    let palette: NurseryPalette
    var store: AppStore?

    @State private var isExpanded: Bool = false

    public init(locale: AppLocale, title: String, palette: NurseryPalette, store: AppStore? = nil) {
        self.locale = locale
        self.title = title
        self.palette = palette
        self.store = store
    }

    private var l10n: L10n { L10n(locale: locale) }

    public var body: some View {
        let tips = NightHelperTipsCatalog.tips(for: locale)

        Section {
            if let store {
                feedAnchorRow(store: store)
                manualStepRow(store: store)
            }

            DisclosureGroup(isExpanded: $isExpanded) {
                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                    ForEach(tips) { tip in
                        if tip.id != tips.first?.id {
                            NotebookHairlineDivider(palette: palette)
                        }
                        tipBlock(tip)
                    }
                }
                .padding(.top, NotebookSpacing.xs)
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    Image(systemName: "moon.stars")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)

                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .tint(palette.accent)
            .motion(.appear, value: isExpanded)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)
        } header: {
            Text(l10n.settingsNightHelpersSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        }
    }

    private func feedAnchorRow(store: AppStore) -> some View {
        let anchorBinding = Binding<FeedTimestampAnchor>(
            get: { store.preferences.feedTimestampAnchor },
            set: { newValue in Task { _ = await store.updateFeedTimestampAnchor(newValue) } }
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(store.l10n.settingsFeedAnchorTitle)
                .font(.subheadline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Picker(store.l10n.settingsFeedAnchorTitle, selection: anchorBinding) {
                Text(store.l10n.settingsFeedAnchorStart).tag(FeedTimestampAnchor.start)
                Text(store.l10n.settingsFeedAnchorEnd).tag(FeedTimestampAnchor.end)
            }
            .pickerStyle(.segmented)
            .haptic(.selection, trigger: store.preferences.feedTimestampAnchor)
            .accessibilityIdentifier("settings.feedTimestampAnchor")
        }
        .padding(.vertical, NotebookSpacing.xxs)
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private func manualStepRow(store: AppStore) -> some View {
        let stepBinding = Binding<Int>(
            get: { UserPreferences.clampedManualTimeStepMinutes(store.preferences.manualTimeStepMinutes) },
            set: { newValue in Task { _ = await store.updateManualTimeStepMinutes(newValue) } }
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(store.l10n.settingsManualTimeStepTitle)
                .font(.subheadline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Picker(store.l10n.settingsManualTimeStepTitle, selection: stepBinding) {
                Text("5 min").tag(5)
                Text("1 min").tag(1)
            }
            .pickerStyle(.segmented)
            .haptic(.selection, trigger: store.preferences.manualTimeStepMinutes)
            .accessibilityIdentifier("settings.manualTimeStep")
        }
        .padding(.vertical, NotebookSpacing.xxs)
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private func tipBlock(_ tip: NightHelperTipsCatalog) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                Image(systemName: tip.symbolName)
                    .font(.subheadline.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)

                Text(tip.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(tip.detail)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            if !tip.phrases.isEmpty {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    ForEach(tip.phrases, id: \.self) { phrase in
                        Text("“\(phrase)”")
                            .font(.footnote)
                            .foregroundStyle(palette.primaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(NotebookSpacing.sm)
                .background {
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
