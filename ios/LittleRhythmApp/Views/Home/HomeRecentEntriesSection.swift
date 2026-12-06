import LittleRhythmCore
import SwiftUI

/// Canvas-first (ADR-025) "Poslednji zapisi" chronological ledger showing the 3 most recent entries
/// directly on raw canvas separated by crisp `0.5 pt` (`1 / displayScale`) hairlines with `appear` motion.
struct HomeRecentEntriesSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    private var recentEvents: [BabyEvent] {
        Array(store.history.filter { !$0.isDeleted }.prefix(3))
    }

    var body: some View {
        let entries = recentEvents
        let entryIDs = entries.map(\.id)
        let firstEntryID = entries.first?.id
        let resumable = store.resumableTimers

        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            sectionHeader

            Group {
                if entries.isEmpty {
                    if store.homeDanasSummary.isEmpty {
                        Text(l10n.homeEmptyLedgerHint)
                            .font(.footnote)
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .transition(.opacity)
                    } else {
                        emptyLedgerRow
                            .transition(.opacity)
                    }
                } else {
                    VStack(spacing: 0) {
                        ForEach(entries) { event in
                            VStack(spacing: 0) {
                                if event.id != firstEntryID {
                                    NotebookHairlineDivider(palette: palette)
                                }
                                HomeRecentLedgerRow(
                                    event: event,
                                    now: now,
                                    timeZone: timeZone,
                                    locale: locale,
                                    volumeUnit: store.babyProfile.volumeUnit,
                                    feedTimestampAnchor: store.preferences.feedTimestampAnchor,
                                    authorLine: store.zajednoAuthorLine(for: event, in: timeZone),
                                    isResumable: resumable.isResumable(eventId: event.id),
                                    isSubmitting: store.isSubmitting,
                                    l10n: l10n,
                                    palette: palette,
                                    onResume: {
                                        Task { _ = await store.resumeRecentEvent(id: event.id) }
                                    }
                                )
                            }
                            .transition(.opacity)
                        }
                    }
                    .clipped()
                }
            }
            .motion(.select, value: entryIDs)
        }
    }

    @ViewBuilder
    private var sectionHeader: some View {
        let heading = Text(l10n.homeLedgerTitle).titleRounded(.title3, weight: .semibold)
            .foregroundStyle(palette.primaryText).accessibilityAddTraits(.isHeader)
        if dynamicTypeSize >= .accessibility3 {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                heading
                allEntriesButton
            }
        } else {
            HStack(alignment: .center, spacing: NotebookSpacing.xs) {
                heading
                Spacer(minLength: NotebookSpacing.xs)
                allEntriesButton
            }
        }
    }

    private var allEntriesButton: some View {
        Button {
            store.selectedTab = .history
        } label: {
            Text(l10n.homeAllEntriesAction).font(.subheadline.weight(.semibold)).foregroundStyle(palette.accent)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle()).accessibilityIdentifier("home.recent.allEntries")
    }

    private var emptyLedgerRow: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.homeEmptyLedgerTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(l10n.homeEmptyLedgerHint)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, NotebookSpacing.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct HomeRecentLedgerRow: View {
    let event: BabyEvent
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let volumeUnit: VolumeUnit
    let feedTimestampAnchor: FeedTimestampAnchor
    var authorLine: String?
    let isResumable: Bool
    let isSubmitting: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onResume: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        let recordedTimestamp = SerbianFormatter.formatObservationTime(
            event,
            now: now,
            displayTimeZone: timeZone,
            locale: locale
        )
        let freshness = NotebookFormatting.recentRelativeFreshness(
            for: event,
            now: now,
            locale: locale,
            feedTimestampAnchor: feedTimestampAnchor
        )
        let summary = SerbianFormatter.formatEventSummary(
            event,
            locale: locale,
            volumeUnit: volumeUnit
        )

        let infoContent = HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            categoryBadge
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                timestampRow(recordedTimestamp: recordedTimestamp, freshness: isResumable ? nil : freshness)
                Text(summary)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                ZajednoAuthorLineView(authorLine: authorLine, palette: palette)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)

        Group {
            if isResumable && dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    infoContent
                    resumePill
                }
            } else {
                HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                    infoContent
                    if isResumable {
                        resumePill
                    }
                }
            }
        }
        .padding(.vertical, NotebookSpacing.sm)
    }

    private var resumePill: some View {
        Button(action: onResume) {
            Label(l10n.feedResumeAction, systemImage: "play.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.tintInk(for: event.kind))
                .multilineTextAlignment(.center)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .background(Capsule().fill(palette.tint(for: event.kind)))
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isSubmitting)
        .accessibilityIdentifier("home.recent.resume.\(event.kind.rawValue)")
    }

    private var categoryBadge: some View {
        let size: CGFloat = dynamicTypeSize.isAccessibilitySize ? 40 : 32
        return ZStack {
            Circle()
                .fill(palette.tint(for: event.kind))
            Image(systemName: symbolName(for: event.kind))
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.tintInk(for: event.kind))
                .accessibilityHidden(true)
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private func timestampRow(recordedTimestamp: String, freshness: String?) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(recordedTimestamp)
                    .number(.headline, weight: .semibold)
                    .foregroundStyle(palette.primaryText)
                if let freshness {
                    Text(freshness)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                        .contentTransition(allowsNumericTransition ? .numericText() : .opacity)
                        .motion(.select, value: freshness)
                }
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                Text(recordedTimestamp)
                    .number(.headline, weight: .semibold)
                    .foregroundStyle(palette.primaryText)
                if let freshness {
                    Text("· \(freshness)")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                        .contentTransition(allowsNumericTransition ? .numericText() : .opacity)
                        .motion(.select, value: freshness)
                }
            }
        }
    }

    private func symbolName(for kind: EventKind) -> String {
        switch kind {
        case .feed: return "drop.fill"
        case .diaper: return "leaf.fill"
        case .sleep: return "moon.zzz.fill"
        case .tummyTime: return "figure.play"
        }
    }
}
