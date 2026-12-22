import LittleRhythmCore
import SwiftUI

/// The quiet night link under the hero on the bare Night Home (`ADR-042` decision 5, bedside spec §3, `FD #30` D11).
/// `Prikaži sve` reveals Danas, the entries and the companions; `Sakrij` hides them again. Screen state only.
struct HomeNightShowAllLink: View {
    let isRevealed: Bool
    /// The night pill rests where the link stands, so the link steps back while the pill is up.
    var isUnderPill = false
    let l10n: L10n
    let palette: NurseryPalette
    let onToggle: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: NotebookSpacing.xxs) {
                Text(isRevealed ? l10n.homeNightHideAction : l10n.homeNightShowAllAction)
                    .font(.subheadline.weight(.medium))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: isRevealed ? "chevron.up" : "chevron.down")
                    .calmCaption(weight: .semibold)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(palette.secondaryText)
            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(l10n.homeNightLinkValue(isRevealed: isRevealed))
        .accessibilityIdentifier("home.night.showAll")
        .opacity(isUnderPill ? 0 : 1).disabled(isUnderPill).accessibilityHidden(isUnderPill)
        .animation(.easeOut(duration: 0.16), value: isUnderPill)
        .animation(nil, value: isRevealed)  // It takes its new place at once and never slides (`FD #32` Q18).
        .frame(maxWidth: .infinity, alignment: HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize) ? .center : .leading)
    }
}

/// The calm, empty space between Danas and `Poslednji zapisi` on the Day first screen (bedside spec §3, D13).
/// It leaves the `Poslednji zapisi` heading peeking just above the pinned pads and never goes below zero,
/// so small screens and large text simply scroll.
enum HomeBedsideCalmSpace {
    static let contentSpace = "home.bedside.content"
    /// How much of the `Poslednji zapisi` heading shows above the pads.
    static let headingPeek: CGFloat = NotebookSpacing.minHitTarget

    static func height(visibleHeight: CGFloat, danasMaxY: CGFloat, stackSpacing: CGFloat) -> CGFloat {
        guard visibleHeight > 0, danasMaxY > 0 else { return 0 }
        return max(0, (visibleHeight - danasMaxY - stackSpacing - headingPeek).rounded(.down))
    }
}

/// Where the confirmation pill rests on Home (`FD #32` Q3): it never covers readable text.
enum HomePillRest: Equatable {
    /// Home has nothing under the pill to protect (other tabs, the bare Night Home, the empty Home).
    case unmanaged
    /// The calm space has room: the pill rests this far above the pads, just over the `Poslednji zapisi` heading.
    case lifted(CGFloat)
    /// No free room (scrolled, small screen, morning bubble, large text): the pill sits on a paper strip.
    case backed
}

struct HomePillRestKey: PreferenceKey {
    static let defaultValue: HomePillRest = .unmanaged
    static func reduce(value: inout HomePillRest, nextValue: () -> HomePillRest) {
        let next = nextValue()
        if next != .unmanaged { value = next }
    }
}

enum HomePillRoom {
    /// The pill's own height plus breathing room above and below it.
    static let needed: CGFloat = 52 + 2 * NotebookSpacing.sm

    /// `gap` is the free space between Danas and the entries; `entriesTop` is where the entries start,
    /// measured from the top of the visible area, whose height is `visibleHeight`.
    static func rest(gap: CGFloat, entriesTop: CGFloat, visibleHeight: CGFloat) -> HomePillRest {
        guard visibleHeight > 0 else { return .unmanaged }
        let headingPeeks = entriesTop > 0 && entriesTop < visibleHeight
        guard gap >= needed, headingPeeks else { return .backed }
        return .lifted((visibleHeight - entriesTop).rounded(.up))
    }
}

/// The paper strip behind the pill when Home has no free room for it: it joins the pads' own background.
struct HomePillPaperBacking: ViewModifier {
    let isOn: Bool
    let isVisible: Bool
    let palette: NurseryPalette

    func body(content: Content) -> some View {
        content
            .padding(.vertical, isOn ? NotebookSpacing.sm : 0)
            .frame(maxWidth: .infinity)
            .background {
                if isOn {
                    palette.background.overlay(alignment: .top) { NotebookHairlineDivider(palette: palette) }
                        .opacity(isVisible ? 1 : 0).accessibilityHidden(true)
                }
            }
    }
}

extension View {
    /// Reports the lower edge in the scrolling content of Home.
    func homeContentMaxY(_ action: @escaping (CGFloat) -> Void) -> some View {
        onGeometryChange(
            for: CGFloat.self, of: { $0.frame(in: .named(HomeBedsideCalmSpace.contentSpace)).maxY }, action: action)
    }

    /// Reports where the entries start: `x` in the scrolling content, `y` in the visible area; `nil` when gone.
    func homeEntriesTop(_ action: @escaping (CGPoint?) -> Void) -> some View {
        onGeometryChange(for: CGPoint.self) { proxy in
            CGPoint(
                x: proxy.frame(in: .named(HomeBedsideCalmSpace.contentSpace)).minY,
                y: proxy.frame(in: .scrollView).minY)
        } action: {
            action($0)
        }
        .onDisappear { action(nil) }
    }
}

/// Home companions below the entries (moved out of `HomeView` to keep it within its line budget): the Zajedno hug
/// row, `Dnevna nega i vreme na stomaku`, and the feedback or backup card. On the bare Night Home they show only
/// after `Prikaži sve`.
struct HomeCompanionSections: View {
    let store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    @Binding var isOptionalCareExpanded: Bool
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onDuplicateCareItem: (CareItem) -> Void
    let onCustomCareLog: (CareItem) -> Void
    let onCustomTummyTime: () -> Void

    private var l10n: L10n { store.l10n }

    var body: some View {
        if store.isZajednoSharingWithPartner {
            ZajednoSendHugRow(store: store, palette: palette)
        }
        DisclosureGroup(isExpanded: $isOptionalCareExpanded) {
            HomeOptionalCareSection(
                store: store, palette: palette, now: now, timeZone: timeZone, locale: locale,
                onOpenCareManagement: { onOpenUtility(.careManagement) },
                onDuplicateCareItem: onDuplicateCareItem, onCustomCareLog: onCustomCareLog,
                onCustomTummyTime: onCustomTummyTime
            )
            .padding(.top, NotebookSpacing.xs)
        } label: {
            Text(l10n.homeOptionalCareToggleTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(.horizontal, NotebookSpacing.sm)
        .padding(.vertical, NotebookSpacing.xs)
        .notebookLedgerSurface(palette: palette)
        .motion(.select, value: isOptionalCareExpanded)
        .accessibilityIdentifier("home.optionalCare.toggle")

        if store.shouldShowHomeFeedbackCard(at: now) {
            HomeFeedbackPromptCard(
                l10n: l10n, palette: palette,
                onShareThought: {
                    Task { await store.dismissHomeFeedbackPrompt() }
                    onOpenUtility(.feedback)
                },
                onDismiss: { Task { await store.dismissHomeFeedbackPrompt() } }
            )
        } else if store.shouldShowHomeBackupReminderCard(at: now) {
            HomeBackupReminderCard(
                l10n: l10n, palette: palette,
                lastBackupExportedAtUtc: store.preferences.lastBackupExportedAtUtc,
                timeZone: timeZone,
                onPrepareBackup: { onOpenUtility(.backupImport) },
                onDismiss: { Task { await store.dismissHomeBackupReminder() } }
            )
        }
    }
}

extension HomeView {
    var headerTitle: String {
        let nick = (store.babyProfile.nickname ?? store.preferences.optionalBabyNickname)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (nick?.isEmpty == false ? nick : nil) ?? store.l10n.appName
    }

    func ageChipLabel(now: Date, timeZone: TimeZone, locale: AppLocale) -> String? {
        store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatWorldDayLabel(birthDateIso: $0, now: now, timeZone: timeZone, locale: locale)
        }
    }
}

extension AppStore {
    /// The entry behind the live pill, if it was just saved.
    var recentlyCreatedEvent: BabyEvent? {
        if case .created(let event) = undoBanner { return event }
        return nil
    }
}

private struct HomeAppearStaggerModifier: ViewModifier {
    @Environment(\.prefersStillness) private var reduceMotion
    @Environment(\.motionClock) private var clock
    let index: Int
    let isVisible: Bool

    func body(content: Content) -> some View {
        let resolved = MotionResolver.resolve(.appear, reduceMotion: reduceMotion, clock: clock)
        let delay = resolved.staggerDelay(forIndex: index)
        let animation = resolved.animation.map { delay > 0 ? $0.delay(delay) : $0 }
        // The first block stands on the painted shore, so it only fades in and the painting stays still.
        content.opacity(isVisible ? 1 : 0).offset(y: isVisible || reduceMotion || index == 0 ? 0 : 10)
            .animation(animation, value: isVisible)
    }
}

extension View {
    func homeAppearStagger(index: Int, isVisible: Bool) -> some View {
        modifier(HomeAppearStaggerModifier(index: index, isVisible: isVisible))
    }
}
