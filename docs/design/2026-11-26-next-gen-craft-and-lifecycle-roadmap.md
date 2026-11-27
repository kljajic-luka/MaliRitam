# Next-Generation 3 a.m. Forgiveness, Maternal Mental-Load Relief, Ambient iOS Craft & Heirloom Lifecycle Blueprint (`ADR-026`)

> **Normative Contract:** [`ios/DECISIONS.md`](../../ios/DECISIONS.md) (`ADR-026`) · **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) (Row 10) · **Post-`v1.0` Specs:** [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) · **Live Board:** [`docs/TASK_BOARD.md`](../TASK_BOARD.md)

- **Date Locked:** `2026-11-26`
- **Status:** Chapter 1 (`CRAFT-006`..`009`) **MERGED (`#58`)** · Chapters 2–4 Active (`ADR-026`, `Founder Decision #10` — Builder-Checked `7/7` edge cases resolved; **harmonized with `ADR-027`** [`2026-11-27-wow-effect-and-versioning-spec.md`](2026-11-27-wow-effect-and-versioning-spec.md), which ships `FEAT-110-BABINE` early inside Build #1 `WOW-003` and replaces `v1.3.0` `FEAT-130-SOFT-RIBBON` with `v1.1.0` `FEAT-110-GROWTH-RINGS`)
- **Scope Shape:**
  1. **Immediate Pre-Build-#1 `v1.0` Wave (`CRAFT-006` → `CRAFT-009`):** 4 modular, lane-pure Swift slices (`<= 350` net Swift LOC each, **zero SQLite DDL migration** on `SQLite v3` / `Backup v2`), executed via **one autonomous multi-subagent orchestrator session** during the 5-day window before the ~1 Dec 2026 GitHub Actions quota reset.
  2. **Master `v1.1` → `v2.0` Lifecycle & ADA Craft Blueprint (`ADR-026`):** Harmonizes all 15 net-new innovations from the November 2026 Maternal Psychology & Ambient iOS Deep Research audit with [`ADR-022`](../../ios/DECISIONS.md), [`ADR-023`](../../ios/DECISIONS.md), [`ADR-024`](../../ios/DECISIONS.md), and [`ADR-025`](../../ios/DECISIONS.md).

---

## 1. Intent & 3 a.m. Caregiver Why

Legacy baby trackers entered a late-2026 trust rupture (retroactive core-logging paywalls, per-parent fees, multi-hour partner sync lag, and anxiety-monetizing sleep predictions), while CHI 2025/2026 longitudinal studies show that conventional trackers punish exhausted 3 a.m. working memory, induce incomplete-day guilt during *babine* or daycare transitions, and mistake healthy maternal intuition (Weeks 8–16 tapering) for churn.

At 3 a.m. with one arm immobilized holding a newborn and dark-adapted eyes (`#101413` Night v3):
1. **Mistakes happen:** A mother taps *Save* instead of *Switch Side* after one breast, or baby wakes 4 minutes after stopping a sleep timer. Today she must start a dummy session, do mental math, and edit/delete rows.
2. **Midnight wheels fail:** Backfilling a `23:47` feed or adjusting an active sleep start at `00:12` on a 3-column `DatePicker` risks flipping the date or AM/PM into a `"future timestamp"` error.
3. **Paywall refugees hesitate on Minute 1:** Thousands of parents leaving Nara Baby / Huckleberry carry months of CSV logs; hiding [`NaraHuckleberryCSVImporter`](../../ios/LittleRhythmCore/Sources/RhythmBackup/NaraHuckleberryCSVImporter.swift) inside Settings misses their first-run relief moment.
4. **Months 2–18 need a three-act arc:** Mali Ritam must evolve seamlessly from **Act I: Survival External Memory** (Weeks 0–8) → **Act II: Selective Calm Companion & Family Boundary Shield** (Months 2–7) → **Act III: Zero-Permission Heirloom & Baby #2 Notebook** (Months 6–18+).

---

## 2. Goals, Non-Goals & Anti-Goals (`premium-ui` Anti-AI Alignment)

### Goals
- Ship 100% of **Chapter 1 (`CRAFT-006`..`009`)** into **TestFlight Build #1 (`v1.0.0`)** with **zero SQLite schema changes** (`SQLite v3` intact), zero new third-party dependencies, and 100% `$0` Linux Swift `6.3.2` verification.
- Lock exact screen, gesture, haptic, privacy, entitlement (`FreeCore` vs. `Mali Ritam Pro`), and schema (`v4`–`v6`) contracts for **Chapters 2–4 (`v1.1` → `v2.0`)**.
- Execute `CRAFT-006`..`009` via **one autonomous orchestrator session** dispatching sequential `self` builder subagents + fresh read-only `research` reviewer subagents (`inherit` workspace & `inherit` model) to maximize quality and conserve quota.

### Non-Goals (For the Pre-Build-#1 `CRAFT-006`..`009` Wave)
- Zero SQLite DDL migrations (`PRAGMA user_version` stays `3`; `JSONBackupCodec` stays `schemaVersion = 2`).
- Zero CloudKit `CKShare`, StoreKit 2 Pro paywalls, `watchOS` targets, or `JournalingSuggestionsPicker` entitlements in `v1.0.0`.
- Zero unparking of `UtilitySheets.swift` full-file split (`refactor/split-utility-sheets` stays parked until post-pilot; only `<= 10` lines of Settings parameter forwarding are authorized in `CRAFT-007`).

### Anti-Goals & Hard Rejections (Enforced on Sight)
- **Zero Rive / Lottie / WebP third-party runtimes (`ADR-001`, `ADR-024`):** All mascot states (`morningStretch`, `tuckedLeaf`) use transparent sRGB PNG `.imageset` slices in `Assets.xcassets/Mascot/` animated strictly via native iOS 17+ SwiftUI (`keyframeAnimator`, `phaseAnimator`, opacity twin crossfade).
- **Zero App Group SQLite (`ADR-004`, `ADR-017`):** Primary SQLite never leaves private `0o700` Application Support (`FileProtectionType.complete`); locked-screen Widgets, Live Activities, Control Center, and Stateful Toggle Intents route exclusively through `< 4 KB` `WidgetProjection.json`, Class C `ActiveTimerStateHint.json`, and `ADR-022`'s Class C `PendingIntentOps.jsonl` spool.
- **Zero Inactivity Surveillance Nags (`ADR-023` §3 #9):** Gentle Graduation (`v1.3`) **never** triggers on `< 1 entry/day` inactivity; it triggers strictly on positive steady native logging (`>= 8` weeks age + `14` steady natively logged days + zero Comfort/Observation flags).
- **Zero Anti-AI / Night-Hostile UI (`premium-ui`):** No confirmation modals (`"Are you sure?"`) on timer resume or cancel-resume; no Liquid Glass on cards, lists, science articles, or clock backgrounds; no glass-on-glass stacking; no un-clamped high-sharpness night haptics (`21:00–07:00` clamps `sharpness <= 0.20–0.28` and suppresses `.padPressIn`); no hidden-only gestures without explicit button / VoiceOver equivalents.

---

## 3. Non-Negotiable Invariants & Verification Reality

1. **Zero Third-Party SDKs & `"Data Not Collected"` (`ADR-001`, `ADR-022`):** Apple frameworks only; zero analytics, crash, ad, or animation SDKs.
2. **8-Surface Privacy Vault Exclusion (`ADR-023` §7):** `Dnevna nega` (`care_items`/`care_entries`), `Mamin mirni kutak` (`B4`), `checkup_questions` (`P3`), `temperature_logs` (`B8`), and `food_exposures` reaction notes (`B7`) are physically excluded from `Za smenu`, `Dnevna razglednica`, *Babine* PNG snapshots, CSV exports, `WidgetProjection.json`, Live Activities, `v1.1` `CKShare` (both Co-Parent and Read-Only Family Supporter roles), and `v2.0` sitter sync.
3. **Bilingual Non-Clinical Copy (`sr-Latn` Ekavica + `en`):** 100% `Localizable.xcstrings` parity, gender-neutral baby grammar, sparse `"—"` honesty, zero clinical `"terapija"`/`"lek"`/`"doza"` nouns (`scripts/lint-copy.py`).
4. **Hardware Reality (`iPad + iPhone Only` — Zero Mac Requests):** Automated checks run on Linux (`./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main`); macOS Xcode/Simulator/XCUITest checks are labeled `BLOCKED (no Mac — iPad/iPhone only)` (unblocked via `codemagic.yaml` / `.github/workflows/testflight-upload.yml` once quota resets ~1 Dec 2026); real-device haptics/OLED glare checks are labeled `BLOCKED (needs TestFlight on iPhone)`.

---

## 4. Approaches Considered & Locked Execution Choice

| Approach | Structure | Trade-Offs | Verdict |
|---|---|---|---|
| **`(Locked)` Approach A — 4-Slice Lane-Isolated Wave (`CRAFT-006`..`009`, `<= 350` Swift LOC/slice) via 1 Autonomous Subagent Session** | Sequential `self` builder subagents per slice (`B -> A -> A -> C/B`) + read-only `research` `/independent-review` subagents in a single orchestrator session on `inherit` workspace. | Preserves `<= 350` LOC modular review clarity, isolates custom `DragGesture` scrubber physics (`CRAFT-008`) from SQLite timer state (`CRAFT-006`/`007`), avoids multi-chat manual handoff overhead, and ships 100% of Chapter 1 in Build #1 with zero DDL risk. | **CHOSEN (`Founder Decision #10`)** |
| **Approach B — Compressed 2-Slice Mega-UI Split (`~290` Core + `~580` UI LOC)** | Merges all Home, Sheet, Scrubber, Settings, Onboarding, and XCUITest edits into one ~14-file UI diff. | Exceeds `<= 400–450` LOC review ceiling and tangles gesture math, file importers, and active timer mutations while local Simulator is unavailable. | Rejected |
| **Approach C — Defer Magnetic Scrubber to `v1.1.0`** | Ships Resume Timer, Opposite-Breast, Hold-for-Timer, Start/End Anchor, and Onboarding CSV now; holds `MagneticBackfillScrubber` until post-Build-#1. | Lower gesture complexity, but leaves midnight wheel/picker friction inside Custom backfill and active-sleep edits during initial Build #1 nights. | Rejected |

---

## 5. Chapter 1 Locked Design Contract — Pre-Build-#1 `v1.0` Wave (`CRAFT-006` → `CRAFT-009`)

### 5.1 Zero-Popup Resume Last Saved Timer (`Nastavi tajmer`, `< 20 min`) & Safe Cancel-Resume Restore
- **Eligibility Rule (`ResumableTimerResolver` in `RhythmDomain`):**
  - Window: `1,200` seconds (`20` minutes) measured from the completed live-timer event's `endedAtUtc` (`eventEndUtc <= now && now.timeIntervalSince(eventEndUtc) <= 1200`).
  - Eligible events (active `babyId`, `!event.isDeleted`):
    - **Sleep (`.sleep`):** Always has `details.endedAtUtc > event.occurredAtUtc`; eligible whenever `store.home.activeSleep == nil`.
    - **Live-Timer Nursing Feed (`.feed`):** Eligible strictly when `details.method == .breast` **and** `details.endedAtUtc != nil` (live-timer completion, avoiding false positives on manually entered historical durations) **and** `store.home.activeFeed == nil`.
  - **Scope Cap:** Only the **most recent** completed timed nursing feed and/or **most recent** completed sleep within `< 20 min` displays the `Nastavi` / `Resume` pill (in both `HomeRecentEntriesSection` and `HistoryTimelineRows`).
- **Dual-Slot Zero-DDL Metadata & Note Preservation (`UserPreferences`):**
  - Persist **two independent optional slots** on `UserPreferences` (`decodeIfPresent`, **explicitly stripped to `nil` inside `JSONBackupCodec.exportBackup`** and wiped on `eraseAllData()`):
    - `resumedFeedMeta: ResumedTimerSessionMeta?`
    - `resumedSleepMeta: ResumedTimerSessionMeta?`
  - Fields on `ResumedTimerSessionMeta`: `draftId: UUID`, `originalEventId: UUID`, `originalStartedAtUtc: Date`, `originalEndedAtUtc: Date`, `gapSeconds: Int`, `includeGap: Bool`, `gapTargetSide: BreastSide?`, and `originalNote: String?`.
  - **Note Preservation on Save (Home, Sheet & Lock Screen `PendingIntentOps.jsonl`):** When stopping a resumed timer, if the newly entered `note` is `nil` or empty, automatically carry forward `meta.originalNote`; if the user also typed a new note in the sheet, join cleanly (`"\(originalNote) · \(newNote)"` truncated safely to `EventValidator.maxNoteLength = 160`) before clearing `meta`.
- **Gap Handling & 1-Tap Inline Toggle:**
  - **Nursing (`.feed`):** **Skips/pauses the gap by default** (`includeGap = false`) so only latched seconds count (`leftAccumulatedSeconds` and `rightAccumulatedSeconds` restored from the saved event; `activeSide` restored from `details.breastSide == .right ? .right : .left`, or opposite of `lastBreastSideMemory` if `.both`; `lastResumedAtUtc = now`; `lastResumedMonotonicSeconds = monotonic?.seconds`).
  - **Sleep (`.sleep`):** **Includes the gap by default** (`includeGap = true`) so brief resettling stays part of one continuous sleep (`startedAtUtc = event.occurredAtUtc`).
  - **Inline Toggle (`Uračunaj pauzu` ↔ `Bez pauze` / `Include Xm gap` ↔ `Skip Xm gap`):** Rendered inside `HomeActiveFeedStrip`, `FeedNursingTimerSection`, `HomeActiveSleepStrip`, and `EditActiveSleepSheet` whenever `resumedFeedMeta?.draftId == draft.id` / `resumedSleepMeta?.draftId == draft.id` and `gapSeconds >= 60`:
    - **Feed:** Atomically adds/subtracts `gapSeconds` on `gapTargetSide` and updates `FeedLiveActivityController`.
    - **Sleep:** Shifts `ActiveSleepDraft.startedAtUtc` between `originalStartedAtUtc` (`includeGap = true`) and `originalStartedAtUtc.addingTimeInterval(TimeInterval(gapSeconds))` (`includeGap = false`) and updates `SleepLiveActivityController` + `WidgetProjection`.
- **Atomic Resume & Forgiving Cancel-Resume (`Founder Builder-Check Call #1`):**
  - **On `Nastavi` (`resumeRecentEventAsTimer`):** Inside one SQLite `withTransaction`, verify eligibility and absence of an active draft of that kind, soft-delete `originalEvent` (`deletedAtUtc = now`, `revision += 1`, outbox tombstone), insert the reconstructed `ActiveFeedDraft` / `ActiveSleepDraft`, persist `resumedFeedMeta` / `resumedSleepMeta`, and clear any `UndoToastState` targeting `originalEvent.id`.
  - **On `Odbaci` / `Otkaži nastavak` (`discardFeedTimer` / `discardSleepTimer` when `resumed*Meta` matches active `draft.id`):** Instead of destroying the parent's prior 2-hour sleep or 25-minute nursing log, **atomically delete the active draft AND un-delete `originalEvent` (`deletedAtUtc = nil`, `updatedAtUtc = now`, `revision += 1`, outbox upsert)** and clear `resumed*Meta`! Button label on resumed timers reads `"Otkaži nastavak (zadrži zapis)"` / `"Cancel resume (keep saved log)"` (`0` confirmation popups, `0` data loss).

### 5.2 Consistent Cross-Surface `"From End"` Feed Timestamp Anchor & `5m` / `1m` Step
- **Model (`UserPreferences`, Zero DDL):**
  - `feedTimestampAnchor: FeedTimestampAnchor = .start` (`.start` | `.end`, `Codable`, `decodeIfPresent`).
  - `manualTimeStepMinutes: Int = 5` (clamped to `1` or `5`, `decodeIfPresent`).
- **Safe End-Time Resolution (`FeedTimestampAnchor.effectiveDate(for:now:)`):**
  - When `.start`: returns `event.occurredAtUtc`.
  - When `.end` on a `.feed` event:
    - If `details.endedAtUtc != nil`: returns `min(details.endedAtUtc!, now)`.
    - Else if `let dur = (details.leftDurationSeconds ?? 0) + (details.rightDurationSeconds ?? 0), dur > 0`: returns `(event.occurredAtUtc.addingTimeInterval(TimeInterval(dur)) <= now) ? event.occurredAtUtc.addingTimeInterval(TimeInterval(dur)) : event.occurredAtUtc` (preventing manual quick-duration entries logged at `Sada` from computing a future end timestamp and freezing at `"0m ago"`).
    - Else: returns `event.occurredAtUtc`.
- **Cross-Surface Consistency (`Founder Builder-Check Call #2`):**
  - `FeedTimestampAnchor.effectiveDate(for:now:)` drives **every** relative `"time since last feed"` readout consistently across:
    1. `HomeDanasSummary` (`"Danas"` hero readout on `Početna`, showing a quiet `.caption` `"od početka"` / `"od kraja"` · `"from start"` / `"from end"` qualifier whenever a timed feed exists, while keeping empty `"Poslednji podoj · —"` on `home.danas` 100% unchanged).
    2. `HomeRecentEntriesSection` (`NotebookFormatting.recentRelativeFreshness` for `.feed` rows so Home never shows `"pre 5 min"` directly above `"pre 40 min"` for the same feed).
    3. `WidgetProjectionStore` (`lastFeedUtc` written into `WidgetProjection.json` for Home Screen & `v1.1` StandBy widgets).
    4. `ShiftHandoffSnapshot` / `SerbianFormatter.formatShiftHandoffText` (`Za smenu` relative feed freshness).
  - Raw clock range strings in `Zapisi` (`HistoryTimelineRows`) continue displaying truthful start–end clock times (`02:00–02:35`).
- **Settings Placement:** Add `Računanje vremena podoja` (`Od početka` / `Od kraja`) and `Korak ručnog unosa vremena` (`5 min` / `1 min`) inside `SettingsNightHelpersSection.swift` (forwarding `store` via a `<= 10`-line call-site edit in `UtilitySheets.swift`).

### 5.3 Smart Opposite-Breast Pre-Selection & 1-Gesture Hold-for-Timer Deck
- **`OppositeBreastResolver` (`RhythmDomain`):**
  - `.left` → `.right`; `.right` → `.left`; `.both` or `nil` → `nil`.
- **`FeedCaptureSheet` & `FeedNursingTimerSection` Behavior (XCUITest-Safe):**
  - Keep `method = nil` initially on Quick tab so `app.buttons["Zabeleži sada"]` in `LittleRhythmAppUITests` passes 100% unchanged.
  - When `OppositeBreastResolver` returns `nextSide`:
    1. Surface a 1-tap quick-save chip above the method chips: `"Zabeleži podoj · Desna (sledeća)"` / `"Log nursing · Right (next)"` (`0 ms` commit & dismiss) AND auto-set `breastSide = nextSide` when the parent taps `.breast`.
    2. Show a subtle `"Sledeća"` / `"Next"` capsule badge on `nextSide` inside `FeedNursingTimerSection` while keeping `"Leva strana"` and `"Desna strana"` accessible text intact.
- **Hold-for-Timer on `HomeQuickCaptureActions`:**
  - Single tap still opens the 2-tap capture sheet (`home.action.{feed,diaper,sleep}` unchanged).
  - Attach `.contextMenu` **and** VoiceOver `.accessibilityAction` on `Hranjenje` (starts live nursing timer on `nextSide ?? .left` when `activeFeed == nil`) and `Spavanje` (starts live sleep timer immediately when `activeSleep == nil`).

### 5.4 Hybrid Magnetic Backfill Scrubber Across Capture, Active-Sleep & `< 12h` Edit Sheets (`Founder Builder-Check Call #3`)
- **Component (`LittleRhythmApp/Views/Components/MagneticBackfillScrubber.swift`, `<= 250` lines):**
  - **Top Row:** `Sada` (`0m`), `-5m`, `-15m`, `-30m` 1-tap chips (`>= 44 pt`).
  - **Middle Row (`64 pt` Horizontal Thumb Ruler):** Right-anchored at `Sada` (`0m`), scrubbing left to `-720m` (`-12h`) in `manualTimeStepMinutes` (`5m` or `1m`) magnetic detents (`BackfillScrubberMath` — future timestamps unreachable; progressive 45%/55% track split around `-60m`), with a `36 pt`-elevated monospaced pill (`"juče 23:45 · pre 25 min"`).
  - **Bottom Escape Hatch:** `"Stariji datum i vreme…"` / `"Older date & time…"` revealing bounded `in: ...maxDate` `DatePicker`.
  - **Mounted Surfaces:**
    1. `EarlierTimeDisclosureSection` (`CaptureSheetComponents.swift` — keeping `"Unesi ranije vreme"` disclosure header intact for `FeedCaptureSheet`, `DiaperCaptureSheet`, and `SleepCaptureSheet`).
    2. **`EditActiveSleepSheet.swift` (`startTimeCard`):** Replaces the bare wheel/compact picker when `now.timeIntervalSince(activeStartEdit) <= 12 * 3600` so adjusting *"fell asleep 25m ago at 23:47"* at `00:12` is 1-thumb effortless (`Stariji datum…` fallback for `> 12h`).
    3. **`EventEditDateSection` (`EventEditCommonSections.swift`):** Uses `MagneticBackfillScrubber` for single-timestamp events within `12h` of `now`, and for `< 12h` completed `.sleep` events renders a compact `[Početak | Kraj]` (`[Start | End]`) segmented control driving a single `MagneticBackfillScrubber` (enforcing `start < end <= now` via `BackfillScrubberMath` so `AX5` half-sheets never stack two wide sliders).
  - **Haptics & Accessibility:** Frequency-gated (`>= 45 ms`) whisper ticks (`I = 0.20, S = 0.24` daytime; clamped `S <= 0.16, I = 0.14` during `21:00–07:00` Night Calm; gated by `hapticsEnabled`), plus VoiceOver `.accessibilityAdjustableAction`.

### 5.5 Calm Onboarding Step 3 CSV Doorway & Native-Only Prompt Isolation
- **Onboarding UI (`OnboardingProfileStep` in `OnboardingStepViews.swift` + `OnboardingView.swift`):**
  - Tinted optional row (`onboarding.importCSV`) below the profile card invoking `NaraHuckleberryCSVImporter` (`<= 25 MB` cap, SHA-256 `legacySourceId` dedupe, preview confirmation, atomic SQLite import) and displaying `"Uvezeno unosa: N"` inline once imported.
  - **Skip Safety:** Tapping `"Preskoči za sada"` (`onboarding.skip`) after importing a CSV **keeps all imported SQLite events** and skips only optional nickname/birth-date profile saving.
- **Native-Only Prompt & Graduation Isolation (Explicit Builder Call):**
  - `FeedbackPromptEligibility`, `ReviewPromptEligibility` (`AppStore+Feedback.swift`), and `v1.3` Milestone Graduation filter active events to **`event.legacySourceId == nil`** when computing `activeLoggedDays` and `totalActiveEvents` — guaranteeing that importing 90 days of Nara/Huckleberry history on Day 1 **never** fires premature feedback cards or `StoreKit` `requestReview()` prompts before genuine Mali Ritam usage.

### 5.6 Motion & Haptics Spec Table (`ADR-025` / `ADR-024`)

| Surface / Trigger | Token | Curve / Keyframes | Sub-steps (numbered) | Haptic (`Taktilni odziv`-gated) | Night Calm (`21:00–07:00`) | Reduce Motion Fallback | Blocks 2-Tap? |
|---|---|---|---|---|---|---|---|
| `Nastavi` (`<20m`) pill -> Active Timer Strip | `press` -> `appear` -> `number` | `80ms` `0.97` press -> `spring(0.32, bounce: 0.12)` strip expand -> `.numericText()` | 1. Atomic SQLite soft-delete + draft insert (`0ms`) 2. Clear matching Undo toast 3. Fire `.sleepStarted` haptic 4. Expand active strip | `playSleepStarted` (`playsHapticsOnly`) | `S <= 0.20`, `I * 0.58`, `bounce = 0.06` | `160ms` `.opacity` crossfade, static digits | No (`0ms`) |
| `Otkaži nastavak` (Cancel Resume) | `press` -> `select` | `80ms` press -> `.easeOut(0.18)` strip collapse + ledger row restore | 1. Atomic draft delete + `originalEvent` un-delete (`0ms`) 2. Clear `resumed*Meta` 3. Fire `.undo` haptic | `playUndoRewind` | `S <= 0.28`, `I * 0.62` | `160ms` `.opacity` crossfade | No |
| Inline Gap Toggle (`Uračunaj pauzu` / `Bez pauze`) | `select` -> `number` | `.spring(0.22, bounce: 0.0)` chip + `.spring(0.28, bounce: 0.0)` `.numericText()` | 1. Update `resumed*Meta` & draft (`0ms`) 2. Sync Live Activity & Widget 3. Roll counter | `.selection` | Same (`0` bounce) | `160ms` crossfade, instant digits | No |
| Magnetic Backfill Scrubber drag | `number` | `1:1` thumb tracking + `.snappy(0.18)` detent settle | 1. Map drag X -> clamped `minutesAgo` (`0..720`) 2. Gate tick `>= 45ms` 3. Update `36pt` floating pill | Whisper detent (`I=0.20, S=0.24`, `>=45ms` gate) | Clamp `S <= 0.16`, `I = 0.14` | Instant pill readout, no scale | No |
| Home Pad Hold-for-Timer | `press` -> `appear` | Context-menu / instant draft insert -> `spring(0.35, bounce: 0.16)` strip | 1. Start monotonic draft (`0ms`) 2. Fire `.sleepStarted` 3. Reveal active strip | `playSleepStarted` | `S <= 0.20`, `I * 0.58`, `bounce = 0.08` | `160ms` `.opacity` | No (tap still 2-tap) |

---

## 6. Chapters 2–4 Master SemVer Roadmap (`v1.1` → `v2.0`, Extending `ADR-022` & `ADR-023`)

### Wave 1 (`v1.1.0` — Bedside Mastery, Screenless Nursery, Family Harmony & `Mali Ritam Pro`, `SQLite v3 -> v4`)
1. **`FEAT-110-INTENTS-NFC` (`100% FreeCore`):**
   - Zero-parameter stateful `ToggleSleepIntent`, `ToggleNursingIntent` (`OppositeBreastResolver` side default), and `QuickWetDiaperIntent` (`authenticationPolicy = .requiresAuthentication`).
   - **Locked-Device Determinism:** Maintain an always-updated Class C (`completeUntilFirstUserAuthentication`) non-PII `ActiveTimerStateHint.json` (`isSleepActive: Bool`, `isFeedActive: Bool`) in `RhythmSharedBridge` alongside symbolic `.toggleSleep` / `.toggleNursing` ops in `PendingIntentOps.jsonl` so locked Action Button, Siri, `iOS 18+` Control Center (`P5`), and Watch triggers toggle deterministically without reading Class A SQLite while locked.
   - **3-Step $8 NTAG215 Nursery Sticker Wizard (`Podešavanja -> Stikeri u sobi`):** Clearly notes iOS's awake/Face-ID-glanced screen requirement for background NFC reading (`Ask Before Running = OFF`, zero app launch needed).
2. **`FEAT-110-FOCUS` (`100% FreeCore`):**
   - `MaliRitamFocusFilter: SetFocusFilterIntent` (`Night Nursery Palette = true`, `Hide Daily Totals = true`) mirrored in App Group defaults + 1-tap moon header override.
3. **`FEAT-110-AWAY` (`100% FreeCore` — Both 1-Tap Today & Recurring Mon–Fri Schedules):**
   - SQLite `v3 -> v4` table `away_windows` (`daycare` / `grandparent` / `out`); hatched arcs on `RhythmClockCanvas`, *"Zabeleženo sa tobom: N"*, and away-hour exclusion from `7d`/`30d`/`90d`/`365d` averages.
4. **`FEAT-110-BABINE` (Hybrid: Viber/WhatsApp PNG Card `FreeCore` · Read-Only `CKShare` Viewer `Pro`):**
   - **FreeCore:** On-device `ImageRenderer` *"Mirna kartica za porodicu"* PNG card for Android grandparents (last feed, last nap, `<= 2` mom-selected care notes; **zero `Dnevna nega` / maternal vaults**).
   - **Pro (`ProFeature.routineCloudKitSync`):** Native `CKShare.ParticipantPermission.readOnly` *"Family Supporter"* viewer role.
5. **`FEAT-110-SHIFT-BEACON` (Hybrid: Local Initials `FreeCore` · Live 2-iPhone Beacon `Pro`):**
   - **FreeCore:** Optional `creatorLabel` initial chip; **Pro (`routineCloudKitSync`):** silent *"Marko je u smeni · Hranjenje pre 24 min — mirno spavaj"* banner (`0` wake-up notifications).
6. **`FEAT-110-TARE` (`ProFeature.pumpingAndWeightPro`):**
   - Up to `4` named pumping vessel tare weights (`1 g ≈ 1 ml` labeled non-clinical net-ml helper).

### Wave 2 (`v1.2.0` — Midnight Science Moat, Mother's Care & Living Hedgehog States, `SQLite v4 -> v5`, `100% FreeCore`)
7. **`FEAT-120-MASCOT-STATES` (`100% FreeCore`, Zero-SDK SwiftUI):**
   - Adds `morningStretch` (`1.4 s` `44 pt` `.accessibilityHidden(true)` cameo beside `"Danas"` once per morning `>= 07:00`) and `tuckedLeaf` (`3+` unlogged days, `Rough Night Quiet Mode`, `Away Windows`) within the `<= 2.0 MB` PNG cap (`0` Rive/Lottie).

### Wave 3 (`v1.3.0` — Lifecycle, Controlled iOS 26 Liquid Glass, Soft Rhythm Ribbon & Watch Gestures, `SQLite v5 -> v6`)
8. **`FEAT-130-LIQUID-GLASS-TIMER` (`100% FreeCore`, Controlled `ADR-026` Amendment):**
   - Floating `#available(iOS 26, *)` `GlassEffectContainer(spacing: 12)` morphing active-timer capsule (coordinated vertically above `UndoToastHost`, never glass-on-glass, solid `elevatedSurface` fallback on iOS 17–25) + radial scrubbing loupe on `RhythmRadialClockView` (cards, lists, and clock background remain 100% matte).
9. **`FEAT-130-GRADUATION` (`100% FreeCore`, `ADR-023` §3 #9 Safe):**
   - Daytime-only (`09:00–19:00`), permanently dismissible category tuck-away card below the fold requiring `babyAge >= 8 weeks` + `14` steady natively logged days (`legacySourceId == nil`) + `0` Comfort/Observation flags.
10. **`FEAT-130-SOFT-RIBBON` (`ProFeature.longRangeRhythm`):**
    - 14-day circular watercolor sleep overlay (`opacity 0.08/day`, modulo-24h circular math, `away_windows` excluded, zero Sleep Score).
11. **`FEAT-130-WATCH-GESTURES` (`ProFeature.appleWatchCompanion`):**
    - watchOS 11+ `.handGestureShortcut(.primaryAction)` Double Tap + `#0A0D0C` full-screen *"Nose-Tap"* (`2.0 s` hold-to-save) mode.

### Wave 4 (`v1.4.0` → Hard-Gated `v2.0.0` — Hybrid Heirloom Vault & Multi-Child Loyalty)
12. **`FEAT-140-ARCHIVE-BABY2` (`100% FreeForever` Core + `ProFeature.yearOneKeepsakePDF` Memory Weaving):**
    - **FreeForever:** *"Ušuškaj u arhivu prvih meseci"* (`BabyProfile.archivedAtUtc`) + **1-tap Baby #2 fresh SQLite profile (`€0` per-child fee)**.
    - **Pro (`ProFeature.yearOneKeepsakePDF`):** Out-of-process `JournalingSuggestionsPicker` (*"Utkaj trenutak od danas"* — zero photo-library permissions). Metadata lives in SQLite `keepsake_moments`; downsampled `<= 250 KB` HEIC thumbnails live in an isolated `0o700` Class A `KeepsakeMedia/` folder (`FileProtectionType.complete`, `isExcludedFromBackup = true`, wiped on `eraseAllData()`). To prevent phone-swap photo loss while keeping core `.mrbak` `< 25 MB` (`ADR-020`), `KeepsakeMedia/` exports/restores via a **`BackupCrypto` AES-GCM encrypted `.mrkpk` Keepsake Media Archive** (PBKDF2-HMAC-SHA256 `600_000` iterations, streaming chunked AEAD, `<= 250 MB` cap, zero unencrypted `.zip` exports).

---

## 7. Atomic Pre-Build-#1 Execution Breakdown (`CRAFT-006` → `CRAFT-009` via 1 Autonomous Subagent Session)

Because Antigravity subagents in this environment run in `Workspace: "inherit"` and `Model: "inherit"`, **write-capable `self` subagents MUST run sequentially (`CRAFT-006` → `CRAFT-007` → `CRAFT-008` → `CRAFT-009`), never concurrently**, with a fresh read-only `research` subagent running `/independent-review` after each slice.

| Slice | Lane Attribution | Authorized Blast-Radius Paths (`<= 350` net Swift LOC each) | Core Deliverables & Tests |
|---|---|---|---|
| **`CRAFT-006`** | `Account: B` *(Core & Storage)* | `ios/LittleRhythmCore/Sources/{RhythmDomain,RhythmStorage,RhythmContent,RhythmSharedBridge,RhythmBackup}/**`, `ios/LittleRhythmCore/Tests/**`, `ios/LittleRhythmApp/State/**` | `FeedTimestampAnchor` + `manualTimeStepMinutes` + dual `resumedFeedMeta`/`resumedSleepMeta` (stripped in `JSONBackupCodec`) in `UserPreferences`; `OppositeBreastResolver`; `ResumableTimerResolver` (`endedAtUtc != nil`, `<= 1200s`); `BackfillScrubberMath` (`0..720m` + `[Start\|End]` sleep bounds); cross-surface `FeedTimestampAnchor` in `HomeDanasSummary`, `ShiftHandoffSnapshot`, `WidgetProjectionStore`, and `EventService`; atomic `resumeRecentEventAsTimer`, `setResumedTimerGapIncluded`, note carry-over (including spool replay), and cancel-resume `originalEvent` restore on `discard*Timer`; `legacySourceId == nil` filter in `FeedbackPromptEligibility` / `ReviewPromptEligibility`; `+15` `@Test` cases in `CraftForgivenessV5Tests.swift`. |
| **`CRAFT-007`** | `Account: A` *(Home & Feed Forgiveness UI)* | `ios/LittleRhythmApp/Views/{HomeView.swift,Home/**,HistoryView.swift,HistoryTimelineRows.swift,FeedCaptureSheet.swift,FeedCaptureDetailsSections.swift,FeedNursingSideButtons.swift,FeedNursingTimerSection.swift,EditActiveSleepSheet.swift,SettingsNightHelpersSection.swift}`, `UtilitySheets.swift` *(strictly `<= 10` call-site lines forwarding `store` to `SettingsNightHelpersSection`)*, `ios/LittleRhythmApp/Design/{NotebookFormatting.swift,L10n*.swift}`, `ios/LittleRhythmApp/Resources/Localizable.xcstrings` | `< 20m` `Nastavi`/`Resume` pill on `HomeRecentEntriesSection` & `HistoryTimelineRows`; inline gap toggle + `"Otkaži nastavak (zadrži zapis)"` button on `HomeActiveFeedStrip`, `HomeActiveSleepStrip`, `FeedNursingTimerSection`, `EditActiveSleepSheet`; `OppositeBreastResolver` 1-tap quick chip + `.breast` prefill + timer `"Sledeća"` badge (preserving `"Zabeleži sada"`, `"Leva strana"`, `"Desna strana"`); Hold-for-Timer `.contextMenu` + VoiceOver `.accessibilityAction` on `HomeQuickCaptureActions`; cross-surface `"od početka"`/`"od kraja"` qualifier + Settings toggles; `100%` `sr-Latn` + `en` keys. |
| **`CRAFT-008`** | `Account: A` *(Magnetic Scrubber & Refugee Doorway)* | `ios/LittleRhythmApp/Views/{Components/MagneticBackfillScrubber.swift,CaptureSheetComponents.swift,DiaperCaptureSheet.swift,SleepCaptureSheet.swift,FeedCaptureSheet.swift,EditActiveSleepSheet.swift,EventEditSheet.swift,EventEditCommonSections.swift,OnboardingView.swift,Onboarding/**,BackupImportSheets.swift}`, `ios/LittleRhythmApp/Design/{NurseryHaptics.swift,HapticMap.swift,L10n*.swift}`, `ios/LittleRhythmApp/Resources/Localizable.xcstrings` | `MagneticBackfillScrubber.swift` (`Now/-5m/-15m/-30m` chips + `64pt` thumb scrubber `0..720m` + `36pt` pill + `>= 45ms` Night-clamped whisper detents + VoiceOver `.accessibilityAdjustableAction` + `Stariji datum…` fallback) wired into `EarlierTimeDisclosureSection` (preserving `"Unesi ranije vreme"`), `EditActiveSleepSheet`, and `EventEditDateSection` (`[Početak \| Kraj]` toggle for `< 12h` sleep); calm Nara/Huckleberry CSV import row (`onboarding.importCSV`) on `OnboardingProfileStep` keeping imported events on `Preskoči`. |
| **`CRAFT-009`** | `Account: C` *(CLI Harness, UITests, Living Docs & Final RC Audit)* | `ios/LittleRhythmCore/Tools/CoreTestRunner/main.swift`, `ios/LittleRhythmUITests/**`, `ios/CHANGELOG.md`, `docs/{HANDOFF,PROJECT_STATE,TASK_BOARD}.md`, `ios/GLAVNI_KOMPAS.md` | Add CLI harness checks for `resumeRecentEventAsTimer`, cancel-resume restore, cross-surface `FeedTimestampAnchor`, `legacySourceId == nil` prompt isolation, and `BackfillScrubberMath` in `CoreTestRunner/main.swift`; add XCUITest coverage for `onboarding.importCSV` & feed/scrubber selector preservation; append `ios/CHANGELOG.md` `[Unreleased]`; run `./scripts/setup-linux-swift.sh && ./scripts/check.sh --base origin/main` + fresh `40/40` `research` subagent RC review; open PR & squash-merge upon Founder sign-off. |

---

## 8. Summary of Resolved Builder-Check Calls (`2026-11-26`)

### Product Owner Calls (`Theirs` — Locked by Luka)
1. **Cancel-Resume Safety:** Tapping `Otkaži nastavak` (`Discard`) on a resumed timer atomically restores the soft-deleted `originalEvent` (`0` data loss) and preserves `originalNote` on save.
2. **Cross-Surface `"From End"` Consistency:** `feedTimestampAnchor == .end` drives relative `"Xm ago"` readouts uniformly across Home `"Danas"`, `"Poslednji zapisi"`, Home/StandBy Widgets, and `Za smenu`, while `Zapisi` retains raw start–end clock times.
3. **Full Sleep Scrubber Coverage:** `MagneticBackfillScrubber` mounts in Capture Sheets, `EditActiveSleepSheet` (running sleep start adjustment across midnight), and `EventEditDateSection` (`[Start | End]` toggle for `< 12h` completed sleeps).

### Explicit Engineering / Spec Calls (`Minor` — Locked for Zero Guesswork, Overridable Anytime)
1. **Dual `resumedFeedMeta` / `resumedSleepMeta` + Backup Stripping:** Independent feed/sleep metadata slots prevent simultaneous active timers from clobbering each other and are stripped to `nil` in `JSONBackupCodec.exportBackup`.
2. **Live-Timer `endedAtUtc` Eligibility & Clamped Manual End Math:** Only live-timer feeds (`details.endedAtUtc != nil`) show `Nastavi`, and manual quick-duration feeds clamp `occurredAtUtc + duration <= now` so `"From end"` never freezes at `"0m ago"`.
3. **Native-Only Prompt & Graduation Thresholds (`legacySourceId == nil`):** Imported Nara/Huckleberry CSV history never triggers Day-1 `HomeFeedbackPromptCard`, `requestReview()`, or `v1.3` Milestone Graduation; `Preskoči` on Onboarding Step 3 preserves imported CSV logs.
4. **Parent Call-Site Fences + `v1.1` Class C `ActiveTimerStateHint` + `v1.4` Encrypted `.mrkpk` Archive:** Parent call sites (`HomeView`, `HistoryView`, `OnboardingView`, `EditActiveSleepSheet`, and `<= 10` parameter-forwarding lines in `UtilitySheets.swift`) are explicitly inside `CRAFT-007`/`008` fences; `v1.1` locked `Toggle*Intent` uses `ActiveTimerStateHint.json` + symbolic spool ops (noting iOS's awake-screen NFC hardware rule); and `v1.4` `KeepsakeMedia/` uses a `BackupCrypto`-encrypted `.mrkpk` companion archive instead of unencrypted `.zip`.
