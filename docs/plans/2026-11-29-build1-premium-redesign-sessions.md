# Build #1 Premium Redesign: Session Plan

> **Spec (what to build, every number):** [`../design/2026-11-29-build1-premium-redesign-spec.md`](../design/2026-11-29-build1-premium-redesign-spec.md) · **Decision:** `Founder Decision #22` / `ADR-034` · **Canvas:** https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#page-b1 · **Art brief:** [`../../design/mascot/2026-11-29-build1-art-and-animation-brief.md`](../../design/mascot/2026-11-29-build1-art-and-animation-brief.md)
> Runs alongside the [Five-of-Five Roadmap](2026-11-29-five-of-five-roadmap.md) (S3–S8). S8 (the pilot-readiness gate) now comes **after** R10.
> **Founder tracker (status, kickoffs, art checklist):** https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg

## How to start a session (Product Owner)

1. Open the suggested tool on its **own branch** and paste the one-line kickoff, e.g. `Codex — Run Session R2 of docs/plans/2026-11-29-build1-premium-redesign-sessions.md.` Attach only what the session's **Attach** line says.
2. **One code session at a time** (`FD #22` item 26). In parallel you may freely: generate art, ask ChatGPT/Gemini to proofread copy, or run a review. None of those touch the repo.
3. Nothing else to paste: the authoring agent runs the review itself through a **fresh-context sub-agent** (see Rules), fixes what it finds, and loops on Codemagic until green.
4. The authoring agent merges (Codemagic `ios-pr-check` must be green, with no bypass for Swift; `FD #20`), ticks the **Progress** table below, updates `docs/HANDOFF.md`, and prints the next kickoff. **Data-layer sessions (S4) still wait for the founder's explicit "approved" in chat** before merging (`AGENTS.md` workflow step 3).

## Rules for every session (agents)

- Read `AGENTS.md`, the spec, and **only your session's section** here. That section is the approved plan, so don't re-ask decisions recorded in spec §0. Ask only if you must deviate.
- **One goal, one PR**, ≤ 450 net Swift LOC (split into `a`/`b` sessions if needed); Swift files ≤ 300 lines soft / 400 hard; zero DDL; never touch `legacy-web/`.
- Put pure logic (eligibility, phases, schedules, state machines, token tables) in `LittleRhythmCore` with `@Test`s so it is verified on Linux.
- **Verification:** `./scripts/check.sh` (Linux) + `swift test --package-path ios/LittleRhythmCore --parallel` + green Codemagic `ios-pr-check`. Anything that needs a device is listed as `BLOCKED (needs device)` in the PR and collected for the R10/S8 founder iPhone pass. Never claim an unrun check passed.
- UI PRs include the **Motion & Haptics Spec table** (`.agents/skills/premium-ui/SKILL.md` §5) and screenshots from Codemagic's manual `ios-screenshots` workflow when available.
- **Review by sub-agent (founder decision, 2026-11-30; replaces cross-tool review):** once the PR is open and Codemagic is green, the authoring chat starts a **fresh-context, read-only sub-agent** (Codex, Antigravity and Claude Code all support this) with: `Independent review of PR #<n> against docs/design/2026-11-29-build1-premium-redesign-spec.md §9 and .agents/skills/independent-review/SKILL.md.` The sub-agent scores spec §9 (merge needs ≥ 4 on every applicable row). The author fixes every finding, re-runs the review if code changed, then merges. Post the verdict as a PR comment.
- **Codemagic loop (no founder steps):** `ios-pr-check` starts automatically on every push to a PR (GitHub webhook). Never start it by hand or push empty commits. If it fails, Codemagic posts a PR comment with the failing step's error lines (`scripts/ci/cm_pr_failure_comment.sh`); fix the root cause and push. Builds can wait 20–30 min in Codemagic's queue, and GitHub only notifies on failure, so **check the check-run every ~15 min** (`gh api repos/kljajic-luka/MaliRitam/commits/<sha>/check-runs`). Optional deeper logs: Codemagic API (`https://api.codemagic.io/builds?appId=6b082dff2e8d75da74735e33`, header `x-auth-token` from a `CODEMAGIC_API_TOKEN` secret, if your tool has one). GitHub Actions "Tier 1" failures whose annotation says the job was not started because of billing/spending limit are not code failures.
- End with `✅ MISSION COMPLETE — CLOSE THIS CHAT` + the next kickoff line (`AGENTS.md`).

## Progress

| Session | Goal (one line) | Suggested tool · Reviewer | Depends on | Status | PR |
|---|---|---|---|---|---|
| R0 | Record decisions + this plan (docs only) | Claude Code · founder | — | ✅ Merged | #94 |
| R1 | Colour, depth, grain and type foundations | Antigravity · Codex | R0 | ✅ Merged | #95 |
| R2 | Motion tokens + 6 haptic patterns | Codex · Claude Code | R0 | ✅ Merged | #98 |
| R3 | Live Activity 8-hour rule + Lock Screen hedgehog | Codex · Claude Code | R0 | ✅ Merged | #101 |
| R4 | Art intake & processing (batch 1: stills + icon; batch 2: clips) | Claude Code · founder (visual) | art from founder | ✅ Merged (batch 1 #97; R4b #107: V3/V4 clips, R4 happy eyes, P1/P2/R8 poses; V1/V2/V5/V6 → SwiftUI in R6) | #97, #107 |
| R5 | Home redesign (thumb zone, hero, bubble, night toggle) | Claude Code · Codex | R1, R2 | ✅ Merged | #105 |
| R6 | Hedgehog engine (rig, belly warp, blink, moods, clips, tap) | Claude Code · Codex | R4 batch 1, R5 | ✅ Merged | #110 |
| R7 | Ritam Concept C (may split R7a ring / R7b strip + a11y) | Codex · Claude Code | R1, R2 | ✅ Merged | #113 |
| R8 | Widgets, Tinted, StandBy + app icon wiring | Antigravity · Claude Code | R1, R4 | ✅ Merged (run in parallel with R7 at the founder's request; intents/counts → R8b) | #112 |
| R8b | Widget 1-tap Hranjenje / Završi san, medium counts + 3 pads, small sleep-running state (`ADR-036`) | Claude Code · sub-agent (D4) | R8, S4 | ✅ Merged (founder-approved plan + merge; review Pass 2 APPROVE WITH MINOR NOTES) | #117 |
| R9 | Onboarding, Nauka reading, copy/plural + accessibility sweep | Antigravity · Codex (+ ChatGPT proofread) | R5, R6 | ✅ Merged (sub-agent review APPROVE WITH MINOR NOTES; green Codemagic on `faa0c00`) | #115 |
| R10 | Premium audit & polish gate → hand to S8 | Claude Code · founder (iPhone) | all above | ✅ Merged (rubric mean 4.67, no row < 4; [audit](../audits/2026-12-01-r10-premium-audit.md); founder [iPhone checklist](2026-12-01-r10-founder-iphone-checklist.md) pending) | #128 |

**Recommended overall order (one at a time):** R0 (#94 ✅) → R1 (#95 ✅) → S3 (#93 ✅) → R2 (#98 ✅; CI made automatic in #99) → R3 (#101 ✅) → S4 (#103 ✅) → **R5** → R4b (as soon as art is ready; it can jump the queue) → R6 → R7 → R8 → R9 → S5 → S6 → S7 → R10 → S8 → TestFlight Build #1. That's about 11 sessions remaining; at 1–2 per day it fits the approved ~2-week slip.

**Why these tools:** Codex fits well-fenced Swift + Core-test work (R2, R3, R7). Antigravity/Gemini fits visual/UI passes with live previews (R1, R8, R9). Claude Code runs Python/Linux image processing and edits the design canvas, so it takes art intake (R4), the hardest UI (R5, R6) and the audit (R10). ChatGPT/Gemini chat: art generation, `sr-Latn` proofreading and second-opinion reviews. Any capable tool may swap in; the reviewer must differ from the author.

---

## R0: Record decisions + plan (docs only) ✅
Spec, this plan, `FD #22`, `ADR-034`, mascot README note, HANDOFF/TASK_BOARD/PROJECT_STATE/GLAVNI_KOMPAS sync. **Done when:** `./scripts/check.sh` passes.

## R1: Colour, depth, grain and type foundations
**Goal:** every screen picks up the new tokens without layout changes, so later sessions only compose.
- `NurseryTheme`/palette: feed ink `#7A3518`, butter `#F7EED4`, Night ink `#D2CEC4`, Night muted `#A8A59E`, Night tonal L1/L2 + rims (spec §1); update the `UINavigationBar` appearance colour in `LittleRhythmApp.swift`.
- Reusable modifiers: `ritamCardSurface(category:)` (Day plum 2-layer shadow + 0.5 pt edge / Night tonal + rim), `ritamFloatingSurface()` (glass on iOS 26 + Reduce Transparency fallback), Day paper grain (Metal `.colorEffect` or a < 50 KB tiling image; off at night and with Reduce Transparency).
- Nauka article body → New York 17 pt (`design: .serif`), titles unchanged.
- `lint-copy.py` contrast table updated for the new pairs (≥ 4.5:1).
- **Not in scope:** moving views around, motion, mascot.
- **Verify:** contrast lint, Core tests, Codemagic; screenshots Day/Night. **Attach:** nothing.

## R2: Motion tokens + 6 haptic patterns
**Goal:** the app feels "quiet & physical" everywhere at once.
- `MotionResolver` (Core) + its tests: press 0.97/100 ms (Night 0.98/120 ms), tab → 180 ms fade + 250 ms pill with no bounce, appear bounce 0.05 (Night 0), sheets 0.42 s/0.05 with 70% exits, celebrate 0.45 s/0.25 (spec §4). Remove the leftover `.snappy` in `MagneticBackfillScrubber`.
- `NurseryButtonStyles`: touch-down press per spec.
- `NurseryHaptics`: retune the 6 envelopes to spec §5 (selectTick, logCommit, timerLatch, swipeDetent, undoSoft, keepsakeBloom) + add a purr; keep the Night Calm clamp; add an envelope-table `@Test` in Core (pure parameter table).
- **Verify:** Core tests encode every spec number; Codemagic; `BLOCKED (needs device)`: feel on a wooden nightstand. **Attach:** nothing.

## R3: Live Activity 8-hour rule + Lock Screen hedgehog
**Goal:** an overnight sleep never silently disappears from the Lock Screen.
- Core: a pure `LiveActivityPhase` (`live` < 7 h 45 m, `calmFinal` ≥ 7 h 45 m) with tests across midnight and DST; the duration always comes from the persisted start date.
- App: schedule/update to the calm final card ("Spava od 21:15 · više od 8 h · Tačno vreme vidiš u aplikaciji"); **Završi san** stays available (`.requiresAuthentication`).
- Clamp the Dynamic Island compact trailing width to 44–52 pt, monospaced.
- Add the sleeping hedgehog to the sleep Live Activity using the **current** `mascot_sleeping_night` downsized to ≤ 120 px (replaced by R4 output later); payload < 4 KB, height ≤ 160 pt.
- **Verify:** Core tests; Codemagic; `BLOCKED (needs device)`: a 9-hour real-night test during the R10/S8 founder pass. **Attach:** nothing.

## R4: Art intake & processing
**Goal:** turn the founder's AI art into checked, budgeted app assets.

**Founder steps (art protocol):**
1. Generate in priority order (brief, end of Part 5): **batch 1** = R1, R3, S1, R2, R4, R5, R6, R7, I1–I3 (stills + icon, about 13 files); **batch 2** = V1–V6 + P1, P2, R8 (clips and their stills, about 9 files).
2. Check each file on your iPhone against brief Part 5 (10 checks). Regenerate failures before uploading.
3. Name files exactly as the brief says (`R1.png`, `V3_curl.mp4`, …). Keep the **originals in iCloud Drive → `Mali Ritam/Build1 art/`** (they are never committed; git stays small).
4. Start an R4 session in Claude Code and attach the batch to the first message (if a file is too big for upload, export the video at 1080 × 1080, H.264).

**Agent steps:**
- Write `scripts/mascot/process_build1_art.py` (Pillow; runs on Linux): magenta key-out with fringe cleanup; scale/floor-line normalization; R-still alignment check (diff outside the edited region below a threshold); eye/ear patch extraction; **night grade** (one documented transform); 12 fps frame extraction from clips (Linux `ffmpeg` if available, else ask the founder for a PNG frame export); HEIC-with-alpha encoding if the toolchain supports it, else optimized PNG; widget (≤ 240 px), Live Activity (≤ 120 px) and Tinted-silhouette variants; AppIcon Any/Dark/Tinted.
- Commit only processed outputs to `Assets.xcassets/Mascot/` (+ `AppIcon.appiconset`), plus `design/mascot/build1/manifest.json` (file, sha256 of the original, tool, date, decision) and a `contact_sheet.png`.
- Budget report: total mascot ≤ 10 MB, every imageset listed. Show a review board on the canvas page; the founder approves or rejects each item on iPhone, and rejects go back to step 1 for that item only.
- Batch 2 is a second small PR (R4b). **Scope as run:** the approved Grok `V3_curl` and `V4_wake` (12 fps HEIC-with-alpha frames on the rig canvas), the regenerated R4 (happy-eyes patch) and the P1/P2/R8 pose stills (HEIC with alpha); V1, V2, V5 and V6 are skipped and R6 animates them in SwiftUI from the rig stills. Contract: [`design/mascot/build1/README.md`](../../design/mascot/build1/README.md) → *Pose stills* and *Clip contract*.
- **Verify:** script self-checks (alignment, alpha fringe on `#FFF7EE` and `#101413`, budgets) + founder visual approval + Codemagic compile (asset catalog). **Attach:** the art files.

## R5: Home redesign
**Goal:** spec §6.1 exactly; logging stays 2 taps and 0 ms.
- Recompose `HomeView` and its subviews: header with moon/sun override (`UserPreferences`; pure resolver in Core with tests: clock vs override vs system), hero card (hedgehog slot using the current `MascotView` until R6; R2 rule for timers), **morning bubble** (pure `MorningSummary` in Core: 07–11 only, facts only, hidden without data, with tests), Danas soft tiles, last entries, **pinned 64 pt pads** (icon + label), Undo above pads, floating tab bar.
- AX3+ reflow (pads stack, hedgehog hides); VoiceOver order; `.accessibilityInputLabels` on the pads.
- Amends `FD #11`: the hedgehog stays on Home after the first entry (small, in the hero).
- **Verify:** Core tests; Codemagic UI tests still green (update identifiers only if needed); screenshots Day/Night/AX5. **Attach:** nothing.

## R6: Hedgehog engine
**Goal:** spec §7: the hedgehog feels alive and calm, within budgets.
- Core: a pure `MascotDirector` (mood state machine: idle/sleeping/witness/wave/reader/shelter/tap; blink and stillness schedules with injected RNG/clock; Night/Reduce Motion/offscreen rules) with `@Test`s.
- App: `MascotRigView` (ZStack of layers with anatomical pivots), a stitchable Metal belly `.distortionEffect` (`maxSampleOffset` set), a 4-frame blink, ear overlap, `MascotClipPlayer` (12 fps frames, ends on the still, loads on demand), tap purr (R2 pattern), pause offscreen/background/Low Power/Reduce Motion, ≤ 30 Hz `TimelineView`. Replaces `MascotView` call sites; missing clips fall back to the rig.
- **Verify:** Core tests; Codemagic; `BLOCKED (needs device)`: Instruments RAM ≤ 12 MB and no hitches (R10 founder pass uses a simple on-device check list instead). **Attach:** nothing (R4 assets are in the repo).

## R7: Ritam Concept C
**Goal:** spec §6.2, based on the `PastelRitam` canvas board and `FD #15`.
- Core: ring geometry + midnight-bridged sleep blocks + event-crossing detection (tests: empty day, 16 feeds/8 naps/12 diapers, DST night).
- App: cached `Canvas` ring, shape + colour markers, scrub with a floating readout and selectTick on crossings, day strip, Audio Graph, history entry point, static `Noćni mir` ring.
- Split into R7a (ring + Core) and R7b (strip, scrub, a11y) if > 450 LOC.
- **Verify:** Core tests; Codemagic; screenshots. **Attach:** nothing.

## R8: Widgets, Tinted, StandBy + app icon wiring
**Goal:** spec §6.6–6.7.
- Restyle the small/medium widgets with tokens + R4 widget assets; `widgetRenderingMode` handling (full colour / accented / vibrant) with the silhouette asset; StandBy night layout; interactive intents unchanged. Data only from the sanitized `WidgetProjection.json`.
- Wire the new AppIcon (Any/Dark/Tinted).
- **Verify:** Codemagic; privacy lint (no name/notes/photos/`Dnevna nega` in the widget); `BLOCKED (needs device)`: Tinted/StandBy on iPhone. **Attach:** nothing.
- **As run (#112, merged `5e433f3`):** restyle, Tinted silhouette, StandBy layout and an AppIcon lint guard (the icon itself was already wired in R4). The spec §6.6 intent buttons, medium counts and small sleep-running state are **deferred to R8b**: they need new `WidgetProjection` fields and widget intents that write data, which is a data path needing D4 review.

## R8b: Widget 1-tap logging + today counts
**Goal:** the Spec §6.6 parts deferred from R8 (`ADR-036`).
- Core: optional `WidgetProjection` fields (running-sleep start, today's counts + their local midnight), `LedgerWidgetToday`, `LedgerWidgetSleepRunning`, `LedgerWidgetQuickLog` (60 s repeat guard) with `@Test`s incl. midnight rollover, DST and old-file decoding.
- App/widget: app-process `LiveActivityIntent` pads (Hranjenje, Pelena, Spavanje; Završi san reuses `StopSleepLiveActivityIntent`), small sleep-running state, medium counts over pads; StandBy unchanged.
- **Verify:** `check.sh`, Core tests, Codemagic; D4 data-safety review by sub-agent; founder "approved" before merge. `BLOCKED (needs device)`: pad taps run in the app process, Live Activity starts from the widget pad, small widget fit at large text.

## R9: Onboarding, Nauka reading, copy & accessibility sweep
**Goal:** the first 20 seconds feel like a gift; everything reads well in both languages at AX5.
- Onboarding per spec §6.4 (wave clip, copy, optional fields, no permission prompts).
- Copy: new keys (bubble, Lock Screen, onboarding) through `Localizable.xcstrings` with full plurals; `lint-copy.py` passes; send the new `sr-Latn` strings to ChatGPT/Gemini for proofreading (paste the list; no app data) and mark them for the human proofreader.
- Accessibility: VoiceOver labels and order, AX5 reflow on every redesigned screen, Reduce Motion/Transparency, Voice Control input labels, `accessibilityIgnoresInvertColors` on mascot art.
- **Verify:** lint + Core + Codemagic UI tests incl. the accessibility audit. **Attach:** nothing.

## R10: Premium audit & polish gate
**Goal:** prove Build #1 meets spec §9 before the S8 pilot gate.
- Run the Codemagic `ios-screenshots` workflow (Day, Night, AX5, both languages) and put the screenshots on a canvas audit page next to the B1 designs.
- Score every screen on the 12-row rubric; fix only small gaps (≤ 450 LOC, one PR); list bigger gaps as post-pilot tech debt.
- Write the **founder iPhone checklist** (≤ 20 min, one thumb, at night): hedgehog feel, haptics on a nightstand, 9-hour sleep Live Activity, widgets in Tinted/StandBy, AX5 spot-checks.
- **Verify:** rubric mean ≥ 4.6 with no row < 4; `check.sh`; Codemagic. **Attach:** nothing.
