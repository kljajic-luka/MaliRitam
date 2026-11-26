# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-26T19:08:00Z`
- **Verified `main` Head:** `bdefc57` (`#51` `CRAFT-002` sculpted audio-safe `CoreHaptics` + `#50` `CRAFT-001` Core v4 engine + `#49` `ADR-025` merged on `main`; `116/116` tests across `21` suites, `368/368` bilingual keys, `54/54` WCAG pairs, `62/62` hook & sensor tests, `check-site.py` PASS)
- **Active Hardware Mode:** **`iPad + iPhone Only` (MacBook broken — zero local Mac requests; TestFlight via `.github/workflows/testflight-upload.yml` cloud Mac + persistent `-legacy` `.p12`; simulator visual/video preview also wired in `codemagic.yaml`)**

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| *(none)* | — | — | Zero open PRs (`CRAFT-001` `#50` & `CRAFT-002` `#51` + `/brainstorm` skill merged -> **`CRAFT-003` (`Account A`)** next) | Clean |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#52** | *(this PR)* | **Account C** *(Governance / Skills / Docs)* | **MERGED** — Vendored & adapted `obra/superpowers/skills/brainstorming` (`22f0b463e7a5e579904dd6211a520321035526f7`, MIT License) into `.agents/skills/brainstorm/` (`SKILL.md`, `LICENSE`, `references/builder-check-prompt.md`, `references/mali-ritam-overrides.md`) for iPad + Antigravity (`generative_ui` Day/Night iPhone mockups, read-only `research` subagent builder check, `docs/design/YYYY-MM-DD-<topic>.md` + `kickoff-spec` `<HARD-GATE>`), wired link checks into `scripts/check-docs-drift.py`, and reconciled `#49`–`#51` across living docs (`0` Swift changes). |
| **#51** | `bdefc57` | **Account A** *(CRAFT-002)* | **MERGED** — `CRAFT-002`: Sculpted audio-safe `CoreHaptics` (`playsHapticsOnly = true`, `prewarm(enabled:)`, all 6 `ADR-025` `CHHapticEvent` + `CHHapticParameterCurve` envelopes, `21:00–07:00` Nightstand `sharpness <= 0.20–0.28` / `intensity * 0.58–0.62` clamp, and `AppStore.playUndoRewindHaptic()`). |
| **#50** | `9a9c816` | **Account B** *(CRAFT-001)* | **MERGED** — `CRAFT-001`: `MotionResolver` v4 Kowalski curves, coalescing/pauseable `UndoToastState`, smart `lastBottleVolumeMl`, rolling 14-day zero-PII `UXFrictionTracker` + `ReviewPromptEligibility`, nursing-timer haptic dedupe, `+150 ms` `.high` VoiceOver post-save announcement, and `+5` `CraftCoreV4Tests` (`116/116` tests). |
| **#49** | `43c9773` | **Account C** *(Governance / Arch / Docs)* | **MERGED** — Locked **`ADR-025 — Tactile, Haptic & Canvas Craft v4`** (`ios/DECISIONS.md`), `Founder Decision #9` (`docs/FOUNDER_DECISIONS.md`), PR-by-PR spec pack [`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](design/TACTILE_CRAFT_V4_ROADMAP.md) (`CRAFT-001` .. `CRAFT-005`), synced `.agents` rules/skills, and reconciled `#47`/`#48` across living docs (`0` Swift changes). |
| **#48** | `f8ae54d` | **Account C** *(CI / Preview)* | **MERGED** — Added `codemagic.yaml` for macOS simulator visual QA screenshots and motion video recording while GitHub Actions monthly quota awaits reset. |
| **#47** | `0ed51ee` | **Account A** *(S14)* | **MERGED** — `PREMIUM-UI-014`: Calm Premium v3 last-40% RC audit polish (`#1–#3`, `#5–#16` from `docs/design/PREMIUM_RC_AUDIT.md`), `368/368` bilingual keys, Night v3 Live Activities & `UISegmentedControl`, `.sleeping`/`.resting`/`.reading` mascot wiring, `draw` motion on 7-day charts, nested sheet environment parity, `testReduceMotionCalmFallback()` (`+166` net Swift LOC). |
| **#46** | `c49cd11` | **Account C** *(Governance / QA Audit)* | **MERGED** — `PREMIUM-QA-013` Calm Premium code-level RC audit (`docs/design/PREMIUM_RC_AUDIT.md`, 8-dimension screen rubric, top 3 template-like items, 16-item Session 14 fix list, invariant re-check) + `ios/QA_DEVICE_RUNBOOK.md` §6 3–5 night physical-iPhone test sheet + living docs sync (`0` Swift changes; visual/video checks marked `BLOCKED` until ~1 Dec quota reset). |
| **#45** | `90a95ea` | **Account C** *(Governance / Docs / Site)* | **MERGED** — Static email-free `maliritam.com` Cloudflare Pages site (`site/{index,404}.html`, `site/{privacy,terms,feedback}/index.html`, `site/assets/site.css`, web-optimized Day/Night gouache hedgehog 02 assets, strict `site/_headers`, iPad Safari `site/README.md`), scrubbed `ios/PRIVACY_AND_APP_STORE_PACK.md` §1 word-for-word parity, and automated `scripts/check-site.py` wired into `scripts/check.sh`. |
| **#44** | `a5d1201` | **Account A** *(S12)* | **MERGED** — `PREMIUM-UI-012`: Calm Premium v3 consistency sweep — `Nauka` split & polish (`Views/Nauka/*.swift`), `Settings*` subviews, `FamilyPostcardSheet`, `FeedbackSheet`, `HomeFeedbackPromptCard`, `NurseryButtonStyles` `press` parity, 7 small style-only fixes, Night v3 3 a.m. audit, `356/356` bilingual keys (`+244` net Swift LOC). |
| **#43** | `41a89bc` | **Account C** *(Governance / Docs)* | **MERGED** — Recorded paid Apple Developer Program enrollment (`$99/yr`, Individual — `PAID & ACTIVE`), intentional rejection of PostHog / Loops / Canny-UserJot (`FeedbackSheet` `#27` + silent pilot sessions + Day-7/21 check-ins), pre-`v1.0` Calm Premium 6.9" screenshots, Serbia/Balkans-first `v1.0` (holding US/UK/EU/CH for `v1.1`), and calm email-free `maliritam.com` Cloudflare Pages landing page. |
| **#42** | `df4fc64` | **Account A** *(S11)* | **MERGED** — `PREMIUM-UI-011`: Curated gouache hedgehog 02 `Assets.xcassets/Mascot/*.imageset` (`16` Day/Night transparent PNG sets, `0.93 MB` total), zero-SDK SwiftUI `MascotView`, `EmptyStateView` wiring (zero Home mascot), 3-step Ellie-style onboarding, `351/351` bilingual keys, and updated XCUITests. |
| **#41** | `91a29aa` | **Account C** *(Assets drop)* | **MERGED** — Added all 16 founder-curated gouache hedgehog 02 Day/Night source masters + contact sheet under `design/mascot/incoming/`. |
| **#40** | `bc9b077` | **Account A** *(S10)* | **MERGED** — `PREMIUM-UI-010`: Calm Premium v3 `Zapisi` sticky day-grouped ledger, category-tinted circular icon chips, sliding filter bar, visible ellipsis menu + swipe shortcut, and reusable `EmptyStateView` (`340/340` bilingual keys). |
| **#39** | `340fc0d` | **Account B** *(S9, orig. Lane A)* | **MERGED** — `PREMIUM-UI-009`: Calm Premium v3 `Ritam` hero 24h clock (`340 pt` / `300 pt` AX5) with `draw` arc trim motion, accessible circular center summary opening `RhythmDaySegmentsSheet`, custom `>= 44 pt` sliding day strip, category-tinted breakdown chips, sparse empty state slot, `329/329` bilingual keys, and `MotionTourUITests` Ritam steps. |
| **#38** | `3ec0d4a` | **Account B** *(S8, orig. Lane A)* | **MERGED** — `PREMIUM-UI-008`: Calm Premium v3 durable save moment (`SaveMomentButton` `press` + post-commit `plus` -> `checkmark` + `celebrate`), extracted `UndoBannerView` (`appear` slide-up, zero tab-bar changes), Feed/Diaper/Sleep/EditActiveSleep capture sheets & live `.heroNumber` timers (`matchedGeometryEffect` nursing side pill, `.haptic(.selection)` / `.haptic(.destructiveConfirm)`), and `MotionTourUITests` nursing save step (`+385` net Swift LOC). |
| **#37** | `610463a` | **Account C** *(S7, orig. Lane A)* | **MERGED** — `PREMIUM-UI-007`: Calm Premium v3 `Početna` redesign (`HomeDanasBlock` + reserved empty-state sleeping-hedgehog slot, 3 full-width category-tinted quick-capture tiles, 3-entry chronological `"Poslednji zapisi"` ledger, `appear`/`number`/`timerActive` motion, `320/320` bilingual keys, `MotionTourUITests` Home step). |
| **#36** | `c331b64` | **Account C** *(S6, orig. Lane B)* | **MERGED** — `PREMIUM-CORE-006`: Pure clock/calendar-injected `HomeDanasSummary` in `RhythmDomain` (sparse `nil` honesty, midnight/DST clipping, `Dnevna nega` excluded) + thin `AppStore+HomeSummary.swift` adapter + `7` `@Test` cases (`111/111` green). |
| **#35** | `7aaa133` | **Account C** *(S5, orig. Lane A)* | **MERGED** — `PREMIUM-UI-005`: Calm Premium v3 foundation (`NurseryTheme` Night v3 `#101413` + category tints + `20/12` radii + lockstep `LatestLedgerWidget` Night v3 RGB parity, Core `MotionResolver` + tests, `Motion.swift`, settings-gated `HapticMap.swift`, `Typography.swift`, `PressableButtonStyle`, native iOS 26 Liquid Glass `TabView` `.fill` + `.symbolEffect(.bounce)`, and `MotionTourUITests`). |

## Locked Files

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| *(none)* | — | Run **1 session at a time** so `HANDOFF.md` and `TASK_BOARD.md` stay conflict-free. |

## Blocked Queue & External Gates

- **`UNBLOCKED (2026-11-26):` Apple Developer Program (`$99/yr`, Individual) is `PAID & ACTIVE`** — App Name reservation (`Mali Ritam` / `Little Rhythm`) + explicit Bundle IDs & App Group setup are now unblocked from iPad Safari (`ios/QA_DEVICE_RUNBOOK.md` §1), plus 5-minute Cloudflare Pages deploy of `site/` (`site/README.md`).
- **`BLOCKED (billing / $0 spending limit until ~1 December 2026, Europe/Belgrade):` GitHub Actions Runners** — Monthly Actions spending limit is exhausted; PR checks may fail to start with a spending-limit error until ~1 Dec 2026 (not a PR/test failure). Rely on local Linux `./scripts/check.sh` (and `codemagic.yaml` when visual simulator captures are needed).
- **`GATED ON CRAFT-003 .. CRAFT-005 + ~1 Dec Quota Reset:` First TestFlight Build #1 Upload** — Per Founder Decision #9 (`2026-11-26`, `ADR-025`), **Build #1 includes all Tactile, Haptic & Canvas Craft v4 waves (`CRAFT-001` – `CRAFT-005`)**. Once `CRAFT-005` merges and quota resets, run Tier 4 / Codemagic visual-video pass + upload Build #1 (`testflight-upload.yml`) for 3–5 nights on Luka's iPhone (`ios/QA_DEVICE_RUNBOOK.md` §6).
- **`BLOCKED (no Mac — iPad/iPhone only):` Local Xcode / cable installs unavailable while MacBook is broken** — Never ask the Product Owner to use a Mac.
- **`BLOCKED (Pre-App-Store Stage B):` Human sign-offs & legal review** — 3 human sign-offs (pediatrician, *patronažna sestra*, Serbian proofreader using [`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`](../ios/CLINICAL_AND_COPY_REVIEW_PACK.md)) + ZZPL/GDPR lawyer check + EU PLD QA register before public App Store launch.

## Single-Mission Next Queue (Pick ONE Chat at a Time — `ADR-025` `CRAFT-003`..`005` -> Build #1 -> Build #2)

1. **Completed Foundation (`S1–S14` `#31–#47` + `codemagic.yaml` `#48` + `ADR-025` `#49` + `CRAFT-001` `#50` + `CRAFT-002` `#51` + `/brainstorm` `#52` MERGED):** Calm Premium v3 base, `maliritam.com` static site (`#45`), 16 gouache hedgehog 02 asset sets (`#41–#42`), S13 RC audit (`#46`), S14 polish (`#47`, `368/368` keys), Core v4 engine (`#50`, `116/116` tests), and sculpted audio-safe `CoreHaptics` (`#51`) are all merged on `main`.
2. **Active Pre-Build-#1 Tactile & Canvas Craft v4 Sequence ([`docs/design/TACTILE_CRAFT_V4_ROADMAP.md`](design/TACTILE_CRAFT_V4_ROADMAP.md) — every Account A PR gets a fresh Account C review before merge):**
   - ✅ **`CRAFT-001` (`Account B` — MERGED `#50`):** `LittleRhythmCore` + `State/` — Kowalski `MotionResolver` v4, coalescing/pauseable `UndoToastState`, smart last-used bottle `mL` default, 14-day zero-PII `UXFrictionTracker` + `ReviewPromptEligibility`, `AppStore` nursing-timer haptic deduplication + `+150 ms` `.high` VoiceOver announcement (`116/116` `@Test` cases).
   - ✅ **`CRAFT-002` (`Account A` — MERGED `#51`):** Sculpted audio-safe `CoreHaptics` (`playsHapticsOnly = true`, foreground `prewarm()`, all 6 `CHHapticEvent` + `CHHapticParameterCurve` envelopes, and `21:00–07:00` Nightstand `sharpness <= 0.20–0.28` / `intensity * 0.58–0.62` clamp).
   - **`CRAFT-003` (`Account A` — NEXT UP):** `0 ms` modal commit-and-dismiss (`SaveMoment.swift`), floating Liquid-Glass thumb-zone `UndoToastHost` (`.overlay(alignment: .bottom).zIndex(999)`, upward rubber-band + `24 pt`/`110 pt/s` downward flick dismiss, in-place rapid-fire morphing), `120 Hz` leaf `LiveElapsedText` isolation out of `HomeView`, and `Reduce Motion` static active badge.
   - **`CRAFT-004` (`Account A`):** Canvas-first `Početna` de-boxing (`3:1` `.largeTitle` SF Pro Rounded Bold hero time on raw canvas, `0.5 pt` hairlines) + Tactile 3-Pad Bedside Instrument Deck (prominent `Hranjenje` + 2-up `Pelena` | `Spavanje` `68–72 pt` pads, `AX5` reflow, `0.5 pt` Night top specular lip).
   - **`CRAFT-005` (`Account A`):** Opt-in 14-day UX Health line in `FeedbackSheet`, permanent un-gated Settings `"Rate on the App Store"` (`?action=write-review`) row, calm daytime `@Environment(\.requestReview)` (`2.0 s` settle delay), bilingual `Localizable.xcstrings` + XCUITests -> **Cut TestFlight Build #1**.
3. **Post-Build-#1 Pilot & Pre-`v1.0` Launch Staging (`Account A/B/C`, Founder Decision #8):**
   - Test Build #1 for 3–5 nights on Luka's iPhone (`ios/QA_DEVICE_RUNBOOK.md` §6) -> invite 10–30 Serbia pilot families to Build #2 (`FeedbackSheet` + silent 10-min sessions + Day-7/21 check-ins) -> swap polished 6.9" screenshots into `site/index.html` -> launch free `v1.0` in Serbia/Balkans first (holding US/UK/EU/CH for `v1.1`).
4. **Explicitly Parked:** `refactor/split-utility-sheets` (Phase 3F, `UtilitySheets.swift` `1,521` lines) and all `v1.1`–`v2.0` feature builds.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
