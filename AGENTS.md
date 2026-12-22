# AGENTS.md — Mali Ritam / Little Rhythm

Native local-first, privacy-first iOS baby care and daily rhythm tracker (Swift 6.0, SwiftUI, iOS 17.0+, zero third-party SDKs).
The earlier Next.js prototype is quarantined under `legacy-web/` — **NEVER read, index, or modify `legacy-web/` during iOS tasks.**

## Product Owner Communication & Execution Rules (Always On)

- **Match the Product Owner's language** in each session (English or Serbian `sr-Latn`, Ekavica), keeping all explanations clear, practical, and jargon-light (framed around what a parent/caregiver experiences at 3 a.m. and clear engineering trade-offs). Note: in-app copy always remains strictly bilingual `sr-Latn` (Ekavica) + `en`.
- **Hardware (Mac available since `2026-12-06`):** The Product Owner works on a Mac again, plus an iPad and an iPhone. Local sessions on that Mac run Xcode, Simulator and Instruments checks themselves; cloud and Linux sessions label Mac-only checks `BLOCKED (needs Mac/device)` without nagging. **Never** ask the Product Owner to type terminal commands (agents run them), and **never** re-ask already-recorded decisions in `docs/FOUNDER_DECISIONS.md`. iPhone builds still reach the Product Owner via cloud CI -> TestFlight when requested.
- **Zero Manual Chores Rule:** Once the Product Owner approves a step or independently reviewed PR in chat, agents execute all GitHub/CLI/merge/rebase/doc steps themselves, interrupting only for physical iPhone testing, Apple ID/payment/legal identity, human clinical/language sign-offs, or hard HTTP 403 token blocks.
- **Merge Permit (decided by code, Fast lane D2):** After opening a PR run `gh pr merge --auto --squash`; never use `--admin`. The `land-pr` skill takes it from there. The required `Risk tier` check says which permit is missing ([`.github/risk-tiers.yml`](.github/risk-tiers.yml)). Two labels it trusts you with: `po-approved` only after the Product Owner's yes in chat for that PR, `size-exception` only with the reason in the PR body. If `main` goes red, `Main watch` opens a revert PR; close and reopen it once to start its checks and merge it before other work, or close it and then fix forward (while open it holds its Swift files).
- **Lanes & 1 Goal = Hard Stop (Fast lane D3):** Up to **3 sessions** may run at once, one per lane (`ui`, `core`, `ops`), each in its own git worktree with **one single atomic goal and one PR** ([lane rules](.agents/rules/parallel-lanes.md)). The required `Lane overlap` status keeps two open PRs off the same Swift file. Once the PR is verified and merged, output a **`✅ MISSION COMPLETE — CLOSE THIS CHAT`** box + **one** short copy-paste Kickoff Prompt (lane + exact single goal), and set the first `ask_question` option to **`(Recommended) Done — closing this chat now`** instead of chaining another task in the same chat.

## Essential Commands

- Bootstrap `$0` Linux Swift `6.3.2` + SQLite devbox (Ubuntu 24.04): `./scripts/setup-linux-swift.sh`
- Run unified local gate (required before EVERY completion): `./scripts/check.sh` (pass `--all` for full-tree strict lint)
- Run copy, Privacy Manifest & export-compliance linter (Linux/macOS): `python3 scripts/lint-copy.py`
- Run doc, rules & quarantine drift check (Linux/macOS): `python3 scripts/check-docs-drift.py`
- Run core Swift package tests (Linux/macOS): `swift test --package-path ios/LittleRhythmCore --parallel`
- Show the merge tier of the current diff: `python3 scripts/ci/risk_tier.py classify`
- Run core CLI contract harness & Release isolation audit (macOS): `ios/scripts/audit_copy_and_release.sh`
- Regenerate Xcode project from `ios/project.yml` (macOS): `./scripts/gen-xcodeproj.sh`
- Lint / format / dead-code configs: `ios/.swiftlint.yml`, `.swift-format`, `ios/.outskirts.yml`

## Non-Negotiable Architecture & Privacy Invariants

1. **Zero Third-Party SDKs:** Use Apple frameworks only (`Foundation`, `SQLite3`, `CryptoKit`, `CommonCrypto`, `SwiftUI`, `Canvas`, `Charts`, `ActivityKit`, `WidgetKit`, `AppIntents`, `CoreHaptics`, `MetricKit`, `OSLog`, `Testing`, `XCTest`). Zero analytics, crash-reporting, or ad SDKs; zero outbound network calls; preserve Apple `"Data Not Collected"`.
2. **Strict Primary Database Protection (`ADR-004`, `ADR-017`, `ADR-032`):** Keep the primary SQLite database exclusively in private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`; included in iOS device/iCloud backup per `ADR-032`, while snapshots, spool, and widget projections stay excluded). **Never move SQLite into the App Group container** (prevents `0xdead10cc` background kills) and never weaken primary DB file protection.
3. **Sanitized Widget & Authenticated Lock Screen Boundary:** Home Screen Widgets (`LittleRhythmWidgets`) read ONLY the sanitized opt-in `WidgetProjection.json` in the App Group (`FileProtectionType.completeUntilFirstUserAuthentication`, zero baby name, zero notes, zero `Dnevna nega`, wiped when disabled/erased). All Lock Screen Live Activity write intents enforce `.requiresAuthentication` and use native `Text(timerInterval:)` for timers (`< 4 KB` payload, `<= 160 pt` height).
4. **Private `Dnevna nega` (internal enum `'medication'` unchanged):** Strictly local and excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
5. **Zero-PII Logging:** Never log baby names or free-text notes, not even as `.private`. In `os.Logger`, mark every dynamic value (numbers, durations, dates, IDs) `privacy: .private`: `scripts/lint-copy.py` catches an explicit `.public`, not a missing mark. SwiftLint `no_stdout_logging` catches `print()` and its relatives.
6. **Non-Clinical, Gender-Neutral Bilingual Copy (`sr-Latn` Ekavica + `en`):** Enforce the 3-layer split (Layer 1 factual observations vs. Layer 2 peer-reviewed science in `Nauka`; zero Layer 3 clinical advice/diagnosis/dosing). Banned words and missing translations fail `scripts/lint-copy.py`; it cannot judge tone, so no gendered baby forms, targets or guilt in any wording. Every developmental card must carry inline peer-reviewed citations and a non-medical reminder.
7. **Encrypted Backups & Export Compliance:** Encrypt backups via `BackupCrypto` (CryptoKit AES-GCM + CommonCrypto PBKDF2-HMAC-SHA256, 600,000 iterations, header AAD). `scripts/lint-copy.py` holds the export-compliance key.
8. **Code Hygiene & File Budgets:** Keep `SWIFT_STRICT_CONCURRENCY = complete`. `ios/.swiftlint.yml` (force unwraps, `try!`, disable comments, length of new files) and `ios/scripts/audit_copy_and_release.sh` (no test code in `Release`) enforce the rest: fix the cause, never the rule. Nothing stops an old file from growing past 400 lines, so split it first.
9. **No External Actions:** Never deploy, enroll in paid services, upload to TestFlight, submit to App Store Connect, or touch real family data.

## Living Documentation Map (No Duplication)

- `ios/GLAVNI_KOMPAS.md` — Single human-facing strategic compass for the Product Owner (Serbian).
- `docs/PROJECT_STATE.md` — Tactical milestone & toolchain status for AI sessions. Edit it only when one of those changes.
- `docs/HANDOFF.md` — Pointer to where hand-offs live: the `## Handoff` section of each PR body, the open PR list and the active plan.
- **PR board:** `gh pr list --state open`, with the labels `lane:ui`, `lane:core`, `lane:ops`. Who holds a Swift file: `python3 scripts/ci/lane_overlap.py claims <paths>`.
- `ios/DECISIONS.md` — Immutable ADR log (`ADR-001`..`ADR-032+`; see `ADR-024` & `ADR-031` for design contracts).
- `ios/ARCHITECTURE.md` & `ios/docs/README.md` — Architecture & product spec index (UI sessions must also read `.agents/skills/premium-ui/SKILL.md` and `design/mascot/README.md`).
- `ios/changelog.d/` — One new file per user-visible PR ([format](ios/changelog.d/README.md)). A release cut folds them into `ios/CHANGELOG.md`.
- `docs/LESSONS.md` — Dated one-line agent lessons, each with the check that enforces it, newest at the bottom.
- `python3 scripts/ci/flow_metrics.py` — Lead time, merges, reverts, red CI and flakes from GitHub (`--json` for programs).
- **No volatile numbers in docs:** never copy test, key, file, or line counts into living docs (they drift); point to `./scripts/check.sh` or `scan_swift_metrics.py` instead. Changelog entries are one user-readable line each; detail belongs in the PR/ADR.
- External research and playbooks are reference only — ADR numbers win; on conflict, ask, never implement the external number.

## Shared Skills

- [`independent-review`](.agents/skills/independent-review/SKILL.md) — Fresh review of behavior-changing PRs with rerunnable evidence tied to the tested commit.
- [`land-pr`](.agents/skills/land-pr/SKILL.md) — Bring an open PR to merged; stop and report after 3 failed attempts.
- [`correct`](.agents/skills/correct/SKILL.md) — Turn a repeated mistake into a type, lint, CI check or test.
- [`verify-app`](.agents/skills/verify-app/SKILL.md) — Prove a view change on the Simulator. PRs that change views need its green `UI proof` job.
- [`verify-caregiver-journeys`](.agents/skills/verify-caregiver-journeys/SKILL.md) — R10 verification for first logging, widgets, and overnight Ritam.
- Codex and Antigravity discover these in `.agents/skills/`. Claude Code imports this file and discovers the same skills through `.claude/skills/`.

## Mandatory Session Workflow

1. **Orient Without Editing:** Read `docs/PROJECT_STATE.md` and `docs/HANDOFF.md`, check `git status`, `git branch --show-current` and `gh pr list --state open`, and confirm you are on a feature branch (never commit directly to `main`).
2. **Plan First (`/plan`):** For any multi-file, UI, or logic change, propose a tight plan and wait for Product Owner approval before editing files.
3. **Scoped Execution & Verification:** Edit only approved files. Run all available automated checks in the current environment and fix every failure. Any check requiring macOS/Xcode/physical iPhone that cannot run in the current session MUST be labeled `BLOCKED (needs Mac/device)` — never silently marked passed. Data-layer PRs (storage, migrations, backup/restore, intent spool) require independent review using the **Data-safety checklist** in [`.agents/skills/independent-review/SKILL.md`](.agents/skills/independent-review/SKILL.md) plus explicit Product Owner approval in chat.
4. **Sync & Handoff:** Write the hand-off in the PR body (`## Handoff`), label the PR with its lane, end commit bodies with `Lane: ui|core|ops`, add a file in `ios/changelog.d/` for user-visible or release-readiness changes, record any architectural decision in `ios/DECISIONS.md`, touch `docs/PROJECT_STATE.md` / `ios/GLAVNI_KOMPAS.md` only if a milestone or the toolchain shifted, summarize outcomes in the Product Owner's language (English or Serbian `sr-Latn`, Ekavica), and always conclude with interactive next-step questions including a `(Recommended)` option.
   - **Lessons:** When you were corrected or repeated a mistake, use the `correct` skill.
