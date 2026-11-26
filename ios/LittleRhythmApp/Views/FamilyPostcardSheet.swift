import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Gender-neutral, sparse-safe 24-hour Family Postcard ("Dnevna razglednica").
/// Strictly excludes private care records and private notes.
public struct FamilyPostcardSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var snapshot: FamilyPostcardSnapshot?
    @State private var includeNickname: Bool = false
    @State private var copiedConfirmation: Bool = false
    @State private var copyHapticCount: Int = 0
    @State private var copyResetTask: Task<Void, Never>?

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var activeNickname: String? {
        let candidate = store.babyProfile.nickname ?? store.preferences.optionalBabyNickname
        guard let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private var formattedPostcardText: String {
        let activeSnapshot =
            snapshot
            ?? FamilyPostcardSnapshot.build(
                events: store.history,
                activeSleep: store.home.activeSleep,
                now: store.currentNow
            )
        let ageLabel = store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatBabyAge(
                birthDateIso: $0,
                now: store.currentNow,
                timeZone: store.currentTimeZone,
                locale: locale
            )
        }
        return FamilyPostcardFormatter.format(
            snapshot: activeSnapshot,
            locale: locale,
            volumeUnit: store.babyProfile.volumeUnit,
            optionalNickname: includeNickname ? activeNickname : nil,
            optionalAgeLabel: ageLabel
        )
    }

    public var body: some View {
        let messageText = formattedPostcardText

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        Text(pick("Pregled poruke za poslednja 24 sata", "Last 24 hours message preview"))
                            .titleRounded(.subheadline)
                            .foregroundStyle(palette.secondaryText)

                        Text(messageText)
                            .font(.body)
                            .foregroundStyle(palette.primaryText)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .nurseryCard(palette: palette)

                    if activeNickname != nil {
                        Toggle(
                            l10n.handoffIncludeNicknameLabel,
                            isOn: $includeNickname
                        )
                        .tint(palette.accent)
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                        .nurseryCard(palette: palette)
                    }

                    Text(
                        pick(
                            "Poruka prikazuje samo zabeležene unose iz poslednja 24 sata, bez privatne evidencije nege i bez procena.",
                            "This message includes only recorded observations from the last 24 hours, excluding private care logs and any assessments."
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

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: NotebookSpacing.sm) {
                            copyButton(text: messageText)
                            shareButton(text: messageText)
                        }
                    } else {
                        VStack(spacing: NotebookSpacing.sm) {
                            shareButton(text: messageText)
                            copyButton(text: messageText)
                        }
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenPostcardTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .task {
                if let generated = await store.generateFamilyPostcard() {
                    snapshot = generated.snapshot
                }
            }
            .onDisappear {
                copyResetTask?.cancel()
                copyResetTask = nil
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func copyButton(text: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = text
            #endif
            copiedConfirmation = true
            copyHapticCount += 1
            copyResetTask?.cancel()
            copyResetTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                copiedConfirmation = false
            }
        } label: {
            Label {
                Text(
                    copiedConfirmation
                        ? pick("Kopirano u privremenu memoriju", "Copied to clipboard")
                        : pick("Kopiraj poruku", "Copy message")
                )
            } icon: {
                Image(systemName: copiedConfirmation ? "checkmark" : "doc.on.doc")
                    .font(.headline.weight(.semibold))
                    .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: NotebookSpacing.actionRowMinHeight,
                foregroundColor: palette.accent
            )
        )
        .motion(.select, value: copiedConfirmation)
        .haptic(.selection, trigger: copyHapticCount)
    }

    private func shareButton(text: String) -> some View {
        ShareLink(item: text) {
            Label {
                Text(pick("Podeli razglednicu", "Share postcard"))
            } icon: {
                Image(systemName: "square.and.arrow.up")
                    .font(.headline.weight(.semibold))
            }
            .font(.headline.weight(.semibold))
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
        .buttonStyle(PressableButtonStyle())
    }
}
