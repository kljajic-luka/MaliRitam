import {
  AccessMode,
  ActiveTimers,
  AppState,
  BabyProfile,
  CareTherapyState,
  TrackerLog,
  getLogTimestamp,
} from "@/types/baby";
import {
  createEmptyCareTherapyState,
  isLegacyVitaminDLog,
} from "@/lib/care-therapy";
import { getWorkspace, wsKey } from "@/lib/workspace";

export const DEFAULT_PARENT_PIN = "2026";

const SYNC_QUEUE_KEY_BASE = "mali-ritam-sync-queue-v1";
const PARENT_PIN_KEY_BASE = "mali-ritam-parent-pin";
const CLOUD_MIGRATED_KEY_BASE = "mali-ritam-cloud-migrated-v1";
const LAST_SYNCED_KEY_BASE = "mali-ritam-last-synced-at";
const UNLOCKED_SESSION_KEY_BASE = "mali-ritam-parent-unlocked";

export interface PendingUpsertItem {
  log: TrackerLog;
  updatedAt: string;
  isSample?: boolean;
}

export interface PendingSyncQueue {
  profile?: BabyProfile;
  activeTimers?: ActiveTimers;
  upserts: Record<string, PendingUpsertItem>;
  deletes: Record<string, string>;
  clearSampleData?: boolean;
  clearAllData?: boolean;
  newPin?: string;
}

export interface FamilyStateApiResponse {
  ok: boolean;
  householdId: string;
  isDelta: boolean;
  serverTime: string;
  profile: BabyProfile;
  activeTimers: ActiveTimers;
  logs: TrackerLog[];
  deletedIds: string[];
}

function emptyQueue(): PendingSyncQueue {
  return {
    upserts: {},
    deletes: {},
  };
}

export function readSyncQueue(): PendingSyncQueue {
  if (typeof window === "undefined") return emptyQueue();
  try {
    const raw = window.localStorage.getItem(wsKey(SYNC_QUEUE_KEY_BASE));
    if (!raw) return emptyQueue();
    const parsed = JSON.parse(raw) as Partial<PendingSyncQueue>;
    return {
      profile: parsed.profile,
      activeTimers: parsed.activeTimers,
      upserts: parsed.upserts && typeof parsed.upserts === "object" ? parsed.upserts : {},
      deletes: parsed.deletes && typeof parsed.deletes === "object" ? parsed.deletes : {},
      clearSampleData: Boolean(parsed.clearSampleData),
      clearAllData: Boolean(parsed.clearAllData),
      newPin: typeof parsed.newPin === "string" ? parsed.newPin : undefined,
    };
  } catch {
    return emptyQueue();
  }
}

export function writeSyncQueue(queue: PendingSyncQueue): void {
  if (typeof window === "undefined") return;
  try {
    window.localStorage.setItem(wsKey(SYNC_QUEUE_KEY_BASE), JSON.stringify(queue));
  } catch {
    // Ignoriši greške privatnog režima
  }
}

export function getPendingMutationCount(queue: PendingSyncQueue = readSyncQueue()): number {
  let count = Object.keys(queue.upserts).length + Object.keys(queue.deletes).length;
  if (queue.profile) count += 1;
  if (queue.activeTimers) count += 1;
  if (queue.clearSampleData) count += 1;
  if (queue.clearAllData) count += 1;
  if (queue.newPin) count += 1;
  return count;
}

export function hasPendingSyncMutations(): boolean {
  return getPendingMutationCount() > 0;
}

export interface EnqueueMutationInput {
  profile?: BabyProfile;
  activeTimers?: ActiveTimers;
  upsertLogs?: Array<{ log: TrackerLog; isSample?: boolean }>;
  deleteIds?: string[];
  clearSampleData?: boolean;
  clearAllData?: boolean;
  newPin?: string;
}

export function enqueueSyncMutation(input: EnqueueMutationInput): PendingSyncQueue {
  const queue = readSyncQueue();
  const nowIso = new Date().toISOString();

  if (input.clearAllData) {
    queue.upserts = {};
    queue.deletes = {};
    queue.clearAllData = true;
    queue.clearSampleData = true;
  }

  if (input.clearSampleData) {
    for (const id of Object.keys(queue.upserts)) {
      const item = queue.upserts[id];
      if (id.startsWith("demo_") || item.isSample || item.log.isSample) {
        delete queue.upserts[id];
      }
    }
    queue.clearSampleData = true;
  }

  if (input.profile) {
    queue.profile = input.profile;
  }

  if (input.activeTimers) {
    queue.activeTimers = input.activeTimers;
  }

  if (input.newPin) {
    queue.newPin = input.newPin;
  }

  if (Array.isArray(input.upsertLogs)) {
    for (const entry of input.upsertLogs) {
      const log = entry.log;
      if (!log?.id) continue;
      // Nikada ne šalji privatne zapise nege/terapije (uključujući vitamin_d) u neautorizovani family-sync
      if (isLegacyVitaminDLog(log)) continue;
      delete queue.deletes[log.id];
      queue.upserts[log.id] = {
        log: {
          ...log,
          updatedAt: Date.now(),
          isSample: entry.isSample ?? log.isSample ?? log.id.startsWith("demo_"),
        },
        updatedAt: nowIso,
        isSample: entry.isSample ?? log.isSample ?? log.id.startsWith("demo_"),
      };
    }
  }

  if (Array.isArray(input.deleteIds)) {
    for (const id of input.deleteIds) {
      if (!id) continue;
      delete queue.upserts[id];
      queue.deletes[id] = nowIso;
    }
  }

  writeSyncQueue(queue);
  return queue;
}

export function getStoredParentPin(): string {
  if (typeof window === "undefined") return DEFAULT_PARENT_PIN;
  try {
    const val = window.localStorage.getItem(wsKey(PARENT_PIN_KEY_BASE));
    return val && /^\d{4}$/.test(val) ? val : DEFAULT_PARENT_PIN;
  } catch {
    return DEFAULT_PARENT_PIN;
  }
}

export function setStoredParentPin(pin: string): void {
  if (typeof window === "undefined") return;
  try {
    if (/^\d{4}$/.test(pin.trim())) {
      window.localStorage.setItem(wsKey(PARENT_PIN_KEY_BASE), pin.trim());
    }
  } catch {
    // Ignoriši
  }
}

export function getLastSyncedAt(): number | null {
  if (typeof window === "undefined") return null;
  try {
    const raw = window.localStorage.getItem(wsKey(LAST_SYNCED_KEY_BASE));
    if (!raw) return null;
    const ms = Number(raw);
    return Number.isFinite(ms) ? ms : null;
  } catch {
    return null;
  }
}

function setLastSyncedAt(ms: number): void {
  if (typeof window === "undefined") return;
  try {
    window.localStorage.setItem(wsKey(LAST_SYNCED_KEY_BASE), String(ms));
  } catch {
    // Ignoriši
  }
}

export function detectInitialAccessMode(): AccessMode {
  if (typeof window === "undefined") return "parent";
  try {
    const params = new URLSearchParams(window.location.search);
    const pregled = params.get("pregled");
    if (pregled === "porodica") {
      const unlocked =
        window.sessionStorage.getItem(wsKey(UNLOCKED_SESSION_KEY_BASE)) === "1";
      return unlocked ? "parent" : "family";
    }
  } catch {
    // Ignoriši
  }
  return "parent";
}

export function markParentSessionUnlocked(): void {
  if (typeof window === "undefined") return;
  try {
    window.sessionStorage.setItem(wsKey(UNLOCKED_SESSION_KEY_BASE), "1");
  } catch {
    // Ignoriši
  }
}

export function clearParentSessionUnlocked(): void {
  if (typeof window === "undefined") return;
  try {
    window.sessionStorage.removeItem(wsKey(UNLOCKED_SESSION_KEY_BASE));
  } catch {
    // Ignoriši
  }
}

export async function verifyParentPinOnlineOrLocal(
  pin: string
): Promise<{ ok: boolean; error?: string }> {
  const trimmed = pin.trim();
  if (!/^\d{4}$/.test(trimmed)) {
    return { ok: false, error: "Unesi 4-cifreni PIN kod." };
  }

  try {
    if (typeof navigator === "undefined" || navigator.onLine) {
      const res = await fetch("/api/family-sync", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        cache: "no-store",
        body: JSON.stringify({
          action: "verify_pin",
          householdId: getWorkspace().householdId,
          pin: trimmed,
        }),
      });
      const data = (await res.json()) as { ok?: boolean; error?: string };
      if (res.ok && data.ok) {
        setStoredParentPin(trimmed);
        markParentSessionUnlocked();
        return { ok: true };
      }
      if (res.status === 403) {
        return {
          ok: false,
          error: data.error || "Pogrešan PIN kod. Pokušaj ponovo.",
        };
      }
    }
  } catch {
    // Fallback na lokalnu proveru kada nema mreže
  }

  if (trimmed === getStoredParentPin()) {
    markParentSessionUnlocked();
    return { ok: true };
  }
  return { ok: false, error: "Pogrešan PIN kod. Pokušaj ponovo." };
}

/**
 * Automatski prebacuje postojeće realne zapise sna, hranjenja i pelena u Neon Postgres.
 * Privatni zapisi „Nega i terapija” (uključujući lokalnu Vitamin D istoriju)
 * NIKADA se ne otpremaju tiho u oblak.
 */
export function ensureExistingLocalDataMigrated(localState: AppState): boolean {
  if (typeof window === "undefined") return false;
  try {
    if (window.localStorage.getItem(wsKey(CLOUD_MIGRATED_KEY_BASE)) === "1") {
      return false;
    }

    const realLogs = localState.logs.filter(
      (l) => !l.id.startsWith("demo_") && !l.isSample && !isLegacyVitaminDLog(l)
    );
    const hasActiveTimers = Boolean(
      localState.activeTimers.sleep || localState.activeTimers.feed
    );
    const hasRealProfile =
      localState.profile.onboardingComplete && !localState.profile.isSampleData;

    if (realLogs.length > 0 || hasActiveTimers || hasRealProfile) {
      enqueueSyncMutation({
        profile: localState.profile,
        activeTimers: localState.activeTimers,
        upsertLogs: realLogs.map((log) => ({ log, isSample: false })),
      });
    }

    window.localStorage.setItem(wsKey(CLOUD_MIGRATED_KEY_BASE), "1");
    return realLogs.length > 0 || hasActiveTimers || hasRealProfile;
  } catch {
    return false;
  }
}

let flushInFlight: Promise<{
  ok: boolean;
  offline?: boolean;
  authError?: boolean;
}> | null = null;

export async function flushSyncQueue(accessMode: AccessMode): Promise<{
  ok: boolean;
  offline?: boolean;
  authError?: boolean;
}> {
  if (accessMode !== "parent") {
    return { ok: true };
  }

  if (typeof navigator !== "undefined" && !navigator.onLine) {
    return { ok: false, offline: true };
  }

  if (flushInFlight) {
    return flushInFlight;
  }

  flushInFlight = (async () => {
    const queueSnapshot = readSyncQueue();
    if (getPendingMutationCount(queueSnapshot) === 0) {
      return { ok: true };
    }

    const upserts = Object.values(queueSnapshot.upserts);
    const deletes = Object.entries(queueSnapshot.deletes).map(
      ([id, deletedAt]) => ({ id, deletedAt })
    );

    try {
      const res = await fetch("/api/family-sync", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-access-mode": "parent",
          "x-parent-pin": getStoredParentPin(),
        },
        cache: "no-store",
        body: JSON.stringify({
          action: "sync",
          householdId: getWorkspace().householdId,
          profile: queueSnapshot.profile,
          activeTimers: queueSnapshot.activeTimers,
          upserts,
          deletes,
          clearSampleData: queueSnapshot.clearSampleData,
          clearAllData: queueSnapshot.clearAllData,
          newPin: queueSnapshot.newPin,
        }),
      });

      if (res.status === 403) {
        return { ok: false, authError: true };
      }

      if (!res.ok) {
        return { ok: false };
      }

      // Safely remove only items that were not modified again while the request was in flight
      const latestQueue = readSyncQueue();
      for (const item of upserts) {
        if (latestQueue.upserts[item.log.id]?.updatedAt === item.updatedAt) {
          delete latestQueue.upserts[item.log.id];
        }
      }
      for (const del of deletes) {
        if (latestQueue.deletes[del.id] === del.deletedAt) {
          delete latestQueue.deletes[del.id];
        }
      }
      if (
        queueSnapshot.profile &&
        JSON.stringify(latestQueue.profile) ===
          JSON.stringify(queueSnapshot.profile)
      ) {
        delete latestQueue.profile;
      }
      if (
        queueSnapshot.activeTimers &&
        JSON.stringify(latestQueue.activeTimers) ===
          JSON.stringify(queueSnapshot.activeTimers)
      ) {
        delete latestQueue.activeTimers;
      }
      if (queueSnapshot.clearSampleData && latestQueue.clearSampleData) {
        delete latestQueue.clearSampleData;
      }
      if (queueSnapshot.clearAllData && latestQueue.clearAllData) {
        delete latestQueue.clearAllData;
      }
      if (queueSnapshot.newPin && latestQueue.newPin === queueSnapshot.newPin) {
        setStoredParentPin(queueSnapshot.newPin);
        delete latestQueue.newPin;
      }

      writeSyncQueue(latestQueue);
      setLastSyncedAt(Date.now());
      return { ok: true };
    } catch {
      return { ok: false, offline: true };
    }
  })().finally(() => {
    flushInFlight = null;
  });

  return flushInFlight;
}

export function mergeCloudStateWithPendingQueue(
  cloudState: AppState,
  queue: PendingSyncQueue = readSyncQueue(),
  preservedLocalCareTherapy?: CareTherapyState,
  preservedLocalLegacyVitaminDLogs?: TrackerLog[]
): AppState {
  let logs = [...cloudState.logs];

  if (queue.clearAllData) {
    logs = [];
  } else if (queue.clearSampleData) {
    logs = logs.filter((l) => !l.id.startsWith("demo_") && !l.isSample);
  }

  const deletedSet = new Set(Object.keys(queue.deletes));
  if (deletedSet.size > 0) {
    logs = logs.filter((l) => !deletedSet.has(l.id));
  }

  const logMap = new Map<string, TrackerLog>();
  for (const log of logs) {
    logMap.set(log.id, log);
  }
  if (!queue.clearAllData && Array.isArray(preservedLocalLegacyVitaminDLogs)) {
    for (const legacyLog of preservedLocalLegacyVitaminDLogs) {
      if (!deletedSet.has(legacyLog.id) && !logMap.has(legacyLog.id)) {
        logMap.set(legacyLog.id, legacyLog);
      }
    }
  }
  for (const item of Object.values(queue.upserts)) {
    logMap.set(item.log.id, item.log);
  }

  const mergedLogs = Array.from(logMap.values()).sort(
    (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
  );

  return {
    profile: queue.profile ?? cloudState.profile,
    activeTimers: queue.activeTimers ?? cloudState.activeTimers,
    logs: mergedLogs,
    careTherapy:
      preservedLocalCareTherapy ??
      cloudState.careTherapy ??
      createEmptyCareTherapyState({ migrated: true }),
  };
}

export async function fetchCloudFamilyState(options?: {
  since?: string | null;
  existingLogs?: TrackerLog[];
  existingCareTherapy?: CareTherapyState;
  accessMode?: AccessMode;
}): Promise<{
  ok: boolean;
  serverTime?: string;
  state?: AppState;
  hasCloudData?: boolean;
}> {
  if (typeof navigator !== "undefined" && !navigator.onLine) {
    return { ok: false };
  }

  try {
    const params = new URLSearchParams({
      householdId: getWorkspace().householdId,
      _ts: String(Date.now()),
    });
    if (options?.since) {
      params.set("since", options.since);
    }

    const res = await fetch(`/api/family-state?${params.toString()}`, {
      method: "GET",
      cache: "no-store",
      headers: {
        "Cache-Control": "no-cache",
      },
    });

    if (!res.ok) return { ok: false };
    const data = (await res.json()) as FamilyStateApiResponse;
    if (!data.ok) return { ok: false };

    let nextLogs: TrackerLog[];
    if (data.isDelta && Array.isArray(options?.existingLogs)) {
      const deletedSet = new Set(data.deletedIds ?? []);
      const map = new Map<string, TrackerLog>();
      for (const existing of options.existingLogs) {
        if (!deletedSet.has(existing.id)) {
          map.set(existing.id, existing);
        }
      }
      for (const updated of data.logs) {
        if (!deletedSet.has(updated.id)) {
          map.set(updated.id, updated);
        }
      }
      nextLogs = Array.from(map.values()).sort(
        (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
      );
    } else {
      nextLogs = [...(data.logs ?? [])].sort(
        (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
      );
    }

    const hasCloudData =
      nextLogs.length > 0 ||
      Boolean(data.activeTimers.sleep || data.activeTimers.feed) ||
      data.profile.onboardingComplete ||
      data.profile.name.trim().length > 0;

    const preservedCareTherapy =
      options?.existingCareTherapy ??
      createEmptyCareTherapyState({ migrated: true });

    const preservedLegacyVitDLogs =
      options?.accessMode === "family"
        ? []
        : (options?.existingLogs ?? []).filter(isLegacyVitaminDLog);

    const cloudAppState: AppState = {
      profile: {
        ...data.profile,
        onboardingComplete:
          data.profile.onboardingComplete ||
          nextLogs.length > 0 ||
          Boolean(data.activeTimers.sleep || data.activeTimers.feed),
      },
      activeTimers: data.activeTimers,
      logs: nextLogs,
      careTherapy: preservedCareTherapy,
    };

    const merged = mergeCloudStateWithPendingQueue(
      cloudAppState,
      readSyncQueue(),
      preservedCareTherapy,
      preservedLegacyVitDLogs
    );
    setLastSyncedAt(Date.now());

    return {
      ok: true,
      serverTime: data.serverTime,
      state: merged,
      hasCloudData,
    };
  } catch {
    return { ok: false };
  }
}

export function buildFamilyShareUrl(): string {
  if (typeof window === "undefined") {
    return "https://mali-ritam.vercel.app/?pregled=porodica";
  }
  const ws = getWorkspace();
  const params = new URLSearchParams({ pregled: "porodica" });
  if (ws.isSandbox && ws.slug) {
    params.set("prostor", ws.slug);
  }
  return `${window.location.origin}/?${params.toString()}`;
}

/** Briše SAMO sandbox household na serveru (glavna-porodica je zaštićena i na serveru). */
export async function resetSandboxOnServer(): Promise<boolean> {
  const ws = getWorkspace();
  if (!ws.isSandbox) return false;
  try {
    const res = await fetch("/api/family-sync", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      cache: "no-store",
      body: JSON.stringify({
        action: "reset_sandbox",
        householdId: ws.householdId,
      }),
    });
    const data = (await res.json()) as { ok?: boolean };
    return res.ok && Boolean(data.ok);
  } catch {
    return false;
  }
}
