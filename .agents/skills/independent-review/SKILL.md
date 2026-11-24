---
name: independent-review
description: Run a fresh-context independent code and safety review of a PR or branch diff (checking scope, red-to-green test proof, privacy/SQLite/copy invariants, and file-size budgets) without trusting the implementing agent's self-report.
---
# Independent Review Skill (`/independent-review`)

Use this skill in a **fresh conversation** or **read-only subagent** before merging any behavior-changing PR (especially SQLite, Backup, Privacy, Copy, or Release config).

## Inputs to Inspect

1. The stated task goal / acceptance criteria (or PR description).
2. `git diff main...HEAD --stat` and the full patch (`git diff main...HEAD`).
3. Fresh output of `./scripts/check.sh` and CI status (`gh pr checks <number>` or `gh run list`).

## Verification Checklist

1. **Scope & Quarantine:**
   - Zero edits inside `legacy-web/`, `.env*`, signing files, or unrelated features.
   - All new or refactored Swift files stay `<= 300` lines soft / `<= 400` lines hard.
2. **Red-to-Green Proof (Anti-Hollow-Test Gate):**
   - For every bug fix or behavior change, confirm a targeted test actually tests the new invariant (and would fail if only the production fix were reverted — verify by inspecting the assertions or temporarily reverting production code on a clean local scratch check when Swift is available).
3. **Mali Ritam Non-Negotiable Invariants:**
   - Zero third-party SDKs, zero outbound network calls, `ITSAppUsesNonExemptEncryption = NO`, `PrivacyInfo.xcprivacy` `"Data Not Collected"`.
   - Primary SQLite DB remains in private App Support (`0o700`, `WAL`, `synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`); zero `import SQLite3` outside `RhythmStorage`.
   - `Nega i terapija` stays strictly excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
   - Zero force unwraps (`!`/`try!`), zero `print`/`debugPrint`/`dump`, zero `// swiftlint:disable`, and explicit `privacy: .private` on dynamic numeric `os.Logger` values.
   - Bilingual `sr-Latn` (Ekavica) + `en` parity with zero clinical/gendered/guilt copy.
4. **Honest Evidence Audit:**
   - Confirm no macOS/device-only check is falsely marked `PASS`; anything unrun locally must be explicitly labeled `BLOCKED (needs Mac/device)`.

## Output Format (Match Product Owner's Language)

- **Verdict:** `APPROVE` / `APPROVE WITH MINOR NOTES` / `REQUEST CHANGES`
- **Red-to-Green Check:** Confirmed or missing (cite exact test name and file).
- **Findings (if any):** File link + concrete risk for a caregiver at 3 a.m. or App Review.
- **Unverified / Hardware Gate:** Explicit list of `BLOCKED (needs Mac/device)` items.
