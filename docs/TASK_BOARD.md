# Mali Ritam / Little Rhythm — 3-Account Task Board

> **Purpose:** Single coordination board for Google AI Pro Accounts **A** (UI/a11y), **B** (Storage/Backup/Core), and **C** (Governance/CI/Docs/Review).
> Read this file and [`docs/HANDOFF.md`](HANDOFF.md), run `git fetch`, and check `gh pr list --state open` **before editing any file**.

- **Last Updated (UTC):** `2026-11-25T17:22:00Z`
- **Verified `main` Head:** `feat/domain-maliritam-com-and-settings-links` (#30 squash-merged; `100/100` tests, `309/309` bilingual keys, `57/57` hook & sensor tests)
- **Active Hardware Mode:** **`iPad + iPhone Only` (MacBook broken — zero local Mac requests; TestFlight via `.github/workflows/testflight-upload.yml` cloud Mac + persistent `-legacy` `.p12`)**

## Open PRs In Flight

| PR | Branch | Account / Lane | Scope | CI & Merge Status |
|---:|---|---|---|---|
| *(none)* | — | — | **All PRs reconciled on `main`. Run 1 session at a time (`1 Goal = Hard Stop`).** | Clean |

## Recently Merged PRs

| PR | Commit | Account / Lane | Outcome |
|---:|---|---|---|
| **#30** | *(squash)* | **Account A** (UI / Config / Docs) | **MERGED** — Canonical domain switch to `maliritam.com` (`Release.xcconfig`, `PublicSiteLinks.swift`, `AppStore+Feedback.swift`, `PRIVACY_AND_APP_STORE_PACK.md`, `FOUNDER_DECISIONS.md`, `GLAVNI_KOMPAS.md`) + bilingual Settings `Privacy Policy` & `Terms of Use` links (`SettingsLegalLinksSection.swift`, `309/309` keys, `+2` `@Test` cases in `PublicSiteLinksTests`, `100/100` passing; `/independent-review` `APPROVE WITH MINOR NOTES`). |
| **#29** | *(squash)* | **Account A** (UI / Core Content) | **MERGED** — `CANARY-UI-001` (`polish/settings-haptics-and-3am-helpers`): Scrubbed `(CoreHaptics)` developer jargon from `Settings` (`"Taktilni odziv"` / `"Tactile feedback"`, `306/306` keys) and added collapsed-by-default `"Pomoćnici u 3 ujutru (vidžet i Siri)"` / `"3 a.m. helpers (Widget & Siri)"` `DisclosureGroup` (`NightHelperTipsCatalog`, `SettingsNightHelpersSection`, `+2` `@Test` cases in `NightHelperTipsTests`, `98/98` passing; `/independent-review` `APPROVE WITH MINOR NOTES`). |
| **gov-wave-a** | *(pending merge)* | **Account C** (Governance / Sensors / Hooks) | **IN REVIEW** — Wave A Hard Local Deterministic Sensors (`chore/governance-sensors-v2`): Linux SwiftLint `0.65.1` (`$0`) + `LD_LIBRARY_PATH`, Apple 5.1.3(ii) CloudKit/KVS v1.0 ban & anti-hollow-test sensor in `lint-copy.py`, `AGENTS.md <= 100` & strict YAML trigger/skill checks in `check-docs-drift.py`, `>450` net Swift LOC budget warning in `check.sh`, fail-closed `guard-paths.py` (symlink/`..` canonicalization + `gh pr merge --admin`), committed-diff `stop-handoff.py`, `trigger: glob` iOS guardrails, `.agents/skills/kickoff-spec/SKILL.md`, and `57/57` hook & sensor tests. |
| **feedback** | *(squash)* | **Account A** (UI / Core / A11y) | **MERGED** — Pre-Build-#1 Seamless Zero-SDK 15-Second Feedback Loop (`feat/seamless-zero-sdk-feedback`): pure `FeedbackPromptEligibility` (`>= 3` active days, `09:00..<20:00` daytime-only, permanent SQLite dismiss), zero-PII `AnonymousFeatureSummary` (`ActiveDaysBucket` + 9 booleans only), bilingual `FeedbackMessageBuilder` (`+6` `@Test` cases, `96/96` passing), dedicated `FeedbackSheet.swift` + `HomeFeedbackPromptCard.swift` + top row in `SettingsSheet`, and `305/305` `Localizable.xcstrings` bilingual parity. |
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
| *(none)* | — | **Zero open PRs / zero file locks.** Run **1 session at a time** so `HANDOFF.md` and `TASK_BOARD.md` stay conflict-free. |

## Blocked Queue & External Gates

- **`BLOCKED (Founder Apple Developer Enrollment + Actions Spending Cap):` First TestFlight Build #1 Upload** — Code & `.github/workflows/testflight-upload.yml` are 100% ready on `main`. Once Apple Developer enrollment completes on iPad and the 7 GitHub Secrets + modest Actions cap (`~$5/mo`) are set per [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) Section 1, tap **Run workflow** to ship Build #1 to iPhone.
- **`BLOCKED (no Mac — iPad/iPhone only):` Local Xcode / cable installs unavailable while MacBook is broken** — Never ask the Product Owner to use a Mac. All macOS `xcodebuild`, `swiftlint`, `RhythmBackup`, `sips`, and `codesign` checks run inside cloud `macos-26` CI.
- **`BLOCKED (Pre-App-Store Stage B):` Human sign-offs & legal review** — 3 human sign-offs (pediatrician, *patronažna sestra*, Serbian proofreader using the scrubbed [`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`](../ios/CLINICAL_AND_COPY_REVIEW_PACK.md)) + ZZPL/GDPR lawyer check + EU PLD QA register before public App Store launch.

## Single-Mission Next Queue (Pick ONE Chat at a Time)

1. **Stage 1 — Founder Action (Ship Build #1 AS-IS From `main` — Zero New Code First):** Once Apple Developer approval completes, follow [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) Section 1 from iPad Safari + offline `a-Shell` and trigger **Actions -> `TestFlight Cloud Upload (Mac-Free iPad Pipeline)`** (`build_number` blank, `run_ui_smoke: false`) -> test Build #1 on physical iPhone for 3–5 nights in a dark room.
2. **Stage 2 — Build #2 "Last 40% + Discovery" Polish PR (`Account A`, After 3–5 Nights on iPhone):** Single focused PR bundling (a) calm, zero-telemetry in-app discovery cues for the opt-in **Home Screen Widget**, **6 Siri / Action Button shortcuts**, and **`Za smenu`**, (b) scrubbing developer jargon `(CoreHaptics)` in `L10n+SheetsAndSettings.swift` + `Localizable.xcstrings` -> `Taktilni odziv` / `Tactile feedback`, and (c) every real one-handed thumb/glare tweak discovered during Stage 1 -> upload Build #2.
3. **Stage 3 — Serbia Pilot & Post-Pilot Triage (`Account A/B`, Build #3):** Run the 10–30 family TestFlight pilot including **3–5 ten-minute silent "watch-them-tap" sessions** (per [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) Phase 3) + parallel human sign-offs; open a single focused fix PR only for observed pilot friction, then soft-launch free `v1.0` quietly (Serbia/Balkans + pilot reviews) and reserve the 3–4 day global screenshot + Cloudflare switcher SEO push for `v1.1` (Routine CloudKit `CKShare` + `Mali Ritam Pro`).
4. **Explicitly Parked (Do NOT Pull Ahead of TestFlight & Pilot Validation):** `refactor/split-utility-sheets` (Phase 3F, `UtilitySheets.swift` `1,521` lines) and all `v1.1`–`v2.0` feature builds.

## Account Lane Ownership

| Account | Primary Lane | Typical Paths |
|---|---|---|
| **Account A** | SwiftUI Views, Design Tokens, Accessibility, Widgets/Live Activities | `ios/LittleRhythmApp/Views/*`, `ios/LittleRhythmApp/Design/*`, `ios/LittleRhythmWidgets/*`, `ios/LittleRhythmUITests/*` |
| **Account B** | Core Domain, SQLite Storage, Backup Crypto, Unit/Scale Tests | `ios/LittleRhythmCore/*`, `ios/LittleRhythmApp/State/*` |
| **Account C** | Governance, CI/CD, Hooks, Living Docs, Independent PR Review | `docs/*`, `.agents/*`, `.github/*`, `scripts/*`, `AGENTS.md`, `ios/GLAVNI_KOMPAS.md` |
