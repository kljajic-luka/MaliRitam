# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-25T21:25:00Z`
- **Verified `main` Head:** `610463a` (`feat/premium-pocetna` #37 squash-merged; `111/111` tests on `main`, `320/320` bilingual keys, `54/54` WCAG pairs, `62/62` hook & sensor tests)
- **Active Hardware Mode:** **`iPad + iPhone Only` (MacBook broken — zero local Mac requests; TestFlight via `.github/workflows/testflight-upload.yml` cloud Mac + persistent `-legacy` `.p12`)**

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| **S8** | `feat/premium-save-moment-capture` | **Account B** *(Session 8, originally Lane A)* | `PREMIUM-UI-008` — Calm Premium v3 durable save moment (`SaveMomentButton` `press` + post-commit `plus` -> `checkmark` + `celebrate`), extracted `UndoBannerView` (`appear` slide-up, zero tab-bar changes), Feed/Diaper/Sleep/EditActiveSleep capture sheets & live `.heroNumber` timers (`matchedGeometryEffect` nursing side pill, `.haptic(.selection)` / `.haptic(.destructiveConfirm)`), and `MotionTourUITests` nursing save step (`+385` net Swift LOC `<= 450`) | Open against `main` (do NOT merge; GitHub Actions `BLOCKED` by billing/spending limit until ~1 Dec 2026) |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#37** | `610463a` | **Account C** *(S7, orig. Lane A)* | **MERGED** — `PREMIUM-UI-007`: Calm Premium v3 `Početna` redesign (`HomeDanasBlock` + reserved empty-state sleeping-hedgehog slot, 3 full-width category-tinted quick-capture tiles, 3-entry chronological `"Poslednji zapisi"` ledger, `appear`/`number`/`timerActive` motion, `320/320` bilingual keys, `MotionTourUITests` Home step). |
| **#36** | `c331b64` | **Account C** *(S6, orig. Lane B)* | **MERGED** — `PREMIUM-CORE-006`: Pure clock/calendar-injected `HomeDanasSummary` in `RhythmDomain` (sparse `nil` honesty, midnight/DST clipping, `Dnevna nega` excluded) + thin `AppStore+HomeSummary.swift` adapter + `7` `@Test` cases (`111/111` green). |
| **#35** | `7aaa133` | **Account C** *(S5, orig. Lane A)* | **MERGED** — `PREMIUM-UI-005`: Calm Premium v3 foundation (`NurseryTheme` Night v3 `#101413` + category tints + `20/12` radii + lockstep `LatestLedgerWidget` Night v3 RGB parity, Core `MotionResolver` + tests, `Motion.swift`, settings-gated `HapticMap.swift`, `Typography.swift`, `PressableButtonStyle`, native iOS 26 Liquid Glass `TabView` `.fill` + `.symbolEffect(.bounce)`, and `MotionTourUITests`). |
| **#34** | `d122523` | **Account C** *(S4, orig. Lane A)* | **MERGED** — `PREMIUM-REFACTOR-004`: Split `RitamView.swift` (`815` lines) & `RhythmRadialClockView.swift` (`405` lines) into 9 cohesive `<= 265`-line files under `Views/` + `Views/Ritam/` (zero visual/copy/motion/behavior change). |
| **#33** | `4d4da65` | **Account C** *(S3, orig. Lane A)* | **MERGED** — `PREMIUM-REFACTOR-003`: Split `HomeView.swift` (`1,460` lines) into 10 cohesive `<= 233`-line files under `Views/Home/` (zero visual/copy/motion/behavior change). |
| **#32** | `492c8bf` | **Account C** (CI / Docs) | **MERGED** — `PREMIUM-CI-002`: `$0` CI budget (macOS Tiers 3/4 `workflow_dispatch`-only), Tier 1 docs-only short-circuit, and Tier 4 Simulator motion video recording (`retention-days: 7`; no `release/build-1` freeze). |
| **#31** | `8d28fda` | **Account C** (Governance / Docs / Sensors) | **MERGED** — `PREMIUM-GOV-001`: Phase 0 Calm Premium (`ADR-024`), Founder Decisions #1–11 (Build #1 includes Calm Premium, no freeze branch; native iOS 26 Liquid Glass tab bar), `premium-ui` skill, `design/mascot/README.md`, optional tint contrast sensor (`62/62` hook & sensor tests; `/independent-review` `APPROVE WITH MINOR NOTES`). |
| **#30** | `c5ecf14` | **Account A** (UI / Config / Docs) | **MERGED** — Canonical domain switch to `maliritam.com` (`Release.xcconfig`, `PublicSiteLinks.swift`, `AppStore+Feedback.swift`, `PRIVACY_AND_APP_STORE_PACK.md`, `FOUNDER_DECISIONS.md`, `GLAVNI_KOMPAS.md`) + bilingual Settings `Privacy Policy` & `Terms of Use` links (`SettingsLegalLinksSection.swift`, `309/309` keys, `+2` `@Test` cases in `PublicSiteLinksTests`, `100/100` passing; `/independent-review` `APPROVE WITH MINOR NOTES`). |
| **#29** | `c023280` | **Account A** (UI / Core Content) | **MERGED** — `CANARY-UI-001` (`polish/settings-haptics-and-3am-helpers`): Scrubbed `(CoreHaptics)` developer jargon from `Settings` (`"Taktilni odziv"` / `"Tactile feedback"`, `306/306` keys) and added collapsed-by-default `"Pomoćnici u 3 ujutru (vidžet i Siri)"` / `"3 a.m. helpers (Widget & Siri)"` `DisclosureGroup` (`NightHelperTipsCatalog`, `SettingsNightHelpersSection`, `+2` `@Test` cases in `NightHelperTipsTests`, `98/98` passing; `/independent-review` `APPROVE WITH MINOR NOTES`). |
| **#28** | `aff3a2a` | **Account C** (Governance / Sensors / Hooks) | **MERGED** — Wave A Hard Local Deterministic Sensors (`chore/governance-sensors-v2`): Linux SwiftLint `0.65.1` (`$0`) + `LD_LIBRARY_PATH`, Apple 5.1.3(ii) CloudKit/KVS v1.0 ban & anti-hollow-test sensor in `lint-copy.py`, `AGENTS.md <= 100` & strict YAML trigger/skill checks in `check-docs-drift.py`, `>450` net Swift LOC budget warning in `check.sh`, fail-closed `guard-paths.py` (symlink/`..` canonicalization + `gh pr merge --admin`), committed-diff `stop-handoff.py`, `trigger: glob` iOS guardrails, `.agents/skills/kickoff-spec/SKILL.md`, and `57/57` hook & sensor tests. |
| **#27** | `47112a5` | **Account A** (UI / Core / A11y) | **MERGED** — Pre-Build-#1 Seamless Zero-SDK 15-Second Feedback Loop (`feat/seamless-zero-sdk-feedback`): pure `FeedbackPromptEligibility` (`>= 3` active days, `09:00..<20:00` daytime-only, permanent SQLite dismiss), zero-PII `AnonymousFeatureSummary` (`ActiveDaysBucket` + 9 booleans only), bilingual `FeedbackMessageBuilder` (`+6` `@Test` cases, `96/96` passing), dedicated `FeedbackSheet.swift` + `HomeFeedbackPromptCard.swift` + top row in `SettingsSheet`, and `305/305` `Localizable.xcstrings` bilingual parity. |
| **#25** | *(squash)* | **Account C** (Governance / Skills) | **MERGED** — Vendored MIT-licensed `twostraws/SwiftUI-Agent-Skill` (`swiftui-pro` @ `f2920b6`) + `references/mali-ritam-overrides.md` under `.agents/skills/swiftui-pro/` locking `iOS 17.0+` / `Swift 6.0` / `Xcode 26.6`, Quiet Bedside Notebook tokens, calm 3 a.m. motion, `L10n`, and privacy invariants (zero `ios/` changes). |
| **#24** | `52ee6d3` | **Account C** (Readiness / Privacy / Docs) | **MERGED** — Phase 4 Pre-TestFlight Readiness Audit: redacted remaining 5 dynamic numeric `os.Logger` counts (`AppStore.swift`, `DiagnosticsManager.swift`) to `privacy: .private`, verified `63/63` Swift 6 parse + `48/48` XCUITest selectors, and synced living docs. |
| **#23** | `3d01e0b` | **Account C** (CI / Docs / Release) | **MERGED** — Milestone 2 Mac-free iPad -> TestFlight pipeline: manual `.github/workflows/testflight-upload.yml` (`macos-26`, Xcode `26.6`, dual Xcode 26 + legacy profile dirs, `plistlib` profile validation, `sips -g hasAlpha`, `ZERO_LEAKS`, strict `codesign` + hex/quoted `ITMS-90035`/`FB25351765` NFC `csreq` guard, Admin ASC API Key upload + `xcrun altool` fallback), opaque `1024×1024` RGB Day/Dark App Icons in `Assets.xcassets`, `ios/project.yml` signing vars, and rewritten iPad Safari + offline `a-Shell` Section 1 in `ios/QA_DEVICE_RUNBOOK.md`. |
| **#22** | `b3a9320` | **Account A** (Copy / UI / Lint) | **MERGED** — App Review Guideline `1.4.1` lexical scrub (`ADR-022`): `"Nega i terapija"` / `"Care & therapy"` -> `"Dnevna nega"` / `"Daily care notes"`, `"Lek"` / `"Medication"` -> `"Lična beleška"` / `"Custom note"` (keeping SQLite `'medication'` raw enum intact), calm double-tap debounce copy, synced clinical pack/glossary/threat model/runbook/`CoreTestRunner`, hardened `lint-copy.py` & `audit_copy_and_release.sh`, `+1` `@Test` (`90/90` green). |
| **#21** | `e129c14` | **Account B** (Storage / Timers / Intents) | **MERGED** — 3 a.m. Lock-Screen & Watch Smart Stack durability (`ADR-022`): Class C `PendingIntentOps.jsonl` atomic `fsync`+`flock` spool in private `0o700` App Support (keeping primary SQLite Class A), pure `FeedLiveActivityTimerState`, iOS 26 `supportedModes = .background`, monotonic unlock replay, `eraseAllData()` purge, and `+8` `@Test` cases (`89/89` green). |
| **#20** | `0163a89` | **Account C** (Product / Arch / Docs) | **MERGED** — `ADR-023` + `ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`: Ranked all 20 Global Maternal UX proposals, banned 9 anti-features, locked 4-wave `v1.1`–`v2.0` spec cards (`FEAT-*`), `SQLite v3 -> v6` DDL, 8-surface Privacy/`CKShare` `5.1.3(ii)` matrix & Zero-PII `OSLog` contract while keeping `v1.0.0` frozen. |
| **#19** | `3f6ffd6` | **Account C** (Gov / Legal / Commercial) | **MERGED** — `ADR-022`: Synthesized & locked all 3 Deep Research reports across `FOUNDER_DECISIONS.md`, `PRIVACY_AND_APP_STORE_PACK.md`, `07-MONETIZATION-AND-GROWTH-PLAN.md`, and Milestone 2 persistent-`.p12` CI spec. |
| **#16** | `400c3d9` | **Account C** (Gov / CI / Docs) | **MERGED** — Stopped `ios-ci.yml` PR double-burn, added `.agents/environment.json`, locked in `iPad + iPhone Only` + `Zero Manual Chores` + `1 Goal = Hard Stop`. |
| **#17** | `b9f8420` | **Account A** (UI / A11y) | **MERGED** — Phase 3E: split `HistoryView.swift` (`1,484` lines) into 10 cohesive `<= 246`-line SwiftUI files. |
| **#18** | `2c7c30d` | **Account B** (Storage / Timers / Core) | **MERGED** — `ADR-021`: Sleep-safe monotonic active Sleep & Breastfeeding timers, SQLite `v2 -> v3` migration with `pre-v2.bak` snapshot, and `$0.00` `scripts/setup-linux-swift.sh`. |

## Locked Files

| Locked File Path | Locked By | Reason / Unlock Condition |
|---|---|---|
| *(none)* | — | **Session 8 lock released at closeout.** Run **1 session at a time** so `HANDOFF.md` and `TASK_BOARD.md` stay conflict-free. |

## Blocked Queue & External Gates

- **`BLOCKED (billing / $0 spending limit until ~1 December 2026, Europe/Belgrade):` GitHub Actions Runners** — Monthly Actions spending limit is exhausted; PR checks may fail to start with a spending-limit error until ~1 Dec 2026 (not a PR/test failure). Do not retry or dispatch workflows; rely on local Linux `./scripts/check.sh`.
- **`BLOCKED (Calm Premium S5–S13 + Apple Developer Enrollment + Actions Quota Reset):` First TestFlight Build #1 Upload** — Per Founder Decision #1 (`2026-11-25`, `ADR-024`), **Build #1 (first TestFlight) includes the Calm Premium redesign** (no separate as-is build and no `release/build-1` freeze; Build #1 is cut from `main` when approved). CI runs on a `$0` budget until monthly Actions quota resets (macOS tiers manual-only; Tier 4 produces simulator screenshots + motion video).
- **`BLOCKED (no Mac — iPad/iPhone only):` Local Xcode / cable installs unavailable while MacBook is broken** — Never ask the Product Owner to use a Mac. All macOS `xcodebuild`, `swiftlint`, `RhythmBackup`, `sips`, `codesign`, Tier 4 screenshots, and simulator motion video run inside manual cloud `macos-26` CI.
- **`BLOCKED (Pre-App-Store Stage B):` Human sign-offs & legal review** — 3 human sign-offs (pediatrician, *patronažna sestra*, Serbian proofreader using the scrubbed [`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`](../ios/CLINICAL_AND_COPY_REVIEW_PACK.md)) + ZZPL/GDPR lawyer check + EU PLD QA register before public App Store launch.

## Single-Mission Next Queue (Pick ONE Chat at a Time — Calm Premium S1–S14 -> Build #1)

1. **Calm Premium Redesign Sequence (S1–S14 -> Build #1 TestFlight; every Account A PR gets a fresh Account C review chat before merge):**
   - **S1 (`Account C`, PR #31 MERGED — `8d28fda`):** Governance (`ADR-024`, Founder Decisions #1–11, `premium-ui` skill, `design/mascot/README.md`, optional tint contrast sensor).
   - **S2 (`Account C`, PR #32 MERGED — `492c8bf`):** CI `$0` budget (macOS tiers `workflow_dispatch`-only), Tier 1 docs-only short-circuit, and Tier 4 simulator motion video recording.
   - **S3 (`Account C`, originally Lane A, PR #33 MERGED — `4d4da65`):** Split `HomeView.swift` (`1,460` lines) into 10 cohesive `<= 233`-line files (zero visual change).
   - **S4 (`Account C`, originally Lane A, PR #34 MERGED — `d122523`):** Split `Ritam` files (`RitamView.swift` `815` lines, `RhythmRadialClockView.swift` `405` lines) into 9 cohesive `<= 265`-line files (zero visual change).
   - **S5 (`Account C`, PR #35 MERGED — `7aaa133`):** Tokens (`NurseryTheme` Night v3 `#101413` + category tints + lockstep `LatestLedgerWidget` Night v3 parity + `20/12` radii), Core `MotionResolver` + SwiftUI `Motion.swift`, single settings-gated `HapticMap.swift`, rounded `Typography.swift`, `PressableButtonStyle`, native iOS 26 Liquid Glass tab bar `.fill` + single bounce, and `MotionTourUITests`.
   - **S6 (`Account C`, originally Lane B, PR #36 MERGED — `c331b64`):** Home observational `"Danas"` summary model (`HomeDanasSummary` in `RhythmDomain` + `AppStore+HomeSummary.swift`, `111/111` tests).
   - **S7 (`Account C`, originally Lane A, PR #37 MERGED — `610463a`):** `Početna` (observational `"Danas"` block, 3 full-width category-tinted quick-capture tiles, 3-entry `"Poslednji zapisi"` ledger, empty-state sleeping-hedgehog placeholder slot).
   - **S8 (`Account B`, originally Lane A, this PR — `feat/premium-save-moment-capture`):** Durable save moment (`SaveMomentButton` `celebrate`) + extracted `UndoBannerView` + Feed/Diaper/Sleep/EditActiveSleep capture sheets & timers (`+385` net Swift LOC).
   - **S9 (`Account A`, NEXT):** `Ritam` (`draw` motion, category tints, rounded numerics, sparse empty state).
   - **S10 (`Account A`):** `Zapisi` (tinted row icons, rounded times) + empty states.
   - **S11 (`Account A`):** Gouache hedgehog 02 mascot assets (`design/mascot/incoming/` -> `Assets.xcassets/Mascot/*.imageset`) + SwiftUI mascot animations + onboarding + optional save-moment peek decision.
   - **S12 (`Account A`):** `Nauka` / Settings / Night v3 dark-mode sweep.
   - **S13 (`Account C`):** Premium RC audit (Tier 4 screenshots + simulator motion video after Actions quota reset).
   - **S14 (`Account A`):** Last-40% polish from physical iPhone TestFlight Build #1 notes (3–5 nights in a dark room).
2. **Post-Build-#1 Pilot (`Account A/B`):** Run the 10–30 family Serbia TestFlight pilot including **3–5 ten-minute silent "watch-them-tap" sessions** (per [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) Phase 3) + parallel human sign-offs; soft-launch free `v1.0` quietly (Serbia/Balkans + pilot reviews) and reserve the global screenshot + Cloudflare switcher SEO push for `v1.1` (Routine CloudKit `CKShare` + `Mali Ritam Pro`).
3. **Explicitly Parked (Do NOT Pull Ahead of Calm Premium & Pilot Validation):** `refactor/split-utility-sheets` (Phase 3F, `UtilitySheets.swift` `1,521` lines) and all `v1.1`–`v2.0` feature builds.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
