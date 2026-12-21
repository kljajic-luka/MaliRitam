# One-Tap Bedside Home — Four beta.2 Sessions

> **Source of truth:** [`FD #30`](../FOUNDER_DECISIONS.md) · [`ADR-042`](../../ios/DECISIONS.md) · [spec](../design/2026-12-07-one-tap-bedside-home-spec.md) (decisions D1–D13) · [mockup](../design/assets/2026-12-07/one-tap-bedside-home-mockup.html).
> **Start gate:** start PR 1 only after TestFlight Build #1 (`v1.0.0-beta.1`) is tagged **and** installed on the founder's iPhone. Nothing here may change Build #1 (D7). The founder's first Build #1 nights are the tuning input: read them in [`PROJECT_STATE.md`](../PROJECT_STATE.md) (0b) first.
> **How to use:**
> - One session at a time, in this order: PR 1 → PR 2 → PR 3 → PR 4. Paste one prompt into a new chat.
> - Each later PR rebases on `main` first.
> - Each prompt is self-contained and has one goal (the one-goal-per-chat rule).
> **Merge gate (every PR here touches Swift):** `FD #20` applies, with no bypass. That means Codemagic `ios-pr-check` green, or one manual GitHub Tier 3 run on the exact head while Codemagic billing is off, plus the Product Owner's merge call in chat.
> **Overlap:** twelve-UX polish PRs 2–3 ([plan](2026-12-06-twelve-ux-details-polish-plan.md)) and the living-hedgehog M-series (`FD #28`) touch the same Home files. Never run them at the same time as a session here, and check who holds the files (`python3 scripts/ci/lane_overlap.py claims <paths>`).
> **After PR 4:** a separate release mission cuts `1.0.0-beta.2` and runs TestFlight. That is outside this plan.

| PR | Account | Branch | Goal |
|---|---|---|---|
| 1 | B | `feat/bedside-core-rules` | Pure Core rules + Linux tests; no app change |
| 2 | A | `feat/bedside-home-layout` | 76 pt pads, bedside Day first screen, bare Night Home + Prikaži sve |
| 3 | A | `feat/bedside-pads-tray` | One-tap pads, the tray above the pads, Završi podoj, double-tap guard, hold opens the full sheet |
| 4 | A (C reviews) | `feat/bedside-moment-pill` | Pill Izmeni · Poništi, timer-start pill, pad check, hedgehog timing, rubric audit |

---

## PR 1 — Account B · Core rules

```text
You are a senior iOS engineer on Mali Ritam (repo kljajic-luka/MaliRitam): a local-first, privacy-first Swift 6 / SwiftUI iOS 17+ baby-rhythm app with zero third-party SDKs. Single goal: ship PR 1 of the One-Tap Bedside Home program. It adds pure Core rules with tests and no app change.

GATE: first confirm in docs/HANDOFF.md / docs/PROJECT_STATE.md that v1.0.0-beta.1 is tagged and installed on the founder's iPhone. If it is not, stop and say so (FD #30: Build #1 stays unchanged).

READ FIRST: AGENTS.md (binding), docs/design/2026-12-07-one-tap-bedside-home-spec.md (§1–§5, §9, §10), ios/DECISIONS.md ADR-042 + ADR-037, docs/PROJECT_STATE.md, docs/HANDOFF.md, docs/TASK_BOARD.md.

BRANCH: feat/bedside-core-rules from the latest main. Never commit to main.

BUILD (ios/LittleRhythmCore/Sources/RhythmDomain, new files ≤ 300 lines each):
1. A pad rule. Input: the pad (feed / diaper / sleep), whether a sleep runs, whether a nursing timer runs, and FeedingMode (.breastfeeding / .formula / .combo). Output: one action, per spec §2. The actions: startSleep, stopSleep, stopNursing, saveUsualBottle, or openTray(choices). Choices: diaper wet / dirty / both; feed left / right, plus bottle for combo.
2. A per-pad double-tap guard with an injected clock: ignore a pad for 1.0 s after it saves or changes its word, and for 0.35 s after it opens its tray.
3. The night layout rule: bare Home only when the Night look shows AND MotionResolver.isNightCalm is true (21:00–07:00 local).
4. The pill summary model: what was saved (diaper type, nursing side, feed or sleep duration, sleep start time, bottle amount, or "edit saved"). It carries no copy; the copy lives in app L10n in PR 4.
TESTS (Swift Testing, must run on Linux): every pad × timer state × feeding mode; the guard windows and their edges; the night rule at 20:59/21:00 and 06:59/07:00, Dark Mode by day, and a DST night; the summary for each row of spec §5.

RULES: zero DDL, zero storage/backup/privacy change; no print/debugPrint/dump; os.Logger values privacy: .private; no force unwraps, no try!, no swiftlint:disable; SWIFT_STRICT_CONCURRENCY=complete.

VERIFY: ./scripts/check.sh green; swift test --package-path ios/LittleRhythmCore --parallel. Mac-only checks run locally on the Mac, otherwise label them BLOCKED (needs Mac/device). Merge gate FD #20: Codemagic green, or one manual GitHub Tier 3 run on the exact head (max 2) plus the Product Owner's merge call.

FINISH: open the PR (body: scope, test list, "zero app change"). Update docs/HANDOFF.md, docs/TASK_BOARD.md and docs/PROJECT_STATE.md. After the merge, give the one-goal kickoff for PR 2 from docs/plans/2026-12-07-one-tap-bedside-home-sessions.md.
```

---

## PR 2 — Account A · Home layout

```text
You are a senior iOS engineer on Mali Ritam (repo kljajic-luka/MaliRitam): Swift 6 / SwiftUI iOS 17+, local-first, zero third-party SDKs. Single goal: ship PR 2 of the One-Tap Bedside Home program. It covers 76 pt pads, the bedside Day first screen, and the bare Night Home with Prikaži sve / Sakrij.

GATE: PR 1 (feat/bedside-core-rules) is merged on main. Rebase first.

READ FIRST: AGENTS.md, .agents/skills/premium-ui/SKILL.md, design/mascot/README.md, docs/design/2026-12-07-one-tap-bedside-home-spec.md (§3, §4, §7, §9, §10; open the mockup HTML in docs/design/assets/2026-12-07/), the Build #1 spec docs/design/2026-11-29-build1-premium-redesign-spec.md §4 and §6.1, ADR-042, docs/HANDOFF.md, docs/TASK_BOARD.md (claim your files).

BRANCH: feat/bedside-home-layout.

BUILD:
1. Pads go from 64 to 76 pt (BedsideDeckMetrics.padMinHeight). Update the doc comments that say 64 pt.
2. Day: at the default text size on a 6.1" iPhone, header + hero (+ morning bubble) + Zajedno banner + Danas + the calm space fill the first screen. The "Poslednji zapisi" heading peeks above the pinned pads. Below the fold the order is unchanged. Small screens and AX sizes just scroll.
3. Night (the PR 1 night rule): show header, hero, Zajedno banner, a quiet "Prikaži sve" / "Show everything" link, then the pads. Prikaži sve fades in Danas, the entries and the companions (appear token, no stagger at night); "Sakrij" / "Hide" hides them. This is screen state only: it resets on leaving Home or going to the background, and is never stored.
4. Copy uses L10n pick(), with proofreader flags. Do not edit Localizable.xcstrings.
Pad taps still open the sheets in this PR; PR 3 changes the taps.

TESTS: a UI test for the night link (show/hide) with a seeded night clock; snapshots or screenshots of Day and Night at 76 pt; AX5 has no truncation.

RULES: AGENTS.md invariants; files ≤ 300 lines soft / 400 hard (split HomeView rather than grow it); Liquid Glass only on the tab bar and the pill; no bounce on frequent actions; Reduce Motion gives 0.16 s crossfades.

VERIFY: ./scripts/check.sh; local Xcode build + UI tests on the Mac; the merge gate is FD #20 (Codemagic, or one manual Tier 3 run on the exact head, plus the Product Owner's merge call). The PR body carries the premium-ui Motion Spec table and Day/Night screenshots.

FINISH: update HANDOFF / TASK_BOARD / PROJECT_STATE. After the merge, kick off PR 3.
```

---

## PR 3 — Account A · Pads and the tray

```text
You are a senior iOS engineer on Mali Ritam (repo kljajic-luka/MaliRitam): Swift 6 / SwiftUI iOS 17+, local-first, zero third-party SDKs. Single goal: ship PR 3 of the One-Tap Bedside Home program: one-tap pads, the choice tray above the pads, Završi podoj, the double-tap guard, and "hold opens the full sheet".

GATE: PR 2 is merged. Rebase on main first.

READ FIRST: AGENTS.md, .agents/skills/premium-ui/SKILL.md, docs/design/2026-12-07-one-tap-bedside-home-spec.md (§2, §4, §6, §7, §9, §10; play the mockup at ¼×), ADR-042, ADR-037, FD #27 D8 (Poslednja: Leva is a fact), docs/HANDOFF.md, docs/TASK_BOARD.md.

BRANCH: feat/bedside-pads-tray.

BUILD:
1. HomeQuickCaptureActions uses the PR 1 pad rule:
   - Spavanje: one tap starts the sleep (store.startSleep()); Završi san ends it (store.stopSleep()).
   - Formula Hranjenje: one tap saves the usual bottle (store.logFeed with effectiveDefaultBottleVolumeMl).
   - While nursing runs, Hranjenje reads "Završi podoj" / "End feed" and ends the feed (store.stopFeedTimer()).
   - Otherwise a tap opens the tray.
2. A new tray view, above the pads:
   - matte `elevated` surface, anchored to the tapped pad, choices 76 pt and tinted like their pad;
   - the feed tray shows the feedLastSideBadge caption from lastRecordedSingleBreastSide;
   - a scrim over the content, never over the pads;
   - it closes on the same pad, another pad, the scrim, a scroll, leaving Home, a sheet opening or the background;
   - AX3+ stacks the choices vertically, and opens the full sheet if they do not fit.
3. The PR 1 double-tap guard on every pad.
4. Hold 0.5 s on any pad opens its full sheet (Feed/Diaper/SleepCaptureSheet, or the running timer's sheet) with one selectTick. Remove holdForTimerAction from the Home pads. Add a VoiceOver action "Sve opcije" / "All options". Tray choices get labels, input labels, focus on open, and escape-to-close.
5. lint-copy.py guards: the Home pads never use holdForTimerAction; the nursing stop word comes from one L10n key. Keep the existing Završi san and Poslednja guards green.

TESTS: UI tests for each flow in spec §10, plus updates to the tests that tapped a pad and expected a sheet (CraftForgivenessUITests, R9AccessibilityUITests, AccessibilityAuditSupport, any journey test). Keep the identifiers home.action.feed|diaper|sleep and add home.tray.<pad>.<choice>.

RULES: one haptic per action (today's per-action patterns, no pad press-in tick); a save haptic and showUndoBanner stay in the same step (lint guard); the 0 ms commit holds; zero DDL; no new stored data. If net Swift LOC goes over 450, split the hold-to-sheet work into its own PR.

VERIFY: ./scripts/check.sh; local Xcode UI tests on the Mac; then the FD #20 merge gate. The PR body carries the Motion Spec table and a short screen recording of each flow (Day and Night).

FINISH: update HANDOFF / TASK_BOARD / PROJECT_STATE. After the merge, kick off PR 4.
```

---

## PR 4 — Account A (Account C reviews) · The moment and the pill

```text
You are a senior iOS engineer on Mali Ritam (repo kljajic-luka/MaliRitam): Swift 6 / SwiftUI iOS 17+, local-first, zero third-party SDKs. Single goal: ship PR 4, the last PR of the One-Tap Bedside Home program. It covers the pill with Izmeni · Poništi, the timer-start pill, the pad check, hedgehog timing, and the premium audit.

GATE: PR 3 is merged. Rebase on main first.

READ FIRST: AGENTS.md, .agents/skills/premium-ui/SKILL.md, .agents/skills/independent-review/SKILL.md, docs/design/2026-12-07-one-tap-bedside-home-spec.md (§4, §5, §7, §10), ADR-042, ADR-037, the FD #28 motion spec (D2 deep breath), docs/plans/2026-12-06-twelve-ux-details-polish-plan.md PR 3 ("Izmena je sačuvana"), docs/HANDOFF.md.

BRANCH: feat/bedside-moment-pill.

BUILD:
1. UndoBannerView: the pill names the saved entry, using the PR 1 summary + L10n copy from spec §5/§7, with "Izmeni" and "Poništi". Izmeni opens EventEditSheet, EditActiveSleepSheet or the running feed's sheet.
2. Timer starts (startSleep, startFeedTimer) now show a pill. Its Poništi discards the fresh draft silently (the undo haptic, no "Vrati" pill). A discard from the timer's own sheet keeps today's Vrati pill. Put new store code in an AppStore extension file, not in AppStore.swift.
3. After an edit, show the "Izmena je sačuvana" / "Change saved" confirmation (no buttons). Reuse the twelve-UX PR 3 key if it exists.
4. The logging moment, per spec §4:
   - a pad check for 1.0 s at +120 ms;
   - at +150 ms, the hedgehog's post-log reaction: the FD #28 D2 deep breath if the M-series has landed, otherwise today's MascotDirector witness reaction;
   - at most one reaction per 60 s;
   - Reduce Motion: crossfades only, and the hedgehog stays still.
5. ios/CHANGELOG.md: replace the [Unreleased] "direction is set" line with the user-visible lines for this program.

REVIEW: a fresh-context independent review (independent-review skill) on the exact head. Use the State/undo checklist, since this changes UndoBannerState and the discard paths. Score the Build #1 spec §9 rubric: ≥ 4 on every applicable row. Add a beta.2 founder-iPhone section (spec §10 one-thumb 3 a.m. pass) to docs/plans/2026-12-01-r10-founder-iphone-checklist.md.

VERIFY: ./scripts/check.sh; local Xcode build + UI tests; the FD #20 merge gate. Real-device feel stays BLOCKED (needs TestFlight on iPhone) until beta.2.

FINISH: update HANDOFF / TASK_BOARD / PROJECT_STATE / GLAVNI_KOMPAS ("One-tap Home is ready for beta.2"). The next mission is the beta.2 release (cut 1.0.0-beta.2 + TestFlight), in its own chat.
```
