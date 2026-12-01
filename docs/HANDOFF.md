# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Build #1 redesign plan](plans/2026-11-29-build1-premium-redesign-sessions.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-01 · Account A (Claude Code) · branch `claude/build1-premium-redesign-r10-f6pm9u` off `main` `df726a5` → **PR #128 (Session R10)**
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Session R10 (`#128`) — Premium audit & polish gate (spec §9, `ADR-034`):**
   - **Audit:** [`audits/2026-12-01-r10-premium-audit.md`](audits/2026-12-01-r10-premium-audit.md). Rubric mean **4.67**, lowest row **4** (gate: ≥ 4.6, none < 4). Rows 6 Motion, 7 Haptics, 8 Mascot and 11 System surfaces hold at 4 until the founder iPhone pass.
   - **Screenshots on the canvas** next to the B1 designs (Day, Night, AX5 sr/en, Zapisi) plus a scorecard: https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#artboard-R10Screens
   - **Fix:** Night captions ≥ 13 pt via `.calmCaption(...)` (`Typography.swift`) on all app-UI captions, guarded by `lint-copy.py`.
   - **CI/tests:** `ios-screenshots` gains an AX5 pass for `R9AccessibilityUITests` and readable screenshot names. The manual tour and flow tests use floating-tab ids and a dock-top audit rule.
   - **Founder checklist:** [`plans/2026-12-01-r10-founder-iphone-checklist.md`](plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min, one thumb, at night).
2. **Session S7 (`#126`, merged) — Release traceability, App Manager key & Codemagic PR comments.**
3. **Session S6 (`#124`, merged) — Zero-PII pilot diagnostics archive.**

## Open follow-ups (not blocking)

- **🧑 Founder (first night with Build #1 on iPhone):** run the [R10 iPhone checklist](plans/2026-12-01-r10-founder-iphone-checklist.md) and send back OK / Meh / No per line. A **No** reopens rubric rows 6, 7, 8 or 11 for a small fix PR before S8. It also covers the earlier `BLOCKED (needs device)` items from R2/R3/R6–R9, S5 and S6.
- **🧑 Founder (iPad Safari, Build #1 setup after Apple approval):** App Store Connect API key with **`App Manager`** access; revoke any older `Admin` key (`ios/QA_DEVICE_RUNBOOK.md` §1.3).
- **Human `sr-Latn` proofreader sign-off (pre-launch):** S6 diagnostics keys, S5 backup strings, R9 onboarding / morning bubble / Lock Screen strings.
- **Manual `ios-screenshots` suite:** the AX5 pair, screenshot matrix, Reduce Motion and Night tours pass. Three flow tests remain red (Undo pill not hittable to XCUITest; intermittent audit timeout / floating-tab contrast flag). Re-run once after the coordinate-tap change (`docs/TECH_DEBT.md`).
- **CI honesty bug (S7 script, P1):** `cm_pr_failure_comment.sh` posted "passed" on PR #128 for a build that failed before any step (merge conflict at fetch). Read the GitHub check run, not the comment, until it is fixed (`docs/TECH_DEBT.md`).
- **Post-pilot design debt from R10:** copy source of truth (`Localizable.xcstrings` vs inline `L10n`), AI clips for V1/V2/V5/V6, Instruments RAM pass and layered icon (need a Mac), Zapisi day-summary layout (`docs/TECH_DEBT.md`).

## Verification

- **PASS (Linux):** `./scripts/check.sh --base origin/main` (lint-copy incl. the new caption guard with red-to-green proof, docs drift, hooks, site, strict lint, Linux `swift test`).
- **PASS (Codemagic `ios-screenshots`, Simulator):** `R9AccessibilityUITests` AX5 sr Day + en Night, `LittleRhythmVisualQATests`, Reduce Motion and Night motion tours.
- **Required:** Codemagic `ios-pr-check` on PR #128; fresh-context sub-agent review posted on the PR.
- **`BLOCKED (needs device)`:** everything in the founder checklist; Instruments rig RAM is `BLOCKED (no Mac — iPad/iPhone only)`.

## Next Single Mission

- **After the founder iPhone pass (or in parallel, since S8 is docs/gate work):**
  `Account C — Run Session S8 of docs/plans/2026-11-29-five-of-five-roadmap.md.`
- **After S8:** TestFlight **Build #1**.

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
