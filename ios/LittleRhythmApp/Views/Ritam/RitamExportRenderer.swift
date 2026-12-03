import Foundation
import LittleRhythmCore
import SwiftUI
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#endif

/// On-demand `@MainActor` `ImageRenderer` bridge producing transparent PNG Stickers
/// (`scale = 3.0`, `isOpaque = false`, `.nonLinear`) and matte Postcards (`isOpaque = true`),
/// writing clipboard PNG alpha via `UTType.png.identifier` and staging share files in
/// `DatabaseLocator.visualExportTempDirectoryURL()` (`FileProtectionType.completeUntilFirstUserAuthentication`).
@MainActor
enum RitamExportRenderer {
    static func renderPNG(payload: RitamExportPayload) -> Data? {
        #if canImport(UIKit)
        let isOpaque = (payload.format == .postcard)
        let opToken = payload.format == .sticker ? "op=render_ritam_sticker" : "op=render_ritam_postcard"
        DiagnosticsManager.shared.logVisualExportOperation(opToken)

        let data: Data?
        if payload.format == .sticker {
            let renderer = ImageRenderer(content: RitamStickerExportView(payload: payload))
            renderer.scale = 3.0
            renderer.isOpaque = isOpaque
            renderer.colorMode = .nonLinear
            data = renderer.uiImage?.pngData()
        } else {
            let renderer = ImageRenderer(content: RitamPostcardExportView(payload: payload))
            renderer.scale = 3.0
            renderer.isOpaque = isOpaque
            renderer.colorMode = .nonLinear
            data = renderer.uiImage?.pngData()
        }
        return data
        #else
        _ = payload
        return nil
        #endif
    }

    static func copyTransparentPNG(_ data: Data) {
        #if canImport(UIKit)
        UIPasteboard.general.setData(data, forPasteboardType: UTType.png.identifier)
        DiagnosticsManager.shared.logVisualExportOperation("op=copy_ritam_sticker")
        #else
        _ = data
        #endif
    }

    static func writeTemporarySharePNG(
        _ data: Data,
        dateKey: String,
        format: RitamExportFormat
    ) throws -> URL {
        let fileManager = FileManager.default
        let dirURL = DatabaseLocator.visualExportTempDirectoryURL()
        var dirAttrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
        #if os(iOS)
        dirAttrs[.protectionKey] = FileProtectionType.completeUntilFirstUserAuthentication
        #endif
        try fileManager.createDirectory(at: dirURL, withIntermediateDirectories: true, attributes: dirAttrs)

        let fileName = "mali-ritam-\(format.rawValue)-\(dateKey).png"
        let fileURL = dirURL.appendingPathComponent(fileName, isDirectory: false)
        try data.write(to: fileURL, options: [.atomic])

        var excludedURL = fileURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? excludedURL.setResourceValues(values)

        #if os(iOS)
        try? fileManager.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
            ofItemAtPath: fileURL.path
        )
        #endif

        return fileURL
    }
}

#if canImport(UIKit)
/// UIKit share sheet. `colorScheme` is applied explicitly (Night polish, `FD #25`): a UIKit controller presented from a
/// SwiftUI sheet does not always inherit `preferredColorScheme`, and a white share sheet at 3 a.m. is a flash.
struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [URL]
    var colorScheme: ColorScheme?
    let onComplete: @MainActor () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.overrideUserInterfaceStyle = Self.interfaceStyle(for: colorScheme)
        let completion = onComplete
        controller.completionWithItemsHandler = { _, _, _, _ in
            Task { @MainActor in
                completion()
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        uiViewController.overrideUserInterfaceStyle = Self.interfaceStyle(for: colorScheme)
    }

    static func interfaceStyle(for colorScheme: ColorScheme?) -> UIUserInterfaceStyle {
        switch colorScheme {
        case .dark: return .dark
        case .light: return .light
        default: return .unspecified
        }
    }
}
#endif

struct PostcardTextContentView: View {
    let messageText: String
    let activeNickname: String?
    @Binding var includeNickname: Bool
    let copiedConfirmation: Bool
    let copyHapticCount: Int
    let l10n: L10n
    let palette: NurseryPalette
    let onCopyText: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(l10n.postcardPreviewTitle)
                    .titleRounded(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                Text(messageText)
                    .font(.body).foregroundStyle(palette.primaryText)
                    .lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)

            if activeNickname != nil {
                Toggle(l10n.handoffIncludeNicknameLabel, isOn: $includeNickname)
                    .tint(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget)
                    .nurseryCard(palette: palette)
            }

            Text(l10n.postcardPrivacyNote)
                .font(.footnote).foregroundStyle(palette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(NotebookSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )

            ShareLink(item: messageText) {
                Label(l10n.postcardShareAction, systemImage: "square.and.arrow.up")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.onAccentText)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                    .padding(.horizontal, NotebookSpacing.md)
                    .padding(.vertical, NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.accent)
                    )
            }
            .buttonStyle(PressableButtonStyle())

            Button(action: onCopyText) {
                Label {
                    Text(copiedConfirmation ? l10n.postcardCopiedConfirmation : l10n.postcardCopyAction)
                } icon: {
                    Image(systemName: copiedConfirmation ? "checkmark" : "doc.on.doc")
                        .font(.headline.weight(.semibold))
                        .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette, minHeight: NotebookSpacing.actionRowMinHeight, foregroundColor: palette.accent
                )
            )
            .motion(.select, value: copiedConfirmation)
            .haptic(.selection, trigger: copyHapticCount)
        }
    }
}

struct PostcardVisualPreviewCard: View {
    let payload: RitamExportPayload
    let selectedFormat: RitamExportFormat
    let exportTheme: ResolvedTheme
    let showWaitingMascot: Bool
    let accessibilitySummary: String
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let previewShape = RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
        ZStack {
            if selectedFormat == .sticker {
                CheckerboardBackdropView(theme: exportTheme).clipShape(previewShape)
                RitamStickerExportView(payload: payload)
                    .accessibilityHidden(true)
                    .scaleEffect(dynamicTypeSize.isAccessibilitySize ? 0.68 : 0.78)
            } else {
                RitamPostcardExportView(payload: payload)
                    .accessibilityHidden(true)
                    .scaleEffect(dynamicTypeSize.isAccessibilitySize ? 0.62 : 0.72)
                    .clipShape(previewShape)
            }
            if showWaitingMascot {
                MascotView(state: .resting, palette: palette, size: 44, suppressContinuousMotion: true)
                    .padding(NotebookSpacing.sm)
                    .background(Circle().fill(palette.surface.opacity(0.92)))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: selectedFormat == .sticker ? 300 : 340)
        .clipShape(previewShape)
        .overlay(previewShape.stroke(palette.border, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }
}

struct PostcardVisualControlsCard: View {
    let selectedFormat: RitamExportFormat
    @Binding var exportTheme: ResolvedTheme
    @Binding var stickerIncludeCounts: Bool
    @Binding var postcardIncludeCounts: Bool
    @Binding var includeNickname: Bool
    let activeNickname: String?
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(l10n.postcardThemePreviewTitle).font(.subheadline).foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
                Button {
                    exportTheme = (exportTheme == .night) ? .day : .night
                } label: {
                    Text(exportTheme == .night ? l10n.postcardThemeNightChip : l10n.postcardThemePaperChip)
                        .font(.footnote.weight(.semibold)).foregroundStyle(palette.accent)
                        .padding(.horizontal, NotebookSpacing.sm)
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
                .accessibilityIdentifier("postcard.theme.toggle")
            }
            .padding(.horizontal, NotebookSpacing.md)

            NotebookHairlineDivider(palette: palette)

            Toggle(
                l10n.postcardShowCountsLabel,
                isOn: selectedFormat == .sticker ? $stickerIncludeCounts : $postcardIncludeCounts
            )
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .padding(.horizontal, NotebookSpacing.md)
            .accessibilityIdentifier("postcard.toggle.counts")

            if selectedFormat == .postcard, activeNickname != nil {
                NotebookHairlineDivider(palette: palette)
                Toggle(l10n.handoffIncludeNicknameLabel, isOn: $includeNickname)
                    .tint(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget)
                    .padding(.horizontal, NotebookSpacing.md)
                    .accessibilityIdentifier("postcard.toggle.nickname")
            }
        }
        .notebookLedgerSurface(palette: palette)
    }
}
