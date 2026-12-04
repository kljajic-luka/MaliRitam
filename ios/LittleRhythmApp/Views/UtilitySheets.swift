import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

// MARK: - Shift Handoff ("Za smenu")

public struct ShiftHandoffSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var copiedConfirmation: Bool = false

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    public var body: some View {
        let tz = store.currentTimeZone
        let now = store.currentNow
        let unit = store.babyProfile.volumeUnit
        let nicknameCandidate = store.babyProfile.nickname ?? store.preferences.optionalBabyNickname
        let shareNickname = store.preferences.includeNicknameInHandoffShare
            ? nicknameCandidate
            : nil
        let shareText = SerbianFormatter.formatShiftHandoffText(
            store.handoff,
            displayTimeZone: tz,
            locale: locale,
            optionalNickname: shareNickname,
            volumeUnit: unit
        )

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    VStack(spacing: 0) {
                        handoffRow(
                            title: l10n.actionFeed,
                            event: store.handoff.lastFeed,
                            now: now,
                            tz: tz,
                            unit: unit
                        )
                        NotebookHairlineDivider(palette: palette)
                        handoffRow(
                            title: l10n.actionDiaper,
                            event: store.handoff.lastDiaper,
                            now: now,
                            tz: tz,
                            unit: unit
                        )
                        NotebookHairlineDivider(palette: palette)
                        handoffRow(
                            title: l10n.actionSleep,
                            event: store.handoff.lastCompletedSleep,
                            now: now,
                            tz: tz,
                            unit: unit
                        )

                        if store.handoff.isLocalSleepTimerRunning {
                            NotebookHairlineDivider(palette: palette)
                            Label(l10n.sleepInProgressTitle, systemImage: "moon.stars")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accent)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(NotebookSpacing.md)
                        }

                        if store.handoff.isLocalFeedTimerRunning {
                            NotebookHairlineDivider(palette: palette)
                            Label(
                                pick(
                                    "Dojenje u toku (tajmer aktivan na ovom telefonu)",
                                    "Feed in progress (local timer running on this phone)"
                                ),
                                systemImage: "timer"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(NotebookSpacing.md)
                        }
                    }
                    .notebookLedgerSurface(palette: palette)

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.handoffRecentTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        if store.handoff.recentLast24h.isEmpty {
                            EmptyStateView(
                                state: .resting,
                                title: l10n.handoffNoRecord,
                                message: l10n.handoffNoRecent24h,
                                palette: palette,
                                compact: true
                            )
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(store.handoff.recentLast24h.enumerated()), id: \.element.id) { index, event in
                                    if index > 0 {
                                        NotebookHairlineDivider(palette: palette)
                                    }
                                    recentHandoffRow(event: event, now: now, tz: tz, unit: unit)
                                }
                            }
                            .notebookLedgerSurface(palette: palette)
                        }
                    }

                    if let nick = nicknameCandidate, !nick.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Toggle(
                            l10n.handoffIncludeNicknameLabel,
                            isOn: Binding(
                                get: { store.preferences.includeNicknameInHandoffShare },
                                set: { next in
                                    Task {
                                        _ = await store.updatePreferences {
                                            $0.includeNicknameInHandoffShare = next
                                        }
                                    }
                                }
                            )
                        )
                        .tint(palette.accent)
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                        .nurseryCard(palette: palette)
                    }

                    Text(
                        pick(
                            "\(l10n.handoffDisclaimer) Privatna evidencija nege i beleške se ne dele.",
                            "\(l10n.handoffDisclaimer) Private care records and notes are never included."
                        )
                    )
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(NotebookSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )

                    ShareLink(item: shareText) {
                        Label(l10n.handoffShareAction, systemImage: "square.and.arrow.up")
                            .titleRounded(.headline)
                            .foregroundStyle(palette.onAccentText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                            .padding(.horizontal, NotebookSpacing.md)
                            .padding(.vertical, NotebookSpacing.sm)
                            .background(
                                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                    .fill(palette.accent)
                            )
                    }

                    Button {
                        #if canImport(UIKit)
                        UIPasteboard.general.string = shareText
                        #endif
                        copiedConfirmation = true
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(2))
                            copiedConfirmation = false
                        }
                    } label: {
                        Label(
                            copiedConfirmation
                                ? pick("Kopirano", "Copied")
                                : pick("Kopiraj tekst za smenu", "Copy handoff text"),
                            systemImage: copiedConfirmation ? "checkmark" : "doc.on.doc"
                        )
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: NotebookSpacing.actionRowMinHeight,
                            foregroundColor: palette.accent
                        )
                    )
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenHandoffTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func handoffRow(
        title: String,
        event: BabyEvent?,
        now: Date,
        tz: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if let event {
                Text(
                    SerbianFormatter.formatObservationTime(
                        event,
                        now: now,
                        displayTimeZone: tz,
                        locale: locale
                    )
                )
                .number(.headline)
                .foregroundStyle(palette.primaryText)

                Text(SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: unit))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(l10n.handoffNoRecord)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func recentHandoffRow(
        event: BabyEvent,
        now: Date,
        tz: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        let timeText = SerbianFormatter.formatObservationTime(
            event,
            now: now,
            displayTimeZone: tz,
            locale: locale
        )
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: unit)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                Text(timeText)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.trailing)
            }
            .padding(NotebookSpacing.md)
        }
    }
}

// MARK: - Checkup ("Za pregled")

public struct CheckupSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var selectedRange: CheckupRange = .last24Hours
    @State private var preparedExportURL: URL? = nil
    @State private var preparedExportRowCount: Int = 0
    @State private var preparedCSVPreviewText: String? = nil

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    private var currentSnapshot: CheckupSnapshot {
        switch selectedRange {
        case .last24Hours:
            return store.checkup24h
        case .lastThreeLocalDates:
            return store.checkup3d
        }
    }

    public var body: some View {
        let tz = store.currentTimeZone
        let now = store.currentNow
        let unit = store.babyProfile.volumeUnit
        let snapshot = currentSnapshot

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: NotebookSpacing.xs) {
                            rangeButton(.last24Hours, title: l10n.checkupRange24h)
                            rangeButton(.lastThreeLocalDates, title: l10n.checkupRange3d)
                        }
                    } else {
                        HStack(spacing: NotebookSpacing.xs) {
                            rangeButton(.last24Hours, title: l10n.checkupRange24h)
                            rangeButton(.lastThreeLocalDates, title: l10n.checkupRange3d)
                        }
                    }

                    Text(
                        pick(
                            "\(l10n.checkupDisclaimer) Vremenska zona prikaza: \(tz.identifier).",
                            "\(l10n.checkupDisclaimer) Display time zone: \(tz.identifier)."
                        )
                    )
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(NotebookSpacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )

                    if snapshot.isEmpty {
                        EmptyStateView(
                            state: .resting,
                            title: l10n.screenCheckupTitle,
                            message: l10n.checkupEmpty,
                            palette: palette,
                            compact: true
                        )
                    } else {
                        ForEach(snapshot.groups, id: \.localDateKey) { group in
                            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                                Text(
                                    "\(SerbianFormatter.formatDayHeading(for: group.localDateKey, now: now, timeZone: tz, locale: locale)) · \(group.localDateKey)"
                                )
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(palette.accent)

                                VStack(spacing: 0) {
                                    ForEach(Array(group.events.enumerated()), id: \.element.id) { index, event in
                                        if index > 0 {
                                            NotebookHairlineDivider(palette: palette)
                                        }
                                        checkupRow(event: event, tz: tz, unit: unit)
                                    }
                                }
                                .notebookLedgerSurface(palette: palette)
                            }
                        }
                    }

                    Button {
                        Task {
                            if let prepared = await store.prepareCSVExportFile(range: selectedRange) {
                                preparedExportURL = prepared.fileURL
                                preparedExportRowCount = prepared.result.rowCount
                                let previewLines = prepared.result.content
                                    .split(separator: "\n", omittingEmptySubsequences: false)
                                    .prefix(6)
                                    .joined(separator: "\n")
                                preparedCSVPreviewText = previewLines
                            }
                        }
                    } label: {
                        Text(l10n.checkupExportCsvAction)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: NotebookSpacing.actionRowMinHeight,
                            foregroundColor: palette.accent
                        )
                    )

                    if let exportURL = preparedExportURL {
                        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                            Text("\(l10n.settingsExportReadyTitle) (\(preparedExportRowCount))")
                                .font(.footnote.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(palette.primaryText)

                            if let previewText = preparedCSVPreviewText, !previewText.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    Text(previewText)
                                        .calmCaption(design: .monospaced)
                                        .foregroundStyle(palette.secondaryText)
                                        .textSelection(.enabled)
                                }
                                .padding(NotebookSpacing.sm)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                        .fill(palette.elevatedSurface)
                                )
                            }

                            ShareLink(item: exportURL) {
                                Label(l10n.settingsShareCsvButton, systemImage: "square.and.arrow.up")
                                    .titleRounded(.headline)
                                    .foregroundStyle(palette.onAccentText)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                                    .padding(.horizontal, NotebookSpacing.md)
                                    .padding(.vertical, NotebookSpacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                            .fill(palette.accent)
                                    )
                            }
                        }
                        .nurseryCard(palette: palette)
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenCheckupTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                DatabaseLocator.purgeTemporaryExportFiles()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func rangeButton(_ range: CheckupRange, title: String) -> some View {
        Button {
            selectedRange = range
            preparedExportURL = nil
            preparedCSVPreviewText = nil
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: selectedRange == range,
                accent: palette.accent
            )
        )
    }

    @ViewBuilder
    private func checkupRow(
        event: BabyEvent,
        tz: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        let startClock = SerbianFormatter.formatClock24(event.occurredAtUtc, in: tz)
        let currentOffset = tz.secondsFromGMT(for: event.occurredAtUtc)
        let offsetSuffix = event.enteredUtcOffsetSeconds != currentOffset
            ? " (\(SerbianFormatter.formatUtcOffset(event.enteredUtcOffsetSeconds)))"
            : ""
        let timeLabel: String = {
            if case let .sleep(details) = event.payload {
                let endClock = SerbianFormatter.formatClock24(details.endedAtUtc, in: tz)
                return "\(startClock)–\(endClock)\(offsetSuffix)"
            }
            return "\(startClock)\(offsetSuffix)"
        }()
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: unit)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeLabel)
                    .number(.headline)
                    .foregroundStyle(palette.primaryText)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                Text(timeLabel)
                    .number(.headline)
                    .foregroundStyle(palette.primaryText)
                    .frame(minWidth: 56, alignment: .leading)

                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)

                Spacer(minLength: NotebookSpacing.xxs)
            }
            .padding(NotebookSpacing.md)
        }
    }
}

// MARK: - Settings ("Podešavanja")

public struct SettingsSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenBackupImport: (() -> Void)?
    let onOpenPostcard: (() -> Void)?
    let onOpenFeedback: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Baby Profile Drafts
    @State private var nicknameDraft: String
    @State private var hasBirthDate: Bool
    @State private var birthDateDraft: Date
    @State private var manualStageDraft: DevelopmentalStage?
    @State private var feedingModeDraft: FeedingMode
    @State private var volumeUnitDraft: VolumeUnit
    @State private var profileSavedFeedback: Bool = false

    // Caregiver Name Draft
    @State private var caregiverNameDraft: String

    // Exports & Diagnostics
    @State private var preparedExportURL: URL? = nil
    @State private var preparedExportFilename: String? = nil
    @State private var preparedExportRowCount: Int = 0
    @State private var diagnosticBundleText: String? = nil
    @State private var isPreparingDiagnostics: Bool = false
    @State private var copiedDiagnostics: Bool = false

    // Double-Confirmation Erase
    @State private var showEraseFirstAlert: Bool = false
    @State private var showEraseSecondAlert: Bool = false

    // Fallback Sheet Presentation if parent closures omitted
    @State private var showPostcardFallback: Bool = false
    @State private var showBackupImportFallback: Bool = false
    @State private var showFeedbackFallback: Bool = false
    @State private var showCSVImportSheet: Bool = false

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onOpenBackupImport: (() -> Void)? = nil,
        onOpenPostcard: (() -> Void)? = nil,
        onOpenFeedback: (() -> Void)? = nil
    ) {
        self.store = store
        self.palette = palette
        self.onOpenBackupImport = onOpenBackupImport
        self.onOpenPostcard = onOpenPostcard
        self.onOpenFeedback = onOpenFeedback

        let profile = store.babyProfile
        self._nicknameDraft = State(initialValue: profile.nickname ?? store.preferences.optionalBabyNickname ?? "")

        if let iso = profile.birthDateIso,
           let parsed = DevelopmentalStage.parseIsoCalendarDate(iso, in: store.currentTimeZone) {
            self._hasBirthDate = State(initialValue: true)
            self._birthDateDraft = State(initialValue: parsed)
        } else {
            self._hasBirthDate = State(initialValue: false)
            self._birthDateDraft = State(initialValue: store.currentNow)
        }

        self._manualStageDraft = State(initialValue: profile.manualStage)
        self._feedingModeDraft = State(initialValue: profile.feedingMode)
        self._volumeUnitDraft = State(initialValue: profile.volumeUnit)
        self._caregiverNameDraft = State(initialValue: store.preferences.optionalCaregiverName ?? "")
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                    }

                    feedbackEntryRow
                    babyProfileSection
                    appearanceSection
                    languageSection
                    comfortPrivacySection
                    SettingsNightHelpersSection(
                        locale: locale, title: l10n.settingsNightHelpersTitle, palette: palette, store: store
                    )
                    sharingBackupSection
                    exportSafetySection
                    diagnosticsAndHelpSection
                    SettingsLegalLinksSection(l10n: l10n, palette: palette)
                    eraseSection
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenSettingsTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .alert(l10n.settingsEraseConfirmTitle, isPresented: $showEraseFirstAlert) {
                Button(l10n.cancelAction, role: .cancel) {}
                Button(pick("Nastavi", "Continue"), role: .destructive) {
                    showEraseSecondAlert = true
                }
            } message: {
                Text(l10n.settingsEraseConfirmBody)
            }
            .alert(
                pick("Potvrdi trajno brisanje", "Confirm permanent erasure"),
                isPresented: $showEraseSecondAlert
            ) {
                Button(l10n.cancelAction, role: .cancel) {}
                Button(l10n.settingsEraseConfirmAction, role: .destructive) {
                    Task {
                        await store.eraseAllLocalData()
                        nicknameDraft = ""
                        hasBirthDate = false
                        manualStageDraft = nil
                        caregiverNameDraft = ""
                        preparedExportURL = nil
                        preparedExportFilename = nil
                        preparedExportRowCount = 0
                        diagnosticBundleText = nil
                    }
                }
            } message: {
                Text(
                    pick(
                        "Svi zapisi, profil, stavke nege i aktivni tajmeri biće trajno obrisani sa ovog telefona.",
                        "All records, profile details, care items, and active timers will be permanently erased from this phone."
                    )
                )
            }
            .sheet(isPresented: $showPostcardFallback) {
                FamilyPostcardSheet(store: store, palette: palette)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showBackupImportFallback) {
                BackupImportSheet(store: store, palette: palette)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showFeedbackFallback) {
                FeedbackSheet(store: store, palette: palette)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showCSVImportSheet) {
                OnboardingCSVImportSheet(store: store, palette: palette) { _ in }
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .onDisappear {
                DatabaseLocator.purgeTemporaryExportFiles()
            }
            .onChange(of: store.babyProfile) { _, updated in
                nicknameDraft = updated.nickname ?? ""
                if let iso = updated.birthDateIso,
                   let parsed = DevelopmentalStage.parseIsoCalendarDate(iso, in: store.currentTimeZone) {
                    hasBirthDate = true
                    birthDateDraft = parsed
                } else {
                    hasBirthDate = false
                }
                manualStageDraft = updated.manualStage
                feedingModeDraft = updated.feedingMode
                volumeUnitDraft = updated.volumeUnit
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    // MARK: - Direct Maker Feedback & App Store Review Rows

    private var feedbackEntryRow: some View {
        SettingsSupportSection(
            l10n: l10n,
            palette: palette,
            appStoreWriteReviewURL: store.appStoreWriteReviewURL,
            onOpenFeedback: {
                if let onOpenFeedback {
                    onOpenFeedback()
                } else {
                    showFeedbackFallback = true
                }
            }
        )
    }

    // MARK: - Baby Profile

    private var babyProfileSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Profil bebe (opciono)", "Baby profile (optional)"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(l10n.settingsNicknameLabel)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)

                notebookTextField(l10n.settingsNicknamePlaceholder, text: $nicknameDraft, palette: palette)

                NotebookHairlineDivider(palette: palette)

                Toggle(
                    pick("Unesi datum rođenja (opciono)", "Set birth date (optional)"),
                    isOn: $hasBirthDate
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)

                if hasBirthDate {
                    DatePicker(
                        pick("Datum rođenja", "Birth date"),
                        selection: $birthDateDraft,
                        in: ...store.currentNow,
                        displayedComponents: [.date]
                    )
                    .tint(palette.accent)
                    .monospacedDigit()
                } else {
                    Text(pick("Razvojna faza (opciono, za prikaz u Ritmu)", "Developmental stage (optional, for Rhythm tab)"))
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs) {
                        stageChip(nil, title: pick("Nije izabrano", "Not set"))
                        stageChip(.month1, title: pick("1. mesec", "Month 1"))
                        stageChip(.circadianBridge, title: pick("3–4. mesec", "Months 3–4"))
                        stageChip(.steadyRhythm, title: pick("8–12. mesec", "Months 8–12"))
                    }
                }

                NotebookHairlineDivider(palette: palette)

                Text(pick("Način ishrane (opciono)", "Feeding focus (optional)"))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        feedingModeChip(.breastfeeding, title: l10n.feedingFocusName(.breastfeeding))
                        feedingModeChip(.formula, title: l10n.feedingFocusName(.formula))
                        feedingModeChip(.combo, title: l10n.feedingFocusName(.combo))
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        feedingModeChip(.breastfeeding, title: l10n.feedingFocusName(.breastfeeding))
                        feedingModeChip(.formula, title: l10n.feedingFocusName(.formula))
                        feedingModeChip(.combo, title: l10n.feedingFocusName(.combo))
                    }
                }

                NotebookHairlineDivider(palette: palette)

                Text(pick("Jedinica zapremine", "Volume unit"))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)

                HStack(spacing: NotebookSpacing.xs) {
                    volumeUnitChip(.ml, title: "ml")
                    volumeUnitChip(.oz, title: "oz")
                }

                Button {
                    Task { await saveProfileDraft() }
                } label: {
                    Text(
                        profileSavedFeedback
                            ? pick("Profil je sačuvan", "Profile saved")
                            : pick("Sačuvaj profil", "Save profile")
                    )
                }
                .buttonStyle(
                    NurseryPrimaryButtonStyle(
                        backgroundColor: palette.accent,
                        foregroundColor: palette.onAccentText,
                        minHeight: NotebookSpacing.minHitTarget
                    )
                )
                .disabled(store.isSubmitting)
            }
            .nurseryCard(palette: palette)
        }
    }

    private func stageChip(_ stage: DevelopmentalStage?, title: String) -> some View {
        Button(title) {
            manualStageDraft = stage
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: manualStageDraft == stage,
                accent: palette.accent
            )
        )
    }

    private func feedingModeChip(_ mode: FeedingMode, title: String) -> some View {
        Button {
            feedingModeDraft = mode
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: feedingModeDraft == mode,
                accent: palette.accent
            )
        )
    }

    private func volumeUnitChip(_ unit: VolumeUnit, title: String) -> some View {
        Button {
            volumeUnitDraft = unit
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: volumeUnitDraft == unit,
                accent: palette.accent
            )
        )
    }

    private func saveProfileDraft() async {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = store.currentTimeZone
        let isoBirthDate: String?
        if hasBirthDate {
            let comps = calendar.dateComponents([.year, .month, .day], from: birthDateDraft)
            isoBirthDate = String(
                format: "%04d-%02d-%02d",
                comps.year ?? 2026,
                comps.month ?? 1,
                comps.day ?? 1
            )
        } else {
            isoBirthDate = nil
        }

        var updated = store.babyProfile
        updated.nickname = nicknameDraft
        updated.birthDateIso = isoBirthDate
        updated.manualStage = hasBirthDate ? nil : manualStageDraft
        updated.feedingMode = feedingModeDraft
        updated.volumeUnit = volumeUnitDraft

        let ok = await store.saveBabyProfile(updated)
        if ok {
            nicknameDraft = store.babyProfile.nickname ?? ""
            profileSavedFeedback = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                profileSavedFeedback = false
            }
        }
    }

    // MARK: - Appearance & Language

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsAppearanceSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                    Text(l10n.settingsThemeLabel)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: NotebookSpacing.xs) {
                            themeChip(.system, title: l10n.settingsThemeSystem)
                            themeChip(.day, title: l10n.themeDayName)
                            themeChip(.night, title: l10n.themeNightName)
                        }
                    } else {
                        HStack(spacing: NotebookSpacing.xs) {
                            themeChip(.system, title: l10n.settingsThemeSystem)
                            themeChip(.day, title: l10n.themeDayName)
                            themeChip(.night, title: l10n.themeNightName)
                        }
                    }
                }
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                Toggle(
                    l10n.settingsAutoNightHours,
                    isOn: Binding(
                        get: { store.preferences.autoNightHoursEnabled },
                        set: { next in
                            Task {
                                _ = await store.updatePreferences { $0.autoNightHoursEnabled = next }
                            }
                        }
                    )
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .padding(NotebookSpacing.md)
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    private func themeChip(_ preference: ThemePreference, title: String) -> some View {
        Button {
            Task {
                _ = await store.updatePreferences {
                    $0.themePreference = preference
                    $0.quickThemeOverride = nil
                }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: store.preferences.themePreference == preference,
                accent: palette.accent
            )
        )
    }

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsLanguageSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        localeChip(.srLatn, title: "Srpski (latinica)")
                        localeChip(.en, title: "English")
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        localeChip(.srLatn, title: "Srpski (latinica)")
                        localeChip(.en, title: "English")
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func localeChip(_ localeValue: AppLocale, title: String) -> some View {
        Button {
            Task {
                _ = await store.updatePreferences { $0.preferredLocale = localeValue }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: store.preferences.preferredLocale == localeValue,
                accent: palette.accent
            )
        )
    }

    // MARK: - Comfort & Companion Toggles

    private var comfortPrivacySection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsComfortSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(spacing: 0) {
                Toggle(
                    l10n.settingsHapticsToggle,
                    isOn: Binding(
                        get: { store.preferences.hapticsEnabled },
                        set: { next in
                            Task { _ = await store.updatePreferences { $0.hapticsEnabled = next } }
                        }
                    )
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                Toggle(
                    pick("Mikro-uvidi o razvoju mozga na Početnoj", "Brain micro-insights on Home"),
                    isOn: Binding(
                        get: { store.preferences.brainInsightsEnabled },
                        set: { next in
                            Task { _ = await store.updatePreferences { $0.brainInsightsEnabled = next } }
                        }
                    )
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                Toggle(
                    l10n.settingsMomNotesToggle,
                    isOn: Binding(
                        get: { store.preferences.momNotesEnabled },
                        set: { next in
                            Task { _ = await store.updatePreferences { $0.momNotesEnabled = next } }
                        }
                    )
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                Toggle(
                    pick("Prikaži Vreme na stomaku na Početnoj", "Show Tummy time on Home"),
                    isOn: Binding(
                        get: { store.preferences.showTummyTimeOnHome },
                        set: { next in
                            Task { _ = await store.updatePreferences { $0.showTummyTimeOnHome = next } }
                        }
                    )
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Toggle(
                        l10n.settingsLiveActivityToggle,
                        isOn: Binding(
                            get: { store.preferences.sleepLiveActivityEnabled },
                            set: { next in
                                Task { _ = await store.updatePreferences { $0.sleepLiveActivityEnabled = next } }
                            }
                        )
                    )
                    .tint(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget)

                    Text(l10n.settingsLiveActivityCaption)
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Toggle(
                        pick("Tajmer dojenja na zaključanom ekranu", "Lock Screen nursing timer"),
                        isOn: Binding(
                            get: { store.preferences.feedLiveActivityEnabled },
                            set: { next in
                                Task { _ = await store.updatePreferences { $0.feedLiveActivityEnabled = next } }
                            }
                        )
                    )
                    .tint(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget)

                    Text(
                        pick(
                            "Prikazuje samo neutralnu stranu i vreme („Dojenje · Leva“), bez imena bebe i beleški.",
                            "Displays only neutral side and elapsed time (\"Nursing · Left\"), without baby nickname or notes."
                        )
                    )
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Toggle(
                        pick("Vidžet poslednjih zapisa na početnom ekranu", "Home Screen latest-records widget"),
                        isOn: Binding(
                            get: { store.preferences.homeWidgetEnabled },
                            set: { next in
                                Task { _ = await store.updatePreferences { $0.homeWidgetEnabled = next } }
                            }
                        )
                    )
                    .tint(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget)

                    Text(
                        pick(
                            "Deli isključivo poslednja vremena, početak spavanja koje traje i današnji broj zapisa (hranjenje, pelena, spavanje) — bez imena bebe, beleški i privatne evidencije nege.",
                            "Shares only the latest times, the running sleep's start and today's counts (feed, diaper, sleep) — zero baby name, zero notes, and zero private care items."
                        )
                    )
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(pick("Opciono ime osobe koja beleži (do 32 znaka)", "Optional local caregiver label (up to 32 chars)"))
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                            caregiverField
                            saveCaregiverButton
                        }
                    } else {
                        HStack(spacing: NotebookSpacing.xs) {
                            caregiverField
                            saveCaregiverButton
                        }
                    }
                }
                .padding(NotebookSpacing.md)
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    private var caregiverField: some View {
        notebookTextField(pick("Npr. Mama, Tata", "e.g. Mom, Dad"), text: $caregiverNameDraft, palette: palette)
    }

    private var saveCaregiverButton: some View {
        Button(l10n.saveAction) {
            Task {
                let trimmed = String(caregiverNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
                let ok = await store.updatePreferences { prefs in
                    prefs.optionalCaregiverName = trimmed.isEmpty ? nil : trimmed
                }
                if ok {
                    caregiverNameDraft = store.preferences.optionalCaregiverName ?? ""
                }
            }
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    // MARK: - Sharing, Backup & External Poll

    private var sharingBackupSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Razglednica, kopije i uvoz", "Postcard, backups & import"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(spacing: NotebookSpacing.sm) {
                Button {
                    if let onOpenPostcard {
                        onOpenPostcard()
                    } else {
                        showPostcardFallback = true
                    }
                } label: {
                    Label(l10n.screenPostcardTitle, systemImage: "envelope.open")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                Button {
                    if let onOpenBackupImport {
                        onOpenBackupImport()
                    } else {
                        showBackupImportFallback = true
                    }
                } label: {
                    Label(
                        pick("Rezervna kopija i uvoz", "Backup & import"),
                        systemImage: "arrow.triangle.2.circlepath.doc.on.clipboard"
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                Button {
                    showCSVImportSheet = true
                } label: {
                    Label(l10n.settingsImportCSVTitle, systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )
                .accessibilityIdentifier("settings.importCSV")

                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    Text(
                        l10n.lastBackupStatusText(
                            date: store.preferences.lastBackupExportedAtUtc,
                            timeZone: store.currentTimeZone
                        )
                    )
                    .font(.footnote.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                    Text(l10n.backupTransferReminder)
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, NotebookSpacing.xs)

                if let pollURL = store.caregiverPollURL {
                    Link(destination: pollURL) {
                        HStack(spacing: NotebookSpacing.sm) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pick("Pomozi nam za verziju 2.0 · 20 sekundi", "Help shape version 2.0 · 20 seconds"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(palette.primaryText)
                                Text(pick("Kratka spoljna anketa od 2 pitanja (iPhone / Android)", "Brief 2-question external poll (iPhone / Android)"))
                                    .calmCaption()
                                    .foregroundStyle(palette.secondaryText)
                            }
                            Spacer(minLength: NotebookSpacing.xs)
                            Image(systemName: "arrow.up.right")
                                .foregroundStyle(palette.accent)
                        }
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                        .padding(.horizontal, NotebookSpacing.md)
                        .padding(.vertical, NotebookSpacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .fill(palette.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .stroke(palette.border, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    // MARK: - CSV Export & Safety

    private var exportSafetySection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsExportSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Button {
                    Task {
                        if let prepared = await store.prepareCSVExportFile(range: nil) {
                            preparedExportURL = prepared.fileURL
                            preparedExportFilename = prepared.result.filename
                            preparedExportRowCount = prepared.result.rowCount
                        }
                    }
                } label: {
                    Text(l10n.settingsExportCsvButton)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                if let exportURL = preparedExportURL {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text("\(preparedExportFilename ?? "") · \(preparedExportRowCount)")
                            .calmCaption()
                            .monospacedDigit()
                            .foregroundStyle(palette.secondaryText)

                        ShareLink(item: exportURL) {
                            Label(l10n.settingsShareCsvButton, systemImage: "square.and.arrow.up")
                                .titleRounded(.headline)
                                .foregroundStyle(palette.onAccentText)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                                .padding(.horizontal, NotebookSpacing.md)
                                .padding(.vertical, NotebookSpacing.sm)
                                .background(
                                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                        .fill(palette.accent)
                                )
                        }
                    }
                }

                Text(l10n.settingsCsvWarning)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .nurseryCard(palette: palette)
        }
    }

    // MARK: - Zero-PII Diagnostics, Privacy & Medical Help

    private var diagnosticsAndHelpSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Dijagnostika i medicinska pomoć", "Diagnostics & medical help"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Button {
                    guard !isPreparingDiagnostics else { return }
                    isPreparingDiagnostics = true
                    Task {
                        let prepared = await store.prepareZeroPIIDiagnosticBundle()
                        diagnosticBundleText = prepared
                        isPreparingDiagnostics = false
                    }
                } label: {
                    HStack(spacing: NotebookSpacing.xs) {
                        if isPreparingDiagnostics {
                            ProgressView()
                                .tint(palette.accent)
                        }
                        Text(pick("Pripremi dijagnostički paket (bez ličnih podataka)", "Prepare zero-PII diagnostic bundle"))
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .disabled(isPreparingDiagnostics)
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                if let bundle = diagnosticBundleText {
                    ScrollView {
                        Text(bundle)
                            .calmCaption(design: .monospaced)
                            .foregroundStyle(palette.secondaryText)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 260)
                    .padding(NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: NotebookSpacing.xs) {
                            copyDiagnosticsButton(bundle)
                            ShareLink(item: bundle) {
                                Text(pick("Podeli dijagnostiku", "Share diagnostics"))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(
                                NurseryChipButtonStyle(palette: palette, isSelected: true, accent: palette.accent)
                            )
                        }
                    } else {
                        HStack(spacing: NotebookSpacing.xs) {
                            copyDiagnosticsButton(bundle)
                            ShareLink(item: bundle) {
                                Text(pick("Podeli dijagnostiku", "Share diagnostics"))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(
                                NurseryChipButtonStyle(palette: palette, isSelected: true, accent: palette.accent)
                            )
                        }
                    }
                }

                Text(l10n.healthDisclaimer)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .padding(NotebookSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .fixedSize(horizontal: false, vertical: true)

                if let haloURL = URL(string: "https://www.halobeba.rs/") {
                    NightSafeLink(
                        url: haloURL, title: pick("Halo Beba (UNICEF Srbija)", "Halo Beba (UNICEF Serbia)"),
                        palette: palette, l10n: l10n
                    ) {
                        HStack {
                            Text(pick("Halo Beba (UNICEF Srbija)", "Halo Beba (UNICEF Serbia)"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.accent)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .foregroundStyle(palette.accent)
                        }
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                    }
                }

                if let aapURL = URL(string: "https://www.aap.org/") {
                    NightSafeLink(
                        url: aapURL, title: "American Academy of Pediatrics (AAP)", palette: palette, l10n: l10n
                    ) {
                        HStack {
                            Text("American Academy of Pediatrics (AAP)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.accent)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .foregroundStyle(palette.accent)
                        }
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func copyDiagnosticsButton(_ bundle: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = bundle
            #endif
            copiedDiagnostics = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                copiedDiagnostics = false
            }
        } label: {
            Text(copiedDiagnostics ? pick("Kopirano", "Copied") : pick("Kopiraj", "Copy"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent)
        )
    }

    // MARK: - Danger Zone

    private var eraseSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsDangerSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.warningAccent)

            Button {
                showEraseFirstAlert = true
            } label: {
                Text(l10n.settingsEraseButton)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.warningAccent,
                    borderColor: palette.warningAccent
                )
            )
        }
    }
}
