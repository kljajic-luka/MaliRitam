---
name: sqlite-migration
description: Safe step-by-step protocol for evolving the local SQLite schema in LittleRhythmCore without breaking v1/v2 data, FileProtectionType.complete, PRAGMA synchronous = FULL, or backup compatibility.
---

# Safe SQLite Schema Migration Skill (`/sqlite-migration`)

Follow this checklist whenever changing SQLite tables, columns, indexes, or `PRAGMA user_version` inside `ios/LittleRhythmCore/Sources/RhythmStorage/`:

1. **Orient & Plan (`/plan`):**
   - Read `ios/DECISIONS.md` (`ADR-004`, `ADR-005`, `ADR-012`, `ADR-013`, `ADR-017`) and `ios/LittleRhythmCore/Tests/LittleRhythmCoreTests/SQLiteMigrationTests.swift`.
   - Confirm current `PRAGMA user_version` (currently `v2`).
2. **Non-Negotiable Storage Invariants:**
   - Primary DB lives strictly in private Application Support (`0o700`, `FileProtectionType.complete`, included in device backup per `ADR-032`, WAL, `PRAGMA synchronous = FULL`, `PRAGMA foreign_keys = ON`).
   - **Never** open SQLite inside an App Group container (`0xdead10cc` hazard).
   - Every schema migration must be atomic (single transaction with rollback on error), idempotent, and preserve all existing rows, soft-delete tombstones (`deleted_at_utc`), UUIDs, timezones, and revisions.
3. **Frozen Fixture Test Coverage:**
   - Never modify existing frozen fixture databases (`FrozenV1MigrationFixture.swift`); add a new frozen fixture for the previous schema version if bumping `v2 -> v3`.
   - Assert lossless data preservation, updated `PRAGMA user_version`, and `PRAGMA integrity_check == "ok"`.
   - Update `JSONBackupCodec` schema version guards so older app versions refuse newer backups gracefully rather than corrupting data.
4. **Documentation & Verification:**
   - Append a numbered ADR in `ios/DECISIONS.md` and add a file in `ios/changelog.d/` if parents or release readiness are affected. Put the hand-off in the PR body (`## Handoff`).
   - Run `swift test --package-path ios/LittleRhythmCore` and `swift run --package-path ios/LittleRhythmCore LittleRhythmCoreCLIHarness` on macOS (or label `BLOCKED (needs Mac/device)` on Linux).
