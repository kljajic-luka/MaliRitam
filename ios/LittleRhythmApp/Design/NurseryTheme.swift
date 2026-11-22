import LittleRhythmCore
import SwiftUI

/// Quiet Bedside Notebook visual palette for Day (`Jutarnji lan`) and
/// Night (`Noćni mir`), meeting >= 4.5:1 text and >= 3:1 UI contrast.
public struct NurseryPalette: Sendable {
    public let resolvedTheme: ResolvedTheme
    public let background: Color
    public let surface: Color
    public let elevatedSurface: Color
    public let border: Color
    public let primaryText: Color
    public let secondaryText: Color
    public let accent: Color
    public let feedAccent: Color
    public let diaperAccent: Color
    public let sleepAccent: Color
    public let warningAccent: Color
    public let onAccentText: Color

    // Disciplined data-visualization tones (`Ritam` charts only)
    public let chartDaySleep: Color
    public let chartNightSleep: Color
    public let chartFeedMarker: Color
    public let chartNightBand: Color
    public let chartDiaperWet: Color
    public let chartDiaperDirty: Color

    public var colorScheme: ColorScheme {
        resolvedTheme == .night ? .dark : .light
    }

    public static let day = NurseryPalette(
        resolvedTheme: .day,
        background: Color(hex: 0xF7F4EF),
        surface: Color(hex: 0xFCFBF8),
        elevatedSurface: Color(hex: 0xEFEAE1),
        border: Color(hex: 0xDDD5C7),
        primaryText: Color(hex: 0x212B2A),
        secondaryText: Color(hex: 0x4D615D),
        accent: Color(hex: 0x216052),
        feedAccent: Color(hex: 0x216052),
        diaperAccent: Color(hex: 0x216052),
        sleepAccent: Color(hex: 0x216052),
        warningAccent: Color(hex: 0x9E3B2B),
        onAccentText: Color(hex: 0xFFFFFF),
        chartDaySleep: Color(hex: 0x216052),
        chartNightSleep: Color(hex: 0x3B505C),
        chartFeedMarker: Color(hex: 0xA85832),
        chartNightBand: Color(hex: 0x3B505C, alpha: 0.10),
        chartDiaperWet: Color(hex: 0x216052),
        chartDiaperDirty: Color(hex: 0xA85832)
    )

    public static let night = NurseryPalette(
        resolvedTheme: .night,
        background: Color(hex: 0x121817),
        surface: Color(hex: 0x171F1D),
        elevatedSurface: Color(hex: 0x1E2826),
        border: Color(hex: 0x2B3835),
        primaryText: Color(hex: 0xE6EEE9),
        secondaryText: Color(hex: 0xA1B3AA),
        accent: Color(hex: 0x9FD9C2),
        feedAccent: Color(hex: 0x9FD9C2),
        diaperAccent: Color(hex: 0x9FD9C2),
        sleepAccent: Color(hex: 0x9FD9C2),
        warningAccent: Color(hex: 0xE08A79),
        onAccentText: Color(hex: 0x121817),
        chartDaySleep: Color(hex: 0x9FD9C2),
        chartNightSleep: Color(hex: 0x8BA9BC),
        chartFeedMarker: Color(hex: 0xE29E78),
        chartNightBand: Color(hex: 0x8BA9BC, alpha: 0.12),
        chartDiaperWet: Color(hex: 0x9FD9C2),
        chartDiaperDirty: Color(hex: 0xE29E78)
    )

    public static func palette(for theme: ResolvedTheme) -> NurseryPalette {
        switch theme {
        case .day:
            return .day
        case .night:
            return .night
        }
    }

    public func accent(for kind: EventKind) -> Color {
        switch kind {
        case .feed:
            return feedAccent
        case .diaper:
            return diaperAccent
        case .sleep:
            return sleepAccent
        case .tummyTime:
            return accent
        }
    }
}

/// Strict spacing and hit-target scale (4, 8, 12, 16, 20, 24, 32 pt).
public enum NotebookSpacing {
    public static let xxs: CGFloat = 4
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let screenInset: CGFloat = 20
    public static let lg: CGFloat = 24
    public static let xl: CGFloat = 32

    public static let actionRowMinHeight: CGFloat = 52
    public static let minHitTarget: CGFloat = 44
    public static let surfaceCornerRadius: CGFloat = 16
    public static let controlCornerRadius: CGFloat = 14
    public static let dividerHeight: CGFloat = 1
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Thin 1pt hairline divider separating aligned notebook ledger rows.
public struct NotebookHairlineDivider: View {
    let palette: NurseryPalette

    public init(palette: NurseryPalette) {
        self.palette = palette
    }

    public var body: some View {
        Rectangle()
            .fill(palette.border)
            .frame(height: NotebookSpacing.dividerHeight)
    }
}

/// Shared surface container without internal padding so hairline dividers span edge-to-edge.
public struct NotebookLedgerSurfaceModifier: ViewModifier {
    let palette: NurseryPalette
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var strokeColor: Color? = nil

    public func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(strokeColor ?? palette.border, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// Calm padded surface container.
public struct NurseryCardModifier: ViewModifier {
    let palette: NurseryPalette
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var strokeColor: Color? = nil

    public func body(content: Content) -> some View {
        content
            .padding(NotebookSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(strokeColor ?? palette.border, lineWidth: 1)
            )
    }
}

/// >= 52pt full-width filled primary action row style.
public struct NurseryPrimaryButtonStyle: ButtonStyle {
    let backgroundColor: Color
    let foregroundColor: Color
    var minHeight: CGFloat = NotebookSpacing.actionRowMinHeight
    var borderColor: Color? = nil

    public init(
        backgroundColor: Color,
        foregroundColor: Color,
        minHeight: CGFloat = NotebookSpacing.actionRowMinHeight,
        borderColor: Color? = nil
    ) {
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.minHeight = minHeight
        self.borderColor = borderColor
    }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(
            configuration: configuration,
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            minHeight: minHeight,
            borderColor: borderColor
        )
    }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        let configuration: Configuration
        let backgroundColor: Color
        let foregroundColor: Color
        let minHeight: CGFloat
        let borderColor: Color?

        var body: some View {
            configuration.label
                .font(.headline.weight(.semibold))
                .foregroundStyle(foregroundColor)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(backgroundColor.opacity(configuration.isPressed ? 0.86 : 1.0))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .stroke(borderColor ?? Color.clear, lineWidth: borderColor == nil ? 0 : 1)
                )
                .scaleEffect((!reduceMotion && configuration.isPressed) ? 0.985 : 1.0)
                .contentShape(RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous))
        }
    }
}

/// >= 52pt full-width outlined secondary action row style.
public struct NotebookSecondaryActionRowStyle: ButtonStyle {
    let palette: NurseryPalette
    var minHeight: CGFloat = NotebookSpacing.actionRowMinHeight
    var foregroundColor: Color? = nil
    var borderColor: Color? = nil

    public init(
        palette: NurseryPalette,
        minHeight: CGFloat = NotebookSpacing.actionRowMinHeight,
        foregroundColor: Color? = nil,
        borderColor: Color? = nil
    ) {
        self.palette = palette
        self.minHeight = minHeight
        self.foregroundColor = foregroundColor
        self.borderColor = borderColor
    }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(
            configuration: configuration,
            palette: palette,
            minHeight: minHeight,
            foregroundColor: foregroundColor,
            borderColor: borderColor
        )
    }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        let configuration: Configuration
        let palette: NurseryPalette
        let minHeight: CGFloat
        let foregroundColor: Color?
        let borderColor: Color?

        var body: some View {
            configuration.label
                .font(.headline.weight(.semibold))
                .foregroundStyle(foregroundColor ?? palette.primaryText)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(configuration.isPressed ? palette.elevatedSurface : palette.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .stroke(borderColor ?? palette.border, lineWidth: 1)
                )
                .scaleEffect((!reduceMotion && configuration.isPressed) ? 0.985 : 1.0)
                .contentShape(RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous))
        }
    }
}

/// >= 44pt selection chip style for 3 a.m. one-handed tapping and AX5 reflow.
public struct NurseryChipButtonStyle: ButtonStyle {
    let palette: NurseryPalette
    let isSelected: Bool
    let accent: Color

    public init(palette: NurseryPalette, isSelected: Bool, accent: Color) {
        self.palette = palette
        self.isSelected = isSelected
        self.accent = accent
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(isSelected ? .semibold : .medium))
            .foregroundStyle(isSelected ? palette.onAccentText : palette.primaryText)
            .multilineTextAlignment(.center)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .padding(.horizontal, NotebookSpacing.sm)
            .padding(.vertical, NotebookSpacing.xs)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? accent : palette.elevatedSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? accent : palette.border, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.84 : 1.0)
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Inline validation error banner rendered inside modal capture/edit/settings sheets
/// so validation feedback is never hidden behind an active sheet.
public struct InlineErrorBanner: View {
    let message: String
    let closeTitle: String
    let palette: NurseryPalette
    let onDismiss: () -> Void

    public init(
        message: String,
        closeTitle: String,
        palette: NurseryPalette,
        onDismiss: @escaping () -> Void
    ) {
        self.message = message
        self.closeTitle = closeTitle
        self.palette = palette
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: NotebookSpacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(palette.warningAccent)
            Text(message)
                .font(.footnote)
                .foregroundStyle(palette.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onDismiss) {
                Text(closeTitle)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.warningAccent)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(NotebookSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                .stroke(palette.warningAccent, lineWidth: 1)
        )
    }
}

@ViewBuilder
public func notebookTextField(
    _ placeholder: String,
    text: Binding<String>,
    palette: NurseryPalette,
    axis: Axis = .vertical
) -> some View {
    TextField(
        "",
        text: text,
        prompt: Text(placeholder).foregroundStyle(palette.secondaryText),
        axis: axis
    )
    .lineLimit(1...3)
    .textFieldStyle(.plain)
    .foregroundStyle(palette.primaryText)
    .padding(NotebookSpacing.sm)
    .frame(minHeight: NotebookSpacing.minHitTarget)
    .background(
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(palette.elevatedSurface)
    )
    .overlay(
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .stroke(palette.border, lineWidth: 1)
    )
}

public extension View {
    func nurseryCard(
        palette: NurseryPalette,
        cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius,
        strokeColor: Color? = nil
    ) -> some View {
        modifier(NurseryCardModifier(palette: palette, cornerRadius: cornerRadius, strokeColor: strokeColor))
    }

    func notebookLedgerSurface(
        palette: NurseryPalette,
        cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius,
        strokeColor: Color? = nil
    ) -> some View {
        modifier(NotebookLedgerSurfaceModifier(palette: palette, cornerRadius: cornerRadius, strokeColor: strokeColor))
    }
}

/// Helper formatting rules for notebook presentation.
public enum NotebookFormatting {
    /// Shows relative freshness only for recent entries (< 48h), leaving multi-day gaps
    /// as calm absolute dates (e.g. "18. nov u 22:14") without stale day counters.
    public static func recentRelativeFreshness(
        for event: BabyEvent,
        now: Date,
        locale: AppLocale
    ) -> String? {
        recentRelativeFreshness(for: event.occurredAtUtc, now: now, locale: locale)
    }

    public static func recentRelativeFreshness(
        for date: Date,
        now: Date,
        locale: AppLocale
    ) -> String? {
        let elapsed = now.timeIntervalSince(date)
        guard elapsed >= 0 && elapsed < 48 * 3600 else {
            return nil
        }
        return SerbianFormatter.formatRelativeFreshness(
            from: date,
            to: now,
            locale: locale
        )
    }

    public static func formatObservationTimestamp(
        for date: Date,
        enteredUtcOffsetSeconds: Int? = nil,
        now: Date,
        displayTimeZone: TimeZone,
        locale: AppLocale
    ) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = displayTimeZone

        let clock = SerbianFormatter.formatClock24(date, in: displayTimeZone)
        let eventDayStart = calendar.startOfDay(for: date)
        let nowDayStart = calendar.startOfDay(for: now)
        let dayDiff = calendar.dateComponents([.day], from: eventDayStart, to: nowDayStart).day ?? 0

        let eventComps = calendar.dateComponents([.year, .month, .day], from: date)
        let nowComps = calendar.dateComponents([.year], from: now)

        let monthsSr = ["jan", "feb", "mar", "apr", "maj", "jun", "jul", "avg", "sep", "okt", "nov", "dec"]
        let monthsEn = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

        var base: String
        switch locale {
        case .srLatn:
            if dayDiff == 0 {
                base = "danas u \(clock)"
            } else if dayDiff == 1 {
                base = "juče u \(clock)"
            } else if eventComps.year == nowComps.year, let month = eventComps.month, let day = eventComps.day {
                let mName = monthsSr[max(0, min(11, month - 1))]
                base = "\(day). \(mName) u \(clock)"
            } else if let year = eventComps.year, let month = eventComps.month, let day = eventComps.day {
                base = String(format: "%02d.%02d.%04d. u %@", day, month, year, clock)
            } else {
                base = clock
            }
        case .en:
            if dayDiff == 0 {
                base = "today at \(clock)"
            } else if dayDiff == 1 {
                base = "yesterday at \(clock)"
            } else if eventComps.year == nowComps.year, let month = eventComps.month, let day = eventComps.day {
                let mName = monthsEn[max(0, min(11, month - 1))]
                base = "\(mName) \(day) at \(clock)"
            } else if let year = eventComps.year, let month = eventComps.month, let day = eventComps.day {
                base = String(format: "%04d-%02d-%02d at %@", year, month, day, clock)
            } else {
                base = clock
            }
        }

        if let enteredUtcOffsetSeconds {
            let displayOffset = displayTimeZone.secondsFromGMT(for: date)
            if enteredUtcOffsetSeconds != displayOffset {
                base += " (\(SerbianFormatter.formatUtcOffset(enteredUtcOffsetSeconds)))"
            }
        }
        return base
    }
}

/// Deterministic localization mapping aligned 1:1 with `Localizable.xcstrings`
/// and `COPY_GLOSSARY_SR.md`. Supports instant in-app switching between `sr-Latn` and `en`.
public struct L10n: Sendable {
    public let locale: AppLocale

    public init(locale: AppLocale) {
        self.locale = locale
    }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    // MARK: - Brand, Tabs & Screens

    public var appName: String { pick("Mali Ritam", "Little Rhythm") }
    public var themeDayName: String { pick("Jutarnji lan", "Morning Linen") }
    public var themeNightName: String { pick("Noćni mir", "Night Calm") }
    public var tabHome: String { pick("Početna", "Home") }
    public var tabRhythm: String { pick("Ritam", "Rhythm") }
    public var tabScience: String { pick("Nauka", "Science") }
    public var tabHistory: String { pick("Zapisi", "Log") }
    public var screenHandoffTitle: String { pick("Za smenu", "Shift Handoff") }
    public var screenCheckupTitle: String { pick("Za pregled", "For Checkup") }
    public var screenPostcardTitle: String { pick("Dnevna razglednica", "Daily Postcard") }
    public var screenSettingsTitle: String { pick("Podešavanja", "Settings") }
    public var moreMenuTitle: String { pick("Pregledi", "Views") }

    // MARK: - Onboarding

    public var onboardingCta: String { pick("Počni bez naloga", "Start without an account") }
    public var onboardingSubtitle: String {
        pick("Zapiši samo ono što želiš da zapamtiš.", "Record only what you want to remember.")
    }
    public var onboardingPrivacyDisclosureTitle: String {
        pick("Kako se čuvaju podaci?", "How are records stored?")
    }
    public var onboardingBulletLocalTitle: String {
        pick("Sve ostaje samo na ovom telefonu", "Everything stays on this phone")
    }
    public var onboardingBulletLocalBody: String {
        pick(
            "Podaci se čuvaju lokalno, bez naloga, bez praćenja i bez automatske iCloud ili računarske rezervne kopije.",
            "Records stay stored locally with no account, no analytics, and no automatic cloud or desktop device backup."
        )
    }
    public var onboardingBulletSparseTitle: String {
        pick("Bez pritiska i bez procena", "No pressure and no scoring")
    }
    public var onboardingBulletSparseBody: String {
        pick(
            "Beležiš samo kada ti pomaže. Pauze su u redu, a po potrebi možeš da izvezeš CSV ili JSON kopiju.",
            "Log only when it helps. Gaps are fine, and you can export a CSV or JSON copy whenever you choose."
        )
    }
    public var onboardingThemePreviewLabel: String {
        pick("Izgled za dan i noć", "Day & night look")
    }

    // MARK: - Home & Active Timers

    public var homeLedgerTitle: String { pick("Poslednji zapisi", "Latest records") }
    public var homeLastFeedPrefix: String { pick("Poslednje zabeleženo hranjenje", "Last recorded feed") }
    public var homeLastDiaperPrefix: String { pick("Poslednja zabeležena pelena", "Last recorded diaper") }
    public var homeLastSleepPrefix: String { pick("Poslednje zabeleženo spavanje", "Last recorded sleep") }
    public var homeEmptyFeed: String { pick("Još nema zapisa za hranjenje.", "No feed records yet.") }
    public var homeEmptyDiaper: String { pick("Još nema zapisa za pelenu.", "No diaper records yet.") }
    public var homeEmptySleep: String { pick("Još nema zapisa za spavanje.", "No sleep records yet.") }
    public var feedLastSideMemory: String { pick("Poslednje zabeleženo:", "Last recorded:") }
    public var actionFeed: String { pick("Hranjenje", "Feed") }
    public var actionDiaper: String { pick("Pelena", "Diaper") }
    public var actionSleep: String { pick("Spavanje", "Sleep") }
    public var tummyTimeTitle: String { pick("Vreme na stomaku", "Tummy time") }

    public var sleepInProgressTitle: String { pick("Spavanje je u toku", "Sleep in progress") }
    public var sleepStartedAtPrefix: String { pick("Počelo u", "Started at") }
    public var sleepStopAction: String { pick("Zaustavi tajmer", "Stop timer") }
    public var sleepAdjustStartAction: String { pick("Ispravi vreme", "Adjust time") }
    public var sleepDiscardTimerAction: String { pick("Odbaci tajmer", "Discard timer") }
    public var sleepLongRunningNotice: String {
        pick(
            "Tajmer je još uključen. Možeš da ispraviš vreme ili odbaciš tajmer.",
            "Timer is still running. You can adjust the time or discard the timer."
        )
    }
    public var sleepClockRollbackNotice: String {
        pick(
            "Vreme na uređaju se promenilo od pokretanja tajmera. Proveri ili ispravi početak spavanja.",
            "Device time changed since the timer started. Review or adjust the sleep start time."
        )
    }

    public var feedInProgressTitle: String { pick("Dojenje u toku", "Nursing in progress") }
    public var feedLeftSideButton: String { pick("Leva strana", "Left side") }
    public var feedRightSideButton: String { pick("Desna strana", "Right side") }
    public var feedPauseAction: String { pick("Pauziraj", "Pause") }
    public var feedResumeAction: String { pick("Nastavi", "Resume") }
    public var feedPausedBadge: String { pick("Pauzirano", "Paused") }
    public var feedSaveNursingAction: String { pick("Sačuvaj podoj", "Save nursing") }
    public var feedDiscardTimerAction: String { pick("Odbaci", "Discard") }
    public var feedTotalLabel: String { pick("Ukupno", "Total") }
    public var feedSwitchToSidePrefix: String { pick("Prebaci na:", "Switch to:") }
    public var feedLongRunningNotice: String {
        pick(
            "Tajmer dojenja je još uključen. Proveri ili sačuvaj kada ti odgovara.",
            "Nursing timer is still running. Review or save whenever ready."
        )
    }
    public var feedClockRollbackNotice: String {
        pick(
            "Vreme na uređaju se promenilo od pokretanja tajmera dojenja.",
            "Device time changed since the nursing timer started."
        )
    }

    public var momNoteHeader: String { pick("Mala poruka za tebe", "A quiet note for you") }
    public var dismissAction: String { pick("Sakrij", "Dismiss") }
    public var closeAction: String { pick("Zatvori", "Close") }
    public var saveAction: String { pick("Sačuvaj", "Save") }
    public var cancelAction: String { pick("Otkaži", "Cancel") }
    public var editAction: String { pick("Izmeni", "Edit") }
    public var deleteAction: String { pick("Obriši", "Delete") }

    // MARK: - Nega i terapija, Tummy Time & Brain Micro-Insights

    public var careSectionTitle: String { pick("Nega i terapija", "Care & therapy") }
    public var carePrivacyBadge: String {
        pick("Sačuvano samo na ovom telefonu · Lična evidencija", "Stored only on this phone · Private record")
    }
    public var careDisclaimer: String {
        pick(
            "Tvoja lična beleška — aplikacija ne daje doze niti rasporede.",
            "Your personal note — this app does not provide doses or schedules."
        )
    }
    public var careVerbGiving: String { pick("Zabeleži davanje", "Log given") }
    public var careVerbApplying: String { pick("Zabeleži nanošenje", "Log applied") }
    public var careOptionalAddPrompt: String {
        pick("Nega i terapija · Opciono · Dodaj stavku", "Care & therapy · Optional · Add item")
    }
    public var careManageItems: String { pick("Upravljaj", "Manage") }
    public var careLastEntryPrefix: String { pick("Poslednji unos:", "Last entry:") }
    public var careNoEntriesYet: String { pick("Još nema unosa", "No entries yet") }
    public var careDuplicateConfirmTitle: String {
        pick("Zabeleženo pre manje od 30 minuta", "Recorded less than 30 minutes ago")
    }
    public var careDuplicateConfirmBody: String {
        pick(
            "Ova stavka već ima unos u poslednjih 30 minuta. Da li želiš svejedno da zabeležiš još jedan?",
            "This item already has an entry within the last 30 minutes. Log another one anyway?"
        )
    }
    public var careDuplicateConfirmAction: String { pick("Svejedno zabeleži", "Log anyway") }
    public var careCustomTimeTitle: String { pick("Zabeleži u drugo vreme", "Log at another time") }
    public var careCaregiverOptionalTitle: String { pick("Ko beleži (opciono)", "Logged by (optional)") }

    public var tummyTimeOptionalLabel: String { pick("Opciona nega i pokret", "Optional care & movement") }
    public var tummyTimeQuickAdd: String { "+3 min" }
    public var tummyTimeTodayPrefix: String { pick("Zabeleženo danas:", "Recorded today:") }
    public var tummyTimeCustomTitle: String { pick("Vreme na stomaku", "Tummy time") }
    public var tummyTimeMinutesLabel: String { pick("Trajanje u minutima", "Duration in minutes") }

    public var brainInsightSectionTitle: String {
        pick("Šta bebin mozak radi sada", "What baby's brain is doing now")
    }
    public var brainInsightNextAction: String { pick("Sledeća", "Next") }
    public var brainInsightReadMoreAction: String { pick("Pročitaj u Nauka", "Read in Science") }

    // MARK: - Rhythm & Science Shared Labels

    public var rhythmClockTitle: String { pick("24-časovni sat ritma", "24-hour rhythm clock") }
    public var rhythmDisclaimer: String {
        pick(
            "Prikaz sadrži samo zabeležene unose. Dani bez zapisa ne znače da se događaj nije desio.",
            "This view shows recorded entries only. Days without entries do not mean nothing occurred."
        )
    }
    public var scienceHeaderTitle: String { pick("Nauka koja donosi mir", "Science that brings calm") }
    public var scienceDecoderTitle: String { pick("Da li je ovo normalno?", "Is this normal?") }
    public var scienceDisclaimer: String {
        pick(
            "Opšte naučne informacije o ranom razvoju — nisu zamena za savet pedijatra.",
            "General developmental science — not a substitute for pediatric advice."
        )
    }

    // MARK: - Universal 1-Tap Undo

    public var undoCreatedBannerText: String { pick("Sačuvano", "Saved") }
    public var undoCreatedAction: String { pick("Poništi", "Undo") }
    public var undoDeletedBannerText: String { pick("Zapis je obrisan", "Entry deleted") }
    public var careDeletedBannerText: String { pick("Unos nege je obrisan", "Care entry deleted") }
    public var undoDeletedAction: String { pick("Vrati", "Undo") }
    public var undoCreatedVoiceOverAnnouncement: String { pick("Unos je poništen", "Entry undone") }
    public var undoDeletedVoiceOverAnnouncement: String { pick("Zapis je vraćen", "Entry restored") }

    public var undoBannerText: String { undoDeletedBannerText }
    public var undoAction: String { undoDeletedAction }

    public func undoBannerTitle(for state: UndoBannerState) -> String {
        switch state {
        case .created, .careCreated:
            return undoCreatedBannerText
        case .deleted:
            return undoDeletedBannerText
        case .careDeleted:
            return careDeletedBannerText
        }
    }

    public func undoBannerActionTitle(for state: UndoBannerState) -> String {
        switch state {
        case .created, .careCreated:
            return undoCreatedAction
        case .deleted, .careDeleted:
            return undoDeletedAction
        }
    }

    // MARK: - Capture & Edit

    public var recordNowAction: String { pick("Zabeleži sada", "Record now") }
    public var enterEarlierTimeAction: String { pick("Unesi ranije vreme", "Enter earlier time") }
    public var timeSectionTitle: String { pick("Vreme", "Time") }
    public var offsetNow: String { pick("Sada", "Now") }
    public var offset5m: String { pick("Pre 5 min", "5m ago") }
    public var offset10m: String { pick("Pre 10 min", "10m ago") }
    public var offset15m: String { pick("Pre 15 min", "15m ago") }
    public var offset30m: String { pick("Pre 30 min", "30m ago") }
    public var offsetCustom: String { pick("Drugo vreme", "Custom") }
    public var optionalDetailsNote: String {
        pick("Svi detalji ispod su opcioni.", "All details below are optional.")
    }

    public var feedModeQuick: String { pick("Brzi unos", "Quick log") }
    public var feedModeTimer: String { pick("Tajmer dojenja", "Nursing timer") }
    public var feedMethodTitle: String { pick("Način (opciono)", "Method (optional)") }
    public var feedMethodBreast: String { pick("Dojenje", "Breast") }
    public var feedMethodBottle: String { pick("Flašica", "Bottle") }
    public var feedBottleContentTitle: String { pick("Sadržaj flašice (opciono)", "Bottle contents (optional)") }
    public var feedBottleBreastMilk: String { pick("Izdojeno mleko", "Expressed milk") }
    public var feedBottleFormula: String { pick("Adaptirana formula", "Formula") }
    public var feedSideTitle: String { pick("Strana (opciono)", "Side (optional)") }
    public var sideLeft: String { pick("Leva", "Left") }
    public var sideRight: String { pick("Desna", "Right") }
    public var sideBoth: String { pick("Obe", "Both") }
    public var feedManualDurationsTitle: String {
        pick("Trajanje po strani (opciono)", "Duration per side (optional)")
    }
    public var feedVolumeTitle: String { pick("Količina u ml (opciono)", "Volume in ml (optional)") }
    public var feedVolumeUnspecified: String { pick("Bez unosa ml", "No ml") }

    public func feedVolumeUnitTitle(unit: VolumeUnit) -> String {
        switch unit {
        case .ml:
            return feedVolumeTitle
        case .oz:
            return pick("Količina u oz (opciono)", "Volume in oz (optional)")
        }
    }

    public func feedVolumeUnspecified(unit: VolumeUnit) -> String {
        switch unit {
        case .ml:
            return feedVolumeUnspecified
        case .oz:
            return pick("Bez unosa oz", "No oz")
        }
    }

    public var noteOptionalTitle: String {
        pick("Beleška (opciono, do 160 znakova)", "Note (optional, up to 160 chars)")
    }
    public var notePlaceholder: String { pick("Kratka beleška...", "Short note...") }

    public var diaperTypeTitle: String { pick("Stanje pelene (opciono)", "Diaper state (optional)") }
    public var diaperWet: String { pick("Mokra", "Wet") }
    public var diaperDirty: String { pick("Prljava", "Dirty") }
    public var diaperBoth: String { pick("Oba", "Both") }
    public var diaperUnspecifiedSave: String {
        pick("Zabeleži sada (bez detalja)", "Record now (no details)")
    }
    public var stoolNoteTitle: String {
        pick("Izgled stolice (opciono, za Prljava ili Oba)", "Stool appearance (optional, for Dirty or Both)")
    }

    public var sleepModeTimer: String { pick("Pokreni tajmer", "Start timer") }
    public var sleepModeCompleted: String { pick("Unesi vreme spavanja", "Enter sleep time") }
    public var sleepStartLabel: String { pick("Početak", "Start") }
    public var sleepEndLabel: String { pick("Kraj", "End") }
    public var sleepEditActiveTitle: String { pick("Uredi aktivno spavanje", "Edit active sleep") }
    public var sleepStartButton: String { pick("Pokreni tajmer", "Start timer") }
    public var sleepSaveCompletedButton: String { pick("Sačuvaj spavanje", "Save sleep") }
    public var sleepUpdateStartButton: String { pick("Sačuvaj početak", "Save start time") }
    public var sleepTagsTitle: String { pick("Okolnosti spavanja (opciono)", "Sleep context (optional)") }
    public var sleepTagCrib: String { pick("Krevetac", "Crib") }
    public var sleepTagContact: String { pick("Naručje", "Contact") }
    public var sleepTagStroller: String { pick("Kolica", "Stroller") }
    public var sleepTagActive: String { pick("Aktivan san", "Active sleep") }
    public var editTitle: String { pick("Izmeni zapis", "Edit entry") }

    public func sleepTagTitle(_ tag: SleepTag) -> String {
        switch tag {
        case .crib: return sleepTagCrib
        case .contact: return sleepTagContact
        case .stroller: return sleepTagStroller
        case .activeTwitchy: return sleepTagActive
        }
    }

    public func careActionButtonTitle(_ verb: CareActionVerb) -> String {
        switch verb {
        case .giving: return careVerbGiving
        case .applying: return careVerbApplying
        }
    }

    public func sideName(_ side: BreastSide) -> String {
        switch side {
        case .left: return pick("leva", "left")
        case .right: return pick("desna", "right")
        case .both: return pick("obe", "both")
        }
    }

    // MARK: - History

    public var filterAll: String { pick("Sve", "All") }
    public var historyEmpty: String {
        pick(
            "Još nema sačuvanih zapisa. Dodaj prvi kada ti zatreba.",
            "No saved records yet. Add one whenever it helps."
        )
    }
    public var historyEmptyFiltered: String {
        pick("Nema zapisa u ovoj kategoriji.", "No records in this category.")
    }

    // MARK: - Shift Handoff ("Za smenu")

    public var handoffNoRecord: String { pick("Nema zapisa", "No record yet") }
    public var handoffDisclaimer: String {
        pick(
            "Ovo su samo zabeleženi unosi, ne ceo pregled dana.",
            "These are recorded observations only, not a complete daily record."
        )
    }
    public var handoffRecentTitle: String {
        pick("Poslednji unosi (do 3 u poslednja 24 sata)", "Recent entries (up to 3 in last 24h)")
    }
    public var handoffNoRecent24h: String {
        pick("Nema zabeleženih unosa u poslednja 24 sata.", "No entries recorded in the last 24 hours.")
    }
    public var handoffIncludeNicknameLabel: String {
        pick("Uključi nadimak bebe u tekst za deljenje", "Include baby nickname in shared text")
    }
    public var handoffShareAction: String { pick("Podeli tekst za smenu", "Share handoff text") }

    // MARK: - Checkup ("Za pregled")

    public var checkupRange24h: String { pick("Poslednja 24 sata", "Last 24 hours") }
    public var checkupRange3d: String { pick("Poslednja 3 dana", "Last 3 days") }
    public var checkupDisclaimer: String {
        pick(
            "Prikaz sadrži samo ono što je zabeleženo.",
            "This view shows only what was recorded."
        )
    }
    public var checkupEmpty: String {
        pick(
            "Nema zabeleženih unosa u izabranom periodu.",
            "No entries recorded in the selected period."
        )
    }
    public var checkupExportCsvAction: String { pick("Pripremi CSV za pregled", "Prepare CSV for checkup") }

    // MARK: - Settings ("Podešavanja")

    public var settingsAppearanceSection: String { pick("Izgled i ritam noći", "Appearance & night calm") }
    public var settingsThemeLabel: String { pick("Tema", "Theme") }
    public var settingsThemeSystem: String { pick("Sistem", "System") }
    public var settingsAutoNightHours: String {
        pick("Automatski noćni mir (21:00–06:29)", "Auto Night Calm (21:00–06:29)")
    }
    public var settingsLanguageSection: String { pick("Jezik", "Language") }
    public var settingsLanguageLabel: String { pick("Jezik prikaza", "Display language") }
    public var settingsComfortSection: String { pick("Udobnost i privatnost", "Comfort & privacy") }
    public var settingsHapticsToggle: String { pick("Taktilni odziv (CoreHaptics)", "Tactile feedback (CoreHaptics)") }
    public var settingsMomNotesToggle: String { pick("Nežne poruke podrške za mamu", "Gentle support notes for mom") }
    public var settingsLiveActivityToggle: String {
        pick("Tajmer spavanja na zaključanom ekranu", "Lock Screen sleep timer")
    }
    public var settingsLiveActivityCaption: String {
        pick(
            "Opciona aktivnost uživo prikazuje samo neutralni tekst „Spavanje · od HH:mm“, bez imena bebe i detalja hranjenja ili pelena.",
            "Optional Live Activity displays only neutral text \"Sleep · since HH:mm\", without baby nickname or feed/diaper details."
        )
    }
    public var settingsNicknameLabel: String { pick("Opcioni nadimak bebe (do 32 znaka)", "Optional baby nickname (up to 32 chars)") }
    public var settingsNicknamePlaceholder: String { pick("Npr. Sunce", "e.g. Little Star") }
    public var settingsExportSection: String { pick("Izvoz i sigurnost podataka", "Export & data safety") }
    public var settingsExportCsvButton: String { pick("Izvezi sve zapise kao CSV", "Export all records as CSV") }
    public var settingsExportReadyTitle: String { pick("CSV datoteka je spremna", "CSV file is ready") }
    public var settingsShareCsvButton: String { pick("Podeli ili sačuvaj CSV", "Share or save CSV") }
    public var settingsCsvWarning: String {
        pick(
            "Podaci su isključeni iz iCloud i računarske rezervne kopije. Ako izgubiš telefon bez rezervne kopije ili CSV izvoza, zapisi se ne mogu vratiti.",
            "Records are excluded from iCloud and desktop device backups. If you lose your phone without a backup or CSV export, records cannot be recovered."
        )
    }
    public var healthDisclaimer: String {
        pick(
            "Aplikacija čuva zapise, ali ne procenjuje zdravlje bebe. Ako te nešto brine, obrati se pedijatru ili patronažnoj sestri.",
            "This app stores your notes and does not evaluate your baby's health. If anything concerns you, contact a pediatrician or visiting nurse."
        )
    }
    public var settingsDangerSection: String { pick("Brisanje lokalnih podataka", "Local data removal") }
    public var settingsEraseButton: String { pick("Obriši sve podatke", "Erase all data") }
    public var settingsEraseConfirmTitle: String {
        pick("Obrisati sve lokalne zapise?", "Erase all local records?")
    }
    public var settingsEraseConfirmBody: String {
        pick(
            "Ova radnja trajno briše sve zabeležene unose, aktivni tajmer, podešavanja i privremene CSV datoteke sa ovog telefona.",
            "This permanently removes all logged entries, any running timer, preferences, and temporary CSV files from this phone."
        )
    }
    public var settingsEraseConfirmAction: String { pick("Trajno obriši sve", "Permanently erase all") }

    // MARK: - Privacy Shield & Errors

    public var privacyShieldSubtitle: String {
        pick("Lokalni zapisi su zaštićeni", "Local records are protected")
    }

    public func errorMessage(for error: Error) -> String {
        if let validation = error as? ValidationError {
            switch validation {
            case .futureTimestamp:
                return pick(
                    "Izabrano vreme je previše unapred u odnosu na sat uređaja.",
                    "Selected time is too far ahead of the device clock."
                )
            case .sleepEndBeforeOrEqualStart:
                return pick(
                    "Kraj spavanja mora biti posle početka spavanja.",
                    "Sleep end time must be after the start time."
                )
            case .sleepDurationExceedsMaximum(let maxHours):
                let formattedHours = SerbianFormatter.formatHoursCount(maxHours, locale: locale)
                return pick(
                    "Trajanje spavanja u jednom zapisu može biti najviše \(formattedHours).",
                    "A single sleep entry can be at most \(formattedHours)."
                )
            case .invalidVolumeMl(let min, let max):
                return pick(
                    "Količina u ml mora biti između \(min) i \(max).",
                    "Volume in ml must be between \(min) and \(max)."
                )
            case .breastSideRequiresBreastFeed:
                return pick(
                    "Strana dojenja važi samo kada je izabrano dojenje.",
                    "Breast side applies only when breastfeed is selected."
                )
            case .volumeRequiresBottleFeed:
                return pick(
                    "Količina u ml važi samo za flašicu.",
                    "Volume in ml applies only to bottle feeds."
                )
            case .invalidTimeZone:
                return pick(
                    "Vremenska zona uređaja nije prepoznata.",
                    "Device time zone could not be recognized."
                )
            case .duplicateSubmission:
                return pick(
                    "Isti unos je upravo sačuvan.",
                    "The same entry was just saved."
                )
            case .invalidNicknameLength(let max):
                return pick(
                    "Nadimak može imati najviše \(max) znakova.",
                    "Nickname can be at most \(max) characters."
                )
            case .invalidFeedDurationSeconds(let min, let max):
                let maxMins = max / 60
                return pick(
                    "Trajanje podoja mora biti između \(min) i \(maxMins) min.",
                    "Nursing duration must be between \(min) and \(maxMins) min."
                )
            case .feedEndBeforeStart:
                return pick(
                    "Kraj hranjenja ne može biti pre početka.",
                    "Feed end time cannot be before start time."
                )
            case .feedDurationRequiresBreastFeed:
                return pick(
                    "Trajanje po strani važi samo kada je izabrano dojenje.",
                    "Side duration applies only when breastfeeding is selected."
                )
            case .bottleContentRequiresBottleFeed:
                return pick(
                    "Vrsta mleka važi samo za flašicu.",
                    "Bottle contents apply only to bottle feeds."
                )
            case .stoolNoteRequiresDirtyOrBoth:
                return pick(
                    "Opis stolice može da se sačuva samo uz prljavu ili kombinovanu pelenu.",
                    "Stool appearance applies only when diaper is dirty or both."
                )
            case .invalidTummyTimeDurationMinutes(let min, let max):
                return pick(
                    "Vreme na stomaku mora biti između \(min) i \(max) min.",
                    "Tummy time must be between \(min) and \(max) min."
                )
            case .noteTooLong(let max):
                return pick(
                    "Beleška može imati najviše \(max) znakova.",
                    "Note can be at most \(max) characters."
                )
            case .invalidBirthDateIso:
                return pick(
                    "Datum rođenja nije u ispravnom obliku ili je u budućnosti.",
                    "Birth date must be valid and not in the future."
                )
            }
        }
        if let careValidation = error as? CareValidationError {
            switch careValidation {
            case .emptyItemName:
                return pick(
                    "Naziv stavke ne može biti prazan.",
                    "Item name cannot be empty."
                )
            case .itemNameTooLong(let max):
                return pick(
                    "Naziv stavke može imati najviše \(max) znakova.",
                    "Item name can be at most \(max) characters."
                )
            case .pediatricianNoteTooLong(let max):
                return pick(
                    "Beleška može imati najviše \(max) znakova.",
                    "Note can be at most \(max) characters."
                )
            case .entryNoteTooLong(let max):
                return pick(
                    "Beleška može imati najviše \(max) znakova.",
                    "Note can be at most \(max) characters."
                )
            case .caregiverNameTooLong(let max):
                return pick(
                    "Ime osobe može imati najviše \(max) znakova.",
                    "Caregiver name can be at most \(max) characters."
                )
            case .futureTimestamp:
                return pick(
                    "Izabrano vreme je previše unapred u odnosu na sat uređaja.",
                    "Selected time is too far ahead of the device clock."
                )
            case .invalidTimeZone:
                return pick(
                    "Vremenska zona uređaja nije prepoznata.",
                    "Device time zone could not be recognized."
                )
            case .recentDuplicateEntry:
                return pick(
                    "Ista stavka je već zabeležena u poslednjih 30 minuta.",
                    "The same item was already logged within the last 30 minutes."
                )
            }
        }
        if let backupError = error as? JSONBackupError {
            switch backupError {
            case .passphraseRequired:
                return pick(
                    "Ova rezervna kopija je šifrovana. Unesi lozinku za otključavanje.",
                    "This backup is encrypted. Enter the passphrase to unlock."
                )
            case .unsupportedApp:
                return pick(
                    "Izabrana datoteka nije rezervna kopija aplikacije Mali Ritam.",
                    "Selected file is not a Little Rhythm backup."
                )
            case .unsupportedSchemaVersion(let version):
                return pick(
                    "Verzija rezervne kopije (\(version)) nije podržana.",
                    "Backup version (\(version)) is not supported."
                )
            case .invalidPayload:
                return pick(
                    "Datoteka rezervne kopije nije ispravna ili je oštećena.",
                    "The backup file is invalid or corrupted."
                )
            case .validationFailed:
                return pick(
                    "Podaci u rezervnoj kopiji nisu prošli proveru ispravnosti.",
                    "Backup records failed structural validation."
                )
            }
        }
        if let cryptoError = error as? BackupCryptoError {
            switch cryptoError {
            case .emptyPassphrase:
                return pick(
                    "Unesi lozinku od najmanje 6 znakova.",
                    "Enter a passphrase of at least 6 characters."
                )
            case .passphraseTooShort(let min):
                return pick(
                    "Lozinka mora imati najmanje \(min) znakova.",
                    "Passphrase must be at least \(min) characters."
                )
            case .invalidEnvelope:
                return pick(
                    "Šifrovana rezervna kopija nije u prepoznatom formatu.",
                    "Encrypted backup format could not be recognized."
                )
            case .keyDerivationFailed:
                return pick(
                    "Nije uspela priprema ključa za šifrovanje.",
                    "Could not derive encryption key."
                )
            case .authenticationFailed:
                return pick(
                    "Lozinka nije tačna ili je datoteka izmenjena.",
                    "Incorrect passphrase or modified backup file."
                )
            case .encodingFailed:
                return pick(
                    "Nije uspelo šifrovanje rezervne kopije.",
                    "Could not encrypt the backup."
                )
            }
        }
        if let webError = error as? LegacyWebImportError {
            switch webError {
            case .invalidJSON:
                return pick(
                    "JSON datoteka iz veb aplikacije nije ispravnog formata.",
                    "The web app JSON file is not valid."
                )
            case .unsupportedApp:
                return pick(
                    "Izabrana JSON datoteka nije izvoz Mali Ritam veb aplikacije.",
                    "Selected JSON file is not a Mali Ritam web export."
                )
            case .unsupportedVersion(let version):
                return pick(
                    "Verzija veb izvoza (\(version)) nije podržana.",
                    "Web export version (\(version)) is not supported."
                )
            case .invalidRows:
                return pick(
                    "Pojedini redovi u datoteci nisu mogli da se učitaju.",
                    "Some rows in the file could not be imported."
                )
            }
        }
        if let csvError = error as? ExternalCSVImportError {
            switch csvError {
            case .emptyInput:
                return pick(
                    "CSV datoteka je prazna.",
                    "The CSV file is empty."
                )
            case .malformedCSV:
                return pick(
                    "CSV datoteka nije ispravnog formata.",
                    "The CSV file could not be parsed."
                )
            case .unrecognizedFormat:
                return pick(
                    "CSV zaglavlje ne odgovara Nara Baby ili Huckleberry izvozu.",
                    "CSV headers do not match Nara Baby or Huckleberry exports."
                )
            }
        }
        if let storage = error as? StorageError {
            switch storage {
            case .activeSleepAlreadyRunning:
                return pick(
                    "Tajmer spavanja je već uključen.",
                    "A sleep timer is already running."
                )
            case .noActiveSleepDraft:
                return pick(
                    "Nema aktivnog tajmera spavanja.",
                    "No sleep timer is currently running."
                )
            case .activeFeedAlreadyRunning:
                return pick(
                    "Tajmer dojenja je već uključen.",
                    "A nursing timer is already running."
                )
            case .noActiveFeedDraft:
                return pick(
                    "Nema aktivnog tajmera dojenja.",
                    "No nursing timer is currently running."
                )
            case .babyNotFound:
                return pick(
                    "Profil bebe nije pronađen.",
                    "Baby profile could not be found."
                )
            case .careItemNotFound:
                return pick(
                    "Stavka nege nije pronađena.",
                    "Care item could not be found."
                )
            case .careEntryNotFound:
                return pick(
                    "Zapis nege nije pronađen.",
                    "Care entry could not be found."
                )
            case .duplicateCareIdempotencyKey:
                return pick(
                    "Isti unos nege je već sačuvan.",
                    "This care entry was already saved."
                )
            default:
                break
            }
        }
        return pick(
            "Došlo je do greške pri čuvanju zapisa.",
            "Could not save the entry."
        )
    }
}
