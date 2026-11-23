import { neon, type NeonQueryFunction } from "@neondatabase/serverless";
import {
  ActiveFeedTimer,
  ActiveSleepTimer,
  ActiveTimers,
  BabyProfile,
  BreastSide,
  CareLog,
  DiaperLog,
  FeedLog,
  SleepLog,
  SleepTag,
  TrackerLog,
} from "@/types/baby";
import { getDefaultBirthDateIso } from "@/lib/serbian";
import { MAIN_HOUSEHOLD_ID } from "@/lib/workspace";
import { DEFAULT_PARENT_PIN, hashPin } from "@/lib/pin-hash";

export const DEFAULT_HOUSEHOLD_ID = MAIN_HOUSEHOLD_ID;
export { DEFAULT_PARENT_PIN, hashPin };

/**
 * Vraća true kada okruženje mora da koristi potpuno izolovano sintetičko skladište
 * umesto produkcione baze (Vercel preview bez posebnog PREVIEW_DATABASE_URL,
 * lokalni izolovani pregled MALI_RITAM_ISOLATED_PREVIEW=1, ili test izvršavanje).
 */
export function isIsolatedPreviewRuntime(): boolean {
  if (process.env.MALI_RITAM_ISOLATED_PREVIEW === "1") return true;
  if (process.env.NODE_ENV === "test") return true;

  if (process.env.VERCEL_ENV === "preview") {
    const previewUrl = process.env.PREVIEW_DATABASE_URL?.trim();
    const prodUrl = process.env.DATABASE_URL?.trim();
    // Ako Preview nema posebne DB kredencijale različite od produkcije,
    // NIKADA ne povezuj Preview na deljeni produkcioni DATABASE_URL.
    if (!previewUrl || previewUrl === prodUrl) {
      return true;
    }
  }

  return false;
}

export function resolveDatabaseUrl(): string | null {
  if (isIsolatedPreviewRuntime()) {
    return null;
  }
  if (process.env.VERCEL_ENV === "preview") {
    return process.env.PREVIEW_DATABASE_URL?.trim() || null;
  }
  return process.env.DATABASE_URL?.trim() || null;
}

export interface HouseholdRow {
  id: string;
  baby_name: string;
  birth_date: string;
  feeding_mode: string;
  unit_pref: string;
  edit_pin_hash: string;
  vitamin_d_reminder: boolean;
  theme_preference: string;
  onboarding_complete: boolean;
  is_sample_data: boolean;
  active_timers: ActiveTimers | null;
  updated_at: string;
}

export interface CareEventRow {
  id: string;
  household_id: string;
  event_type: string;
  started_at: string;
  ended_at: string | null;
  payload: Record<string, unknown>;
  is_sample: boolean;
  deleted_at: string | null;
  updated_at: string;
}

export function getSql(): NeonQueryFunction<false, false> {
  const databaseUrl = resolveDatabaseUrl();
  if (!databaseUrl) {
    throw new Error(
      "Baza podataka nije povezana u izolovanom okruženju bez posebnih kredencijala."
    );
  }
  return neon(databaseUrl);
}

let schemaPromise: Promise<void> | null = null;

export async function ensureDatabaseSchema(): Promise<void> {
  if (!schemaPromise) {
    schemaPromise = (async () => {
      const sql = getSql();
      await sql.query(`
        CREATE TABLE IF NOT EXISTS households (
          id TEXT PRIMARY KEY,
          baby_name TEXT NOT NULL DEFAULT '',
          birth_date TEXT NOT NULL DEFAULT '',
          feeding_mode TEXT NOT NULL DEFAULT 'breastfeeding',
          unit_pref TEXT NOT NULL DEFAULT 'ml',
          edit_pin_hash TEXT NOT NULL DEFAULT '',
          vitamin_d_reminder BOOLEAN NOT NULL DEFAULT TRUE,
          theme_preference TEXT NOT NULL DEFAULT 'auto',
          onboarding_complete BOOLEAN NOT NULL DEFAULT FALSE,
          is_sample_data BOOLEAN NOT NULL DEFAULT FALSE,
          active_timers JSONB NOT NULL DEFAULT '{"sleep":null,"feed":null}'::jsonb,
          updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        );
      `);

      await sql.query(`
        ALTER TABLE households
          ADD COLUMN IF NOT EXISTS vitamin_d_reminder BOOLEAN NOT NULL DEFAULT TRUE,
          ADD COLUMN IF NOT EXISTS theme_preference TEXT NOT NULL DEFAULT 'auto',
          ADD COLUMN IF NOT EXISTS onboarding_complete BOOLEAN NOT NULL DEFAULT FALSE,
          ADD COLUMN IF NOT EXISTS is_sample_data BOOLEAN NOT NULL DEFAULT FALSE,
          ADD COLUMN IF NOT EXISTS active_timers JSONB NOT NULL DEFAULT '{"sleep":null,"feed":null}'::jsonb;
      `);

      await sql.query(`
        CREATE TABLE IF NOT EXISTS care_events (
          id TEXT PRIMARY KEY,
          household_id TEXT NOT NULL,
          event_type TEXT NOT NULL,
          started_at TIMESTAMPTZ NOT NULL,
          ended_at TIMESTAMPTZ,
          payload JSONB NOT NULL DEFAULT '{}'::jsonb,
          is_sample BOOLEAN NOT NULL DEFAULT FALSE,
          deleted_at TIMESTAMPTZ,
          updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        );
      `);

      await sql.query(`
        CREATE INDEX IF NOT EXISTS idx_care_events_household_started
        ON care_events (household_id, started_at DESC);
      `);

      await sql.query(`
        CREATE INDEX IF NOT EXISTS idx_care_events_household_updated
        ON care_events (household_id, updated_at DESC);
      `);

      const defaultBirth = getDefaultBirthDateIso();
      await sql.query(
        `
        INSERT INTO households (
          id,
          baby_name,
          birth_date,
          feeding_mode,
          unit_pref,
          edit_pin_hash,
          vitamin_d_reminder,
          theme_preference,
          onboarding_complete,
          is_sample_data,
          active_timers
        )
        VALUES ($1, '', $2, 'breastfeeding', 'ml', $3, TRUE, 'auto', FALSE, FALSE, '{"sleep":null,"feed":null}'::jsonb)
        ON CONFLICT (id) DO NOTHING;
        `,
        [DEFAULT_HOUSEHOLD_ID, defaultBirth, hashPin(DEFAULT_PARENT_PIN)]
      );
    })().catch((err) => {
      schemaPromise = null;
      throw err;
    });
  }
  return schemaPromise;
}

export async function ensureHouseholdRow(
  householdId: string = DEFAULT_HOUSEHOLD_ID
): Promise<HouseholdRow> {
  const sql = getSql();
  const rows = (await sql.query(
    `SELECT * FROM households WHERE id = $1 LIMIT 1`,
    [householdId]
  )) as HouseholdRow[];

  if (rows.length > 0) {
    return rows[0];
  }

  const defaultBirth = getDefaultBirthDateIso();
  const inserted = (await sql.query(
    `
    INSERT INTO households (
      id,
      baby_name,
      birth_date,
      feeding_mode,
      unit_pref,
      edit_pin_hash,
      vitamin_d_reminder,
      theme_preference,
      onboarding_complete,
      is_sample_data,
      active_timers
    )
    VALUES ($1, '', $2, 'breastfeeding', 'ml', $3, TRUE, 'auto', FALSE, FALSE, '{"sleep":null,"feed":null}'::jsonb)
    ON CONFLICT (id) DO UPDATE SET id = EXCLUDED.id
    RETURNING *;
    `,
    [householdId, defaultBirth, hashPin(DEFAULT_PARENT_PIN)]
  )) as HouseholdRow[];

  return inserted[0];
}

export function householdRowToProfile(row: HouseholdRow): BabyProfile {
  const feedingMode =
    row.feeding_mode === "formula" || row.feeding_mode === "combo"
      ? row.feeding_mode
      : "breastfeeding";
  const volumeUnit = row.unit_pref === "oz" ? "oz" : "ml";
  const themePreference =
    row.theme_preference === "light" || row.theme_preference === "dark"
      ? row.theme_preference
      : "auto";

  return {
    name: row.baby_name ?? "",
    birthDate: row.birth_date || getDefaultBirthDateIso(),
    feedingMode,
    volumeUnit,
    vitaminDReminder: row.vitamin_d_reminder ?? true,
    themePreference,
    onboardingComplete: row.onboarding_complete ?? true,
    isSampleData: Boolean(row.is_sample_data),
  };
}

export function trackerLogToCareEventParams(
  log: TrackerLog,
  householdId: string,
  updatedAtIso?: string,
  forceSample?: boolean
): {
  id: string;
  householdId: string;
  eventType: string;
  startedAtIso: string;
  endedAtIso: string;
  payload: Record<string, unknown>;
  isSample: boolean;
  updatedAtIso: string;
} {
  const isSample = Boolean(
    forceSample ?? log.isSample ?? log.id.startsWith("demo_")
  );
  const resolvedUpdatedAt =
    updatedAtIso ||
    (log.updatedAt ? new Date(log.updatedAt).toISOString() : new Date().toISOString());

  if (log.kind === "sleep") {
    return {
      id: log.id,
      householdId,
      eventType: "sleep",
      startedAtIso: new Date(log.startTime).toISOString(),
      endedAtIso: new Date(log.endTime).toISOString(),
      payload: {
        tags: Array.isArray(log.tags) ? log.tags : [],
        ...(log.note ? { note: log.note } : {}),
      },
      isSample,
      updatedAtIso: resolvedUpdatedAt,
    };
  }

  if (log.kind === "feed") {
    return {
      id: log.id,
      householdId,
      eventType: "feed",
      startedAtIso: new Date(log.startTime).toISOString(),
      endedAtIso: new Date(log.endTime).toISOString(),
      payload: {
        feedType: log.feedType,
        ...(log.lastSide ? { lastSide: log.lastSide } : {}),
        ...(typeof log.leftDurationSec === "number"
          ? { leftDurationSec: log.leftDurationSec }
          : {}),
        ...(typeof log.rightDurationSec === "number"
          ? { rightDurationSec: log.rightDurationSec }
          : {}),
        ...(log.bottleContent ? { bottleContent: log.bottleContent } : {}),
        ...(typeof log.volumeMl === "number" ? { volumeMl: log.volumeMl } : {}),
        ...(log.note ? { note: log.note } : {}),
      },
      isSample,
      updatedAtIso: resolvedUpdatedAt,
    };
  }

  if (log.kind === "diaper") {
    const timeIso = new Date(log.time).toISOString();
    return {
      id: log.id,
      householdId,
      eventType: "diaper",
      startedAtIso: timeIso,
      endedAtIso: timeIso,
      payload: {
        diaperType: log.diaperType,
        ...(log.stoolNote ? { stoolNote: log.stoolNote } : {}),
        ...(log.note ? { note: log.note } : {}),
      },
      isSample,
      updatedAtIso: resolvedUpdatedAt,
    };
  }

  const careTimeIso = new Date(log.time).toISOString();
  return {
    id: log.id,
    householdId,
    eventType: log.careType,
    startedAtIso: careTimeIso,
    endedAtIso: careTimeIso,
    payload: {
      careType: log.careType,
      ...(typeof log.durationMin === "number"
        ? { durationMin: log.durationMin }
        : {}),
      ...(log.note ? { note: log.note } : {}),
    },
    isSample,
    updatedAtIso: resolvedUpdatedAt,
  };
}

export function careEventRowToTrackerLog(row: CareEventRow): TrackerLog | null {
  if (!row.ended_at) return null;

  const startMs = new Date(row.started_at).getTime();
  const endMs = new Date(row.ended_at).getTime();
  const updatedMs = new Date(row.updated_at).getTime();
  if (!Number.isFinite(startMs)) return null;

  const p = (row.payload ?? {}) as Record<string, unknown>;
  const note = typeof p.note === "string" && p.note.length > 0 ? p.note : undefined;
  const isSample = Boolean(row.is_sample);

  if (row.event_type === "sleep") {
    const sleep: SleepLog = {
      id: row.id,
      kind: "sleep",
      startTime: startMs,
      endTime: Number.isFinite(endMs) ? endMs : startMs,
      tags: Array.isArray(p.tags) ? (p.tags as SleepTag[]) : [],
      ...(note ? { note } : {}),
      updatedAt: Number.isFinite(updatedMs) ? updatedMs : Date.now(),
      isSample,
    };
    return sleep;
  }

  if (row.event_type === "feed") {
    const feedType = p.feedType === "bottle" ? "bottle" : "breast";
    const feed: FeedLog = {
      id: row.id,
      kind: "feed",
      startTime: startMs,
      endTime: Number.isFinite(endMs) ? endMs : startMs,
      feedType,
      ...(p.lastSide === "left" || p.lastSide === "right"
        ? { lastSide: p.lastSide }
        : {}),
      ...(typeof p.leftDurationSec === "number"
        ? { leftDurationSec: p.leftDurationSec }
        : {}),
      ...(typeof p.rightDurationSec === "number"
        ? { rightDurationSec: p.rightDurationSec }
        : {}),
      ...(p.bottleContent === "breast_milk" || p.bottleContent === "formula"
        ? { bottleContent: p.bottleContent }
        : {}),
      ...(typeof p.volumeMl === "number" ? { volumeMl: p.volumeMl } : {}),
      ...(note ? { note } : {}),
      updatedAt: Number.isFinite(updatedMs) ? updatedMs : Date.now(),
      isSample,
    };
    return feed;
  }

  if (row.event_type === "diaper") {
    const diaperType =
      p.diaperType === "dirty" || p.diaperType === "both" ? p.diaperType : "wet";
    const stoolNote =
      p.stoolNote === "mustard" ||
      p.stoolNote === "yellow_green" ||
      p.stoolNote === "seedy" ||
      p.stoolNote === "brown"
        ? p.stoolNote
        : undefined;
    const diaper: DiaperLog = {
      id: row.id,
      kind: "diaper",
      time: startMs,
      diaperType,
      ...(stoolNote ? { stoolNote } : {}),
      ...(note ? { note } : {}),
      updatedAt: Number.isFinite(updatedMs) ? updatedMs : Date.now(),
      isSample,
    };
    return diaper;
  }

  if (
    row.event_type === "tummy_time" ||
    row.event_type === "vitamin_d" ||
    row.event_type === "care"
  ) {
    const careType =
      row.event_type === "vitamin_d" || p.careType === "vitamin_d"
        ? "vitamin_d"
        : "tummy_time";
    const care: CareLog = {
      id: row.id,
      kind: "care",
      time: startMs,
      careType,
      ...(typeof p.durationMin === "number" ? { durationMin: p.durationMin } : {}),
      ...(note ? { note } : {}),
      updatedAt: Number.isFinite(updatedMs) ? updatedMs : Date.now(),
      isSample,
    };
    return care;
  }

  return null;
}

export function buildActiveTimersFromRows(
  activeTimerRows: CareEventRow[],
  fallbackTimers?: ActiveTimers | null
): ActiveTimers {
  let sleep: ActiveSleepTimer | null = null;
  let feed: ActiveFeedTimer | null = null;

  for (const row of activeTimerRows) {
    if (row.ended_at !== null || row.deleted_at !== null) continue;
    const startMs = new Date(row.started_at).getTime();
    if (!Number.isFinite(startMs)) continue;
    const p = (row.payload ?? {}) as Record<string, unknown>;

    if (row.event_type === "sleep" && !sleep) {
      sleep = {
        startTime: startMs,
        tags: Array.isArray(p.tags) ? (p.tags as SleepTag[]) : ["crib"],
      };
    } else if (row.event_type === "feed" && !feed) {
      const activeSide: BreastSide = p.activeSide === "right" ? "right" : "left";
      feed = {
        startTime: startMs,
        activeSide,
        isPaused: Boolean(p.isPaused),
        lastResumedAt:
          typeof p.lastResumedAt === "number" ? p.lastResumedAt : null,
        leftAccumSec:
          typeof p.leftAccumSec === "number" ? p.leftAccumSec : 0,
        rightAccumSec:
          typeof p.rightAccumSec === "number" ? p.rightAccumSec : 0,
      };
    }
  }

  return {
    sleep: sleep ?? fallbackTimers?.sleep ?? null,
    feed: feed ?? fallbackTimers?.feed ?? null,
  };
}
