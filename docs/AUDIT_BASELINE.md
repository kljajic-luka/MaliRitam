# Mali Ritam / Little Rhythm — Phase 0/1 Structural Audit Baseline (Frozen Snapshot)

> **Frozen historical snapshot** captured against pre-audit safety tag `v0.9.0-pre-audit` (`9b9c5ac`) on `2026-11-23`. The numbers and file paths below describe the code **as it was then** and are intentionally never updated.
>
> **For current numbers, do not read this file — run:** `python3 .agents/skills/audit-module/scripts/scan_swift_metrics.py ios` (oversized files, force unwraps, `print`, `swiftlint:disable`, `SQLite3` imports) and `./scripts/check.sh` (tests, bilingual keys, contrast pairs). Open split work is tracked in [`TECH_DEBT.md`](TECH_DEBT.md).

## Summary Metrics

| Metric | Baseline Count | Target (Phase 4) |
|---|---|---|
| Total Swift files under `ios/` | `71` | Modular, `<= 400` lines each |
| Total Swift lines of code (`ios/`) | `30,588` | Lean, zero dead code (`outskirts`) |
| Quarantined legacy web LOC (`legacy-web/`) | `15,409` | Frozen archive (0 edits) |
| Files **> 400 lines** (hard error cap) | **`21`** | **`0`** |
| Files **301–400 lines** (soft warning cap) | **`9`** | **`0`** |
| Production `print` / `debugPrint` / `dump` calls | **`0`** | **`0`** (PASS) |
| Inline `// swiftlint:disable` directives | **`0`** | **`0`** (PASS) |
| Production `import SQLite3` outside `SQLiteEventStore.swift` | **`0`** | **`0`** (PASS) |
| Production force-unwrap / `try!` / `as!` hits | **`6`** | **`0`** |
| Bilingual `Localizable.xcstrings` parity (`sr-Latn` + `en`) | **`278/278`** | `100%` (PASS) |

## Oversized Swift Files (`> 400` Lines — `21` Files)

| Lines | File Path | Planned Phase 3 Split Strategy |
|---:|---|---|
| 2,883 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Storage/SQLiteEventStore.swift` | Split into connection/lifecycle, migrations (`v1->v2`), events CRUD, drafts, care therapy CRUD, outbox/backup helpers |
| 1,550 | `ios/LittleRhythmCore/Tools/CoreTestRunner/main.swift` | Split CLI verification suites by domain area (or retire redundant cases covered by Swift Testing) |
| 1,501 | `ios/LittleRhythmApp/Views/UtilitySheets.swift` | Split into `ShiftHandoffSheet.swift`, `CheckupSummarySheet.swift`, `SettingsSheet.swift`, `SettingsProfileSection.swift` |
| 1,484 | `ios/LittleRhythmApp/Views/HistoryView.swift` | Extract day-group section view, row component, filter bar, and edit sheet |
| 1,443 | `ios/LittleRhythmApp/Views/HomeView.swift` | Extract active timer banners, 3-row ledger view, primary actions stack, and below-the-fold companions |
| 1,386 | `ios/LittleRhythmApp/Views/CaptureSheets.swift` | Split into `FeedCaptureSheet.swift`, `DiaperCaptureSheet.swift`, `SleepCaptureSheet.swift`, `TummyTimeSheet.swift` |
| 1,322 | `ios/LittleRhythmApp/State/AppStore.swift` | Extract timer coordinator, care/therapy actions, and backup/import coordinator extensions |
| 1,244 | `ios/LittleRhythmApp/Design/NurseryTheme.swift` | Split into `NurseryPalette.swift`, `NurseryTypography.swift`, `NurseryComponents.swift` |
| 1,146 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/Models.swift` | Split into `EventModels.swift`, `BabyProfileModels.swift`, `CareModels.swift`, `DraftModels.swift`, `WidgetModels.swift` |
| 952 | `ios/LittleRhythmApp/Views/CareTherapyViews.swift` | Split into list view, item editor sheet, and quick-log sheet |
| 843 | `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/BackupAndImportTests.swift` | Split into `BackupCryptoTests.swift`, `JSONBackupCodecTests.swift`, `ImportersTests.swift` |
| 815 | `ios/LittleRhythmApp/Views/RitamView.swift` | Extract stage timeline view and 7-day Swift Charts subviews |
| 793 | `ios/LittleRhythmApp/Views/BackupImportSheets.swift` | Split into `BackupExportSheet.swift`, `BackupRestoreSheet.swift`, `ExternalImportSheet.swift` |
| 680 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Portability/LegacyWebImporter.swift` | Extract DTO types and mapping helpers |
| 604 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/EventService.swift` | Split timer workflow and snapshot/widget sync extensions |
| 593 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Portability/NaraHuckleberryCSVImporter.swift` | Extract CSV parser and per-app mappers |
| 579 | `ios/LittleRhythmApp/State/UITestScenarioSeeder.swift` | Split scenario builders by fixture profile (stays `#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES`) |
| 564 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Formatting/SerbianFormatter.swift` | Split duration/volume formatting and relative freshness formatting |
| 544 | `ios/LittleRhythmApp/Views/NaukaView.swift` | Extract Blumberg decoder view, article detail sheet, and red-flag checklist view |
| 494 | `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/Snapshots.swift` | Split Home, Shift/Checkup, and Rhythm snapshot builders |
| 405 | `ios/LittleRhythmApp/Views/RhythmRadialClockView.swift` | Extract arc geometry calculations into `RhythmDomain` |

## Soft-Cap Watchlist (`301–400` Lines — `9` Files)

- `381` — `ios/LittleRhythmApp/Views/RootView.swift`
- `376` — `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/ScienceCatalog.swift`
- `368` — `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/Fixtures/FrozenV1MigrationFixture.swift`
- `367` — `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/FormattingAndCSVTests.swift`
- `358` — `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/EventValidatorTests.swift`
- `333` — `ios/LittleRhythmApp/Intents/LittleRhythmShortcuts.swift`
- `322` — `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/EventServiceAndSnapshotsTests.swift`
- `315` — `ios/LittleRhythmCore/Sources/LittleRhythmCore/Portability/JSONBackupCodec.swift`
- `309` — `ios/LittleRhythmCore/Sources/LittleRhythmCore/Validation/EventValidator.swift`

## Production Force-Unwrap / `try!` Inventory (`6` Hits)

1. `ios/LittleRhythmApp/State/AppStore.swift:197` — `let fallbackRepo = try! SQLiteEventStore(inMemory: true)` (replace with graceful error state instead of fatal `try!`)
2. `ios/LittleRhythmCore/Sources/LittleRhythmCore/Domain/Models.swift:150` — `UUID(uuidString: "00000000-0000-0000-0000-000000000001")!` (replace with `UUID(uuid: (0,0,...,1))`)
3. `ios/LittleRhythmApp/State/UITestScenarioSeeder.swift:92, 105, 476, 477` — deterministic test fixture UUIDs (replace with tuple `UUID(uuid: ...)` initializer)

## SQLite3 Import Audit (`4` Files Total — Clean Boundary)

- Production: `ios/LittleRhythmCore/Sources/LittleRhythmCore/Storage/SQLiteEventStore.swift` (ONLY production file importing `SQLite3`)
- Tests / Harness: `FrozenV1MigrationFixture.swift` (×2), `SQLiteMigrationTests.swift`
- Extensions (`LittleRhythmWidgets`): `0` `import SQLite3` statements (note: `LittleRhythmWidgets` still links the single `LittleRhythmCore` target — Phase 2 splits out `RhythmSharedBridge` so the compiler physically prevents extensions from importing storage code).
