import Foundation

extension SQLiteEventStore {
    static let v1ToV2BabiesDDL = """
        CREATE TABLE IF NOT EXISTS babies (
            id TEXT PRIMARY KEY NOT NULL,
            nickname TEXT,
            birth_date_iso TEXT,
            manual_stage TEXT CHECK(
                manual_stage IS NULL OR manual_stage IN ('month_1', 'circadian_bridge', 'steady_rhythm')
            ),
            feeding_mode TEXT NOT NULL DEFAULT 'combo' CHECK(
                feeding_mode IN ('breastfeeding', 'formula', 'combo')
            ),
            volume_unit TEXT NOT NULL DEFAULT 'ml' CHECK(volume_unit IN ('ml', 'oz')),
            created_at_utc REAL NOT NULL,
            updated_at_utc REAL NOT NULL,
            archived_at_utc REAL
        );
        """

    static let v1ToV2EventsTableDDL = """
        CREATE TABLE events_v2 (
            id TEXT PRIMARY KEY NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            kind TEXT NOT NULL CHECK(kind IN ('feed', 'diaper', 'sleep', 'tummy_time')),
            occurred_at_utc REAL NOT NULL,
            entered_tz TEXT NOT NULL,
            entered_offset_sec INTEGER NOT NULL,
            ended_at_utc REAL,
            feed_method TEXT CHECK(feed_method IS NULL OR feed_method IN ('breast', 'bottle')),
            breast_side TEXT CHECK(breast_side IS NULL OR breast_side IN ('left', 'right', 'both')),
            left_duration_sec INTEGER,
            right_duration_sec INTEGER,
            bottle_content TEXT CHECK(
                bottle_content IS NULL OR bottle_content IN ('breast_milk', 'formula')
            ),
            volume_ml INTEGER,
            diaper_type TEXT CHECK(diaper_type IS NULL OR diaper_type IN ('wet', 'dirty', 'both')),
            stool_note TEXT CHECK(
                stool_note IS NULL OR stool_note IN ('mustard', 'yellow_green', 'seedy', 'brown')
            ),
            sleep_tags_json TEXT NOT NULL DEFAULT '[]',
            tummy_duration_min INTEGER,
            note TEXT,
            created_at_utc REAL NOT NULL,
            updated_at_utc REAL NOT NULL,
            deleted_at_utc REAL,
            revision INTEGER NOT NULL DEFAULT 1,
            origin_device_id TEXT,
            legacy_source_id TEXT
        );
        """

    static let v1ToV2CopyEventsSQL = """
        INSERT INTO events_v2 (
            id, baby_id, kind, occurred_at_utc, entered_tz, entered_offset_sec,
            ended_at_utc, feed_method, breast_side, left_duration_sec, right_duration_sec,
            bottle_content, volume_ml, diaper_type, stool_note, sleep_tags_json,
            tummy_duration_min, note, created_at_utc, updated_at_utc, deleted_at_utc,
            revision, origin_device_id, legacy_source_id
        )
        SELECT
            id, ?, kind, occurred_at_utc, entered_tz, entered_offset_sec,
            ended_at_utc, feed_method, breast_side, NULL, NULL,
            NULL, volume_ml, diaper_type, NULL, '[]',
            NULL, NULL, created_at_utc, updated_at_utc, deleted_at_utc,
            revision, NULL, NULL
        FROM events;
        """

    static let v1ToV2EventsSwapDDL = """
        DROP TABLE events;
        ALTER TABLE events_v2 RENAME TO events;

        CREATE INDEX IF NOT EXISTS idx_events_baby_active_order
            ON events (baby_id, deleted_at_utc, occurred_at_utc DESC, id DESC);

        CREATE INDEX IF NOT EXISTS idx_events_baby_kind_active
            ON events (baby_id, kind, deleted_at_utc, occurred_at_utc DESC, id DESC);

        CREATE INDEX IF NOT EXISTS idx_events_legacy_source
            ON events (baby_id, legacy_source_id) WHERE legacy_source_id IS NOT NULL;
        """

    static let v1ToV2SleepDraftTableDDL = """
        CREATE TABLE active_sleep_draft_v2 (
            singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
            id TEXT NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            started_at_utc REAL NOT NULL,
            entered_tz TEXT NOT NULL,
            entered_offset_sec INTEGER NOT NULL,
            tags_json TEXT NOT NULL DEFAULT '[]',
            created_at_utc REAL NOT NULL
        );
        """

    static let v1ToV2CopySleepDraftSQL = """
        INSERT INTO active_sleep_draft_v2 (
            singleton_id, id, baby_id, started_at_utc, entered_tz,
            entered_offset_sec, tags_json, created_at_utc
        )
        SELECT
            singleton_id, id, ?, started_at_utc, entered_tz,
            entered_offset_sec, '[]', created_at_utc
        FROM active_sleep_draft;
        """

    static let v2TablesDDL = """
        \(v1ToV2BabiesDDL)

        CREATE TABLE IF NOT EXISTS events (
            id TEXT PRIMARY KEY NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            kind TEXT NOT NULL CHECK(kind IN ('feed', 'diaper', 'sleep', 'tummy_time')),
            occurred_at_utc REAL NOT NULL,
            entered_tz TEXT NOT NULL,
            entered_offset_sec INTEGER NOT NULL,
            ended_at_utc REAL,
            feed_method TEXT CHECK(feed_method IS NULL OR feed_method IN ('breast', 'bottle')),
            breast_side TEXT CHECK(breast_side IS NULL OR breast_side IN ('left', 'right', 'both')),
            left_duration_sec INTEGER,
            right_duration_sec INTEGER,
            bottle_content TEXT CHECK(
                bottle_content IS NULL OR bottle_content IN ('breast_milk', 'formula')
            ),
            volume_ml INTEGER,
            diaper_type TEXT CHECK(diaper_type IS NULL OR diaper_type IN ('wet', 'dirty', 'both')),
            stool_note TEXT CHECK(
                stool_note IS NULL OR stool_note IN ('mustard', 'yellow_green', 'seedy', 'brown')
            ),
            sleep_tags_json TEXT NOT NULL DEFAULT '[]',
            tummy_duration_min INTEGER,
            note TEXT,
            created_at_utc REAL NOT NULL,
            updated_at_utc REAL NOT NULL,
            deleted_at_utc REAL,
            revision INTEGER NOT NULL DEFAULT 1,
            origin_device_id TEXT,
            legacy_source_id TEXT
        );

        CREATE INDEX IF NOT EXISTS idx_events_baby_active_order
            ON events (baby_id, deleted_at_utc, occurred_at_utc DESC, id DESC);

        CREATE INDEX IF NOT EXISTS idx_events_baby_kind_active
            ON events (baby_id, kind, deleted_at_utc, occurred_at_utc DESC, id DESC);

        CREATE INDEX IF NOT EXISTS idx_events_legacy_source
            ON events (baby_id, legacy_source_id) WHERE legacy_source_id IS NOT NULL;

        CREATE TABLE IF NOT EXISTS active_sleep_draft (
            singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
            id TEXT NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            started_at_utc REAL NOT NULL,
            entered_tz TEXT NOT NULL,
            entered_offset_sec INTEGER NOT NULL,
            tags_json TEXT NOT NULL DEFAULT '[]',
            created_at_utc REAL NOT NULL,
            boot_session_id TEXT,
            started_monotonic_sec REAL
        );

        CREATE TABLE IF NOT EXISTS active_feed_draft (
            singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
            id TEXT NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            started_at_utc REAL NOT NULL,
            entered_tz TEXT NOT NULL,
            entered_offset_sec INTEGER NOT NULL,
            active_side TEXT NOT NULL CHECK(active_side IN ('left', 'right')),
            is_paused INTEGER NOT NULL DEFAULT 0 CHECK(is_paused IN (0, 1)),
            last_resumed_at_utc REAL,
            left_accumulated_sec INTEGER NOT NULL DEFAULT 0,
            right_accumulated_sec INTEGER NOT NULL DEFAULT 0,
            created_at_utc REAL NOT NULL,
            boot_session_id TEXT,
            last_resumed_monotonic_sec REAL
        );

        CREATE TABLE IF NOT EXISTS care_items (
            id TEXT PRIMARY KEY NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            category TEXT CHECK(
                category IS NULL OR category IN ('skin_care', 'drops', 'supplement', 'medication', 'other')
            ),
            action_verb TEXT NOT NULL CHECK(action_verb IN ('giving', 'applying')),
            pediatrician_note TEXT,
            is_pinned INTEGER NOT NULL DEFAULT 0 CHECK(is_pinned IN (0, 1)),
            is_archived INTEGER NOT NULL DEFAULT 0 CHECK(is_archived IN (0, 1)),
            template_key TEXT CHECK(
                template_key IS NULL OR template_key IN ('vitamin_d', 'diaper_cream', 'saline_nose')
            ),
            created_at_utc REAL NOT NULL,
            updated_at_utc REAL NOT NULL,
            revision INTEGER NOT NULL DEFAULT 1
        );

        CREATE INDEX IF NOT EXISTS idx_care_items_baby_active
            ON care_items (baby_id, is_archived, is_pinned DESC, updated_at_utc DESC);

        CREATE TABLE IF NOT EXISTS care_entries (
            id TEXT PRIMARY KEY NOT NULL,
            baby_id TEXT NOT NULL REFERENCES babies(id) ON DELETE CASCADE,
            item_id TEXT NOT NULL REFERENCES care_items(id) ON DELETE CASCADE,
            item_name_snapshot TEXT NOT NULL,
            category_snapshot TEXT CHECK(
                category_snapshot IS NULL
                OR category_snapshot IN ('skin_care', 'drops', 'supplement', 'medication', 'other')
            ),
            action_verb TEXT NOT NULL CHECK(action_verb IN ('giving', 'applying')),
            recorded_at_utc REAL NOT NULL,
            entered_tz TEXT NOT NULL,
            entered_offset_sec INTEGER NOT NULL,
            logged_by_name TEXT,
            note TEXT,
            idempotency_key TEXT NOT NULL UNIQUE,
            created_at_utc REAL NOT NULL,
            updated_at_utc REAL NOT NULL,
            deleted_at_utc REAL,
            revision INTEGER NOT NULL DEFAULT 1,
            origin_device_id TEXT,
            legacy_source_id TEXT
        );

        CREATE INDEX IF NOT EXISTS idx_care_entries_baby_active_order
            ON care_entries (baby_id, deleted_at_utc, recorded_at_utc DESC, id DESC);

        CREATE INDEX IF NOT EXISTS idx_care_entries_item_active_order
            ON care_entries (item_id, deleted_at_utc, recorded_at_utc DESC);

        CREATE TABLE IF NOT EXISTS outbox_ops (
            op_id TEXT PRIMARY KEY NOT NULL,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            base_rev INTEGER NOT NULL,
            op_kind TEXT NOT NULL CHECK(op_kind IN ('upsert', 'soft_delete', 'restore')),
            payload_json TEXT NOT NULL,
            state TEXT NOT NULL CHECK(state IN ('pending', 'in_flight', 'acked', 'failed')),
            attempt_count INTEGER NOT NULL DEFAULT 0,
            created_at_utc REAL NOT NULL,
            updated_at_utc REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS sync_metadata (
            key TEXT PRIMARY KEY NOT NULL,
            value TEXT NOT NULL,
            updated_at_utc REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS preferences (
            singleton_id INTEGER PRIMARY KEY CHECK(singleton_id = 1),
            payload_json TEXT NOT NULL,
            updated_at_utc REAL NOT NULL
        );
        """
}
