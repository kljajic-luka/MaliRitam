import LittleRhythmCore
import SwiftUI

/// Shown until the first load of the records has succeeded, also while the phone is locked. If that load fails, it
/// says so and offers a retry instead of an empty Home that would look like lost records.
struct RootLoadingView: View {
    let store: AppStore
    let palette: NurseryPalette
    @State private var isRetrying = false

    private var l10n: L10n { store.l10n }

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content.padding(.vertical, NotebookSpacing.lg) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var content: some View {
        VStack(spacing: NotebookSpacing.md) {
            VStack(spacing: NotebookSpacing.md) {
                MascotView(state: .resting, palette: palette, size: 96)
                Text(l10n.appName).titleRounded(.subheadline, weight: .semibold)
                    .foregroundStyle(palette.secondaryText)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("root.loading")
            if store.lastErrorMessage != nil {
                Text(l10n.storageUnavailableTitle)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("root.loading.error")
                Button {
                    isRetrying = true
                    Task {
                        await store.retryFirstLoad()
                        isRetrying = false
                    }
                } label: {
                    Text(l10n.storageUnavailableRetryAction).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                }
                .buttonStyle(NotebookSecondaryActionRowStyle(palette: palette, foregroundColor: palette.accent))
                .disabled(isRetrying)
                .accessibilityIdentifier("root.loading.retry")
            }
        }
        .padding(.horizontal, NotebookSpacing.screenInset)
    }
}
