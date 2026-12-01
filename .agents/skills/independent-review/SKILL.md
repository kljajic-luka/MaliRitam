---
name: independent-review
description: Run a fresh-context independent code and safety review of a PR or branch diff (checking scope, red-to-green test proof, privacy/SQLite/copy invariants, and file-size budgets) without trusting the implementing agent's self-report.
---
# Independent Review Skill (`/independent-review`)

Use this skill in a **fresh conversation** or **read-only subagent** before merging any behavior-changing PR (especially SQLite, Backup, Privacy, Copy, or Release config).

## Inputs to Inspect

1. The stated task goal / acceptance criteria (or PR description).
2. The PR base and current head SHA. Check out the head in an isolated worktree, confirm it with `git rev-parse HEAD`, and read the full `git diff <base>...<head>` and its stat.
3. Fresh output of `./scripts/check.sh --base <base>` and check runs for the head under review. Confirm which revision CI built from its run details.

## Rerunnable Proof

1. State the key invariant the change must preserve. Name the observable outcome and the smallest command or synthetic scenario an independent reviewer can rerun. For covered caregiver flows, use [`verify-caregiver-journeys`](../verify-caregiver-journeys/SKILL.md).
2. Run the decisive check or inspect the artifact from the job that ran it. Record the **full tested commit SHA**, exact command or named test and artifact link, and **PASS**, **FAIL**, or **BLOCKED (reason)** with the observed outcome. Identify the baseline revision separately when recording a red-to-green comparison. If no check ran, give the target SHA and blocker without calling it tested.
3. After any behavior-changing push, rerun the affected proof on the new head SHA. Check the current head again before reporting the verdict. An earlier approval or green check does not cover the changed behavior.

## Verification Checklist

1. **Scope & Quarantine:**
   - Zero edits inside `legacy-web/`, `.env*`, signing files, or unrelated features.
   - All new or refactored Swift files stay `<= 300` lines soft / `<= 400` lines hard.
2. **Red-to-Green Proof (Anti-Hollow-Test Gate):**
   - For every bug fix or behavior change, confirm a targeted test actually tests the new invariant (and would fail if only the production fix were reverted — verify by inspecting the assertions or temporarily reverting production code on a clean local scratch check when Swift is available).
3. **Mali Ritam Non-Negotiable Invariants:**
   - Zero third-party SDKs, zero outbound network calls, `ITSAppUsesNonExemptEncryption = NO`, `PrivacyInfo.xcprivacy` `"Data Not Collected"`.
   - Primary SQLite DB remains in private App Support (`0o700`, `WAL`, `synchronous = FULL`, `FileProtectionType.complete`; backup policy per `ADR-032`: primary DB included from Session S4 onward while pre-migration snapshots, intent spool, and widget projections stay excluded); zero `import SQLite3` outside `RhythmStorage`.
   - `Dnevna nega` (internal enum `'medication'`) stays strictly excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
   - Zero force unwraps (`!`/`try!`), zero `print`/`debugPrint`/`dump`, zero `// swiftlint:disable`, and explicit `privacy: .private` on dynamic numeric `os.Logger` values.
   - Bilingual `sr-Latn` (Ekavica) + `en` parity with zero clinical/gendered/guilt copy.
4. **Honest Evidence Audit:**
   - Confirm no macOS/device-only check is falsely marked `PASS`; anything unrun locally must be explicitly labeled `BLOCKED (needs Mac/device)`.

## Data-Safety Checklist (Mandatory for Storage, Migrations, Backup/Restore & Intent Spool PRs — Roadmap D4)

Every data-layer PR must include a written pass/fail/BLOCKED checklist covering all five items below **plus** explicit Product Owner approval in chat before merging:

1. **Migration up-test from frozen fixture:** Automated `@Test` opens the frozen pre-upgrade SQLite fixture (`v1`/`v2`/`v3`) and migrates forward losslessly without dropping rows or columns.
2. **Rollback & pre-migration snapshot test:** Verifies `ADR-020` `pre-v<N>.bak` snapshot creation, transaction rollback on injected failure, and `restoreLatestPreMigrationSnapshot(for:)` recovery.
3. **Backup & restore round-trip:** Verifies `.mrbak`/JSON export, Merge/Replace restore, and `eraseAllData()` preserve integrity and leave zero residual files after erase.
4. **File protection & backup flags asserted:** Automated tests or audits explicitly assert `0o700`, `WAL`, `PRAGMA synchronous = FULL`, `FileProtectionType.complete` on primary SQLite (App Support only, never App Group), and per-file `isExcludedFromBackup` flags per `ADR-032`.
5. **No writes into memory on error:** Confirms database open, migration, write, or spool errors never fall back silently to an in-memory store or discard caregiver entries without surfacing a clear recovery UI.

## Output Format (Match Product Owner's Language)

- **Verdict:** `APPROVE` / `APPROVE WITH MINOR NOTES` / `REQUEST CHANGES`
- **Key invariant & proof:** Observable outcome, full tested SHA, command/test or artifact link, observed result.
- **Red-to-Green Check:** Confirmed or missing (cite exact test name and file).
- **Data-Safety Checklist (if data-layer PR):** Explicit pass/BLOCKED line per item 1–5 above.
- **Findings (if any):** File link + concrete risk for a caregiver at 3 a.m. or App Review.
- **Unverified / Hardware Gate:** Explicit list of `BLOCKED (needs Mac/device)` items.
