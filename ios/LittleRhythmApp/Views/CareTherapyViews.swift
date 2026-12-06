import LittleRhythmCore
import SwiftUI

private struct CareDuplicatePromptState: Identifiable {
    let id = UUID()
    let item: CareItem
    let offset: QuickTimeOffset
    let loggedByName: String?
    let note: String?
    let lastRecordedAtUtc: Date
}

/// Private, on-device management & logging sheet for the local care log.
public struct CareItemsManagementSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var isEditorExpanded: Bool = false
    @State private var editingItem: CareItem? = nil
    @State private var nameDraft: String = ""
    @State private var selectedCategory: CareCategory? = nil
    @State private var selectedVerb: CareActionVerb = .giving
    @State private var pediatricianNoteDraft: String = ""
    @State private var isPinnedDraft: Bool = true
    @State private var selectedTemplateKey: CareTemplateKey? = nil
    @State private var localValidationError: String? = nil

    @State private var customLogItem: CareItem? = nil
    @State private var duplicatePrompt: CareDuplicatePromptState? = nil
    @State private var showArchivedSection: Bool = false
    @State private var inlineConfirmationMessage: String? = nil
    @State private var lastLoggedCareEntryId: UUID? = nil
    @State private var confirmationResetTask: Task<Void, Never>? = nil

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
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = localValidationError ?? store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            localValidationError = nil
                            store.dismissError()
                        }
                    }
                    if let inlineConfirmationMessage {
                        InlineSuccessBanner(
                            message: inlineConfirmationMessage,
                            actionTitle: lastLoggedCareEntryId == nil ? nil : l10n.undoCreatedAction,
                            palette: palette
                        ) {
                            guard let entryId = lastLoggedCareEntryId else { return }
                            Task {
                                await store.deleteCareEntry(id: entryId)
                                self.lastLoggedCareEntryId = nil
                                self.inlineConfirmationMessage = nil
                            }
                        }
                    }

                    privacyAndDisclaimerCard
                    quickTemplatesSection
                    editorDisclosureSection
                    activeItemsSection

                    if !store.archivedCareItems.isEmpty {
                        archivedItemsSection
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.careSectionTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .sheet(item: $customLogItem) { item in
                CareCustomLogSheet(
                    store: store,
                    palette: palette,
                    item: item
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
            }
            .alert(
                l10n.careDuplicateConfirmTitle,
                isPresented: Binding(
                    get: { duplicatePrompt != nil },
                    set: { if !$0 { duplicatePrompt = nil } }
                ),
                presenting: duplicatePrompt
            ) { prompt in
                Button(l10n.cancelAction, role: .cancel) {
                    duplicatePrompt = nil
                }
                Button(l10n.careDuplicateConfirmAction) {
                    Task {
                        let result = await store.logCareEntry(
                            itemId: prompt.item.id,
                            offset: prompt.offset,
                            loggedByName: prompt.loggedByName,
                            note: prompt.note,
                            bypassDuplicateGuard: true
                        )
                        if case .failure(let error) = result {
                            localValidationError = l10n.errorMessage(for: error)
                        }
                        duplicatePrompt = nil
                    }
                }
            } message: { prompt in
                let clock = SerbianFormatter.formatClock24(prompt.lastRecordedAtUtc, in: store.currentTimeZone)
                Text(
                    pick(
                        "Beleška „\(prompt.item.name)“ je već sačuvana u \(clock). Provera sprečava slučajni dupli dodir — želiš li da dodaš još jedan unos?",
                        "\"\(prompt.item.name)\" was already saved at \(clock). This check prevents accidental double-taps — would you like to add another entry?"
                    )
                )
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    // MARK: - Privacy & Disclaimer

    private var privacyAndDisclaimerCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Label(l10n.carePrivacyBadge, systemImage: "lock.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)

            Text(l10n.careDisclaimer)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
    }

    // MARK: - Quick Templates (Prefill Only)

    private var quickTemplatesSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Brzi šabloni (popunjavaju formu iznad čuvanja)", "Quick templates (prefill form before saving)"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 140), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs
            ) {
                ForEach(CareTemplateKey.allCases, id: \.rawValue) { key in
                    let draft = CareTherapyService.templateDraft(for: key, locale: locale)
                    Button {
                        applyTemplate(key: key, draft: draft)
                    } label: {
                        Text(draft.name)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: selectedTemplateKey == key && editingItem == nil,
                            accent: palette.accent
                        )
                    )
                }
            }
        }
    }

    private func applyTemplate(
        key: CareTemplateKey,
        draft: (name: String, category: CareCategory, actionVerb: CareActionVerb)
    ) {
        localValidationError = nil
        editingItem = nil
        selectedTemplateKey = key
        nameDraft = draft.name
        selectedCategory = draft.category
        selectedVerb = draft.actionVerb
        pediatricianNoteDraft = ""
        isPinnedDraft = true
        isEditorExpanded = true
    }

    // MARK: - Create / Edit Item Form

    private var editorDisclosureSection: some View {
        DisclosureGroup(isExpanded: $isEditorExpanded) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(pick("Naziv stavke", "Item name"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)

                    notebookTextField(
                        pick("Npr. Vitamin D, krema...", "e.g. Vitamin D, cream..."),
                        text: $nameDraft,
                        palette: palette
                    )
                }

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(pick("Kategorija (opciono)", "Category (optional)"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 132), spacing: NotebookSpacing.xs)],
                        spacing: NotebookSpacing.xs
                    ) {
                        ForEach(CareCategory.allCases, id: \.rawValue) { category in
                            Button(categoryTitle(category)) {
                                selectedCategory = (selectedCategory == category) ? nil : category
                            }
                            .buttonStyle(
                                NurseryChipButtonStyle(
                                    palette: palette,
                                    isSelected: selectedCategory == category,
                                    accent: palette.accent
                                )
                            )
                        }
                    }
                }

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(pick("Radnja na dugmetu", "Action button label"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: NotebookSpacing.xs) {
                            verbChip(.giving, title: pick("Davanje", "Giving"))
                            verbChip(.applying, title: pick("Nanošenje", "Applying"))
                        }
                    } else {
                        HStack(spacing: NotebookSpacing.xs) {
                            verbChip(.giving, title: pick("Davanje", "Giving"))
                            verbChip(.applying, title: pick("Nanošenje", "Applying"))
                        }
                    }
                }

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    HStack {
                        Text(
                            pick(
                                "Uputstvo pedijatra (tvoja lična beleška)", "Pediatrician guidance (your personal note)"
                            )
                        )
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)
                        Spacer()
                        Text("\(pediatricianNoteDraft.count)/\(CareValidator.maxPediatricianNoteLength)")
                            .calmCaption()
                            .monospacedDigit()
                            .foregroundStyle(
                                pediatricianNoteDraft.count > CareValidator.maxPediatricianNoteLength
                                    ? palette.warningAccent
                                    : palette.secondaryText
                            )
                    }

                    notebookTextField(
                        pick(
                            "Opciono (do \(CareValidator.maxPediatricianNoteLength) znakova)",
                            "Optional (up to \(CareValidator.maxPediatricianNoteLength) characters)"
                        ),
                        text: $pediatricianNoteDraft,
                        palette: palette,
                        axis: .vertical
                    )
                    .lineLimit(1...3)
                }

                Toggle(
                    pick("Prikači na Početnu", "Pin to Home"),
                    isOn: $isPinnedDraft
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        saveItemButton
                        if editingItem != nil {
                            cancelEditButton
                        }
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        saveItemButton
                        if editingItem != nil {
                            cancelEditButton
                        }
                    }
                }
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            HStack(spacing: NotebookSpacing.xs) {
                Text(
                    editingItem != nil
                        ? pick("Uredi stavku", "Edit item")
                        : pick("Dodaj ili uredi stavku", "Add or edit item")
                )
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
            }
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
    }

    private var saveItemButton: some View {
        Button {
            Task { await saveItemDraft() }
        } label: {
            Text(
                editingItem != nil
                    ? l10n.saveAction
                    : pick("Sačuvaj stavku", "Save item")
            )
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: NotebookSpacing.actionRowMinHeight
            )
        )
        .disabled(store.isSubmitting)
    }

    private var cancelEditButton: some View {
        Button(l10n.cancelAction) {
            resetEditor()
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    private func verbChip(_ verb: CareActionVerb, title: String) -> some View {
        Button {
            selectedVerb = verb
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: selectedVerb == verb,
                accent: palette.accent
            )
        )
    }

    private func saveItemDraft() async {
        localValidationError = nil
        let trimmedNote = pediatricianNoteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedNote.count > CareValidator.maxPediatricianNoteLength {
            localValidationError = pick(
                "Lična beleška može imati najviše \(CareValidator.maxPediatricianNoteLength) znakova.",
                "Personal note can be at most \(CareValidator.maxPediatricianNoteLength) characters."
            )
            return
        }

        let cleanNote: String? = trimmedNote.isEmpty ? nil : trimmedNote

        if var existing = editingItem {
            existing.name = nameDraft
            existing.category = selectedCategory
            existing.actionVerb = selectedVerb
            existing.pediatricianNote = cleanNote
            existing.isPinned = isPinnedDraft
            let ok = await store.updateCareItem(existing)
            if ok {
                resetEditor()
                showInlineConfirmation(l10n.careItemSavedConfirmation, entryId: nil)
            }
        } else {
            let created = await store.createCareItem(
                name: nameDraft,
                category: selectedCategory,
                actionVerb: selectedVerb,
                pediatricianNote: cleanNote,
                isPinned: isPinnedDraft,
                templateKey: selectedTemplateKey
            )
            if created != nil {
                resetEditor()
                showInlineConfirmation(l10n.careItemSavedConfirmation, entryId: nil)
            }
        }
    }

    private func showInlineConfirmation(_ message: String, entryId: UUID?) {
        confirmationResetTask?.cancel()
        lastLoggedCareEntryId = entryId
        inlineConfirmationMessage = message
        store.postAccessibilityAnnouncement(message, delayMilliseconds: 150)
        confirmationResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            inlineConfirmationMessage = nil
            lastLoggedCareEntryId = nil
        }
    }

    private func beginEditing(_ item: CareItem) {
        localValidationError = nil
        editingItem = item
        nameDraft = item.name
        selectedCategory = item.category
        selectedVerb = item.actionVerb
        pediatricianNoteDraft = item.pediatricianNote ?? ""
        isPinnedDraft = item.isPinned
        selectedTemplateKey = item.templateKey
        isEditorExpanded = true
    }

    private func resetEditor() {
        editingItem = nil
        nameDraft = ""
        selectedCategory = nil
        selectedVerb = .giving
        pediatricianNoteDraft = ""
        isPinnedDraft = true
        selectedTemplateKey = nil
        isEditorExpanded = false
    }

    // MARK: - Active Items

    private var activeItemsSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Aktivne stavke", "Active items"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if store.activeCareItems.isEmpty {
                EmptyStateView(
                    state: .privacy,
                    title: l10n.historyEmptyCareTitle,
                    message: pick(
                        "Još nema sačuvanih stavki. Možeš da izabereš šablon iznad ili dodaš svoju stavku.",
                        "No saved items yet. Choose a template above or add your own item."
                    ),
                    palette: palette,
                    actionTitle: l10n.careAddItemAction,
                    compact: true
                ) {
                    resetEditor()
                    isEditorExpanded = true
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.activeCareItems.enumerated()), id: \.element.id) { index, item in
                        if index > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        activeItemRow(item)
                    }
                }
                .notebookLedgerSurface(palette: palette)
            }
        }
    }

    private func activeItemRow(_ item: CareItem) -> some View {
        let latest = store.latestCareEntryByItemId[item.id]
        let now = store.currentNow
        let tz = store.currentTimeZone

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                Text(item.name)
                    .titleRounded(.headline)
                    .foregroundStyle(palette.primaryText)

                Spacer(minLength: NotebookSpacing.xs)

                if let category = item.category {
                    Text(categoryTitle(category))
                        .calmCaption(weight: .medium)
                        .foregroundStyle(palette.secondaryText)
                        .padding(.horizontal, NotebookSpacing.xs)
                        .padding(.vertical, 3)
                        .background(
                            Capsule(style: .continuous)
                                .fill(palette.elevatedSurface)
                        )
                }
            }

            if let latest {
                let timeStr = formattedCareTimestamp(latest.recordedAtUtc, now: now, tz: tz)
                Text(pick("Poslednji unos: \(timeStr)", "Last entry: \(timeStr)"))
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
            } else {
                Text(pick("Još nema unosa.", "No entries yet."))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }

            if let pedNote = item.pediatricianNote?.trimmingCharacters(in: .whitespacesAndNewlines), !pedNote.isEmpty {
                Text(pedNote)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    quickLogButton(for: item)
                    customTimeLogButton(for: item)
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    quickLogButton(for: item)
                    customTimeLogButton(for: item)
                }
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    pinToggleButton(for: item)
                    editItemButton(for: item)
                    archiveItemButton(for: item)
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    pinToggleButton(for: item)
                    editItemButton(for: item)
                    archiveItemButton(for: item)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    private func quickLogButton(for item: CareItem) -> some View {
        let title = item.actionVerb == .giving ? l10n.careVerbGiving : l10n.careVerbApplying
        return Button {
            Task {
                localValidationError = nil
                let result = await store.logCareEntry(
                    itemId: item.id,
                    offset: .now,
                    loggedByName: store.preferences.optionalCaregiverName,
                    note: nil,
                    bypassDuplicateGuard: false
                )
                switch result {
                case .success(let entry):
                    showInlineConfirmation(l10n.undoCreatedBannerText, entryId: entry.id)
                case .failure(let error):
                    if case CareValidationError.recentDuplicateEntry(_, let lastAt) = error {
                        duplicatePrompt = CareDuplicatePromptState(
                            item: item,
                            offset: .now,
                            loggedByName: store.preferences.optionalCaregiverName,
                            note: nil,
                            lastRecordedAtUtc: lastAt
                        )
                    } else {
                        localValidationError = l10n.errorMessage(for: error)
                    }
                }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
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

    private func customTimeLogButton(for item: CareItem) -> some View {
        Button {
            localValidationError = nil
            customLogItem = item
        } label: {
            Text(pick("Drugo vreme", "Other time"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    private func pinToggleButton(for item: CareItem) -> some View {
        Button {
            Task {
                _ = await store.setCareItemPinned(item.id, isPinned: !item.isPinned)
            }
        } label: {
            Text(item.isPinned ? pick("Otkači", "Unpin") : pick("Prikači", "Pin"))
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.accent)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
        }
        .buttonStyle(.plain)
    }

    private func editItemButton(for item: CareItem) -> some View {
        Button {
            beginEditing(item)
        } label: {
            Text(l10n.editAction)
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.primaryText)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
        }
        .buttonStyle(.plain)
    }

    private func archiveItemButton(for item: CareItem) -> some View {
        Button {
            Task {
                _ = await store.setCareItemArchived(item.id, isArchived: true)
                if editingItem?.id == item.id {
                    resetEditor()
                }
            }
        } label: {
            Text(pick("Arhiviraj", "Archive"))
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Archived Items

    private var archivedItemsSection: some View {
        DisclosureGroup(isExpanded: $showArchivedSection) {
            VStack(spacing: 0) {
                ForEach(Array(store.archivedCareItems.enumerated()), id: \.element.id) { index, item in
                    if index > 0 {
                        NotebookHairlineDivider(palette: palette)
                    }
                    HStack(spacing: NotebookSpacing.sm) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.primaryText)
                            Text(pick("Arhivirano · Istorija sačuvana", "Archived · History preserved"))
                                .calmCaption()
                                .foregroundStyle(palette.secondaryText)
                        }
                        Spacer(minLength: NotebookSpacing.xs)
                        Button(pick("Vrati", "Restore")) {
                            Task {
                                _ = await store.setCareItemArchived(item.id, isArchived: false)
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
                    .padding(NotebookSpacing.md)
                }
            }
            .padding(.top, NotebookSpacing.xs)
        } label: {
            Text(
                pick(
                    "Arhivirane stavke (\(store.archivedCareItems.count))",
                    "Archived items (\(store.archivedCareItems.count))")
            )
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.secondaryText)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
    }

    // MARK: - Formatting Helpers

    private func categoryTitle(_ category: CareCategory) -> String {
        switch category {
        case .skinCare: return pick("Nega kože", "Skin care")
        case .drops: return pick("Kapi", "Drops")
        case .supplement: return pick("Dodatak ishrani", "Supplement")
        case .medication: return pick("Lična beleška", "Custom note")
        case .other: return pick("Ostalo", "Other")
        }
    }

    private func formattedCareTimestamp(_ date: Date, now: Date, tz: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let clock = SerbianFormatter.formatClock24(date, in: tz)
        let dayDiff =
            calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: date),
                to: calendar.startOfDay(for: now)
            ).day ?? 0

        if dayDiff == 0 {
            return locale == .srLatn ? "danas u \(clock)" : "today at \(clock)"
        }
        if dayDiff == 1 {
            return locale == .srLatn ? "juče u \(clock)" : "yesterday at \(clock)"
        }
        let comps = calendar.dateComponents([.day, .month], from: date)
        let d = comps.day ?? 1
        let m = comps.month ?? 1
        return locale == .srLatn ? "\(d).\(m). u \(clock)" : "\(m)/\(d) at \(clock)"
    }
}

// MARK: - Custom-Time Care Logging Sheet

private struct CareCustomLogSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let item: CareItem

    @Environment(\.dismiss) private var dismiss
    @State private var selectedOffsetMode: Int = 0  // 0=now, 1=5m, 2=15m, 3=30m, 4=custom
    @State private var customDate: Date
    @State private var loggedByDraft: String
    @State private var noteDraft: String = ""
    @State private var localError: String? = nil
    @State private var duplicateLastRecordedAt: Date? = nil

    init(
        store: AppStore,
        palette: NurseryPalette,
        item: CareItem
    ) {
        self.store = store
        self.palette = palette
        self.item = item
        self._customDate = State(initialValue: store.currentNow)
        self._loggedByDraft = State(initialValue: store.preferences.optionalCaregiverName ?? "")
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    private var currentOffset: QuickTimeOffset {
        switch selectedOffsetMode {
        case 1: return .minutesAgo(5)
        case 2: return .minutesAgo(15)
        case 3: return .minutesAgo(30)
        case 4: return .custom(customDate)
        default: return .now
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = localError {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            localError = nil
                        }
                    }

                    Text(item.name)
                        .titleRounded(.headline)
                        .foregroundStyle(palette.primaryText)

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)],
                        spacing: NotebookSpacing.xs
                    ) {
                        offsetChip(0, title: l10n.offsetNow)
                        offsetChip(1, title: l10n.offset5m)
                        offsetChip(2, title: l10n.offset15m)
                        offsetChip(3, title: l10n.offset30m)
                        offsetChip(4, title: l10n.offsetCustom)
                    }

                    if selectedOffsetMode == 4 {
                        DatePicker(
                            l10n.timeSectionTitle,
                            selection: $customDate,
                            in: ...store.currentNow.addingTimeInterval(
                                TimeInterval(CareValidator.maxFutureSkewSeconds)),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .labelsHidden()
                        .tint(palette.accent)
                        .monospacedDigit()
                        .nurseryCard(palette: palette)
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(pick("Ko beleži (opciono)", "Logged by (optional)"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        notebookTextField(
                            pick("Npr. Mama, Tata", "e.g. Mom, Dad"), text: $loggedByDraft, palette: palette)
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        HStack {
                            Text(pick("Beleška (opciono)", "Note (optional)"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.secondaryText)
                            Spacer()
                            Text("\(noteDraft.count)/\(CareValidator.maxEntryNoteLength)")
                                .calmCaption()
                                .monospacedDigit()
                                .foregroundStyle(
                                    noteDraft.count > CareValidator.maxEntryNoteLength
                                        ? palette.warningAccent
                                        : palette.secondaryText
                                )
                        }

                        notebookTextField(
                            pick("Kratka beleška", "Short note"), text: $noteDraft, palette: palette, axis: .vertical
                        )
                        .lineLimit(1...3)
                    }

                    Button {
                        Task { await submitLog(bypassDuplicateGuard: false) }
                    } label: {
                        Text(item.actionVerb == .giving ? l10n.careVerbGiving : l10n.careVerbApplying)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .disabled(store.isSubmitting)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.careSectionTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) {
                        store.dismissError()
                        dismiss()
                    }
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .alert(
                l10n.careDuplicateConfirmTitle,
                isPresented: Binding(
                    get: { duplicateLastRecordedAt != nil },
                    set: { if !$0 { duplicateLastRecordedAt = nil } }
                ),
                presenting: duplicateLastRecordedAt
            ) { _ in
                Button(l10n.cancelAction, role: .cancel) {
                    duplicateLastRecordedAt = nil
                }
                Button(l10n.careDuplicateConfirmAction) {
                    duplicateLastRecordedAt = nil
                    Task { await submitLog(bypassDuplicateGuard: true) }
                }
            } message: { lastAt in
                let clock = SerbianFormatter.formatClock24(lastAt, in: store.currentTimeZone)
                Text(
                    pick(
                        "Beleška „\(item.name)“ je već sačuvana u \(clock). Provera sprečava slučajni dupli dodir — želiš li da dodaš još jedan unos?",
                        "\"\(item.name)\" was already saved at \(clock). This check prevents accidental double-taps — would you like to add another entry?"
                    )
                )
            }
            .onDisappear {
                store.dismissError()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func submitLog(bypassDuplicateGuard: Bool) async {
        localError = nil
        let cleanBy = loggedByDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNote = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let result = await store.logCareEntry(
            itemId: item.id,
            offset: currentOffset,
            loggedByName: cleanBy.isEmpty ? nil : cleanBy,
            note: cleanNote.isEmpty ? nil : cleanNote,
            bypassDuplicateGuard: bypassDuplicateGuard
        )
        switch result {
        case .success:
            await store.seedCaregiverNameIfUnset(cleanBy)
            dismiss()
        case .failure(let error):
            if case CareValidationError.recentDuplicateEntry(_, let lastAt) = error {
                duplicateLastRecordedAt = lastAt
            } else {
                localError = l10n.errorMessage(for: error)
            }
        }
    }

    private func offsetChip(_ mode: Int, title: String) -> some View {
        Button {
            selectedOffsetMode = mode
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: selectedOffsetMode == mode,
                accent: palette.accent
            )
        )
    }
}
