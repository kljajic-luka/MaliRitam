import LittleRhythmCore
import SwiftUI

/// One bottle, new or saved (`FD #32`, Q11): the amount first, everything else as rows below it, and Save always in view.
/// The caller says what stands under the amount and what Save does.
struct BottleEntryForm<SaveButton: View>: View {
    private enum Row: Hashable {
        case time
        case contents
        case method
        case note
    }

    let store: AppStore
    let palette: NurseryPalette
    @Binding var draft: EventEditDraft
    /// Kept apart from the draft, because a new bottle runs with the clock until the parent picks a time.
    @Binding var occurredAt: Date
    var caption: String?
    /// The amount the sheet opened with.
    let startMl: Int?
    /// Goes up with every refused save, because the same reason twice does not change the message.
    let refusedSaves: Int
    @ViewBuilder let saveButton: SaveButton

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var openRow: Row?

    private static var errorAnchor: String { "bottle.form.error" }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(message: errorMessage, closeTitle: l10n.closeAction, palette: palette) {
                            store.dismissError()
                        }
                        .id(Self.errorAnchor)
                    }
                    if draft.feedMethod == .breast {
                        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                            CaptureSectionLabel(text: l10n.feedSideTitle, palette: palette)
                            EventEditBreastDetails(draft: $draft, locale: locale, l10n: l10n, palette: palette)
                        }
                    } else {
                        BottleAmountControl(
                            volumeMl: $draft.volumeMl, caption: caption, startMl: startMl, volumeUnit: volumeUnit,
                            l10n: l10n, palette: palette)
                    }
                    rows
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.xs)
            }
            .scrollDismissesKeyboard(.interactively)
            // An opened row must not end up under Save. One turn later its new height is known.
            .onChange(of: openRow) { _, row in
                guard let row else { return }
                Task { @MainActor in proxy.scrollTo(row) }
            }
            // A choice can make its row taller, so the chosen button must not slide under Save.
            .onChange(of: draft.bottleContent) {
                Task { @MainActor in proxy.scrollTo(Row.contents) }
            }
            .onChange(of: draft.feedMethod) {
                Task { @MainActor in proxy.scrollTo(Row.method) }
            }
            // What is being typed stays above Save, when the keyboard comes up and as the note grows.
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)) { _ in
                guard openRow == .note else { return }
                proxy.scrollTo(Row.note, anchor: .bottom)
            }
            .onChange(of: draft.noteDraft) {
                Task { @MainActor in proxy.scrollTo(Row.note, anchor: .bottom) }
            }
            // A refused save must be seen, also when the parent has scrolled down to the note.
            .onChange(of: refusedSaves) {
                dismissActiveKeyboard()
                Task { @MainActor in proxy.scrollTo(Self.errorAnchor, anchor: .top) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            saveButton
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.sm)
                .background(palette.background)
        }
    }

    // MARK: - Rows

    private var rows: some View {
        VStack(spacing: 0) {
            row(.time, title: l10n.timeSectionTitle, value: timeText) { timeControl }
            if draft.feedMethod != .breast {
                NotebookHairlineDivider(palette: palette)
                row(.contents, title: l10n.editRowContents, value: contentsText) {
                    chips([BottleContent.breastMilk, .formula], title: contentsTitle, selected: draft.bottleContent) {
                        draft.bottleContent = draft.bottleContent == $0 ? nil : $0
                    }
                }
            }
            NotebookHairlineDivider(palette: palette)
            row(.method, title: l10n.editRowMethod, value: methodTitle(draft.feedMethod ?? .bottle)) {
                chips([FeedMethod.breast, .bottle], title: methodTitle, selected: draft.feedMethod) {
                    draft.feedMethod = $0
                }
            }
            NotebookHairlineDivider(palette: palette)
            row(.note, title: l10n.editRowNote, value: draft.noteDraft.isEmpty ? nil : "✓", spoken: draft.noteDraft) {
                EventEditNoteSection(noteDraft: $draft.noteDraft, locale: locale, palette: palette)
            }
        }
        .notebookLedgerSurface(palette: palette)
        .motion(.select, value: openRow)
    }

    /// One row, closed to its title and value. Opening it closes the other one.
    private func row<Content: View>(
        _ row: Row, title: String, value: String?, spoken: String? = nil, @ViewBuilder content: () -> Content
    ) -> some View {
        let isOpen = openRow == row
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                dismissActiveKeyboard()
                openRow = isOpen ? nil : row
            } label: {
                rowLabel(title: title, value: value)
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(
                l10n.editRowSpoken(value == nil ? l10n.editRowUnset : spoken ?? value ?? "", isOpen: isOpen)
            )
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("bottle.row.\(row)")

            if isOpen {
                content()
                    .padding(.horizontal, NotebookSpacing.md)
                    .padding(.bottom, NotebookSpacing.md)
            }
        }
        .id(row)
    }

    @ViewBuilder
    private func rowLabel(title: String, value: String?) -> some View {
        let titleText = Text(title).font(.subheadline).foregroundStyle(palette.primaryText)
        let valueText = Text(value ?? l10n.editRowUnset)
            .font(.subheadline.weight(value == nil ? .regular : .semibold))
            .monospacedDigit()
            .foregroundStyle(value == nil ? palette.secondaryText : palette.primaryText)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    titleText
                    valueText
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    titleText
                    Spacer(minLength: NotebookSpacing.xs)
                    valueText.multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.xs)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
    }

    @ViewBuilder
    private func chips<Value: Hashable>(
        _ values: [Value], title: @escaping (Value) -> String, selected: Value?, onTap: @escaping (Value) -> Void
    ) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
            : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
        layout {
            ForEach(values, id: \.self) { value in
                Button {
                    onTap(value)
                } label: {
                    Text(title(value)).frame(maxWidth: .infinity)
                }
                .buttonStyle(
                    NurseryChipButtonStyle(palette: palette, isSelected: selected == value, accent: palette.accent)
                )
                .accessibilityAddTraits(selected == value ? .isSelected : [])
            }
        }
    }

    // MARK: - Row values

    /// The clock time, with the day in front when it was not today.
    private var timeText: String {
        let timeZone = store.currentTimeZone
        let clock = SerbianFormatter.formatClock24(occurredAt, in: timeZone)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard !calendar.isDate(occurredAt, inSameDayAs: store.currentNow) else { return clock }
        let day = SerbianFormatter.formatDayHeading(
            for: CheckupSnapshot.localDateKey(for: occurredAt, calendar: calendar),
            now: store.currentNow, timeZone: timeZone, locale: locale)
        return "\(day) · \(clock)"
    }

    /// Today's full time control, with its slider and older date.
    private var timeControl: some View {
        MagneticBackfillScrubber(
            date: $occurredAt,
            now: store.currentNow,
            maxDate: store.currentNow,
            pickerMaxDate: store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds)),
            stepMinutes: store.preferences.manualTimeStepMinutes,
            timeZone: store.currentTimeZone,
            palette: palette,
            l10n: l10n,
            haptics: store.haptics,
            hapticsEnabled: store.preferences.hapticsEnabled
        )
    }

    private var contentsText: String? { draft.bottleContent.map(contentsTitle) }

    private func contentsTitle(_ content: BottleContent) -> String {
        content == .formula ? l10n.feedBottleFormula : l10n.feedBottleBreastMilk
    }

    private func methodTitle(_ method: FeedMethod) -> String {
        method == .breast ? l10n.feedMethodBreast : l10n.feedMethodBottle
    }
}
