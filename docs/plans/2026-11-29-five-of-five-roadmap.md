# Five-of-Five Roadmap (Architecture Audit Follow-Up)

> **Status:** Approved by the Product Owner on 2026-11-29. Each session below is a pre-approved single-goal plan: an agent may execute its section without a fresh `/plan` approval **unless it must change scope, touch files outside its list, or change an invariant** — then stop and ask.
> **Source:** read-only architecture audit, 2026-11-29 (scores 1–5 per area, below).
> **Rules that still apply:** `AGENTS.md` (one goal per chat, `check.sh` before completion, BLOCKED labelling, no Mac asks), `docs/FOUNDER_DECISIONS.md`.

## How to run a session (Product Owner)

1. Open a new chat in the named account.
2. Paste the session's one-line kickoff (bottom of each section).
3. Approve the PR in chat when the agent reports it ready. The agent merges, updates this file's **Progress** table, and prints the next kickoff.

The only things you ever do by hand are marked **🧑 Founder (iPad Safari)**.

## Decisions recorded by this plan (2026-11-29)

| # | Decision | Recorded in (Session S1) |
|---|---|---|
| D1 | Include the primary SQLite DB in iOS device/iCloud backup; keep `FileProtectionType.complete`; keep the calm encrypted-export reminder. Amends `ADR-004`. | New `ADR-032` *(originally slotted `ADR-029` before `#84`–`#86`)* |
| D2 | Codemagic runs an automatic compile + full core test check on every PR. It is **required** for any PR touching `*.swift`, `ios/project.yml`, `ios/Config/`, or `Package.swift`; no bypass when Codemagic minutes run out (Swift PRs wait). Docs/site-only PRs may still be admin-merged by agents. | `Founder Decision #20` *(originally slotted `#16` before `#84`–`#86`)* + `AGENTS.md` |
| D3 | `ADR-028` stays **Approved** as future direction, with an explicit note: v1.0/v1.1 invariants (zero outbound network, `Data Not Collected`) win until a v1.2 ADR supersedes them. | Note appended to `ADR-028` |
| D4 | Data-layer PRs (storage, migrations, backup/restore, intent spool) keep AI independent review **plus** a mandatory written data-safety checklist; the Product Owner approves in chat. | `.agents/skills/independent-review/` + `AGENTS.md` |
| D5 | TestFlight App Store Connect API key is downgraded from Admin to **App Manager**. Amends `ADR-022`. | `ADR-022` amendment note |

## Target scorecard (what "5/5" means here)

| Area | Audit | 5/5 definition of done | Sessions |
|---|---|---|---|
| 1 Architecture | 4 | No silent in-memory fallback; store open/migration off the main actor; no Swift file > 400 lines; app layer has a unit test target | S3, L1, L2, L3 |
| 2 Testing & CI | 3 | Every Swift PR compiled + full core tests (incl. `RhythmBackup`) automatically; required check; least-privilege signing; coverage reported | S2, S7, L6 |
| 3 Docs | 3 | No duplicate docs; zero known drift; one decision per ADR (index for mega-ADRs); threat model covers backups, widget, lock screen, share/export | S1, L4 |
| 4 Logging & diagnostics | 2 | MetricKit crash/hang payloads persisted; shareable bundle includes the app's own last-24 h logs (private values redacted); core logs key storage/migration/timer events | S6 |
| 5 Versioning & releases | 3 | Every TestFlight build maps to a commit (`build/N` tag + SHA in summary); `v1.0.0-beta.N` tags; changelog cut per release | S7 |
| 6 Planning & process | 3 | Pilot feedback + debt tracked as GitHub Issues with milestones; `TASK_BOARD.md` points at them | L5 |
| 7 AI governance | 3 | Guard hooks fire in every agent tool (Antigravity, Claude Code, Codex); merge rule D2 enforced by ruleset; data-safety checklist D4; rules free of drift | S1, S2 |
| 8 Privacy & App Store | 4 | Device backup decision D1 shipped + privacy copy updated; backup reminder; support inbox fixed; restore round-trip verified on a real iPhone | S4, S5, S8 |

## Progress

| Session | Account | Status | PR |
|---|---|---|---|
| S1 Governance & decisions | C | ✅ Done | #82 |
| S2 Codemagic required PR check | C | ✅ Done | #90 |
| S3 No silent in-memory fallback | B | ✅ Done | #93 |
| S4 Device backup inclusion (`ADR-032`) | B | ✅ Done | #103 |
| S5 Calm backup reminder & welcome line | A | ✅ Done | #121 |
| S6 Pilot diagnostics (MetricKit + logs) | B | ✅ Done | #124 |
| S7 Release traceability & App Manager key | C | ✅ Done | #126 |
| S8 Pilot-readiness gate → Build #1 (after R10 of the [Build #1 redesign plan](2026-11-29-build1-premium-redesign-sessions.md)) | C | In review (`docs/pilot/READINESS.md`, `FOUNDER_IPHONE_SCRIPT.md`, `PILOT_KIT.md`, `1.0.0-beta.1` changelog cut; tag & TestFlight wait on Apple approval + secrets) | *(PR pending)* |
| L1–L6 | mixed | After Wave 1 | — |

---

## Before the pilot (in this order)

### S1 — Governance & decisions (Account C · docs/config only)

**Goal:** Record D1–D5 and close AI-governance gaps so later sessions run safely.

- Add `ADR-032` (device backup inclusion, supersedes the backup-exclusion half of `ADR-004`; file protection unchanged; shifted from `ADR-029` after `#84`–`#86`).
- Add `Founder Decision #20` (D2 merge rule; shifted from `#16` after `#84`–`#86`) to `docs/FOUNDER_DECISIONS.md`; update the "Zero Manual Chores" bullet in `AGENTS.md` to match.
- Append the D3 note to `ADR-028` and the D5 amendment to `ADR-022` (no rewrite of history).
- Add a "Data-safety checklist" to `.agents/skills/independent-review/` (migration up-test from the frozen fixture, rollback test, restore round-trip, file protection + backup flags asserted, no writes into memory on error) and reference it from `AGENTS.md`.
- Fix drift: `AGENTS.md` invariant #4 → `Dnevna nega` (internal enum unchanged); `AGENTS.md` invariant #2 → reflect `ADR-032` (DB stays in private Application Support, `.complete`, never in the App Group); `ios/CHANGELOG.md` "3-step onboarding" line; `README.md` `docs/` description.
- Make guard hooks tool-agnostic: add `CLAUDE.md` (one line: "Read AGENTS.md"), `.claude/settings.json` wiring `scripts/hooks/guard-paths.py` (PreToolUse) and `stop-handoff.py` (Stop); make `scripts/setup-linux-swift.sh` set `git config core.hooksPath .githooks`.
- Teach `scripts/check-docs-drift.py` the two drift cases above so they can't return.
- Commit this roadmap file if it isn't on `main` yet.

**Done when:** `./scripts/check.sh` passes, `scripts/hooks/test-hooks.py` covers the Claude hook config, and the Progress table is updated.
**Kickoff:** `Account C — Run Session S1 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S2 — Codemagic required PR check (Account C · CI only)

**Goal:** Every PR that touches Swift gets compiled and fully tested automatically, without using GitHub Actions minutes.

- Add a `ios-pr-check` workflow to `codemagic.yaml`, triggered on pull requests to `main`: XcodeGen → `xcodebuild build` Debug + Release (`generic/platform=iOS Simulator`, `CODE_SIGNING_ALLOWED=NO`) → `swift test --parallel` for all 5 modules incl. `RhythmBackup` → SwiftLint strict on changed files → `ios/scripts/audit_copy_and_release.sh`. Skip (report success) on docs/site-only diffs so the required check never hangs. Cancel superseded builds; cache SwiftPM.
- Keep the existing screenshot workflow manual.
- Document in `ios/docs/05-…` and `TECH_DEBT.md` (close the "No automatic iOS app compile" item when green).
- **🧑 Founder (iPad Safari, once):** connect the Codemagic GitHub app to the repo. The agent then adds the Codemagic check as **required** in the `Protect main` ruleset, or gives you a 3-tap Safari path if the token can't.

**Done when:** a test PR shows a green Codemagic check, and a deliberately broken Swift change (on a throwaway branch, never merged) shows red.
**Kickoff:** `Account C — Run Session S2 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S3 — No silent in-memory fallback (Account B · data safety)

**Goal:** If the database can't open for any reason other than "phone locked", the parent is told clearly and nothing is saved into memory that would vanish.

- `ios/LittleRhythmApp/State/AppStore+IntentSpool.swift`: replace the non-lock-error branch of `buildPersistentOrDeferredStore()` with a `storageUnavailable` state (keep the locked/deferred path, but block capture until it reconnects).
- New small view (e.g. `Views/StorageUnavailableView.swift`, ≤ 300 lines): calm bilingual copy, "Try again", and "Share diagnostics" (zero-PII bundle). No capture, no Undo, no live timers while in this state.
- Make `EventService`/`AppStore` capture paths refuse writes when not connected to disk (defence in depth); add a core `@Test` for the error classification (`PendingIntentDispatcher.isDatabaseLockOrAccessError`) and a UI test scenario (`UITestScenarioSeeder`) that forces the state.
- `DiagnosticsManager.swift`: stop reporting `schema_version: 3` when the query fails — report `unknown`.
- Copy keys through `Localizable.xcstrings` + `lint-copy.py`; flag for proofreader.
- Apply the D4 data-safety checklist in the independent review.

**Done when:** core tests + `check.sh` pass; Codemagic compile + UI scenario green.
**Kickoff:** `Account B — Run Session S3 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S4 — Device backup inclusion, `ADR-032` (Account B · data safety)

**Goal:** A parent who moves to a new iPhone via iCloud/Finder backup keeps their history.

- `SQLiteEventStore+Connection.swift` and the default `excludeFromBackup` arguments: include the primary DB plus `-wal`/`-shm` in backup; keep `FileProtectionType.complete`, `0o700`, WAL and `synchronous = FULL`. On launch, clear the old `isExcludedFromBackup` flag on existing installs (idempotent).
- Keep **excluded**: pre-migration snapshots, temp CSV/visual exports, the intent spool, and widget projection (decide each explicitly in `ADR-032`).
- Restore safety: after restoring onto a new device, the boot-session id changes. Confirm the `ADR-021` reboot fallback turns any running timer into a safe state; add a `@Test`.
- Update `lint-copy.py` / `audit_copy_and_release.sh` / CLI harness assertions that currently require exclusion; update `ios/PRIVACY_AND_APP_STORE_PACK.md`, `ios/THREAT_MODEL.md`, and `site/` privacy text ("your entries are included in your own encrypted iPhone backup; we never see them"). The label stays `Data Not Collected`.
- Apply the D4 checklist.

**Done when:** tests assert backup flags per file; `check.sh` + Codemagic green; changelog line added.
**Kickoff:** `Account B — Run Session S4 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S5 — Calm backup reminder & welcome line (Account A · UI)

**Goal:** `Founder Decision #13` item #2, rewritten for `ADR-032`: one calm first-launch line saying data lives only on this iPhone and its own backup, plus a gentle, dismissible reminder to make an encrypted export (daytime only, never 21:00–07:00, no guilt, no streaks).

- Reuse the existing "Last backup" indicator (`ADR-020`) and the `ReviewPromptEligibility`-style pure eligibility function pattern (with `@Test`).
- Follow `.agents/skills/premium-ui/SKILL.md`; AX5 + VoiceOver; bilingual keys flagged for proofreader.

**Kickoff:** `Account A — Run Session S5 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S6 — Pilot diagnostics (Account B · logging)

**Goal:** When a pilot mom says "my timer vanished", she can tap one button and you receive something useful, still with zero personal data.

- `DiagnosticsManager.swift`: persist each `MXDiagnosticPayload.jsonRepresentation()` (crash, hang, CPU, disk) to a private, backup-excluded `Diagnostics/` folder (cap: last 10 files / 2 MB, `.complete` protection).
- Add a log excerpt: `OSLogStore(scope: .currentProcessIdentifier)` filtered to subsystem `com.kljaja.littlerhythm`, last 24 h, max ~500 lines. Private values stay `<private>`.
- Add a few core log points (open/migrate/snapshot/restore/spool replay/timer stop) via a core `Logger` guarded by `#if canImport(OSLog)` so Linux still builds; all dynamic values `.private`, no names or notes.
- Feedback/diagnostics sheet: preview before sharing (existing pattern), share via the system share sheet only (no network).
- Tests: payload rotation/cap as pure functions on Linux; `lint-copy.py` rule that no new `privacy: .public` interpolation of non-constant values appears.

**Kickoff:** `Account B — Run Session S6 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S7 — Release traceability & App Manager key (Account C · CI/docs)

**Goal:** Every TestFlight build can be traced to its exact commit, and CI signs with least privilege.

- `.github/workflows/testflight-upload.yml`: after upload, create and push an annotated tag `build/<N>` on the built SHA (needs `contents: write` for that job only) and print version/build/SHA in the step summary. Also allow building from a `v*` tag.
- `scripts/release.sh` + `ios/GITHUB_STANDARD.md`: document `v1.0.0-beta.N` → TestFlight, and cutting `[Unreleased]` into a dated section at each beta.
- `ios/QA_DEVICE_RUNBOOK.md` §1.3: App Manager key instead of Admin (D5).
- **🧑 Founder (iPad Safari, during Build #1 setup you already do):** create the App Manager key and set `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY_BASE64`; revoke the Admin key if one exists.
- Stale `preview-*` tags: list them and ask before deleting (deleting tags can't be undone).

**Kickoff:** `Account C — Run Session S7 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

### S8 — Pilot-readiness gate → Build #1 (Account C · verification, no feature code)

**Goal:** One checklist proves the build is safe for 5 moms.

- Run Codemagic full Tier 3 + Tier 4 (UI tests, accessibility audit, screenshots) on `main`; link the results.
- Write `docs/pilot/READINESS.md`: each pre-pilot item S1–S7 with PR link; open items marked BLOCKED with the reason.
- Founder iPhone test script (≤ 15 min, written for one thumb at night): log feed/sleep/diaper → lock phone → stop timer from Live Activity → unlock → export encrypted backup → erase all data → restore → verify entries → share diagnostics.
- Tag `v1.0.0-beta.1`, then run the TestFlight workflow (once Apple approval and secrets exist).

**Kickoff:** `Account C — Run Session S8 of docs/plans/2026-11-29-five-of-five-roadmap.md.`

---

## After Wave 1 (to finish 5/5; before schema v4 / v1.1)

- **L1 (B) Store open off the main actor:** make `SQLiteEventStore` open and migrate asynchronously behind a launch placeholder; add a large-fixture migration timing test. Required before any v4 migration ships.
- **L2 (A+B, 2 sessions) Split `AppStore.swift`** into per-feature stores (feed, sleep, backup/import, care, diagnostics) and add a `LittleRhythmAppTests` unit test target in `ios/project.yml` (run by Codemagic).
- **L3 (A, B) File budgets:** split `UtilitySheets.swift`, `CareTherapyViews.swift`, `BackupImportSheets.swift` (A) and `Models.swift`, `EventService.swift`, the importers (B) to ≤ 400 lines; then flip CI to `check.sh --all`.
- **L4 (C) Docs consolidation:** merge `ios/HANDOFF_RESUME.md` → `docs/HANDOFF.md` and `ios/AUDIT.md` → `docs/AUDIT_BASELINE.md`; add a one-decision-per-line ADR index for ADR-022/026/027/028; expand `ios/THREAT_MODEL.md` (STRIDE: backup file, iCloud backup, widget projection, lock-screen intents, share/export, diagnostics bundle); add a README "first hour for a new contributor/agent" section.
- **L5 (C) Planning in GitHub:** labels (`pilot`, `data-safety`, `debt`, `copy`), milestones (`Wave 1`, `Wave 2`, `v1.0`, `v1.1`); move `TECH_DEBT.md` open items to issues; `TASK_BOARD.md` links issues; PR template asks for `Closes #`.
- **L6 (C) Coverage:** `swift test --enable-code-coverage` on Codemagic with a per-module summary in the PR (report only, no gate, at first).
