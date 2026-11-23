import { describe, it, beforeEach } from "node:test";
import assert from "node:assert/strict";
import { NextRequest } from "next/server";
import {
  GET as careTherapyGet,
  POST as careTherapyPost,
  DELETE as careTherapyDelete,
} from "@/app/api/care-therapy/route";
import { GET as familyStateGet } from "@/app/api/family-state/route";
import { POST as familySyncPost } from "@/app/api/family-sync/route";
import { isIsolatedPreviewRuntime, resolveDatabaseUrl } from "@/lib/db";
import {
  resetAllPreviewStore,
  upsertPreviewEvent,
} from "@/lib/preview-store";

describe("Security & Preview Isolation — API routes", () => {
  beforeEach(() => {
    resetAllPreviewStore();
  });

  it("never connects to production DATABASE_URL in test or preview without separate PREVIEW_DATABASE_URL", () => {
    assert.equal(isIsolatedPreviewRuntime(), true);
    assert.equal(resolveDatabaseUrl(), null);
  });

  it("blocks unauthorized GET/POST/DELETE on /api/care-therapy (401)", async () => {
    const getRes = await careTherapyGet(
      new NextRequest("http://localhost:3100/api/care-therapy?householdId=sandbox-test")
    );
    assert.equal(getRes.status, 401);
    const getBody = (await getRes.json()) as Record<string, unknown>;
    assert.equal(getBody.ok, false);
    assert.equal(getBody.cloudCareBlocked, true);
    assert.equal("items" in getBody, false);
    assert.equal("entries" in getBody, false);

    const postRes = await careTherapyPost(
      new NextRequest("http://localhost:3100/api/care-therapy", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ householdId: "sandbox-test", name: "Lek" }),
      })
    );
    assert.equal(postRes.status, 401);

    const delRes = await careTherapyDelete(
      new NextRequest("http://localhost:3100/api/care-therapy", {
        method: "DELETE",
      })
    );
    assert.equal(delRes.status, 401);
  });

  it("rejects family read-only sessions (?pregled=porodica and x-access-mode: family) on /api/care-therapy (403)", async () => {
    const queryRes = await careTherapyGet(
      new NextRequest(
        "http://localhost:3100/api/care-therapy?pregled=porodica&householdId=sandbox-test"
      )
    );
    assert.equal(queryRes.status, 403);
    const queryBody = (await queryRes.json()) as Record<string, unknown>;
    assert.equal(queryBody.code, "FAMILY_READ_ONLY");
    assert.equal(queryBody.cloudCareBlocked, true);

    const headerRes = await careTherapyPost(
      new NextRequest("http://localhost:3100/api/care-therapy", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-access-mode": "family",
        },
        body: JSON.stringify({ householdId: "sandbox-test" }),
      })
    );
    assert.equal(headerRes.status, 403);
    const headerBody = (await headerRes.json()) as Record<string, unknown>;
    assert.equal(headerBody.code, "FAMILY_READ_ONLY");
  });

  it("rejects shared default PIN (2026) and spoofed x-access-mode: parent on /api/care-therapy (403)", async () => {
    const res = await careTherapyPost(
      new NextRequest("http://localhost:3100/api/care-therapy", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-access-mode": "parent",
          "x-parent-pin": "2026",
        },
        body: JSON.stringify({
          householdId: "sandbox-test",
          name: "Vitamin D",
        }),
      })
    );
    assert.equal(res.status, 403);
    const body = (await res.json()) as Record<string, unknown>;
    assert.equal(body.ok, false);
    assert.equal(body.code, "PIN_NOT_AUTHORIZED");
    assert.equal(body.cloudCareBlocked, true);
  });

  it("blocks writing private care payloads via /api/family-sync even with valid parent PIN (403)", async () => {
    const vitDSyncRes = await familySyncPost(
      new NextRequest("http://localhost:3100/api/family-sync", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-access-mode": "parent",
          "x-parent-pin": "2026",
        },
        body: JSON.stringify({
          action: "sync",
          householdId: "sandbox-test",
          upserts: [
            {
              log: {
                id: "care_vit_1",
                kind: "care",
                time: Date.now(),
                careType: "vitamin_d",
                note: "Privatno uputstvo pedijatra",
              },
            },
          ],
        }),
      })
    );
    assert.equal(vitDSyncRes.status, 403);
    const vitDBody = (await vitDSyncRes.json()) as Record<string, unknown>;
    assert.equal(vitDBody.cloudCareBlocked, true);

    const careTherapySyncRes = await familySyncPost(
      new NextRequest("http://localhost:3100/api/family-sync", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-access-mode": "parent",
          "x-parent-pin": "2026",
        },
        body: JSON.stringify({
          action: "sync",
          householdId: "sandbox-test",
          careTherapy: { items: [], entries: [] },
        }),
      })
    );
    assert.equal(careTherapySyncRes.status, 403);
  });

  it("blocks writes from read-only family sessions on /api/family-sync (403)", async () => {
    const familyWriteRes = await familySyncPost(
      new NextRequest("http://localhost:3100/api/family-sync", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-access-mode": "family",
          "x-parent-pin": "2026",
        },
        body: JSON.stringify({
          action: "sync",
          householdId: "sandbox-test",
          upserts: [
            {
              log: {
                id: "diaper_1",
                kind: "diaper",
                time: Date.now(),
                diaperType: "wet",
              },
            },
          ],
        }),
      })
    );
    assert.equal(familyWriteRes.status, 403);
  });

  it("excludes all private care entries (vitamin_d, care_entry, pediatricianNote) from GET /api/family-state", async () => {
    const nowIso = new Date().toISOString();
    upsertPreviewEvent("sandbox-privacy", {
      id: "sleep_public_1",
      household_id: "sandbox-privacy",
      event_type: "sleep",
      started_at: nowIso,
      ended_at: nowIso,
      payload: { tags: ["crib"] },
      is_sample: true,
      deleted_at: null,
      updated_at: nowIso,
    });
    upsertPreviewEvent("sandbox-privacy", {
      id: "vitd_private_1",
      household_id: "sandbox-privacy",
      event_type: "vitamin_d",
      started_at: nowIso,
      ended_at: nowIso,
      payload: { careType: "vitamin_d", note: "Tajna beleška" },
      is_sample: true,
      deleted_at: null,
      updated_at: nowIso,
    });
    upsertPreviewEvent("sandbox-privacy", {
      id: "therapy_private_1",
      household_id: "sandbox-privacy",
      event_type: "care_entry",
      started_at: nowIso,
      ended_at: nowIso,
      payload: {
        privateCare: true,
        pediatricianNote: "Uputstvo pedijatra",
      },
      is_sample: true,
      deleted_at: null,
      updated_at: nowIso,
    });

    const res = await familyStateGet(
      new NextRequest(
        "http://localhost:3100/api/family-state?householdId=sandbox-privacy"
      )
    );
    assert.equal(res.status, 200);
    const data = (await res.json()) as {
      ok: boolean;
      logs: Array<{ id: string; kind: string; careType?: string }>;
      isolatedPreview: boolean;
    };

    assert.equal(data.ok, true);
    assert.equal(data.isolatedPreview, true);
    assert.equal(data.logs.length, 1);
    assert.equal(data.logs[0].id, "sleep_public_1");
    const serialized = JSON.stringify(data);
    assert.equal(serialized.includes("vitamin_d"), false);
    assert.equal(serialized.includes("Tajna beleška"), false);
    assert.equal(serialized.includes("Uputstvo pedijatra"), false);
  });
});
