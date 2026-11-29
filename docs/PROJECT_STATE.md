# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> One screen, current facts only. **Never copy changing numbers (test counts, key counts, file counts, line counts) into this file** — run `./scripts/check.sh` and `python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py ios` instead. History lives in [`ios/CHANGELOG.md`](../ios/CHANGELOG.md), [`TASK_BOARD.md`](TASK_BOARD.md) and git log.
>
> **Human compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) · **Baton:** [`HANDOFF.md`](HANDOFF.md) · **PR & lock board:** [`TASK_BOARD.md`](TASK_BOARD.md) · **Founder calls:** [`FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) · **ADRs:** [`ios/DECISIONS.md`](../ios/DECISIONS.md) · **Debt:** [`TECH_DEBT.md`](TECH_DEBT.md)

- **Last updated (UTC):** `2026-11-29`
- **Release target:** `v1.0.0` → TestFlight **Build #1** (target: Apple approval + ~5 days) → founder iPhone 3–5 nights → **Wave 1** (5 close moms) → pediatrician skim of `Nauka` → **Wave 2** (10–15 moms, January) → App Store in Serbia/Balkans first. US/UK/EU/CH debut waits for `v1.1`.
- **Freeze:** Light freeze before the pilot (`Founder Decision #13`); 3 a.m. Calm UX polish allowed (`Founder Decision #14`).
- **Build #1 contains:** `ADR-024`–`ADR-027` (Calm Premium v3, Tactile Craft v4, 3 a.m. Forgiveness, Signature WOW), SQLite schema `v3`, zero DDL changes since `v3`.
- **Later, design-only:** `v1.1` (CloudKit partner sharing, `Mali Ritam Pro`, Ritam Concept C — `Founder Decision #15`); `v1.2.0` AI companion (`ADR-028`) changes nothing in `v1.0`/`v1.1`.

## Now

1. **Five-of-Five Pre-Pilot Roadmap (`docs/plans/2026-11-29-five-of-five-roadmap.md`):** Running `S1` (governance & decisions `D1`–`D5`) -> `S2` (required Codemagic PR check) -> `S3`–`S8` before TestFlight Build #1 (`CALM-UX-004` `#80` merged).
2. **Pre-pilot queue (`Founder Decision #13`, items #2–#5 + Roadmap `S3`–`S7`):** no silent in-memory fallback (`S3`), `ADR-029` device backup inclusion (`S4`), calm backup nudge + welcome warning (`S5`), MetricKit + OSLog diagnostics (`S6`), release traceability & App Manager key (`S7`), pilot kit + privacy support inbox.
3. **Build #1:** after Apple approval and `S8` pilot-readiness gate, iPad Safari setup per [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1 (App Name, Bundle IDs/App Group, 7 GitHub Secrets, `site/` deploy) → run `.github/workflows/testflight-upload.yml`.

## Blockers

- **Apple Developer Program** (`$99/yr`, Individual): paid, waiting on Apple approval. Contact Apple Developer Support if still pending around `4 Dec 2026`.
- **GitHub Actions minutes:** `$0` spending limit until ~`1 Dec 2026`; PR checks may fail to start (billing, not a test failure). Simulator previews via `codemagic.yaml`.
- **Hardware:** iPad + iPhone only (no Mac). Mac-only checks are `BLOCKED (no Mac — iPad/iPhone only)`; never ask the Product Owner to run Mac commands.

## Toolchain & governance

- Swift 6 language mode, `SWIFT_STRICT_CONCURRENCY = complete`, iOS 17.0+, Xcode `26.6` on `macos-26`, XcodeGen (`ios/project.yml` is the source of truth), Linux Swift `6.3.2` devbox via `./scripts/setup-linux-swift.sh` (also sets `core.hooksPath .githooks`).
- CI: Tier 1–2 (Linux) automatic; Tier 3–4 (macOS) manual `workflow_dispatch` only — Codemagic required PR check wired in `S2` (`Founder Decision #16`); see [`TECH_DEBT.md`](TECH_DEBT.md).
- `main` ruleset `Protect main (Solo GitHub Flow)` (id `27902161`): PR required, squash only, linear history, no force push; `Founder Decision #16`: docs/site-only PRs may be admin-merged after approval, while Swift/Xcode PRs require Codemagic green with zero bypass.
- Safety tag: `v0.9.0-pre-audit` (`9b9c5ac`). First release tag will be Build #1.
- Invariants: see [`AGENTS.md`](../AGENTS.md) (privacy, `ADR-029` database protection, widget boundary, logging, copy, D4 data-safety checklist) — not repeated here.
