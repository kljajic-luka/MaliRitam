import LittleRhythmCore
import SwiftUI

struct HomeOptionalCareSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let onOpenCareManagement: () -> Void
    let onDuplicateCareItem: (CareItem) -> Void
    let onCustomCareLog: (CareItem) -> Void
    let onCustomTummyTime: () -> Void

    private var l10n: L10n { store.l10n }

    var body: some View {
        let pinned = store.pinnedCareItems

        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            if !pinned.isEmpty {
                pinnedCareSection(pinned: pinned)
            } else {
                emptyCareSection
            }
        }
    }

    @ViewBuilder
    private func pinnedCareSection(pinned: [CareItem]) -> some View {
        HStack(alignment: .center, spacing: NotebookSpacing.xs) {
            Text(l10n.careSectionTitle)
                .titleRounded(.headline)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: NotebookSpacing.xs)

            Button {
                onOpenCareManagement()
            } label: {
                Text(l10n.careManageItems)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.accent)
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }

        VStack(spacing: 0) {
            ForEach(Array(pinned.enumerated()), id: \.element.id) { index, item in
                if index > 0 {
                    NotebookHairlineDivider(palette: palette)
                }
                HomePinnedCareRow(
                    item: item,
                    store: store,
                    palette: palette,
                    now: now,
                    timeZone: timeZone,
                    locale: locale,
                    onDuplicateCareItem: onDuplicateCareItem,
                    onCustomCareLog: onCustomCareLog
                )
            }

            if store.preferences.showTummyTimeOnHome {
                NotebookHairlineDivider(palette: palette)
                HomeTummyTimeRow(
                    store: store,
                    palette: palette,
                    now: now,
                    timeZone: timeZone,
                    locale: locale,
                    onCustomTummyTime: onCustomTummyTime
                )
            }
        }
        .notebookLedgerSurface(palette: palette)

        Text("\(l10n.carePrivacyBadge) · \(l10n.careDisclaimer)")
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var emptyCareSection: some View {
        VStack(spacing: 0) {
            Button {
                onOpenCareManagement()
            } label: {
                HStack(spacing: NotebookSpacing.xs) {
                    Image(systemName: "cross.case")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.secondaryText)
                        .accessibilityHidden(true)
                    Text(
                        store.activeCareItems.isEmpty
                            ? l10n.careOptionalAddPrompt
                            : "\(l10n.careSectionTitle) · \(l10n.careManageItems)"
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: NotebookSpacing.xs)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.regular))
                        .foregroundStyle(palette.secondaryText)
                        .accessibilityHidden(true)
                }
                .padding(NotebookSpacing.md)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .buttonStyle(.plain)

            if store.preferences.showTummyTimeOnHome {
                NotebookHairlineDivider(palette: palette)
                HomeTummyTimeRow(
                    store: store,
                    palette: palette,
                    now: now,
                    timeZone: timeZone,
                    locale: locale,
                    onCustomTummyTime: onCustomTummyTime
                )
            }
        }
        .notebookLedgerSurface(palette: palette)
    }
}

private struct HomePinnedCareRow: View {
    let item: CareItem
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let onDuplicateCareItem: (CareItem) -> Void
    let onCustomCareLog: (CareItem) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(item.name)
                .font(.headline.weight(.medium))
                .foregroundStyle(palette.primaryText)

            Text(lastEntryLabel)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    logButton
                    customButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    logButton
                    customButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    private var lastEntryLabel: String {
        guard let latest = store.latestCareEntryByItemId[item.id] else {
            return l10n.careNoEntriesYet
        }
        let timestamp = NotebookFormatting.formatObservationTimestamp(
            for: latest.recordedAtUtc,
            enteredUtcOffsetSeconds: latest.enteredUtcOffsetSeconds,
            now: now,
            displayTimeZone: timeZone,
            locale: locale
        )
        if let freshness = NotebookFormatting.recentRelativeFreshness(
            for: latest.recordedAtUtc,
            now: now,
            locale: locale
        ) {
            return "\(l10n.careLastEntryPrefix) \(timestamp) · \(freshness)"
        }
        return "\(l10n.careLastEntryPrefix) \(timestamp)"
    }

    private var logButton: some View {
        Button {
            Task {
                let result = await store.logCareEntry(itemId: item.id, offset: .now)
                if case .failure(let error) = result,
                    case CareValidationError.recentDuplicateEntry = error
                {
                    onDuplicateCareItem(item)
                }
            }
        } label: {
            Text(l10n.careActionButtonTitle(item.actionVerb))
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: true,
                accent: palette.accent
            )
        )
    }

    private var customButton: some View {
        Button {
            onCustomCareLog(item)
        } label: {
            Text(l10n.offsetCustom)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }
}
