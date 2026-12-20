# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md) · [Build #1 Release Runbook](../ios/QA_DEVICE_RUNBOOK.md)

- **2026-12-20 · Account B · Build #1 release cut (docs only, branch `docs/beta1-release-cut`):** Recorded `FD #31`: Build #1 (`v1.0.0-beta.1`) ships the app code of `main` `7f0529d`. Folded the `[Unreleased]` entries into `## [1.0.0-beta.1] - 2026-12-20` in `ios/CHANGELOG.md`. No app code changed. The tag goes on this PR's merge commit only after the `ios/` proof in `FD #31`; no tag, upload or TestFlight run yet (Apple approval and the 7 GitHub Secrets are still missing). No install record or first-night notes yet.
- **2026-12-13 · Local Mac · PRs #169 and #168:** `#169` merged after its screenshot matrix passed. For `#168`, the Product Owner approved local checks in place of Codemagic and accepted existing SwiftLint findings already present on `main`; no new findings remain. The welcome accessibility audit reported intermittent contrast on `Preskoči` once and passed on retry; both large-text audits passed. Independent review approved with minor notes. Physical iPhone appearance remains unverified.
- **2026-12-12 · Account A (macOS local) · Welcome Day accessibility contrast fix (branch `fix/welcome-profile-home-day-a11yaudit-2-mxks92qd`):**
  - Fixed `R9AccessibilityUITests/testWelcomeProfileAndHomeDay` contrast audit failures on `r9.welcome.sr.day` (`Politika privatnosti`, `Uslovi korišćenja`, `Prelaziš iz druge aplikacije? Uvezi CSV`, and the decorative `·` in `SR · EN`) by backing the legal links (`Capsule`) and welded footer actions with solid `palette.background` below a top fade strip, and combining `SR · EN` into a single `Text` run inside `OnboardingLanguagePill`.
  - Verified on iOS Simulator (`iPhone 18 Pro`, iOS `27.2`): `R9AccessibilityUITests` (`testWelcomeProfileAndHomeDay`, `testAX5SerbianDay`, `testAX5EnglishNight`), `WelcomeCaptureUITests`, `LittleRhythmAppUITests/testOnboardingSkipLandsOnHome`, `CraftForgivenessUITests/testWelcomeFeedHintAndSettingsImportCSV`, and `./scripts/check.sh` (`swiftlint` skipped/not installed locally) passed; physical iPhone look remains `BLOCKED (needs TestFlight on iPhone)`.
- **2026-12-12 · Account A · Fix `LittleRhythmVisualQATests` onboarding headline expectation:**
  - Updated `LittleRhythmVisualQATests.testGenerateVisualQAScreenshotMatrix()` (`onboarding-light` and `onboarding-dark` scenarios) from the pre-`#159` headline `"Mirno mesto za bebin ritam."` to the 3-step welcome headline `"Miran prostor za ritam tvoje bebe."` (`OnboardingCoverBody`).
  - Verified on macOS Simulator (`iPhone 18 Pro`, iOS 27.2): `LittleRhythmVisualQATests` passed; `./scripts/check.sh` passed (`swiftlint` not installed in PATH here; full QA suite runs in the hub).
  - Prior checkpoint (`2026-12-11`, Claude Code cloud): `#157`, `#166`, and `#162` merged on `main` (`9527538`).

## Next

1. **TestFlight Build #1 (`v1.0.0-beta.1`, `FD #31`):** after this release-cut PR merges, tag `v1.0.0-beta.1` on its merge commit once the `FD #31` `ios/` proof passes. Once Apple approval and the 7 GitHub Secrets are in place ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1), run `testflight-upload.yml` with `release_tag: v1.0.0-beta.1`, then the founder iPhone nights.
2. **One-tap bedside Home PR 1 (Account B, Core rules):** use the first prompt in [`plans/2026-12-07-one-tap-bedside-home-sessions.md`](plans/2026-12-07-one-tap-bedside-home-sessions.md), and start it only after Build #1 is installed on the founder's iPhone. Record any Home-logging notes from the founder's first nights here first; they are the tuning input.
3. **Optional, never alongside a one-tap session:** the next living hedgehog step after M1 ([motion spec §8](design/2026-12-05-living-hedgehog-motion-spec.md#8-implementation-plan-after-the-zajedno-lanes-merge)), and twelve-UX polish PR 2/3 ([plan](plans/2026-12-06-twelve-ux-details-polish-plan.md)).

## Do Not Touch

- Never read, index, or edit `legacy-web/`, signing keys, or `main` directly.
- Keep `SQLite v3` zero-DDL intact, preserve `0 ms` modal save dismissal + single haptic per action (`ADR-025`, `ADR-037`), keep `WidgetProjection.json` strictly name-free / note-free / `Dnevna nega`-free, and keep `Zajedno` partner alerts `.passive` and off by default.
- No `FD #30` code PR merges to `main` before Build #1 is on the founder's iPhone (D7).
