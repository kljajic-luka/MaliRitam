import { describe, it } from "node:test";
import assert from "node:assert/strict";
import {
  CARE_ACTION_LABELS,
  CARE_CATEGORY_LABELS,
  CARE_TEMPLATES,
  VITAMIN_D_ITEM_ID,
  createEmptyCareTherapyState,
  deleteCareEntry,
  filterNonDuplicatedLegacyLogs,
  findRecentSimilarCareEntry,
  findVitaminDItem,
  getLatestEntryForItem,
  migrateLegacyVitaminD,
  recordCareEntry,
  restoreCareEntry,
  sanitizeLogsForFamilyView,
  setCareItemArchived,
  setCareItemPinned,
  updateCareEntry,
  upsertCareItem,
} from "@/lib/care-therapy";
import {
  createDefaultAppState,
  parseAndValidateBackup,
} from "@/lib/storage";
import {
  buildFamilyPostcardText,
  computeReassuranceSnapshot,
} from "@/lib/science-engine";
import { generateSevenDaySampleLogs } from "@/lib/sample-data";
import type { AppState, CareLog, TrackerLog } from "@/types/baby";

const FIXED_NOW = new Date("2026-11-19T12:00:00+01:00").getTime();

describe("Nega i terapija — templates, custom items, and empty default", () => {
  it("starts completely optional with zero active items and vitaminDReminder=false for brand-new users", () => {
    const fresh = createDefaultAppState(FIXED_NOW);
    assert.equal(fresh.profile.vitaminDReminder, false);
    assert.equal(fresh.careTherapy.items.length, 0);
    assert.equal(fresh.careTherapy.entries.length, 0);

    const migrated = migrateLegacyVitaminD(fresh, FIXED_NOW);
    assert.equal(migrated.careTherapy.items.length, 0);
    assert.equal(migrated.careTherapy.entries.length, 0);
  });

  it("provides exact Serbian templates that prefill name and category only without doses", () => {
    const names = CARE_TEMPLATES.map((t) => t.name);
    assert.deepEqual(names, [
      "Vitamin D",
      "Zaštitna krema za pelensku regiju",
      "Fiziološki rastvor za nos",
    ]);

    for (const tpl of CARE_TEMPLATES) {
      assert.ok(tpl.name.length > 0);
      assert.ok(CARE_CATEGORY_LABELS[tpl.category]);
      // Ensure zero preset doses in template names
      assert.equal(/\b(400|ij|ml|kap|kapi|mg)\b/i.test(tpl.name), false);
    }

    assert.equal(CARE_ACTION_LABELS.davanje.button, "Zabeleži davanje");
    assert.equal(CARE_ACTION_LABELS.nanosenje.button, "Zabeleži nanošenje");
  });

  it("allows custom item with name ONLY (optional category and optional pediatrician note)", () => {
    const empty = createEmptyCareTherapyState({ migrated: true });
    const res = upsertCareItem(
      empty,
      {
        name: "Kapi za nos",
        pinned: true,
      },
      FIXED_NOW,
      () => "care_item_custom_1"
    );

    assert.equal(res.item.name, "Kapi za nos");
    assert.equal(res.item.category, undefined);
    assert.equal(res.item.pediatricianNote, undefined);
    assert.equal(res.item.pinned, true);
    assert.equal(res.item.archived, false);

    assert.throws(
      () => upsertCareItem(empty, { name: "   ", pinned: true }, FIXED_NOW),
      /obavezan/
    );
  });

  it("keeps only one active Vitamin D control even when added again via template or custom name", () => {
    let care = createEmptyCareTherapyState({ migrated: true });
    const first = upsertCareItem(
      care,
      {
        name: "Vitamin D",
        category: "dodatak_ishrani",
        pinned: true,
        templateKey: "vitamin_d",
      },
      FIXED_NOW
    );
    care = first.care;

    const second = upsertCareItem(
      care,
      {
        name: "Vitamin D",
        category: "dodatak_ishrani",
        pediatricianNote: "Po uputstvu pedijatra",
        pinned: true,
        templateKey: "vitamin_d",
      },
      FIXED_NOW + 1000
    );

    assert.equal(second.reusedExistingVitaminD, true);
    assert.equal(second.care.items.length, 1);
    assert.equal(second.item.id, VITAMIN_D_ITEM_ID);
    assert.equal(second.item.pediatricianNote, "Po uputstvu pedijatra");
  });

  it("7-day sample generator does not auto-activate Vitamin D", () => {
    const fresh = createDefaultAppState(FIXED_NOW);
    const sampleLogs = generateSevenDaySampleLogs(fresh.profile, FIXED_NOW);
    const vitDLogs = sampleLogs.filter(
      (l) => l.kind === "care" && l.careType === "vitamin_d"
    );
    assert.equal(vitDLogs.length, 0);
  });
});

describe("Nega i terapija — legacy Vitamin D migration (additive & idempotent)", () => {
  const legacyFixtureWithReminderOn: AppState = {
    profile: {
      name: "Vuk",
      birthDate: "2026-10-20",
      feedingMode: "breastfeeding",
      volumeUnit: "ml",
      vitaminDReminder: true,
      themePreference: "auto",
      onboardingComplete: true,
      isSampleData: false,
    },
    logs: [
      {
        id: "legacy_vit_1",
        kind: "care",
        time: FIXED_NOW - 2 * 60 * 60 * 1000,
        careType: "vitamin_d",
        note: "Posle jutarnjeg podoja",
      },
      {
        id: "legacy_vit_2",
        kind: "care",
        time: FIXED_NOW - 26 * 60 * 60 * 1000,
        careType: "vitamin_d",
      },
      {
        id: "legacy_sleep_1",
        kind: "sleep",
        startTime: FIXED_NOW - 3 * 60 * 60 * 1000,
        endTime: FIXED_NOW - 2 * 60 * 60 * 1000,
        tags: ["crib"],
      },
      {
        id: "legacy_tummy_1",
        kind: "care",
        time: FIXED_NOW - 4 * 60 * 60 * 1000,
        careType: "tummy_time",
        durationMin: 4,
      },
    ],
    activeTimers: { sleep: null, feed: null },
    careTherapy: createEmptyCareTherapyState({ migrated: false }),
  };

  it("migrates legacy Vitamin D history additively, preserves all entries, and is 100% idempotent", () => {
    const once = migrateLegacyVitaminD(legacyFixtureWithReminderOn, FIXED_NOW);
    const twice = migrateLegacyVitaminD(once, FIXED_NOW + 5000);
    const thrice = migrateLegacyVitaminD(twice, FIXED_NOW + 10000);

    // Original legacy logs remain untouched (additive!)
    assert.equal(once.logs.length, 4);
    assert.equal(
      once.logs.filter((l) => l.kind === "care" && l.careType === "vitamin_d")
        .length,
      2
    );

    // Single Vitamin D item created and pinned (respecting vitaminDReminder: true)
    assert.equal(once.careTherapy.items.length, 1);
    const vitDItem = findVitaminDItem(once.careTherapy);
    assert.ok(vitDItem);
    assert.equal(vitDItem.id, VITAMIN_D_ITEM_ID);
    assert.equal(vitDItem.name, "Vitamin D");
    assert.equal(vitDItem.pinned, true);
    assert.equal(vitDItem.archived, false);

    // Both historical entries migrated with exact timestamps & notes
    assert.equal(once.careTherapy.entries.length, 2);
    assert.equal(once.careTherapy.entries[0].legacyLogId, "legacy_vit_1");
    assert.equal(once.careTherapy.entries[0].note, "Posle jutarnjeg podoja");
    assert.equal(once.careTherapy.entries[1].legacyLogId, "legacy_vit_2");
    assert.equal(once.careTherapy.entries[0].syncState, "local_only");

    // Idempotency across repeated runs
    assert.deepEqual(twice.careTherapy, once.careTherapy);
    assert.deepEqual(thrice.careTherapy, once.careTherapy);

    // Non-duplicated parent history helper excludes legacy vitamin_d logs from legacy list
    const nonDupLegacy = filterNonDuplicatedLegacyLogs(once.logs);
    assert.equal(nonDupLegacy.length, 2); // sleep + tummy_time only
  });

  it("preserves legacy Vitamin D history WITHOUT silently turning pinning back on when vitaminDReminder was false", () => {
    const legacyDisabled: AppState = {
      ...legacyFixtureWithReminderOn,
      profile: {
        ...legacyFixtureWithReminderOn.profile,
        vitaminDReminder: false,
      },
    };

    const migrated = migrateLegacyVitaminD(legacyDisabled, FIXED_NOW);
    assert.equal(migrated.profile.vitaminDReminder, false);
    const vitDItem = findVitaminDItem(migrated.careTherapy);
    assert.ok(vitDItem);
    assert.equal(vitDItem.pinned, false);
    assert.equal(migrated.careTherapy.entries.length, 2);
  });

  it("migrates legacy v1 JSON backup payload (without careTherapy field) cleanly", () => {
    const legacyBackupJson = JSON.stringify({
      app: "mali-ritam",
      version: 1,
      exportedAt: new Date(FIXED_NOW).toISOString(),
      profile: legacyFixtureWithReminderOn.profile,
      logs: legacyFixtureWithReminderOn.logs,
      activeTimers: { sleep: null, feed: null },
    });

    const parsed = parseAndValidateBackup(legacyBackupJson);
    assert.equal(parsed.ok, true);
    if (!parsed.ok) return;
    assert.equal(parsed.state.careTherapy.items.length, 1);
    assert.equal(parsed.state.careTherapy.entries.length, 2);
    assert.equal(parsed.state.careTherapy.items[0].name, "Vitamin D");
  });

  it("does not resurrect a deleted migrated legacy Vitamin D entry on subsequent migration runs, and supports undo restore", () => {
    const migrated = migrateLegacyVitaminD(
      legacyFixtureWithReminderOn,
      FIXED_NOW
    );
    const targetEntry = migrated.careTherapy.entries[0];
    const deleted = deleteCareEntry(migrated.careTherapy, targetEntry.id);
    assert.equal(deleted.care.entries.length, 1);
    assert.ok(deleted.care.deletedLegacyLogIds.includes("legacy_vit_1"));

    const remigrated = migrateLegacyVitaminD(
      { ...migrated, careTherapy: deleted.care },
      FIXED_NOW + 60_000
    );
    assert.equal(remigrated.careTherapy.entries.length, 1);

    // Undo restore brings entry back
    const restored = restoreCareEntry(remigrated.careTherapy, targetEntry);
    assert.equal(restored.entries.length, 2);
    assert.equal(restored.deletedLegacyLogIds.includes("legacy_vit_1"), false);
  });
});

describe("Nega i terapija — logging, timestamp edit, undo, archive, duplicate protection", () => {
  it("prevents duplicate writes on repeated idempotencyKey and detects recent similar entries", () => {
    let care = createEmptyCareTherapyState({ migrated: true });
    const created = upsertCareItem(
      care,
      {
        name: "Zaštitna krema za pelensku regiju",
        category: "nega_koze",
        actionVerb: "nanosenje",
        pinned: true,
        templateKey: "pelenska_krema",
      },
      FIXED_NOW,
      () => "care_item_krema"
    );
    care = created.care;

    // First write
    const first = recordCareEntry(care, {
      item: created.item,
      recordedAt: FIXED_NOW,
      nowMs: FIXED_NOW,
      loggedByName: "Ana",
      idempotencyKey: "idem_tap_1",
      entryId: "entry_1",
    });
    assert.equal(first.deduplicated, false);
    assert.equal(first.care.entries.length, 1);
    assert.equal(first.entry.loggedByName, "Ana");
    assert.equal(first.entry.syncState, "local_only");

    // Duplicate replay with same idempotencyKey (double tap / retry / offline replay)
    const replay = recordCareEntry(first.care, {
      item: created.item,
      recordedAt: FIXED_NOW + 200,
      nowMs: FIXED_NOW + 200,
      loggedByName: "Ana",
      idempotencyKey: "idem_tap_1",
      entryId: "entry_1_dup",
    });
    assert.equal(replay.deduplicated, true);
    assert.equal(replay.care.entries.length, 1);
    assert.equal(replay.entry.id, "entry_1");

    // Recent similar entry detection within 60 minutes
    const recent = findRecentSimilarCareEntry(
      replay.care.entries,
      created.item.id,
      FIXED_NOW + 15 * 60 * 1000
    );
    assert.ok(recent);
    assert.equal(recent.id, "entry_1");

    // Confirmed separate entry with new idempotencyKey succeeds
    const separate = recordCareEntry(replay.care, {
      item: created.item,
      recordedAt: FIXED_NOW + 15 * 60 * 1000,
      nowMs: FIXED_NOW + 15 * 60 * 1000,
      idempotencyKey: "idem_tap_2_confirmed",
      entryId: "entry_2",
    });
    assert.equal(separate.deduplicated, false);
    assert.equal(separate.care.entries.length, 2);

    // Timestamp edit updates chronological ordering
    const edited = updateCareEntry(
      separate.care,
      "entry_2",
      { recordedAt: FIXED_NOW - 30 * 60 * 1000, note: "Korigovano vreme" },
      FIXED_NOW + 20_000
    );
    const latest = getLatestEntryForItem(edited.entries, created.item.id);
    assert.equal(latest?.id, "entry_1");
    assert.equal(
      edited.entries.find((e) => e.id === "entry_2")?.note,
      "Korigovano vreme"
    );

    // Archiving hides from pinned quick actions WITHOUT erasing history
    const archived = setCareItemArchived(edited, created.item.id, true, FIXED_NOW + 30_000);
    assert.equal(archived.items[0].archived, true);
    assert.equal(archived.items[0].pinned, false);
    assert.equal(archived.entries.length, 2);

    // Pinning an archived item stays false until unarchived
    const triedPin = setCareItemPinned(archived, created.item.id, true, FIXED_NOW + 31_000);
    assert.equal(triedPin.items[0].pinned, false);
  });
});

describe("Privacy — family view, share cards, and analytics exclusions", () => {
  it("excludes private care items, notes, and legacy vitamin D from family logs and postcard", () => {
    const logs: TrackerLog[] = [
      {
        id: "s1",
        kind: "sleep",
        startTime: FIXED_NOW - 2 * 60 * 60 * 1000,
        endTime: FIXED_NOW - 60 * 60 * 1000,
        tags: ["crib"],
      },
      {
        id: "v1",
        kind: "care",
        time: FIXED_NOW - 30 * 60 * 1000,
        careType: "vitamin_d",
        note: "Privatna beleška pedijatra",
      } as CareLog,
      {
        id: "t1",
        kind: "care",
        time: FIXED_NOW - 45 * 60 * 1000,
        careType: "tummy_time",
        durationMin: 4,
      } as CareLog,
    ];

    const familyLogs = sanitizeLogsForFamilyView(logs);
    assert.equal(familyLogs.length, 2);
    assert.equal(
      familyLogs.some((l) => l.kind === "care" && l.careType === "vitamin_d"),
      false
    );

    const fresh = createDefaultAppState(FIXED_NOW);
    const snap = computeReassuranceSnapshot(
      fresh.profile,
      logs,
      fresh.activeTimers,
      FIXED_NOW
    );
    const postcard = buildFamilyPostcardText(fresh.profile, snap, FIXED_NOW);
    assert.equal(/vitamin|terapij|pedijatr|krem|kapi/i.test(postcard), false);
  });

  it("preserves local careTherapy across cloud-state merge without overwriting or uploading it", async () => {
    const { mergeCloudStateWithPendingQueue } = await import("@/lib/cloud-sync");
    const fresh = createDefaultAppState(FIXED_NOW);
    const created = upsertCareItem(
      fresh.careTherapy,
      {
        name: "Kapi za grčeve",
        category: "kapi",
        pediatricianNote: "Lična beleška",
        pinned: true,
      },
      FIXED_NOW,
      () => "care_item_local_only"
    );
    const logged = recordCareEntry(created.care, {
      item: created.item,
      recordedAt: FIXED_NOW,
      nowMs: FIXED_NOW,
      idempotencyKey: "idem_local_1",
      entryId: "care_entry_local_1",
    });

    const cloudState: AppState = {
      ...fresh,
      logs: [],
      careTherapy: createEmptyCareTherapyState({ migrated: true }),
    };

    const merged = mergeCloudStateWithPendingQueue(
      cloudState,
      { upserts: {}, deletes: {} },
      logged.care,
      []
    );
    assert.equal(merged.careTherapy.items.length, 1);
    assert.equal(merged.careTherapy.items[0].name, "Kapi za grčeve");
    assert.equal(merged.careTherapy.entries.length, 1);
    assert.equal(merged.careTherapy.entries[0].syncState, "local_only");
  });
});
