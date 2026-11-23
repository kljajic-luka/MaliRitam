## Summary (What changed & why)
<!-- Describe the change in 1–3 plain sentences focused on caregiver/3 a.m. experience or engineering safety. -->

- **Related issue:** <!-- e.g. Fixes #12 or N/A -->
- **Change type:** <!-- feat / fix / refactor / test / docs / chore / ci / sec -->

## Mali Ritam Engineering & Safety Checklist (Required before Squash & Merge to `main`)
- [ ] **Tight scope & quarantine:** One clear feature/task per PR; zero modifications inside `legacy-web/` or secret/signing files.
- [ ] **Local gate passed:** `./scripts/check.sh` passed cleanly (or macOS/device-only checks explicitly labeled `BLOCKED (needs Mac/device)` below).
- [ ] **Bilingual & non-clinical copy:** `sr-Latn` (Ekavica) + `en` parity preserved; zero gendered baby grammar, zero fake zeros, zero streaks, zero clinical/dosage wording.
- [ ] **Privacy & SQLite invariants:** Primary DB stays in private App Support (`FileProtectionType.complete`, `synchronous = FULL`); `Nega i terapija` stays strictly local; zero third-party SDKs; all numeric `os.Logger` values tagged `privacy: .private`.
- [ ] **Code hygiene:** No new force unwraps (`!`/`try!`), no `print`/`debugPrint`/`dump`, no `// swiftlint:disable`, and all new/refactored Swift files `<= 400` lines.
- [ ] **Living docs & 3-account sync:**
  - [ ] `ios/CHANGELOG.md` updated under `## [Unreleased]` (or marked internal-only refactor).
  - [ ] `ios/DECISIONS.md` / `ios/ARCHITECTURE.md` updated if architecture, schema, or security changed.
  - [ ] `docs/HANDOFF.md` refreshed for Account A/B/C continuity (and `ios/GLAVNI_KOMPAS.md` if Product Owner milestone shifted).

## Verification Evidence
- `./scripts/check.sh`: <!-- PASS / exact output -->
- `swift test` / `xcodebuild`: <!-- PASS (CI or local Mac) / BLOCKED (needs Mac/device) -->
- Physical iPhone check (if UI/extension/persistence changed): <!-- Verified on iPhone / BLOCKED (needs Mac/device) -->

## Visual & 3 a.m. Ergonomics (If SwiftUI Views Changed)
- [ ] Verified in Day (`Jutarnji lan`) and Night (`Noćni mir`) themes.
- [ ] Verified at narrow screen (`375 pt`) and `200%+` Dynamic Type (`AX5`) with zero clipped text.
- [ ] Verified `>= 44 × 44 pt` hit targets (`>= 52 pt` primary logging rows) and VoiceOver labels.
