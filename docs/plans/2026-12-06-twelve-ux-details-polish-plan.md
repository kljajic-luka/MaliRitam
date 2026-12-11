# Twelve UX & Craft Details Polish Plan (3-PR Wave)

> **Source of truth:** [`AGENTS.md`](../../AGENTS.md) · [`ios/DECISIONS.md`](../../ios/DECISIONS.md) (`ADR-024`, `ADR-025`, `ADR-031`, `ADR-032`, `ADR-034`, `ADR-037`, `ADR-040`) · [`FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) · [`HANDOFF.md`](../HANDOFF.md).
> **Approved slicing (`2026-12-06`, Product Owner):**
> 1. **3 focused PRs** (1 atomic PR per chat, starting on `ux/streamline-home-feed-keyboard`).
> 2. **3-step Onboarding kept**, using standard Calm Premium surface pills (no extra `.glassEffect` outside the tab bar & Undo capsule per `ADR-025` / `ADR-034`), plus the `ADR-032` encrypted iPhone backup reassurance and quiet `NightSafeLink` Privacy Policy & Terms links on the cover.

---

## PR 1 — Onboarding, Home, Capture, Legal Copy (#1), Helper Text (#3), Icons (#8) & Clear Copy (#9)

**Active branch:** `ux/streamline-home-feed-keyboard` (Account A)

### Already Implemented on `ux/streamline-home-feed-keyboard`
- **Streamlined Home, Feed sheet, Settings split & 3-step Onboarding** (`HomeView.swift`, `FeedCaptureSheet.swift`, `OnboardingView.swift`, `SettingsExtractedSections.swift`, `LaunchBackground.colorset`).
- **Onboarding `< 400`-line split & Calm Premium pills:**
  - Extracted `ios/LittleRhythmApp/Views/Onboarding/OnboardingChromeViews.swift` (`OnboardingSkipPill`, `OnboardingLanguagePill`, `OnboardingTopBar`, `OnboardingMascotStage`) and `ios/LittleRhythmApp/Views/Onboarding/OnboardingStepsViews.swift`, replacing `.glassEffect` on onboarding/keyboard pills with `palette.elevatedSurface` + hairline border.
  - Restored `ADR-032` encrypted device-backup reassurance in `onboardingCoverPrivacy`, added `NightSafeLink` **Privacy Policy & Terms of Use** links on `OnboardingCoverBody` (`onboarding.privacyLink`, `onboarding.termsLink`, AX5 stacked), raised primary CTA height to `58 pt`, added top-bar `onboarding.skip` on Step 1, preserved `feedingMode` when skipping Step 3, removed `0.88` dim opacity on Step 3 CTA, and aligned `"Otvori svesku"` / `"Open notebook"`.
- **#1 Legal Copy (`NightSafeLink` glare protection everywhere):**
  - Upgraded raw `Link(destination:)` to `NightSafeLink` in `SettingsLegalLinksSection.swift`, `FeedbackSheet.swift` (`boardURL`), and `UtilitySheets.swift` (`pollURL`).
  - Added quiet `NightSafeLink` Privacy Policy reassurance on `ZajednoDetailView.swift` (`offSection`, `zajedno.privacyLink`), `FeedbackSheet.swift` (90-day support message deletion note), and `BackupImportSheets.swift` (`SettingsLegalLinksSection`).
- **#3 Helper Text (partial — Home & Capture complete):**
  - `HomeOptionalCareSection.swift`: Shows `"\(l10n.carePrivacyBadge) · \(l10n.careDisclaimer)"` in `.calmCaption()` even when `Dnevna nega` has zero pinned items; replaced `"cross.case"` with `"lock.shield"` and `"chevron.right"` with `"chevron.forward"`.
  - `FeedCaptureSheet.swift`: Added `feedTimerStartsNowHelper` caption under Left/Right live-timer buttons.
  - `DiaperCaptureSheet.swift`: Added `diaperStoolNoteAutoTypeHelper` when a stool note is selected, disabled `.wet` while a stool note is active, and upgraded unspecified save to `.dirty` so selected stool notes are never silently dropped; updated Serbian `"Oba"` -> `"Oboje"`.
  - `SleepCaptureSheet.swift`: Added live computed sleep duration (`sleepComputedDurationHelper`) and invalid-range helper (`sleepInvalidRangeHelper`) + save guard on completed-sleep backfill.
  - Copy strings already added in `L10n+SheetsAndSettings.swift` for Settings/Backup helper captions (`settingsAutoNightHoursCaption`, `settingsFeedAnchorCaption`, `settingsManualTimeStepCaption`, `backupRestoreMergeHelper`, `backupRestoreReplaceHelper`).

### Remaining Tasks to Finish PR 1 (Next Session — Account A)
1. **Finish #3 Helper Text in Settings & Backup Views (3 files, copy already in `L10n+SheetsAndSettings.swift`):**
   - `ios/LittleRhythmApp/Views/BackupImportSheets.swift` (`~line 350`): Render `jsonRestoreMode == .merge ? l10n.backupRestoreMergeHelper : l10n.backupRestoreReplaceHelper` in `.calmCaption()` below the Merge / Replace chips.
   - `ios/LittleRhythmApp/Views/SettingsExtractedSections.swift` (`~line 44`): Add `l10n.settingsAutoNightHoursCaption` under the `settingsAutoNightHours` toggle; also add `.font(.footnote.weight(.regular))` + `.accessibilityHidden(true)` on `"arrow.up.right"` at `~line 350`.
   - `ios/LittleRhythmApp/Views/SettingsNightHelpersSection.swift` (`~lines 86, 102`): Add `l10n.settingsFeedAnchorCaption` and `l10n.settingsManualTimeStepCaption` in `.calmCaption()` below each segmented picker.
2. **Finish #8 Standardize Icons:**
   - Unify row chevrons on `"chevron.forward"`, `.footnote.weight(.semibold)`, `palette.secondaryText` across `HomeLiveTimerMenuSheet.swift:73`, `RitamView.swift:232`, `SettingsSupportSection.swift:31, 75`, and `ZajednoSettingsSection.swift:68` (`NaukaArticleCard.swift:50` match `.footnote.weight(.semibold)`).
   - Unify warning glyphs (`NaukaSafeSleepBlock.swift:51` `"exclamationmark.triangle.fill"`, `NaukaBlumbergDecoderSection.swift:77` `"info.circle"` or `"exclamationmark.triangle.fill"` with `.symbolRenderingMode(.hierarchical)`) and `ellipsis` overflow weight (`HistoryDayHeaderViews.swift:141` `.semibold`).
   - Add `.symbolRenderingMode(.hierarchical)` to `OnboardingStepsViews` / `HistoryTimelineModels.swift:195` (`lock.shield`) and Widget/Live Activity symbols (`LedgerWidgetSupport.swift:180`, `LedgerWidgetPads.swift:49, 82`, `LedgerWidgetLayouts.swift:185`, `FeedLiveActivityWidget.swift:78, 241, 263` + `.accessibilityHidden(true)` on decorative `drop.fill`).
   - Replace wide `"arrow.triangle.2.circlepath.doc.on.clipboard"` in `UtilitySheets.swift:939` with balanced `"externaldrive"` or `"arrow.up.doc"` so `Label` text aligns cleanly.
3. **Finish #9 Clear Copywriting & `Localizable.xcstrings` Sync:**
   - Destructive 1st alerts: `UtilitySheets.swift:621` `"Nastavi"` / `"Continue"` -> `"Nastavi ka brisanju"` / `"Continue to erase"`; `BackupImportSheets.swift:146` -> `"Nastavi ka zameni"` / `"Continue to replace"`.
   - `L10n+CaptureAndCare.swift:182` (`offsetCustom`): `"Drugo vreme…"` / `"Other time…"` (replacing vague `"Custom"` on `HomeOptionalCareSection` & `HomeTummyTimeRow`).
   - `L10n.swift:244` (`nursingDiscardAction` / nursing discard button in `HomeLiveTimerMenuSheet.swift:156` & `FeedNursingTimerSection.swift:207`): `"Odbaci tajmer"` / `"Discard timer"` (matching Sleep).
   - Unify `"Bočica"` -> `"Flašica"` across `L10n.swift` / `L10n+HomeRedesign.swift` / `Localizable.xcstrings` (keeping any `Localizable.xcstrings` `"Oboje"` / `"Flašica"` entries in sync).
4. **Update Onboarding XCUITests for the 3-Step Flow:**
   - Update `ios/LittleRhythmUITests/WelcomeCaptureUITests.swift`, `R9AccessibilityUITests.swift`, `LittleRhythmAppUITests.swift`, `CraftForgivenessUITests.swift`, and `MotionTourUITests.swift` so tests expecting `onboarding.nickname` / `onboarding.birthDateToggle` tap `onboarding.start` -> Step 2, tests expecting `onboarding.feeding.formula` advance to Step 3, and `R9AccessibilityUITests:66` taps the direct-toggle `onboarding.language` pill once (instead of looking for a menu item `"English"`), matching the new headline `"A quiet space for your baby's rhythm."`.
5. **Verification, Independent Review & Merge:**
   - Run `./scripts/gen-xcodeproj.sh`, `./scripts/check.sh`, `ios/scripts/audit_copy_and_release.sh`, and Simulator build/tests if Xcode Simulator is available; run fresh-context `/independent-review`, push PR 1, run Tier 3 if needed per `FD #20`, and merge after Product Owner approval.

---

## PR 2 — Escape Routes (#2), Permissions Clarity (#10), Filter Resets (#11) & Zero Truncation (#12)

**Target branch (after PR 1 merges):** `ux/polish-pr2-escapes-filters-layout` (Account A)

1. **#2 Provide Escape Routes (No Dead-End Empty States):**
   - `Zapisi` all-empty (`HistoryFilterBar.swift:103–109`) & `Ritam` empty (`RitamView.swift:275–283`, `RhythmDaySegmentsSheet.swift:42–47`): Add 1-tap `"Otvori Početnu"` / `"Go to Home"` (`store.selectedTab = .home`).
   - `CareItemsManagementSheet` empty (`CareTherapyViews.swift:446–456`): Add `"Dodaj stavku"` / `"Add item"` CTA setting `isEditorExpanded = true`.
   - `CheckupSheet` (`Za pregled`, `UtilitySheets.swift:303–310, 334`): When `.last24Hours` is empty (`snapshot.isEmpty`), offer `"Prikaži poslednja 3 dana"` if `store.checkup3d` has records (else `"Zatvori"`), and disable `"Pripremi CSV za pregled"` when `snapshot.isEmpty`.
   - `ShiftHandoffSheet` (`Za smenu`, `UtilitySheets.swift:49–98, 134–172`): When all 3 categories are nil and 0 timers run, render calm `EmptyStateView` + `"Zatvori"` instead of active Share/Copy buttons for empty rows.
   - `FamilyPostcardSheet` (`FamilyPostcardSheet.swift:209–214`): Add `"Zatvori"` escape button under `postcardVisualEmptyNote` when `!hasVisualData`.
   - `ZajednoUnavailableSection` (`ZajednoDetailSections.swift:187–236`): For `.noICloudAccount` / `.restricted`, add `"Otvori Podešavanja iPhone-a"` (`UIApplication.openSettingsURLString`).
   - *(Keep `HomeEmptyStateCard` button-free per `FD #24.2` since the pinned 3-pad deck sits directly below.)*
2. **#10 Request Only Necessary Permissions:**
   - Keep zero `Info.plist` permission keys and zero launch prompts.
   - In `SettingsExtractedSections.swift` (`SettingsComfortSection`, `~lines 157–168`), when `sleepLiveActivityEnabled` or `feedLiveActivityEnabled` is ON while `ActivityAuthorizationInfo().areActivitiesEnabled == false`, show a calm inline helper + `"Otvori Podešavanja iPhone-a"` button so Lock Screen timers never fail silently.
3. **#11 Simplify Filter Resets:**
   - `HistoryFilterBar.swift:47`: Tapping an already-selected non-`.all` filter chip toggles `selectedFilter = .all` (1-tap clear without scrolling left); add secondary `"Prikaži sve"` escape on empty `.care` (`line 94`).
   - `RitamView.swift:153–175, 255–267`: Show a 1-tap `"Danas"` / `"Noćas"` return pill when viewing `dayIndex > 0`, and surface a clear segmented/pill affordance during Night Calm (`21:00–07:00`) between `"Noćas · od 18:00"` and `"Danas · od ponoći"`.
4. **#12 Avoid Truncating Critical Text:**
   - `FeedLiveActivityWidget.swift:77–150`: Mirror `SleepLiveActivityWidget`'s `dynamicTypeSize >= .xxLarge` vertical `VStack` reflow + `.dynamicTypeSize(...xxxLarge)` cap inside `<= 160 pt` so `"Dojenje · Desna"` never truncates to `"Doj…"`.
   - `HomeLiveTimerSurface.swift:57`: Replace fixed `.height(210)` / `.height(340)` detents on `HomeLiveTimerMenuSheet` with content-fitting / `.medium, .large` detents at large Dynamic Type so `"Odbaci tajmer"` never clips.
   - `HomeRecentEntriesSection.swift:199–206`: Allow `"Nastavi"` (`Resume`) pill to wrap at `AX4–AX5` (matching `HistoryTimelineRows.swift:38–45`).
   - `HomeQuickCaptureActions.swift:39` & `HomeDanasBlock.swift:86`: Stack cleanly at `>= .xxxLarge` if needed so 3-column labels never squash to `0.75x`.
   - `LedgerWidgetPads.swift:81–95`: Move `"Danas"` / `"Today"` out of the 3 tight count columns into one shared micro-header so `10 h 45 min` has full column width.
   - `FamilyPostcardSheet.swift:195` / `RitamExportRenderer.swift:230`: Include formatted day/sleep/feed summary in the preview card `.accessibilityLabel`.

---

## PR 3 — Success States (#4), Prescriptive Errors (#5), Animated Mascot Loaders (#6) & Remembered Data (#7)

**Target branch (after PR 2 merges):** `ux/polish-pr3-feedback-loaders-memory` (Account A / B, `0` SQLite DDL)

1. **#4 Display Success States (Preserving `0 ms` Modal Dismiss & 1 Haptic/Action):**
   - `OnboardingView.swift:178` & `UtilitySheets.swift:680`: Wire `OnboardingCSVImportSheet` completion closure `(Int) -> Void` to surface `l10n.onboardingImportedCSVCount(count)` banner/toast after importing CSV rows.
   - `SettingsExtractedSections.swift:244–256`: Add `"Sačuvano"` / `"Saved"` (`2 s`) + VoiceOver announcement on Caregiver Name save (matching Baby Profile).
   - `CareTherapyViews.swift:396–412, 551`: Show inline `"Stavka je sačuvana"` when saving a `CareItem`, and show an inline confirmation/Undo strip inside `CareItemsManagementSheet` when logging a `CareEntry` (since root `UndoToastHost` sits behind the modal sheet).
   - `EventEditSheet.swift`, `CareEntryEditSheet.swift`, `EditActiveSleepSheet.swift`: Emit post-commit Undo/confirmation pill or VoiceOver announcement (`"Izmena je sačuvana"`).
   - `ZajednoDetailView.swift` / `ZajednoSyncCoordinator.swift`: Show calm inline status banner when `Zajedno` connects or stops sharing (*"Deljenje je isključeno — svi zapisi su sačuvani na ovom telefonu"*).
2. **#5 Write Prescriptive Error Messages:**
   - Mount `InlineErrorBanner` inside `CheckupSheet` (`UtilitySheets.swift`), `ShiftHandoffSheet`, and `FamilyPostcardSheet` (`FamilyPostcardSheet.swift`) so `store.lastErrorMessage` is never hidden behind the modal sheet.
   - Surface calm, actionable errors when `acceptCloudKitShare` fails (`ZajednoSyncCoordinator.swift:42`) or `RitamExportRenderer.renderPNG` returns `nil` (`FamilyPostcardSheet.swift:286`).
   - Differentiate `Zajedno` errors (offline network vs. iCloud storage full `quotaExceeded` vs. expired invite) in `L10n+Zajedno.swift`, and append clear next steps to `JSONBackupError.unsupportedSchemaVersion` (*"Update Mali Ritam in the App Store"*), `ExternalCSVImportError.unrecognizedFormat`, `onboardingCSVReadError` (*"Check that the file is downloaded from iCloud Drive"*), and disk-full SQLite errors (`SQLITE_FULL`, zero `E174.1` disk-API calls).
3. **#6 Animate Loaders (`FD #7.11` & `ADR-024` — Mascot + Status Text, Max 1 Mascot/Screen):**
   - Replace raw `ProgressView()` with `cryptoWorkingRow`-style `MascotView` (`.sleeping` at night / `.resting` by day, `.accessibilityHidden(true)`, static under Reduce Motion) + status text in `SettingsDiagnosticsSection`, `FeedbackAttachmentsCard`, and `OnboardingCSVImportSheet` (which currently has zero loader), plus CSV export in `CheckupSheet`/`SettingsSheet`.
   - Add `MascotView` to `ZajednoDetailView.waitingSection` (`lines 162–198`).
   - On screens that already show `MascotView` (`StorageUnavailableView`, `ZajednoDetailView.offSection`, `ZajednoUnavailableSection`), keep max 1 mascot and update button labels dynamically during work (*"Povezujem se…"*, *"Pripremam pozivnicu…"*, *"Proveravam iCloud…"*).
   - Move `BackupImportSheet.decodeJSONRestorePreview` (600,000 PBKDF2 iterations) off `@MainActor` so `cryptoWorkingRow` animates smoothly without freezing the sheet.
4. **#7 Remember User Data (`0` SQLite DDL — `UserPreferences` JSON + `AppStore` State):**
   - Persist `lastBottleContent: BottleContent?`, `lastComboFeedMethod: FeedMethod?`, `lastTummyTimeMinutes: Int?`, `lastCheckupRange: CheckupRange?`, and `FamilyPostcardSheet` user-toggled preferences (`lastPostcardFormat`, `stickerIncludeCounts`, `postcardIncludeCounts`, `postcardIncludeNickname`, keeping privacy-safe `false` defaults on fresh install and smart `.sticker` from `Ritam` / `.text` from `Settings` until explicitly changed per `ADR-027`; strip device-local transient UI choices in `strippedForBackup()` where appropriate).
   - Lift `Ritam` (`selectedSection`, `displayMode`) and `Nauka` (`selectedDecoderId`) state onto `AppStore` so switching tabs doesn't reset the caregiver's place.
   - Persist non-empty caregiver name typed in `CareQuickCustomLogSheet` / `CareCustomLogSheet` back to `preferences.optionalCaregiverName` when previously unset, and prefill `OnboardingView` drafts if `store.babyProfile` already has data from an early import.
