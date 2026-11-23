"use client";

import React, { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import {
  BookOpen,
  Clock,
  CloudOff,
  Eye,
  History,
  Home,
  Lock,
  Moon,
  RotateCcw,
  Sparkles,
  Sun,
  X,
} from "lucide-react";
import {
  AccessMode,
  ActiveTimers,
  AppState,
  BabyProfile,
  BreastSide,
  CareActionVerb,
  CareCategory,
  CareEntry,
  CareItem,
  CareTemplateKey,
  CloudSyncStatus,
  FeedLog,
  SleepLog,
  SleepTag,
  ThemePreference,
  TrackerLog,
  getLogTimestamp,
} from "@/types/baby";
import {
  buildBackupPayload,
  createDefaultAppState,
  createEmptyTimers,
  generateId,
  loadAppState,
  parseAndValidateBackup,
  persistCareTherapy,
  persistDeleteLog,
  persistFullState,
  persistProfile,
  persistTimers,
  persistUpsertLog,
  closeLocalDb,
  requestPersistentStorage,
} from "@/lib/storage";
import {
  createEmptyCareTherapyState,
  deleteCareEntry,
  recordCareEntry,
  restoreCareEntry,
  setCareItemArchived,
  setCareItemPinned,
  updateCareEntry,
  upsertCareItem,
} from "@/lib/care-therapy";
import {
  DEFAULT_PARENT_PIN,
  buildFamilyShareUrl,
  clearParentSessionUnlocked,
  detectInitialAccessMode,
  enqueueSyncMutation,
  ensureExistingLocalDataMigrated,
  fetchCloudFamilyState,
  flushSyncQueue,
  getPendingMutationCount,
  getStoredParentPin,
  hasPendingSyncMutations,
  resetSandboxOnServer,
  setStoredParentPin,
  verifyParentPinOnlineOrLocal,
} from "@/lib/cloud-sync";
import {
  displayBabyName,
  formatDurationCompactSr,
  formatSrPlural,
  resolveTheme,
  toLocalDateKey,
} from "@/lib/serbian";
import {
  computeReassuranceSnapshot,
  computeSevenDayRhythm,
} from "@/lib/science-engine";
import {
  MicroCelebrationCategory,
  pickMaternalMicroMessage,
  triggerGentleHaptic,
} from "@/lib/micro-messages";
import { getWorkspace, wipeLocalWorkspaceData, wsKey } from "@/lib/workspace";
import { SandboxBanner } from "@/components/SandboxBanner";
import { generateSevenDaySampleLogs } from "@/lib/sample-data";
import { OnboardingSheet } from "@/components/OnboardingSheet";
import { CelebrationState, TodayTab } from "@/components/TodayTab";
import { RhythmTab } from "@/components/RhythmTab";
import { ScienceTab } from "@/components/ScienceTab";
import { HistorySettingsTab } from "@/components/HistorySettingsTab";
import { NurseryDialog } from "@/components/NurseryDialog";

type TabKey = "today" | "rhythm" | "science" | "history";

interface ToastState {
  id: number;
  message: string;
  undoLabel?: string;
  onUndo?: () => void;
}

const PWA_TIP_DISMISSED_BASE = "mali-ritam-pwa-tip-dismissed";
const EMPTY_FAMILY_CARE_THERAPY = createEmptyCareTherapyState({ migrated: true });

export function MaliRitamApp() {
  const [hydrated, setHydrated] = useState(false);
  const [state, setState] = useState<AppState>(() => createDefaultAppState());
  const [storageEngine, setStorageEngine] = useState<
    "indexeddb" | "localstorage"
  >("indexeddb");
  const [isStoragePersisted, setIsStoragePersisted] = useState(false);
  const [activeTab, setActiveTab] = useState<TabKey>("today");
  const [scienceFocusCard, setScienceFocusCard] = useState<string | null>(null);
  const [nowMs, setNowMs] = useState<number>(0);
  const [toast, setToast] = useState<ToastState | null>(null);
  const [celebration, setCelebration] = useState<CelebrationState | null>(null);
  const [showPwaHelper, setShowPwaHelper] = useState(false);

  const [accessMode, setAccessMode] = useState<AccessMode>("parent");
  const [syncStatus, setSyncStatus] = useState<CloudSyncStatus>("synced");
  const [pendingCount, setPendingCount] = useState<number>(0);
  const [parentPin, setParentPin] = useState<string>(DEFAULT_PARENT_PIN);
  const [unlockModalOpen, setUnlockModalOpen] = useState(false);
  const [pinInput, setPinInput] = useState("");
  const [pinError, setPinError] = useState("");
  const [unlockBusy, setUnlockBusy] = useState(false);

  const toastTimerRef = useRef<number | null>(null);
  const toastFocusedRef = useRef<boolean>(false);
  const celebrationTimerRef = useRef<number | null>(null);
  const stateRef = useRef(state);
  const accessModeRef = useRef<AccessMode>(accessMode);
  const lastServerTimeRef = useRef<string | null>(null);
  const localThemeOverrideRef = useRef<ThemePreference | null>(null);
  const localMutationSeqRef = useRef<number>(0);

  useEffect(() => {
    stateRef.current = state;
  }, [state]);

  useEffect(() => {
    accessModeRef.current = accessMode;
  }, [accessMode]);

  const scheduleToastDismiss = useCallback((delayMs: number) => {
    if (toastTimerRef.current) window.clearTimeout(toastTimerRef.current);
    toastTimerRef.current = window.setTimeout(() => {
      if (!toastFocusedRef.current) {
        setToast(null);
      }
    }, delayMs);
  }, []);

  const showToast = useCallback(
    (message: string, onUndo?: () => void, undoLabel: string = "Poništi") => {
      toastFocusedRef.current = false;
      setToast({
        id: Date.now(),
        message,
        undoLabel: onUndo ? undoLabel : undefined,
        onUndo,
      });
      scheduleToastDismiss(onUndo ? 6500 : 3800);
    },
    [scheduleToastDismiss]
  );

  const triggerCelebration = useCallback(
    (
      ring: "sleep" | "feed" | "diaper" | "care",
      category: MicroCelebrationCategory
    ) => {
      triggerGentleHaptic();
      const msg = pickMaternalMicroMessage(category);
      if (celebrationTimerRef.current) {
        window.clearTimeout(celebrationTimerRef.current);
      }
      setCelebration({ id: Date.now(), ring, message: msg });
      celebrationTimerRef.current = window.setTimeout(() => {
        setCelebration(null);
      }, 14000);
    },
    []
  );

  const syncWithCloud = useCallback(
    async (options?: { useDelta?: boolean }) => {
      const currentPending = getPendingMutationCount();
      setPendingCount(currentPending);

      if (typeof navigator !== "undefined" && !navigator.onLine) {
        setSyncStatus("offline");
        return;
      }

      if (accessModeRef.current === "parent" && hasPendingSyncMutations()) {
        setSyncStatus("syncing");
        const flushRes = await flushSyncQueue("parent");
        const remaining = getPendingMutationCount();
        setPendingCount(remaining);
        if (flushRes.offline) {
          setSyncStatus("offline");
          return;
        }
        if (flushRes.authError) {
          setSyncStatus("error");
          showToast(
            "Porodični PIN se razlikuje — otključaj režim za roditelje u Podešavanjima."
          );
          return;
        }
        if (!flushRes.ok) {
          setSyncStatus("error");
          return;
        }
      }

      const seqBeforePull = localMutationSeqRef.current;
      const canDelta =
        Boolean(options?.useDelta) &&
        Boolean(lastServerTimeRef.current) &&
        stateRef.current.logs.length > 0 &&
        !hasPendingSyncMutations();

      const sinceIso =
        canDelta && lastServerTimeRef.current
          ? new Date(
              new Date(lastServerTimeRef.current).getTime() - 60_000
            ).toISOString()
          : null;

      const pullRes = await fetchCloudFamilyState({
        since: sinceIso,
        existingLogs: stateRef.current.logs,
        existingCareTherapy: stateRef.current.careTherapy,
        accessMode: accessModeRef.current,
      });

      if (!pullRes.ok || !pullRes.state) {
        if (typeof navigator !== "undefined" && !navigator.onLine) {
          setSyncStatus("offline");
        } else if (getPendingMutationCount() > 0) {
          setSyncStatus("offline");
        } else {
          setSyncStatus("error");
        }
        return;
      }

      lastServerTimeRef.current = pullRes.serverTime ?? null;

      if (
        seqBeforePull === localMutationSeqRef.current &&
        (pullRes.hasCloudData || accessModeRef.current === "family")
      ) {
        const nextState: AppState =
          accessModeRef.current === "family" && localThemeOverrideRef.current
            ? {
                ...pullRes.state,
                profile: {
                  ...pullRes.state.profile,
                  themePreference: localThemeOverrideRef.current,
                },
              }
            : pullRes.state;

        setState(nextState);
        // Porodični pregled je samo za čitanje i NIKADA ne sme da prebriše
        // lokalne privatne podatke „Nega i terapija” sačuvane na ovom uređaju.
        if (accessModeRef.current === "parent") {
          void persistFullState(nextState);
        }
      }

      const remainingAfter = getPendingMutationCount();
      setPendingCount(remainingAfter);
      setSyncStatus(remainingAfter > 0 ? "offline" : "synced");
    },
    [showToast]
  );

  const enqueueAndFlush = useCallback(
    (mutation: Parameters<typeof enqueueSyncMutation>[0]) => {
      localMutationSeqRef.current += 1;
      const nextQueue = enqueueSyncMutation(mutation);
      const count = getPendingMutationCount(nextQueue);
      setPendingCount(count);

      if (typeof navigator !== "undefined" && !navigator.onLine) {
        setSyncStatus("offline");
        return;
      }

      setSyncStatus("syncing");
      void flushSyncQueue(accessModeRef.current).then((res) => {
        const remaining = getPendingMutationCount();
        setPendingCount(remaining);
        if (res.offline) {
          setSyncStatus("offline");
        } else if (!res.ok) {
          setSyncStatus("error");
        } else {
          setSyncStatus(remaining > 0 ? "offline" : "synced");
        }
      });
    },
    []
  );

  // Initial load from IndexedDB + localStorage fallback + Neon Postgres cloud sync
  useEffect(() => {
    let active = true;
    const init = async () => {
      const now = Date.now();
      const initialMode = detectInitialAccessMode();
      setAccessMode(initialMode);
      accessModeRef.current = initialMode;
      setParentPin(getStoredParentPin());

      const [loaded, persisted] = await Promise.all([
        loadAppState(),
        requestPersistentStorage(),
      ]);
      if (!active) return;

      setStorageEngine(loaded.storageEngine);
      setIsStoragePersisted(persisted);
      setNowMs(now);

      if (initialMode === "parent") {
        ensureExistingLocalDataMigrated(loaded.state);
      }

      const pendingAtStart = getPendingMutationCount();
      setPendingCount(pendingAtStart);
      stateRef.current = loaded.state;

      const shouldAwaitCloudBeforePaint =
        initialMode === "family" || !loaded.state.profile.onboardingComplete;

      if (shouldAwaitCloudBeforePaint) {
        setState(loaded.state);
        try {
          await Promise.race([
            syncWithCloud({ useDelta: false }),
            new Promise((resolve) => window.setTimeout(resolve, 3500)),
          ]);
        } catch {
          // Nastavi sa lokalnim stanjem ako oblak ne odgovori na vreme
        }
        if (!active) return;
        setHydrated(true);
      } else {
        setState(loaded.state);
        setHydrated(true);
        void syncWithCloud({ useDelta: false });
      }

      // Show friendly Home Screen helper card if not already running as installed PWA
      if (initialMode === "parent") {
        try {
          const isStandalone =
            window.matchMedia("(display-mode: standalone)").matches ||
            Boolean((navigator as { standalone?: boolean }).standalone);
          const dismissed =
            window.localStorage.getItem(wsKey(PWA_TIP_DISMISSED_BASE)) === "1";
          if (!isStandalone && !dismissed) {
            setShowPwaHelper(true);
          }
        } catch {
          // Ignoriši ako matchMedia/localStorage nisu dostupni
        }
      }
    };
    void init();
    return () => {
      active = false;
    };
  }, [syncWithCloud]);

  // 1-second live tick + instant wake-up recalculation + offline retry & 15s live polling
  useEffect(() => {
    if (!hydrated) return;

    const refreshClock = () => {
      setNowMs(Date.now());
    };

    const handleWakeAndSync = () => {
      refreshClock();
      if (!document.hidden) {
        void syncWithCloud({ useDelta: false });
      }
    };

    const handleOnline = () => {
      refreshClock();
      void syncWithCloud({ useDelta: false });
    };

    const handleOffline = () => {
      setSyncStatus("offline");
    };

    const tickInterval = window.setInterval(refreshClock, 1000);
    const pollInterval = window.setInterval(() => {
      if (!document.hidden) {
        void syncWithCloud({ useDelta: true });
      }
    }, 15000);

    document.addEventListener("visibilitychange", handleWakeAndSync);
    window.addEventListener("focus", handleWakeAndSync);
    window.addEventListener("pageshow", handleWakeAndSync);
    window.addEventListener("online", handleOnline);
    window.addEventListener("offline", handleOffline);

    return () => {
      window.clearInterval(tickInterval);
      window.clearInterval(pollInterval);
      document.removeEventListener("visibilitychange", handleWakeAndSync);
      window.removeEventListener("focus", handleWakeAndSync);
      window.removeEventListener("pageshow", handleWakeAndSync);
      window.removeEventListener("online", handleOnline);
      window.removeEventListener("offline", handleOffline);
    };
  }, [hydrated, syncWithCloud]);

  const effectiveNow = nowMs;
  const resolvedTheme = resolveTheme(
    state.profile.themePreference,
    effectiveNow
  );

  // Sync theme to <meta name="color-scheme">, data-theme, and localStorage
  useEffect(() => {
    if (!hydrated) return;
    const meta = document.querySelector('meta[name="color-scheme"]');
    if (meta) {
      meta.setAttribute("content", resolvedTheme);
    }
    document.documentElement.setAttribute("data-theme", resolvedTheme);
    try {
      window.localStorage.setItem(
        wsKey("mali-ritam-theme-pref"),
        state.profile.themePreference
      );
    } catch {
      // Ignoriši greške lokalne memorije
    }
  }, [hydrated, resolvedTheme, state.profile.themePreference]);

  // Cross-tab theme sync
  useEffect(() => {
    const onStorage = (e: StorageEvent) => {
      if (
        e.key === wsKey("mali-ritam-theme-pref") &&
        (e.newValue === "auto" ||
          e.newValue === "light" ||
          e.newValue === "dark")
      ) {
        const pref = e.newValue as ThemePreference;
        setState((prev) => ({
          ...prev,
          profile: { ...prev.profile, themePreference: pref },
        }));
      }
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);

  const dismissPwaHelper = useCallback(() => {
    setShowPwaHelper(false);
    try {
      window.localStorage.setItem(wsKey(PWA_TIP_DISMISSED_BASE), "1");
    } catch {
      // Ignoriši
    }
  }, []);

  const updateProfile = useCallback(
    (nextProfile: BabyProfile) => {
      if (accessModeRef.current === "family") {
        // U porodičnom režimu dozvoljavamo samo lokalnu promenu izgleda (svetlo/tamno)
        localThemeOverrideRef.current = nextProfile.themePreference;
        setState((prev) => ({
          ...prev,
          profile: {
            ...prev.profile,
            themePreference: nextProfile.themePreference,
          },
        }));
        return;
      }
      setState((prev) => {
        const nextState: AppState = { ...prev, profile: nextProfile };
        void persistProfile(nextProfile, nextState);
        return nextState;
      });
      enqueueAndFlush({ profile: nextProfile });
    },
    [enqueueAndFlush]
  );

  const handleQuickToggleTheme = useCallback(() => {
    const target: ThemePreference = resolvedTheme === "dark" ? "light" : "dark";
    updateProfile({ ...state.profile, themePreference: target });
    showToast(
      target === "dark"
        ? "Uključen je Noćni mir — prigušen ekran za mirne noći."
        : "Uključen je dnevni izgled Jutarnji lan."
    );
  }, [resolvedTheme, state.profile, updateProfile, showToast]);

  const handleOnboardingComplete = useCallback(
    (profile: BabyProfile, withSampleData: boolean) => {
      const now = Date.now();
      const logs = withSampleData
        ? generateSevenDaySampleLogs(profile, now)
        : [];
      const nextState: AppState = {
        profile: {
          ...profile,
          onboardingComplete: true,
          isSampleData: withSampleData,
        },
        logs,
        activeTimers: createEmptyTimers(),
        careTherapy: createEmptyCareTherapyState({ migrated: true }),
      };
      setState(nextState);
      setNowMs(now);
      void persistFullState(nextState);
      enqueueAndFlush({
        profile: nextState.profile,
        activeTimers: nextState.activeTimers,
        clearSampleData: true,
        upsertLogs: logs.map((log) => ({ log, isSample: withSampleData })),
      });
      triggerGentleHaptic();
      showToast(
        withSampleData
          ? "Učitan je 7-dnevni primer za istraživanje."
          : `Dobrodošla! ${displayBabyName(profile.name)} sada ima svoj miran dnevnik.`
      );
    },
    [enqueueAndFlush, showToast]
  );

  // Derived data snapshots (needed before callbacks that check cluster feeding / wet milestones)
  const snapshot = useMemo(
    () =>
      computeReassuranceSnapshot(
        state.profile,
        state.logs,
        state.activeTimers,
        effectiveNow
      ),
    [state.profile, state.logs, state.activeTimers, effectiveNow]
  );

  const sevenDays = useMemo(
    () =>
      computeSevenDayRhythm(state.logs, state.activeTimers, effectiveNow),
    [state.logs, state.activeTimers, effectiveNow]
  );

  // --- LOG CRUD HELPERS WITH UNIVERSAL "PONIŠTI" UNDO ---
  const removeLogSilently = useCallback(
    (logId: string) => {
      if (accessModeRef.current !== "parent") return;
      setState((prev) => {
        const nextLogs = prev.logs.filter((l) => l.id !== logId);
        const nextState: AppState = { ...prev, logs: nextLogs };
        void persistDeleteLog(logId, nextState);
        return nextState;
      });
      enqueueAndFlush({ deleteIds: [logId] });
    },
    [enqueueAndFlush]
  );

  const restoreLogSilently = useCallback(
    (log: TrackerLog) => {
      if (accessModeRef.current !== "parent") return;
      const stamped: TrackerLog = {
        ...log,
        updatedAt: Date.now(),
        isSample: log.isSample ?? log.id.startsWith("demo_"),
      };
      setState((prev) => {
        const nextLogs = [stamped, ...prev.logs].sort(
          (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
        );
        const nextState: AppState = { ...prev, logs: nextLogs };
        void persistUpsertLog(stamped, nextState);
        return nextState;
      });
      enqueueAndFlush({
        upsertLogs: [{ log: stamped, isSample: stamped.isSample }],
      });
    },
    [enqueueAndFlush]
  );

  const handleAddLogWithFeedback = useCallback(
    (
      log: TrackerLog,
      toastLabel: string,
      ring: "sleep" | "feed" | "diaper" | "care"
    ) => {
      if (accessModeRef.current !== "parent") return;
      restoreLogSilently(log);

      // Pick context-aware celebration category
      let cat: MicroCelebrationCategory = "care_done";
      if (ring === "sleep") {
        cat = "sleep_done";
      } else if (ring === "feed") {
        cat = snapshot.feeding.isClusterFeeding ? "cluster_feed" : "feed_done";
      } else if (ring === "diaper") {
        const addsWet =
          log.kind === "diaper" &&
          (log.diaperType === "wet" || log.diaperType === "both");
        const nextWetTotal = snapshot.diapers.wetCount24h + (addsWet ? 1 : 0);
        cat =
          addsWet && nextWetTotal >= 5
            ? "hydration_milestone"
            : "diaper_done";
      }

      triggerCelebration(ring, cat);
      showToast(toastLabel, () => {
        removeLogSilently(log.id);
        setCelebration(null);
        showToast("Unos je poništen.");
      });
    },
    [
      restoreLogSilently,
      removeLogSilently,
      snapshot.feeding.isClusterFeeding,
      snapshot.diapers.wetCount24h,
      triggerCelebration,
      showToast,
    ]
  );

  const handleUpdateLog = useCallback(
    (updated: TrackerLog) => {
      if (accessModeRef.current !== "parent") return;
      const stamped: TrackerLog = {
        ...updated,
        updatedAt: Date.now(),
        isSample: updated.isSample ?? updated.id.startsWith("demo_"),
      };
      setState((prev) => {
        const nextLogs = prev.logs
          .map((l) => (l.id === stamped.id ? stamped : l))
          .sort((a, b) => getLogTimestamp(b) - getLogTimestamp(a));
        const nextState: AppState = { ...prev, logs: nextLogs };
        void persistUpsertLog(stamped, nextState);
        return nextState;
      });
      enqueueAndFlush({
        upsertLogs: [{ log: stamped, isSample: stamped.isSample }],
      });
    },
    [enqueueAndFlush]
  );

  const handleDeleteLog = useCallback(
    (target: TrackerLog) => {
      if (accessModeRef.current !== "parent") return;
      removeLogSilently(target.id);
      showToast("Zapis je obrisan.", () => {
        restoreLogSilently(target);
        showToast("Zapis je vraćen.");
      });
    },
    [removeLogSilently, restoreLogSilently, showToast]
  );

  // --- SLEEP LIVE TIMER HANDLERS (WITH UNDO) ---
  const handleStartSleep = useCallback(
    (startTime: number, tags: SleepTag[]) => {
      if (accessModeRef.current !== "parent") return;
      const nextTimers: ActiveTimers = {
        ...stateRef.current.activeTimers,
        sleep: { startTime, tags },
      };
      setState((prev) => {
        const updatedTimers: ActiveTimers = {
          ...prev.activeTimers,
          sleep: { startTime, tags },
        };
        const nextState: AppState = { ...prev, activeTimers: updatedTimers };
        void persistTimers(updatedTimers, nextState);
        return nextState;
      });
      enqueueAndFlush({ activeTimers: nextTimers });
      setNowMs(Date.now());
      triggerCelebration("sleep", "sleep_start");
      showToast("Praćenje spavanja je pokrenuto.", () => {
        const clearedTimers: ActiveTimers = {
          ...stateRef.current.activeTimers,
          sleep: null,
        };
        setState((prev) => {
          const nextTimersUndo: ActiveTimers = {
            ...prev.activeTimers,
            sleep: null,
          };
          const nextState: AppState = { ...prev, activeTimers: nextTimersUndo };
          void persistTimers(nextTimersUndo, nextState);
          return nextState;
        });
        enqueueAndFlush({ activeTimers: clearedTimers });
        setCelebration(null);
        showToast("Pokretanje spavanja je poništeno.");
      });
    },
    [enqueueAndFlush, triggerCelebration, showToast]
  );

  const handleToggleActiveSleepTag = useCallback(
    (tag: SleepTag) => {
      if (accessModeRef.current !== "parent") return;
      const curSleep = stateRef.current.activeTimers.sleep;
      if (!curSleep) return;
      const existing = curSleep.tags;
      const nextTags = existing.includes(tag)
        ? existing.filter((t) => t !== tag)
        : [...existing, tag];
      const nextTimers: ActiveTimers = {
        ...stateRef.current.activeTimers,
        sleep: { ...curSleep, tags: nextTags },
      };
      setState((prev) => {
        if (!prev.activeTimers.sleep) return prev;
        const nextState: AppState = { ...prev, activeTimers: nextTimers };
        void persistTimers(nextTimers, nextState);
        return nextState;
      });
      enqueueAndFlush({ activeTimers: nextTimers });
    },
    [enqueueAndFlush]
  );

  const handleStopSleep = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const activeSleep = state.activeTimers.sleep;
    if (!activeSleep) return;

    const endTime = Date.now();
    const effectiveEnd = Math.max(endTime, activeSleep.startTime + 60 * 1000);
    const savedDurMin = Math.max(
      1,
      Math.round((effectiveEnd - activeSleep.startTime) / 60000)
    );
    const newLog: SleepLog = {
      id: generateId("sleep"),
      kind: "sleep",
      startTime: activeSleep.startTime,
      endTime: effectiveEnd,
      tags: activeSleep.tags,
      updatedAt: endTime,
      isSample: false,
    };

    const nextTimers: ActiveTimers = {
      ...stateRef.current.activeTimers,
      sleep: null,
    };

    setState((prev) => {
      const updatedTimers: ActiveTimers = { ...prev.activeTimers, sleep: null };
      const nextLogs = [newLog, ...prev.logs].sort(
        (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
      );
      const nextState: AppState = {
        ...prev,
        logs: nextLogs,
        activeTimers: updatedTimers,
      };
      void persistFullState(nextState);
      return nextState;
    });
    enqueueAndFlush({
      activeTimers: nextTimers,
      upsertLogs: [{ log: newLog, isSample: false }],
    });
    setNowMs(endTime);
    triggerCelebration("sleep", "sleep_done");
    showToast(
      `Sačuvano spavanje (${formatDurationCompactSr(savedDurMin)}).`,
      () => {
        const restoredTimers: ActiveTimers = {
          ...stateRef.current.activeTimers,
          sleep: activeSleep,
        };
        setState((prev) => {
          const nextLogs = prev.logs.filter((l) => l.id !== newLog.id);
          const nextTimersUndo: ActiveTimers = {
            ...prev.activeTimers,
            sleep: activeSleep,
          };
          const nextState: AppState = {
            ...prev,
            logs: nextLogs,
            activeTimers: nextTimersUndo,
          };
          void persistFullState(nextState);
          return nextState;
        });
        enqueueAndFlush({
          activeTimers: restoredTimers,
          deleteIds: [newLog.id],
        });
        setCelebration(null);
        showToast("Spavanje je vraćeno u aktivan tajmer.");
      }
    );
  }, [state.activeTimers.sleep, enqueueAndFlush, triggerCelebration, showToast]);

  // --- BREASTFEEDING LIVE TIMER HANDLERS (WITH UNDO & OFFSET) ---
  const handleStartOrSwitchBreastFeed = useCallback(
    (side: BreastSide, offsetMinutes: number = 0) => {
      if (accessModeRef.current !== "parent") return;
      const now = Date.now();
      const offsetSec = Math.max(0, offsetMinutes * 60);
      const cur = stateRef.current.activeTimers.feed;
      let nextFeed;
      if (!cur) {
        nextFeed = {
          startTime: now - offsetSec * 1000,
          activeSide: side,
          isPaused: false,
          lastResumedAt: now,
          leftAccumSec: side === "left" ? offsetSec : 0,
          rightAccumSec: side === "right" ? offsetSec : 0,
        };
      } else {
        let left = cur.leftAccumSec;
        let right = cur.rightAccumSec;
        if (!cur.isPaused && cur.lastResumedAt) {
          const delta = Math.max(
            0,
            Math.floor((now - cur.lastResumedAt) / 1000)
          );
          if (cur.activeSide === "left") left += delta;
          else right += delta;
        }
        if (cur.activeSide === side && !cur.isPaused) {
          nextFeed = {
            ...cur,
            isPaused: true,
            lastResumedAt: null,
            leftAccumSec: left,
            rightAccumSec: right,
          };
        } else {
          nextFeed = {
            ...cur,
            activeSide: side,
            isPaused: false,
            lastResumedAt: now,
            leftAccumSec: left,
            rightAccumSec: right,
          };
        }
      }
      const nextTimers: ActiveTimers = {
        ...stateRef.current.activeTimers,
        feed: nextFeed,
      };
      setState((prev) => {
        const nextState: AppState = { ...prev, activeTimers: nextTimers };
        void persistTimers(nextTimers, nextState);
        return nextState;
      });
      enqueueAndFlush({ activeTimers: nextTimers });
      setNowMs(now);
      triggerGentleHaptic();
    },
    [enqueueAndFlush]
  );

  const handleTogglePauseBreastFeed = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const now = Date.now();
    const cur = stateRef.current.activeTimers.feed;
    if (!cur) return;
    let left = cur.leftAccumSec;
    let right = cur.rightAccumSec;
    if (!cur.isPaused && cur.lastResumedAt) {
      const delta = Math.max(0, Math.floor((now - cur.lastResumedAt) / 1000));
      if (cur.activeSide === "left") left += delta;
      else right += delta;
    }
    const nextFeed = {
      ...cur,
      isPaused: !cur.isPaused,
      lastResumedAt: cur.isPaused ? now : null,
      leftAccumSec: left,
      rightAccumSec: right,
    };
    const nextTimers: ActiveTimers = {
      ...stateRef.current.activeTimers,
      feed: nextFeed,
    };
    setState((prev) => {
      const nextState: AppState = { ...prev, activeTimers: nextTimers };
      void persistTimers(nextTimers, nextState);
      return nextState;
    });
    enqueueAndFlush({ activeTimers: nextTimers });
  }, [enqueueAndFlush]);

  const handleFinishBreastFeed = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const cur = state.activeTimers.feed;
    if (!cur) return;

    const now = Date.now();
    let left = cur.leftAccumSec;
    let right = cur.rightAccumSec;
    if (!cur.isPaused && cur.lastResumedAt) {
      const delta = Math.max(0, Math.floor((now - cur.lastResumedAt) / 1000));
      if (cur.activeSide === "left") left += delta;
      else right += delta;
    }
    if (left + right < 30) {
      if (cur.activeSide === "left") left = Math.max(left, 60);
      else right = Math.max(right, 60);
    }
    const totalMin = Math.max(1, Math.round((left + right) / 60));

    const log: FeedLog = {
      id: generateId("feed"),
      kind: "feed",
      startTime: cur.startTime,
      endTime: Math.max(now, cur.startTime + (left + right) * 1000),
      feedType: "breast",
      leftDurationSec: left,
      rightDurationSec: right,
      lastSide: cur.activeSide,
      updatedAt: now,
      isSample: false,
    };

    const nextTimers: ActiveTimers = {
      ...stateRef.current.activeTimers,
      feed: null,
    };

    setState((prev) => {
      const updatedTimers: ActiveTimers = { ...prev.activeTimers, feed: null };
      const nextLogs = [log, ...prev.logs].sort(
        (a, b) => getLogTimestamp(b) - getLogTimestamp(a)
      );
      const nextState: AppState = {
        ...prev,
        logs: nextLogs,
        activeTimers: updatedTimers,
      };
      void persistFullState(nextState);
      return nextState;
    });
    enqueueAndFlush({
      activeTimers: nextTimers,
      upsertLogs: [{ log, isSample: false }],
    });

    triggerCelebration(
      "feed",
      snapshot.feeding.isClusterFeeding ? "cluster_feed" : "feed_done"
    );
    showToast(
      `Podoj je sačuvan (${formatDurationCompactSr(totalMin)}).`,
      () => {
        removeLogSilently(log.id);
        setCelebration(null);
        showToast("Sačuvani podoj je poništen.");
      }
    );
  }, [
    state.activeTimers.feed,
    snapshot.feeding.isClusterFeeding,
    enqueueAndFlush,
    triggerCelebration,
    removeLogSilently,
    showToast,
  ]);

  const handleCancelBreastFeed = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const nextTimers: ActiveTimers = {
      ...stateRef.current.activeTimers,
      feed: null,
    };
    setState((prev) => {
      const updatedTimers: ActiveTimers = { ...prev.activeTimers, feed: null };
      const nextState: AppState = { ...prev, activeTimers: updatedTimers };
      void persistTimers(updatedTimers, nextState);
      return nextState;
    });
    enqueueAndFlush({ activeTimers: nextTimers });
    showToast("Tajmer podoja je otkazan.");
  }, [enqueueAndFlush, showToast]);

  // --- NEGA I TERAPIJA (ISKLJUČIVO LOKALNO I PRIVATNO DOK NE POSTOJI SERVERSKA PRIJAVA) ---
  const handleSaveCareItem = useCallback(
    (input: {
      id?: string;
      name: string;
      category?: CareCategory;
      actionVerb: CareActionVerb;
      pediatricianNote?: string;
      pinned: boolean;
      templateKey?: CareTemplateKey;
    }) => {
      if (accessModeRef.current !== "parent") return;
      const now = Date.now();
      let savedName = input.name.trim();
      let reusedVitD = false;

      setState((prev) => {
        const res = upsertCareItem(
          prev.careTherapy,
          input,
          now,
          () => generateId("care_item")
        );
        savedName = res.item.name;
        reusedVitD = res.reusedExistingVitaminD;
        const nextProfile: BabyProfile =
          res.item.templateKey === "vitamin_d"
            ? { ...prev.profile, vitaminDReminder: res.item.pinned }
            : prev.profile;
        const nextState: AppState = {
          ...prev,
          profile: nextProfile,
          careTherapy: res.care,
        };
        void persistCareTherapy(res.care, nextState);
        return nextState;
      });

      triggerGentleHaptic();
      showToast(
        reusedVitD
          ? `Postojeća stavka „${savedName}” je ažurirana.`
          : `Stavka „${savedName}” je sačuvana na ovom uređaju.`
      );
    },
    [showToast]
  );

  const handleToggleCareItemPin = useCallback(
    (itemId: string, pinned: boolean) => {
      if (accessModeRef.current !== "parent") return;
      const now = Date.now();
      setState((prev) => {
        const nextCare = setCareItemPinned(prev.careTherapy, itemId, pinned, now);
        const target = nextCare.items.find((i) => i.id === itemId);
        const nextProfile: BabyProfile =
          target?.templateKey === "vitamin_d"
            ? { ...prev.profile, vitaminDReminder: target.pinned }
            : prev.profile;
        const nextState: AppState = {
          ...prev,
          profile: nextProfile,
          careTherapy: nextCare,
        };
        void persistCareTherapy(nextCare, nextState);
        return nextState;
      });
      showToast(
        pinned ? "Stavka je zakačena na karticu Danas." : "Stavka je otkačena sa kartice Danas."
      );
    },
    [showToast]
  );

  const handleSetCareItemArchived = useCallback(
    (itemId: string, archived: boolean) => {
      if (accessModeRef.current !== "parent") return;
      const now = Date.now();
      setState((prev) => {
        const nextCare = setCareItemArchived(
          prev.careTherapy,
          itemId,
          archived,
          now
        );
        const target = nextCare.items.find((i) => i.id === itemId);
        const nextProfile: BabyProfile =
          target?.templateKey === "vitamin_d"
            ? { ...prev.profile, vitaminDReminder: target.pinned }
            : prev.profile;
        const nextState: AppState = {
          ...prev,
          profile: nextProfile,
          careTherapy: nextCare,
        };
        void persistCareTherapy(nextCare, nextState);
        return nextState;
      });
      showToast(
        archived
          ? "Stavka je arhivirana — njena istorija ostaje sačuvana."
          : "Stavka je vraćena iz arhive."
      );
    },
    [showToast]
  );

  const handleRecordCareEntry = useCallback(
    (input: {
      item: CareItem;
      recordedAt: number;
      note?: string;
      idempotencyKey: string;
    }): CareEntry | null => {
      if (accessModeRef.current !== "parent") return null;
      const now = Date.now();
      const prevCare = stateRef.current.careTherapy;
      const res = recordCareEntry(prevCare, {
        item: input.item,
        recordedAt: input.recordedAt,
        nowMs: now,
        loggedByName: prevCare.localCaregiverName,
        loggedByVerified: false,
        note: input.note,
        idempotencyKey: input.idempotencyKey,
        entryId: generateId("care_entry"),
      });

      if (res.deduplicated) {
        return res.entry;
      }

      setState((prev) => {
        const applied = recordCareEntry(prev.careTherapy, {
          item: input.item,
          recordedAt: input.recordedAt,
          nowMs: now,
          loggedByName: prev.careTherapy.localCaregiverName,
          loggedByVerified: false,
          note: input.note,
          idempotencyKey: input.idempotencyKey,
          entryId: res.entry.id,
        });
        const nextState: AppState = {
          ...prev,
          careTherapy: applied.care,
        };
        void persistCareTherapy(applied.care, nextState);
        return nextState;
      });

      triggerGentleHaptic();
      showToast(`Unos sačuvan · ${input.item.name}`, () => {
        setState((prev) => {
          const undone = deleteCareEntry(prev.careTherapy, res.entry.id);
          const nextState: AppState = { ...prev, careTherapy: undone.care };
          void persistCareTherapy(undone.care, nextState);
          return nextState;
        });
        showToast("Unos je poništen.");
      });
      return res.entry;
    },
    [showToast]
  );

  const handleUpdateCareEntry = useCallback(
    (entryId: string, patch: { recordedAt: number; note?: string }) => {
      if (accessModeRef.current !== "parent") return;
      const now = Date.now();
      setState((prev) => {
        const nextCare = updateCareEntry(prev.careTherapy, entryId, patch, now);
        const nextState: AppState = { ...prev, careTherapy: nextCare };
        void persistCareTherapy(nextCare, nextState);
        return nextState;
      });
      showToast("Unos sačuvan.");
    },
    [showToast]
  );

  const handleDeleteCareEntryWithUndo = useCallback(
    (entry: CareEntry) => {
      if (accessModeRef.current !== "parent") return;
      setState((prev) => {
        const res = deleteCareEntry(prev.careTherapy, entry.id);
        const nextState: AppState = { ...prev, careTherapy: res.care };
        void persistCareTherapy(res.care, nextState);
        return nextState;
      });
      showToast("Unos je uklonjen.", () => {
        setState((prev) => {
          const restored = restoreCareEntry(prev.careTherapy, entry);
          const nextState: AppState = { ...prev, careTherapy: restored };
          void persistCareTherapy(restored, nextState);
          return nextState;
        });
        showToast("Unos je vraćen.");
      }, "Vrati");
    },
    [showToast]
  );

  const handleUpdateLocalCaregiverName = useCallback(
    (name: string) => {
      if (accessModeRef.current !== "parent") return;
      const trimmed = name.trim() || undefined;
      setState((prev) => {
        const nextCare = {
          ...prev.careTherapy,
          localCaregiverName: trimmed,
        };
        const nextState: AppState = { ...prev, careTherapy: nextCare };
        void persistCareTherapy(nextCare, nextState);
        return nextState;
      });
      showToast(
        trimmed
          ? `Lokalna oznaka osobe je sačuvana (${trimmed}).`
          : "Lokalna oznaka osobe je uklonjena."
      );
    },
    [showToast]
  );

  // --- SAMPLE DATA / RESET / BACKUP / FAMILY SHARING ---
  const handleLoadSampleData = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const now = Date.now();
    const nextProfile: BabyProfile = {
      ...stateRef.current.profile,
      isSampleData: true,
      onboardingComplete: true,
    };
    const sampleLogs = generateSevenDaySampleLogs(nextProfile, now).map(
      (l) => ({ ...l, isSample: true, updatedAt: now })
    );
    const nextState: AppState = {
      profile: nextProfile,
      logs: sampleLogs,
      activeTimers: createEmptyTimers(),
      careTherapy: stateRef.current.careTherapy,
    };
    setState(nextState);
    void persistFullState(nextState);
    enqueueAndFlush({
      profile: nextProfile,
      activeTimers: nextState.activeTimers,
      clearSampleData: true,
      upsertLogs: sampleLogs.map((log) => ({ log, isSample: true })),
    });
    setNowMs(now);
    showToast("Učitan je 7-dnevni primer za istraživanje grafikona.");
  }, [enqueueAndFlush, showToast]);

  const handleClearSampleOnly = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const now = Date.now();
    const nextProfile: BabyProfile = {
      ...stateRef.current.profile,
      isSampleData: false,
      onboardingComplete: true,
    };
    const remainingRealLogs = stateRef.current.logs.filter(
      (l) => !l.id.startsWith("demo_") && !l.isSample
    );
    const nextState: AppState = {
      profile: nextProfile,
      logs: remainingRealLogs,
      activeTimers: stateRef.current.activeTimers,
      careTherapy: stateRef.current.careTherapy,
    };
    setState(nextState);
    void persistFullState(nextState);
    enqueueAndFlush({
      clearSampleData: true,
      profile: nextProfile,
    });
    setNowMs(now);
    setCelebration(null);
    showToast("Primer podataka je uklonjen — sada vidiš samo realne zapise.");
  }, [enqueueAndFlush, showToast]);

  const handleResetFresh = useCallback(() => {
    if (accessModeRef.current !== "parent") return;
    const now = Date.now();
    const nextProfile: BabyProfile = {
      ...stateRef.current.profile,
      isSampleData: false,
      onboardingComplete: true,
    };
    const nextState: AppState = {
      profile: nextProfile,
      logs: [],
      activeTimers: createEmptyTimers(),
      careTherapy: createEmptyCareTherapyState({ migrated: true }),
    };
    setState(nextState);
    void persistFullState(nextState);
    enqueueAndFlush({
      clearAllData: true,
      profile: nextProfile,
      activeTimers: nextState.activeTimers,
    });
    setNowMs(now);
    setCelebration(null);
    setActiveTab("today");
    showToast("Svi zapisi su obrisani — spreman je čist početak za bebu.");
  }, [enqueueAndFlush, showToast]);

  const handleExportJson = useCallback(() => {
    const payload = buildBackupPayload(state);
    const json = JSON.stringify(payload, null, 2);
    const blob = new Blob([json], { type: "application/json;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `mali-ritam-bekap-${toLocalDateKey(Date.now())}.json`;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);
    showToast("Rezervna kopija je uspešno preuzeta.");
  }, [state, showToast]);

  const handleImportJson = useCallback(
    (raw: string) => {
      if (accessModeRef.current !== "parent") return;
      const result = parseAndValidateBackup(raw);
      if (!result.ok) {
        showToast(result.error);
        return;
      }
      setState(result.state);
      void persistFullState(result.state);
      enqueueAndFlush({
        profile: result.state.profile,
        activeTimers: result.state.activeTimers,
        upsertLogs: result.state.logs.map((log) => ({
          log,
          isSample: log.id.startsWith("demo_"),
        })),
      });
      showToast(
        `Uspešno je učitano ${formatSrPlural(result.state.logs.length, "zapis", "zapisa", "zapisa")} iz rezervne kopije.`
      );
    },
    [enqueueAndFlush, showToast]
  );

  const handleShareFamilyLink = useCallback(async () => {
    const shareUrl = buildFamilyShareUrl();
    const babyName = displayBabyName(state.profile.name);
    const shareMessage = `Uživo pregled za našeg dečaka (${babyName}): ${shareUrl} — možete u svakom trenutku da pratite spavanje, podoje i pelene uživo (režim samo za pregled, bez mogućnosti slučajne izmene).`;

    try {
      if (typeof navigator !== "undefined" && navigator.share) {
        await navigator.share({
          title: `Mali Ritam · Porodični pregled uživo (${babyName})`,
          text: shareMessage,
          url: shareUrl,
        });
        showToast("Link za porodični pregled uživo je podeljen.");
        return;
      }
    } catch {
      // Ako je deljenje otkazano ili nedostupno, kopiraj u clipboard
    }

    try {
      if (typeof navigator !== "undefined" && navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(shareMessage);
        showToast(
          "Link za porodični pregled uživo je kopiran — spreman za Viber ili WhatsApp."
        );
        return;
      }
    } catch {
      // Fallback poruka
    }

    showToast(`Link za porodicu: ${shareUrl}`);
  }, [state.profile.name, showToast]);

  const handleUpdateParentPin = useCallback(
    (newPin: string) => {
      if (accessModeRef.current !== "parent") return;
      if (!/^\d{4}$/.test(newPin.trim())) {
        showToast("Porodični PIN mora imati tačno 4 cifre.");
        return;
      }
      const trimmed = newPin.trim();
      setStoredParentPin(trimmed);
      setParentPin(trimmed);
      enqueueAndFlush({ newPin: trimmed });
      showToast(`Porodični PIN je sačuvan (${trimmed}).`);
    },
    [enqueueAndFlush, showToast]
  );

  const handleSwitchAccessMode = useCallback(
    (nextMode: AccessMode) => {
      if (nextMode === "family") {
        clearParentSessionUnlocked();
        setAccessMode("family");
        accessModeRef.current = "family";
        setActiveTab("today");
        showToast("Prebačeno na porodični pregled uživo (samo čitanje).");
      } else {
        setPinInput("");
        setPinError("");
        setUnlockModalOpen(true);
      }
    },
    [showToast]
  );

  const handleUnlockParentSubmit = useCallback(
    async (e: React.FormEvent) => {
      e.preventDefault();
      setUnlockBusy(true);
      setPinError("");
      const res = await verifyParentPinOnlineOrLocal(pinInput);
      setUnlockBusy(false);

      if (!res.ok) {
        setPinError(res.error || "Pogrešan PIN kod.");
        return;
      }

      setParentPin(getStoredParentPin());
      setAccessMode("parent");
      accessModeRef.current = "parent";
      localThemeOverrideRef.current = null;
      setUnlockModalOpen(false);
      setPinInput("");
      setPinError("");

      try {
        const url = new URL(window.location.href);
        if (url.searchParams.has("pregled")) {
          url.searchParams.delete("pregled");
          window.history.replaceState({}, "", url.pathname + url.search + url.hash);
        }
      } catch {
        // Ignoriši
      }

      const localReload = await loadAppState();
      setState((prev) => {
        const restored: AppState = {
          ...prev,
          careTherapy: localReload.state.careTherapy,
        };
        stateRef.current = restored;
        return restored;
      });

      void syncWithCloud({ useDelta: false });
      showToast("Otključan je režim za mamu i tatu — beleženje je aktivno.");
    },
    [pinInput, showToast, syncWithCloud]
  );

  // Test poligon: briše SAMO ovaj sandbox household (server + lokalno), pa ponovo učitava
  const handleResetSandbox = useCallback(async () => {
    if (!getWorkspace().isSandbox) return;
    const serverOk = await resetSandboxOnServer();
    await closeLocalDb();
    await wipeLocalWorkspaceData();
    if (!serverOk) {
      window.alert("Brisanje na serveru nije uspelo. Proveri vezu i pokušaj ponovo.");
    }
    window.location.reload();
  }, []);

  // Serene skeleton while local storage hydrates
  if (!hydrated) {
    return (
      <div className="min-h-dvh flex items-center justify-center px-4">
        <div className="w-full max-w-lg space-y-4 animate-pulse">
          <div className="h-10 w-40 rounded-2xl bg-[var(--surface-subtle)]" />
          <div className="h-52 rounded-3xl bg-[var(--surface-subtle)]" />
          <div className="grid grid-cols-2 gap-3">
            <div className="h-36 rounded-3xl bg-[var(--surface-subtle)]" />
            <div className="h-36 rounded-3xl bg-[var(--surface-subtle)]" />
          </div>
        </div>
      </div>
    );
  }

  if (!state.profile.onboardingComplete && accessMode === "parent") {
    return (
      <>
        <SandboxBanner onReset={handleResetSandbox} />
        <OnboardingSheet
          initialProfile={state.profile}
          nowMs={effectiveNow}
          resolvedTheme={resolvedTheme}
          onToggleTheme={handleQuickToggleTheme}
          onComplete={handleOnboardingComplete}
        />
      </>
    );
  }

  const navItems: Array<{
    key: TabKey;
    label: string;
    Icon: typeof Home;
  }> = [
    { key: "today", label: "Danas", Icon: Home },
    { key: "rhythm", label: "Ritam", Icon: Clock },
    { key: "science", label: "Nauka", Icon: BookOpen },
    { key: "history", label: "Istorija", Icon: History },
  ];

  return (
    <div className="min-h-dvh flex flex-col">
      <SandboxBanner onReset={handleResetSandbox} />
      {/* STICKY HEADER */}
      <header className="sticky top-0 z-30 bg-[var(--bg)]/92 backdrop-blur-md border-b border-[var(--border)]/80 safe-top">
        <div className="max-w-2xl mx-auto px-4 pb-3 flex items-center justify-between gap-3">
          <div className="flex items-center gap-2.5 min-w-0">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              src="/apple-touch-icon.png?v=2"
              alt="Mali Ritam ikonica"
              width={40}
              height={40}
              className="w-10 h-10 rounded-xl object-cover border border-[var(--border)] shadow-xs shrink-0"
            />
            <div>
              <span className="block font-editorial text-lg font-semibold leading-tight text-[var(--text)]">
                Mali Ritam
              </span>
              <span className="block text-sm font-medium text-[var(--text-muted)] leading-tight">
                {displayBabyName(state.profile.name)}
              </span>
            </div>
          </div>

          <button
            type="button"
            onClick={handleQuickToggleTheme}
            aria-label={
              resolvedTheme === "dark"
                ? "Prebaci na dnevni izgled Jutarnji lan"
                : "Prebaci na noćni izgled Noćni mir"
            }
            className="inline-flex items-center gap-2 h-11 px-4 rounded-full bg-[var(--surface)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer shrink-0 shadow-[var(--shadow-soft)]"
          >
            {resolvedTheme === "dark" ? (
              <>
                <Sun
                  className="w-4.5 h-4.5 text-[var(--terracotta)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Dan</span>
              </>
            ) : (
              <>
                <Moon
                  className="w-4.5 h-4.5 text-[var(--slate)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Noćni mir</span>
              </>
            )}
          </button>
        </div>

        {/* Read-only Family Mode Header Banner */}
        {accessMode === "family" && (
          <div className="bg-[var(--sage-soft)] border-t border-[var(--sage)]/25">
            <div className="max-w-2xl mx-auto px-4 py-2 flex flex-wrap items-center justify-between gap-2 text-sm">
              <span className="inline-flex items-center gap-1.5 font-semibold text-[var(--sage-text)]">
                <Eye
                  className="w-4 h-4 shrink-0"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Porodični pregled uživo</span>
              </span>
              <button
                type="button"
                onClick={() => handleSwitchAccessMode("parent")}
                className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[var(--surface)] text-[var(--text)] border border-[var(--sage)]/35 font-semibold hover:border-[var(--sage)] transition-colors cursor-pointer"
              >
                <Lock className="w-3.5 h-3.5" strokeWidth={1.75} aria-hidden="true" />
                <span>Otključaj režim za roditelje</span>
              </button>
            </div>
          </div>
        )}

        {/* Calm Subtle Offline / Pending Sync Badge */}
        {(syncStatus === "offline" || pendingCount > 0) && (
          <div className="bg-[var(--surface-subtle)] border-t border-[var(--border)]">
            <div className="max-w-2xl mx-auto px-4 py-2 flex items-center gap-2 text-sm font-medium text-[var(--text-muted)]">
              <CloudOff
                className="w-4 h-4 text-[var(--terracotta)] shrink-0"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>
                Sačuvano na ovom uređaju — sinhronizovaće se čim stigne mreža
                (unosi sa drugih uređaja možda nedostaju)
              </span>
            </div>
          </div>
        )}

        {/* Persistent Sample Data Clear Banner (Parent Mode Only) */}
        {accessMode === "parent" && state.profile.isSampleData && (
          <div className="bg-[var(--terracotta-soft)] border-t border-[var(--terracotta)]/20">
            <div className="max-w-2xl mx-auto px-4 py-2.5 flex flex-wrap items-center justify-between gap-2 text-sm">
              <span className="inline-flex items-center gap-1.5 font-semibold text-[var(--terracotta-text)]">
                <Sparkles
                  className="w-4 h-4 shrink-0"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Pregledaš 7-dnevni primer podataka</span>
              </span>
              <button
                type="button"
                onClick={handleClearSampleOnly}
                className="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full bg-[var(--surface)] text-[var(--text)] border border-[var(--terracotta)]/35 font-semibold hover:border-[var(--terracotta)] transition-colors cursor-pointer"
              >
                <RotateCcw
                  className="w-3.5 h-3.5"
                  strokeWidth={2}
                  aria-hidden="true"
                />
                <span>Obriši primer i počni od nule</span>
              </button>
            </div>
          </div>
        )}
      </header>

      {/* MAIN CONTENT */}
      <main className="flex-1 w-full max-w-2xl mx-auto px-4 pt-4 pb-32 space-y-4">
        {/* FRIENDLY DISMISSIBLE HOME SCREEN PROTECTION HELPER (WHEN NOT STANDALONE PWA) */}
        {accessMode === "parent" && showPwaHelper && activeTab === "today" && (
          <aside className="rounded-3xl bg-[var(--surface)] border border-[var(--sage)]/35 p-4 sm:p-5 shadow-[var(--shadow-soft)] space-y-3">
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-center gap-3.5">
                <div className="flex flex-col items-center gap-1 shrink-0">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img
                    src="/apple-touch-icon.png?v=2"
                    alt="Mali Ritam ikonica za početni ekran"
                    width={56}
                    height={56}
                    className="w-14 h-14 rounded-[14px] object-cover border border-[var(--border)] shadow-sm"
                  />
                  <span className="text-[11px] font-semibold text-[var(--text-muted)] leading-none">
                    Mali Ritam
                  </span>
                </div>
                <div>
                  <h2 className="text-base font-semibold text-[var(--text)] leading-snug">
                    Postavi Mali Ritam kao aplikaciju na iPhone
                  </h2>
                  <p className="text-sm text-[var(--text-muted)] mt-1 leading-relaxed">
                    Dobićeš ovu slatku ikonicu na početnom ekranu i aplikacija će
                    se otvarati preko celog ekrana — bez Safari traka:
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={dismissPwaHelper}
                aria-label="Zatvori uputstvo za početni ekran"
                className="w-10 h-10 rounded-xl bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--text)] inline-flex items-center justify-center shrink-0 cursor-pointer"
              >
                <X className="w-4.5 h-4.5" strokeWidth={1.75} aria-hidden="true" />
              </button>
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 text-sm text-[var(--text)]">
              <div className="rounded-2xl bg-[var(--surface-subtle)] px-3.5 py-2.5">
                <strong>1. iPhone (Safari):</strong> Dodirni dugme{" "}
                <strong>Deli</strong> (kvadrat sa strelicom nagore u dnu ekrana)
              </div>
              <div className="rounded-2xl bg-[var(--surface-subtle)] px-3.5 py-2.5">
                <strong>2. Dodaj ikonicu:</strong> Izaberi{" "}
                <strong>„Dodaj na početni ekran”</strong> (
                <em>Add to Home Screen</em>) → <strong>Dodaj</strong>
              </div>
            </div>
          </aside>
        )}

        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={activeTab}
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -4 }}
            transition={{ duration: 0.17, ease: [0.22, 1, 0.36, 1] }}
          >
            {activeTab === "today" && (
              <TodayTab
                profile={state.profile}
                snapshot={snapshot}
                activeTimers={state.activeTimers}
                careTherapy={
                  accessMode === "parent"
                    ? state.careTherapy
                    : EMPTY_FAMILY_CARE_THERAPY
                }
                nowMs={effectiveNow}
                celebration={celebration}
                accessMode={accessMode}
                syncStatus={syncStatus}
                pendingCount={pendingCount}
                onDismissCelebration={() => setCelebration(null)}
                onStartSleep={handleStartSleep}
                onToggleActiveSleepTag={handleToggleActiveSleepTag}
                onStopSleep={handleStopSleep}
                onStartOrSwitchBreastFeed={handleStartOrSwitchBreastFeed}
                onTogglePauseBreastFeed={handleTogglePauseBreastFeed}
                onFinishBreastFeed={handleFinishBreastFeed}
                onCancelBreastFeed={handleCancelBreastFeed}
                onAddLogWithFeedback={handleAddLogWithFeedback}
                onUpdateLog={handleUpdateLog}
                onSaveCareItem={handleSaveCareItem}
                onToggleCareItemPin={handleToggleCareItemPin}
                onSetCareItemArchived={handleSetCareItemArchived}
                onRecordCareEntry={handleRecordCareEntry}
                onUpdateCareEntry={handleUpdateCareEntry}
                onDeleteCareEntryWithUndo={handleDeleteCareEntryWithUndo}
                onUpdateLocalCaregiverName={handleUpdateLocalCaregiverName}
                onOpenScienceCard={(cardId) => {
                  setScienceFocusCard(cardId);
                  setActiveTab("science");
                }}
                onShareFamilyLink={() => {
                  void handleShareFamilyLink();
                }}
                onOpenUnlockParent={() => handleSwitchAccessMode("parent")}
                onNotify={(msg) => showToast(msg)}
              />
            )}

            {activeTab === "rhythm" && (
              <RhythmTab
                profile={state.profile}
                benchmarks={snapshot.benchmarks}
                sevenDays={sevenDays}
                nowMs={effectiveNow}
              />
            )}

            {activeTab === "science" && (
              <ScienceTab
                key={scienceFocusCard ?? "default"}
                initialExpandedId={scienceFocusCard}
              />
            )}

            {activeTab === "history" && (
              <HistorySettingsTab
                profile={state.profile}
                logs={state.logs}
                careTherapy={
                  accessMode === "parent"
                    ? state.careTherapy
                    : EMPTY_FAMILY_CARE_THERAPY
                }
                nowMs={effectiveNow}
                storageEngine={storageEngine}
                isStoragePersisted={isStoragePersisted}
                accessMode={accessMode}
                syncStatus={syncStatus}
                pendingCount={pendingCount}
                parentPin={parentPin}
                onUpdateParentPin={handleUpdateParentPin}
                onShareFamilyLink={() => {
                  void handleShareFamilyLink();
                }}
                onOpenUnlockParent={() => handleSwitchAccessMode("parent")}
                onSwitchAccessMode={handleSwitchAccessMode}
                onUpdateProfile={updateProfile}
                onUpdateLog={handleUpdateLog}
                onDeleteLog={handleDeleteLog}
                onUpdateCareEntry={handleUpdateCareEntry}
                onDeleteCareEntry={handleDeleteCareEntryWithUndo}
                onExportJson={handleExportJson}
                onImportJson={handleImportJson}
                onLoadSampleData={handleLoadSampleData}
                onResetFresh={handleResetFresh}
                onNotify={(msg) => showToast(msg)}
              />
            )}
          </motion.div>
        </AnimatePresence>
      </main>

      {/* ACCESSIBLE TOAST REGION WITH FOCUS-PAUSED DISMISSAL AND "PONIŠTI" UNDO */}
      <div role="region" aria-label="Obaveštenja">
        <AnimatePresence>
          {toast && (
            <motion.div
              key={toast.id}
              role="status"
              aria-live="polite"
              data-testid="app-toast"
              initial={{ opacity: 0, y: 12 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: 8 }}
              transition={{ duration: 0.18 }}
              onFocus={() => {
                toastFocusedRef.current = true;
                if (toastTimerRef.current) {
                  window.clearTimeout(toastTimerRef.current);
                }
              }}
              onBlur={(e) => {
                if (!e.currentTarget.contains(e.relatedTarget as Node | null)) {
                  toastFocusedRef.current = false;
                  scheduleToastDismiss(2500);
                }
              }}
              className="fixed left-1/2 -translate-x-1/2 z-40 w-[calc(100%-2rem)] max-w-md pointer-events-auto"
              style={{
                bottom: "calc(5.6rem + env(safe-area-inset-bottom, 0px))",
              }}
            >
              <div className="rounded-2xl bg-[var(--surface-elevated)] text-[var(--text)] border border-[var(--border-strong)] px-4 py-3.5 shadow-[var(--shadow-card)] flex items-center justify-between gap-2.5 text-base font-medium">
                <span className="min-w-0 break-words">{toast.message}</span>
                <div className="flex items-center gap-1.5 shrink-0">
                  {toast.onUndo && (
                    <button
                      type="button"
                      data-testid="toast-undo-btn"
                      onClick={() => {
                        const fn = toast.onUndo;
                        toastFocusedRef.current = false;
                        setToast(null);
                        fn?.();
                      }}
                      className="min-h-10 px-3.5 py-1.5 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] text-sm font-bold shrink-0 cursor-pointer"
                    >
                      {toast.undoLabel ?? "Poništi"}
                    </button>
                  )}
                  <button
                    type="button"
                    onClick={() => {
                      toastFocusedRef.current = false;
                      setToast(null);
                    }}
                    aria-label="Zatvori obaveštenje"
                    className="w-9 h-9 rounded-xl bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--text)] inline-flex items-center justify-center shrink-0 cursor-pointer"
                  >
                    <X className="w-4 h-4" strokeWidth={2} aria-hidden="true" />
                  </button>
                </div>
              </div>
            </motion.div>
          )}
        </AnimatePresence>
      </div>

      {/* DIALOG: OTKLJUČAJ REŽIM ZA RODITELJE */}
      <NurseryDialog
        open={unlockModalOpen}
        onClose={() => {
          setUnlockModalOpen(false);
          setPinError("");
        }}
        title="Otključaj režim za roditelje"
      >
        <form onSubmit={handleUnlockParentSubmit} className="space-y-4">
          <p className="text-base leading-relaxed text-[var(--text-muted)]">
            Unesi 4-cifreni porodični PIN kako bi na ovom uređaju uključila
            beleženje spavanja, podoja i pelena (podrazumevani PIN je{" "}
            <strong className="text-[var(--text)]">2026</strong>).
          </p>

          <div>
            <label
              htmlFor="parent-pin-input"
              className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
            >
              Porodični PIN (4 cifre)
            </label>
            <input
              id="parent-pin-input"
              type="password"
              inputMode="numeric"
              pattern="\d{4}"
              maxLength={4}
              autoFocus
              required
              value={pinInput}
              onChange={(e) => {
                setPinError("");
                setPinInput(e.target.value.replace(/\D/g, "").slice(0, 4));
              }}
              placeholder="••••"
              className="w-full min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-xl font-bold tracking-[0.4em] text-center text-[var(--text)] tabular-nums"
            />
            {pinError && (
              <p className="mt-2 text-sm font-semibold text-[var(--terracotta-text)]">
                {pinError}
              </p>
            )}
          </div>

          <div className="flex justify-end gap-2 pt-1">
            <button
              type="button"
              onClick={() => {
                setUnlockModalOpen(false);
                setPinError("");
              }}
              className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
            >
              Otkaži
            </button>
            <button
              type="submit"
              disabled={unlockBusy || pinInput.length !== 4}
              className="min-h-12 px-5 rounded-xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] disabled:opacity-60 text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
            >
              {unlockBusy ? "Provera..." : "Otključaj režim za mamu i tatu"}
            </button>
          </div>
        </form>
      </NurseryDialog>

      {/* STICKY THUMB-ZONE BOTTOM NAVIGATION BAR */}
      <nav
        aria-label="Glavna navigacija"
        className="fixed bottom-0 left-0 right-0 z-30 bg-[var(--surface)]/95 backdrop-blur-md border-t border-[var(--border)] safe-bottom pt-2"
      >
        <div className="max-w-2xl mx-auto grid grid-cols-4 gap-1">
          {navItems.map(({ key, label, Icon }) => {
            const active = activeTab === key;
            return (
              <button
                key={key}
                type="button"
                onClick={() => {
                  setActiveTab(key);
                  window.scrollTo({ top: 0, behavior: "smooth" });
                }}
                aria-current={active ? "page" : undefined}
                className={`min-h-14 py-1.5 px-1.5 rounded-2xl flex flex-col items-center justify-center gap-1 transition-colors cursor-pointer ${
                  active
                    ? "text-[var(--sage)] bg-[var(--sage-soft)]/75 font-bold"
                    : "text-[var(--text-muted)] hover:text-[var(--text)] font-medium"
                }`}
              >
                <Icon
                  className="w-5 h-5"
                  strokeWidth={active ? 2.15 : 1.75}
                  aria-hidden="true"
                />
                <span className="text-sm leading-none">{label}</span>
              </button>
            );
          })}
        </div>
      </nav>
    </div>
  );
}
