import RhythmSharedBridge
import SwiftUI
import WidgetKit

/// "Od hranjenja" title, the big number and the feed clock, read as one VoiceOver element.
struct LedgerHeroBlock: View {
    let hero: LedgerWidgetHero
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle
    var isStale: Bool = false
    var numberFont: Font = .system(.title, design: .rounded, weight: .bold)
    var detailFont: Font = .caption

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            if let elapsed = hero.elapsedText {
                Text(elapsed)
                    .font(numberFont)
                    .monospacedDigit()
                    .foregroundStyle(style.ink(.feed))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .widgetAccentable()
                Text(hero.detailText)
                    .font(detailFont.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(style.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text(hero.detailText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(style.primaryText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hero.accessibilityLabel(locale: text.locale, isStale: isStale))
    }
}

/// Title row with the hedgehog tucked into the top-trailing corner.
struct LedgerHeroHeader: View {
    let title: String
    let style: LedgerWidgetStyle
    let mascotSize: CGFloat
    var pose: LedgerWidgetMascotPose = .idle
    var isStale: Bool = false
    var hugAccessibilityLabel: String?
    /// The hero block already speaks "Od hranjenja"; the disabled card's title is spoken.
    var hidesTitleFromVoiceOver = true

    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(style.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityHidden(hidesTitleFromVoiceOver)
            Spacer(minLength: 0)
            if let art = style.presentation.mascot {
                LedgerMascotImage(art: art, pose: pose, isStale: isStale)
                    .frame(width: mascotSize, height: mascotSize)
                    .padding(.top, -6)
                    .padding(.trailing, -6)
            }
        }
        .accessibilityElement(children: hugAccessibilityLabel == nil ? .contain : .combine)
        .accessibilityLabel(hugAccessibilityLabel ?? "")
    }
}

/// Small: "Od hranjenja" + hedgehog + a 1-tap Hranjenje pad; while a sleep runs,
/// "Spava 0:42 · od 13:20" + Završi san (Spec §6.6, `ADR-036`).
struct LedgerSmallView: View {
    let projection: WidgetProjection
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        let stale = text.isStale(projection)
        let freshness = text.freshness(projection)
        let running = text.sleepRunning(projection)
        let pose = text.mascotPose(projection)
        let hugText = text.hugIndicator(projection)
        VStack(alignment: .leading, spacing: 0) {
            LedgerHeroHeader(
                title: running == nil ? text.heroTitle(projection) : text.label(.sleep),
                style: style,
                mascotSize: running == nil ? 32 : 24,
                pose: pose,
                isStale: stale,
                hugAccessibilityLabel: hugText
            )
            Spacer(minLength: 2)
            if let running {
                LedgerSleepRunningBlock(running: running, style: style)
            } else {
                LedgerHeroBlock(
                    hero: text.hero(projection),
                    text: text,
                    style: style,
                    isStale: stale,
                    numberFont: .system(.title2, design: .rounded, weight: .bold)
                )
            }
            if let freshness {
                Text(freshness.label(now: text.now, timeZone: text.timeZone, locale: text.locale))
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(style.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 2)
            }
            Spacer(minLength: 4)
            LedgerPadButton(pad: running == nil ? .feed : .endSleep, text: text, style: style)
        }
    }
}

/// Medium: the hero (or the running sleep) on top, then today's 3 counts over 3 pads.
struct LedgerMediumView: View {
    let projection: WidgetProjection
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        let stale = text.isStale(projection)
        let freshness = text.freshness(projection)
        let running = text.sleepRunning(projection)
        let today = text.today(projection)
        let pose = text.mascotPose(projection)
        let hugText = text.hugIndicator(projection)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    if let running {
                        LedgerSleepRunningBlock(running: running, style: style)
                    } else {
                        LedgerMediumHero(
                            hero: text.hero(projection),
                            text: text,
                            style: style,
                            isStale: stale
                        )
                    }
                    if freshness != nil || hugText != nil {
                        HStack(spacing: 6) {
                            if let freshness {
                                Text(freshness.label(now: text.now, timeZone: text.timeZone, locale: text.locale))
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(style.secondaryText)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            if let hugText {
                                Label(hugText, systemImage: "heart.fill")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(style.ink(.feed))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
                if let art = style.presentation.mascot {
                    LedgerMascotImage(art: art, pose: pose, isStale: stale)
                        .frame(width: 34, height: 34)
                        .padding(.top, -4)
                        .padding(.trailing, -4)
                }
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 6) {
                LedgerCountPadColumn(
                    category: .feed, value: today?.feedText() ?? LedgerWidgetStamp.empty,
                    pad: .feed, text: text, style: style
                )
                LedgerCountPadColumn(
                    category: .diaper, value: today?.diaperText() ?? LedgerWidgetStamp.empty,
                    pad: .diaper, text: text, style: style
                )
                LedgerCountPadColumn(
                    category: .sleep, value: today?.sleepText() ?? LedgerWidgetStamp.empty,
                    pad: .sleep(isRunning: running != nil), text: text, style: style
                )
            }
        }
    }
}

/// "Od hranjenja" over one line of "1 h 20 min · u 13:20", read as one VoiceOver element.
private struct LedgerMediumHero: View {
    let hero: LedgerWidgetHero
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle
    var isStale: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(LedgerWidgetHero.title(locale: text.locale, isStale: isStale))
                .font(.caption.weight(.semibold))
                .foregroundStyle(style.secondaryText)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if let elapsed = hero.elapsedText {
                    Text(elapsed)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .foregroundStyle(style.ink(.feed))
                        .widgetAccentable()
                }
                Text(hero.detailText)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(hero.elapsedText == nil ? style.primaryText : style.secondaryText)
            }
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hero.accessibilityLabel(locale: text.locale, isStale: isStale))
    }
}

/// StandBy (incl. night red mode): large bold numbers, no hedgehog, labels on every fact.
struct LedgerStandByView: View {
    let projection: WidgetProjection
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        let stale = text.isStale(projection)
        let freshness = text.freshness(projection)
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: LedgerWidgetCategory.feed.symbolName)
                    .symbolRenderingMode(.hierarchical)
                    .accessibilityHidden(true)
                Text(text.heroTitle(projection))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityHidden(true)
            }
            .font(.headline)
            .foregroundStyle(style.secondaryText)

            LedgerHeroBlock(
                hero: text.hero(projection),
                text: text,
                style: style,
                isStale: stale,
                numberFont: .system(size: 46, weight: .bold, design: .rounded),
                detailFont: .headline
            )
            if let freshness {
                Text(freshness.label(now: text.now, timeZone: text.timeZone, locale: text.locale))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(style.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            LedgerFactRow(
                category: .diaper,
                text: text,
                value: text.stamp(projection.lastDiaperUtc),
                style: style,
                font: .subheadline.weight(.semibold)
            )
        }
    }
}

/// Shown until the parent turns the widget on in Settings (no projection file yet).
struct LedgerDisabledView: View {
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle
    let isSmall: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LedgerHeroHeader(
                title: text.pick("Poslednji zapisi", "Latest records"),
                style: style,
                mascotSize: isSmall ? 40 : 52,
                hidesTitleFromVoiceOver: false
            )
            Spacer(minLength: 2)
            Text(text.pick("Uključi vidžet u Podešavanjima", "Enable widget in Settings"))
                .font(isSmall ? .caption : .subheadline)
                .foregroundStyle(style.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
