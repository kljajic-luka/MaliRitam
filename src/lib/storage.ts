import { openDB, type DBSchema, type IDBPDatabase } from "idb";
import {
  ActiveTimers,
  AppState,
  BabyProfile,
  BackupPayload,
  CareTherapyState,
  TrackerLog,
  getLogTimestamp,
} from "@/types/baby";
import {
  createEmptyCareTherapyState,
  migrateLegacyVitaminD,
  normalizeCareTherapyState,
} from "@/lib/care-therapy";
import { getDefaultBirthDateIso } from "@/lib/serbian";
import { getWorkspace, wsKey } from "@/lib/workspace";

interface MaliRitamDB extends DBSchema {
  kv: {
    key: string;
    value: unknown;
  };
  logs: {
    key: string;
    value: TrackerLog;
    indexes: { "by-time": number };
  };
}

const DB_BASE_NAME = "mali-ritam-db";
const DB_VERSION = 1;
const LS_FALLBACK_BASE = "mali-ritam-state-v1";
const LS_THEME_BASE = "mali-ritam-theme-pref";

let dbPromise: Promise<IDBPDatabase<MaliRitamDB>> | null = null;

export function createDefaultProfile(nowMs?: number): BabyProfile {
  return {
    name: "",
    birthDate: nowMs ? getDefaultBirthDateIso(nowMs) : "",
    feedingMode: "breastfeeding",
    volumeUnit: "ml",
    vitaminDReminder: false,
    themePreference: "auto",
    onboardingComplete: false,
    isSampleData: false,
  };
}

export function createEmptyTimers(): ActiveTimers {
  return {
    sleep: null,
    feed: null,
  };
}

export function createDefaultAppState(nowMs?: number): AppState {
  return {
    profile: createDefaultProfile(nowMs),
    logs: [],
    activeTimers: createEmptyTimers(),
    careTherapy: createEmptyCareTherapyState({ migrated: true }),
  };
}

export async function closeLocalDb(): Promise<void> {
  if (!dbPromise) return;
  try {
    const db = await dbPromise;
    db.close();
  } catch {
    // Ignoriši
  }
  dbPromise = null;
}

function getDb(): Promise<IDBPDatabase<MaliRitamDB>> | null {
  if (typeof window === "undefined" || typeof indexedDB === "undefined") {
    return null;
  }
  if (!dbPromise) {
    dbPromise = openDB<MaliRitamDB>(`${getWorkspace().keyPrefix}${DB_BASE_NAME}`, DB_VERSION, {
      upgrade(db) {
        if (!db.objectStoreNames.contains("kv")) {
          db.createObjectStore("kv");
        }
        if (!db.objectStoreNames.contains("logs")) {
          const store = db.createObjectStore("logs", { keyPath: "id" });
          store.createIndex("by-time", "id");
        }
      },
    }).catch(() => {
      dbPromise = null;
      throw new Error("Lokalna baza nije dostupna");
    });
  }
  return dbPromise;
}

function readLocalFallback(nowMs: number): AppState | null {
  if (typeof window === "undefined") return null;
  try {
    const raw = window.localStorage.getItem(wsKey(LS_FALLBACK_BASE));
    if (!raw) return null;
    const parsed = JSON.parse(raw) as Partial<AppState>;
    const defaults = createDefaultProfile(nowMs);
    const mergedProfile: BabyProfile = {
      ...defaults,
      ...(parsed.profile ?? {}),
      birthDate: parsed.profile?.birthDate || defaults.birthDate,
    };
    const baseState: AppState = {
      profile: mergedProfile,
      logs: Array.isArray(parsed.logs) ? parsed.logs : [],
      activeTimers: {
        ...createEmptyTimers(),
        ...(parsed.activeTimers ?? {}),
      },
      careTherapy: normalizeCareTherapyState(parsed.careTherapy),
    };
    return migrateLegacyVitaminD(baseState, nowMs);
  } catch {
    return null;
  }
}

function writeLocalFallback(state: AppState): void {
  if (typeof window === "undefined") return;
  try {
    window.localStorage.setItem(wsKey(LS_FALLBACK_BASE), JSON.stringify(state));
    window.localStorage.setItem(wsKey(LS_THEME_BASE), state.profile.themePreference);
  } catch {
    // Ignore quota/private-mode storage errors cleanly
  }
}

export async function requestPersistentStorage(): Promise<boolean> {
  if (typeof navigator === "undefined" || !navigator.storage?.persist) {
    return false;
  }
  try {
    const already = await navigator.storage.persisted?.();
    if (already) return true;
    return await navigator.storage.persist();
  } catch {
    return false;
  }
}

export async function loadAppState(): Promise<{
  state: AppState;
  storageEngine: "indexeddb" | "localstorage";
}> {
  const nowMs = Date.now();
  const fallback = readLocalFallback(nowMs);
  try {
    const dbRef = getDb();
    if (!dbRef) {
      return {
        state: fallback ?? createDefaultAppState(nowMs),
        storageEngine: "localstorage",
      };
    }
    const db = await dbRef;
    const [storedProfile, storedTimers, storedCareTherapy, storedLogs] =
      await Promise.all([
        db.get("kv", "profile") as Promise<BabyProfile | undefined>,
        db.get("kv", "activeTimers") as Promise<ActiveTimers | undefined>,
        db.get("kv", "careTherapy") as Promise<CareTherapyState | undefined>,
        db.getAll("logs"),
      ]);

    if (!storedProfile && fallback) {
      // Hydrate IDB from localStorage mirror if IDB was empty
      await persistFullState(fallback);
      return { state: fallback, storageEngine: "indexeddb" };
    }

    const sortedLogs = [...storedLogs].sort(
      (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
    );
    const defaults = createDefaultProfile(nowMs);
    const rawCareTherapy = storedCareTherapy ?? fallback?.careTherapy;
    const baseState: AppState = {
      profile: {
        ...defaults,
        ...(storedProfile ?? {}),
        birthDate: storedProfile?.birthDate || defaults.birthDate,
      },
      logs: sortedLogs,
      activeTimers: {
        ...createEmptyTimers(),
        ...(storedTimers ?? {}),
      },
      careTherapy: normalizeCareTherapyState(rawCareTherapy),
    };
    const state = migrateLegacyVitaminD(baseState, nowMs);
    writeLocalFallback(state);
    if (!storedCareTherapy || state.careTherapy !== baseState.careTherapy) {
      try {
        await db.put("kv", state.careTherapy, "careTherapy");
      } catch {
        // Fallback mirror already saved
      }
    }
    return { state, storageEngine: "indexeddb" };
  } catch {
    return {
      state: fallback ?? createDefaultAppState(nowMs),
      storageEngine: "localstorage",
    };
  }
}

export async function persistFullState(state: AppState): Promise<void> {
  writeLocalFallback(state);
  try {
    const dbRef = getDb();
    if (!dbRef) return;
    const db = await dbRef;
    const tx = db.transaction(["kv", "logs"], "readwrite");
    const kv = tx.objectStore("kv");
    const logsStore = tx.objectStore("logs");

    await kv.put(state.profile, "profile");
    await kv.put(state.activeTimers, "activeTimers");
    await kv.put(state.careTherapy, "careTherapy");
    await logsStore.clear();
    for (const log of state.logs) {
      await logsStore.put(log);
    }
    await tx.done;
  } catch {
    // Fallback mirror in localStorage already saved
  }
}

export async function persistCareTherapy(
  careTherapy: CareTherapyState,
  fullState: AppState
): Promise<void> {
  writeLocalFallback(fullState);
  try {
    const dbRef = getDb();
    if (!dbRef) return;
    const db = await dbRef;
    await db.put("kv", careTherapy, "careTherapy");
  } catch {
    // Fallback saved
  }
}

export async function persistProfile(
  profile: BabyProfile,
  fullState: AppState
): Promise<void> {
  writeLocalFallback(fullState);
  try {
    const dbRef = getDb();
    if (!dbRef) return;
    const db = await dbRef;
    await db.put("kv", profile, "profile");
  } catch {
    // Fallback saved
  }
}

export async function persistTimers(
  activeTimers: ActiveTimers,
  fullState: AppState
): Promise<void> {
  writeLocalFallback(fullState);
  try {
    const dbRef = getDb();
    if (!dbRef) return;
    const db = await dbRef;
    await db.put("kv", activeTimers, "activeTimers");
  } catch {
    // Fallback saved
  }
}

export async function persistUpsertLog(
  log: TrackerLog,
  fullState: AppState
): Promise<void> {
  writeLocalFallback(fullState);
  try {
    const dbRef = getDb();
    if (!dbRef) return;
    const db = await dbRef;
    await db.put("logs", log);
  } catch {
    // Fallback saved
  }
}

export async function persistDeleteLog(
  id: string,
  fullState: AppState
): Promise<void> {
  writeLocalFallback(fullState);
  try {
    const dbRef = getDb();
    if (!dbRef) return;
    const db = await dbRef;
    await db.delete("logs", id);
  } catch {
    // Fallback saved
  }
}

export function buildBackupPayload(state: AppState): BackupPayload {
  return {
    app: "mali-ritam",
    version: 1,
    exportedAt: new Date().toISOString(),
    profile: state.profile,
    logs: state.logs,
    activeTimers: state.activeTimers,
    careTherapy: state.careTherapy,
  };
}

export function parseAndValidateBackup(rawJson: string): {
  ok: true;
  state: AppState;
} | {
  ok: false;
  error: string;
} {
  try {
    const parsed = JSON.parse(rawJson) as Partial<BackupPayload>;
    if (!parsed || typeof parsed !== "object") {
      return { ok: false, error: "Datoteka nije ispravna rezervna kopija." };
    }
    if (!parsed.profile || typeof parsed.profile !== "object") {
      return { ok: false, error: "Nedostaju podaci o profilu bebe u rezervnoj kopiji." };
    }
    if (!Array.isArray(parsed.logs)) {
      return { ok: false, error: "Nedostaje lista zapisa u rezervnoj kopiji." };
    }

    const validLogs: TrackerLog[] = [];
    for (const item of parsed.logs) {
      if (!item || typeof item !== "object" || typeof item.id !== "string") continue;
      if (
        item.kind === "sleep" &&
        typeof item.startTime === "number" &&
        typeof item.endTime === "number"
      ) {
        validLogs.push({
          ...item,
          tags: Array.isArray(item.tags) ? item.tags : [],
        });
      } else if (
        item.kind === "feed" &&
        typeof item.startTime === "number" &&
        typeof item.endTime === "number" &&
        (item.feedType === "breast" || item.feedType === "bottle")
      ) {
        validLogs.push(item);
      } else if (
        item.kind === "diaper" &&
        typeof item.time === "number" &&
        (item.diaperType === "wet" ||
          item.diaperType === "dirty" ||
          item.diaperType === "both")
      ) {
        validLogs.push(item);
      } else if (
        item.kind === "care" &&
        typeof item.time === "number" &&
        (item.careType === "tummy_time" || item.careType === "vitamin_d")
      ) {
        validLogs.push(item);
      }
    }

    validLogs.sort((a, b) => getLogTimestamp(b) - getLogTimestamp(a));

    const nowMs = Date.now();
    const defaults = createDefaultProfile(nowMs);
    const rawState: AppState = {
      profile: {
        ...defaults,
        ...parsed.profile,
        birthDate: parsed.profile.birthDate || defaults.birthDate,
        onboardingComplete: true,
      },
      logs: validLogs,
      activeTimers: {
        ...createEmptyTimers(),
        ...(parsed.activeTimers ?? {}),
      },
      careTherapy: normalizeCareTherapyState(parsed.careTherapy),
    };
    const state = migrateLegacyVitaminD(rawState, nowMs);
    return { ok: true, state };
  } catch {
    return {
      ok: false,
      error:
        "Nije moguće pročitati datoteku. Proveri da li je u pitanju rezervna kopija iz aplikacije Mali Ritam.",
    };
  }
}

export function generateId(prefix: string): string {
  if (typeof crypto !== "undefined" && typeof crypto.randomUUID === "function") {
    return `${prefix}_${crypto.randomUUID()}`;
  }
  return `${prefix}_${Date.now().toString(36)}_${Math.random().toString(36).slice(2, 10)}`;
}
