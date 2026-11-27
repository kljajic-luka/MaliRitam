# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-27T21:15:00Z`
- **Verified `main` Head:** `#63` (`a2a41f7`) + `#64` (`62d1390`) + `#65` (`223516b`) + `#66` — **`148/148` tests across `27` suites, `419/419` bilingual keys, `50` CLI harness checks, `54/54` WCAG pairs, `63/63` hook & sensor tests, `check-site.py` PASS, `SQLite v3` zero-DDL intact**
- **Active Hardware Mode:** **`iPad + iPhone Only` (MacBook broken — zero local Mac requests; TestFlight via `.github/workflows/testflight-upload.yml` cloud Mac + persistent `-legacy` `.p12`; simulator visual/video preview wired in `codemagic.yaml`)**

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **#67** | `feat/swift-playgrounds-ipad-export` | *(Parked Draft)* | Swift Playgrounds 4.7 export — parked (TestFlight is the real path; excludes widgets/App Group and adds conditional-compile branches) | Draft (Parked) |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#65** | `223516b` | **Account A** *(AppStore Fix)* | **MERGED** — Fixed `AppStore.swift:485` `Int` to `Double` conversion for `recordLastBottleVolumeMl(_:)`. |
| **#64** | `62d1390` | **Account A** *(CI / Compile / XCUITest)* | **MERGED** — Fixed Xcode 26 / Swift 6 compile issues, XCUITest timing & `codemagic.yaml` runner hardening. |
| **#63** | `a2a41f7` | **Accounts B -> A -> A -> C** *(ADR-027 WOW Wave)* | **MERGED** — `WOW-001`..`004` (`SQLite v3` zero-DDL): Circadian Welcome (`23:00..<05:00` Night v3 onboarding) + `"Dan N na ovom svetu"` + `+120 ms` first-log settle, NOAA Solar Twilight Rim (`3.5 pt`/`4.5 pt` outer rim), transparent `"Ritam Sticker"` & matte `"Ritam Razglednica"` PNG export, `50` CLI checks, Belgrade `03:17` `MotionTourUITests`, `148/148` tests, `419/419` keys. |
| **#62** | `f3b88ba` | **Account C** *(Docs Sync)* | **MERGED** — Synced `TASK_BOARD.md` and `HANDOFF.md` for merged PR #61. |
| **#61** | `5482a73` | **Account C** *(Governance / Tooling)* | **MERGED** — Cross-platform `python3 <script> \|\| python <script>` hook commands in `.agents/hooks.json` (unblocking Windows Gemini 4 Neon sessions while keeping Linux/macOS intact) + sensor #5 in `scripts/hooks/test-hooks.py` (`0` Swift changes). |
| **#60** | `d9412dd` | **Account C** *(Governance / Arch / Spec)* | **MERGED** — Locked **`ADR-028`** (`v1.2.0` Unified 24/7 Anytime Log-Aware Calm AI Companion & Zero-Beep Voice Transcription) + **`Founder Decision #12`**, wrote builder-checked (`10/10`) master blueprint [`docs/design/2026-11-27-calm-ai-companion-v120.md`](design/2026-11-27-calm-ai-companion-v120.md) + complete 8-block `FEAT-120-AI` spec card & 9-surface Privacy Vault matrix (`0` Swift changes; harmonized cleanly with `#59` `ADR-027`). |
| **#59** | `ce73d85` | **Account C** *(Governance / Arch / Spec)* | **MERGED** — Archived WOW research (`docs/research/2026-11-27-mali-ritam-wow-effect-research.md`), locked **`ADR-027`** & `Founder Decision #11`, added builder-checked (`7/7`) Build #1 `WOW-001`..`004` + `v1.1`/`v1.2` Growth Rings/Keepsakes spec (`docs/design/2026-11-27-wow-effect-and-versioning-spec.md`), and harmonized roadmaps (`0` Swift changes). |
| **#58** | `14e64d7` | **Accounts B -> A -> C** *(CRAFT-006..009)* | **MERGED** — `ADR-026` Chapter 1 Pre-Build-#1 3 a.m. Forgiveness & Nara Refugee Wave (`SQLite v3` zero-DDL; `< 20m` zero-popup timer resume + cancel-resume restore, cross-surface Start/End feed anchor, Opposite-Breast + Hold-for-Timer, `64 pt` `MagneticBackfillScrubber`, Onboarding Step 3 CSV doorway, `135/135` tests, `401/401` keys, `46/46` CLI checks). |
| **#57** | `2f09ca0` | **Account C** *(Governance / Arch / Spec)* | **MERGED** — Locked **`ADR-026 — Pre-Build-#1 3 a.m. Forgiveness Wave (`CRAFT-006`..`009`), Extended SemVer Lifecycle Blueprint (`v1.1`–`v2.0`), Controlled iOS 26 Liquid Glass & Hybrid Keepsake Vault`** (`ios/DECISIONS.md`), `Founder Decision #10` (`docs/FOUNDER_DECISIONS.md`), builder-checked (`7/7`) master spec [`docs/design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md`](design/2026-11-26-next-gen-craft-and-lifecycle-roadmap.md), and harmonized [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) (`0` Swift changes). |
| **#56** | `d1fe993` | **Account A** *(CRAFT-004)* | **MERGED** — `CRAFT-004`: Canvas-first `Početna` de-boxing (`HomeDanasBlock` `3:1` `.largeTitle` SF Pro Rounded Bold hero readout on raw `#F7F4EF`/`#101413` canvas + `1 / displayScale` `NotebookHairlineDivider`), softened unboxed `HomeRecentEntriesSection` + companion sections on `24–32 pt` rhythm, and Tactile 3-Pad Bedside Instrument Deck (`72 pt` `Hranjenje` above strictly `50/50` `70 pt` `Pelena` \| `Spavanje` via `EqualWidthTwoUpLayout` + `ViewThatFits`/`AX5` reflow, Night `0.5 pt` top specular rim, `80 ms` `0.97` press-in + daytime `.padPressIn` haptic, `home.danas` & `home.action.{feed,diaper,sleep}` preserved; `+255` net Swift LOC; `40/40` independent review). |
| **#55** | `70cbd71` | **Account C/B** *(QA Audit / Harness / Docs)* | **MERGED** — Post-wave audit fix: updated `CoreTestRunner/main.swift` macOS CLI contract for `ADR-025` `UndoToastHost` + `UndoBannerView` `>= 56 × 44 pt` target (preventing `testflight-upload.yml` failure at `audit_copy_and_release.sh`), and reconciled `#54` across living docs. |
| **#54** | `2838ed1` | **Account A** *(CRAFT-005)* | **MERGED** — `CRAFT-005`: Opt-in 14-day UX Health line in `FeedbackSheet`, permanent un-gated `SettingsSupportSection` `"Rate on the App Store"` (`?action=write-review`, hidden until numeric App Store ID is set), calm daytime `CalmReviewPromptModifier` (`@Environment(\.requestReview)`, `2.0 s` settle delay, strict `ReviewPromptEligibility`), and `371/371` bilingual keys (`118/118` tests). |
| **#53** | `23e3a6e` | **Account C** *(Governance / Skills / Docs)* | **MERGED** — Vendored & adapted `obra/superpowers/skills/brainstorming` (`22f0b463e7a5e579904dd6211a520321035526f7`, MIT License) into `.agents/skills/brainstorm/` (`SKILL.md`, `LICENSE`, `references/builder-check-prompt.md`, `references/mali-ritam-overrides.md`) for iPad + Antigravity (`generative_ui` Day/Night iPhone mockups, read-only `research` subagent builder check, `docs/design/YYYY-MM-DD-<topic>.md` + `kickoff-spec` `<HARD-GATE>`), wired link checks into `scripts/check-docs-drift.py`, and reconciled `#49`–`#52` across living docs (`0` Swift changes). |
| **#52** | `972b572` | **Account A** *(CRAFT-003)* | **MERGED** — `CRAFT-003`: `0 ms` post-commit modal dismiss (`SaveMoment.swift`), smart `lastBottleVolumeMl` default + `> 2.5 s` sheet-abandonment dwell hook, floating Liquid-Glass thumb-zone `UndoToastHost` (`.overlay(alignment: .bottom).zIndex(999)` + upward rubber-band + flick dismiss + rapid-fire morphing + Home Undo rotor), `120 Hz` leaf `LiveElapsedText` isolation (`60 s` `HomeView` cadence), and `Reduce Motion` static active badge. |
| **#51** | `bdefc57` | **Account A** *(CRAFT-002)* | **MERGED** — `CRAFT-002`: Sculpted audio-safe `CoreHaptics` (`playsHapticsOnly = true`, `prewarm(enabled:)`, all 6 `ADR-025` `CHHapticEvent` + `CHHapticParameterCurve` envelopes, `21:00–07:00` Nightstand `sharpness <= 0.20–0.28` / `intensity * 0.58–0.62` clamp, and `AppStore.playUndoRewindHaptic()`). |
| **#50** | `9a9c816` | **Account B** *(CRAFT-001)* | **MERGED** — `CRAFT-001`: `MotionResolver` v4 Kowalski curves, coalescing/pauseable `UndoToastState`, smart `lastBottleVolumeMl`, rolling 14-day zero-PII `UXFrictionTracker` + `ReviewPromptEligibility`, nursing-timer haptic dedupe + `+150 ms` `.high` VoiceOver speech, and `+5` `CraftCoreV4Tests` (`116/116` tests). |
| **#49** | `43c9773` | **Account C** *(Governance / Arch / Docs)* | **MERGED** — Locked **`ADR-025 — Tactile, Haptic & Canvas Craft v4`** (`ios/DECISIONS.md`), `Founder Decision #9` (`docs/FOUNDER_DECISIONS.md`), PR-by-PR spec pack [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](design/TACTILE_CRAFT_V4_ROADMAP.md) (`CRAFT-001` .. `CRAFT-005`), synced `.agents` rules/skills, and reconciled `#47`/`#48` across living docs (`0` Swift changes). |
| **#48** | `f8ae54d` | **Account C** *(CI / Preview)* | **MERGED** — Added `codemagic.yaml` for macOS simulator visual QA screenshots and motion video recording while GitHub Actions monthly quota awaits reset. |
| **#47** | `0ed51ee` | **Account A** *(S14)* | **MERGED** — `PREMIUM-UI-014`: Calm Premium v3 last-40% RC audit polish (`#1–#3`, `#5–#16` from `docs/design/PREMIUM_RC_AUDIT.md`), `368/368` bilingual keys, Night v3 Live Activities & `UISegmentedControl`, `.sleeping`/`.resting`/`.reading` mascot wiring, `draw` motion on 7-day charts, nested sheet environment parity, `testReduceMotionCalmFallback()` (`+166` net Swift LOC). |
| **#46** | `c49cd11` | **Account C** *(Governance / QA Audit)* | **MERGED** — `PREMIUM-QA-013` Calm Premium code-level RC audit (`docs/design/PREMIUM_RC_AUDIT.md`, 8-dimension screen rubric, top 3 template-like items, 16-item Session 14 fix list, invariant re-check) + `ios/QA_DEVICE_RUNBOOK.md` §6 3–5 night physical-iPhone test sheet + living docs sync (`0` Swift changes; visual/video checks marked `BLOCKED` until ~1 Dec quota reset). |
| **#45** | `90a95ea` | **Account C** *(Governance / Docs / Site)* | **MERGED** — Static email-free `maliritam.com` Cloudflare Pages site (`site/{index,404}.html`, `site/{privacy,terms,feedback}/index.html`, `site/assets/site.css`, web-optimized Day/Night gouache hedgehog 02 assets, strict `site/_headers`, iPad Safari `site/README.md`), scrubbed `ios/PRIVACY_AND_APP_STORE_PACK.md` §1 word-for-word parity, and automated `scripts/check-site.py` wired into `scripts/check.sh`. |
| **#44** | `a5d1201` | **Account A** *(S12)* | **MERGED** — `PREMIUM-UI-012`: Calm Premium v3 consistency sweep — `Nauka` split & polish (`Views/Nauka/*.swift`), `Settings*` subviews, `FamilyPostcardSheet`, `FeedbackSheet`, `HomeFeedbackPromptCard`, `NurseryButtonStyles` `press` parity, 7 small style-only fixes, Night v3 3 a.m. audit, `356/356` bilingual keys (`+244` net Swift LOC). |

## Locked Files

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| *(none)* | — | Run **1 session at a time** so `HANDOFF.md` and `TASK_BOARD.md` stay conflict-free. |

## Blocked Queue & External Gates

- **`BLOCKED (waiting on Apple Developer approval — submitted < 7 days ago):` Apple Developer Program (`$99/yr`, Individual)** — Paid, waiting on Apple approval; **contact Apple Developer Support if still pending around `4 Dec 2026`**. Once approved, App Name reservation (`Mali Ritam` / `Little Rhythm`) + explicit Bundle IDs & App Group setup unblock from iPad Safari (`ios/QA_DEVICE_RUNBOOK.md` §1), plus 5-minute Cloudflare Pages deploy of `site/` (`site/README.md`).
- **`BLOCKED (billing / $0 spending limit until ~1 December 2026, Europe/Belgrade):` GitHub Actions Runners** — Monthly Actions spending limit is exhausted; PR checks may fail to start with a spending-limit error until ~1 Dec 2026 (not a PR/test failure). Per **Founder Decision #13**, we will use the GitHub macOS-only pipeline after the `~1 Dec` reset (accepted risk; re-plan if quota ever blocks a hotfix).
- **`NEXT BEFORE BUILD #1 (Apple approval + ~5 days):` Light Freeze Pre-Pilot Readiness Queue (`Founder Decision #13`)** — Keep `ADR-004` intact; ship `(2)` backup nudge + welcome warning, `(3)` MetricKit crash signature in diagnostics summary, `(4)` `docs/pilot/` pilot kit + TestFlight metadata pack, and `(5)` privacy-page support-inbox fix -> upload **Build #1** (`testflight-upload.yml`) for `3–5` nights on Luka's iPhone (`ios/QA_DEVICE_RUNBOOK.md` §6).
- **`BLOCKED (no Mac — iPad/iPhone only):` Local Xcode / cable installs unavailable while MacBook is broken** — Never ask the Product Owner to use a Mac.
- **`BLOCKED (Pre-Wave-2 & Pre-App-Store Stage B):` Human sign-offs & legal review** — Pediatrician skim of `Nauka` before **Wave 2** (`10–15` moms in January); full 3 human sign-offs + ZZPL/GDPR lawyer check + EU PLD QA register deferred until after the pilot before public App Store launch.

## Single-Mission Next Queue (Pick ONE Chat at a Time — Light Freeze `Founder Decision #13`)

1. **Session 2 (`Account A`):** Calm backup nudge + clear backup/storage warning in the welcome message (keeping `ADR-004`).
2. **Session 3 (`Account B/A`):** MetricKit crash signature in the diagnostics summary.
3. **Session 4 (`Account C`):** Pilot kit (drafted by agent, run by founder's assistant) + TestFlight metadata pack in `docs/pilot/`.
4. **Session 5 (`Account C`):** Support inbox truth check & privacy-page support-inbox fix.
5. **TestFlight Build #1 (`Apple approval + ~5 days`, `Account C` + Founder iPad Safari):** Upon Apple approval (contact Support ~4 Dec if pending) & `~1 Dec` Actions reset -> iPad Safari setup (`ios/QA_DEVICE_RUNBOOK.md` §1) -> `.github/workflows/testflight-upload.yml` **Build #1** -> Founder iPhone `3–5` nights -> **Wave 1** (`5` close moms) -> pediatrician skim of `Nauka` -> **Wave 2** (`10–15` moms in January; success criteria: `0` data loss, `>= 60%` logging Day 14, `>= 70%` at 3 a.m.).
6. **Explicitly Deferred Until After Pilot:** File splits (`UtilitySheets.swift`), CloudKit spike + ADR, `Mali Ritam Pro`, `ADR-028` AI Companion, 6.9" App Store screenshots, and Stage B legal/EU items.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
