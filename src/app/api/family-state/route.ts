import { NextRequest, NextResponse } from "next/server";
import {
  CareEventRow,
  DEFAULT_HOUSEHOLD_ID,
  buildActiveTimersFromRows,
  careEventRowToTrackerLog,
  ensureDatabaseSchema,
  ensureHouseholdRow,
  getSql,
  householdRowToProfile,
  isIsolatedPreviewRuntime,
} from "@/lib/db";
import { isPrivateCareEventType } from "@/lib/care-auth";
import { getOrCreatePreviewBucket } from "@/lib/preview-store";
import { TrackerLog } from "@/types/baby";
import { isValidHouseholdId } from "@/lib/workspace";

export const dynamic = "force-dynamic";
export const revalidate = 0;

export async function GET(request: NextRequest) {
  try {
    const { searchParams } = new URL(request.url);
    const householdId =
      searchParams.get("householdId")?.trim() || DEFAULT_HOUSEHOLD_ID;
    if (!isValidHouseholdId(householdId)) {
      return NextResponse.json(
        { ok: false, error: "Neispravan identifikator prostora." },
        { status: 400 }
      );
    }
    const sinceRaw = searchParams.get("since")?.trim() || null;

    let sinceIso: string | null = null;
    if (sinceRaw) {
      const parsed = new Date(sinceRaw);
      if (Number.isNaN(parsed.getTime())) {
        return NextResponse.json(
          { ok: false, error: "Neispravan parametar 'since'." },
          { status: 400 }
        );
      }
      sinceIso = parsed.toISOString();
    }

    let profile;
    let activeTimerRows: CareEventRow[] = [];
    let eventRows: CareEventRow[] = [];
    let deletedIds: string[] = [];

    if (isIsolatedPreviewRuntime()) {
      const bucket = getOrCreatePreviewBucket(householdId);
      profile = householdRowToProfile(bucket.household);
      const allRows = Array.from(bucket.events.values());

      activeTimerRows = allRows
        .filter((r) => r.ended_at === null && r.deleted_at === null)
        .sort(
          (a, b) =>
            new Date(b.updated_at).getTime() - new Date(a.updated_at).getTime()
        );

      const sinceMs = sinceIso ? new Date(sinceIso).getTime() : null;
      if (sinceMs !== null) {
        eventRows = allRows
          .filter(
            (r) =>
              r.ended_at !== null &&
              r.deleted_at === null &&
              new Date(r.updated_at).getTime() >= sinceMs
          )
          .sort(
            (a, b) =>
              new Date(b.started_at).getTime() - new Date(a.started_at).getTime()
          );
        deletedIds = allRows
          .filter(
            (r) =>
              r.ended_at !== null &&
              r.deleted_at !== null &&
              new Date(r.updated_at).getTime() >= sinceMs
          )
          .map((r) => r.id);
      } else {
        eventRows = allRows
          .filter((r) => r.ended_at !== null && r.deleted_at === null)
          .sort(
            (a, b) =>
              new Date(b.started_at).getTime() - new Date(a.started_at).getTime()
          );
      }
    } else {
      await ensureDatabaseSchema();
      const sql = getSql();
      const household = await ensureHouseholdRow(householdId);
      profile = householdRowToProfile(household);

      activeTimerRows = (await sql.query(
        `
        SELECT *
        FROM care_events
        WHERE household_id = $1
          AND ended_at IS NULL
          AND deleted_at IS NULL
        ORDER BY updated_at DESC
        `,
        [householdId]
      )) as CareEventRow[];

      if (sinceIso) {
        eventRows = (await sql.query(
          `
          SELECT *
          FROM care_events
          WHERE household_id = $1
            AND ended_at IS NOT NULL
            AND deleted_at IS NULL
            AND updated_at >= $2::timestamptz
          ORDER BY started_at DESC
          `,
          [householdId, sinceIso]
        )) as CareEventRow[];

        const deletedRows = (await sql.query(
          `
          SELECT id
          FROM care_events
          WHERE household_id = $1
            AND ended_at IS NOT NULL
            AND deleted_at IS NOT NULL
            AND updated_at >= $2::timestamptz
          `,
          [householdId, sinceIso]
        )) as Array<{ id: string }>;

        deletedIds = deletedRows.map((r) => r.id);
      } else {
        eventRows = (await sql.query(
          `
          SELECT *
          FROM care_events
          WHERE household_id = $1
            AND ended_at IS NOT NULL
            AND deleted_at IS NULL
          ORDER BY started_at DESC
          `,
          [householdId]
        )) as CareEventRow[];
      }
    }

    const activeTimers = buildActiveTimersFromRows(activeTimerRows);

    // PRIVATNOST: Porodični i neautorizovani odgovori NIKADA ne sadrže
    // privatne zapise „Nega i terapija” (uključujući vitamin_d i beleške pedijatra).
    const logs: TrackerLog[] = [];
    for (const row of eventRows) {
      if (isPrivateCareEventType(row.event_type, row.payload)) {
        continue;
      }
      const converted = careEventRowToTrackerLog(row);
      if (converted) logs.push(converted);
    }

    return NextResponse.json(
      {
        ok: true,
        householdId,
        isolatedPreview: isIsolatedPreviewRuntime(),
        isDelta: Boolean(sinceIso),
        serverTime: new Date().toISOString(),
        profile,
        activeTimers,
        activeTimerEvents: activeTimerRows,
        logs,
        deletedIds,
      },
      {
        status: 200,
        headers: {
          "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
        },
      }
    );
  } catch (err) {
    console.error("GET /api/family-state error:", err);
    return NextResponse.json(
      {
        ok: false,
        error: "Nije moguće učitati podatke iz oblaka.",
      },
      { status: 500 }
    );
  }
}
