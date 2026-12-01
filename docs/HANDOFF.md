# Session Handoff (Single-Session Hard-Stop Checkpoint)

> [Project state](PROJECT_STATE.md) · [Task board](TASK_BOARD.md) · [Founder decisions](FOUNDER_DECISIONS.md) · [Pilot readiness gate](pilot/READINESS.md) · [Five-of-Five Roadmap](plans/2026-11-29-five-of-five-roadmap.md) · [Founder tracker](https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg)

- **Handoff:** 2026-12-01 · Account C · branch `docs/s8-pilot-readiness-gate` off `main` `c976d8b` → **PR #129 (Session S8 — Pilot-Readiness Gate → Build #1)**
- **Hardware:** iPad + iPhone only (no MacBook; never ask the Product Owner for local Mac/Xcode commands).

## Completed

1. **Session S8 — Pilot-Readiness Gate & Pre-Pilot Wrap-Up (`0` Swift / `0` DDL):**
   - **Pilot-readiness gate:** [`pilot/READINESS.md`](pilot/READINESS.md) — full `S1`–`S7` & `R0`–`R10` (+ `R8b`) PR traceability, automated verification matrix on `main` `c976d8b`, privacy/support inbox alignment audit (`support@maliritam.com` + 90-day EU purge across code/pack/site), and explicit `BLOCKED` gate table.
   - **Founder iPhone test script (≤ 15 min, one thumb, night):** [`pilot/FOUNDER_IPHONE_SCRIPT.md`](pilot/FOUNDER_IPHONE_SCRIPT.md) — log feed/diaper/care/sleep → lock phone → stop sleep from Lock Screen Live Activity → unlock → export encrypted `.mrbak` backup → erase all data → restore → verify all entries → preview & share zero-PII diagnostics (paired with [R10 feel/haptics/widgets/a11y checklist](plans/2026-12-01-r10-founder-iphone-checklist.md)).
   - **Wave 1 & Wave 2 Pilot Kit (assistant-ready):** [`pilot/PILOT_KIT.md`](pilot/PILOT_KIT.md) — TestFlight `"What to Test"` metadata (`en-GB` + `sr-Latn`), Viber/WhatsApp invite copy for 30-seat Public Link with screenshot-privacy rule, 10-min silent observation protocol, Day-7/Day-21 check-in questions (`FD #13` #6, `FD #14` #6, `FD #16`, `FD #21`), and success-criteria tracker.
   - **Changelog cut for `v1.0.0-beta.1`:** `ios/CHANGELOG.md` cut via `./scripts/release.sh --cut-changelog v1.0.0-beta.1` (empty `## [Unreleased]` preserved above `## [1.0.0-beta.1] - 2026-12-01`).
   - **Living docs synced:** `docs/PROJECT_STATE.md`, `docs/TASK_BOARD.md`, `ios/GLAVNI_KOMPAS.md`, and `docs/plans/2026-11-29-five-of-five-roadmap.md`.

## Open External & Device Gates (`BLOCKED` — Zero Code Blockers Remain)

- **🧑 Founder (`BLOCKED — waiting on Apple Developer approval`):** Contact Apple Developer Support if still pending around `4 Dec 2026`. Once approved, follow [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1 from iPad Safari + `a-Shell` (App Name, Bundle IDs, App Group, **`App Manager`** API key per `ADR-022` D5, 7 GitHub Secrets).
- **🧑 Founder (`BLOCKED — requires Cloudflare / EU-mailbox check`):** Confirm custom domain `https://maliritam.com/{privacy,terms,feedback}` resolves live and `support@maliritam.com` delivers to the EU-hosted inbox.
- **Tag & Upload Build #1 (`BLOCKED — waiting on Apple approval + 7 secrets`):** Run `./scripts/release.sh v1.0.0-beta.1 && git push origin v1.0.0-beta.1` on clean `main`, then trigger `.github/workflows/testflight-upload.yml` (`release_tag: v1.0.0-beta.1`).
- **🧑 Founder (`BLOCKED — needs TestFlight on iPhone`):** Complete [`pilot/FOUNDER_IPHONE_SCRIPT.md`](pilot/FOUNDER_IPHONE_SCRIPT.md) (≤ 15 min) + [R10 checklist](plans/2026-12-01-r10-founder-iphone-checklist.md) (≤ 20 min) + `3–5` nights before inviting Wave 1 moms.
- **Human sign-offs (`BLOCKED — requires human review`):** `sr-Latn` proofreader pass (`R9`/`S5`/`S6` strings) and pediatrician skim of `Nauka` (`ios/CLINICAL_AND_COPY_REVIEW_PACK.md`) before Wave 2.
- **Non-blocking CI / Mac debt ([`TECH_DEBT.md`](TECH_DEBT.md)):** P1 `scripts/ci/cm_pr_failure_comment.sh` pre-step fetch false-pass; P2 manual `ios-screenshots` 3 legacy flow tests; Instruments rig RAM ≤ 12 MB & layered icon (`BLOCKED (no Mac — iPad/iPhone only)`).

## Verification

- **PASS (Linux):** `./scripts/check.sh` (`lint-copy`, `check-docs-drift`, `test-hooks`, `check-site`, Linux `swift test`).
- **PASS (GitHub Tier 1–3, `ios-ci.yml` on `main` `c976d8b`):** [Run #46743075059](https://github.com/kljajic-luka/MaliRitam/actions/runs/46743075059) (`macos-26`, Xcode `26.6`, Tier 1 `14s` + Tier 2 `1m56s` + Tier 3 `4m21s` — full 5-module `swift test` incl. `RhythmBackup`, XcodeGen 3-config isolation, `Debug`/`BetaSynthetic` builds, `audit_copy_and_release.sh` `ZERO_LEAKS` in Release).
- **Codemagic `ios-pr-check` & `ios-screenshots`:** `ios-pr-check` PASS on PR `#128` (`02242b9` → `c976d8b`); R10 `ios-screenshots` (`6b0f20c2`/`6b0f2630`) AX5 + VisualQA + Reduce Motion/Night tours PASS (fresh manual Codemagic trigger `BLOCKED — no CODEMAGIC_API_TOKEN in devbox`).

## Next Single Mission

- **If Apple Developer approval is not ready yet (optional P1 CI cleanup):**
  `Account C — Fix the P1 false-pass bug in scripts/ci/cm_pr_failure_comment.sh (docs/TECH_DEBT.md) and add regression tests in scripts/ci/test-release-tools.py.`
- **Once Apple Developer approval + 7 GitHub Secrets are ready:**
  `Account C — Tag v1.0.0-beta.1 via ./scripts/release.sh and prepare Build #1 TestFlight upload verification.`

## Do not touch

`legacy-web/**`, signing secrets, raw art (it stays on `art/build1-raw` / iCloud, never on `main`), or SQLite schema DDL (`SQLite v3` frozen; zero DDL).
