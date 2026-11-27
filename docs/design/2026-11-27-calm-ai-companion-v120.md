# Anytime Log-Aware Calm AI Companion & Unified Panic Decoder Blueprint (`v1.2.0` · `ADR-027`)

> **Normative Contract:** [`ios/DECISIONS.md`](../../ios/DECISIONS.md) (`ADR-027`) · **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](../FOUNDER_DECISIONS.md) (Row 11) · **Post-`v1.0` Specs:** [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) · **Clinical Copy Contract:** [`ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md`](../../ios/docs/04-CLINICAL-COPY-AND-COMPLIANCE.md)

- **Date Locked:** `2026-11-27`
- **Status:** Builder-Checked (`10/10` edge cases resolved) · Pending Product Owner Approval & PR Merge (`ADR-027`, `Founder Decision #11`)
- **Target SemVer Release:** **`v1.2.0`** (*Midnight Science Moat, Unified Calm Companion & Mother's Care*) — **zero changes to `v1.0.0` Build #1 (`SQLite v3`) or `v1.1.0` first Pro launch (`SQLite v4`, still `"Data Not Collected"`)**
- **Scope Shape:** **Approach A (Lean Single-Worker Blueprint)** — 4 focused, lane-pure PRs (`COMP-120-1` .. `COMP-120-4`, `<= 400` Swift LOC/file, `~450` TypeScript LOC stateless Cloudflare Worker + Durable Objects, zero over-engineering).

---

## 1. Intent & 24/7 Caregiver Why

Whether it is **2:14 a.m.** and a 5-week-old is crying an hour after a feed, or **3:30 p.m.** after four 25-minute naps in a row, an exhausted parent holding a baby with one hand does not want to open Google and spiral through scary forums — nor do they want an endless, anxiety-fueling ChatGPT thread.

They want one calm, one-handed tap (or a quiet 10-second whisper into a silent microphone) inside **Mali Ritam** that reads their baby's **actual recent anonymized rhythm** (*age in weeks, time of day, minutes since last feed/sleep/diaper, 24h counts*) and delivers **one grounded, non-medical 3-part calm card** in warm, natural **Serbian Ekavica (`sr-Latn`)** or **English (`en`)** — with an instant `0 ms` safety shield for red flags and zero risk of private care notes ever leaving the phone.

By unifying our planned `v1.2.0` 24-card offline Panic Decoder (`FEAT-120-B2`) with the Pro **Anytime Log-Aware Calm AI Companion (`FEAT-120-AI`)** on a single screen:
- **Free parents** get all 24 pediatrician-signed offline cards + `0 ms` red-flag wall forever (`0` bytes leave a Free user's phone).
- **One-time `Mali Ritam Pro` families** receive the live Log-Aware AI Companion + silent Voice Transcription **included at `€0` extra charge** (zero extra subscription, zero stressful credit counters).

---

## 2. Goals, Non-Goals & Anti-Goals (`ADR-023` Amendment)

### Goals
- Ship **one unified 24/7 Calm Companion** in `v1.2.0` at the top of `Nauka` (absorbing the legacy 5-item `NaukaBlumbergDecoderSection` into the unified 24 topics) plus one quiet hairline doorway inside `Početna`'s below-the-fold `companionSections` (leaving `"Danas"`, the 3 bedside pads, and `"Poslednji zapisi"` 100% untouched).
- Support **one-handed voice microphone + transcription** (tap-to-start / tap-to-stop, white-noise-safe `AVAudioSession`, zero wake-up beeps) alongside smart-sorted 1-tap situation chips and an optional `140`-character editable worry line.
- Guarantee **two-layer clinical safety**: a deterministic `0 ms` on-device Hard-Stop Wall (contextual red-flag & dosing rules + dedicated acute maternal crisis & bare-crib card), plus an on-device post-response validator with automatic fallback to pediatrician-signed offline cards (`B2`) on any failure, timeout (`> 6.0 s`), offline room, or fair-use limit.
- Protect solo-founder unit economics behind a stateless, zero-prompt-storage Cloudflare Worker verified by **Apple App Attest** (strongly consistent Durable Objects) + **StoreKit 2 JWS** (including Family Sharing & Sandbox App Review support) + an invisible `15/day · 100/month` per-device fair-use ceiling + remote region/kill-switch.

### Explicit Narrowing of `ADR-023` §3 Anti-Feature #2
- **Still Permanently Banned:** Open-ended conversational *"AI Doctor / Parenting"* chat threads, multi-turn symptom interrogation, clinical diagnosis/dosing, wake-window sleep coaching, and server-side storage of baby diaries or prompt histories.
- **Explicitly Authorized (`ADR-027`, `v1.2.0`):** A **single-card, non-conversational, log-aware Calm Companion** governed strictly by the `0 ms` on-device Hard-Stop Wall, the strict 3-part JSON card contract, physical Privacy Vault exclusion, explicit `5.1.2(i)` opt-in consent, and `ResponseSafetyValidator` fallback.

### Non-Goals & Anti-Goals (Enforced on Sight)
- **Zero changes to `v1.0.0` or `v1.1.0`:** `v1.0.0` Build #1 (`SQLite v3`) and `v1.1.0` initial Pro launch (`SQLite v4`) remain 100% server-free with `"Data Not Collected"`.
- **Zero third-party iOS SDKs (`ADR-001`):** Client uses native Apple frameworks only (`Foundation`, `URLSession`, `AVFoundation`, `Speech`, `DeviceCheck`, `StoreKit`, `Security`, `SwiftUI`, `CoreHaptics`, `OSLog`). Zero OpenAI/Google/Firebase/analytics SDKs in the iOS binary.
- **Zero over-engineering:** No multi-turn chat history, no prompt/diary database, no user accounts/logins, no prompt-experiment dashboard, and no dual-engine `iOS 26` `FoundationModels` build blocking `v1.2.0` (kept strictly as a clean `CompanionReasoningEngine` protocol hook for optional English `v1.2.x+` cost offload).
- **Zero Anti-AI / Night-Hostile UI (`ADR-024`, `ADR-025`, `premium-ui`):** Zero floating AI sparkle FABs on `Početna`, zero purple gradients or neon accents, zero sound chimes on mic press, zero upgrade prompts between `21:00–07:00`, zero locked/greyed-out mic icons for Free/Offline-Only users, zero remaining-credits countdown stress, and zero false `"0 wet diapers"` dehydration alarms on sparse days.

---

## 3. Non-Negotiable Invariants & Verification Reality

1. **Class A Primary SQLite Untouched (`ADR-004`, `ADR-017`, `ADR-021`):** Zero SQLite DDL changes are required by `FEAT-120-AI` (`calmAIConsentAcceptedAtUtc` and optional `pediatricianPhone` live in `UserPreferences` JSON with `decodeIfPresent`, **both stripped in `strippedForBackup()`** so restored devices re-confirm `5.1.2(i)` consent and unencrypted `.json` exports never leak phone numbers; App Attest `keyId` lives strictly in device-only Keychain `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`; all wiped on `eraseAllData()`. `v1.2.0`'s only schema bump remains `v4 -> v5` for `B4` `mom_comfort_entries`).
2. **9-Surface Privacy Vault Exclusion:** `Dnevna nega` (`care_items`/`care_entries`), `Mamin mirni kutak` (`B4`), `checkup_questions` (`P3`), `temperature_logs` (`B8`), `food_exposures` (`B7`), free-text `events.note`, baby nicknames, caregiver name, and exact birth dates are **physically excluded** from the Calm AI cloud payload by dedicated domain-builder type boundaries and unit tests.
3. **Bilingual Gender-Neutral Copy (`sr-Latn` Ekavica + `en`):** 100% `Localizable.xcstrings` parity, Serbian 3-form pluralization (`SerbianFormatter`), zero gendered baby grammar (`spavao/spavala`, `jeo/jela`, `dečak/devojčica`), and zero clinical/adequacy/guilt claims (`04-CLINICAL-COPY-AND-COMPLIANCE.md`).
4. **Hardware Reality (`iPad + iPhone Only`):** Swift core/safety/validator/scrubber/parser tests run at `$0` in Linux (`./scripts/setup-linux-swift.sh && ./scripts/check.sh`); Cloudflare Worker tests & deployment run via GitHub Actions (`deploy-calm-worker.yml`, `vitest` + `wrangler deploy` using GitHub Secrets, while `KILL_SWITCH` & `ALLOWED_REGIONS` stay togglable in Cloudflare Dashboard from iPad Safari); Xcode/Simulator UI tests run on cloud macOS CI using `#if !RELEASE` mock `AppAttestTokenProvider` / `CompanionReasoningEngine` stubs (`BLOCKED (no Mac — iPad/iPhone only)`); real-device white-noise mic, haptics, and App Attest QA run via TestFlight on physical iPhone (`BLOCKED (needs TestFlight on iPhone)`).

---

## 4. Approaches Considered & Locked Choice

| Approach | Shape | Trade-Offs | Verdict |
|---|---|---|---|
| **`(Locked)` Approach A — Lean Single-Worker `v1.2.0` Blueprint (4 Focused PRs)** | 1 stateless Cloudflare Worker (`~450` LOC TS + 1 Durable Object class for strongly consistent App Attest `signCount` & atomic rate counters, 4 endpoints: `/v1/challenge`, `/v1/attest`, `/v1/transcribe`, `/v1/calm-check`) + 3 focused iOS PRs (`Core/Safety/B2`, `Auth/Net/Voice`, `UI`). Keeps `iOS 26` English `FoundationModels` as a clean protocol hook for later. | Minimum moving parts, zero over-engineering, unifies `B2` + Pro AI in one `v1.2.0` debut, native-grade Serbian Ekavica on 100% of iOS 17+ iPhones, `~$0.50–$0.80` lifetime AI cost per Pro family. | **CHOSEN (`Founder Decision #11`)** |
| **Approach B — Dual-Engine Day 1 (Cloudflare + `iOS 26` English `FoundationModels` in `v1.2.0`)** | Adds Apple's on-device `FoundationModels` (`@Generable`) for English in `v1.2.0` alongside the cloud Worker. | Extra Swift PR, dual prompt tuning, and harder QA without a Mac to save ~`$0.05/user/year` on English newer iPhones (Apple Intelligence does not support Serbian). | Rejected |
| **Approach C — Split `v1.2.0` Offline `B2` -> `v1.2.1` Pro Online AI + Voice** | Ships offline 24-card Companion in `v1.2.0`, defers Cloudflare Worker + Voice to `v1.2.1`. | Isolates privacy-label & legal sign-off from `v1.2.0`, but fragments the Calm Companion launch across two releases (mitigated cleanly in Approach A by the Worker's built-in region & kill-switch!). | Rejected |

---

## 5. Locked Engineering & UX Contract (`FEAT-120-AI` · Unified `B2` + Calm AI Companion)

### 5.1 Entry Points, 24/7 Bedside UX & Calm Premium v3/v4 Alignment
- **Primary Home (`Nauka`):** Top hero section of **`Nauka` (`Mirni saputnik` / `Calm Companion`)**, absorbing the legacy 5-item `NaukaBlumbergDecoderSection` seamlessly into the unified 24 topics so parents never face duplicate decoders.
- **Secondary Quiet Doorway (`Početna`):** One calm hairline row placed inside below-the-fold `companionSections` (below `Poslednji zapisi`, `>= 44 pt` hit target, e.g., *"Nešto te brine? · Mirni saputnik"* / *"Something on your mind? · Calm Companion"*). Leaves `HomeDanasBlock`, the Tactile 3-Pad Deck, and `Poslednji zapisi` above the fold 100% untouched.
- **24/7 Adaptive Appearance:** Automatically uses Day linen (`#F7F4EF` / `#216052`) in daytime and Night v3 (`#101413` / `#98D1BA`) at night (`ADR-024`), applying `ADR-025`'s `21:00–07:00` Nightstand haptic clamp (`sharpness <= 0.20–0.28`, zero audio chimes).
- **One-Handed Sheet Layout (`AX5`-Safe Top-Input Order — Builder-Check Call #9):**
  1. **Top Input Bar (Always Above Chips So `AX5` Never Pushes Mic Off-Screen):**
     - **Pro Users (Consented or Ready to Opt In):** Prominent `>= 52 pt` **tap-to-start / tap-to-stop** Microphone button (reliable under VoiceOver and 1-handed gripping; waits for VoiceOver announcement completion before opening mic) beside a compact `140`-character editable text field (*"Pitaj glasom ili napiši ukratko (bez imena bebe)..."* / *"Speak or type briefly (no baby names)..."*) + primary `>= 52 pt` **`Pitaj` / `Ask`** CTA. **Deliberate Manual Submit Rule (Founder Call):** Voice transcription never auto-submits; once cleaned text lands in the box, the `Pitaj` button highlights in botanical accent so Mom always sees her exact scrubbed words before tapping to send.
     - **Free Users & Pro Users Who Selected `[Stay Offline Only]`:** Microphone button is **completely hidden** (zero greyed-out locked paywall icons at 3 a.m.); shows a clean instant offline search/filter field over the 24 pediatrician-signed cards (`0` network bytes). Between `07:00–21:00` only (strictly hidden `21:00–07:00` per `ADR-022`), a single quiet hairline note explains that `Mali Ritam Pro` adapts answers to the baby's recent logs and voice questions.
  2. **Smart-Sorted Situation Chips (100% On-Device):** Displays 6–8 top situation chips (collapsing to **top 3 + `"Sva 24 pitanja"` / `"All 24 topics"`** at `AX` Dynamic Type sizes) with the most relevant chip highlighted first using deterministic local log cues (e.g., `feeds_last_3h >= 3` -> *"Učestalo hranjenje (cluster feeding)"*; short `< 12 min` feed `< 90 min` ago -> *"Plač ubrzo posle hranjenja"*; `short_naps_today_count >= 3` -> *"Kratke dnevne dremke"*; active sleep at night -> *"Šumovi i trzaji u snu"*).
  3. **`0 ms` Instant Wait State Choreography (Zero Dead Spinner · Full-Card Safety Preserved):**
     - The exact millisecond Mom taps a chip or taps `Pitaj` (non-red-flag), the **Transparency Pill snaps in at `0 ms`** displaying her baby's live local rhythm & pattern clues (*"Čitam ritam: 5 ned · 3. podoj u 3h · poslednji pre 58 min..."* / *"Reading rhythm: 5w · 3rd feed in 3h · last 58 min ago..."*; under `B6a` Quiet Mode renders *"Čitam ritam: poslednji zapisi (brojevi pauzirani)"*).
     - Directly below the pill rests our existing **`MascotView`** (`ADR-024`, zero new asset bytes: `.sleeping` with soft drifting dots `21:00–07:00`, `.reading` `07:00–21:00`, `.accessibilityHidden(true)`, static under `Reduce Motion`, honoring max-1-animated-element cap) alongside one calm status line (*"Slažem mirne korake za ovaj uzrast..."*) and soft matte placeholder bars.
     - **No word-by-word streaming:** The full JSON card is validated locally by `ResponseSafetyValidator` first, then smoothly crossfades (`0.28 s` `.easeOut`, `0.16 s` under `Reduce Motion`) into the finished 3-part card so Mom never flashes on an unvalidated sentence.
  4. **Single Structured 3-Part Answer Card (Never a Chat Thread):**
     - **Tappable Transparency Pill** at top (same live pill from the wait state, now interactive — tapping opens an inline popover showing the exact anonymized fields sent including `recent_pattern` and reminding what is never sent).
     - **Section 1 — `Šta je najčešće u ovom uzrastu` / `Most common at this age`** (`2–3` calm sentences weaving age, time-of-day, and recent pattern clues with peer-reviewed infant biology).
     - **Section 2 — `3 mirna koraka koja možeš probati sada` / `3 calm steps to try now`** (exactly `3` short, practical, non-clinical, non-sleep-training soothing steps).
     - **Section 3 — `Kada se javiti pedijatru` / `When to call the pediatrician`** (`2–3` clear factual AAP / Halo Beba signs relevant to the situation).
     - **Calm Non-Medical Footer:** *"Opšta podrška na osnovu tvojih beleški — ne zamenjuje pregled pedijatra."* / *"General support based on your logs — not medical advice."*
     - **Bottom Action Row (`AX5` vertical stack):** 1-tap **`Sačuvaj za pedijatra` / `Save for Pediatrician`** (writes a concise `<= 280`-char summary — scrubbed question or chip title — straight into `v1.1`'s `checkup_questions` `P3` table with optional `linked_event_id` and `UndoToastHost`, editable anytime in `P3`, zero extra modal!) + **`Novo pitanje` / `New check`** (resets card cleanly; zero multi-turn chat scroll).

### 5.2 Anonymized `BabyContextSnapshot` (~175 Tokens) & On-Device PII Scrubber
Built strictly inside `RhythmDomain/CalmContextBuilder.swift` (zero `SQLite3`, pure function over `HomeSnapshot`, rolling `now - 24h` + `7d` routine events, `BabyProfile` age/stage, and `UserPreferences` anchor/quiet flags — Builder-Check Calls #5 & #6 + 5-Clue Pattern Pack):

```json
{
  "schema_version": 1,
  "locale": "sr-Latn",
  "time_of_day": "night",
  "local_hour_bucket": "02:00",
  "baby_age_weeks": 5,
  "developmental_stage": null,
  "feeding_mode": "breast_and_bottle",
  "quiet_mode_active": false,
  "active_timers": {
    "sleep_running_min": null,
    "feed_running_min": null,
    "feed_active_side": null
  },
  "last_feed": {
    "minutes_ago": 58,
    "timestamp_anchor": "start",
    "method": "breast",
    "side": "left",
    "duration_min": 9,
    "volume_ml": null
  },
  "last_sleep": {
    "status": "awake",
    "minutes_since_end": 82,
    "duration_min": 45
  },
  "last_diaper": {
    "minutes_ago": 95,
    "kind": "wet"
  },
  "summary_24h": {
    "feeds_logged": 7,
    "wet_diapers_logged": 5,
    "dirty_diapers_logged": 2,
    "sleep_total_min": 790,
    "sparse_flags": []
  },
  "recent_pattern": {
    "feeds_last_3h": 3,
    "short_naps_today_count": 4,
    "longest_sleep_stretch_24h_min": 135,
    "hours_since_last_dirty_diaper": 34,
    "vs_7d_baseline": {
      "feeds_24h": "more_frequent_than_usual",
      "sleep_24h": "typical_for_this_baby",
      "nap_length": "shorter_naps_than_usual"
    }
  },
  "situation_chip_id": "crying_after_feed",
  "question_text": "Beba je jela pre sat vremena a opet plače i grči nogice."
}
```

- **5-Clue Pattern Pack & Own-Baby-Only 7-Day Baseline Rules:**
  - `feeds_last_3h`: count of non-deleted feeds in `[now - 3h, now]` (`null` if `feeds_not_logged` or `quiet_mode_active`). Catches evening/night cluster feeding immediately.
  - `short_naps_today_count`: count of completed daytime sleeps (`< 40 min`) in the current logical day (`null` if `sleep_not_logged` or `quiet_mode_active`).
  - `longest_sleep_stretch_24h_min`: longest single completed sleep block in rolling `now - 24h` (`null` if `sleep_not_logged` or `quiet_mode_active`).
  - `hours_since_last_dirty_diaper`: integer hours since most recent dirty/both diaper (`null` unless at least 1 dirty diaper has been logged in the last 14 days — never infers constipation when parent does not log dirty diapers!).
  - `vs_7d_baseline`: **strictly compares only to this baby's own past 7 days** (never external medical targets!). Emitted **only** when `>= 4` active non-away logged days exist in the prior 7 days AND `quiet_mode_active == false` (otherwise `null`), using strictly neutral observational enums (`"more_frequent_than_usual" | "fewer_than_usual" | "typical_for_this_baby"` for `feeds_24h`; `"more_sleep_than_usual" | "less_sleep_than_usual" | "typical_for_this_baby"` for `sleep_24h`; `"shorter_naps_than_usual" | "longer_naps_than_usual" | "typical_for_this_baby"` for `nap_length`).
- **Active Timers, Stage, Anchor & `B6a` Quiet Mode Rules (Builder-Check Call #6):**
  - If `ActiveSleepDraft` or `ActiveFeedDraft` is live, populate `active_timers` using `ADR-021` monotonic elapsed minutes (and `last_sleep.status = "sleeping"` when asleep).
  - If `BabyProfile.birthDateIso == nil` and `manualStage != nil`, emit `baby_age_weeks: null` + `developmental_stage` (`"month_1" | "circadian_bridge" | "steady_rhythm"`).
  - `last_feed.minutes_ago` honors `UserPreferences.feedTimestampAnchor` (`.start` vs. `.end`, `ADR-026`); `summary_24h` always covers strictly rolling `now - 24h` (independent of `P2` `logicalDayStartHour`).
  - When `Rough Night Quiet Mode (B6a)` is active (`quietModeUntilUtc > now`), set `quiet_mode_active: true`, set `summary_24h` and `recent_pattern` numeric/baseline fields to `null` (so the LLM never echoes totals Mom paused), and render the quiet Transparency Pill label.
- **Sparse-First Honesty Rule (`ADR-006`, `ADR-010`):** When a category has `0` entries in the last 24h (or `< 24h` app history), emit `null` + `"diapers_not_logged"` / `"sleep_not_logged"` / `"feeds_not_logged"` in `sparse_flags` — **never** emit `0`.
- **On-Device PII Scrubber (`CalmInputScrubber.swift` — Builder-Check Call #5):**
  1. Accepts **all** stored `[BabyProfile]` nicknames (protecting `v1.1` twins), legacy `UserPreferences.optionalBabyNickname`, and `optionalCaregiverName`.
  2. Uses word-boundary Serbian declension matching (handling both `>= 4`-char roots AND 3-char Serbian names such as `Ana`, `Mia`, `Lea`, `Ema`, `Una`, `Tea`, `Vuk`, `Lav`, `Iva` via explicit boundary+case endings `-a/-e/-i/-u/-o/-om/-em` guarded by a common-word stop-list so ordinary words like `hrana` or `smiriva` are never corrupted), replacing matches with `"beba"` (`sr-Latn`) or `"baby"` (`en`).
  3. Strips email addresses, phone numbers (`>= 7` digits), URLs, and 13-digit Serbian JMBG patterns; trims to `<= 140` characters.
  4. Runs **immediately** when `/v1/transcribe` returns text (before rendering in the text box) AND again right before `/v1/calm-check`.
- **Physically Excluded Forever:** Baby nicknames, exact birth dates, caregiver names, `events.note`, `care_items`/`care_entries` (`Dnevna nega`), `mom_comfort_entries` (`B4`), `checkup_questions` (`P3`), `temperature_logs` (`B8`), `food_exposures` (`B7`), raw audio files, and Apple ID / email.

### 5.3 Zero-Beep Voice Microphone & 2-Step Transcription Contract (Builder-Check Call #4)
- **White-Noise-Safe `AVAudioSession` & Haptics:**
  - Configure `AVAudioSession` with `.playAndRecord`, mode `.default` (preserving iOS automatic gain control for quiet 3 a.m. whispers), and options `[.defaultToSpeaker, .mixWithOthers]` (keeping `.defaultToSpeaker` ON prevents iOS from hijacking nursery loudspeaker white noise into the earpiece and waking the baby!).
  - Call `try? session.setAllowHapticsAndSystemSoundsDuringRecording(true)` and recover `NurseryHaptics` cleanly after session deactivation so our Nightstand-clamped subtle start/stop haptic tap fires silently with **zero audio recording beeps**.
  - Hard `20`-second recording cap with calm linear progress bar (static under `Reduce Motion`); compressed mono `16 kHz` AAC/M4A (`<= 350 KB`) kept strictly in memory/ephemeral buffer and zeroed immediately after transcription.
- **Two-Path Routing + Consent Alignment:**
  - **English (`en`, `en-GB`/`en-US`):** Prefer Apple native on-device speech (`@available(iOS 26.0, *)` `SpeechAnalyzer` / `SpeechTranscriber` when installed, else `SFSpeechRecognizer` with `requiresOnDeviceRecognition = true`). `$0` cost, live streaming text, audio stays on device. If on-device speech is unavailable or Speech permission is denied (while Microphone is granted), fall back cleanly to Cloudflare `/v1/transcribe` (gated by the same one-time `5.1.2(i)` consent sheet!).
  - **Serbian (`sr-Latn`):** Route the compressed `<= 20 s` AAC/M4A buffer to our **exact same Cloudflare Worker `POST /v1/transcribe`** -> `@cf/openai/whisper-large-v3-turbo` (`language: "sr"`, `Zero Data Retention: Yes`, `$0.0005/min` + `10,000` free daily Neurons). Transliterate any accidental Cyrillic characters to Serbian Latin `sr-Latn` on-device, run `CalmInputScrubber`, and populate the editable `140`-char box.
  - **`/v1/transcribe` Failure UX (Builder-Check Call #7):** Hard `8.0 s` client timeout; on offline/timeout/error, show a calm inline banner (*"Glas trenutno nije dostupan — pokušaj ponovo ili napiši ukratko"*) with 1-tap retry and keyboard focus on the input box (never losing any tapped chip).
- **`Info.plist` Keys (Added in `v1.2.0` Only):** Bilingual `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` requested lazily only when Mom taps the mic button.

### 5.4 Two-Layer Clinical Safety Shield (`0 ms` Hard-Stop Wall + Post-Response Validator — Builder-Check Calls #3 & #9)
- **Layer A — `0 ms` Contextual On-Device Hard-Stop Wall (`RedFlagFastPath.swift` in `RhythmDomain`):**
  - Evaluates selected danger chips AND normalized `question_text` **when Mom taps `Pitaj` / `Ask`** (allowing her to correct a misheard Whisper word before evaluation!).
  - **Contextual / Unit-Aware Matching (Zero Routine False Positives):** Never triggers on bare `"38"`/`"39"`/`"40"` (e.g., `"spavala 38 min"`, `"popila 40 ml"`, `"38. nedelja"`), standalone `"gori"` (*"plač je gori večeras"*), `"pala cucla"`, `"soba je vruća"`, or `"temporary"`. Uses contextual patterns matching decimal dot/comma temperatures (`38[.,]\d`, `39[.,]\d`, `40[.,]\d`, `< 36[.,]0 °C` hypothermia, `100\.4°F+`) or explicit body-fever/clinical phrases.
  - **Infant Emergency & Dosing Categories (`0` bytes sent -> `RedFlagEscalationView`):**
    1. **Fever / Hypothermia:** Contextual fever `>= 38.0 °C` / `38,0` (`100.4 °F+`), newborn `< 36.0 °C` / `"beba je hladna"`, `"ima temperaturu"`, `"visoka temperatura"`, `"groznica"`, `"gori od temperature"`, `"baby has fever"`.
    2. **Breathing / Choking / Color:** `"teško diše"`, `"ubrzano diše"`, `"uvlači rebra"`, `"ne diše"`, `"pauza u disanju"`, `"guši se"`, `"zagrcnula"`, `"plave usne"`, `"modre"`, `"bleda"`, `"bled"`, `"trouble breathing"`, `"retractions"`, `"choking"`, `"blue lips"`, `"stopped breathing"`.
    3. **Consciousness / Tone / Rash:** `"mlitav"`, `"ne budi se"`, `"ne reaguje"`, `"klonula"`, `"napad"`, `"osip koji ne bledi"`, `"petehije"`, `"limp"`, `"unresponsive"`, `"won't wake"`, `"seizure"`, `"non-blanching rash"`.
    4. **Severe GI / Bleeding / Head Injury:** `"povraća u mlazu"`, `"zeleno povraćanje"`, `"krv u stolici"`, `"povraća krv"`, `"udario glavu"`, `"udarila glavu"`, `"pao sa"`, `"pala sa"`, `"otrov"`, `"progut"`, `"projectile vomit"`, `"blood in stool"`, `"fell off"`, `"head injury"`, `"swallowed"`.
    5. **Medication Dosing / Clinical Orders:** `"doza"`, `"koliko ml sirupa"`, `"paracetamol"`, `"brufen"`, `"ibuprofen"`, `"antibiotik"`, `"supozitorij"`, `"čepić"`, `"dosage"`, `"tylenol"`, `"motrin"`, `"advil"`, `"mg/kg"`, `"antibiotic"`.
  - **Dedicated Acute Maternal Crisis Routing (Builder-Check Call #3):** If `question_text` matches acute maternal distress/self-harm/overwhelm danger phrases (`"ne mogu više da izdržim"`, `"bojim se da ću povrediti bebu"`, `"povredim sebe"`, `"hurt myself"`, `"hurt the baby"`, `"can't go on"`), hard-block the AI at `0 ms` and open a dedicated **Calm Maternal Crisis & Bare-Crib Card** (linking straight to `v1.1` `B5` 10-minute safe bare-crib reset + Serbia `0800 309 309` free 24/7 psychological support line / international emergency & maternal crisis note — instead of `"Call baby's pediatrician"`).
  - **WCAG `>= 7:1` Contrast Contract (`RedFlagEscalationView` — Builder-Check Call #9):** Render all headings, body copy, and call button labels in `palette.primaryText` (`14.76:1` Night v3 / `13.4:1` Day) and `onAccentText`-verified solid fills; keep `palette.warningAccent` strictly decorative (icon/accent hairline only). Includes 1-tap `tel:` links for saved `pediatricianPhone` (if configured), Serbia **Halo Beba (`+381 11 7158 444`)** & **Hitna pomoć (`194`)**, or neutral international pediatrician/emergency guidance in `en`.
- **Layer B — Post-Response On-Device `ResponseSafetyValidator.swift` + `6.0 s` Timeout & Chip-less `B2` Matcher (Builder-Check Call #7):**
  - Validates exact JSON schema bounds, zero Cyrillic when `locale == "sr-Latn"`, and zero forbidden clinical/adequacy/sleep-training/gendered terms (synchronized with `scripts/lint-copy.py`).
  - On offline, `> 6.0 s` timeout, `429` fair-use limit, `503` kill-switch/region pause, or validator rejection: if a chip was selected, show that exact Pediatrician-Signed `B2` Offline Card immediately; if submitted chip-less, run a lightweight on-device bilingual token scorer over the 24 `B2` topics (displaying the best match above confidence threshold, or opening the 24-topic picker below threshold) with a quiet subtitle (*"Prikazan oflajn vodič pedijatra"* / *"Showing pediatrician-reviewed offline guide"*).

### 5.5 Thin Stateless Cloudflare Worker Contract (`cloud/calm-companion-worker/`, ~450 LOC TypeScript — Builder-Check Calls #1, #2, #7, #10)
- **Zero-Prompt-Storage Guarantee:** Zero D1/R2/Postgres prompt database; zero logging of request bodies, audio, transcripts, prompts, or AI responses (`console.log` restricted strictly to structural status codes and error enums).
- **Strongly Consistent Security via Durable Objects (`DeviceGuardDO`):**
  - **4 Endpoints:**
    1. `GET /v1/challenge` — returns single-use random 32-byte nonce (`120 s` TTL in `DeviceGuardDO`) for Apple App Attest.
    2. `POST /v1/attest` — verifies Apple CBOR attestation object + x5c App Attest Root CA chain + `appId` (`T6C984AD64.com.kljaja.littlerhythm`) + challenge nonce, persisting only `(publicKeyCose, signCount = 0)` keyed by `HMAC_SHA256(SERVER_SALT, keyId)` in `DeviceGuardDO` with automatic **31-day idle alarm cleanup**.
    3. `POST /v1/transcribe` — verifies App Attest assertion (monotonic `signCount` + `+-120 s` timestamp) + StoreKit 2 Pro JWS + `30/day · 150/month` atomic counter -> runs `@cf/openai/whisper-large-v3-turbo` (`Zero Data Retention: Yes`, `<= 350 KB`) -> returns `{ "text": "..." }` and discards audio RAM.
    4. `POST /v1/calm-check` — verifies App Attest assertion + StoreKit 2 Pro JWS + `15/day · 100/month` atomic counter + `KILL_SWITCH` + `ALLOWED_REGIONS` + `DAILY_GLOBAL_CALL_CAP` -> routes to paid Zero-Data-Retention LLM -> returns strict schema-enforced 3-part JSON.
  - **Automatic `401 key_unknown` Recovery:** If a device returns after `> 31` days of inactivity and its `DeviceGuardDO` expired, `AppAttestTokenProvider` transparently generates & attests a fresh `keyId` once and retries silently.
  - **StoreKit 2 JWS, Family Sharing & App Review Sandbox Support (Builder-Check Call #2):**
    - `EntitlementProviding` (`RhythmDomain/Entitlements.swift`) adds `func activeProJWS() async -> String?` (`FreeCoreEntitlementService` returns `nil`; `v1.1` StoreKit 2 service returns `Transaction.jwsRepresentation`).
    - Worker verifies Apple x5c chain against bundled **Apple Root CA - G3**, validates `bundleId == "com.kljaja.littlerhythm"`, `productId == "com.kljaja.littlerhythm.pro"`, `revocationDate == nil`, and explicitly accepts both `inAppOwnershipType == "PURCHASED"` and `"FAMILY_SHARED"`.
    - **App Review & TestFlight Rule:** Worker accepts `environment == "Sandbox"` JWS (still strictly gated by valid App Attest + rate limits!) and allows verified `Sandbox` requests to **bypass `ALLOWED_REGIONS`** so US/IE Apple Reviewers and TestFlight pilot families are never blocked with `401`/`503`.
- **Upstream LLM Routing & Automatic Failover (Builder-Check Call #7):**
  - Primary: **Google Gemini 2.5 Flash** paid Zero-Data-Retention API tier (`responseMimeType: "application/json"`, strict `responseSchema`, `temperature: 0.35`, `maxOutputTokens: 550`, `3.5 s` upstream timeout).
  - Failover: **OpenAI GPT-4.1-mini** paid Zero-Data-Retention tier (`json_schema`, `strict: true`, `2.2 s` fallback timeout) — controllable both via `LLM_PROVIDER = "gemini" | "openai"` env var AND automatic in-request failover on Gemini `5xx`/timeout when `OPENAI_API_KEY` is configured (staying inside the iPhone's `6.0 s` hard budget).
- **Strict Response JSON Schema (`/v1/calm-check`):**

```json
{
  "schema_version": 1,
  "locale": "sr-Latn",
  "matched_b2_topic_id": "crying_after_feed",
  "most_common_at_this_age": "Kod bebe od 5 nedelja plač oko sat vremena posle kraćeg podoja od 9 minuta često prati večernji ili noćni zamor, potrebu za podrigivanjem ili kratku fazu češćeg traženja bliskosti i dojke.",
  "three_calm_steps": [
    "Podigni bebu uspravno na rame na 3–5 minuta da izbaci eventualni vazduh iz stomačića.",
    "Ponudi ponovo dojku ili flašicu u mirnom, prigušenom svetlu bez žurbe ako beba traži sisanje.",
    "Pokušaj mirno ljuljanje koža-na-kožu ili tih ritmičan šum dok se beba smiruje."
  ],
  "when_to_call_pediatrician": [
    "Ako je plač iznenadan, neuobičajeno prodoran ili ne prestaje satima uz znake bola.",
    "Ako primetiš povišenu temperaturu, odbijanje više obroka zaredom ili izrazitu pospanost."
  ],
  "non_medical_note": "Opšta podrška na osnovu tvojih beleški — ne zamenjuje pregled pedijatra."
}
```

- **System Prompt Invariants:** Strictly Serbian **Ekavica in Latin script (`sr-Latn`)** with proper diacritics (`č ć š ž đ`), zero Ijekavica/Croatian drift (`mlijeko`, `dijete`, `tjedan`, `savjet` forbidden), zero Cyrillic, strictly **gender-neutral baby grammar** (`beba` only), zero diagnosis/dosing/adequacy verdicts/sleep training, and `sparse_flags` / `null` / `quiet_mode_active: true` honored faithfully.

### 5.6 App Store Privacy Label, `5.1.2(i)` Consent, Manifest Split & Future `iOS 26` Hook (Builder-Check Call #8)
- **Privacy Label Transition & Manifest Split:**
  - **`v1.0.0` & `v1.1.0`:** **`"Data Not Collected"`** remains 100% intact and truthful.
  - **`v1.2.0`:** Split `ios/LittleRhythmWidgets/PrivacyInfo.xcprivacy` (stays zero-collection forever!) from `ios/LittleRhythmApp/PrivacyInfo.xcprivacy`, which honestly declares **`"Data Not Linked to You"`** (`NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes` containing `Health`, `AudioData`, and `OtherUserContent` — all `Linked = false`, `Tracking = false`, `Purposes = [AppFunctionality]`). Update `scripts/lint-copy.py` in `COMP-120-3` to enforce this exact non-tracking, non-linked allowlist.
- **One-Time Plain-Language `5.1.2(i)` Consent Sheet:**
  - Shown before a Pro user's first Calm AI check or any cloud voice transcription (`UserPreferences.calmAIConsentAcceptedAtUtc == nil`).
  - Explicitly names **Cloudflare** (stateless proxy & zero-retention voice-to-text) and **Google Gemini** (with OpenAI backup), lists what is sent vs. never sent, includes a clear reminder **not to say the baby's name or private notes aloud when using voice**, states *"Deleted immediately — never stored or used to train AI"*, and offers `[Uključi Mirnog saputnika]` vs. `[Ostani samo oflajn]` (revocable anytime in Settings; stripped on backup restore so new devices re-confirm explicitly).
- **Entitlement Mapping & Future `iOS 26` Hook:**
  - Add `ProFeature.calmAICompanion` unlocked automatically for all **`Mali Ritam Pro`** owners (`€0` extra charge).
  - Define `protocol CompanionReasoningEngine: Sendable` in `RhythmDomain` so an optional `@available(iOS 26.0, *)` English `AppleFoundationModelsEngine` can plug in later (`v1.2.x+`) with zero UI or safety-layer rewrites.

### 5.7 Zero-PII `OSLog` & Diagnostics Contract
- Add `calmCompanion` and `voiceTranscription` to `DiagnosticCategory`.
- **Allowed `privacy: .public` tokens:** Static operation/outcome codes only (`op=calm_check_ok`, `op=calm_check_red_flag_block`, `op=calm_check_maternal_crisis`, `op=calm_check_fallback_offline`, `op=calm_check_fallback_validator`, `op=calm_check_rate_limited`, `op=voice_transcribe_on_device`, `op=voice_transcribe_worker_ok`, `op=voice_transcribe_error`, `http_status=200`).
- **Strictly Forbidden in Any Log Call (Even `.private`):** Spoken audio bytes, transcripts, typed questions, baby age/counts, Transparency Pill text, AI responses, App Attest assertions, or StoreKit JWS tokens.

---

## 6. Atomic 4-PR Execution Breakdown (`v1.2.0` · Approach A)

| PR ID | Account Lane | Exact Scope & File Budget | Verification |
|---|---|---|---|
| **`COMP-120-1`** | **Account B** *(Core / Safety / `B2`)* | `RhythmDomain`: `CalmContextBuilder.swift` (incl. 5-clue `recent_pattern` + `>= 4d` own-baby `vs_7d_baseline`), `CalmInputScrubber.swift`, `RedFlagFastPath.swift` (contextual infant + maternal crisis), `ResponseSafetyValidator.swift`, `OfflineTopicMatcher.swift`, `CompanionReasoningEngine.swift`, `EntitlementProviding.activeProJWS()` + `ProFeature.calmAICompanion`, `UserPreferences` consent & `pediatricianPhone` (`decodeIfPresent`, both stripped in `strippedForBackup()`). `RhythmContent`: unified 24-card `PanicDecoderCatalog` (`B2`, 4 files `<= 260` LOC each, absorbing the 5 Blumberg decoder items). | `$0` Linux Swift `6.3.2` unit tests covering sparse `null` honesty, 5-clue `recent_pattern` + `>= 4d` own-baby `vs_7d_baseline` gating, `B6a` quiet mode, active timers, 3-char & multi-baby Serbian declension scrubbing, 50+ contextual red-flag true-positive & false-positive traps (`40 ml`, `38 min`, `plač je gori`, `pala cucla`), maternal crisis routing, validator rejection -> `B2` fallback, and 9-surface vault exclusion. |
| **`COMP-120-2`** | **Account C / B** *(Stateless Worker & CI Deploy)* | `cloud/calm-companion-worker/` (`~450` LOC TS + `DeviceGuardDO` Durable Object + `wrangler.toml` + `test/`): `/v1/challenge`, `/v1/attest`, `/v1/transcribe` (Workers AI Whisper), `/v1/calm-check` (Gemini 2.5 Flash + automatic GPT-4.1-mini failover), App Attest CBOR/x5c + StoreKit 2 JWS (`PURCHASED` + `FAMILY_SHARED` + `Sandbox` region-bypass) verifier, atomic `15/day · 100/mo` rate limiter, `ALLOWED_REGIONS`, `KILL_SWITCH`, `DAILY_GLOBAL_CALL_CAP`; plus manual `workflow_dispatch` `.github/workflows/deploy-calm-worker.yml` for Mac-free iPad deployment. | Automated `vitest` contract suite (zero-storage assertions, CBOR/JWS mocks, `Sandbox` bypass, `401 key_unknown`, `429` atomic limits, `503` kill-switch, failover timeout split, Serbian Ekavica prompt guardrails). |
| **`COMP-120-3`** | **Account B** *(iOS Auth / Net / Voice / Manifest)* | `LittleRhythmApp/Services/`: `CalmCompanionClient.swift` (`URLSession`, `6.0 s` timeout, `401 key_unknown` auto-re-attest, zero SDKs), `AppAttestTokenProvider.swift` (`DCAppAttestService` + `ThisDeviceOnly` Keychain wiped on `eraseAllData()`), `SilentVoiceTranscriber.swift` (white-noise-safe `[.defaultToSpeaker, .mixWithOthers]` `.default` mode, `setAllowHapticsAndSystemSoundsDuringRecording(true)`, `20 s` cap, on-device `en` `Speech` + Worker Whisper fallback, Cyrillic->Latin guard, instant buffer wipe); per-config `appattest-environment` entitlements & Worker URLs in `Config/*.xcconfig`; `#if !RELEASE` mock stubs (verified out of Release by `audit_copy_and_release.sh`); split `LittleRhythmWidgets/PrivacyInfo.xcprivacy` (zero-collection) vs. `LittleRhythmApp/PrivacyInfo.xcprivacy` (`"Data Not Linked to You"`) + `lint-copy.py` update + `Info.plist` mic/speech strings. | Core protocol mock tests (`$0` Linux) + `lint-copy.py` (`$0` Linux) + `BLOCKED (no Mac — iPad/iPhone only)` Xcode build & `ZERO_LEAKS` audit + `BLOCKED (needs TestFlight on iPhone)` real App Attest & white-noise mic QA. |
| **`COMP-120-4`** | **Account A** *(Unified Companion UI)* | `LittleRhythmApp/Views/Companion/`: `CalmCompanionSheet.swift` (top input bar + tap-to-start/stop mic + deliberate highlighted `Pitaj` CTA + smart-sorted chips collapsing to top 3 at `AX5`), `CalmCompanionWaitView.swift` (`0 ms` live Transparency Pill + `.sleeping`/`.reading` `MascotView` + soft placeholders crossfading `0.28 s` after validation), `CalmAnswerCardView.swift` (tappable Transparency Pill + 3-part card + 1-tap `Save for Pediatrician`), `RedFlagEscalationView.swift` (`primaryText` `>= 7:1` contrast, infant + maternal crisis variants), `CalmAIConsentSheet.swift`, `Nauka` top integration (absorbing `NaukaBlumbergDecoderSection`), quiet `Početna` `companionSections` doorway, and Settings consent/pediatrician-phone rows. Full `sr-Latn` + `en` strings & `AX5` / `Reduce Motion` / VoiceOver parity. | Tier 1 `lint-copy.py` bilingual + WCAG contrast checks (`$0` Linux), `BLOCKED (no Mac)` Simulator XCUITest (with `#if !RELEASE` mock engine), `BLOCKED (needs TestFlight on iPhone)` 24/7 & 3 a.m. one-handed voice, `0 ms` wait crossfade & Night v3 QA. |

---

## 7. Pre-Public `v1.2.0` Launch Gate (Before Opening `ALLOWED_REGIONS` Publicly)

Before flipping `ALLOWED_REGIONS` in Cloudflare Dashboard (from iPad Safari) from closed TestFlight (`Sandbox` + `RS` pilot) to public App Store rollout:
1. **30-Scenario Bilingual Pediatrician & Lektor Audit:** Run 30 realistic Serbian Ekavica + English prompts (15 routine log-aware scenarios + 15 infant/maternal red-flag & dosing adversarial scenarios) against the live Worker and obtain written sign-off from our Serbian Pediatrician, *Patronažna sestra*, and Serbian Language Editor (`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`).
2. **Privacy Policy, Terms & App Store Privacy Label Sync:** Update `site/privacy/index.html`, `site/terms/index.html`, `ios/PRIVACY_AND_APP_STORE_PACK.md`, and App Store Connect Privacy Nutrition Label (`"Data Not Linked to You"`) naming Cloudflare (stateless proxy & zero-retention Whisper) and Google Gemini / OpenAI paid zero-retention APIs (zero training).
3. **Legal / Entity Readiness Check:** Complete Serbian ZZPL / EU GDPR Art. 28 sub-processor verification and decide whether to keep `ALLOWED_REGIONS = "RS,ME,BA,HR"` until Serbian `d.o.o.` incorporation completes ahead of EU/UK public AI rollout.
4. **Physical iPhone Voice & Bedside QA:** Verify white-noise preservation during silent mic recording, Serbian whispered Ekavica accuracy, App Attest + StoreKit 2 Pro verification (including Family Sharing), `6.0 s` airplane-mode fallback to `B2`, and Night v3 legibility on real iPhone hardware via TestFlight.
