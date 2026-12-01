# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness gate](pilot/READINESS.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-01 · Account C · merged **PR #130** (`ec74591`) on `main` (base `d8139aa` = Session S8 PR `#129`)
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **P1 CI Honesty Fix — `scripts/ci/cm_pr_failure_comment.sh` Pre-Step False-Pass (`#130`, `ec74591`, `0` Swift / `0` DDL):**
   - **`codemagic.yaml` (`ios-pr-check`):** Clears stale `FAILED`/`PASSED` markers in Step 1 (`Detect PR scope`) and writes a positive `PASSED` marker (`${CM_COMMIT:-passed}`) strictly at the end of the final step (`Run Release build, CLI contract & copy/privacy audit`) for both full runs and docs/site fast-pass runs (`SKIP_IOS_CHECK=1`).
   - **`scripts/ci/cm_pr_failure_comment.sh`:** Enforces honest 3-state reporting (`FAILED` always wins → detailed failure log; non-empty `PASSED` matching `CM_COMMIT`, or `"passed"` when `CM_COMMIT` is empty → 1-line `"passed"` comment; otherwise → 1-line `"did not finish"` notice pointing to the GitHub check run / Codemagic build).
   - **`scripts/ci/test-release-tools.py` & `scripts/check.sh`:** Added `test_codemagic_marker_contract()` and regression cases covering pre-step missing log dirs (reproducing PR `#128`), `FAILED` precedence, stale/empty/generic `PASSED` rejection, and full/fast-pass runs; wired `python3 scripts/ci/test-release-tools.py` into `scripts/check.sh` (`[4/7]`).
   - **Docs & Changelog:** Marked P1 debt `[DONE]` in [`TECH_DEBT.md`](TECH_DEBT.md), updated S2 row in [`pilot/READINESS.md`](pilot/READINESS.md), and appended a release-readiness fix bullet under `## [Unreleased]` in [`ios/CHANGELOG.md`](../ios/CHANGELOG.md).

## Open External & Device Gates (`BLOCKED` — Zero Code or P1 CI Blockers Remain)

- **🧑 Founder (`BLOCKED — waiting on Apple Developer approval`):** Contact Apple Developer Support if still pending around `4 Dec 2026`. Once approved, follow [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1 from iPad Safari + `a-Shell` (App Name, Bundle IDs, App Group, **`App Manager`** API key per `ADR-022` D5, 7 GitHub Secrets).
- **🧑 Founder (`BLOCKED — requires Cloudflare / EU-mailbox check`):** Confirm custom domain `https://maliritam.com/{privacy,terms,feedback}` resolves live and `support@maliritam.com` delivers to the EU-hosted inbox.
- **Tag & Upload Build #1 (`BLOCKED — waiting on Apple approval + 7 secrets`):** Run `./scripts/release.sh v1.0.0-beta.1 && git push origin v1.0.0-beta.1` on clean `main` (re-check `ios/CHANGELOG.md` `[Unreleased]` vs `[1.0.0-beta.1]` if needed), then trigger `.github/workflows/testflight-upload.yml` (`release_tag: v1.0.0-beta.1`).
- **🧑 Founder (`BLOCKED — needs TestFlight on iPhone`):** Complete [`pilot/FOUNDER_IPHONE_SCRIPT.md`](pilot/FOUNDER_IPHONE_SCRIPT.md) (≤ 15 min) + [R10 checklist](plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min) + `3–5` nights before inviting Wave 1 moms.
- **Human sign-offs (`BLOCKED — requires human review`):** `sr-Latn` proofreader pass (`R9`/`S5`/`S6` strings) and pediatrician skim of `Nauka` (`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`) before Wave 2.
- **Non-blocking P2 / Mac debt ([`TECH_DEBT.md`](TECH_DEBT.md)):** P2 manual `ios-screenshots` 3 legacy flow tests; Instruments rig RAM ≤ 12 MB & layered icon (`BLOCKED (no Mac — iPad/iPhone only)`).

## Verification

- **PASS (Linux, PR `#130` `6448029` → `ec74591`):** `./scripts/check.sh --base origin/main` (`lint-copy`, `check-docs-drift`, `test-hooks`, `test-release-tools`, `check-site`, Linux `swift test`), `bash -n`, `ruby -ryaml`, isolated baseline-vs-head red-to-green proof.
- **PASS (Independent Review):** Fresh-context sub-agent `APPROVE` (zero findings) posted on PR `#130`.
- **PASS (GitHub Tier 1–2 on `#130`):** [Run #46750786019](https://github.com/kljajic-luka/MaliRitam/actions/runs/46750786019) (Tier 1 `14s` + Tier 2 `1m45s`).
- **PASS (Codemagic `ios-pr-check` on `#130` `6448029`):** Required check passed cleanly (zero bypass) and live-verified the new `PASSED` marker with `**Codemagic ios-pr-check passed** on 6448029`.
- **BLOCKED (no Mac — iPad/iPhone only):** Local `RhythmBackup` / `xcodebuild` (covered by Codemagic `ios-pr-check` above).

## Next Single Mission

- **Once Apple Developer approval + 7 GitHub Secrets are ready:**
  `Account C — Tag v1.0.0-beta.1 via ./scripts/release.sh and prepare Build #1 TestFlight upload verification.`

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
