import LittleRhythmCore
import SwiftUI

private enum QuickOffsetChoice: String, CaseIterable, Identifiable {
    case now
    case m5
    case m15
    case m30
    case custom

    var id: String { rawValue }

    func toQuickTimeOffset(customDate: Date) -> QuickTimeOffset {
        switch self {
        case .now: return .now
        case .m5: return .minutesAgo(5)
        case .m15: return .minutesAgo(15)
        case .m30: return .minutesAgo(30)
        case .custom: return .custom(customDate)
        }
    }

    func title(_ l10n: L10n) -> String {
        switch self {
        case .now: return l10n.offsetNow
        case .m5: return l10n.offset5m
        case .m15: return l10n.offset15m
        case .m30: return l10n.offset30m
        case .custom: return l10n.offsetCustom
        }
    }
}

private enum FeedTimerStartOffset: Int, CaseIterable, Identifiable {
    case now = 0
    case m5 = 5
    case m10 = 10
    case m15 = 15
    case m30 = 30

    var id: Int { rawValue }

    func title(_ l10n: L10n) -> String {
        switch self {
        case .now: return l10n.offsetNow
        case .m5: return l10n.offset5m
        case .m10: return l10n.offset10m
        case .m15: return l10n.offset15m
        case .m30: return l10n.offset30m
        }
    }

    func resolve(relativeTo now: Date) -> Date {
        rawValue == 0 ? now : now.addingTimeInterval(-TimeInterval(rawValue * 60))
    }
}

private struct EarlierTimeDisclosureSection: View {
    @Binding var isExpanded: Bool
    @Binding var choice: QuickOffsetChoice
    @Binding var customDate: Date
    let maxDate: Date
    let palette: NurseryPalette
    let l10n: L10n

    private let columns = [
        GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)
    ]

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                LazyVGrid(columns: columns, alignment: .leading, spacing: NotebookSpacing.xs) {
                    ForEach(QuickOffsetChoice.allCases) { option in
                        Button {
                            choice = option
                        } label: {
                            Text(option.title(l10n))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(
                            NurseryChipButtonStyle(
                                palette: palette,
                                isSelected: choice == option,
                                accent: palette.accent
                            )
                        )
                    }
                }

                if choice == .custom {
                    DatePicker(
                        l10n.timeSectionTitle,
                        selection: $customDate,
                        in: ...maxDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(palette.accent)
                    .monospacedDigit()
                }
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            HStack(spacing: NotebookSpacing.xs) {
                Text(l10n.enterEarlierTimeAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: NotebookSpacing.xs)

                if choice != .now {
                    Text(choice.title(l10n))
                        .font(.subheadline)
                        .foregroundStyle(palette.accent)
                }
            }
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
    }
}

// MARK: - FeedCaptureSheet (2-Tap Quick Log + Live Dual-Side Nursing Timer)

public struct FeedCaptureSheet: View {
    private enum CaptureMode: Hashable {
        case quick
        case timer
    }

    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var mode: CaptureMode
    @State private var showEarlierTime: Bool = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customDate: Date
    @State private var method: FeedMethod? = nil
    @State private var breastSide: BreastSide? = nil
    @State private var showManualSideDurations: Bool = false
    @State private var leftDurationMinutes: Int = 0
    @State private var rightDurationMinutes: Int = 0
    @State private var bottleContent: BottleContent? = nil
    @State private var volumeMl: Int? = nil
    @State private var noteText: String = ""

    @State private var timerStartOffset: FeedTimerStartOffset = .now
    @State private var timerNoteText: String = ""

    private let mlPresets = [30, 60, 90, 120, 150, 180]
    private let ozPresets = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._customDate = State(initialValue: store.currentNow)
        self._mode = State(initialValue: store.home.activeFeed != nil ? .timer : .quick)
    }

    private var l10n: L10n { store.l10n }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var hasModifiedOptions: Bool {
        showEarlierTime
            || offsetChoice != .now
            || method != nil
            || !noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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

                    Picker("", selection: $mode) {
                        Text(l10n.feedModeQuick).tag(CaptureMode.quick)
                        Text(l10n.feedModeTimer).tag(CaptureMode.timer)
                    }
                    .pickerStyle(.segmented)

                    if mode == .quick {
                        quickLogContent
                    } else {
                        nursingTimerContent
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.actionFeed)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    // MARK: - Brzi unos

    private var quickLogContent: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            if let memory = store.home.lastBreastSideMemory {
                Text("\(l10n.feedLastSideMemory) \(l10n.sideName(memory.side))")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }

            Button {
                saveQuickFeed()
            } label: {
                Text(!hasModifiedOptions ? l10n.recordNowAction : l10n.saveAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: 52
                )
            )
            .disabled(store.isSubmitting)

            NotebookHairlineDivider(palette: palette)

            EarlierTimeDisclosureSection(
                isExpanded: $showEarlierTime,
                choice: $offsetChoice,
                customDate: $customDate,
                maxDate: store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds)),
                palette: palette,
                l10n: l10n
            )

            Text(l10n.optionalDetailsNote)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(l10n.feedMethodTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        methodChip(.breast, title: l10n.feedMethodBreast)
                        methodChip(.bottle, title: l10n.feedMethodBottle)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        methodChip(.breast, title: l10n.feedMethodBreast)
                        methodChip(.bottle, title: l10n.feedMethodBottle)
                    }
                }
            }

            if method == .breast {
                breastDetailsSection
            }

            if method == .bottle {
                bottleDetailsSection
            }

            noteInputSection(title: l10n.noteOptionalTitle, text: $noteText, palette: palette)

            if hasModifiedOptions {
                Button {
                    saveQuickFeed()
                } label: {
                    Text(l10n.saveAction)
                }
                .buttonStyle(
                    NurseryPrimaryButtonStyle(
                        backgroundColor: palette.accent,
                        foregroundColor: palette.onAccentText,
                        minHeight: 52
                    )
                )
                .disabled(store.isSubmitting)
            }
        }
    }

    private var breastDetailsSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.feedSideTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    sideChip(.left, title: l10n.sideLeft)
                    sideChip(.right, title: l10n.sideRight)
                    sideChip(.both, title: l10n.sideBoth)
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    sideChip(.left, title: l10n.sideLeft)
                    sideChip(.right, title: l10n.sideRight)
                    sideChip(.both, title: l10n.sideBoth)
                }
            }

            DisclosureGroup(isExpanded: $showManualSideDurations) {
                VStack(spacing: NotebookSpacing.xs) {
                    Stepper(value: $leftDurationMinutes, in: 0...120, step: 1) {
                        Text("\(l10n.sideLeft): \(leftDurationMinutes) min")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryText)
                    }
                    Stepper(value: $rightDurationMinutes, in: 0...120, step: 1) {
                        Text("\(l10n.sideRight): \(rightDurationMinutes) min")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryText)
                    }
                }
                .padding(.top, NotebookSpacing.xs)
            } label: {
                Text(l10n.feedManualDurationsTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .tint(palette.accent)
            .padding(NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
        }
    }

    private var bottleDetailsSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(l10n.feedBottleContentTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        bottleContentChip(.breastMilk, title: l10n.feedBottleBreastMilk)
                        bottleContentChip(.formula, title: l10n.feedBottleFormula)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        bottleContentChip(.breastMilk, title: l10n.feedBottleBreastMilk)
                        bottleContentChip(.formula, title: l10n.feedBottleFormula)
                    }
                }
            }

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(l10n.feedVolumeUnitTitle(unit: volumeUnit))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs) {
                    Button(l10n.feedVolumeUnspecified(unit: volumeUnit)) {
                        volumeMl = nil
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: volumeMl == nil,
                            accent: palette.accent
                        )
                    )

                    if volumeUnit == .ml {
                        ForEach(mlPresets, id: \.self) { ml in
                            Button("\(ml) ml") {
                                volumeMl = (volumeMl == ml) ? nil : ml
                            }
                            .buttonStyle(
                                NurseryChipButtonStyle(
                                    palette: palette,
                                    isSelected: volumeMl == ml,
                                    accent: palette.accent
                                )
                            )
                        }
                    } else {
                        ForEach(ozPresets, id: \.self) { ozVal in
                            let targetMl = VolumeUnit.ozToMl(ozVal)
                            let label = SerbianFormatter.formatVolume(ml: targetMl, unit: .oz, locale: locale)
                            Button(label) {
                                volumeMl = (volumeMl == targetMl) ? nil : targetMl
                            }
                            .buttonStyle(
                                NurseryChipButtonStyle(
                                    palette: palette,
                                    isSelected: volumeMl == targetMl,
                                    accent: palette.accent
                                )
                            )
                        }
                    }
                }

                if volumeUnit == .ml {
                    Stepper(
                        value: Binding(
                            get: { volumeMl ?? 90 },
                            set: { volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, $0)) }
                        ),
                        in: EventValidator.minVolumeMl...EventValidator.maxVolumeMl,
                        step: 5
                    ) {
                        Text(volumeMl.map { SerbianFormatter.formatVolume(ml: $0, unit: .ml, locale: locale) }
                            ?? l10n.feedVolumeUnspecified(unit: .ml))
                            .font(.headline)
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryText)
                    }
                    .padding(.top, NotebookSpacing.xxs)
                } else {
                    Stepper(
                        value: Binding(
                            get: { volumeMl.map { SerbianFormatter.mlToOz($0) } ?? 3.0 },
                            set: { newOz in
                                let clamped = min(16.5, max(0.5, newOz))
                                volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, VolumeUnit.ozToMl(clamped)))
                            }
                        ),
                        in: 0.5...16.5,
                        step: 0.5
                    ) {
                        Text(volumeMl.map { SerbianFormatter.formatVolume(ml: $0, unit: .oz, locale: locale) }
                            ?? l10n.feedVolumeUnspecified(unit: .oz))
                            .font(.headline)
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryText)
                    }
                    .padding(.top, NotebookSpacing.xxs)
                }
            }
        }
    }

    // MARK: - Tajmer dojenja

    @ViewBuilder
    private var nursingTimerContent: some View {
        if let draft = store.home.activeFeed {
            TimelineView(.periodic(from: .now, by: draft.isPaused ? 20.0 : 1.0)) { context in
                let now = context.date
                let counts = draft.elapsedSeconds(at: now)
                let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: store.currentTimeZone)
                let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(draft.isPaused
                            ? "\(l10n.feedInProgressTitle) · \(l10n.feedPausedBadge)"
                            : l10n.feedInProgressTitle)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(palette.accent)

                        Text("\(l10n.sleepStartedAtPrefix) \(startedClock) · \(l10n.feedTotalLabel): \(formatMS(counts.total))")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityValue(spokenTotal)
                    }

                    if draft.hasClockRollback(at: now) {
                        Text(l10n.feedClockRollbackNotice)
                            .font(.footnote)
                            .foregroundStyle(palette.warningAccent)
                            .padding(NotebookSpacing.sm)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(palette.elevatedSurface))
                    } else if draft.isLongRunning(at: now) {
                        Text(l10n.feedLongRunningNotice)
                            .font(.footnote)
                            .foregroundStyle(palette.warningAccent)
                            .padding(NotebookSpacing.sm)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(palette.elevatedSurface))
                    }

                    activeSideButtons(draft: draft, counts: counts)

                    Button {
                        Task {
                            let cleanNote = sanitizeNoteField(timerNoteText)
                            let ok = await store.stopFeedTimer(note: cleanNote)
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.feedSaveNursingAction)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: 52
                        )
                    )
                    .disabled(store.isSubmitting)
                    .accessibilityIdentifier("feed.sheet.saveNursing")

                    Button {
                        Task { _ = await store.togglePauseFeedTimer() }
                    } label: {
                        Text(draft.isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: NotebookSpacing.minHitTarget
                        )
                    )
                    .disabled(store.isSubmitting)

                    noteInputSection(title: l10n.noteOptionalTitle, text: $timerNoteText, palette: palette)

                    Button {
                        Task {
                            await store.discardFeedTimer()
                            dismiss()
                        }
                    } label: {
                        Text(l10n.feedDiscardTimerAction)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: NotebookSpacing.minHitTarget,
                            foregroundColor: palette.warningAccent
                        )
                    )
                    .disabled(store.isSubmitting)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                Text(l10n.timeSectionTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)],
                    alignment: .leading,
                    spacing: NotebookSpacing.xs
                ) {
                    ForEach(FeedTimerStartOffset.allCases) { opt in
                        Button(opt.title(l10n)) {
                            timerStartOffset = opt
                        }
                        .buttonStyle(
                            NurseryChipButtonStyle(
                                palette: palette,
                                isSelected: timerStartOffset == opt,
                                accent: palette.accent
                            )
                        )
                    }
                }

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.sm) {
                        startSideButton(.left, title: l10n.feedLeftSideButton)
                        startSideButton(.right, title: l10n.feedRightSideButton)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        startSideButton(.left, title: l10n.feedLeftSideButton)
                        startSideButton(.right, title: l10n.feedRightSideButton)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func activeSideButtons(
        draft: ActiveFeedDraft,
        counts: (left: Int, right: Int, total: Int)
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.sm) {
                liveSideButton(side: .left, title: l10n.feedLeftSideButton, seconds: counts.left, draft: draft)
                liveSideButton(side: .right, title: l10n.feedRightSideButton, seconds: counts.right, draft: draft)
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                liveSideButton(side: .left, title: l10n.feedLeftSideButton, seconds: counts.left, draft: draft)
                liveSideButton(side: .right, title: l10n.feedRightSideButton, seconds: counts.right, draft: draft)
            }
        }
    }

    private func liveSideButton(
        side: BreastSide,
        title: String,
        seconds: Int,
        draft: ActiveFeedDraft
    ) -> some View {
        let isActive = draft.activeSide == side
        let isRunning = isActive && !draft.isPaused
        let bgColor = isActive ? palette.accent : palette.surface
        let fgColor = isActive ? palette.onAccentText : palette.primaryText
        let border = isActive ? palette.accent : palette.border
        let spokenDuration = SerbianFormatter.formatDuration(seconds: TimeInterval(seconds), locale: locale)
        let accessibilityValueText = (isActive && draft.isPaused)
            ? "\(spokenDuration), \(l10n.feedPausedBadge)"
            : spokenDuration

        return Button {
            Task {
                if isActive {
                    _ = await store.togglePauseFeedTimer()
                } else {
                    _ = await store.switchFeedTimerSide(to: side)
                }
            }
        } label: {
            VStack(spacing: NotebookSpacing.xxs) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(formatMS(seconds))
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                if isRunning {
                    Text("●")
                        .font(.caption2)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(fgColor)
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(NotebookSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .fill(bgColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(store.isSubmitting)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(formatMS(seconds))")
        .accessibilityValue(accessibilityValueText)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    private func startSideButton(_ side: BreastSide, title: String) -> some View {
        Button {
            Task {
                let startedAt = timerStartOffset.resolve(relativeTo: store.currentNow)
                _ = await store.startFeedTimer(side: side, startedAtUtc: startedAt)
            }
        } label: {
            VStack(spacing: NotebookSpacing.xxs) {
                Text(title)
                    .font(.headline.weight(.semibold))
                Text(timerStartOffset.title(l10n))
                    .font(.footnote)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: 64
            )
        )
        .disabled(store.isSubmitting)
    }

    // MARK: - Actions & Chips

    private func saveQuickFeed() {
        Task {
            let cleanNote = sanitizeNoteField(noteText)
            let lSec = (method == .breast && leftDurationMinutes > 0) ? leftDurationMinutes * 60 : nil
            let rSec = (method == .breast && rightDurationMinutes > 0) ? rightDurationMinutes * 60 : nil
            let details = FeedDetails(
                method: method,
                breastSide: method == .breast ? breastSide : nil,
                leftDurationSeconds: lSec,
                rightDurationSeconds: rSec,
                endedAtUtc: nil,
                bottleContent: method == .bottle ? bottleContent : nil,
                volumeMl: method == .bottle ? volumeMl : nil,
                note: cleanNote
            )
            let ok = await store.logFeed(
                offset: offsetChoice.toQuickTimeOffset(customDate: customDate),
                details: details
            )
            if ok { dismiss() }
        }
    }

    private func methodChip(_ value: FeedMethod, title: String) -> some View {
        Button {
            if method == value {
                method = nil
                breastSide = nil
                leftDurationMinutes = 0
                rightDurationMinutes = 0
                bottleContent = nil
                volumeMl = nil
            } else {
                method = value
                if value == .breast {
                    bottleContent = nil
                    volumeMl = nil
                } else {
                    breastSide = nil
                    leftDurationMinutes = 0
                    rightDurationMinutes = 0
                }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: method == value,
                accent: palette.accent
            )
        )
    }

    private func sideChip(_ side: BreastSide, title: String) -> some View {
        Button {
            breastSide = (breastSide == side) ? nil : side
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: breastSide == side,
                accent: palette.accent
            )
        )
    }

    private func bottleContentChip(_ content: BottleContent, title: String) -> some View {
        Button {
            bottleContent = (bottleContent == content) ? nil : content
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: bottleContent == content,
                accent: palette.accent
            )
        )
    }

    private func formatMS(_ seconds: Int) -> String {
        let total = max(0, seconds)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}

// MARK: - DiaperCaptureSheet (2-Tap Instant + Optional StoolNote & Note)

public struct DiaperCaptureSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @State private var showEarlierTime: Bool = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customDate: Date
    @State private var selectedStoolNote: StoolNote? = nil
    @State private var noteText: String = ""

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._customDate = State(initialValue: store.currentNow)
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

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

                    EarlierTimeDisclosureSection(
                        isExpanded: $showEarlierTime,
                        choice: $offsetChoice,
                        customDate: $customDate,
                        maxDate: store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds)),
                        palette: palette,
                        l10n: l10n
                    )

                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        Text(l10n.diaperTypeTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        instantDiaperButton(
                            title: l10n.diaperWet,
                            diaperType: .wet,
                            isFilledPrimary: false
                        )
                        instantDiaperButton(
                            title: l10n.diaperDirty,
                            diaperType: .dirty,
                            isFilledPrimary: false
                        )
                        instantDiaperButton(
                            title: l10n.diaperBoth,
                            diaperType: .both,
                            isFilledPrimary: false
                        )
                        instantDiaperButton(
                            title: l10n.diaperUnspecifiedSave,
                            diaperType: nil,
                            isFilledPrimary: true
                        )
                    }

                    NotebookHairlineDivider(palette: palette)

                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        Text(l10n.stoolNoteTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)],
                            alignment: .leading,
                            spacing: NotebookSpacing.xs
                        ) {
                            ForEach(StoolNote.allCases, id: \.self) { stool in
                                let info = SerbianFormatter.formatStoolNote(stool, locale: locale)
                                Button {
                                    selectedStoolNote = (selectedStoolNote == stool) ? nil : stool
                                } label: {
                                    Text(info.label)
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(
                                    NurseryChipButtonStyle(
                                        palette: palette,
                                        isSelected: selectedStoolNote == stool,
                                        accent: palette.accent
                                    )
                                )
                            }
                        }

                        if let selectedStoolNote {
                            let info = SerbianFormatter.formatStoolNote(selectedStoolNote, locale: locale)
                            Text(info.observationNote)
                                .font(.footnote)
                                .foregroundStyle(palette.secondaryText)
                                .padding(NotebookSpacing.sm)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(palette.elevatedSurface)
                                )
                        }
                    }

                    noteInputSection(title: l10n.noteOptionalTitle, text: $noteText, palette: palette)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.actionDiaper)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    @ViewBuilder
    private func instantDiaperButton(
        title: String,
        diaperType: DiaperType?,
        isFilledPrimary: Bool
    ) -> some View {
        let button = Button {
            Task {
                let allowsStool = (diaperType == .dirty || diaperType == .both)
                let details = DiaperDetails(
                    diaperType: diaperType,
                    stoolNote: allowsStool ? selectedStoolNote : nil,
                    note: sanitizeNoteField(noteText)
                )
                let ok = await store.logDiaper(
                    offset: offsetChoice.toQuickTimeOffset(customDate: customDate),
                    details: details
                )
                if ok { dismiss() }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity, alignment: isFilledPrimary ? .center : .leading)
        }
        .disabled(store.isSubmitting)

        if isFilledPrimary {
            button.buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: 52
                )
            )
        } else {
            button.buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: 52
                )
            )
        }
    }
}

// MARK: - SleepCaptureSheet & EditActiveSleepSheet

public struct SleepCaptureSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let editingActiveSleep: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var showEarlierTime: Bool = false
    @State private var showCompletedBackfill: Bool = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customTimerStart: Date
    @State private var timerTags: [SleepTag] = []

    @State private var completedStart: Date
    @State private var completedEnd: Date
    @State private var completedTags: [SleepTag] = []
    @State private var completedNote: String = ""

    public init(
        store: AppStore,
        palette: NurseryPalette,
        editingActiveSleep: Bool
    ) {
        self.store = store
        self.palette = palette
        self.editingActiveSleep = editingActiveSleep
        let now = store.currentNow
        self._customTimerStart = State(initialValue: now)
        self._completedStart = State(initialValue: now.addingTimeInterval(-3600))
        self._completedEnd = State(initialValue: now)
    }

    private var l10n: L10n { store.l10n }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        if editingActiveSleep || store.home.activeSleep != nil {
            EditActiveSleepSheet(store: store, palette: palette)
        } else {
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

                        idleSleepSection
                    }
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.vertical, NotebookSpacing.md)
                }
                .background(palette.background)
                .navigationTitle(l10n.actionSleep)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(l10n.cancelAction) { dismiss() }
                            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                    }
                }
            }
            .preferredColorScheme(palette.colorScheme)
        }
    }

    private var idleSleepSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            Button {
                Task {
                    let startDate = offsetChoice.toQuickTimeOffset(customDate: customTimerStart)
                        .resolve(relativeTo: store.currentNow)
                    let ok = await store.startSleep(startedAtUtc: startDate, tags: timerTags)
                    if ok { dismiss() }
                }
            } label: {
                Text(l10n.sleepStartButton)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: 52
                )
            )
            .disabled(store.isSubmitting)
            .accessibilityIdentifier("sleep.sheet.startTimer")

            EarlierTimeDisclosureSection(
                isExpanded: $showEarlierTime,
                choice: $offsetChoice,
                customDate: $customTimerStart,
                maxDate: maxAllowedDate,
                palette: palette,
                l10n: l10n
            )

            SleepTagSelector(
                selectedTags: $timerTags,
                palette: palette,
                l10n: l10n
            )

            NotebookHairlineDivider(palette: palette)

            DisclosureGroup(isExpanded: $showCompletedBackfill) {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    VStack(spacing: 0) {
                        datePickerRow(title: l10n.sleepStartLabel, selection: $completedStart)
                        NotebookHairlineDivider(palette: palette)
                        datePickerRow(title: l10n.sleepEndLabel, selection: $completedEnd)
                    }
                    .notebookLedgerSurface(palette: palette)

                    SleepTagSelector(
                        selectedTags: $completedTags,
                        palette: palette,
                        l10n: l10n
                    )

                    noteInputSection(title: l10n.noteOptionalTitle, text: $completedNote, palette: palette)

                    Button {
                        Task {
                            let ok = await store.logCompletedSleep(
                                startedAtUtc: completedStart,
                                endedAtUtc: completedEnd,
                                tags: completedTags,
                                note: sanitizeNoteField(completedNote)
                            )
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.sleepSaveCompletedButton)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: 52
                        )
                    )
                    .disabled(store.isSubmitting)
                }
                .padding(.top, NotebookSpacing.sm)
            } label: {
                Text(l10n.sleepModeCompleted)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .tint(palette.accent)
            .padding(NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
        }
    }

    @ViewBuilder
    private func datePickerRow(title: String, selection: Binding<Date>) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                DatePicker(
                    title,
                    selection: selection,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
                DatePicker(
                    title,
                    selection: selection,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .padding(NotebookSpacing.md)
        }
    }
}

public struct EditActiveSleepSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @State private var activeStartEdit: Date
    @State private var activeTags: [SleepTag]
    @State private var stopNote: String = ""

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._activeStartEdit = State(initialValue: store.home.activeSleep?.startedAtUtc ?? store.currentNow)
        self._activeTags = State(initialValue: store.home.activeSleep?.tags ?? [])
    }

    private var l10n: L10n { store.l10n }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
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

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.sleepStartLabel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        DatePicker(
                            l10n.sleepStartLabel,
                            selection: $activeStartEdit,
                            in: ...maxAllowedDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .labelsHidden()
                        .tint(palette.accent)
                        .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .nurseryCard(palette: palette)

                    SleepTagSelector(
                        selectedTags: $activeTags,
                        palette: palette,
                        l10n: l10n
                    )

                    Button {
                        Task {
                            let ok = await store.updateActiveSleep(startedAtUtc: activeStartEdit, tags: activeTags)
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.sleepUpdateStartButton)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: 52
                        )
                    )
                    .disabled(store.isSubmitting)

                    noteInputSection(title: l10n.noteOptionalTitle, text: $stopNote, palette: palette)

                    Button {
                        Task {
                            let updatedOk = await store.updateActiveSleep(startedAtUtc: activeStartEdit, tags: activeTags)
                            guard updatedOk else { return }
                            let ok = await store.stopSleep(note: sanitizeNoteField(stopNote))
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.sleepStopAction)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: 52
                        )
                    )
                    .disabled(store.isSubmitting)

                    Button {
                        Task {
                            await store.discardSleep()
                            dismiss()
                        }
                    } label: {
                        Text(l10n.sleepDiscardTimerAction)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: 52,
                            foregroundColor: palette.warningAccent
                        )
                    )
                    .disabled(store.isSubmitting)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.sleepEditActiveTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }
}

// MARK: - Shared Helpers

private struct SleepTagSelector: View {
    @Binding var selectedTags: [SleepTag]
    let palette: NurseryPalette
    let l10n: L10n

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.sleepTagsTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 112), spacing: NotebookSpacing.xs)],
                alignment: .leading,
                spacing: NotebookSpacing.xs
            ) {
                ForEach(SleepTag.allCases, id: \.self) { tag in
                    let isSelected = selectedTags.contains(tag)
                    Button {
                        if isSelected {
                            selectedTags.removeAll { $0 == tag }
                        } else {
                            selectedTags.append(tag)
                        }
                    } label: {
                        Text(l10n.sleepTagTitle(tag))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: isSelected,
                            accent: palette.accent
                        )
                    )
                }
            }
        }
    }
}

@ViewBuilder
private func noteInputSection(title: String, text: Binding<String>, palette: NurseryPalette) -> some View {
    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
        Text(title)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.secondaryText)

        notebookTextField(title, text: text, palette: palette)

        if !text.wrappedValue.isEmpty {
            Text("\(text.wrappedValue.count)/\(EventValidator.maxNoteLength)")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(text.wrappedValue.count > EventValidator.maxNoteLength ? palette.warningAccent : palette.secondaryText)
        }
    }
}

private func sanitizeNoteField(_ raw: String) -> String? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
}
