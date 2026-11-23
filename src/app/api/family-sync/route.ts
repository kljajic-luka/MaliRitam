import { NextRequest, NextResponse } from "next/server";
import {
  DEFAULT_HOUSEHOLD_ID,
  DEFAULT_PARENT_PIN,
  ensureDatabaseSchema,
  ensureHouseholdRow,
  getSql,
  hashPin,
  isIsolatedPreviewRuntime,
  trackerLogToCareEventParams,
} from "@/lib/db";
import { requestContainsPrivateCareWrite } from "@/lib/care-auth";
import {
  getOrCreatePreviewBucket,
  resetPreviewHousehold,
  upsertPreviewEvent,
} from "@/lib/preview-store";
import { ActiveTimers, BabyProfile, TrackerLog } from "@/types/baby";
import { isSandboxHouseholdId, isValidHouseholdId } from "@/lib/workspace";

export const dynamic = "force-dynamic";
export const revalidate = 0;

interface RawEventInput {
  id: string;
  event_type: string;
  started_at: string;
  ended_at?: string | null;
  payload?: Record<string, unknown>;
  is_sample?: boolean;
  deleted_at?: string | null;
  updated_at?: string;
}

interface SyncRequestBody {
  action?: "sync" | "verify_pin" | "reset_sandbox";
  householdId?: string;
  pin?: string;
  newPin?: string;
  profile?: BabyProfile;
  activeTimers?: ActiveTimers;
  upserts?: Array<
    | TrackerLog
    | {
        log: TrackerLog;
        updatedAt?: string;
        isSample?: boolean;
      }
  >;
  rawEvents?: RawEventInput[];
  deletes?: Array<string | { id: string; deletedAt?: string }>;
  clearSampleData?: boolean;
  clearAllData?: boolean;
  [key: string]: unknown;
}

function isPinValid(inputPin: string, storedHash: string): boolean {
  const trimmed = inputPin.trim();
  if (!trimmed) return false;
  if (!storedHash) {
    return trimmed === DEFAULT_PARENT_PIN;
  }
  return hashPin(trimmed) === storedHash;
}

export async function POST(request: NextRequest) {
  try {
    let body: SyncRequestBody;
    try {
      body = (await request.json()) as SyncRequestBody;
    } catch {
      return NextResponse.json(
        { ok: false, error: "Neispravan format zahteva." },
        { status: 400 }
      );
    }

    const householdId =
      typeof body.householdId === "string" && body.householdId.trim()
        ? body.householdId.trim()
        : DEFAULT_HOUSEHOLD_ID;

    if (!isValidHouseholdId(householdId)) {
      return NextResponse.json(
        { ok: false, error: "Neispravan identifikator prostora." },
        { status: 400 }
      );
    }

    // BLOKADA CLOUD UPISA ZA „NEGA I TERAPIJA”:
    // Zajednički PIN i family-sync ruta nisu autorizacija za privatne zapise nege i terapije.
    if (requestContainsPrivateCareWrite(body)) {
      return NextResponse.json(
        {
          ok: false,
          cloudCareBlocked: true,
          code: "PIN_NOT_AUTHORIZED",
          error:
            "Podaci za Negu i terapiju su blokirani za cloud sinhronizaciju dok aplikacija ne dobije serversku prijavu roditeljskih naloga i proveru članstva u domaćinstvu.",
        },
        {
          status: 403,
          headers: {
            "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
          },
        }
      );
    }

    const isolatedPreview = isIsolatedPreviewRuntime();

    // Reset test poligona: briše ISKLJUČIVO "sandbox-*" prostore. Glavna porodica je zaštićena.
    if (body.action === "reset_sandbox") {
      if (!isSandboxHouseholdId(householdId)) {
        return NextResponse.json(
          { ok: false, error: "Resetovanje je dozvoljeno samo za test poligon." },
          { status: 403 }
        );
      }
      if (isolatedPreview) {
        resetPreviewHousehold(householdId);
      } else {
        await ensureDatabaseSchema();
        const sql = getSql();
        await sql.query(`DELETE FROM care_events WHERE household_id = $1`, [
          householdId,
        ]);
        await sql.query(`DELETE FROM households WHERE id = $1`, [householdId]);
      }
      return NextResponse.json(
        { ok: true, householdId },
        {
          headers: {
            "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
          },
        }
      );
    }

    const household = isolatedPreview
      ? getOrCreatePreviewBucket(householdId).household
      : (await ensureDatabaseSchema(), await ensureHouseholdRow(householdId));

    // PIN verification action (for existing sleep/feed/diaper parent mode)
    if (body.action === "verify_pin") {
      const candidate = typeof body.pin === "string" ? body.pin : "";
      if (!isPinValid(candidate, household.edit_pin_hash)) {
        return NextResponse.json(
          { ok: false, error: "Pogrešan PIN kod. Pokušaj ponovo." },
          { status: 403 }
        );
      }
      return NextResponse.json(
        { ok: true },
        {
          status: 200,
          headers: {
            "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
          },
        }
      );
    }

    // Parent-mode protection for any write operation
    const accessHeader = (
      request.headers.get("x-access-mode") ||
      request.headers.get("x-parent-mode") ||
      ""
    )
      .trim()
      .toLowerCase();

    const headerPin = request.headers.get("x-parent-pin") || "";
    const candidatePin =
      headerPin || (typeof body.pin === "string" ? body.pin : "");

    if (
      accessHeader === "family" ||
      accessHeader !== "parent" ||
      !isPinValid(candidatePin, household.edit_pin_hash)
    ) {
      return NextResponse.json(
        {
          ok: false,
          error:
            "Porodični pregled je samo za čitanje. Otključajte režim za roditelje pomoću PIN koda.",
        },
        { status: 403 }
      );
    }

    const nowIso = new Date().toISOString();

    let nextPinHash: string | null = null;
    if (typeof body.newPin === "string" && body.newPin.trim().length > 0) {
      const trimmedNewPin = body.newPin.trim();
      if (!/^\d{4}$/.test(trimmedNewPin)) {
        return NextResponse.json(
          { ok: false, error: "PIN kod mora imati tačno 4 cifre." },
          { status: 400 }
        );
      }
      nextPinHash = hashPin(trimmedNewPin);
    }

    if (isolatedPreview) {
      const bucket = getOrCreatePreviewBucket(householdId);

      if (body.clearSampleData) {
        for (const [id, ev] of bucket.events.entries()) {
          if (ev.is_sample) bucket.events.delete(id);
        }
        bucket.household.is_sample_data = false;
        bucket.household.updated_at = nowIso;
      }

      if (body.clearAllData) {
        for (const [id, ev] of bucket.events.entries()) {
          if (ev.is_sample) {
            bucket.events.delete(id);
          } else if (ev.deleted_at === null) {
            ev.deleted_at = nowIso;
            ev.updated_at = nowIso;
          }
        }
        bucket.household.is_sample_data = false;
        bucket.household.active_timers = { sleep: null, feed: null };
        bucket.household.updated_at = nowIso;
      }

      if (body.profile || nextPinHash) {
        const p = body.profile;
        if (p) {
          bucket.household.baby_name = p.name;
          bucket.household.birth_date = p.birthDate;
          bucket.household.feeding_mode = p.feedingMode;
          bucket.household.unit_pref = p.volumeUnit;
          bucket.household.vitamin_d_reminder = p.vitaminDReminder;
          bucket.household.theme_preference = p.themePreference;
          bucket.household.onboarding_complete = p.onboardingComplete;
          bucket.household.is_sample_data = p.isSampleData;
        }
        if (nextPinHash) {
          bucket.household.edit_pin_hash = nextPinHash;
        }
        bucket.household.updated_at = nowIso;
      }

      if (body.activeTimers) {
        const timers = body.activeTimers;
        bucket.household.active_timers = timers;
        bucket.household.updated_at = nowIso;

        const sleepTimerId = `timer_sleep_${householdId}`;
        if (timers.sleep) {
          upsertPreviewEvent(householdId, {
            id: sleepTimerId,
            household_id: householdId,
            event_type: "sleep",
            started_at: new Date(timers.sleep.startTime).toISOString(),
            ended_at: null,
            payload: { tags: timers.sleep.tags ?? [], isTimer: true },
            is_sample: false,
            deleted_at: null,
            updated_at: nowIso,
          });
        } else {
          const existing = bucket.events.get(sleepTimerId);
          if (existing && existing.deleted_at === null) {
            existing.deleted_at = nowIso;
            existing.updated_at = nowIso;
          }
        }

        const feedTimerId = `timer_feed_${householdId}`;
        if (timers.feed) {
          upsertPreviewEvent(householdId, {
            id: feedTimerId,
            household_id: householdId,
            event_type: "feed",
            started_at: new Date(timers.feed.startTime).toISOString(),
            ended_at: null,
            payload: {
              activeSide: timers.feed.activeSide,
              isPaused: timers.feed.isPaused,
              lastResumedAt: timers.feed.lastResumedAt,
              leftAccumSec: timers.feed.leftAccumSec,
              rightAccumSec: timers.feed.rightAccumSec,
              isTimer: true,
            },
            is_sample: false,
            deleted_at: null,
            updated_at: nowIso,
          });
        } else {
          const existing = bucket.events.get(feedTimerId);
          if (existing && existing.deleted_at === null) {
            existing.deleted_at = nowIso;
            existing.updated_at = nowIso;
          }
        }
      }

      if (Array.isArray(body.upserts)) {
        for (const item of body.upserts) {
          const log = "log" in item ? item.log : item;
          if (!log || typeof log !== "object" || typeof log.id !== "string") {
            continue;
          }
          const itemUpdatedAt = "log" in item ? item.updatedAt : undefined;
          const itemIsSample = "log" in item ? item.isSample : undefined;
          const row = trackerLogToCareEventParams(
            log,
            householdId,
            itemUpdatedAt,
            itemIsSample
          );
          upsertPreviewEvent(householdId, {
            id: row.id,
            household_id: row.householdId,
            event_type: row.eventType,
            started_at: row.startedAtIso,
            ended_at: row.endedAtIso,
            payload: row.payload,
            is_sample: row.isSample,
            deleted_at: null,
            updated_at: row.updatedAtIso,
          });
        }
      }

      if (Array.isArray(body.rawEvents)) {
        for (const ev of body.rawEvents) {
          if (!ev || typeof ev.id !== "string" || typeof ev.event_type !== "string") {
            continue;
          }
          upsertPreviewEvent(householdId, {
            id: ev.id,
            household_id: householdId,
            event_type: ev.event_type,
            started_at: ev.started_at,
            ended_at: ev.ended_at ?? null,
            payload: ev.payload ?? {},
            is_sample: Boolean(ev.is_sample),
            deleted_at: ev.deleted_at ?? null,
            updated_at: ev.updated_at || nowIso,
          });
        }
      }

      if (Array.isArray(body.deletes)) {
        for (const del of body.deletes) {
          const delId = typeof del === "string" ? del : del?.id;
          if (!delId) continue;
          const deletedAtIso =
            typeof del === "string" || !del.deletedAt ? nowIso : del.deletedAt;
          const existing = bucket.events.get(delId);
          if (existing) {
            existing.deleted_at = deletedAtIso;
            existing.updated_at = deletedAtIso;
          }
        }
      }

      return NextResponse.json(
        {
          ok: true,
          isolatedPreview: true,
          syncedAt: nowIso,
        },
        {
          status: 200,
          headers: {
            "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
          },
        }
      );
    }

    const sql = getSql();

    if (body.clearSampleData) {
      await sql.query(
        `DELETE FROM care_events WHERE household_id = $1 AND is_sample = TRUE`,
        [householdId]
      );
      await sql.query(
        `UPDATE households SET is_sample_data = FALSE, updated_at = $2::timestamptz WHERE id = $1`,
        [householdId, nowIso]
      );
    }

    if (body.clearAllData) {
      await sql.query(
        `DELETE FROM care_events WHERE household_id = $1 AND is_sample = TRUE`,
        [householdId]
      );
      await sql.query(
        `UPDATE care_events SET deleted_at = $2::timestamptz, updated_at = $2::timestamptz WHERE household_id = $1 AND deleted_at IS NULL`,
        [householdId, nowIso]
      );
      await sql.query(
        `UPDATE households SET is_sample_data = FALSE, active_timers = '{"sleep":null,"feed":null}'::jsonb, updated_at = $2::timestamptz WHERE id = $1`,
        [householdId, nowIso]
      );
    }

    if (body.profile || nextPinHash) {
      const p = body.profile;
      await sql.query(
        `
        UPDATE households
        SET
          baby_name = COALESCE($2, baby_name),
          birth_date = COALESCE($3, birth_date),
          feeding_mode = COALESCE($4, feeding_mode),
          unit_pref = COALESCE($5, unit_pref),
          vitamin_d_reminder = COALESCE($6, vitamin_d_reminder),
          theme_preference = COALESCE($7, theme_preference),
          onboarding_complete = COALESCE($8, onboarding_complete),
          is_sample_data = COALESCE($9, is_sample_data),
          edit_pin_hash = COALESCE($10, edit_pin_hash),
          updated_at = $11::timestamptz
        WHERE id = $1
        `,
        [
          householdId,
          p ? p.name : null,
          p ? p.birthDate : null,
          p ? p.feedingMode : null,
          p ? p.volumeUnit : null,
          p ? p.vitaminDReminder : null,
          p ? p.themePreference : null,
          p ? p.onboardingComplete : null,
          p ? p.isSampleData : null,
          nextPinHash,
          nowIso,
        ]
      );
    }

    if (body.activeTimers) {
      const timers = body.activeTimers;
      await sql.query(
        `
        UPDATE households
        SET active_timers = $2::jsonb, updated_at = $3::timestamptz
        WHERE id = $1
        `,
        [householdId, JSON.stringify(timers), nowIso]
      );

      if (timers.sleep) {
        const sleepTimerId = `timer_sleep_${householdId}`;
        const startedIso = new Date(timers.sleep.startTime).toISOString();
        await sql.query(
          `
          INSERT INTO care_events (
            id, household_id, event_type, started_at, ended_at, payload, is_sample, deleted_at, updated_at
          )
          VALUES ($1, $2, 'sleep', $3::timestamptz, NULL, $4::jsonb, FALSE, NULL, $5::timestamptz)
          ON CONFLICT (id) DO UPDATE SET
            event_type = EXCLUDED.event_type,
            started_at = EXCLUDED.started_at,
            ended_at = NULL,
            payload = EXCLUDED.payload,
            is_sample = FALSE,
            deleted_at = NULL,
            updated_at = EXCLUDED.updated_at
          `,
          [
            sleepTimerId,
            householdId,
            startedIso,
            JSON.stringify({ tags: timers.sleep.tags ?? [], isTimer: true }),
            nowIso,
          ]
        );
      } else {
        await sql.query(
          `
          UPDATE care_events
          SET deleted_at = $2::timestamptz, updated_at = $2::timestamptz
          WHERE household_id = $1
            AND event_type = 'sleep'
            AND ended_at IS NULL
            AND deleted_at IS NULL
          `,
          [householdId, nowIso]
        );
      }

      if (timers.feed) {
        const feedTimerId = `timer_feed_${householdId}`;
        const startedIso = new Date(timers.feed.startTime).toISOString();
        await sql.query(
          `
          INSERT INTO care_events (
            id, household_id, event_type, started_at, ended_at, payload, is_sample, deleted_at, updated_at
          )
          VALUES ($1, $2, 'feed', $3::timestamptz, NULL, $4::jsonb, FALSE, NULL, $5::timestamptz)
          ON CONFLICT (id) DO UPDATE SET
            event_type = EXCLUDED.event_type,
            started_at = EXCLUDED.started_at,
            ended_at = NULL,
            payload = EXCLUDED.payload,
            is_sample = FALSE,
            deleted_at = NULL,
            updated_at = EXCLUDED.updated_at
          `,
          [
            feedTimerId,
            householdId,
            startedIso,
            JSON.stringify({
              activeSide: timers.feed.activeSide,
              isPaused: timers.feed.isPaused,
              lastResumedAt: timers.feed.lastResumedAt,
              leftAccumSec: timers.feed.leftAccumSec,
              rightAccumSec: timers.feed.rightAccumSec,
              isTimer: true,
            }),
            nowIso,
          ]
        );
      } else {
        await sql.query(
          `
          UPDATE care_events
          SET deleted_at = $2::timestamptz, updated_at = $2::timestamptz
          WHERE household_id = $1
            AND event_type = 'feed'
            AND ended_at IS NULL
            AND deleted_at IS NULL
          `,
          [householdId, nowIso]
        );
      }
    }

    if (Array.isArray(body.upserts)) {
      for (const item of body.upserts) {
        const log = "log" in item ? item.log : item;
        if (!log || typeof log !== "object" || typeof log.id !== "string") {
          continue;
        }
        const itemUpdatedAt = "log" in item ? item.updatedAt : undefined;
        const itemIsSample = "log" in item ? item.isSample : undefined;

        const row = trackerLogToCareEventParams(
          log,
          householdId,
          itemUpdatedAt,
          itemIsSample
        );

        await sql.query(
          `
          INSERT INTO care_events (
            id, household_id, event_type, started_at, ended_at, payload, is_sample, deleted_at, updated_at
          )
          VALUES ($1, $2, $3, $4::timestamptz, $5::timestamptz, $6::jsonb, $7, NULL, $8::timestamptz)
          ON CONFLICT (id) DO UPDATE SET
            event_type = EXCLUDED.event_type,
            started_at = EXCLUDED.started_at,
            ended_at = EXCLUDED.ended_at,
            payload = EXCLUDED.payload,
            is_sample = EXCLUDED.is_sample,
            deleted_at = NULL,
            updated_at = EXCLUDED.updated_at
          WHERE EXCLUDED.updated_at >= care_events.updated_at
          `,
          [
            row.id,
            row.householdId,
            row.eventType,
            row.startedAtIso,
            row.endedAtIso,
            JSON.stringify(row.payload),
            row.isSample,
            row.updatedAtIso,
          ]
        );
      }
    }

    if (Array.isArray(body.rawEvents)) {
      for (const ev of body.rawEvents) {
        if (!ev || typeof ev.id !== "string" || typeof ev.event_type !== "string") {
          continue;
        }
        const updatedIso = ev.updated_at || nowIso;
        await sql.query(
          `
          INSERT INTO care_events (
            id, household_id, event_type, started_at, ended_at, payload, is_sample, deleted_at, updated_at
          )
          VALUES ($1, $2, $3, $4::timestamptz, $5::timestamptz, $6::jsonb, $7, $8::timestamptz, $9::timestamptz)
          ON CONFLICT (id) DO UPDATE SET
            event_type = EXCLUDED.event_type,
            started_at = EXCLUDED.started_at,
            ended_at = EXCLUDED.ended_at,
            payload = EXCLUDED.payload,
            is_sample = EXCLUDED.is_sample,
            deleted_at = EXCLUDED.deleted_at,
            updated_at = EXCLUDED.updated_at
          WHERE EXCLUDED.updated_at >= care_events.updated_at
          `,
          [
            ev.id,
            householdId,
            ev.event_type,
            ev.started_at,
            ev.ended_at ?? null,
            JSON.stringify(ev.payload ?? {}),
            Boolean(ev.is_sample),
            ev.deleted_at ?? null,
            updatedIso,
          ]
        );
      }
    }

    if (Array.isArray(body.deletes)) {
      for (const del of body.deletes) {
        const delId = typeof del === "string" ? del : del?.id;
        if (!delId) continue;
        const deletedAtIso =
          typeof del === "string" || !del.deletedAt ? nowIso : del.deletedAt;
        await sql.query(
          `
          UPDATE care_events
          SET deleted_at = $3::timestamptz, updated_at = $3::timestamptz
          WHERE id = $1
            AND household_id = $2
            AND updated_at <= $3::timestamptz
          `,
          [delId, householdId, deletedAtIso]
        );
      }
    }

    return NextResponse.json(
      {
        ok: true,
        syncedAt: nowIso,
      },
      {
        status: 200,
        headers: {
          "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
        },
      }
    );
  } catch (err) {
    console.error("POST /api/family-sync error:", err);
    return NextResponse.json(
      {
        ok: false,
        error: "Sinhronizacija sa oblakom trenutno nije uspela.",
      },
      { status: 500 }
    );
  }
}
