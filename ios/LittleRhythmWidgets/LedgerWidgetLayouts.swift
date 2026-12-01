import RhythmSharedBridge
import SwiftUI
import WidgetKit

/// "Od hranjenja" title, the big number and the feed clock, read as one VoiceOver element.
struct LedgerHeroBlock: View {
    let hero: LedgerWidgetHero
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle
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
        .accessibilityLabel(hero.accessibilityLabel(locale: text.locale))
    }
}

/// Title row with the hedgehog tucked into the top-trailing corner.
struct LedgerHeroHeader: View {
    let title: String
    let style: LedgerWidgetStyle
    let mascotSize: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(style.secondaryText)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            if let art = style.presentation.mascot {
                LedgerMascotImage(art: art)
                    .frame(width: mascotSize, height: mascotSize)
                    .padding(.top, -6)
                    .padding(.trailing, -6)
            }
        }
    }
}

/// Small: "Od hranjenja" + hedgehog + the last diaper and sleep (Spec §6.6).
struct LedgerSmallView: View {
    let projection: WidgetProjection
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LedgerHeroHeader(title: LedgerWidgetHero.title(locale: text.locale), style: style, mascotSize: 46)
            Spacer(minLength: 2)
            LedgerHeroBlock(hero: text.hero(projection), text: text, style: style)
            Spacer(minLength: 6)
            VStack(spacing: 3) {
                ForEach([LedgerWidgetCategory.diaper, .sleep], id: \.self) { category in
                    LedgerFactRow(
                        category: category,
                        label: text.label(category),
                        value: text.stamp(category == .diaper ? projection.lastDiaperUtc : sleepEnd),
                        style: style
                    )
                }
            }
        }
    }

    private var sleepEnd: Date? {
        projection.lastCompletedSleepEndUtc ?? projection.lastCompletedSleepStartUtc
    }
}

/// Medium: the hero on the left, three soft tiles (feed, diaper, sleep) on the right.
struct LedgerMediumView: View {
    let projection: WidgetProjection
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                LedgerHeroHeader(title: LedgerWidgetHero.title(locale: text.locale), style: style, mascotSize: 52)
                Spacer(minLength: 2)
                LedgerHeroBlock(
                    hero: text.hero(projection),
                    text: text,
                    style: style,
                    numberFont: .system(.largeTitle, design: .rounded, weight: .bold)
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            VStack(spacing: 6) {
                ForEach([LedgerWidgetCategory.feed, .diaper, .sleep], id: \.self) { category in
                    LedgerFactRow(
                        category: category,
                        label: text.label(category),
                        value: text.value(category, projection),
                        style: style,
                        font: .caption
                    )
                    .padding(.horizontal, 8)
                    .frame(maxHeight: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(style.tile(category))
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// StandBy (incl. night red mode): large bold numbers, no hedgehog, labels on every fact.
struct LedgerStandByView: View {
    let projection: WidgetProjection
    let text: LedgerWidgetText
    let style: LedgerWidgetStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: LedgerWidgetCategory.feed.symbolName)
                    .accessibilityHidden(true)
                Text(LedgerWidgetHero.title(locale: text.locale))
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
                numberFont: .system(size: 46, weight: .bold, design: .rounded),
                detailFont: .headline
            )
            Spacer(minLength: 4)
            LedgerFactRow(
                category: .diaper,
                label: text.label(.diaper),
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
                mascotSize: isSmall ? 46 : 52
            )
            Spacer(minLength: 2)
            Text(text.pick("Uključi vidžet u Podešavanjima", "Enable widget in Settings"))
                .font(isSmall ? .caption : .subheadline)
                .foregroundStyle(style.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
