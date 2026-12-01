# 02 — System, Data, Backup & Sync-Ready Architecture (v2)

This document defines the exact modular architecture, Swift 6 domain contracts, SQLite Schema `v2` DDL and lossless `v1 -> v2` migration, App Group privacy-safe widget bridge, `CryptoKit` backup/restore format, Legacy Web App JSON importer, and Release 2 `SyncEngine` boundary.

---

## 1. High-Level System Architecture

```mermaid
flowchart TD
    subgraph AppTargets["Xcode Targets (iOS 17.0+ · Swift 6 Strict Concurrency)"]
        App["LittleRhythmApp\n(4-Tab SwiftUI UI · AppStore · AppIntents · MetricKit)"]
        Widgets["LittleRhythmWidgets\n(Sleep & Feed Live Activities · Privacy-Safe Home Widgets)"]
        UITests["LittleRhythmUITests\n(E2E Flows · Accessibility Audits · Screenshot Harness)"]
    end

    subgraph CorePkg["LittleRhythmCore (Zero-Dependency SwiftPM Package · iOS 17 / macOS 14)"]
        Domain["Domain Layer\nModels · Clock · EventService · CareTherapyService\nRhythmEngine · ScienceCatalog · PostcardFormatter"]
        Validation["Validation Layer\nEventValidator · CareValidator · DoubleTapGuard"]
        Storage["Storage Layer\nEventRepository · SQLiteEventStore (v2 WAL)\nWidgetProjectionStore · OutboxStore"]
        Portability["Portability & Security Layer\nBackupCrypto (CryptoKit AES-GCM) · JSONBackupCodec\nLegacyWebImporter · CSVExporter"]
        SyncContract["Sync Contract (R2 Ready)\nSyncEngine Protocol · OutboxOp · SyncCursor"]
    end

    subgraph OnDeviceStorage["On-Device Protected Storage"]
        DB[("Primary SQLite DB + WAL/SHM\nApp Support (0o700)\nFileProtectionType.complete\nisExcludedFromBackup = true")]
        AppGroup[("App Group Container\ngroup.com.kljaja.littlerhythm\nSanitized 3-Timestamp Widget JSON ONLY\nisExcludedFromBackup = true")]
    end

    App --> CorePkg
    Widgets --> CorePkg
    UITests --> App
    Storage --> DB
    Storage -. "Opt-in sanitized projection only" .-> AppGroup
    Widgets -. "Read-only widget timeline" .-> AppGroup
```

### Target & Dependency Rules
- **Zero third-party Swift packages in Release 1.** Use Apple frameworks only: `Foundation`, `SQLite3`, `SwiftUI`, `Charts`, `CryptoKit`, `ActivityKit`, `WidgetKit`, `AppIntents`, `CoreHaptics`, `MetricKit`, `OSLog`.
- **Single Source of Truth:** `ios/project.yml` (XcodeGen) governs all target build settings, entitlements, build configurations, and capabilities.
- **Strict Concurrency:** All targets compile with `SWIFT_VERSION = 6.0` and `SWIFT_STRICT_CONCURRENCY = complete`. Domain models and snapshots are value types conforming to `Sendable` and `Equatable`. Services and stores are Swift `actor`s. UI state coordinators (`AppStore`) are `@MainActor @Observable`.

---

## 2. Privacy-Safe App Group Bridge (Widgets & Live Activities)

**Engineering Problem:** The primary SQLite database enforces `FileProtectionType.complete`, which makes SQLite unreadable when the iPhone is locked. Home Screen Widgets (`WidgetKit`) may refresh their timeline before full unlock or in background extension processes, while Lock Screen Live Activities (`ActivityKit`) render on the lock screen.

**Architectural Solution (Zero Weakening of Primary DB Protection):**
1. **Primary SQLite DB stays strictly in private App Support** (`0o700`, `FileProtectionType.complete`, `isExcludedFromBackup = true`). Never move SQLite into the App Group container and never relax its file protection class.
2. **Sanitized Widget Projection (`WidgetProjection.json`):**
   - Stored in `FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.kljaja.littlerhythm")` with `isExcludedFromBackup = true` and `FileProtectionType.completeUntilFirstUserAuthentication`.
   - Written **only** when `UserPreferences.homeWidgetEnabled == true`.
   - **Strict Allowlist Schema:** Contains **only** `locale`, `babyId`, `lastFeedUtc`, `lastDiaperUtc`, `lastCompletedSleepStartUtc`, `lastCompletedSleepEndUtc`, `updatedAtUtc`, plus the optional `ADR-036` fields `activeSleepStartedAtUtc`, `todayStartUtc`, `todayFeedCount`, `todayDiaperCount`, `todayCompletedSleepSeconds` (older files still decode).
   - **Widget write buttons (`ADR-036`):** the widget pads run `LiveActivityIntent`s whose `perform()` executes in the app process with `.requiresAuthentication`; the widget extension never opens SQLite, and locked-device writes reuse the `PendingIntentOps.jsonl` spool.
   - **Strictly Excluded:** Baby nickname, birth date, event notes, breast side, milk volume, stool notes, sleep tags, and **100% of `Nega i terapija` items/entries**.
   - Toggling `homeWidgetEnabled = false` or calling `eraseAllData()` **immediately deletes** `WidgetProjection.json` and calls `WidgetCenter.shared.reloadAllTimelines()`.
3. **Interactive Lock Screen Live Activities (`SleepActivityAttributes` & `FeedActivityAttributes`):**
   - Display neutral timing text only (`Spavanje · od 02:14` or `Dojenje · Leva · 04:12`), never baby nickname or notes.
   - All interactive Live Activity intents (`StopSleepLiveActivityIntent`, `SwitchBreastSideLiveActivityIntent`, `PauseResumeFeedLiveActivityIntent`, `StopFeedLiveActivityIntent`) set `authenticationPolicy = .requiresAuthentication` so writes execute only after Face ID / Touch ID / passcode unlock when the primary `FileProtectionType.complete` SQLite store is accessible.

---

## 3. Swift 6 Domain Model Contract (`LittleRhythmCore`)

### 3.1 Core Enums & Extended Event Payloads
- `EventKind`: `.feed`, `.diaper`, `.sleep`, `.tummyTime`
- `FeedMethod`: `.breast`, `.bottle`
- `BreastSide`: `.left`, `.right`, `.both`
- `BottleContent`: `.breastMilk`, `.formula`
- `VolumeUnit`: `.ml`, `.oz` (stored canonically as integer `volumeMl`; converted at UI/formatting edge)
- `SleepTag`: `.crib`, `.contact`, `.stroller`, `.activeTwitchy`
- `DiaperType`: `.wet`, `.dirty`, `.both`
- `StoolNote`: `.mustard`, `.yellowGreen`, `.seedy`, `.brown`
- `FeedingMode`: `.breastfeeding`, `.formula`, `.combo`
- `DevelopmentalStage`: `.month1` (0–10w), `.circadianBridge` (11w–6m), `.steadyRhythm` (7m+)

```swift
public struct BabyProfile: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var nickname: String?              // Optional, <= 32 chars
    public var birthDateIso: String?          // Optional YYYY-MM-DD (never required)
    public var manualStage: DevelopmentalStage?
    public var feedingMode: FeedingMode       // Default .combo
    public var volumeUnit: VolumeUnit         // Default .ml
    public let createdAtUtc: Date
    public var updatedAtUtc: Date
    public var archivedAtUtc: Date?
}

public struct FeedDetails: Equatable, Codable, Sendable {
    public var method: FeedMethod?
    public var breastSide: BreastSide?
    public var leftDurationSeconds: Int?      // >= 0, <= 7200
    public var rightDurationSeconds: Int?     // >= 0, <= 7200
    public var endedAtUtc: Date?              // Optional for live/manual duration feeds
    public var bottleContent: BottleContent?
    public var volumeMl: Int?                 // 1...500 when present
    public var note: String?                  // Optional, <= 160 chars
}

public struct DiaperDetails: Equatable, Codable, Sendable {
    public var diaperType: DiaperType?
    public var stoolNote: StoolNote?          // Only valid when diaperType is .dirty or .both
    public var note: String?                  // Optional, <= 160 chars
}

public struct SleepDetails: Equatable, Codable, Sendable {
    public var endedAtUtc: Date
    public var tags: [SleepTag]               // Default []
    public var note: String?                  // Optional, <= 160 chars
}

public struct TummyTimeDetails: Equatable, Codable, Sendable {
    public var durationMinutes: Int           // 1...120, default 3
    public var note: String?                  // Optional, <= 160 chars
}
```

Every `BabyEvent` carries:
- `id: UUID`
- `babyId: UUID` (defaults to active implicit baby in R1; enables zero-migration multi-baby in R2+)
- `occurredAtUtc: Date`, `enteredTimeZoneId: String`, `enteredUtcOffsetSeconds: Int`
- `payload: EventPayload` (`.feed`, `.diaper`, `.sleep`, `.tummyTime`)
- `createdAtUtc: Date`, `updatedAtUtc: Date`, `deletedAtUtc: Date?`, `revision: Int`
- `originDeviceId: String?` (random per-install UUID, non-hardware, wiped on erase — aids future R2 conflict provenance)
- `legacySourceId: String?` (optional deterministic dedupe key for Legacy Web JSON and Nara/Huckleberry CSV imports)

### 3.5 Release 1.0 Monetization & Entitlement Hook (`EntitlementProviding`)
- Define `ProFeature`, `EntitlementSnapshot`, and `EntitlementProviding` protocol inside `LittleRhythmCore` (`Domain/Entitlements.swift`) with a zero-UI `FreeCoreEntitlementService` stub injected in Release 1.0 (zero StoreKit billing UI or unused IAP/CloudKit capabilities linked in Release 1.0).
- Core care capabilities (`logEvent`, `editHistory`, `exportCSV`, `exportBackup`, `deleteData`, `revokeCaregiver`) are NEVER represented as `ProFeature` gates.
- Keep `ReportDataBuilder` strictly decoupled from future `PDFRenderer` so Release 1.1 Checkup PDFs reuse 100% tested factual domain snapshots.
- See [07-MONETIZATION-AND-GROWTH-PLAN.md](07-MONETIZATION-AND-GROWTH-PLAN.md) for the full Release 1.1 StoreKit 2 & Release 2.0 Sync Pass specification.

### 3.2 Persistent Active Timer Drafts
- **`ActiveSleepDraft` (extended):** Adds `tags: [SleepTag]` so sleep location/context tags selected during an active nap persist across force-quit.
- **`ActiveFeedDraft` (new):**
  - `id: UUID`, `babyId: UUID`, `startedAtUtc: Date`, `enteredTimeZoneId: String`, `enteredUtcOffsetSeconds: Int`
  - `activeSide: BreastSide` (`.left` or `.right`), `isPaused: Bool`, `lastResumedAtUtc: Date?`
  - `leftAccumulatedSeconds: Int`, `rightAccumulatedSeconds: Int`, `createdAtUtc: Date`
  - Pure deterministic `elapsedSeconds(at now: Date) -> (left: Int, right: Int, total: Int)` clamped >= 0 with `hasClockRollback(at:)` and `isLongRunning(at:thresholdHours: 4.0)` safety checks.

### 3.3 Private `Nega i terapija` Models (Strictly Local, Never Shared in Handoff/Widgets)
- `CareCategory`: `.skinCare`, `.drops`, `.supplement`, `.medication`, `.other`
- `CareActionVerb`: `.giving` (`Davanje`), `.applying` (`Nanošenje`)
- `CareTemplateKey`: `.vitaminD`, `.diaperCream`, `.salineNose`
- `CareItem`: `id`, `babyId`, `name` (1..60 chars), `category?`, `actionVerb`, `pediatricianNote?` (<= 240 chars), `isPinned`, `isArchived`, `templateKey?`, `createdAtUtc`, `updatedAtUtc`, `revision`
- `CareEntry`: `id`, `babyId`, `itemId`, `itemNameSnapshot`, `categorySnapshot?`, `actionVerb`, `recordedAtUtc`, `enteredTimeZoneId`, `enteredUtcOffsetSeconds`, `loggedByName?` (<= 32 chars), `note?` (<= 160 chars), `idempotencyKey`, `createdAtUtc`, `updatedAtUtc`, `deletedAtUtc?`, `revision`

### 3.4 Rhythm & Science Domain Engines
- **`RhythmEngine` (Pure, Deterministic, `Clock`-Injected):**
  - `computeSevenDayRhythm(events:activeSleep:now:timeZone:) -> [RhythmDaySummary]`
  - Clips multi-day/midnight-crossing sleep intervals cleanly per local calendar day (`0..1440` minutes of day), splits day (`06:30–20:00`) vs night (`20:00–06:30`) using exact interval overlap (not midpoint approximation, so a 23:00–07:30 sleep accurately splits night vs morning!), computes feed dot angles, and preserves `hasAnyRecords: Bool` so unrecorded days render `"—"` instead of `0`.
- **`ScienceCatalog` (Static Bundled Bilingual Data + Pure Context Selector):**
  - Holds all 5 peer-reviewed articles, 5 Blumberg sleep-behavior decoder items, Safe Sleep rules, Pediatrician red-flag items, and contextual Brain Micro-Insights in both `sr-Latn` and `en`.
  - `selectContextualInsights(events:activeSleep:activeFeed:now:timeZone:) -> [BrainMicroInsight]` returns deterministic prioritized cards based solely on factual timing/context (zero health judgments).

---

## 4. SQLite Schema `v2` & Atomic `v1 -> v2` Migration Contract

### 4.1 Why `v1 -> v2` Requires SQLite Table Rebuild
In `v1`, `events.kind` has an immutable `CHECK(kind IN ('feed', 'diaper', 'sleep'))` constraint (`SQLiteEventStore.swift:684`). SQLite `ALTER TABLE` cannot widen a `CHECK` constraint or add a `NOT NULL` foreign key cleanly without a rebuild.

### 4.2 Atomic Migration Procedure (`PRAGMA user_version`: `1 -> 2`)
Executed inside `SQLiteEventStore.migrateIfNeeded(_:)`:
1. Execute `PRAGMA foreign_keys = OFF;` (must occur outside transaction per SQLite spec).
2. `BEGIN IMMEDIATE;`
3. Create `babies` table and insert one implicit default baby row (`id = '00000000-0000-0000-0000-000000000001'` or generated UUID stored in `preferences.active_baby_id`, migrating `optionalBabyNickname` from `v1` preferences JSON into `babies.nickname`).
4. Create `events_v2` with expanded columns and widened `CHECK(kind IN ('feed', 'diaper', 'sleep', 'tummy_time'))`, referencing `babies(id) ON DELETE CASCADE`.
5. Copy all existing `v1` rows from `events` into `events_v2` attaching `default_baby_id` and `NULL` for new optional columns (100% lossless!).
6. `DROP TABLE events; ALTER TABLE events_v2 RENAME TO events;`
7. Recreate indexes on `events`:
   - `idx_events_baby_active_order (baby_id, deleted_at_utc, occurred_at_utc DESC, id DESC)`
   - `idx_events_baby_kind_active (baby_id, kind, deleted_at_utc, occurred_at_utc DESC, id DESC)`
   - `idx_events_legacy_source (baby_id, legacy_source_id) WHERE legacy_source_id IS NOT NULL`
8. Rebuild `active_sleep_draft` to include `baby_id TEXT NOT NULL` and `tags_json TEXT NOT NULL DEFAULT '[]'`, preserving any in-progress v1 timer!
9. Create new tables:
   - `active_feed_draft` (singleton per baby or singleton `id = 1`)
   - `care_items` (`id`, `baby_id`, `name`, `category`, `action_verb`, `pediatrician_note`, `is_pinned`, `is_archived`, `template_key`, `created_at_utc`, `updated_at_utc`, `revision`)
   - `care_entries` (`id`, `baby_id`, `item_id`, `item_name_snapshot`, `category_snapshot`, `action_verb`, `recorded_at_utc`, `entered_tz`, `entered_offset_sec`, `logged_by_name`, `note`, `idempotency_key UNIQUE`, `created_at_utc`, `updated_at_utc`, `deleted_at_utc`, `revision`)
   - `outbox_ops` (`op_id TEXT PRIMARY KEY`, `entity_type TEXT NOT NULL`, `entity_id TEXT NOT NULL`, `base_rev INTEGER NOT NULL`, `op_kind TEXT NOT NULL`, `payload_json TEXT NOT NULL`, `state TEXT NOT NULL`, `attempt_count INTEGER NOT NULL DEFAULT 0`, `created_at_utc REAL NOT NULL`, `updated_at_utc REAL NOT NULL`) — dormant in R1 (`0` rows written while cloud sync is off), ready for R2!
   - `sync_metadata` (`key TEXT PRIMARY KEY`, `value TEXT NOT NULL`, `updated_at_utc REAL NOT NULL`)
10. Run `PRAGMA foreign_key_check;` — throw & `ROLLBACK` if any violation exists.
11. `PRAGMA user_version = 2; COMMIT;`
12. Re-enable `PRAGMA foreign_keys = ON;`.

### 4.3 Mandatory Migration Test Matrix
- Fresh install (`v0 -> v2`) directly creates v2 schema cleanly.
- Existing `v1` database populated with feeds, diapers, sleeps, soft-deleted rows, active sleep draft, and `UserPreferences` (with nickname) migrates to `v2` with **0 dropped rows**, **exact UTC/TZ fidelity**, preserved active sleep timer, and migrated nickname.
- Unsupported future schema (`user_version = 99`) fails safely with `StorageError.migrationFailed` without corrupting the file.

---

## 5. Portable Backup/Restore & Legacy Web App Importer

### 5.1 Native iOS Backup Envelope (`LittleRhythmBackupV2`)
- **Unencrypted JSON format (`schemaVersion = 2`):**
  - `app: "little-rhythm-ios"`, `schemaVersion: 2`, `exportedAtUtc`, `appVersion`
  - `babies: [BabyProfile]`, `events: [BabyEvent]`, `careItems: [CareItem]`, `careEntries: [CareEntry]`, `preferences: UserPreferences`
  - Never includes transient active timer drafts or ephemeral UI state.
- **Optional Passphrase-Encrypted Format (`.mrbak` / `.json` encrypted envelope):**
  - Pure Apple `CryptoKit` + `CommonCrypto` (`CCKeyDerivationPBKDF` PBKDF2-HMAC-SHA256, `600_000` iterations, 32-byte random salt, 12-byte random AES-GCM nonce, authenticated ciphertext + 16-byte tag, associated data = header metadata).
  - Plain JSON wrapper: `{ "format": "little-rhythm-encrypted-backup", "version": 1, "kdf": "pbkdf2-sha256", "iterations": 600000, "saltB64": "...", "nonceB64": "...", "ciphertextB64": "...", "tagB64": "..." }`.
  - Wrong passphrase fails authentically via `AES.GCM.open` without partial state mutation.
- **Restore Modes:**
  - User previews decoded summary (`X zapisa, Y stavki nege`) before committing.
  - Supports **Merge** (deduplicating by UUID, preserving higher revision or skipping identical) or **Replace All** (explicit double-confirm, atomic transaction).
  - Temporary export/import staging files are created inside `tmp/exports` (`0o700`, `isExcludedFromBackup = true`) and purged on sheet dismiss, app backgrounding, and next launch.

### 5.2 One-Way Legacy Mali Ritam Web App JSON Importer
Reads the exact Web App `BackupPayload` (`src/types/baby.ts:153-161`):
```json
{ "app": "mali-ritam", "version": 1, "exportedAt": "...", "profile": {...}, "logs": [...], "careTherapy": {...} }
```
- **Mapping Rules:**
  - `SleepLog` -> `.sleep(SleepDetails(endedAtUtc:, tags:, note:))` (validates `endTime > startTime` and `<= 24h`; flags invalid rows in preview instead of silently dropping).
  - `FeedLog` -> `.feed(FeedDetails(method:, breastSide:, leftDurationSeconds:, rightDurationSeconds:, endedAtUtc:, bottleContent:, volumeMl:, note:))`.
  - `DiaperLog` -> `.diaper(DiaperDetails(diaperType:, stoolNote:, note:))`.
  - `CareLog (careType == "tummy_time")` -> `.tummyTime(TummyTimeDetails(durationMinutes:, note:))`.
  - `CareLog (careType == "vitamin_d")` -> mapped to `CareItem(templateKey: .vitaminD)` + `CareEntry` (deduplicated against `careTherapy.entries` via `legacyLogId`, matching Web's deduplication rule!).
  - `CareTherapyState.items` & `.entries` -> mapped to native `CareItem` & `CareEntry` (`opt-in checkbox` in import preview, off or clearly labeled as private local care items).
  - `BabyProfile` -> optional opt-in toggle to copy `name`, `birthDate`, `feedingMode`, `volumeUnit` into the active iOS `BabyProfile`.
- **Safety Invariants:**
  - Entries marked `isSample: true` or `id.hasPrefix("demo_")` are **excluded by default** (with an informative count in the preview).
  - Deterministic `legacySourceId` prevents duplicate records if the user runs the import twice.
  - Atomic transaction: any persistence failure rolls back completely, leaving existing local records untouched.

### 5.3 Free Competitor CSV Importer (`NaraHuckleberryCSVImporter`)
- Auto-detects standard exported CSV headers from **Nara Baby** and **Huckleberry**, mapping Feed (breast/bottle/side/volume/duration), Diaper (wet/dirty/both), and Sleep (start/end) rows into canonical `BabyEvent`s.
- Displays a pre-commit summary (`mapped`, `skipped/unsupported`, `duplicates`) with deterministic `legacySourceId` hashing (preventing duplicate rows on re-import) and full atomic rollback on persistence errors.
- Strictly local, zero network traffic, never imports clinical judgments or unsupported medication dosing rows automatically.

---

## 6. Release 2 Sync-Ready Contract (Architecture Only — Dormant in R1)

To ensure Release 2 multi-device sharing never forces a UI or database rewrite:
1. **`EventRepository` + `CareRepository` Protocols:** All SwiftUI views talk exclusively to `AppStore` -> domain services -> repository protocols.
2. **Transact-with-Outbox Hook:** `SQLiteEventStore` exposes an optional `recordOutboxMutations: Bool` flag (default `false` in R1). When cloud sync is enabled in R2, every mutation writes the entity row + `outbox_ops` row inside the **same `BEGIN IMMEDIATE ... COMMIT` transaction**.
3. **Pluggable `SyncEngine` Protocol:**
   ```swift
   public protocol SyncEngine: Sendable {
       var status: SyncStatus { get async }
       func pullDelta() async throws -> SyncPullResult
       func pushPendingOutbox() async throws -> SyncPushResult
       func resetLocalSyncState() async throws
   }
   ```
   - R1 injects `LocalOnlySyncEngine` (no-op, zero network code paths linked).
   - R2 plugs in either **`SupabaseSyncEngine`** (Frankfurt `eu-central-1`, verified email OTP, Postgres RLS, projected 24h caregiver views, 24h offline caregiver lease, monotonic household `change_seq`, explicit conflict resolution UI) OR **`CloudKitSyncEngine`** (`CKSyncEngine` + `CKShare`), without changing any SwiftUI logging screens.
4. **Hard Privacy Boundary for R2:** `care_items` and `care_entries` (`Nega i terapija`) NEVER enter shared caregiver projections by default.
