# Mali Ritam / Little Rhythm — Project State (AI Tactical Snapshot)

> One screen, current facts only. **Never copy changing numbers (test counts, key counts, file counts, line counts) into this file** — run `./scripts/check.sh` and `python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py ios` instead. History lives in [`ios/CHANGELOG.md`](../ios/CHANGELOG.md), [`TASK_BOARD.md`](TASK_BOARD.md) and git log.
>
> **Human compass (Serbian):** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) · **Baton:** [`HANDOFF.md`](HANDOFF.md) · **PR & lock board:** [`TASK_BOARD.md`](TASK_BOARD.md) · **Founder calls:** [`FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) · **ADRs:** [`ios/DECISIONS.md`](../ios/DECISIONS.md) · **Debt:** [`TECH_DEBT.md`](TECH_DEBT.md)

- **Last updated (UTC):** `2026-11-29`
- **Release target:** `v1.0.0` → TestFlight **Build #1** (target: Apple approval + ~5 days) → founder iPhone 3–5 nights → **Wave 1** (5 close moms) → pediatrician skim of `Nauka` → **Wave 2** (10–15 moms, January) → App Store in Serbia/Balkans first. US/UK/EU/CH debut waits for `v1.1`.
- **Freeze:** Light freeze before the pilot (`Founder Decision #13`); 3 a.m. Calm UX polish allowed (`Founder Decision #14`).
- **Build #1 contains:** `ADR-024`–`ADR-027` (Calm Premium v3, Tactile Craft v4, 3 a.m. Forgiveness, Signature WOW), SQLite schema `v3`, zero DDL changes since `v3`.
- **Product vision (`Founder Decision #16`, `ADR-029`):** the missing pillar is *Understand* (cited age-range reassurance + passive "when next?" line), specced post-pilot; AI companion becomes a separate subscription. See [`design/2026-11-29-product-vision-and-gap-analysis.md`](design/2026-11-29-product-vision-and-gap-analysis.md).
- **Delight & direction (`Founder Decision #17`, `ADR-030`):** Cute Pastel direction (validate with 5 moms), baby's firsts, weekly card, monthly photos (on-device), `Uspomene` tab, hedgehog moods; post-pilot. See [`design/2026-11-29-delight-and-visual-direction.md`](design/2026-11-29-delight-and-visual-direction.md).
- **Later, design-only:** `v1.1` (CloudKit partner sharing, `Mali Ritam Pro`, Ritam Concept C — `Founder Decision #15`); `v1.2.0` AI companion (`ADR-028`) changes nothing in `v1.0`/`v1.1`.

## Now

1. **Calm UX & Premium Polish wave (Account A):** `Founder Decision #14` (`PR-A` `#69`, `PR-B` `#71`, `PR-C` `#72`, `PR-D + PR-E` `CALM-UX-004`), feed-saved confirmation (`#77`), and Premium Polish Session 2 (`#78`) ready/landed; next: pre-pilot readiness queue (`#2`–`#5`) and any agreed post-review polish.
2. **Pre-pilot queue (`Founder Decision #13`, items #2–#5):** calm backup nudge + welcome warning (A), MetricKit crash signature in diagnostics (B/A), pilot kit + TestFlight metadata in `docs/pilot/` (C), privacy-page support-inbox fix (C).
3. **Build #1:** after Apple approval, iPad Safari setup per [`ios/QA_DEVICE_RUNBOOK.md`](../ios/QA_DEVICE_RUNBOOK.md) §1 (App Name, Bundle IDs/App Group, 7 GitHub Secrets, `site/` deploy) → run `.github/workflows/testflight-upload.yml`.

## Blockers

- **Apple Developer Program** (`$99/yr`, Individual): paid, waiting on Apple approval. Contact Apple Developer Support if still pending around `4 Dec 2026`.
- **GitHub Actions minutes:** `$0` spending limit until ~`1 Dec 2026`; PR checks may fail to start (billing, not a test failure). Simulator previews via `codemagic.yaml`.
- **Hardware:** iPad + iPhone only (no Mac). Mac-only checks are `BLOCKED (no Mac — iPad/iPhone only)`; never ask the Product Owner to run Mac commands.

## Toolchain & governance

- Swift 6 language mode, `SWIFT_STRICT_CONCURRENCY = complete`, iOS 17.0+, Xcode `26.6` on `macos-26`, XcodeGen (`ios/project.yml` is the source of truth), Linux Swift `6.3.2` devbox via `./scripts/setup-linux-swift.sh`.
- CI: Tier 1–2 (Linux) automatic; Tier 3–4 (macOS) manual `workflow_dispatch` only — see the CI gap in [`TECH_DEBT.md`](TECH_DEBT.md).
- `main` ruleset `Protect main (Solo GitHub Flow)` (id `27902161`): PR required, squash only, linear history, no force push; founder admin bypass authorized while Actions quota is exhausted.
- Safety tag: `v0.9.0-pre-audit` (`9b9c5ac`). First release tag will be Build #1.
- Invariants: see [`AGENTS.md`](../AGENTS.md) (privacy, database protection, widget boundary, logging, copy) — not repeated here.
