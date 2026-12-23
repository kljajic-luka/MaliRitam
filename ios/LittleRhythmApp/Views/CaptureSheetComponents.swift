import LittleRhythmCore
import SwiftUI

enum QuickOffsetChoice: String, CaseIterable, Identifiable, Sendable {
    case now
    case minutes5
    case minutes15
    case minutes30
    case custom

    var id: String { rawValue }

    func toQuickTimeOffset(customDate: Date) -> QuickTimeOffset {
        switch self {
        case .now: return .now
        case .minutes5: return .minutesAgo(5)
        case .minutes15: return .minutesAgo(15)
        case .minutes30: return .minutesAgo(30)
        case .custom: return .custom(customDate)
        }
    }

    func title(_ l10n: L10n) -> String {
        switch self {
        case .now: return l10n.offsetNow
        case .minutes5: return l10n.offset5m
        case .minutes15: return l10n.offset15m
        case .minutes30: return l10n.offset30m
        case .custom: return l10n.offsetCustom
        }
    }
}

enum FeedTimerStartOffset: Int, CaseIterable, Identifiable, Sendable {
    case now = 0
    case minutes5 = 5
    case minutes10 = 10
    case minutes15 = 15
    case minutes30 = 30

    var id: Int { rawValue }

    func title(_ l10n: L10n) -> String {
        switch self {
        case .now: return l10n.offsetNow
        case .minutes5: return l10n.offset5m
        case .minutes10: return l10n.offset10m
        case .minutes15: return l10n.offset15m
        case .minutes30: return l10n.offset30m
        }
    }

    func resolve(relativeTo now: Date) -> Date {
        rawValue == 0 ? now : now.addingTimeInterval(-TimeInterval(rawValue * 60))
    }
}

struct CaptureSectionLabel: View {
    let text: String
    let palette: NurseryPalette

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.secondaryText)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct CaptureSheetScaffold<Content: View>: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let title: String
    var didCommit: Bool = false
    /// The content scrolls and shows a refused save itself, on the plain sheet of an edit.
    var isFullForm: Bool = false
    @ViewBuilder let content: () -> Content

    @Environment(\.dismiss) private var dismiss
    @State private var openedAt: Date?

    var body: some View {
        NavigationStack {
            Group {
                if isFullForm {
                    content()
                } else {
                    scrollingContent
                }
            }
            .background(background)
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(background, for: .navigationBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(store.l10n.cancelAction) {
                        dismissActiveKeyboard()
                        dismiss()
                    }
                }
                // A full form keeps Save right above the keyboard, where this button would lie on it.
                if !isFullForm {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button(store.l10n.doneAction) { dismissActiveKeyboard() }
                            .font(.body.weight(.semibold))
                    }
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
        .onAppear {
            if openedAt == nil {
                openedAt = store.clock.now
            }
        }
        .onDisappear {
            guard !didCommit, let openedAt else { return }
            store.recordSheetAbandonment(dwellSeconds: store.clock.now.timeIntervalSince(openedAt))
        }
    }

    private var background: Color { isFullForm ? palette.background : palette.sheetBackground }

    private var scrollingContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                if let errorMessage = store.lastErrorMessage {
                    InlineErrorBanner(message: errorMessage, closeTitle: store.l10n.closeAction, palette: palette) {
                        store.dismissError()
                    }
                }

                content()
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

struct EarlierTimeDisclosureSection: View {
    @Binding var isExpanded: Bool
    @Binding var choice: QuickOffsetChoice
    @Binding var customDate: Date
    let now: Date
    let maxDate: Date
    let stepMinutes: Int
    let timeZone: TimeZone
    let palette: NurseryPalette
    let l10n: L10n
    let haptics: NurseryHaptics
    let hapticsEnabled: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var selectedDateBinding: Binding<Date> {
        Binding(
            get: { choice.toQuickTimeOffset(customDate: customDate).resolve(relativeTo: now) },
            set: { newDate in
                customDate = newDate
                let minutesAgo = BackfillScrubberMath.minutesAgo(for: newDate, now: now)
                if BackfillScrubberMath.isWithinScrubberWindow(newDate, now: now), minutesAgo == 0 {
                    choice = .now
                } else {
                    choice = .custom
                }
            }
        )
    }

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            MagneticBackfillScrubber(
                date: selectedDateBinding,
                now: now,
                maxDate: now,
                pickerMaxDate: maxDate,
                stepMinutes: stepMinutes,
                timeZone: timeZone,
                palette: palette,
                l10n: l10n,
                haptics: haptics,
                hapticsEnabled: hapticsEnabled
            ) { minutes in
                switch minutes {
                case 0: choice = .now
                case 5: choice = .minutes5
                case 15: choice = .minutes15
                case 30: choice = .minutes30
                default: choice = .custom
                }
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            disclosureHeader
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(.horizontal, NotebookSpacing.sm)
        .padding(.vertical, NotebookSpacing.xs)
        .background(controlShape.fill(palette.surface))
        .overlay(controlShape.stroke(palette.border, lineWidth: 1))
        .motion(.select, value: isExpanded)
    }

    private var controlShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
    }

    @ViewBuilder
    private var disclosureHeader: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                headerTitleText
                if choice != .now {
                    headerChoiceText
                }
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                headerTitleText
                Spacer(minLength: NotebookSpacing.xs)
                if choice != .now {
                    headerChoiceText
                }
            }
        }
    }

    private var headerTitleText: some View {
        HStack(spacing: NotebookSpacing.xs) {
            Image(systemName: "clock")
                .font(.subheadline.weight(.regular))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.secondaryText)
                .accessibilityHidden(true)
            Text(l10n.enterEarlierTimeAction)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var headerChoiceText: some View {
        let summary =
            choice == .custom
            ? SerbianFormatter.formatClock24(customDate, in: timeZone)
            : choice.title(l10n)
        return Text(summary)
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(palette.accent)
            .multilineTextAlignment(.leading).lineLimit(nil).fixedSize(horizontal: false, vertical: true)
    }
}

struct SleepTagSelector: View {
    @Binding var selectedTags: [SleepTag]
    let palette: NurseryPalette
    let l10n: L10n

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var gridColumns: [GridItem] {
        dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 112), spacing: NotebookSpacing.xs)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            CaptureSectionLabel(text: l10n.sleepTagsTitle, palette: palette)

            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: NotebookSpacing.xs) {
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
        .haptic(.selection, trigger: selectedTags)
        .motion(.select, value: selectedTags)
    }
}

struct CaptureNoteInputSection: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            CaptureSectionLabel(text: title, palette: palette)

            notebookTextField(placeholder, text: $text, palette: palette)

            if !text.isEmpty {
                let isOverLimit = text.count > EventValidator.maxNoteLength
                Text("\(text.count)/\(EventValidator.maxNoteLength)")
                    .calmCaption(design: .rounded, weight: .semibold).monospacedDigit()
                    .foregroundStyle(isOverLimit ? palette.warningAccent : palette.secondaryText)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

func sanitizeCaptureNote(_ raw: String) -> String? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
}
