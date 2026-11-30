# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> One screen, current facts only. **Never copy changing numbers (test counts, key counts, file counts, line counts) into this file** — run `./scripts/check.sh` and `python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py ios` instead. History lives in [`ios/CHANGELOG.md`](../ios/CHANGELOG.md), [`TASK_BOARD.md`](TASK_BOARD.md) and git log.
>
> **Human compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) · **Baton:** [`HANDOFF.md`](HANDOFF.md) · **PR & lock board:** [`TASK_BOARD.md`](TASK_BOARD.md) · **Founder calls:** [`FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) · **ADRs:** [`ios/DECISIONS.md`](../ios/DECISIONS.md) · **Debt:** [`TECH_DEBT.md`](TECH_DEBT.md)

- **Last updated (UTC):** `2026-11-30`
- **Release target:** `v1.0.0` → TestFlight **Build #1** (target: Apple approval + ~5 days) → founder iPhone 3–5 nights → **Wave 1** (5 close moms) → pediatrician skim of `Nauka` → **Wave 2** (10–15 moms, January) → App Store in Serbia/Balkans first. US/UK/EU/CH debut waits for `v1.1`.
- **Freeze:** Light freeze (`Founder Decision #13`) is **lifted for design only** by `Founder Decision #22` / `ADR-034`: the **Build #1 Premium Redesign** (sessions R0–R10 in [`plans/2026-11-29-build1-premium-redesign-sessions.md`](plans/2026-11-29-build1-premium-redesign-sessions.md), spec [`design/2026-11-29-build1-premium-redesign-spec.md`](design/2026-11-29-build1-premium-redesign-spec.md)) ships inside Build #1 (≤ ~2-week slip). DB/backup/privacy code stays frozen (SQLite v3, zero DDL).
- **Build #1 contains:** `ADR-024`–`ADR-027` + `ADR-031` Pastel skin (softened Day pastel tokens with `#216052` retired, Night v3 `#101413` + `#E4E6E1` + dusty accents, night `"Hranjenje"`/`"Završi san"` contrast fix, calm copy + one age format), SQLite schema `v3`, zero DDL changes since `v3`.
- **Product vision (`Founder Decision #16`, `ADR-029`, refined by `ADR-031`):** *Understand* (Home numbers only + cited age ranges behind `"Zašto?"` + passive "when next?" line) waits for pediatrician sign-off before Wave 2 / post-pilot; AI companion (`v1.2`) is a separate subscription. See [`design/2026-11-29-product-vision-and-gap-analysis.md`](design/2026-11-29-product-vision-and-gap-analysis.md).
- **Delight & feel (`Founder Decision #17` & `#19`, `ADR-030` & `ADR-031`; `#18` reserved):** Pastel skin ships in Build #1 (5-mom check = sanity check); post-pilot adds static-ring `Noćni mir`, guardrailed sleep record (`<= 1 / 14 d`, `>= +30 min`, daylight, off switch), `Uspomene` + monthly photos, weekly card, and hedgehog on widgets/StandBy/Live Activities. See [`design/2026-11-29-delight-and-visual-direction.md`](design/2026-11-29-delight-and-visual-direction.md) and [`design/2026-11-29-feel-spec-gap-audit.md`](design/2026-11-29-feel-spec-gap-audit.md).
- **Later, design-only:** `v1.1` (CloudKit partner sharing, `Mali Ritam Pro`, Ritam Concept C — `Founder Decision #15`); `v1.2.0` AI companion (`ADR-028`, `ADR-029`) changes nothing in `v1.0`/`v1.1`.

## Now

0. **Build #1 Premium Redesign (`FD #22`, `ADR-034`):** R0 (`#94`), R1 (`#95`) and **R2** (`#98`, motion tokens + 6 haptic patterns + purr) done; **R4 batch 1** (stills + icons; [`design/mascot/build1/`](../design/mascot/build1/README.md)) processed and waiting for founder visual approval. Still open: R4 happy eyes must be regenerated, and R4b waits for the video redo. Next code session **R3** (Live Activity 8-hour rule). Order: **R3** → S4 → R5 → R4b (when the founder's art is ready) → R6 → R7 → R8 → R9 → S5 → S6 → S7 → R10 → S8. One code session at a time; review by a fresh-context sub-agent of the authoring chat (plan Rules). Founder tracker: https://claude.ai/artifact/GDREWqM7gdKber8LQq4YEg
1. **Five-of-Five Pre-Pilot Roadmap (`docs/plans/2026-11-29-five-of-five-roadmap.md`):** `S1` (`#82`), `S2` (`#90`, required Codemagic `Mali Ritam — iOS PR Check`), and `S3` (`#93`, no silent in-memory fallback) complete -> next roadmap item `S4` (after R2–R3) -> `S5`–`S8` before TestFlight Build #1.
2. **Pre-pilot queue (`Founder Decision #13`, items #2–#5 + Roadmap `S4`–`S7`):** `ADR-032` device backup inclusion (`S4`), calm backup nudge + welcome warning (`S5`), MetricKit + OSLog diagnostics (`S6`), release traceability & App Manager key (`S7`), pilot kit + privacy support inbox.
3. **Build #1:** after Apple approval and `S8` pilot-readiness gate, iPad Safari setup per [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1 (App Name, Bundle IDs/App Group, 7 GitHub Secrets, `site/` deploy) → run `.github/workflows/testflight-upload.yml`.

## Blockers

- **Apple Developer Program** (`$99/yr`, Individual): paid, waiting on Apple approval. Contact Apple Developer Support if still pending around `4 Dec 2026`.
- **GitHub Actions minutes:** `$0` spending limit until ~`1 Dec 2026`; PR checks may fail to start (billing, not a test failure). Automatic Swift PR checks & simulator previews run via `codemagic.yaml`.
- **Hardware:** iPad + iPhone only (no Mac). Mac-only checks are `BLOCKED (no Mac — iPad/iPhone only)`; never ask the Product Owner to run Mac commands.

## Toolchain & governance

- Swift 6 language mode, `SWIFT_STRICT_CONCURRENCY = complete`, iOS 17.0+, Xcode `26.6` on `macos-26`, XcodeGen (`ios/project.yml` is the source of truth), Linux Swift `6.3.2` devbox via `./scripts/setup-linux-swift.sh` (also sets `core.hooksPath .githooks`).
- CI: Codemagic `Mali Ritam — iOS PR Check` (`ios-pr-check`) starts automatically on every push to a PR into `main` (GitHub webhook, verified 30 Nov on `#99`/`#98`; required in `Protect main` per `Founder Decision #20`, fast-pass on docs/site-only diffs). It downloads the Metal Toolchain (`#99`) and, on failure, posts the failing step's errors as a PR comment (`scripts/ci/cm_pr_failure_comment.sh`, secure `LR_GITHUB_TOKEN` in Codemagic group `github`). Queue waits of 20–30 min are normal. GitHub Tier 1–2 (Linux) automatic when billing allows; Tier 4 / Codemagic `ios-screenshots` manual; see [`TECH_DEBT.md`](TECH_DEBT.md).
- `main` ruleset `Protect main (Solo GitHub Flow)` (id `27902161`): PR required, squash only, linear history, no force push, `Mali Ritam — iOS PR Check` required; `Founder Decision #20`: docs/site-only PRs may be admin-merged after approval, while Swift/Xcode PRs require Codemagic green with zero bypass.
- Safety tag: `v0.9.0-pre-audit` (`9b9c5ac`). First release tag will be Build #1.
- Invariants: see [`AGENTS.md`](../AGENTS.md) (privacy, `ADR-032` database protection, widget boundary, logging, copy, D4 data-safety checklist) — not repeated here.
