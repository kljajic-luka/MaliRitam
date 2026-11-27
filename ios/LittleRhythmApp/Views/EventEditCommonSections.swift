import LittleRhythmCore
import SwiftUI

struct EventEditDateSection: View {
    private enum SleepEndpoint: Hashable {
        case start
        case end
    }

    let isSleep: Bool
    @Binding var occurredAtUtc: Date
    @Binding var sleepEndedAtUtc: Date
    let now: Date
    let maxAllowedDate: Date
    let stepMinutes: Int
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette
    let haptics: NurseryHaptics
    let hapticsEnabled: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var sleepEndpoint: SleepEndpoint = .start

    private var isRecentSleep: Bool {
        BackfillScrubberMath.isWithinScrubberWindow(occurredAtUtc, now: now)
            && BackfillScrubberMath.isWithinScrubberWindow(sleepEndedAtUtc, now: now)
    }

    var body: some View {
        if isSleep {
            if isRecentSleep {
                recentSleepScrubberCard
            } else {
                VStack(spacing: 0) {
                    dateRow(title: l10n.sleepStartLabel, selection: $occurredAtUtc)
                    NotebookHairlineDivider(palette: palette)
                    dateRow(title: l10n.sleepEndLabel, selection: $sleepEndedAtUtc)
                }
                .notebookLedgerSurface(palette: palette)
            }
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.timeSectionTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                MagneticBackfillScrubber(
                    date: $occurredAtUtc,
                    now: now,
                    maxDate: now,
                    pickerMaxDate: maxAllowedDate,
                    stepMinutes: stepMinutes,
                    timeZone: timeZone,
                    palette: palette,
                    l10n: l10n,
                    haptics: haptics,
                    hapticsEnabled: hapticsEnabled
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)
        }
    }

    private var recentSleepScrubberCard: some View {
        let startClock = SerbianFormatter.formatClock24(occurredAtUtc, in: timeZone)
        let endClock = SerbianFormatter.formatClock24(sleepEndedAtUtc, in: timeZone)
        let activeBinding = Binding<Date>(
            get: { sleepEndpoint == .start ? occurredAtUtc : sleepEndedAtUtc },
            set: { candidate in
                if sleepEndpoint == .start {
                    let windowFloor = now.addingTimeInterval(-TimeInterval(BackfillScrubberMath.maxMinutes * 60))
                    if candidate < windowFloor {
                        let maxStart = min(now, sleepEndedAtUtc).addingTimeInterval(-60)
                        occurredAtUtc = min(candidate, maxStart)
                    } else {
                        occurredAtUtc = BackfillScrubberMath.clampedSleepStart(
                            candidate,
                            end: sleepEndedAtUtc,
                            now: now
                        )
                    }
                } else {
                    sleepEndedAtUtc = BackfillScrubberMath.clampedSleepEnd(candidate, start: occurredAtUtc, now: now)
                }
            }
        )
        let minBound: Date? = sleepEndpoint == .end ? min(now, occurredAtUtc.addingTimeInterval(60)) : nil
        let maxBound: Date = sleepEndpoint == .start ? min(now, sleepEndedAtUtc.addingTimeInterval(-60)) : now

        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Picker("", selection: $sleepEndpoint) {
                Text(l10n.sleepStartLabel).tag(SleepEndpoint.start)
                Text(l10n.sleepEndLabel).tag(SleepEndpoint.end)
            }
            .pickerStyle(.segmented)
            .haptic(.selection, trigger: sleepEndpoint, enabled: hapticsEnabled)

            Text("\(l10n.sleepStartLabel) \(startClock) · \(l10n.sleepEndLabel) \(endClock)")
                .font(.footnote.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)

            MagneticBackfillScrubber(
                date: activeBinding,
                now: now,
                minDate: minBound,
                maxDate: maxBound,
                pickerMaxDate: sleepEndpoint == .start ? maxBound : maxAllowedDate,
                stepMinutes: stepMinutes,
                timeZone: timeZone,
                palette: palette,
                l10n: l10n,
                haptics: haptics,
                hapticsEnabled: hapticsEnabled
            )
            .id(sleepEndpoint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
    }

    @ViewBuilder
    private func dateRow(title: String, selection: Binding<Date>) -> some View {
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

struct EventEditSleepSection: View {
    @Binding var sleepTags: Set<SleepTag>
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(locale == .srLatn ? "Oznake spavanja (opciono)" : "Sleep tags (optional)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)],
                spacing: NotebookSpacing.xs
            ) {
                ForEach(SleepTag.allCases, id: \.rawValue) { tag in
                    let isSelected = sleepTags.contains(tag)
                    Button(sleepTagLabel(tag)) {
                        if isSelected {
                            sleepTags.remove(tag)
                        } else {
                            sleepTags.insert(tag)
                        }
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

    private func sleepTagLabel(_ tag: SleepTag) -> String {
        switch tag {
        case .crib: return l10n.sleepTagCrib
        case .contact: return l10n.sleepTagContact
        case .stroller: return l10n.sleepTagStroller
        case .activeTwitchy: return l10n.sleepTagActive
        }
    }
}

struct EventEditTummyTimeSection: View {
    @Binding var tummyDurationMinutes: Int
    let locale: AppLocale
    let palette: NurseryPalette

    private let tummyPresets = [3, 5, 10, 15]

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(locale == .srLatn ? "Trajanje (min)" : "Duration (min)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 84), spacing: NotebookSpacing.xs)],
                spacing: NotebookSpacing.xs
            ) {
                ForEach(tummyPresets, id: \.self) { mins in
                    Button("\(mins) min") {
                        tummyDurationMinutes = mins
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: tummyDurationMinutes == mins,
                            accent: palette.accent
                        )
                    )
                }
            }

            Stepper(
                value: $tummyDurationMinutes,
                in: EventValidator.minTummyTimeMinutes...EventValidator.maxTummyTimeMinutes,
                step: 1
            ) {
                Text("\(tummyDurationMinutes) min")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
            .nurseryCard(palette: palette)
        }
    }
}

struct EventEditNoteSection: View {
    @Binding var noteDraft: String
    let locale: AppLocale
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack {
                Text(locale == .srLatn ? "Kratka beleška (opciono)" : "Short note (optional)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("\(noteDraft.count)/\(EventValidator.maxNoteLength)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(
                        noteDraft.count > EventValidator.maxNoteLength
                            ? palette.warningAccent
                            : palette.secondaryText
                    )
            }

            notebookTextField(
                locale == .srLatn ? "Npr. mirno, bez žurbe..." : "e.g. calm, unhurried...",
                text: $noteDraft,
                palette: palette,
                axis: .vertical
            )
            .lineLimit(1...3)
        }
    }
}
