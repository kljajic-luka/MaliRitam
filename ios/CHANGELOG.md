# Changelog

All notable user-visible and release-readiness changes. One line per change, written for a reader who has not seen the PR; technical detail lives in the linked PR, ADR, or design doc. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [1.0.0-beta.2] - 2026-12-21

### Changed

- Home keeps the bedside first: taller 76 pt log pads, a calm first screen by day, and at night just the hero, the pads and a quiet "Prikaži sve" / "Show everything" link.
- Logging stays on Home: one tap starts or ends a sleep, ends a nursing feed ("Završi podoj" / "End feed") or saves the usual bottle shown on the pad; diapers and feed sides open a small tray above the pads, and holding a pad (or "Sve opcije" / "All options") opens every option.
- After every log the pill names exactly what was saved or started ("Pelena · mokra", "San · 1 h 2 min") with "Izmeni" / "Edit" and "Poništi" / "Undo" for that entry only; an accidental sleep or nursing start can be undone in one tap, and a saved correction reads "Izmena je sačuvana" / "Change saved".
- The logging moment is calmer and clearer: the numbers roll first, then the pill rises, the pad shows a soft check for a second and the hedgehog notices; with Reduce Motion these are short fades.

## [1.0.0-beta.1] - 2026-12-20
### Added
- New sleeping-hedgehog app icon with light, dark and tinted versions, plus the processed Build #1 hedgehog art (layered rig stills, one night grade, widget and Live Activity sizes) ready for the living hedgehog (`ADR-034`).
- More Build #1 hedgehog art: two short clips (curling up to sleep, with a night version, and waking up), happy eyes for the tap reaction, and reading, leaf-shelter and waving poses, ready for the living hedgehog (`ADR-034`).
- Restyled Home Screen widget: "Od hranjenja" / "Since last feed" in large numbers with the hedgehog, the last diaper and sleep, soft category tiles on the medium size, a single-colour hedgehog silhouette in Tinted and Clear modes, and large numbers with no hedgehog in StandBy, still showing only the sanitized times (`ADR-034`).
- One-tap logging from the Home Screen widget: a Hranjenje button on the small size ("Spava 0:42 · od 13:20" with Završi san while a sleep runs), and today's feed, diaper and sleep totals over Hranjenje, Pelena and Spavanje buttons on the medium size; a second accidental tap within a minute is ignored, and the widget still shows no name, notes or daily care (`ADR-036`).
- A living hedgehog: it breathes, blinks and twitches its ears, curls up when a sleep starts and wakes when it ends, notices a new feed or diaper, waves once in the morning, and purrs with happy eyes when tapped; calmer at night, still under Reduce Motion, and paused when off screen (`ADR-034`).
- Gentle, durable save moment: the save button turns into a checkmark only after the entry is safely stored, with a one-tap Undo toast (`ADR-024`, `ADR-025`).
- Resume a nursing or sleep timer stopped less than 20 minutes ago, without a popup (`ADR-026`).
- "Next side" hint and one-tap prefill for breastfeeding; feeds can be anchored to their start or end time (`ADR-026`).
- Faster backfill of earlier times with a magnetic time scrubber (`ADR-026`).
- Import from Nara Baby / Huckleberry CSV right from onboarding (`ADR-026`).
- Calm night-time first launch ("Dan N na ovom svetu" / "Day N in this world") when the app is first opened between 23:00 and 05:00 (`ADR-027`).
- Sunrise/sunset rim on the Ritam clock, computed on device with no location permission (`ADR-027`).
- Export the Ritam day as a transparent sticker or a matte postcard image (`ADR-027`).
- Hedgehog mascot and a 2-step onboarding with a clear local-only privacy promise (`ADR-024`).
- Sculpted, sound-free haptics that soften automatically at night, controlled by one "Taktilni odziv" setting (`ADR-025`).
- 15-second, email-free feedback sheet with an optional anonymous usage summary you can preview before sharing.
- "Last backup" indicator and a calm reminder before moving to a new phone (`ADR-020`).
- Pre-migration database snapshots and 25 MB size limits on imported files (`ADR-020`).
- Lock Screen and Live Activity taps made while the phone is locked are queued and applied after unlock instead of being lost (`ADR-022`).
- Collapsed "3 a.m. helpers (Widget & Siri)" tips in Settings.
- Static, cookie-free `maliritam.com` site (`site/`) with privacy policy, terms, feedback page, screenshots and a 30-second demo video (mock-ups with synthetic data).
- Mac-free TestFlight upload workflow and opaque Day/Dark app icons (`ADR-022`).
- `ADR-028` design for a future v1.2.0 AI companion (documentation only; no code in v1.0 or v1.1).
- `ADR-033` direction for future on-device nursery and rhythm insights, with infant vital signs kept out of scope (documentation only; no code).
- Calm daytime-only encrypted backup reminder below the fold on Početna (never during night hours or active timers, snoozeable for 30 days), updated welcome backup line, and aligned Settings/export backup copy (`ADR-032`, Roadmap S5).
- Zero-PII pilot diagnostics: encrypted, backup-excluded MetricKit archive (10 files / 2 MB cap), last-24h private OSLog excerpt, and opt-in preview before native system sharing in Feedback and Settings (Roadmap S6).
- Pilot-readiness gate (`docs/pilot/READINESS.md`), one-thumb night Founder iPhone data-safety script (`docs/pilot/FOUNDER_IPHONE_SCRIPT.md`), and Wave 1/Wave 2 Pilot Kit (`docs/pilot/PILOT_KIT.md`) ahead of Build #1 (`v1.0.0-beta.1`, Roadmap S8).
- Welcome lets you choose how you feed and open the CSV history importer before starting.
- On iOS 27, the sleep and nursing Live Activities fit the smaller Dynamic Island in landscape and with two activities (a moon, drop, side letter or pause sign instead of a ticking timer), and in StandBy they fill the screen in night ink with larger numbers and no hedgehog.
- At night, Nauka source links and the Settings safe-sleep links open a dark in-app card first, so Safari, which may be bright, opens only when chosen.
- The manual Simulator QA run now records every test journey on video and turns each recording into time-stamped frame strips, so motion can be reviewed on an iPad (premium audit v2).
- The manual Simulator QA run now measures the animated hedgehog's memory overhead against Reduce Motion (`XCTMemoryMetric`) and fails if it exceeds the 12 MB budget, replacing the Mac-only Instruments check (premium audit v2).
- Added a calm, automatic weekly change card on Početna (09:00–20:00, at most once per calendar week) and an "Ova nedelja" comparison view in Ritam showing longest recorded sleep and evening feed clusters with counts and a ±30% logging-change guard.
- Added the dormant private iCloud partner-sync foundation (Zajedno) with two-phone conflict merge rules and strict exclusion of Dnevna nega notes.
- Added the Zajedno partner-sharing experience in Settings and Home: invite flow, caregiver display names, quiet author lines on shared entries, quiet one-tap hugs, timer-conflict notices, and stop-sharing that keeps all local records on both phones (PR B, FD #27).
- New hedgehog art for the coming living-hedgehog update is in the app but not shown yet: a blanket cuddle, a heart hold, a tiny heart, a wake-and-stretch and a snuggle-into-the-blanket moment, and five widget pictures; the hedgehog art budget is now 12 MB (`ADR-034` amendment), and 14 unused older hedgehog pictures were removed.
- Added Zajedno partner widget freshness ("Updated at HH:mm", start-time-only and neutral hedgehog after 30 minutes, heart and sleep hedgehog states) and opt-in quiet local alerts for partner sleep, feed, and nappy entries (all off by default) (PR C, FD #27).
- Added the motion engine for the hedgehog's quieter night idle, sleeping sighs and curls, and responses to saves, hugs, and taps (M1 Core, FD #28).

### Changed
- Streamlined welcome with optional profile details and a one-time Home hint, plus large-text reading and navigation and bilingual copy updates (Build #1 R9).
- Leaner CI: the PR check now builds with the same Xcode (26.6) as TestFlight uploads, and duplicate macOS runs were removed so monthly build minutes last through Build #1 (`ADR-035`).
- Softer "Pastel skin" for Build #1: warm cream Day palette with peach, mint, lilac and butter accents and plum ink, dusty lavender and sand accents at night, clearer night "Sačuvaj podoj" / "Završi san" buttons, calmer copy with no exclamation marks, and one age format everywhere (`ADR-031`).
- Calm Premium v3 redesign of Početna, Ritam, Zapisi, Nauka and capture sheets: warmer, dimmer Night palette, soft category tints, larger touch targets (`ADR-024`).
- Početna is now canvas-first, with a 3-pad quick-log deck and a "Danas" summary (`ADR-024`, `ADR-025`).
- Ritam clock is the screen hero; tap its center to see the day's sleep and feed segments (`ADR-024`).
- Zapisi: day-grouped timeline, tap a row to edit, delete always asks for confirmation and can be undone (`ADR-024`).
- "Nega i terapija" renamed to "Dnevna nega" / "Daily care notes" and "Lek" to "Lična beleška" / "Custom note"; stored data is unchanged (App Review 1.4.1).
- Landing page reworked: one-sentence hero, readable feature cards, honest "Uskoro na App Store-u" label.
- Developer tooling: modular `LittleRhythmCore` (`ADR-018`), XcodeGen project (`ADR-019`), large files split, tiered low-cost CI, AI-agent guardrail hooks and docs.
- Premium Polish Session 2: 2-step onboarding under 30 s with a one-time Feed-pad hint on Home and CSV import moved to Settings; Zapisi sticky day headers with facts-only totals, aligned monospaced times, swipe Delete into immediate Undo, and a quiet "—" line for empty days; Nauka title list with neutral age tags opening a dedicated reading page with citations and non-medical reminders always visible (PR #78).
- Početna active sleep and nursing timers now share one quiet live surface with the newest timer on top, a `Leva | Desna` toggle on the digits line, Night Calm tonal main buttons, a compact `•••` sheet with lossless Undo on discard, and duplicate Danas signals hidden while timers run (`CALM-UX-003`, PR #72).
- Feed saves (quick log, earlier time, and nursing timer) now confirm as "Hranjenje je sačuvano · Poništi" / "Feed saved · Undo" in the Undo capsule and VoiceOver announcement without a coalescing count (PR #77).
- Calm copy, stale feed hero & Zapisi filter peek: feeds older than 24 hours show a quiet date (e.g. "23. nov u 16:21") without the start/end qualifier, empty Home shows one calm hint instead of two, postcard greeting softens to "Pozdrav od nas.", remaining Zapisi care row labels are localized, and Zapisi filter chips now use individual pills with a trailing peek (`CALM-UX-004`, PR-D + PR-E).
- Build #1 colour, depth, paper grain, and reading foundations: warmer Night ink (`#D2CEC4`) and tonal rims with zero night shadows, deeper Day feed ink (`#7A3518`) and softer butter (`#F7EED4`), subtle Day paper grain (off at night and with Reduce Transparency), two-layer warm Day card depth, Liquid Glass Reduce Transparency fallback on floating chrome, and New York serif for Nauka article reading (`ADR-034`, Session R1).
- Quieter, more physical motion and haptics across the app: softer touch-down button presses, calm bounce-free tab and card motion with slower Night Calm timing, and six retuned sound-free haptic patterns plus a gentle hedgehog tap purr (`ADR-034`, Session R2).
- Overnight sleep Live Activity now switches calmly at 7 h 45 m before iOS's 8-hour limit (showing the sleeping hedgehog and keeping "Završi san" ready while computing the exact duration from the saved start time), with a compact sleeping hedgehog and clamped Dynamic Island timer (`ADR-034`, Session R3).
- Baby logs are now included in your own encrypted iPhone/iCloud or Finder backup while keeping full lock-screen encryption and "Data Not Collected", while temporary exports, pre-migration snapshots, the lock-screen intent spool, and widget projections remain excluded (`ADR-032`, Session S4).
- Početna now pairs a header Day/Night toggle and a unified Hero card with the hedgehog, an optional morning summary bubble (07:00–11:00 in Day mode when overnight data exists), three soft "Danas" tiles (sleep, feeds, wet diapers), pinned bottom quick-log pads ("Završi san" while sleep runs), and a floating capsule tab bar with a sliding active pill (`ADR-034`, Session R5).
- Ritam now uses the Concept C 24-hour ring (sleep arcs bridging midnight in "Noćas · od 18:00", outer feed dots, inner diaper ticks, drag scrubbing with a floating readout and tactile event crossings, static night ring, VoiceOver Audio Graph), a non-scrolling 7-day picker strip, a direct "Svi zapisi" history link, and the gentle keepsake bloom haptic when saving or sharing Ritam stickers and postcards (`ADR-034`, Session R7).
- Release traceability and least-privilege TestFlight uploads: `testflight-upload.yml` now supports building from `v*` release tags, automatically pushes an annotated `build/<N>` tag on the exact built commit with full version/build/SHA details in the workflow summary, uses an App Manager App Store Connect API key (`ADR-022` D5), and `scripts/release.sh` + `ios/GITHUB_STANDARD.md` document `v1.0.0-beta.N` changelog cuts (Roadmap S7).
- New installs now enable automatic Night hours (21:00–06:29) by default so Home keeps the dark night look after a night-time welcome; the header moon/sun toggle still overrides it, and existing installs keep their saved choice (`Founder Decision #23`, amends `ADR-027`).
- Folded Početna's top toolbar actions (Za smenu, Za pregled, Dnevna razglednica, Podešavanja) into one menu button beside the moon/sun toggle so Home has a single calm header row.
- First-run empty Početna now shows a single calm hedgehog card instead of empty dashes across the hero, Danas tiles, and recent-entries list until the first entry is logged.
- The hedgehog's living-mascot direction is set: the painted hedgehog moves like a puppet by day and lives in a small nest at night; using the Rive animation runtime is only proposed and waits for an audit (`FD #29`, `ADR-041`).
- Daily postcards open on the visual postcard with the text version one tap away.
- Postcard text starts with the baby's optional nickname and highlights the longest completed sleep in the last 24 hours, or the number of feeds.
- Za smenu shows the last feed, diaper and sleep together above its share controls.
- Quick feed logging offers the next nursing side or a bottle amount from the last feed, with choices based on your feeding preference when there is no usable history.
- Diaper logging puts stool appearance before three equal choices for wet, dirty, or both, with a quiet option to save without a type.
- The English feeding preference in Settings says Bottle.
- Inactive tab labels are a little bolder in Day and Night.
- English mom notes, error messages, and science card titles use more conversational language.
- The Pro roadmap puts iCloud partner sync first, adds keepsakes in v1.2, and includes practical tools alongside the free core.
- The UX-appeal updates are scheduled before the first TestFlight build, with the first sleep-record milestone scheduled after the pilot.
- TestFlight builds and the macOS checks now use Xcode 27.2 (iOS 27 SDK) on GitHub's Xcode 27 machines, and CI fails if the three Xcode pins ever differ (`ADR-038`); the macOS check now still runs the app builds when a core test fails.
- At night, Početna shows the time of the last feed ("Poslednje hranjenje · 02:14") instead of a ticking counter.
- Pressing a log pad no longer adds its own small tick on top of the "saved" vibration, and "undone" now feels like one soft tap, clearly different from "saved".
- The hedgehog blinks at more natural, irregular intervals, blinks less at night, and nods only once when several logs are saved in quick succession.
- First-day empty Početna hides extra companion cards until your first entry arrives and keeps the first-feed hint inside the calm welcome card.
- All four tabs now share the same single-row scrolling header with the theme toggle and utility menu ("⋯") at the top.
- Refreshed the `maliritam.com` site screenshots with real Build #1 Simulator captures showing the pastel theme, night home view, updated feed sheet, and shared single-row tab header.
- The nursing side badge now states the last recorded side ("Poslednja: Leva" / "Last: Left") on that side instead of labeling the opposite side as "Next".
- Welcome, Zajedno, feedback, backup, and Settings links now open the dark confirmation card first at night, and feed, diaper, sleep, and daily-care screens add calm helper notes where choices could feel uncertain.
- Settings and Backup restore options now show calm helper captions, icons across sheets and widgets follow one consistent symbol style, and destructive prompts, nursing discard, bottle labels, and custom time choices use clearer wording.
- Home's one-tap direction for beta.2 is set: logging stays on Home (one tap when there is nothing to choose, otherwise the choices open just above larger pads), the Undo pill gains Izmeni, holding a pad opens the full sheet, and at night Home shows only the hedgehog card and the pads (`FD #30`, `ADR-042`); the app itself changes in the beta.2 PRs.

### Fixed
- Small text (Undo count, Ritam ring hours, Zapisi badges, Settings notes) never drops below 13 pt at night, as the Build #1 spec requires; a lint check keeps it that way (R10, `ADR-034`).
- Ritam sleep arcs now line up with the clock ring, and Day-mode sleep color is easier to tell apart (`CALM-UX-002`).
- Live timers no longer flicker their last digit; note placeholder and duplicate freshness text fixed (`Founder Decision #14`).
- Text no longer clips at the largest Dynamic Type sizes; Cancel buttons no longer crop on iOS 26.
- Undo button taps are never swallowed by the toast's swipe-to-dismiss.
- Small Day-mode labels have stronger contrast; all Day/Night color pairs are checked against WCAG 2.1 in CI.
- Remaining numeric log values are redacted (`privacy: .private`).
- Removed every production force unwrap and `try!`.
- Xcode 26 / Swift 6 build and UI-test fixes so `main` builds and simulator tests pass.
- Local storage errors now show a calm recovery screen ("Try again" and zero-PII "Share diagnostics") instead of silently falling back to memory; diagnostics now report `"unknown"` when schema version cannot be read and keep numeric error codes private (`privacy: .private`).
- Zapisi brings the selected filter into view when the tab appears. The simulator tour can return to Sve after visiting the filters on the right.
- Your baby's log history is now checked on every save to make sure it stays included in your iPhone and iCloud backup, even on phones that first installed an earlier test version (`ADR-039`).
- The export share sheet now stays dark at night instead of briefly showing a light system sheet.
- Automated Codemagic PR status comments no longer report "passed" when a build stops before running steps (such as a source fetch or merge failure); they now require a final-step pass marker and otherwise report "did not finish".
- Automated UI test journeys now tap the Back button by identifier/label instead of toolbar index, wait for tab fades and Ritam clock draw-in before accessibility audits and screenshots, and defer AX5 captures to the real-AX5 accessibility suite.
- Zapisi day headers now place each day's summary on its own left-aligned line beneath the date instead of wrapping raggedly on the right.
- The running sleep timer on Početna now says "Završi san" / "End sleep" to match the sleep pad below, and all three Danas tiles now use consistent sentence-case labels ("Spavanje", "Hranjenje"/"Hranjenja", "Mokra pelena"/"Mokre pelene"/"Mokrih pelena").
- Saving or undoing a log on Početna now updates the hero readout, Danas tiles, and "Poslednji zapisi" list together without value lag, blank frames, or rows sliding over the section header.
- When both nursing and sleep timers run at the same time on Početna, the live timer card now uses a compact dual-timer layout so the Danas summary tiles stay visible above the quick-log pads.
- Switching between tabs now fades the outgoing screen out before the next screen fades in, avoiding brief double-exposed layouts while preserving the 160 ms Reduce Motion crossfade.
- Fixed `./scripts/check.sh` and `./scripts/release.sh` crashing on macOS Bash 3.2 (`CHANGED_SWIFT[@]: unbound variable`) when no Swift files changed, and aligned Build #1 (`1.0.0-beta.1`) release notes and readiness docs.
- Fixed Welcome screen contrast audit failures by combining the `SR · EN` toggle text cleanly and giving the legal links and bottom action footer solid canvas backing.


## [2.0.0 / Release 1.0] - 2026-11-22 (Wave 1–3 Complete: M0, M1, M2, M3, M4, M5)
### Added
- **M1 — `LittleRhythmCore` v2 (Swift 6 Strict Concurrency, 73/73 `swift test` + 41/41 `LittleRhythmCoreCLIHarness`):**
  - Expanded domain models (`BabyProfile`, `FeedDetails` v2 with `leftDurationSeconds`/`rightDurationSeconds` and `BottleContent`, `SleepTag`, `StoolNote`, `TummyTimeDetails`, `ActiveFeedDraft`, `CareItem`/`CareEntry`, `originDeviceId`, `legacySourceId`, `AppLocale`, `VolumeUnit`, `FeedingMode`, `DevelopmentalStage`).
  - Release 1.0 free-core `EntitlementProviding` contract (`ProFeature`, `EntitlementSnapshot.freeCoreRelease1`, `FreeCoreEntitlementService`).
  - Atomic lossless SQLite `v1 -> v2` migration (`SQLiteEventStore` with `babies`, `active_feed_draft`, `care_items`, `care_entries`, `outbox_ops`, `sync_metadata`, `PRAGMA user_version = 2`, WAL + `synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`) verified against frozen v1 database fixtures.
  - Private local-only `CareTherapyService` & `CareValidator` (templates for `Vitamin D`, `Pelenska krema`, `Fiziološki rastvor (nos)`, pin/archive, 30-minute duplicate guard, and strict exclusion from `ShiftHandoffSnapshot`, `FamilyPostcardSnapshot`, `CheckupSnapshot`, `CSVExporter`, and `WidgetProjectionStore`).
  - `RhythmEngine` (24-hour radial clock arc clipping across midnight and `06:30`/`20:00` day/night boundaries, sparse-day `"—"` honesty, 0–12m developmental sleep stages).
  - Full bilingual (`sr-Latn` + `en`) `ScienceCatalog` (5 peer-reviewed articles citing Dr. André Fenton/Wallisch NYU, Dr. Mark Blumberg University of Iowa, Dr. Rebecca Spencer UMass Amherst, Dr. Michelle Lampl Emory University, and AAP + Halo Beba / UNICEF Serbia; 5-item interactive Blumberg decoder; contextual Brain Micro-Insights).
  - Gender-neutral, sparse-safe `FamilyPostcardFormatter` (`Dnevna razglednica`) and expanded `SerbianFormatter` (`ml`/`oz`, `24 sata`, neutral baby age).
  - `BackupCrypto` (`CryptoKit` AES-GCM 256-bit + PBKDF2-HMAC-SHA256 `210,000` iterations with strict DoS bounds), `JSONBackupCodec` (v2 merge & replace-all restore), `LegacyWebImporter` (Mali Ritam Web v1 JSON importer with sample skip & Vitamin D deduplication), `NaraHuckleberryCSVImporter` (free Nara Baby & Huckleberry CSV importer), and sanitized `WidgetProjectionStore`.
- **M2 — `LittleRhythmApp` v2 4-Tab Quiet Bedside Notebook UI (278/278 `Localizable.xcstrings` bilingual parity):**
  - Reconciled Quiet Bedside Notebook palette (`NurseryTheme`: Day `#F7F4EF`/`#212B2A`/`#216052`, Night `#121817`/`#E6EEE9`/`#9FD9C2`, and disciplined `Ritam` chart tokens).
  - 4-tab `RootView` (`Početna`, `Ritam`, `Nauka`, `Zapisi`) with compact top toolbar (`Za smenu`, `Pregledi` menu -> `Za pregled`, `Dnevna razglednica`, quick theme toggle, and `Podešavanja`), universal 8-second 1-tap Undo banner (`Sačuvano · Poništi` / `Zapis je obrisan · Vrati`), and App Switcher privacy shield.
  - Layered 3 a.m. `HomeView` with live Sleep & Dual-Side Breastfeeding timer strips, shared 3-row `Poslednji zapisi` ledger, three `>= 52 pt` primary action rows, and below-the-fold companions (`Nega i terapija`, `Vreme na stomaku` `+3 min`, collapsible `Šta bebin mozak radi sada`).
  - Enhanced `FeedCaptureSheet` (2-tap `Brzi unos` + live `Tajmer dojenja`), `DiaperCaptureSheet` (2-tap instant save + neutral `StoolNote`), `SleepCaptureSheet` (tags + completed sleep backfill), `RhythmRadialClockView` (SwiftUI `Canvas` 24h concentric clock), `RitamView` (clock + stage timeline + 3 Swift `Charts`), `NaukaView`, day-grouped `HistoryView`, `CareTherapyViews`, `FamilyPostcardSheet`, `BackupImportSheets`, and `SettingsSheet` v2.
- **M3 — Platform Extensions, Zero-PII Observability & 3-Config Build Isolation (Wave 2B — W6):**
  - Dual Lock Screen Live Activities (`SleepLiveActivityWidget` + `FeedLiveActivityWidget` with interactive `.requiresAuthentication` intents: `StopSleepLiveActivityIntent`, `SwitchBreastSideLiveActivityIntent`, `PauseResumeFeedLiveActivityIntent`, `StopFeedLiveActivityIntent`).
  - Opt-in privacy-safe Home Screen Widget (`LatestLedgerWidget` in `.systemSmall` and `.systemMedium`, reading only sanitized `WidgetProjection.json`).
  - Expanded Siri & Action Button `AppIntents` (`LittleRhythmShortcuts`: 6 authenticated shortcuts).
  - Zero-PII observability (`DiagnosticsManager` with 8 redacted `os.Logger` categories under `com.kljaja.littlerhythm`, `MXMetricManagerSubscriber`, and user-copied non-PII diagnostic bundle).
  - Three isolated Xcode build configurations (`Config/{Debug,BetaSynthetic,Release}.xcconfig`), entitlements, `PrivacyInfo.xcprivacy`, and compile-time guarded `UITestScenarioSeeder` (`ZERO_LEAKS` in Release binary).
- **M4 & M5 — Automated QA, Accessibility Audits, 11-Scenario Visual QA Matrix, CI/CD & Compliance Docs (Wave 3 — W7):**
  - Updated `LittleRhythmCoreCLIHarness` (`41/41` checks) and added `ios/scripts/audit_copy_and_release.sh` (bilingual parity, forbidden-copy scan, plist lint, and Release binary symbol isolation gate).
  - Updated `LittleRhythmAppUITests` (end-to-end 4-tab v2 flows + `performAccessibilityAudit()`) and `LittleRhythmVisualQATests` (11-scenario `SYNTHETIC SIMULATOR CAPTURE` PNG matrix exported to `ios/qa-artifacts/screenshots/`) verified on both `MaliRitam-SE3` (`375 pt`) and `MaliRitam-iPhone16`.
  - Added 3-job GitHub Actions pipeline (`.github/workflows/ios-ci.yml`) and updated `THREAT_MODEL.md`, `QA_DEVICE_RUNBOOK.md`, `CLINICAL_AND_COPY_REVIEW_PACK.md`, and `PRIVACY_AND_APP_STORE_PACK.md` to v2.0.

## [1.0.0-rc1] - 2026-11-21 (v1 Baseline — Superseded by v2.0 Release 1.0)
- Initial 2-tab v1 baseline (`Početna`, `Zapisi`, `Za smenu`, `Za pregled`, `Podešavanja`, SQLite v1, Sleep Live Activity, CSV export).
