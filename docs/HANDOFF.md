# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **Site Guide:** [`site/README.md`](../site/README.md) | **Calm UX Audit:** [`docs/design/2026-11-28-calm-ux-audit-and-decisions.md`](design/2026-11-28-calm-ux-audit-and-decisions.md)

- **Handoff Timestamp (UTC):** `2026-11-28T16:28:00Z`
- **Outgoing Account / Environment:** `Account: C` · Branch `feat/site-landing-b` (`site: new landing page (design B — Dan i noć)`) · Linux Ubuntu 24.04 devbox
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Apple Developer Enrollment & Build #1 Target:** Paid, **waiting on Apple approval** (submitted `< 7` days ago; contact Apple Developer Support if still pending around `4 Dec 2026`). **Build #1 target:** `Apple approval + ~5 days` (via GitHub macOS-only pipeline after the `~1 Dec` reset; accepted risk — re-plan if quota ever blocks a hotfix).
- **Verified Baseline:** `main` (`#71` PR-B `2e4449f`) + open PR `#72` (`feat/home-compact-live-strip`, `Account: A`, zero file overlap on `site/`) + this PR (`feat/site-landing-b`, `Account: C`, zero Swift changes).

## Completed in Current Session (`Account: C` — `feat/site-landing-b`)

1. **New `maliritam.com` Landing Page — Design B ("Dan i noć") ([`site/index.html`](../site/index.html), [`site/assets/site.css`](../site/assets/site.css)):**
   - Slim borderless home header (`40×40` Day/Night gouache hedgehog + `"Mali Ritam"`, `SR` | `EN` pill switch with `>= 44 px` tap targets and `--elevated` active fill in both Day & Night).
   - Centered hero with H1, one supporting line, disabled-styled `App Store · uskoro` / `App Store · coming soon` `<span>` (`aria-disabled="true"`) with inline Apple `<svg>`, two overlapping rotated `.phone` frames (Day `-4°` back-left, Night `+3°` front-right, `+5%` larger), and `"Danju svetlo. Noću tamno i tiho."` / `"Bright by day. Dark and quiet at night."` caption.
   - 3-screenshot showcase (`Beležite jednim prstom`, `Vidite ritam dana`, `Sve ostaje kod vas` / EN equivalents) with neutral `.phone-placeholder` frames ready for the 5 synthetic captures in `site/assets/screens/` (planned with Settings -> Backup & privacy for label 3 and bilingual `.l-sr` / `.l-en` `<img>` `alt` text).
   - 30-second demo video section built inside an HTML comment block (disabled until `/assets/demo/` exists; [`site/_headers`](../site/_headers) left untouched with `media-src 'none'`); pilot quotes left as HTML comment only; **maker note omitted per Product Owner decision**.
   - Native zero-JS `<details><summary>` FAQ (`Pitanja` / `Questions` — 4 items, confirming `"Mali Ritam 1.0 je besplatan."` / `"Little Rhythm 1.0 is free."`) and split desktop / stacked mobile footer keeping the exact links, full non-medical sentence, and copyright line.
   - Preserved all 20 WCAG AA Day/Night CSS tokens and all styles used by untouched subpages (`privacy/`, `terms/`, `feedback/`, `404.html`).
2. **Docs & Changelog Sync ([`site/README.md`](../site/README.md), [`ios/CHANGELOG.md`](../ios/CHANGELOG.md)):**
   - Updated the `/` route description and 5-screenshot / CTA / demo-video editing notes in [`site/README.md`](../site/README.md), and appended one entry under `## [Unreleased]` in [`ios/CHANGELOG.md`](../ios/CHANGELOG.md).

## Latest Verification Evidence

- **`python3 scripts/check-site.py`:** PASS (`5` HTML pages, `3/3` `PublicSiteLinks` routes, `4/4` legal pack blocks exact-matched, `20/20` Day/Night WCAG AA pairs, strict `_headers`, zero JS / zero CDN / zero forbidden words).
- **`./scripts/check.sh --base origin/main`:** Verified `exit 0` (`lint-copy.py`, `check-docs-drift.py`, `63/63` hook tests, `check-site.py`; zero Swift changes — macOS/Xcode checks labeled `BLOCKED (no Mac — iPad/iPhone only)`).
- **Headless Chrome Visual & Responsive QA:** Verified all 12 landing-page states (`390 px`, `820 px`, `1280 px` × Light/Dark × SR/`#en`), expanded FAQ state, and untouched `privacy/` & `404.html` subpages with zero horizontal overflow and all interactive tap targets `>= 44 px`.
- **Remaining Follow-Ups for `maliritam.com`:** Drop the 5 synthetic 6.9" screenshots (scaled to `600 px` wide) into `site/assets/screens/` once captured, and enable the commented-out 30-second demo video + `media-src 'self'` in `site/_headers` when ready.

## Remaining Pre-Wave-1 Queue (`Founder Decision #13` + `#14`)

1. **Review / merge open PR `#72` (`Account: A` — `feat/home-compact-live-strip`, PR-C)** and merge this PR (`feat/site-landing-b`) after Product Owner approval (note: both touch `ios/CHANGELOG.md` and `docs/HANDOFF.md`; rebase whichever merges second).
2. **PR-D (`Account A`) — `calm-copy-and-stale-hero`** & **PR-E (`Account A`) — `zapisi-filter-peek`** (may fold into PR-D).
3. **Pre-Pilot Queue (`#2`–`#5`):** Calm backup nudge + welcome warning (`Account A`), MetricKit crash signature (`Account B/A`), pilot kit + TestFlight metadata in `docs/pilot/` (`Account C`), privacy-page support-inbox fix (`Account C`).

## Single Recommended Next Mission

- **Next Chat (`Account: C` — Independent Review / Merge of PR `#72` & `feat/site-landing-b`, OR `Account: A` — PR-D `calm-copy-and-stale-hero`):** Review and merge PR `#72` (`CALM-UX-003`) once approved, then proceed to PR-D (`calm-copy-and-stale-hero`).

## Do-Not-Touch / Warnings for Next Agent

- **Light Freeze (`Founder Decision #13` + `#14`):** Only pilot-blocker fixes and approved Pre-Pilot / UX polish PRs; defer **Ritam Concept C** (`Founder Decision #15`), file splits, CloudKit spike + ADR, Pro, AI, and Stage B legal/EU items until after the pilot.
- **Zero SQLite DDL Changes:** `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2` remain untouched through TestFlight Build #1.
- **No MacBook Available & Quarantine Intact:** Never ask the Product Owner for local Mac/Xcode commands, never touch `legacy-web/`, and never re-ask decided rows `1`–`15` in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
