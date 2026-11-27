# Session Handoff (Single-Session Hard-Stop Checkpoint)

> **Human Compass:** [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md) | **Strategic State:** [`docs/PROJECT_STATE.md`](PROJECT_STATE.md) | **Task Board:** [`docs/TASK_BOARD.md`](TASK_BOARD.md) | **Founder Calls:** [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md) | **`ADR-027` WOW Spec:** [`docs/design/2026-11-27-wow-effect-and-versioning-spec.md`](design/2026-11-27-wow-effect-and-versioning-spec.md) | **`ADR-028` AI Spec:** [`docs/design/2026-11-27-calm-ai-companion-v120.md`](design/2026-11-27-calm-ai-companion-v120.md)

- **Handoff Timestamp (UTC):** `2026-11-27T11:48:00Z`
- **Outgoing Account / Environment:** `Account: C` (Governance / Architecture / Spec Brainstorm) · PR `#60` (`ADR-028`) · Linux Devbox (Antigravity)
- **Active Founder Hardware Mode:** **`iPad + iPhone Only` (MacBook is broken / unavailable — NEVER ask the Product Owner for local Mac/Xcode commands or cable installs)**
- **Verified `main` Baseline:** `#59` (`ce73d85`, `ADR-027` WOW Spec) + `#58` (`14e64d7`, `CRAFT-006`..`009` 3 a.m. Forgiveness Wave) — `135/135` Linux `@Test` cases across `23` suites, `401/401` bilingual keys, `46/46` CLI checks, `54/54` WCAG pairs, `SQLite v3` zero-DDL intact.

## Completed in Current Session (`ADR-028` — `v1.2.0` Anytime Log-Aware Calm AI Companion Blueprint · Zero Swift Edits)

1. **Interactive Brainstorm + Independent `research` Subagent Builder Check (`10/10` edge cases resolved) + 3 Product WOW Refinements:**
   - Wrote [`docs/design/2026-11-27-calm-ai-companion-v120.md`](design/2026-11-27-calm-ai-companion-v120.md) locking Approach A (`4` atomic PRs `COMP-120-1`..`4` in **`v1.2.0`**): unified 24/7 Anytime Calm Companion (24 offline pediatrician-signed `B2` cards + `0 ms` Hard-Stop Wall `FreeCore` forever with `0` outbound bytes; live Log-Aware AI + zero-beep voice transcription included at `€0` extra charge inside one-time Family-Shareable `Mali Ritam Pro` under `ProFeature.calmAICompanion`, `15/day · 100/mo` fair-use guardrail), white-noise-safe `AVAudioSession` (Apple on-device English speech + zero-retention Cloudflare Workers AI Whisper for Serbian `sr-Latn` Ekavica, deliberate manual `Pitaj` submit), `~175`-token anonymous context with 5-clue `recent_pattern` + own-baby `vs_7d_baseline` (`>= 4d` logged, Quiet Mode off), `0 ms` live Transparency Pill + `.sleeping`/`.reading` `MascotView` wait choreography (no unsafe streaming), contextual infant + acute maternal crisis (`0800 309 309`) Hard-Stop Wall, single stateless Cloudflare Worker + `DeviceGuardDO` Durable Object (App Attest + StoreKit 2 JWS incl. Family Sharing & `Sandbox` region-bypass + Gemini 2.5 Flash primary / automatic GPT-4.1-mini failover + `ALLOWED_REGIONS`/`KILL_SWITCH` + Mac-free GitHub Actions deploy), and transparent `v1.2.0` `"Data Not Linked to You"` Privacy Label split.
   - Appended **`ADR-028`** to [`ios/DECISIONS.md`](../ios/DECISIONS.md) (preserving `ADR-027` `#59` 100% intact) and **Row 12** to [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
   - Added complete **8-Block Engineering Specification Card (`FEAT-120-AI`)** + `ProFeature.calmAICompanion` + **9-Surface Privacy Vault Matrix** + Zero-PII `OSLog` rules to [`ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md`](../ios/docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md), and synced [`docs/PROJECT_STATE.md`](PROJECT_STATE.md), [`docs/TASK_BOARD.md`](TASK_BOARD.md), [`ios/GLAVNI_KOMPAS.md`](../ios/GLAVNI_KOMPAS.md), [`ios/CHANGELOG.md`](../ios/CHANGELOG.md), and this handoff.

## Latest Verification Evidence

- **Local Linux `./scripts/check.sh --base origin/main` + `python3 scripts/check-docs-drift.py --base origin/main`:** Verified `exit 0` (`135/135` core tests, `401/401` keys, `54/54` WCAG pairs, `0` Swift files touched, all markdown links valid).
- **`BLOCKED (no Mac — iPad/iPhone only)`:** Local Xcode / Simulator visual execution (scheduled via Codemagic video gate right after `WOW-001`..`004`).
- **`BLOCKED (needs TestFlight on iPhone)`:** Physical iPhone 3–5 night validation (Build #1 target ~8 December 2026).

## Single Recommended Next Mission

- **`Account: B -> A -> A -> C` (1 Autonomous Multi-Subagent Session, `Workspace: "inherit"`) — Implement `ADR-027` Pre-Build-#1 Signature WOW Wave (`WOW-001` → `WOW-004`, `SQLite v3` Zero-DDL):** Execute `WOW-001` (Core/Solar/ExportBuilder + `lint-copy.py` registration + UITest clock/tz flags), `WOW-002` (Zero-flash 3 a.m. Welcome + First-Log Settle + shared `RhythmRingRenderer` + Solar Twilight Rim), `WOW-003` (Transparent Sticker & Matte Postcard Export in `FamilyPostcardSheet`), and `WOW-004` (CLI Harness, XCUITests, Belgrade `03:17` `MotionTourUITests` & Docs Sync) sequentially with fresh read-only `research` `/independent-review` after each slice -> trigger Codemagic simulator video review on iPad -> cut **TestFlight Build #1 (~8 Dec)**. *(When ready to build `v1.2.0` after `v1.1.0` Pro ships, begin with `COMP-120-1` on `Account: B` using `docs/design/2026-11-27-calm-ai-companion-v120.md`.)*

## Do-Not-Touch / Warnings for Next Agent

- **Zero SQLite DDL Changes:** Keep `PRAGMA user_version = 3` and `JSONBackupCodec.schemaVersion = 2` untouched through TestFlight Build #1 (`ADR-028` is strictly staged for **`v1.2.0`**).
- **SwiftPM & Copy-Linter Boundary (`ADR-027`):** Keep `RitamExportModels` + `SolarEphemeris` in `RhythmDomain` and localized `RitamExportBuilder` in `RhythmContent` (registered in `scripts/lint-copy.py` & `ios/scripts/audit_copy_and_release.sh`; never scan `SolarEphemeris.swift` for Serbian `"sin"`).
- **No MacBook Available & Quarantine Intact:** Never ask the Product Owner for local Mac/Xcode commands, never touch `legacy-web/`, and never re-ask decided rows `1`–`12` in [`docs/FOUNDER_DECISIONS.md`](FOUNDER_DECISIONS.md).
