# Session Handoff

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness](pilot/READINESS.md) · [Build #1 Release Runbook](../ios/QA_DEVICE_RUNBOOK.md)

- **2026-12-07 · Account C (Antigravity, local Mac) · Build #1 (`v1.0.0-beta.1`) Multi-Agent Verification Spec Approved (`feat/brainstorm-order-verify-everything-exists`, `0` Swift, `0` DDL):**
  - Rebased cleanly onto `origin/main` (`3a83943`, `#164` `FD #30` / `ADR-042` docs-only, Build #1 code unchanged) and locked Approach A via `/brainstorm` + read-only `research` subagent builder check.
  - **Approved Spec ([`design/2026-12-07-build1-multi-agent-verification.md`](design/2026-12-07-build1-multi-agent-verification.md)):**
    - **4-Agent Roster:** Agent 1 (`Account B` Core/Storage/Sync/`AppStore`/`LittleRhythmAppTests`), Agent 2 (`Account A` full `LittleRhythmUITests` suite + `iPhone 18 Pro`/folded `iPhone Duo` `1398 × 2034` smoke + narrowed `AccessibilityAuditSupport` + UI fixes), Agent 3 (Fresh read-only visual pixel & 3 a.m. UX craft reviewer), Agent 4 (`Account C` `check.sh`, `audit_copy_and_release.sh`, `site/`, `record_tour.sh --all-suites`, Build #1 Scorecard).
    - **Product Owner Builder-Check Decisions:** (1) PR 1 authorizes `#if DEBUG` `XCTestConfigurationFilePath` host-boot guard in `LittleRhythmApp`/`RootView`, minimal default-parameter/protocol DI seams across `IntentExecutionBridge`, `DiagnosticsManager`, `AppStore.restoreJSONBackup`, `ZajednoSyncCoordinator`, and `Sleep/FeedLiveActivityController`, test-only `MutableTestClock` in `LittleRhythmAppTests/`, and allowlisting `ios/LittleRhythmAppTests/` for `import CloudKit` in `scripts/lint-copy.py`; (2) PR 2 removes blanket `isInsideScrollView` and label-string `.contrast` waivers in `AccessibilityAuditSupport.swift`, retaining narrow `UIScrollEdgeEffect` and fixed-aspect export-card waivers; (3) `LittleRhythmAppTests` runs on local Mac (`Xcode 27.2`) + `codemagic.yaml`, keeping 10× GitHub Tier 3 simulator-boot-free (`ADR-035`).
  - **Verification:** `./scripts/check.sh --base origin/main` & `python3 scripts/check-docs-drift.py --base origin/main` — **PASS** (`0` Swift, `0` DDL). Remote push / PR creation from this worktree is **`BLOCKED (hub sandbox blocks remote push / gh auth)`** — committed locally on `feat/brainstorm-order-verify-everything-exists`.

## Next

1. **Build #1 Verification Wave PR 1 (`Account B`, `LittleRhythmAppTests` + Core/App-Glue Verification & Fixes):** Push/merge PR 0 from host, then run PR 1 using the Kickoff Spec generated at closeout (`<= 450` net Swift LOC/PR; split `1a`/`1b` if needed; D4 Data-safety review + `audit_copy_and_release.sh`).
2. **After PR 1 → PR 2 (`Account A` + Agent 3 Visual Pixel Audit) → PR 3 (`Account C` Build #1 Scorecard) → TestFlight Build #1 (`v1.0.0-beta.1`):** Once Apple Developer approval & 7 GitHub Secrets are configured ([`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1), tag & upload `v1.0.0-beta.1`.
3. **One-tap bedside Home (`FD #30`, `ADR-042`, `v1.0.0-beta.2`):** Starts only **after** Build #1 is installed on the founder's iPhone ([`plans/2026-12-07-one-tap-bedside-home-sessions.md`](plans/2026-12-07-one-tap-bedside-home-sessions.md)). Optional `#162`/`#157`/twelve-UX PRs never run alongside `FD #30`.

## Do Not Touch

- Never read, index, or edit `legacy-web/`, signing keys, or `main` directly.
- Keep `SQLite v3` zero-DDL intact, preserve `0 ms` modal save dismissal + single haptic per action (`ADR-025`, `ADR-037`), keep `WidgetProjection.json` strictly name-free / note-free / `Dnevna nega`-free, and keep `Zajedno` partner alerts `.passive` and off by default.
- No `FD #30` code PR merges to `main` before Build #1 is on the founder's iPhone (D7).
