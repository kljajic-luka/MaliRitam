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

    public var body: some View {
        let tips = NightHelperTipsCatalog.tips(for: locale)

        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            if let store {
                forgivenessControlsCard(store: store)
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
                .padding(.top, NotebookSpacing.sm)
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    Image(systemName: "moon.stars")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)

                    Text(title)
                        .titleRounded(.subheadline)
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .tint(palette.accent)
            .motion(.appear, value: isExpanded)
            .padding(NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
        }
    }

    private func forgivenessControlsCard(store: AppStore) -> some View {
        let l10n = store.l10n
        let anchorBinding = Binding<FeedTimestampAnchor>(
            get: { store.preferences.feedTimestampAnchor },
            set: { newValue in Task { _ = await store.updateFeedTimestampAnchor(newValue) } }
        )
        let stepBinding = Binding<Int>(
            get: { UserPreferences.clampedManualTimeStepMinutes(store.preferences.manualTimeStepMinutes) },
            set: { newValue in Task { _ = await store.updateManualTimeStepMinutes(newValue) } }
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.settingsFeedAnchorTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Picker(l10n.settingsFeedAnchorTitle, selection: anchorBinding) {
                    Text(l10n.settingsFeedAnchorStart).tag(FeedTimestampAnchor.start)
                    Text(l10n.settingsFeedAnchorEnd).tag(FeedTimestampAnchor.end)
                }
                .pickerStyle(.segmented)
                .haptic(.selection, trigger: store.preferences.feedTimestampAnchor)
                .accessibilityIdentifier("settings.feedTimestampAnchor")

                Text(l10n.settingsFeedAnchorCaption)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            NotebookHairlineDivider(palette: palette)

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.settingsManualTimeStepTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Picker(l10n.settingsManualTimeStepTitle, selection: stepBinding) {
                    Text("5 min").tag(5)
                    Text("1 min").tag(1)
                }
                .pickerStyle(.segmented)
                .haptic(.selection, trigger: store.preferences.manualTimeStepMinutes)
                .accessibilityIdentifier("settings.manualTimeStep")

                Text(l10n.settingsManualTimeStepCaption)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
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
