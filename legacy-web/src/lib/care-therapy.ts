import {
  AppState,
  CareActionVerb,
  CareCategory,
  CareEntry,
  CareItem,
  CareLog,
  CareTemplateKey,
  CareTherapyState,
  TrackerLog,
} from "@/types/baby";
import { formatDateShortSr, formatTime24, toLocalDateKey } from "@/lib/serbian";

export const VITAMIN_D_ITEM_ID = "care_item_vitamin_d";
export const RECENT_SIMILAR_WINDOW_MS = 60 * 60 * 1000; // 60 minuta

export const CARE_CATEGORY_LABELS: Record<CareCategory, string> = {
  nega_koze: "Nega kože",
  kapi: "Kapi",
  dodatak_ishrani: "Dodatak ishrani",
  lek: "Lek",
  ostalo: "Ostalo",
};

export const CARE_CATEGORY_ORDER: CareCategory[] = [
  "nega_koze",
  "kapi",
  "dodatak_ishrani",
  "lek",
  "ostalo",
];

export const CARE_ACTION_LABELS: Record<
  CareActionVerb,
  { button: string; past: string; short: string }
> = {
  davanje: {
    button: "Zabeleži davanje",
    past: "Zabeleženo davanje",
    short: "Davanje",
  },
  nanosenje: {
    button: "Zabeleži nanošenje",
    past: "Zabeleženo nanošenje",
    short: "Nanošenje",
  },
};

export interface CareTemplateDefinition {
  key: CareTemplateKey;
  name: string;
  category: CareCategory;
  defaultVerb: CareActionVerb;
}

/**
 * Predlozi popunjavaju ISKLJUČIVO naziv i kategoriju.
 * Ništa se ne uključuje automatski i nema unapred zadatih doza ili rasporeda.
 */
export const CARE_TEMPLATES: CareTemplateDefinition[] = [
  {
    key: "vitamin_d",
    name: "Vitamin D",
    category: "dodatak_ishrani",
    defaultVerb: "davanje",
  },
  {
    key: "pelenska_krema",
    name: "Zaštitna krema za pelensku regiju",
    category: "nega_koze",
    defaultVerb: "nanosenje",
  },
  {
    key: "fizioloski_nos",
    name: "Fiziološki rastvor za nos",
    category: "kapi",
    defaultVerb: "davanje",
  },
];

export function defaultActionVerbForCategory(
  category?: CareCategory
): CareActionVerb {
  return category === "nega_koze" ? "nanosenje" : "davanje";
}

export function isValidCareCategory(value: unknown): value is CareCategory {
  return (
    value === "nega_koze" ||
    value === "kapi" ||
    value === "dodatak_ishrani" ||
    value === "lek" ||
    value === "ostalo"
  );
}

export function isValidCareActionVerb(value: unknown): value is CareActionVerb {
  return value === "davanje" || value === "nanosenje";
}

export function isValidTemplateKey(value: unknown): value is CareTemplateKey {
  return (
    value === "vitamin_d" ||
    value === "pelenska_krema" ||
    value === "fizioloski_nos"
  );
}

export function createEmptyCareTherapyState(options?: {
  migrated?: boolean;
}): CareTherapyState {
  return {
    schemaVersion: 1,
    items: [],
    entries: [],
    deletedLegacyLogIds: [],
    legacyVitaminDMigrated: Boolean(options?.migrated),
  };
}

export function normalizeCareTherapyState(raw: unknown): CareTherapyState {
  if (!raw || typeof raw !== "object") {
    return createEmptyCareTherapyState({ migrated: false });
  }
  const obj = raw as Partial<CareTherapyState>;

  const items: CareItem[] = [];
  const seenItemIds = new Set<string>();
  if (Array.isArray(obj.items)) {
    for (const candidate of obj.items) {
      if (
        !candidate ||
        typeof candidate !== "object" ||
        typeof candidate.id !== "string" ||
        typeof candidate.name !== "string"
      ) {
        continue;
      }
      const trimmedName = candidate.name.trim();
      if (!trimmedName || seenItemIds.has(candidate.id)) continue;
      seenItemIds.add(candidate.id);

      const category = isValidCareCategory(candidate.category)
        ? candidate.category
        : undefined;
      const actionVerb = isValidCareActionVerb(candidate.actionVerb)
        ? candidate.actionVerb
        : defaultActionVerbForCategory(category);
      const templateKey = isValidTemplateKey(candidate.templateKey)
        ? candidate.templateKey
        : undefined;
      const note =
        typeof candidate.pediatricianNote === "string" &&
        candidate.pediatricianNote.trim().length > 0
          ? candidate.pediatricianNote.trim()
          : undefined;

      items.push({
        id: candidate.id,
        name: trimmedName,
        ...(category ? { category } : {}),
        actionVerb,
        ...(note ? { pediatricianNote: note } : {}),
        pinned: Boolean(candidate.pinned) && !candidate.archived,
        archived: Boolean(candidate.archived),
        ...(templateKey ? { templateKey } : {}),
        createdAt:
          typeof candidate.createdAt === "number" &&
          Number.isFinite(candidate.createdAt)
            ? candidate.createdAt
            : Date.now(),
        updatedAt:
          typeof candidate.updatedAt === "number" &&
          Number.isFinite(candidate.updatedAt)
            ? candidate.updatedAt
            : Date.now(),
      });
    }
  }

  const entries: CareEntry[] = [];
  const seenEntryIds = new Set<string>();
  const seenIdempotencyKeys = new Set<string>();
  if (Array.isArray(obj.entries)) {
    for (const candidate of obj.entries) {
      if (
        !candidate ||
        typeof candidate !== "object" ||
        typeof candidate.id !== "string" ||
        typeof candidate.itemId !== "string" ||
        typeof candidate.recordedAt !== "number" ||
        !Number.isFinite(candidate.recordedAt)
      ) {
        continue;
      }
      const idemKey =
        typeof candidate.idempotencyKey === "string" &&
        candidate.idempotencyKey.trim().length > 0
          ? candidate.idempotencyKey.trim()
          : candidate.id;
      if (seenEntryIds.has(candidate.id) || seenIdempotencyKeys.has(idemKey)) {
        continue;
      }
      seenEntryIds.add(candidate.id);
      seenIdempotencyKeys.add(idemKey);

      const categorySnapshot = isValidCareCategory(candidate.categorySnapshot)
        ? candidate.categorySnapshot
        : undefined;
      const actionVerb = isValidCareActionVerb(candidate.actionVerb)
        ? candidate.actionVerb
        : defaultActionVerbForCategory(categorySnapshot);
      const loggedByName =
        typeof candidate.loggedByName === "string" &&
        candidate.loggedByName.trim().length > 0
          ? candidate.loggedByName.trim()
          : undefined;
      const note =
        typeof candidate.note === "string" && candidate.note.trim().length > 0
          ? candidate.note.trim()
          : undefined;

      entries.push({
        id: candidate.id,
        itemId: candidate.itemId,
        itemNameSnapshot:
          typeof candidate.itemNameSnapshot === "string" &&
          candidate.itemNameSnapshot.trim().length > 0
            ? candidate.itemNameSnapshot.trim()
            : "Stavka nege",
        ...(categorySnapshot ? { categorySnapshot } : {}),
        actionVerb,
        recordedAt: candidate.recordedAt,
        createdAt:
          typeof candidate.createdAt === "number" &&
          Number.isFinite(candidate.createdAt)
            ? candidate.createdAt
            : candidate.recordedAt,
        updatedAt:
          typeof candidate.updatedAt === "number" &&
          Number.isFinite(candidate.updatedAt)
            ? candidate.updatedAt
            : candidate.recordedAt,
        ...(loggedByName ? { loggedByName } : {}),
        ...(typeof candidate.loggedByVerified === "boolean"
          ? { loggedByVerified: candidate.loggedByVerified }
          : {}),
        ...(note ? { note } : {}),
        idempotencyKey: idemKey,
        ...(typeof candidate.legacyLogId === "string" &&
        candidate.legacyLogId.length > 0
          ? { legacyLogId: candidate.legacyLogId }
          : {}),
        syncState: candidate.syncState === "synced" ? "synced" : "local_only",
      });
    }
  }

  entries.sort((a, b) => b.recordedAt - a.recordedAt);

  const deletedLegacyLogIds = Array.isArray(obj.deletedLegacyLogIds)
    ? Array.from(
        new Set(
          obj.deletedLegacyLogIds.filter(
            (id): id is string => typeof id === "string" && id.length > 0
          )
        )
      )
    : [];

  const localCaregiverName =
    typeof obj.localCaregiverName === "string" &&
    obj.localCaregiverName.trim().length > 0
      ? obj.localCaregiverName.trim()
      : undefined;

  return {
    schemaVersion: 1,
    items,
    entries,
    deletedLegacyLogIds,
    legacyVitaminDMigrated: Boolean(obj.legacyVitaminDMigrated),
    ...(localCaregiverName ? { localCaregiverName } : {}),
  };
}

export function isVitaminDName(name: string): boolean {
  const normalized = name
    .trim()
    .toLowerCase()
    .replace(/\(.*?\)/g, "")
    .replace(/\s+/g, " ")
    .trim();
  return (
    normalized === "vitamin d" ||
    normalized === "vitamin d3" ||
    normalized === "vit d" ||
    normalized === "d vitamin"
  );
}

export function findVitaminDItem(care: CareTherapyState): CareItem | undefined {
  return care.items.find(
    (item) =>
      item.id === VITAMIN_D_ITEM_ID ||
      item.templateKey === "vitamin_d" ||
      isVitaminDName(item.name)
  );
}

/**
 * Aditivna i idempotentna migracija postojećih Vitamin D zapisa i podešavanja.
 *
 * - Nikada ne briše niti menja izvorne legacy `logs` zapise.
 * - Čuva svu postojeću istoriju Vitamin D unosa (1:1 sa determinističkim ID-om).
 * - Ne menja tiho postojeće `profile.vitaminDReminder` podešavanje:
 *   - Ako je korisnik već završio onboarding sa uključenim `vitaminDReminder: true`,
 *     kreira se jedna stavka „Vitamin D” zakačena na „Danas”.
 *   - Ako je `vitaminDReminder: false`, a postoje stari Vitamin D zapisi, istorija se čuva
 *     ali se stavka NE kači automatski na „Danas”.
 *   - Za potpuno nove korisnike bez legacy zapisa i bez uključenog starog podešavanja,
 *     ništa se ne aktivira automatski.
 * - Višestruko pokretanje vraća identično stanje bez duplikata.
 */
export function migrateLegacyVitaminD(
  state: AppState,
  nowMs: number = Date.now()
): AppState {
  const care = normalizeCareTherapyState(state.careTherapy);
  const deletedLegacySet = new Set(care.deletedLegacyLogIds);

  const legacyVitDLogs = state.logs.filter(
    (log): log is CareLog =>
      log.kind === "care" &&
      log.careType === "vitamin_d" &&
      !deletedLegacySet.has(log.id)
  );

  const existingVitDItem = findVitaminDItem(care);
  const shouldCreateFromSetting =
    !care.legacyVitaminDMigrated &&
    state.profile.onboardingComplete &&
    state.profile.vitaminDReminder === true;
  const shouldHaveVitDItem =
    Boolean(existingVitDItem) ||
    legacyVitDLogs.length > 0 ||
    shouldCreateFromSetting;

  if (!shouldHaveVitDItem) {
    if (care.legacyVitaminDMigrated) {
      return { ...state, careTherapy: care };
    }
    return {
      ...state,
      careTherapy: {
        ...care,
        legacyVitaminDMigrated: true,
      },
    };
  }

  let vitDItem = existingVitDItem;
  const nextItems = [...care.items];

  if (!vitDItem) {
    const earliestLegacyTime =
      legacyVitDLogs.length > 0
        ? Math.min(...legacyVitDLogs.map((l) => l.time))
        : nowMs;
    vitDItem = {
      id: VITAMIN_D_ITEM_ID,
      name: "Vitamin D",
      category: "dodatak_ishrani",
      actionVerb: "davanje",
      pinned: Boolean(state.profile.vitaminDReminder),
      archived: false,
      templateKey: "vitamin_d",
      createdAt: earliestLegacyTime,
      updatedAt: nowMs,
    };
    nextItems.push(vitDItem);
  }

  const nextEntries = [...care.entries];
  const existingLegacyLogIds = new Set(
    nextEntries
      .map((e) => e.legacyLogId)
      .filter((id): id is string => typeof id === "string" && id.length > 0)
  );
  const existingEntryIds = new Set(nextEntries.map((e) => e.id));
  const existingIdempotencyKeys = new Set(
    nextEntries.map((e) => e.idempotencyKey)
  );

  let entriesChanged = false;
  for (const legacyLog of legacyVitDLogs) {
    const migratedId = `legacy_vitd_${legacyLog.id}`;
    if (
      existingLegacyLogIds.has(legacyLog.id) ||
      existingEntryIds.has(migratedId) ||
      existingIdempotencyKeys.has(migratedId)
    ) {
      continue;
    }

    const migratedEntry: CareEntry = {
      id: migratedId,
      itemId: vitDItem.id,
      itemNameSnapshot: vitDItem.name,
      categorySnapshot: vitDItem.category ?? "dodatak_ishrani",
      actionVerb: vitDItem.actionVerb,
      recordedAt: legacyLog.time,
      createdAt: legacyLog.time,
      updatedAt: legacyLog.updatedAt ?? legacyLog.time,
      ...(legacyLog.note ? { note: legacyLog.note } : {}),
      idempotencyKey: migratedId,
      legacyLogId: legacyLog.id,
      syncState: "local_only",
    };

    nextEntries.push(migratedEntry);
    existingLegacyLogIds.add(legacyLog.id);
    existingEntryIds.add(migratedId);
    existingIdempotencyKeys.add(migratedId);
    entriesChanged = true;
  }

  if (entriesChanged) {
    nextEntries.sort((a, b) => b.recordedAt - a.recordedAt);
  }

  return {
    ...state,
    careTherapy: {
      ...care,
      items: nextItems,
      entries: nextEntries,
      legacyVitaminDMigrated: true,
    },
  };
}

export interface UpsertCareItemInput {
  id?: string;
  name: string;
  category?: CareCategory;
  actionVerb?: CareActionVerb;
  pediatricianNote?: string;
  pinned?: boolean;
  templateKey?: CareTemplateKey;
}

export function upsertCareItem(
  care: CareTherapyState,
  input: UpsertCareItemInput,
  nowMs: number = Date.now(),
  idGenerator: () => string = () =>
    `care_item_${nowMs.toString(36)}_${Math.random().toString(36).slice(2, 8)}`
): { care: CareTherapyState; item: CareItem; reusedExistingVitaminD: boolean } {
  const trimmedName = input.name.trim();
  if (!trimmedName) {
    throw new Error("Naziv stavke je obavezan.");
  }

  const trimmedNote = input.pediatricianNote?.trim() || undefined;
  const resolvedCategory = input.category;
  const resolvedVerb =
    input.actionVerb ?? defaultActionVerbForCategory(resolvedCategory);

  const targetsVitaminD =
    input.templateKey === "vitamin_d" || isVitaminDName(trimmedName);

  // Enforce a single Vitamin D control across the app
  const existingById = input.id
    ? care.items.find((i) => i.id === input.id)
    : undefined;
  const existingVitaminD =
    !existingById && targetsVitaminD ? findVitaminDItem(care) : undefined;
  const targetExisting = existingById ?? existingVitaminD;

  if (targetExisting) {
    const updatedItem: CareItem = {
      ...targetExisting,
      name: trimmedName,
      ...(resolvedCategory ? { category: resolvedCategory } : { category: undefined }),
      actionVerb: resolvedVerb,
      ...(trimmedNote ? { pediatricianNote: trimmedNote } : { pediatricianNote: undefined }),
      pinned: input.pinned ?? targetExisting.pinned,
      archived: false,
      ...(input.templateKey ?? targetExisting.templateKey
        ? { templateKey: input.templateKey ?? targetExisting.templateKey }
        : {}),
      updatedAt: nowMs,
    };
    const nextItems = care.items.map((item) =>
      item.id === targetExisting.id ? updatedItem : item
    );
    return {
      care: { ...care, items: nextItems },
      item: updatedItem,
      reusedExistingVitaminD: Boolean(existingVitaminD),
    };
  }

  const newItem: CareItem = {
    id: targetsVitaminD ? VITAMIN_D_ITEM_ID : idGenerator(),
    name: trimmedName,
    ...(resolvedCategory ? { category: resolvedCategory } : {}),
    actionVerb: resolvedVerb,
    ...(trimmedNote ? { pediatricianNote: trimmedNote } : {}),
    pinned: Boolean(input.pinned),
    archived: false,
    ...(input.templateKey
      ? { templateKey: input.templateKey }
      : targetsVitaminD
      ? { templateKey: "vitamin_d" as const }
      : {}),
    createdAt: nowMs,
    updatedAt: nowMs,
  };

  return {
    care: {
      ...care,
      items: [...care.items, newItem],
    },
    item: newItem,
    reusedExistingVitaminD: false,
  };
}

export function setCareItemPinned(
  care: CareTherapyState,
  itemId: string,
  pinned: boolean,
  nowMs: number = Date.now()
): CareTherapyState {
  return {
    ...care,
    items: care.items.map((item) =>
      item.id === itemId
        ? {
            ...item,
            pinned: item.archived ? false : pinned,
            updatedAt: nowMs,
          }
        : item
    ),
  };
}

export function setCareItemArchived(
  care: CareTherapyState,
  itemId: string,
  archived: boolean,
  nowMs: number = Date.now()
): CareTherapyState {
  return {
    ...care,
    items: care.items.map((item) =>
      item.id === itemId
        ? {
            ...item,
            archived,
            pinned: archived ? false : item.pinned,
            updatedAt: nowMs,
          }
        : item
    ),
  };
}

export function findRecentSimilarCareEntry(
  entries: CareEntry[],
  itemId: string,
  targetTimeMs: number,
  windowMs: number = RECENT_SIMILAR_WINDOW_MS
): CareEntry | null {
  let closest: CareEntry | null = null;
  let closestDiff = Number.POSITIVE_INFINITY;

  for (const entry of entries) {
    if (entry.itemId !== itemId) continue;
    const diff = Math.abs(targetTimeMs - entry.recordedAt);
    if (diff <= windowMs && diff < closestDiff) {
      closest = entry;
      closestDiff = diff;
    }
  }
  return closest;
}

export interface RecordCareEntryInput {
  item: CareItem;
  recordedAt: number;
  nowMs?: number;
  loggedByName?: string;
  loggedByVerified?: boolean;
  note?: string;
  idempotencyKey: string;
  entryId?: string;
}

/**
 * Beleži unos nege/terapije uz strogu idempotentnost po `idempotencyKey` i `id`.
 * Sprečava duple upise kod dvostrukog dodira, ponovnog slanja i offline replay-a.
 */
export function recordCareEntry(
  care: CareTherapyState,
  input: RecordCareEntryInput
): { care: CareTherapyState; entry: CareEntry; deduplicated: boolean } {
  const idemKey = input.idempotencyKey.trim();
  const existingByKey = care.entries.find(
    (e) => e.idempotencyKey === idemKey || (input.entryId && e.id === input.entryId)
  );
  if (existingByKey) {
    return {
      care,
      entry: existingByKey,
      deduplicated: true,
    };
  }

  const nowMs = input.nowMs ?? Date.now();
  const trimmedActor = input.loggedByName?.trim() || undefined;
  const trimmedNote = input.note?.trim() || undefined;

  const entry: CareEntry = {
    id: input.entryId ?? `care_entry_${nowMs.toString(36)}_${idemKey.slice(-8)}`,
    itemId: input.item.id,
    itemNameSnapshot: input.item.name,
    ...(input.item.category ? { categorySnapshot: input.item.category } : {}),
    actionVerb: input.item.actionVerb,
    recordedAt: input.recordedAt,
    createdAt: nowMs,
    updatedAt: nowMs,
    ...(trimmedActor ? { loggedByName: trimmedActor } : {}),
    ...(trimmedActor
      ? { loggedByVerified: Boolean(input.loggedByVerified) }
      : {}),
    ...(trimmedNote ? { note: trimmedNote } : {}),
    idempotencyKey: idemKey,
    syncState: "local_only",
  };

  const nextEntries = [entry, ...care.entries].sort(
    (a, b) => b.recordedAt - a.recordedAt
  );

  return {
    care: {
      ...care,
      entries: nextEntries,
    },
    entry,
    deduplicated: false,
  };
}

export function updateCareEntry(
  care: CareTherapyState,
  entryId: string,
  patch: { recordedAt?: number; note?: string | undefined },
  nowMs: number = Date.now()
): CareTherapyState {
  const nextEntries = care.entries
    .map((entry) => {
      if (entry.id !== entryId) return entry;
      const nextNote =
        patch.note !== undefined ? patch.note.trim() || undefined : entry.note;
      const next: CareEntry = {
        ...entry,
        recordedAt:
          typeof patch.recordedAt === "number" && Number.isFinite(patch.recordedAt)
            ? patch.recordedAt
            : entry.recordedAt,
        updatedAt: nowMs,
      };
      if (nextNote) {
        next.note = nextNote;
      } else {
        delete next.note;
      }
      return next;
    })
    .sort((a, b) => b.recordedAt - a.recordedAt);

  return {
    ...care,
    entries: nextEntries,
  };
}

export function deleteCareEntry(
  care: CareTherapyState,
  entryId: string
): { care: CareTherapyState; removed: CareEntry | null } {
  const target = care.entries.find((e) => e.id === entryId) ?? null;
  if (!target) {
    return { care, removed: null };
  }

  const nextEntries = care.entries.filter((e) => e.id !== entryId);
  const nextDeletedLegacy = target.legacyLogId
    ? Array.from(new Set([...care.deletedLegacyLogIds, target.legacyLogId]))
    : care.deletedLegacyLogIds;

  return {
    care: {
      ...care,
      entries: nextEntries,
      deletedLegacyLogIds: nextDeletedLegacy,
    },
    removed: target,
  };
}

export function restoreCareEntry(
  care: CareTherapyState,
  entry: CareEntry
): CareTherapyState {
  const exists = care.entries.some(
    (e) => e.id === entry.id || e.idempotencyKey === entry.idempotencyKey
  );
  const nextEntries = exists
    ? care.entries
    : [entry, ...care.entries].sort((a, b) => b.recordedAt - a.recordedAt);

  const nextDeletedLegacy = entry.legacyLogId
    ? care.deletedLegacyLogIds.filter((id) => id !== entry.legacyLogId)
    : care.deletedLegacyLogIds;

  return {
    ...care,
    entries: nextEntries,
    deletedLegacyLogIds: nextDeletedLegacy,
  };
}

export function getLatestEntryForItem(
  entries: CareEntry[],
  itemId: string
): CareEntry | null {
  let latest: CareEntry | null = null;
  for (const entry of entries) {
    if (entry.itemId !== itemId) continue;
    if (!latest || entry.recordedAt > latest.recordedAt) {
      latest = entry;
    }
  }
  return latest;
}

export function formatCareRecordedAtSr(
  recordedAtMs: number,
  nowMs: number
): string {
  const entryKey = toLocalDateKey(recordedAtMs);
  const todayKey = toLocalDateKey(nowMs);
  const yesterdayKey = toLocalDateKey(nowMs - 24 * 60 * 60 * 1000);
  const hhmm = formatTime24(recordedAtMs);

  if (entryKey === todayKey) return `danas u ${hhmm}`;
  if (entryKey === yesterdayKey) return `juče u ${hhmm}`;
  return `${formatDateShortSr(entryKey)} u ${hhmm}`;
}

export function isLegacyVitaminDLog(log: TrackerLog): boolean {
  return log.kind === "care" && log.careType === "vitamin_d";
}

/**
 * Isključuje privatne zapise nege (uključujući nasleđene Vitamin D zapise)
 * iz porodičnog pregleda uživo.
 */
export function sanitizeLogsForFamilyView(logs: TrackerLog[]): TrackerLog[] {
  return logs.filter((log) => !isLegacyVitaminDLog(log));
}

/**
 * U roditeljskoj istoriji prikazuje legacy Vitamin D zapise objedinjeno kroz
 * `careTherapy.entries` kako ne bi bilo duplikata, dok izvorni `state.logs` ostaje netaknut.
 */
export function filterNonDuplicatedLegacyLogs(logs: TrackerLog[]): TrackerLog[] {
  return logs.filter((log) => !isLegacyVitaminDLog(log));
}
