# AGENTS.md — Mali Ritam / Little Rhythm

Native local-first, privacy-first iOS baby care and daily rhythm tracker (Swift 6.0, SwiftUI, iOS 17.0+, zero third-party SDKs).
The earlier Next.js prototype is quarantined under `legacy-web/` — **NEVER read, index, or modify `legacy-web/` during iOS tasks.**

## Product Owner Communication Rule (Always On)

- **Match the Product Owner's language** in each session (English or Serbian `sr-Latn`, Ekavica), keeping all explanations clear, practical, and jargon-light (framed around what a parent/caregiver experiences at 3 a.m. and clear engineering trade-offs). Note: in-app copy always remains strictly bilingual `sr-Latn` (Ekavica) + `en`.
- **Always end every stop or checkpoint with interactive questions** (using `ask_question`) proposing concrete next steps with at least one `(Recommended)` option.

## Essential Commands

- Run core Swift package tests (macOS): `swift test --package-path ios/LittleRhythmCore`
- Run core CLI contract harness (macOS): `swift run --package-path ios/LittleRhythmCore LittleRhythmCoreCLIHarness`
- Run bilingual copy, plist, and Release isolation audit (macOS): `ios/scripts/audit_copy_and_release.sh`
- Run bilingual copy & privacy hygiene check (Linux/macOS, Python 3): inspect via `/copy-compliance-check` skill (unified `./scripts/check.sh`, `swiftlint --strict`, `swift format lint --strict`, and `outskirts scan --strict` arrive in Phase 1 / Step 2)
- Regenerate Xcode project when `ios/project.yml` changes (macOS): `xcodegen generate --spec ios/project.yml`

## Non-Negotiable Architecture & Privacy Invariants

1. **Zero Third-Party SDKs:** Use Apple frameworks only (`Foundation`, `SQLite3`, `CryptoKit`, `CommonCrypto`, `SwiftUI`, `Canvas`, `Charts`, `ActivityKit`, `WidgetKit`, `AppIntents`, `CoreHaptics`, `MetricKit`, `OSLog`, `Testing`, `XCTest`). Zero analytics, crash-reporting, or ad SDKs; zero outbound network calls; preserve Apple `"Data Not Collected"`.
2. **Strict Primary Database Protection (`ADR-004`, `ADR-017`):** Keep the primary SQLite database exclusively in private Application Support (`0o700`, WAL, `PRAGMA synchronous = FULL`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). **Never move SQLite into the App Group container** (prevents `0xdead10cc` background kills) and never weaken primary DB file protection.
3. **Sanitized Widget & Authenticated Lock Screen Boundary:** Home Screen Widgets (`LittleRhythmWidgets`) read ONLY the sanitized opt-in `WidgetProjection.json` in the App Group (`FileProtectionType.completeUntilFirstUserAuthentication`, zero baby name, zero notes, zero `Nega i terapija`, wiped when disabled/erased). All Lock Screen Live Activity write intents enforce `.requiresAuthentication` and use native `Text(timerInterval:)` for timers (`< 4 KB` payload, `<= 160 pt` height).
4. **Private `Nega i terapija`:** Strictly local and excluded from `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV exports, Widgets, and Live Activities.
5. **Zero-PII Logging:** Never use `print()`, `debugPrint()`, or `dump()` in app/library sources. In `os.Logger`, explicitly mark all dynamic numeric values, durations, volumes, dates, and IDs `privacy: .private`, and never log baby names or free-text notes.
6. **Non-Clinical, Gender-Neutral Bilingual Copy (`sr-Latn` Ekavica + `en`):** Enforce the 3-layer split (Layer 1 factual observations vs. Layer 2 peer-reviewed science in `Nauka`; zero Layer 3 clinical advice/diagnosis/dosing). Zero gendered baby forms, zero streaks/targets/guilt copy, zero Netflix branding. Every developmental card must carry inline peer-reviewed citations and a non-medical reminder.
7. **Encrypted Backups & Export Compliance:** Encrypt backups via `BackupCrypto` (CryptoKit AES-GCM + CommonCrypto PBKDF2-HMAC-SHA256, 600,000 iterations, header AAD). Keep `ITSAppUsesNonExemptEncryption = NO` in `ios/LittleRhythmApp/Info.plist`.
8. **Code Hygiene & File Budgets:** Keep `SWIFT_STRICT_CONCURRENCY = complete`. Never introduce force unwraps (`!`), `try!`, or `// swiftlint:disable` comments. Target `<= 300` lines soft / `<= 400` lines hard for all new or refactored Swift files; do not ship `SyntheticFixtures` or test launch flags in `Release`.
9. **No External Actions:** Never deploy, enroll in paid services, upload to TestFlight, submit to App Store Connect, or touch real family data.

## Living Documentation Map (No Duplication)

- `ios/GLAVNI_KOMPAS.md` — Single human-facing strategic compass for the Product Owner (Serbian).
- `docs/PROJECT_STATE.md` — Tactical milestone & toolchain status for AI sessions.
- `docs/HANDOFF.md` — Tactical baton-pass checkpoint for rotating across Google AI Pro Accounts A, B, and C.
- `ios/DECISIONS.md` — Immutable ADR log (`ADR-001`..`ADR-017+`).
- `ios/ARCHITECTURE.md` & `ios/docs/README.md` (`01`–`07`) — Canonical architecture & product specs.
- `ios/CHANGELOG.md` — Curated Keep a Changelog history (`[Unreleased]` for pending changes).

## Mandatory Session Workflow

1. **Orient Without Editing:** Read `docs/PROJECT_STATE.md` and `docs/HANDOFF.md`, check `git status` and `git branch --show-current`, and confirm you are on a feature branch (never commit directly to `main`).
2. **Plan First (`/plan`):** For any multi-file, UI, or logic change, propose a tight plan and wait for Product Owner approval before editing files.
3. **Scoped Execution & Verification:** Edit only approved files. Run all available automated checks in the current environment and fix every failure. Any check requiring macOS/Xcode/physical iPhone that cannot run in the current session MUST be labeled `BLOCKED (needs Mac/device)` — never silently marked passed.
4. **Sync & Handoff:** Update `ios/CHANGELOG.md` (`[Unreleased]` for user-visible/release-readiness changes), record any architectural decision in `ios/DECISIONS.md`, overwrite `docs/HANDOFF.md` (and update `docs/PROJECT_STATE.md` / `ios/GLAVNI_KOMPAS.md` if milestone status shifted), summarize outcomes in the Product Owner's language (English or Serbian `sr-Latn`, Ekavica), and always conclude with interactive next-step questions including a `(Recommended)` option.
