"use client";

import React, { useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import {
  Baby,
  Brain,
  CheckCircle2,
  Clock,
  Cloud,
  CloudOff,
  Copy,
  Droplets,
  Eye,
  Heart,
  Link2,
  Lock,
  Milk,
  Moon,
  Pause,
  Play,
  Plus,
  RefreshCw,
  Share2,
  Sparkles,
  Square,
  Sun,
  Timer,
} from "lucide-react";
import {
  AccessMode,
  ActiveTimers,
  BabyProfile,
  BottleContent,
  BreastSide,
  CareActionVerb,
  CareCategory,
  CareEntry,
  CareItem,
  CareLog,
  CareTemplateKey,
  CareTherapyState,
  CloudSyncStatus,
  DiaperLog,
  DiaperType,
  FeedLog,
  SleepLog,
  SleepTag,
  StoolNote,
  TrackerLog,
} from "@/types/baby";
import {
  DIAPER_LABELS,
  SIDE_LABELS,
  SLEEP_TAG_SHORT_LABELS,
  STOOL_NOTE_INFO,
  displayBabyName,
  formatBabyAgeSr,
  formatClockTimer,
  formatDurationCompactSr,
  formatDurationSr,
  formatHoursDecimalSr,
  formatRelativeAgoSr,
  formatSrPlural,
  formatTime24,
  formatVolumeSr,
  fromDatetimeLocalValue,
  mlToOz,
  ozToMl,
  selectSrPluralForm,
  toDatetimeLocalValue,
} from "@/lib/serbian";
import {
  CalmTone,
  ReassuranceSnapshot,
  buildFamilyPostcardText,
  getContextualBrainInsights,
} from "@/lib/science-engine";
import { MaternalMicroMessage } from "@/lib/micro-messages";
import { generateId } from "@/lib/storage";
import { NurseryDialog } from "@/components/NurseryDialog";
import { CareTherapySection } from "@/components/CareTherapySection";

export interface CelebrationState {
  id: number;
  ring: "sleep" | "feed" | "diaper" | "care";
  message: MaternalMicroMessage;
}

interface TodayTabProps {
  profile: BabyProfile;
  snapshot: ReassuranceSnapshot;
  activeTimers: ActiveTimers;
  careTherapy: CareTherapyState;
  nowMs: number;
  celebration: CelebrationState | null;
  accessMode: AccessMode;
  syncStatus: CloudSyncStatus;
  pendingCount: number;
  onDismissCelebration: () => void;
  onStartSleep: (startTime: number, tags: SleepTag[]) => void;
  onToggleActiveSleepTag: (tag: SleepTag) => void;
  onStopSleep: () => void;
  onStartOrSwitchBreastFeed: (side: BreastSide, offsetMinutes?: number) => void;
  onTogglePauseBreastFeed: () => void;
  onFinishBreastFeed: () => void;
  onCancelBreastFeed: () => void;
  onAddLogWithFeedback: (
    log: TrackerLog,
    toastLabel: string,
    ring: "sleep" | "feed" | "diaper" | "care"
  ) => void;
  onUpdateLog: (log: TrackerLog) => void;
  onSaveCareItem: (input: {
    id?: string;
    name: string;
    category?: CareCategory;
    actionVerb: CareActionVerb;
    pediatricianNote?: string;
    pinned: boolean;
    templateKey?: CareTemplateKey;
  }) => void;
  onToggleCareItemPin: (itemId: string, pinned: boolean) => void;
  onSetCareItemArchived: (itemId: string, archived: boolean) => void;
  onRecordCareEntry: (input: {
    item: CareItem;
    recordedAt: number;
    note?: string;
    idempotencyKey: string;
  }) => CareEntry | null;
  onUpdateCareEntry: (
    entryId: string,
    patch: { recordedAt: number; note?: string }
  ) => void;
  onDeleteCareEntryWithUndo: (entry: CareEntry) => void;
  onUpdateLocalCaregiverName: (name: string) => void;
  onOpenScienceCard: (cardId: string) => void;
  onShareFamilyLink: () => void;
  onOpenUnlockParent: () => void;
  onNotify: (message: string) => void;
}

function CareRing({
  label,
  valueText,
  subText,
  ratio,
  colorVar,
  isGlowing,
  isCelebrating,
}: {
  label: string;
  valueText: string;
  subText: string;
  ratio: number;
  colorVar: string;
  isGlowing: boolean;
  isCelebrating: boolean;
}) {
  const size = 90;
  const stroke = 7;
  const radius = (size - stroke) / 2;
  const circ = 2 * Math.PI * radius;
  const clamped = Math.max(0.05, Math.min(1, ratio));
  const offset = circ * (1 - clamped);

  return (
    <div
      className={`flex flex-col items-center text-center gap-1.5 ${
        isCelebrating ? "care-ring-bloom" : ""
      }`}
    >
      <div
        className="relative w-full max-w-[88px] aspect-square inline-flex items-center justify-center"
        style={{
          filter: isGlowing
            ? "drop-shadow(0 0 8px rgba(91, 127, 110, 0.28))"
            : undefined,
        }}
      >
        <svg
          viewBox={`0 0 ${size} ${size}`}
          aria-hidden="true"
          className="w-full h-full -rotate-90"
        >
          <circle
            cx={size / 2}
            cy={size / 2}
            r={radius}
            fill="none"
            stroke="var(--border)"
            strokeWidth={stroke}
          />
          <circle
            cx={size / 2}
            cy={size / 2}
            r={radius}
            fill="none"
            stroke={colorVar}
            strokeWidth={stroke}
            strokeLinecap="round"
            strokeDasharray={circ}
            strokeDashoffset={offset}
            style={{
              transition: "stroke-dashoffset 500ms cubic-bezier(0.22, 1, 0.36, 1)",
            }}
          />
        </svg>
        <div className="absolute inset-0 flex flex-col items-center justify-center px-1">
          <span className="text-base font-bold text-[var(--text)] tabular-nums leading-tight">
            {valueText}
          </span>
          <span className="text-sm font-medium text-[var(--text-muted)] leading-none mt-0.5">
            {subText}
          </span>
        </div>
      </div>
      <span className="text-sm font-semibold text-[var(--text)] leading-tight">
        {label}
      </span>
    </div>
  );
}

function SmallProgressRing({
  ratio,
  colorVar,
}: {
  ratio: number;
  colorVar: string;
}) {
  const size = 46;
  const stroke = 4;
  const radius = (size - stroke) / 2;
  const circ = 2 * Math.PI * radius;
  const clamped = Math.max(0.06, Math.min(1, ratio));
  const offset = circ * (1 - clamped);
  return (
    <svg
      width={size}
      height={size}
      viewBox={`0 0 ${size} ${size}`}
      aria-hidden="true"
      className="shrink-0 -rotate-90"
    >
      <circle
        cx={size / 2}
        cy={size / 2}
        r={radius}
        fill="none"
        stroke="var(--border)"
        strokeWidth={stroke}
      />
      <circle
        cx={size / 2}
        cy={size / 2}
        r={radius}
        fill="none"
        stroke={colorVar}
        strokeWidth={stroke}
        strokeLinecap="round"
        strokeDasharray={circ}
        strokeDashoffset={offset}
        style={{ transition: "stroke-dashoffset 400ms ease-out" }}
      />
    </svg>
  );
}

function toneStyles(tone: CalmTone) {
  switch (tone) {
    case "thriving":
      return {
        badgeBg: "bg-[var(--sage-soft)] text-[var(--sage-text)]",
        ringColor: "var(--sage)",
      };
    case "gentle":
      return {
        badgeBg: "bg-[var(--terracotta-soft)] text-[var(--terracotta-text)]",
        ringColor: "var(--terracotta)",
      };
    case "calm":
      return {
        badgeBg: "bg-[var(--slate-soft)] text-[var(--slate-text)]",
        ringColor: "var(--slate)",
      };
    default:
      return {
        badgeBg: "bg-[var(--surface-subtle)] text-[var(--text-muted)]",
        ringColor: "var(--slate)",
      };
  }
}

const TIME_OFFSET_CHIPS = [
  { offset: 0, label: "Sada" },
  { offset: 10, label: "Pre 10 min" },
  { offset: 20, label: "Pre 20 min" },
  { offset: 30, label: "Pre 30 min" },
  { offset: -1, label: "Drugo vreme" },
] as const;

export function TodayTab({
  profile,
  snapshot,
  activeTimers,
  careTherapy,
  nowMs,
  celebration,
  accessMode,
  syncStatus,
  pendingCount,
  onDismissCelebration,
  onStartSleep,
  onToggleActiveSleepTag,
  onStopSleep,
  onStartOrSwitchBreastFeed,
  onTogglePauseBreastFeed,
  onFinishBreastFeed,
  onCancelBreastFeed,
  onAddLogWithFeedback,
  onUpdateLog,
  onSaveCareItem,
  onToggleCareItemPin,
  onSetCareItemArchived,
  onRecordCareEntry,
  onUpdateCareEntry,
  onDeleteCareEntryWithUndo,
  onUpdateLocalCaregiverName,
  onOpenScienceCard,
  onShareFamilyLink,
  onOpenUnlockParent,
  onNotify,
}: TodayTabProps) {
  const babyName = displayBabyName(profile.name);
  const ageText = formatBabyAgeSr(profile.birthDate, nowMs);

  const [feedSubModeOverride, setFeedSubModeOverride] = useState<
    "breast" | "bottle" | null
  >(null);
  const feedSubMode: "breast" | "bottle" =
    feedSubModeOverride ??
    (profile.feedingMode === "formula" ? "bottle" : "breast");

  // Breastfeeding start time offset (for sleepy thumb starting slightly late)
  const [breastOffsetMin, setBreastOffsetMin] = useState<number>(0);

  // Bottle form state
  const [bottleContent, setBottleContent] = useState<BottleContent>(
    profile.feedingMode === "breastfeeding" ? "breast_milk" : "formula"
  );
  const [bottleMl, setBottleMl] = useState<number>(100);
  const [bottleOffsetMin, setBottleOffsetMin] = useState<number>(0);
  const [customBottleTime, setCustomBottleTime] = useState<string>("");

  // Diaper time offset + stool note enrichment
  const [diaperOffsetMin, setDiaperOffsetMin] = useState<number>(0);
  const [customDiaperTime, setCustomDiaperTime] = useState<string>("");
  const [recentStoolDiaper, setRecentStoolDiaper] = useState<DiaperLog | null>(
    null
  );

  // Past sleep dialog state
  const [pastSleepOpen, setPastSleepOpen] = useState(false);
  const [pastSleepStart, setPastSleepStart] = useState("");
  const [pastSleepEnd, setPastSleepEnd] = useState("");
  const [pastSleepTags, setPastSleepTags] = useState<SleepTag[]>(["crib"]);
  const [pastSleepNote, setPastSleepNote] = useState("");

  // Manual breast feed dialog state
  const [manualFeedOpen, setManualFeedOpen] = useState(false);
  const [manualFeedStart, setManualFeedStart] = useState("");
  const [manualLeftMin, setManualLeftMin] = useState(10);
  const [manualRightMin, setManualRightMin] = useState(8);
  const [manualLastSide, setManualLastSide] = useState<BreastSide>("right");

  // Brain micro-insight index
  const [insightIdx, setInsightIdx] = useState(0);
  const insights = getContextualBrainInsights(snapshot, nowMs);
  const currentInsight = insights[insightIdx % insights.length];

  // Live timer calculations
  const sleepElapsedSec = activeTimers.sleep
    ? Math.max(0, Math.floor((nowMs - activeTimers.sleep.startTime) / 1000))
    : 0;

  let liveLeftSec = activeTimers.feed?.leftAccumSec ?? 0;
  let liveRightSec = activeTimers.feed?.rightAccumSec ?? 0;
  if (
    activeTimers.feed &&
    !activeTimers.feed.isPaused &&
    activeTimers.feed.lastResumedAt
  ) {
    const runningExtra = Math.max(
      0,
      Math.floor((nowMs - activeTimers.feed.lastResumedAt) / 1000)
    );
    if (activeTimers.feed.activeSide === "left") liveLeftSec += runningExtra;
    else liveRightSec += runningExtra;
  }
  const liveFeedTotalSec = liveLeftSec + liveRightSec;

  const openPastSleepModal = () => {
    setPastSleepStart(toDatetimeLocalValue(nowMs - 65 * 60 * 1000));
    setPastSleepEnd(toDatetimeLocalValue(nowMs - 10 * 60 * 1000));
    setPastSleepTags(["crib"]);
    setPastSleepNote("");
    setPastSleepOpen(true);
  };

  const handleSavePastSleep = (e: React.FormEvent) => {
    e.preventDefault();
    const startMs = fromDatetimeLocalValue(pastSleepStart);
    const endMs = fromDatetimeLocalValue(pastSleepEnd);
    if (endMs <= startMs) {
      onNotify("Vreme buđenja mora biti posle početka spavanja.");
      return;
    }
    const log: SleepLog = {
      id: generateId("sleep"),
      kind: "sleep",
      startTime: startMs,
      endTime: endMs,
      tags: pastSleepTags,
      note: pastSleepNote.trim() || undefined,
    };
    onAddLogWithFeedback(
      log,
      `Sačuvano spavanje (${formatDurationCompactSr((endMs - startMs) / 60000)}).`,
      "sleep"
    );
    setPastSleepOpen(false);
  };

  const openManualFeedModal = () => {
    setManualFeedStart(toDatetimeLocalValue(nowMs - 25 * 60 * 1000));
    setManualLeftMin(10);
    setManualRightMin(8);
    setManualLastSide(
      snapshot.feeding.nextSuggestedSide === "left" ? "left" : "right"
    );
    setManualFeedOpen(true);
  };

  const handleSaveManualBreastFeed = (e: React.FormEvent) => {
    e.preventDefault();
    const startMs = fromDatetimeLocalValue(manualFeedStart);
    const totalMin = Math.max(1, manualLeftMin + manualRightMin);
    const log: FeedLog = {
      id: generateId("feed"),
      kind: "feed",
      startTime: startMs,
      endTime: startMs + totalMin * 60 * 1000,
      feedType: "breast",
      leftDurationSec: manualLeftMin * 60,
      rightDurationSec: manualRightMin * 60,
      lastSide: manualLastSide,
    };
    onAddLogWithFeedback(
      log,
      `Sačuvan podoj (${formatSrPlural(totalMin, "minut", "minuta", "minuta")}).`,
      "feed"
    );
    setManualFeedOpen(false);
  };

  const handleSaveBottle = () => {
    const timeMs =
      bottleOffsetMin === -1 && customBottleTime
        ? fromDatetimeLocalValue(customBottleTime)
        : nowMs - Math.max(0, bottleOffsetMin) * 60 * 1000;
    const log: FeedLog = {
      id: generateId("feed"),
      kind: "feed",
      startTime: timeMs,
      endTime: timeMs + 12 * 60 * 1000,
      feedType: "bottle",
      bottleContent,
      volumeMl: bottleMl,
    };
    onAddLogWithFeedback(
      log,
      `Sačuvana flašica (${formatVolumeSr(bottleMl, profile.volumeUnit)}).`,
      "feed"
    );
    setBottleOffsetMin(0);
    setCustomBottleTime("");
  };

  const handleQuickDiaper = (type: DiaperType) => {
    const timeMs =
      diaperOffsetMin === -1 && customDiaperTime
        ? fromDatetimeLocalValue(customDiaperTime)
        : nowMs - Math.max(0, diaperOffsetMin) * 60 * 1000;
    const log: DiaperLog = {
      id: generateId("diaper"),
      kind: "diaper",
      time: timeMs,
      diaperType: type,
    };
    onAddLogWithFeedback(
      log,
      `Zabeležena pelena: ${DIAPER_LABELS[type]}.`,
      "diaper"
    );
    if (type === "dirty" || type === "both") {
      setRecentStoolDiaper(log);
    } else {
      setRecentStoolDiaper(null);
    }
    setDiaperOffsetMin(0);
    setCustomDiaperTime("");
  };

  const handleAttachStoolNote = (note: StoolNote) => {
    if (!recentStoolDiaper) return;
    const updated: DiaperLog = { ...recentStoolDiaper, stoolNote: note };
    onUpdateLog(updated);
    setRecentStoolDiaper(updated);
    onNotify(STOOL_NOTE_INFO[note].reassurance);
  };

  const handleAddTummyTime = () => {
    const log: CareLog = {
      id: generateId("care"),
      kind: "care",
      time: nowMs,
      careType: "tummy_time",
      durationMin: 3,
    };
    onAddLogWithFeedback(
      log,
      "Dodato 3 minuta vremena na stomaku. Bravo mama!",
      "care"
    );
  };

  const postcardText = buildFamilyPostcardText(profile, snapshot, nowMs);

  const handleSharePostcard = async () => {
    try {
      if (typeof navigator !== "undefined" && navigator.share) {
        await navigator.share({
          title: `Mali Ritam · ${babyName}`,
          text: postcardText,
        });
        onNotify("Razglednica je podeljena sa porodicom.");
        return;
      }
    } catch {
      // Korisnik je otkazao ili deljenje nije dostupno
    }
    await handleCopyPostcard();
  };

  const handleCopyPostcard = async () => {
    try {
      if (typeof navigator !== "undefined" && navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(postcardText);
        onNotify("Poruka je kopirana — spremna za Viber, WhatsApp ili SMS.");
        return;
      }
    } catch {
      // Ignoriši ako clipboard nije dostupan
    }
    onNotify("Tekst razglednice je spreman iznad dugmeta.");
  };

  const bottlePresetsMl =
    profile.volumeUnit === "oz"
      ? [1, 2, 3, 4, 5, 6].map((oz) => ({
          label: `${oz} oz`,
          ml: ozToMl(oz),
        }))
      : [30, 60, 90, 120, 150, 180].map((ml) => ({
          label: `${ml} ml`,
          ml,
        }));

  const sleepStyle = toneStyles(snapshot.sleep.tone);
  const wakeStyle = toneStyles(snapshot.wakeWindow.tone);
  const feedStyle = toneStyles(snapshot.feeding.tone);
  const diaperStyle = toneStyles(snapshot.diapers.tone);

  const sleepRingText =
    snapshot.sleep.totalMinutes24h > 0
      ? snapshot.sleep.totalHours24h.toFixed(1).replace(".", ",")
      : "0";

  const isOfflineOrPending = syncStatus === "offline" || pendingCount > 0;
  const syncStatusLabel = isOfflineOrPending
    ? "Sačuvano na ovom uređaju — sinhronizovaće se čim stigne mreža (unosi sa drugih uređaja možda nedostaju)"
    : syncStatus === "syncing"
    ? "Sinhronizacija u toku..."
    : "Sinhronizovano — san, podoji i pelene su sačuvani u oblaku";

  return (
    <div className="space-y-4">
      {/* 0. PORODIČNI PREGLED UŽIVO — UJKA / BAKA REŽIM */}
      {accessMode === "family" && (
        <section
          aria-label="Porodični pregled uživo"
          className="nursery-card p-5 space-y-3 border-[var(--sage)]/45 bg-[var(--sage-soft)]/55"
        >
          <div className="flex flex-wrap items-center justify-between gap-2">
            <span className="inline-flex items-center gap-1.5 text-sm font-semibold px-3 py-1 rounded-full bg-[var(--surface)] text-[var(--sage-text)] border border-[var(--sage)]/30">
              <Eye
                className="w-4 h-4 text-[var(--sage)] shrink-0"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Porodični pregled uživo — Ujka / Baka režim</span>
            </span>
            <button
              type="button"
              onClick={onOpenUnlockParent}
              className="inline-flex items-center gap-1.5 text-sm font-semibold text-[var(--text-muted)] hover:text-[var(--text)] underline-offset-4 hover:underline cursor-pointer"
            >
              <Lock
                className="w-3.5 h-3.5 shrink-0"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Otključaj režim za roditelje</span>
            </button>
          </div>

          <h2 className="font-editorial text-xl sm:text-2xl font-semibold text-[var(--text)] leading-snug">
            {activeTimers.sleep
              ? sleepElapsedSec < 60
                ? `Uživo praćenje: ${babyName} je upravo mirno zaspao (${formatClockTimer(sleepElapsedSec)})`
                : `Uživo praćenje: ${babyName} trenutno mirno spava već ${formatDurationSr(Math.floor(sleepElapsedSec / 60))}`
              : activeTimers.feed
              ? `Uživo praćenje: ${babyName} trenutno ima podoj (${formatClockTimer(liveFeedTotalSec)})`
              : `Danas je sve u savršenom ritmu — ${formatHoursDecimalSr(snapshot.sleep.totalHours24h)} sna, ${formatSrPlural(
                  snapshot.feeding.count24h,
                  profile.feedingMode === "breastfeeding" ? "podoj" : "obrok",
                  profile.feedingMode === "breastfeeding" ? "podoja" : "obroka",
                  profile.feedingMode === "breastfeeding" ? "podoja" : "obroka"
                )}, ${formatSrPlural(
                  snapshot.diapers.wetCount24h,
                  "mokra pelena",
                  "mokre pelene",
                  "mokrih pelena"
                )}`}
          </h2>

          <p className="text-sm sm:text-base leading-relaxed text-[var(--text-muted)]">
            Ovaj pregled se automatski osvežava na svakih 15 sekundi. Dugmad za
            izmenu i brisanje su zaključana kako ništa ne bi bilo slučajno
            promenjeno.
          </p>
        </section>
      )}

      {/* 1. WARM HERO CARD + 3 GLOWING "KRUGOVI BRIGE" */}
      <section className="nursery-card p-5 sm:p-6 space-y-5">
        <div className="flex items-start justify-between gap-3">
          <div className="min-w-0">
            <div className="flex flex-wrap items-center gap-2 mb-3">
              <span className="inline-flex items-center gap-1.5 text-sm font-semibold px-3 py-1 rounded-full bg-[var(--surface-subtle)] text-[var(--text)] border border-[var(--border)]">
                <Baby
                  className="w-4 h-4 text-[var(--sage)] shrink-0"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>{babyName}</span>
                <span className="text-[var(--text-muted)]">·</span>
                <span className="text-[var(--text-muted)] tabular-nums">
                  {ageText}
                </span>
              </span>
              <span className="inline-flex items-center gap-1.5 text-sm font-semibold px-3 py-1 rounded-full bg-[var(--gold-soft)] text-[var(--gold-text)]">
                <Sparkles
                  className="w-4 h-4 shrink-0"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>{snapshot.careRingsBadge}</span>
              </span>
            </div>

            <h1 className="font-editorial text-2xl sm:text-[1.75rem] font-semibold leading-tight text-[var(--text)]">
              {snapshot.hero.headline}
            </h1>
            <p className="mt-2 text-base leading-relaxed text-[var(--text-muted)]">
              {snapshot.hero.subline}
            </p>
          </div>

          <button
            type="button"
            onClick={handleSharePostcard}
            aria-label="Pošalji dnevnu razglednicu porodici"
            className="inline-flex items-center justify-center w-11 h-11 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-[var(--text-muted)] hover:text-[var(--text)] hover:border-[var(--border-strong)] transition-colors shrink-0 cursor-pointer"
          >
            <Share2 className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
          </button>
        </div>

        {/* 3 GLOWING KRUGOVI BRIGE (SAN · ISHRANA · PELENE) */}
        <div
          aria-label="Krugovi brige u poslednja 24 sata"
          className="rounded-2xl bg-[var(--surface-subtle)]/80 border border-[var(--border)] px-3 py-4 sm:p-4"
        >
          <div className="flex flex-wrap items-center justify-between gap-2 mb-3.5">
            <span className="text-sm font-semibold text-[var(--text)] flex items-center gap-1.5">
              <Heart
                className="w-4 h-4 text-[var(--sage)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Krugovi brige · poslednja 24 sata</span>
            </span>
          </div>
          <div className="grid grid-cols-3 gap-2">
            <CareRing
              label="San"
              valueText={sleepRingText}
              subText={
                Number.isInteger(snapshot.sleep.totalHours24h)
                  ? selectSrPluralForm(
                      snapshot.sleep.totalHours24h,
                      "sat",
                      "sata",
                      "sati"
                    )
                  : "sati"
              }
              ratio={snapshot.sleep.progressRatio}
              colorVar={
                snapshot.sleep.progressRatio >= 0.95
                  ? "var(--gold)"
                  : "var(--sage)"
              }
              isGlowing={snapshot.sleep.progressRatio >= 0.75}
              isCelebrating={celebration?.ring === "sleep"}
            />
            <CareRing
              label="Ishrana"
              valueText={String(snapshot.feeding.count24h)}
              subText={selectSrPluralForm(
                snapshot.feeding.count24h,
                profile.feedingMode === "breastfeeding" ? "podoj" : "obrok",
                profile.feedingMode === "breastfeeding" ? "podoja" : "obroka",
                profile.feedingMode === "breastfeeding" ? "podoja" : "obroka"
              )}
              ratio={snapshot.feeding.progressRatio}
              colorVar={
                snapshot.feeding.progressRatio >= 0.95
                  ? "var(--gold)"
                  : "var(--terracotta)"
              }
              isGlowing={snapshot.feeding.progressRatio >= 0.75}
              isCelebrating={celebration?.ring === "feed"}
            />
            <CareRing
              label="Pelene"
              valueText={String(snapshot.diapers.wetCount24h)}
              subText={selectSrPluralForm(
                snapshot.diapers.wetCount24h,
                "mokra",
                "mokre",
                "mokrih"
              )}
              ratio={snapshot.diapers.progressRatio}
              colorVar={
                snapshot.diapers.wetCount24h >= 5
                  ? "var(--gold)"
                  : "var(--sage)"
              }
              isGlowing={snapshot.diapers.wetCount24h >= 5}
              isCelebrating={celebration?.ring === "diaper"}
            />
          </div>
        </div>

        {/* Active sleep focus strip when baby is currently sleeping */}
        {activeTimers.sleep && (
          <div className="rounded-2xl bg-[var(--sage-soft)] border border-[var(--sage)]/30 p-4 flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              <span className="w-11 h-11 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] inline-flex items-center justify-center shrink-0">
                <Moon className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
              </span>
              <div>
                <div className="text-sm font-semibold text-[var(--sage-text)]">
                  Spava od {formatTime24(activeTimers.sleep.startTime)}
                </div>
                <div className="text-2xl font-bold text-[var(--text)] tabular-nums leading-tight">
                  {formatClockTimer(sleepElapsedSec)}
                </div>
              </div>
            </div>
            {accessMode === "parent" ? (
              <button
                type="button"
                onClick={onStopSleep}
                className="min-h-12 px-4 rounded-xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-sm font-semibold transition-colors cursor-pointer inline-flex items-center gap-2"
              >
                <Sun className="w-4.5 h-4.5" strokeWidth={1.75} aria-hidden="true" />
                <span>Probudio se</span>
              </button>
            ) : (
              <span className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-[var(--surface)] text-[var(--sage-text)] border border-[var(--sage)]/30 text-sm font-semibold">
                <Moon className="w-4 h-4" strokeWidth={1.75} aria-hidden="true" />
                <span>Mirno spava · uživo</span>
              </span>
            )}
          </div>
        )}

        {/* Active feed strip in read-only family mode */}
        {accessMode === "family" && activeTimers.feed && (
          <div className="rounded-2xl bg-[var(--terracotta-soft)] border border-[var(--terracotta)]/30 p-4 flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              <span className="w-11 h-11 rounded-xl bg-[var(--terracotta)] text-[var(--on-terracotta)] inline-flex items-center justify-center shrink-0">
                <Milk className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
              </span>
              <div>
                <div className="text-sm font-semibold text-[var(--terracotta-text)]">
                  Podoj u toku ({SIDE_LABELS[activeTimers.feed.activeSide]} strana)
                </div>
                <div className="text-2xl font-bold text-[var(--text)] tabular-nums leading-tight">
                  {formatClockTimer(liveFeedTotalSec)}
                </div>
              </div>
            </div>
            <span className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-[var(--surface)] text-[var(--terracotta-text)] border border-[var(--terracotta)]/30 text-sm font-semibold">
              <span>Uživo u toku</span>
            </span>
          </div>
        )}
      </section>

      {/* TACTILE MICRO-CELEBRATION CARD (ROTATING 24 HEARTFELT SERBIAN MESSAGES) */}
      <AnimatePresence>
        {celebration && (
          <motion.section
            key={celebration.id}
            initial={{ opacity: 0, y: -6, scale: 0.98 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: -6 }}
            transition={{ duration: 0.24, ease: [0.22, 1, 0.36, 1] }}
            aria-live="polite"
            className="rounded-3xl bg-[var(--sage-soft)] border border-[var(--sage)]/35 p-4 sm:p-5 space-y-2 shadow-[var(--shadow-soft)]"
          >
            <div className="flex items-start justify-between gap-3">
              <div className="flex items-start gap-2.5">
                <Sparkles
                  className="w-5 h-5 text-[var(--sage)] shrink-0 mt-0.5"
                  strokeWidth={2}
                  aria-hidden="true"
                />
                <h2 className="text-base font-bold text-[var(--sage-text)] leading-snug">
                  {celebration.message.title}
                </h2>
              </div>
              <button
                type="button"
                onClick={onDismissCelebration}
                className="text-sm font-semibold text-[var(--sage-text)]/80 hover:text-[var(--sage-text)] cursor-pointer shrink-0"
              >
                Zatvori
              </button>
            </div>
            <p className="text-base leading-relaxed text-[var(--text)]">
              {celebration.message.body}
            </p>
            <p className="text-sm font-medium text-[var(--sage-text)]">
              {celebration.message.source}
            </p>
          </motion.section>
        )}
      </AnimatePresence>

      {/* 2. FOUR SCANNABLE REASSURANCE STATUS CARDS (16px BODY, 14px BADGES) */}
      <section
        aria-label="Pregled stanja bebe u poslednja 24 sata"
        className="grid grid-cols-1 sm:grid-cols-2 gap-3"
      >
        {/* San */}
        <article className="nursery-card p-5 flex flex-col gap-3">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-1.5 text-sm font-semibold text-[var(--text-muted)]">
                <Moon
                  className="w-4 h-4 text-[var(--slate)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>San · poslednja 24 sata</span>
              </div>
              <div className="mt-1.5 flex flex-wrap items-baseline gap-x-2 gap-y-0.5">
                <span className="text-2xl font-bold text-[var(--text)] tabular-nums">
                  {snapshot.sleep.totalMinutes24h > 0
                    ? formatHoursDecimalSr(snapshot.sleep.totalHours24h)
                    : "0 sati"}
                </span>
                <span className="text-sm text-[var(--text-muted)] tabular-nums">
                  cilj {snapshot.benchmarks.sleepTargetMinH}–
                  {snapshot.benchmarks.sleepTargetMaxH} sati
                </span>
              </div>
            </div>
            <SmallProgressRing
              ratio={snapshot.sleep.progressRatio}
              colorVar={sleepStyle.ringColor}
            />
          </div>
          <div className="space-y-2">
            <div
              className={`inline-block text-sm font-semibold px-3 py-1 rounded-full ${sleepStyle.badgeBg}`}
            >
              {snapshot.sleep.statusTitle}
            </div>
            <p className="text-base leading-relaxed text-[var(--text-muted)]">
              {snapshot.sleep.reassuranceText}
            </p>
          </div>
        </article>

        {/* Prozor budnosti */}
        <article className="nursery-card p-5 flex flex-col gap-3">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-1.5 text-sm font-semibold text-[var(--text-muted)]">
                <Timer
                  className="w-4 h-4 text-[var(--sage)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>
                  {snapshot.wakeWindow.isSleeping
                    ? "Trenutno spavanje"
                    : "Prozor budnosti"}
                </span>
              </div>
              <div className="mt-1.5 flex flex-wrap items-baseline gap-x-2 gap-y-0.5">
                <span className="text-2xl font-bold text-[var(--text)] tabular-nums">
                  {snapshot.wakeWindow.isSleeping
                    ? formatClockTimer(sleepElapsedSec)
                    : snapshot.wakeWindow.minutesElapsed !== null
                    ? formatDurationCompactSr(
                        snapshot.wakeWindow.minutesElapsed
                      )
                    : "—"}
                </span>
                {!snapshot.wakeWindow.isSleeping && (
                  <span className="text-sm text-[var(--text-muted)] tabular-nums">
                    idealno {snapshot.benchmarks.wakeSweetMin}–
                    {snapshot.benchmarks.wakeSweetMax} min
                  </span>
                )}
              </div>
            </div>
            <SmallProgressRing
              ratio={snapshot.wakeWindow.progressRatio}
              colorVar={wakeStyle.ringColor}
            />
          </div>
          <div className="space-y-2">
            <div
              className={`inline-block text-sm font-semibold px-3 py-1 rounded-full ${wakeStyle.badgeBg}`}
            >
              {snapshot.wakeWindow.stateLabel}
            </div>
            <p className="text-base leading-relaxed text-[var(--text-muted)]">
              {snapshot.wakeWindow.reassuranceText}
            </p>
          </div>
        </article>

        {/* Ishrana */}
        <article className="nursery-card p-5 flex flex-col gap-3">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-1.5 text-sm font-semibold text-[var(--text-muted)]">
                <Milk
                  className="w-4 h-4 text-[var(--terracotta)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Ishrana · poslednja 24 sata</span>
              </div>
              <div className="mt-1.5 flex flex-wrap items-baseline gap-x-2 gap-y-0.5">
                <span className="text-2xl font-bold text-[var(--text)] tabular-nums">
                  {formatSrPlural(
                    snapshot.feeding.count24h,
                    profile.feedingMode === "breastfeeding" ? "podoj" : "obrok",
                    profile.feedingMode === "breastfeeding"
                      ? "podoja"
                      : "obroka",
                    profile.feedingMode === "breastfeeding"
                      ? "podoja"
                      : "obroka"
                  )}
                </span>
                {snapshot.feeding.totalVolumeMl24h > 0 && (
                  <span className="text-sm font-semibold text-[var(--terracotta-text)] tabular-nums">
                    {formatVolumeSr(
                      snapshot.feeding.totalVolumeMl24h,
                      profile.volumeUnit
                    )}
                  </span>
                )}
              </div>
            </div>
            <SmallProgressRing
              ratio={snapshot.feeding.progressRatio}
              colorVar={feedStyle.ringColor}
            />
          </div>
          <div className="space-y-2">
            <div className="flex flex-wrap items-center gap-1.5">
              <span
                className={`inline-block text-sm font-semibold px-3 py-1 rounded-full ${feedStyle.badgeBg}`}
              >
                {snapshot.feeding.statusTitle}
              </span>
              {snapshot.feeding.nextSuggestedSide &&
                profile.feedingMode !== "formula" && (
                  <span className="inline-block text-sm font-semibold px-3 py-1 rounded-full bg-[var(--terracotta-soft)] text-[var(--terracotta-text)]">
                    Sledeća: {SIDE_LABELS[snapshot.feeding.nextSuggestedSide]}
                  </span>
                )}
            </div>
            <p className="text-base leading-relaxed text-[var(--text-muted)]">
              {snapshot.feeding.reassuranceText}
            </p>
          </div>
        </article>

        {/* Pelene i hidratacija */}
        <article className="nursery-card p-5 flex flex-col gap-3">
          <div className="flex items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-1.5 text-sm font-semibold text-[var(--text-muted)]">
                <Droplets
                  className="w-4 h-4 text-[var(--sage)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Pelene i hidratacija</span>
              </div>
              <div className="mt-1.5 flex flex-wrap items-baseline gap-x-2 gap-y-0.5">
                <span className="text-2xl font-bold text-[var(--text)] tabular-nums">
                  {formatSrPlural(
                    snapshot.diapers.wetCount24h,
                    "mokra",
                    "mokre",
                    "mokrih"
                  )}
                </span>
                <span className="text-base font-semibold text-[var(--text-muted)] tabular-nums">
                  ·{" "}
                  {formatSrPlural(
                    snapshot.diapers.dirtyCount24h,
                    "ukakana",
                    "ukakane",
                    "ukakanih"
                  )}
                </span>
              </div>
            </div>
            <SmallProgressRing
              ratio={snapshot.diapers.progressRatio}
              colorVar={diaperStyle.ringColor}
            />
          </div>
          <div className="space-y-2">
            <div
              className={`inline-block text-sm font-semibold px-3 py-1 rounded-full ${diaperStyle.badgeBg}`}
            >
              {snapshot.diapers.statusTitle}
            </div>
            <p className="text-base leading-relaxed text-[var(--text-muted)]">
              {snapshot.diapers.reassuranceText}
            </p>
          </div>
        </article>
      </section>

      {/* 3. ONE-TAP LIVE TIMERS & SLEEPY-THUMB QUICK-LOG DOCK (PARENT MODE ONLY) */}
      {accessMode === "parent" && (
        <section aria-label="Brzo beleženje jednom rukom" className="space-y-3.5">
        {/* A. SPAVANJE */}
        <div className="nursery-card p-5">
          <div className="flex items-center justify-between gap-2 mb-3.5">
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
              <Moon
                className="w-5 h-5 text-[var(--slate)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Spavanje</span>
            </h2>
            {activeTimers.sleep && (
              <span className="text-sm font-bold text-[var(--sage-text)] bg-[var(--sage-soft)] px-3 py-1 rounded-full tabular-nums">
                {formatClockTimer(sleepElapsedSec)}
              </span>
            )}
          </div>

          {!activeTimers.sleep ? (
            <div className="space-y-3">
              <button
                type="button"
                onClick={() => onStartSleep(nowMs, ["crib"])}
                className="w-full min-h-14 px-5 py-3.5 rounded-2xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] font-semibold text-base transition-colors cursor-pointer flex items-center justify-center gap-2.5 shadow-sm"
              >
                <Moon
                  className="w-5 h-5"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Započni spavanje (sada)</span>
              </button>

              <div className="space-y-2">
                <span className="block text-sm font-medium text-[var(--text-muted)]">
                  Zaspao je malo ranije?
                </span>
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                  <button
                    type="button"
                    onClick={() =>
                      onStartSleep(nowMs - 10 * 60 * 1000, ["crib"])
                    }
                    className="min-h-12 px-3 py-2 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer"
                  >
                    Pre 10 min
                  </button>
                  <button
                    type="button"
                    onClick={() =>
                      onStartSleep(nowMs - 20 * 60 * 1000, ["crib"])
                    }
                    className="min-h-12 px-3 py-2 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer"
                  >
                    Pre 20 min
                  </button>
                  <button
                    type="button"
                    onClick={() =>
                      onStartSleep(nowMs - 30 * 60 * 1000, ["crib"])
                    }
                    className="min-h-12 px-3 py-2 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer"
                  >
                    Pre 30 min
                  </button>
                  <button
                    type="button"
                    onClick={openPastSleepModal}
                    className="min-h-12 px-3 py-2 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer inline-flex items-center justify-center gap-1.5"
                  >
                    <Plus className="w-4 h-4" strokeWidth={2} aria-hidden="true" />
                    <span>Prošla dremka</span>
                  </button>
                </div>
              </div>
            </div>
          ) : (
            <div className="space-y-3.5">
              <button
                type="button"
                onClick={onStopSleep}
                className="w-full min-h-14 px-5 py-3.5 rounded-2xl bg-[var(--terracotta)] hover:bg-[var(--terracotta-strong)] text-[var(--on-terracotta)] font-semibold text-base transition-colors cursor-pointer flex items-center justify-center gap-2.5 shadow-sm"
              >
                <Sun className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
                <span>Probudio se · Sačuvaj san</span>
              </button>

              <div>
                <span className="block text-sm font-medium text-[var(--text-muted)] mb-2">
                  Gde spava (opciono):
                </span>
                <div className="flex flex-wrap gap-2">
                  {(
                    ["crib", "contact", "stroller", "active_twitchy"] as SleepTag[]
                  ).map((tag) => {
                    const selected = activeTimers.sleep?.tags.includes(tag);
                    return (
                      <button
                        key={tag}
                        type="button"
                        onClick={() => onToggleActiveSleepTag(tag)}
                        aria-pressed={Boolean(selected)}
                        className={`min-h-11 px-3.5 py-2 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                          selected
                            ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/45"
                            : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                        }`}
                      >
                        {SLEEP_TAG_SHORT_LABELS[tag]}
                      </button>
                    );
                  })}
                </div>
              </div>
            </div>
          )}
        </div>

        {/* B. HRANJENJE */}
        <div className="nursery-card p-5">
          <div className="flex flex-wrap items-center justify-between gap-2 mb-3.5">
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
              <Milk
                className="w-5 h-5 text-[var(--terracotta)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Hranjenje</span>
            </h2>
            <div
              role="tablist"
              aria-label="Tip hranjenja"
              className="inline-flex p-1 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)]"
            >
              <button
                type="button"
                role="tab"
                aria-selected={feedSubMode === "breast"}
                onClick={() => setFeedSubModeOverride("breast")}
                className={`min-h-10 px-3.5 rounded-lg text-sm font-semibold transition-colors cursor-pointer ${
                  feedSubMode === "breast"
                    ? "bg-[var(--surface)] text-[var(--text)] shadow-sm"
                    : "text-[var(--text-muted)]"
                }`}
              >
                Dojenje
              </button>
              <button
                type="button"
                role="tab"
                aria-selected={feedSubMode === "bottle"}
                onClick={() => setFeedSubModeOverride("bottle")}
                className={`min-h-10 px-3.5 rounded-lg text-sm font-semibold transition-colors cursor-pointer ${
                  feedSubMode === "bottle"
                    ? "bg-[var(--surface)] text-[var(--text)] shadow-sm"
                    : "text-[var(--text-muted)]"
                }`}
              >
                Flašica
              </button>
            </div>
          </div>

          {feedSubMode === "breast" ? (
            <div className="space-y-3.5">
              {/* PROMINENT 3 AM LAST-SIDE -> NEXT-SIDE REMINDER BANNER */}
              {snapshot.feeding.lastBreastSide &&
                snapshot.feeding.nextSuggestedSide &&
                !activeTimers.feed && (
                  <div className="rounded-2xl bg-[var(--terracotta-soft)] border border-[var(--terracotta)]/30 p-3.5 text-sm leading-relaxed text-[var(--terracotta-text)]">
                    <span className="font-semibold">
                      Poslednji podoj:{" "}
                      {SIDE_LABELS[snapshot.feeding.lastBreastSide]} strana
                    </span>
                    {snapshot.feeding.lastFeedAt
                      ? ` (${formatRelativeAgoSr(snapshot.feeding.lastFeedAt, nowMs)})`
                      : ""}
                    <span className="mx-1.5">→</span>
                    <strong className="font-bold">
                      Sledeća preporučena:{" "}
                      {SIDE_LABELS[snapshot.feeding.nextSuggestedSide]}
                    </strong>
                  </div>
                )}

              {/* Quick start time adjustment when starting breastfeeding */}
              {!activeTimers.feed && (
                <div className="flex flex-wrap items-center gap-1.5">
                  {[
                    { offset: 0, label: "Sada" },
                    { offset: 10, label: "Pre 10 min" },
                    { offset: 20, label: "Pre 20 min" },
                    { offset: 30, label: "Pre 30 min" },
                  ].map((t) => {
                    const active = breastOffsetMin === t.offset;
                    return (
                      <button
                        key={t.label}
                        type="button"
                        onClick={() => setBreastOffsetMin(t.offset)}
                        aria-pressed={active}
                        className={`min-h-10 px-3 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                          active
                            ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/40"
                            : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                        }`}
                      >
                        {t.label}
                      </button>
                    );
                  })}
                </div>
              )}

              <div className="grid grid-cols-2 gap-2.5">
                {(["left", "right"] as BreastSide[]).map((side) => {
                  const isRunningThis =
                    activeTimers.feed?.activeSide === side &&
                    !activeTimers.feed.isPaused;
                  const isSelectedThis = activeTimers.feed?.activeSide === side;
                  const sec = side === "left" ? liveLeftSec : liveRightSec;
                  const suggested =
                    !activeTimers.feed &&
                    snapshot.feeding.nextSuggestedSide === side;

                  return (
                    <button
                      key={side}
                      type="button"
                      onClick={() => {
                        onStartOrSwitchBreastFeed(side, breastOffsetMin);
                        setBreastOffsetMin(0);
                      }}
                      className={`min-h-16 px-4 py-3.5 rounded-2xl border font-semibold transition-all cursor-pointer flex flex-col items-center justify-center gap-1 ${
                        isRunningThis
                          ? "bg-[var(--terracotta)] text-[var(--on-terracotta)] border-[var(--terracotta)] shadow-sm"
                          : isSelectedThis
                          ? "bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] border-[var(--terracotta)]/45"
                          : suggested
                          ? "bg-[var(--terracotta-soft)]/75 text-[var(--text)] border-[var(--terracotta)]/40 hover:bg-[var(--terracotta-soft)]"
                          : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)] hover:border-[var(--border-strong)]"
                      }`}
                    >
                      <span className="text-base">
                        {SIDE_LABELS[side]} strana
                      </span>
                      <span
                        className={`text-sm tabular-nums ${
                          isRunningThis
                            ? "text-[var(--on-terracotta)]/90"
                            : "text-[var(--text-muted)]"
                        }`}
                      >
                        {activeTimers.feed
                          ? formatClockTimer(sec)
                          : suggested
                          ? "Preporučena sledeća"
                          : "Dodirni za početak"}
                      </span>
                    </button>
                  );
                })}
              </div>

              {activeTimers.feed ? (
                <div className="flex flex-wrap items-center gap-2 pt-1">
                  <button
                    type="button"
                    onClick={onTogglePauseBreastFeed}
                    className="flex-1 min-h-12 px-4 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-sm font-semibold text-[var(--text)] inline-flex items-center justify-center gap-2 cursor-pointer"
                  >
                    {activeTimers.feed.isPaused ? (
                      <>
                        <Play
                          className="w-4 h-4"
                          strokeWidth={1.75}
                          aria-hidden="true"
                        />
                        <span>Nastavi</span>
                      </>
                    ) : (
                      <>
                        <Pause
                          className="w-4 h-4"
                          strokeWidth={1.75}
                          aria-hidden="true"
                        />
                        <span>Pauziraj</span>
                      </>
                    )}
                  </button>
                  <button
                    type="button"
                    onClick={onFinishBreastFeed}
                    className="flex-[1.5] min-h-12 px-4 rounded-2xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-sm font-semibold inline-flex items-center justify-center gap-2 cursor-pointer"
                  >
                    <Square
                      className="w-3.5 h-3.5 fill-current"
                      aria-hidden="true"
                    />
                    <span>Sačuvaj ({formatClockTimer(liveFeedTotalSec)})</span>
                  </button>
                  <button
                    type="button"
                    onClick={onCancelBreastFeed}
                    className="min-h-12 px-3.5 rounded-2xl text-sm font-semibold text-[var(--text-muted)] hover:text-[var(--text)] cursor-pointer"
                  >
                    Otkaži
                  </button>
                </div>
              ) : (
                <button
                  type="button"
                  onClick={openManualFeedModal}
                  className="w-full min-h-12 px-4 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-sm font-semibold text-[var(--text)] hover:border-[var(--border-strong)] transition-colors cursor-pointer inline-flex items-center justify-center gap-2"
                >
                  <Clock
                    className="w-4 h-4 text-[var(--text-muted)]"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Unesi prošli podoj ručno</span>
                </button>
              )}
            </div>
          ) : (
            <div className="space-y-4">
              <div className="grid grid-cols-2 gap-2">
                {(
                  [
                    { id: "breast_milk", label: "Izdojeno mleko" },
                    { id: "formula", label: "Adaptirana formula" },
                  ] as const
                ).map((opt) => {
                  const active = bottleContent === opt.id;
                  return (
                    <button
                      key={opt.id}
                      type="button"
                      onClick={() => setBottleContent(opt.id)}
                      aria-pressed={active}
                      className={`min-h-12 px-3 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                        active
                          ? "bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] border-[var(--terracotta)]/45"
                          : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                      }`}
                    >
                      {opt.label}
                    </button>
                  );
                })}
              </div>

              <div>
                <div className="flex items-center justify-between mb-2">
                  <label
                    htmlFor="bottle-range"
                    className="text-sm font-semibold text-[var(--text-muted)]"
                  >
                    Količina mleka
                  </label>
                  <span className="text-xl font-bold text-[var(--text)] tabular-nums">
                    {formatVolumeSr(bottleMl, profile.volumeUnit)}
                  </span>
                </div>

                <div className="grid grid-cols-3 sm:grid-cols-6 gap-2 mb-3">
                  {bottlePresetsMl.map((p) => {
                    const active = Math.abs(bottleMl - p.ml) <= 5;
                    return (
                      <button
                        key={p.label}
                        type="button"
                        onClick={() => setBottleMl(p.ml)}
                        className={`min-h-11 rounded-xl text-sm font-semibold border transition-colors cursor-pointer tabular-nums ${
                          active
                            ? "bg-[var(--terracotta)] text-[var(--on-terracotta)] border-[var(--terracotta)]"
                            : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)]"
                        }`}
                      >
                        {profile.volumeUnit === "oz"
                          ? `${mlToOz(p.ml).toFixed(0)} oz`
                          : `${p.ml} ml`}
                      </button>
                    );
                  })}
                </div>

                <input
                  id="bottle-range"
                  type="range"
                  min={20}
                  max={210}
                  step={5}
                  value={bottleMl}
                  onChange={(e) => setBottleMl(Number(e.target.value))}
                  className="w-full h-9 cursor-pointer accent-[var(--terracotta)]"
                />
              </div>

              <div className="space-y-2">
                <span className="block text-sm font-medium text-[var(--text-muted)]">
                  Kada je jeo?
                </span>
                <div className="flex flex-wrap gap-1.5">
                  {TIME_OFFSET_CHIPS.map((t) => {
                    const active = bottleOffsetMin === t.offset;
                    return (
                      <button
                        key={t.label}
                        type="button"
                        onClick={() => {
                          setBottleOffsetMin(t.offset);
                          if (t.offset === -1 && !customBottleTime) {
                            setCustomBottleTime(
                              toDatetimeLocalValue(nowMs - 45 * 60 * 1000)
                            );
                          }
                        }}
                        className={`min-h-10 px-3 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                          active
                            ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/40"
                            : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                        }`}
                      >
                        {t.label}
                      </button>
                    );
                  })}
                </div>

                {bottleOffsetMin === -1 && (
                  <input
                    type="datetime-local"
                    aria-label="Vreme obroka flašicom"
                    value={customBottleTime}
                    onChange={(e) => setCustomBottleTime(e.target.value)}
                    className="w-full min-h-12 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
                  />
                )}
              </div>

              <button
                type="button"
                onClick={handleSaveBottle}
                className="w-full min-h-14 px-5 py-3.5 rounded-2xl bg-[var(--terracotta)] hover:bg-[var(--terracotta-strong)] text-[var(--on-terracotta)] font-semibold text-base transition-colors cursor-pointer flex items-center justify-center gap-2 shadow-sm"
              >
                <Milk
                  className="w-5 h-5"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>
                  Sačuvaj flašicu ({formatVolumeSr(bottleMl, profile.volumeUnit)})
                </span>
              </button>
            </div>
          )}
        </div>

        {/* C. PELENE I DNEVNA NEGA */}
        <div className="nursery-card p-5 space-y-4">
          <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
            <Droplets
              className="w-5 h-5 text-[var(--sage)]"
              strokeWidth={1.75}
              aria-hidden="true"
            />
            <span>Pelene i dnevna nega</span>
          </h2>

          {/* Quick time selector for diapers */}
          <div className="space-y-2">
            <div className="flex flex-wrap gap-1.5">
              {TIME_OFFSET_CHIPS.map((t) => {
                const active = diaperOffsetMin === t.offset;
                return (
                  <button
                    key={t.label}
                    type="button"
                    onClick={() => {
                      setDiaperOffsetMin(t.offset);
                      if (t.offset === -1 && !customDiaperTime) {
                        setCustomDiaperTime(
                          toDatetimeLocalValue(nowMs - 20 * 60 * 1000)
                        );
                      }
                    }}
                    className={`min-h-10 px-3 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                      active
                        ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/40"
                        : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                    }`}
                  >
                    {t.label}
                  </button>
                );
              })}
            </div>
            {diaperOffsetMin === -1 && (
              <input
                type="datetime-local"
                aria-label="Vreme promene pelene"
                value={customDiaperTime}
                onChange={(e) => setCustomDiaperTime(e.target.value)}
                className="w-full min-h-12 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            )}
          </div>

          <div className="grid grid-cols-3 gap-2.5">
            {(
              [
                { type: "wet", label: "Mokra" },
                { type: "dirty", label: "Ukakana" },
                { type: "both", label: "Obe" },
              ] as const
            ).map((btn) => (
              <button
                key={btn.type}
                type="button"
                onClick={() => handleQuickDiaper(btn.type)}
                className="min-h-16 px-2.5 py-3 rounded-2xl bg-[var(--surface-subtle)] hover:bg-[var(--sage-soft)] border border-[var(--border)] hover:border-[var(--sage)]/40 text-[var(--text)] font-semibold text-base transition-colors cursor-pointer flex flex-col items-center justify-center gap-1"
              >
                <Droplets
                  className={`w-5 h-5 ${
                    btn.type === "dirty"
                      ? "text-[var(--terracotta)]"
                      : "text-[var(--sage)]"
                  }`}
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>{btn.label}</span>
              </button>
            ))}
          </div>

          {/* Optional stool color reassurance selector */}
          {recentStoolDiaper && (
            <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-3">
              <div className="flex items-center justify-between gap-2">
                <span className="text-sm font-semibold text-[var(--text)]">
                  Boja i izgled stolice (opciono za tvoj mir):
                </span>
                <button
                  type="button"
                  onClick={() => setRecentStoolDiaper(null)}
                  className="text-sm font-semibold text-[var(--text-muted)] hover:text-[var(--text)] cursor-pointer shrink-0"
                >
                  Zatvori
                </button>
              </div>
              <div className="flex flex-wrap gap-2">
                {(Object.keys(STOOL_NOTE_INFO) as StoolNote[]).map((key) => {
                  const selected = recentStoolDiaper.stoolNote === key;
                  return (
                    <button
                      key={key}
                      type="button"
                      onClick={() => handleAttachStoolNote(key)}
                      className={`min-h-10 px-3.5 py-1.5 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                        selected
                          ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)]"
                          : "bg-[var(--surface)] text-[var(--text)] border-[var(--border)]"
                      }`}
                    >
                      {STOOL_NOTE_INFO[key].label}
                    </button>
                  );
                })}
              </div>
              {recentStoolDiaper.stoolNote && (
                <p className="text-sm text-[var(--sage-text)] font-medium flex items-start gap-2 leading-relaxed">
                  <CheckCircle2
                    className="w-4.5 h-4.5 shrink-0 mt-0.5"
                    strokeWidth={2}
                    aria-hidden="true"
                  />
                  <span>
                    {STOOL_NOTE_INFO[recentStoolDiaper.stoolNote].reassurance}
                  </span>
                </p>
              )}
            </div>
          )}

          {/* Daily care pill: Vreme na stomaku (Vitamin D je objedinjen u odeljku Nega i terapija) */}
          <div className="pt-1">
            <button
              type="button"
              onClick={handleAddTummyTime}
              className="w-full min-h-14 px-4 py-3 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] transition-colors cursor-pointer flex items-center justify-between gap-2 text-left"
            >
              <span className="flex items-center gap-2 text-base font-semibold text-[var(--text)]">
                <Sparkles
                  className="w-4.5 h-4.5 text-[var(--terracotta)] shrink-0"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Vreme na stomaku</span>
              </span>
              <span className="text-sm font-semibold px-3 py-1 rounded-full bg-[var(--surface)] text-[var(--text-muted)] tabular-nums shrink-0">
                {snapshot.careToday.tummyTimeCount > 0
                  ? `${snapshot.careToday.tummyTimeMinutes} min · +3`
                  : "+3 min"}
              </span>
            </button>
          </div>
        </div>

        {/* D. OPCIONA NEGA I TERAPIJA (PRIVATNO, SAMO ZA RODITELJE) */}
        <CareTherapySection
          careTherapy={careTherapy}
          nowMs={nowMs}
          onSaveItem={onSaveCareItem}
          onTogglePin={onToggleCareItemPin}
          onSetArchived={onSetCareItemArchived}
          onRecordEntry={onRecordCareEntry}
          onUpdateEntry={onUpdateCareEntry}
          onDeleteEntryWithUndo={onDeleteCareEntryWithUndo}
          onUpdateLocalCaregiverName={onUpdateLocalCaregiverName}
        />
      </section>
      )}

      {/* 4. CONTEXTUAL "ŠTA NJEGOV MOZAK RADI UPRAVO SADA" */}
      <section className="nursery-card p-5 space-y-3.5">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2.5 min-w-0">
            <span className="w-10 h-10 rounded-xl bg-[var(--sage-soft)] text-[var(--sage)] inline-flex items-center justify-center shrink-0">
              <Brain className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
            </span>
            <h2 className="font-editorial text-lg sm:text-xl font-semibold text-[var(--text)] leading-snug">
              Šta njegov mozak radi upravo sada
            </h2>
          </div>
          <button
            type="button"
            onClick={() => setInsightIdx((i) => i + 1)}
            aria-label="Prikaži sledeću naučnu činjenicu"
            className="inline-flex items-center gap-1.5 px-3.5 h-11 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-sm font-semibold text-[var(--text)] hover:border-[var(--border-strong)] transition-colors shrink-0 cursor-pointer"
          >
            <RefreshCw
              className="w-4 h-4"
              strokeWidth={1.75}
              aria-hidden="true"
            />
            <span>Sledeća</span>
          </button>
        </div>

        <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-2.5">
          <span className="inline-block text-sm font-semibold px-3 py-0.5 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)]">
            {currentInsight.contextBadge}
          </span>
          <h3 className="font-semibold text-base text-[var(--text)] leading-snug">
            {currentInsight.title}
          </h3>
          <p className="text-base leading-relaxed text-[var(--text-muted)]">
            {currentInsight.body}
          </p>
          <div className="pt-1 flex flex-wrap items-center justify-between gap-2 text-sm">
            <span className="text-[var(--text-muted)] font-medium">
              {currentInsight.researcher} · {currentInsight.institution}
            </span>
            <button
              type="button"
              onClick={() => onOpenScienceCard(currentInsight.scienceCardId)}
              className="font-semibold text-[var(--sage)] hover:underline cursor-pointer"
            >
              Pročitaj više u odeljku Nauka
            </button>
          </div>
        </div>
      </section>

      {/* 5. DNEVNA RAZGLEDNICA PONOSA (VIBER / WHATSAPP / SMS) */}
      <section className="nursery-card p-5 space-y-4">
        <div className="flex items-start justify-between gap-2">
          <div>
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
              <Heart
                className="w-5 h-5 text-[var(--terracotta)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Dnevna razglednica ponosa</span>
            </h2>
            <p className="text-sm text-[var(--text-muted)] mt-1">
              Spremna poruka za tatu, baku, deku ili brata na jedan dodir.
            </p>
          </div>
        </div>

        {/* Postcard Preview */}
        <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-3">
          <div className="flex flex-wrap items-center gap-2 text-sm font-semibold">
            <span className="px-3 py-1 rounded-full bg-[var(--surface)] border border-[var(--border)] text-[var(--text)]">
              {babyName} · {ageText}
            </span>
            <span className="px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)] tabular-nums">
              {formatDurationCompactSr(snapshot.sleep.totalMinutes24h)} sna
            </span>
            <span className="px-3 py-1 rounded-full bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] tabular-nums">
              {formatSrPlural(
                snapshot.feeding.count24h,
                profile.feedingMode === "breastfeeding" ? "podoj" : "obrok",
                profile.feedingMode === "breastfeeding" ? "podoja" : "obroka",
                profile.feedingMode === "breastfeeding" ? "podoja" : "obroka"
              )}
            </span>
            <span className="px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)] tabular-nums">
              {formatSrPlural(
                snapshot.diapers.wetCount24h,
                "mokra pelena",
                "mokre pelene",
                "mokrih pelena"
              )}
            </span>
          </div>
          <p className="text-base leading-relaxed text-[var(--text)]">
            „{postcardText}”
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
          <button
            type="button"
            onClick={handleSharePostcard}
            className="min-h-14 px-4 py-3 rounded-2xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-base font-semibold transition-colors cursor-pointer inline-flex items-center justify-center gap-2 shadow-sm"
          >
            <Share2 className="w-4.5 h-4.5" strokeWidth={1.75} aria-hidden="true" />
            <span>Pošalji porodici</span>
          </button>
          <button
            type="button"
            onClick={handleCopyPostcard}
            className="min-h-14 px-4 py-3 rounded-2xl bg-[var(--surface-subtle)] hover:bg-[var(--sage-soft)] border border-[var(--border)] text-base font-semibold text-[var(--text)] transition-colors cursor-pointer inline-flex items-center justify-center gap-2"
          >
            <Copy className="w-4.5 h-4.5 text-[var(--sage)]" strokeWidth={1.75} aria-hidden="true" />
            <span>Kopiraj poruku</span>
          </button>
        </div>

        <div className="pt-3 border-t border-[var(--border)] space-y-3">
          <div className="flex items-center gap-2 text-sm font-medium text-[var(--text-muted)]">
            {isOfflineOrPending ? (
              <CloudOff
                className="w-4 h-4 text-[var(--terracotta)] shrink-0"
                strokeWidth={1.75}
                aria-hidden="true"
              />
            ) : (
              <Cloud
                className="w-4 h-4 text-[var(--sage)] shrink-0"
                strokeWidth={1.75}
                aria-hidden="true"
              />
            )}
            <span>{syncStatusLabel}</span>
          </div>

          <button
            type="button"
            onClick={onShareFamilyLink}
            className="w-full min-h-14 px-4 py-3 rounded-2xl bg-[var(--sage-soft)] hover:bg-[var(--sage-soft)]/80 border border-[var(--sage)]/35 text-base font-semibold text-[var(--sage-text)] transition-colors cursor-pointer inline-flex items-center justify-center gap-2"
          >
            <Link2 className="w-4.5 h-4.5 shrink-0" strokeWidth={1.75} aria-hidden="true" />
            <span>Podeli link za porodicu (uživo pregled)</span>
          </button>
        </div>
      </section>

      {/* DIALOG: UNESI PROŠLU DREMKU */}
      <NurseryDialog
        open={pastSleepOpen}
        onClose={() => setPastSleepOpen(false)}
        title="Unesi prošlu dremku ili spavanje"
      >
        <form onSubmit={handleSavePastSleep} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <div>
              <label
                htmlFor="past-sleep-start"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Zaspao je u
              </label>
              <input
                id="past-sleep-start"
                type="datetime-local"
                required
                value={pastSleepStart}
                onChange={(e) => setPastSleepStart(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            </div>
            <div>
              <label
                htmlFor="past-sleep-end"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Probudio se u
              </label>
              <input
                id="past-sleep-end"
                type="datetime-local"
                required
                value={pastSleepEnd}
                onChange={(e) => setPastSleepEnd(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            </div>
          </div>

          <div>
            <span className="block text-sm font-semibold text-[var(--text-muted)] mb-2">
              Gde je spavao (opciono)
            </span>
            <div className="flex flex-wrap gap-2">
              {(
                ["crib", "contact", "stroller", "active_twitchy"] as SleepTag[]
              ).map((tag) => {
                const selected = pastSleepTags.includes(tag);
                return (
                  <button
                    key={tag}
                    type="button"
                    onClick={() =>
                      setPastSleepTags((prev) =>
                        prev.includes(tag)
                          ? prev.filter((t) => t !== tag)
                          : [...prev, tag]
                      )
                    }
                    className={`min-h-11 px-3.5 rounded-xl text-sm font-semibold border cursor-pointer ${
                      selected
                        ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/45"
                        : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                    }`}
                  >
                    {SLEEP_TAG_SHORT_LABELS[tag]}
                  </button>
                );
              })}
            </div>
          </div>

          <div>
            <label
              htmlFor="past-sleep-note"
              className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
            >
              Kratka beleška (opciono)
            </label>
            <input
              id="past-sleep-note"
              type="text"
              value={pastSleepNote}
              onChange={(e) => setPastSleepNote(e.target.value)}
              placeholder="npr. Mirno je zaspao posle hranjenja"
              className="w-full min-h-12 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)]"
            />
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <button
              type="button"
              onClick={() => setPastSleepOpen(false)}
              className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
            >
              Otkaži
            </button>
            <button
              type="submit"
              className="min-h-12 px-5 rounded-xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
            >
              Sačuvaj spavanje
            </button>
          </div>
        </form>
      </NurseryDialog>

      {/* DIALOG: RUČNI UNOS PODOJA */}
      <NurseryDialog
        open={manualFeedOpen}
        onClose={() => setManualFeedOpen(false)}
        title="Ručni unos podoja"
      >
        <form onSubmit={handleSaveManualBreastFeed} className="space-y-4">
          <div>
            <label
              htmlFor="manual-feed-start"
              className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
            >
              Početak podoja
            </label>
            <input
              id="manual-feed-start"
              type="datetime-local"
              required
              value={manualFeedStart}
              onChange={(e) => setManualFeedStart(e.target.value)}
              className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label
                htmlFor="manual-left-min"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Leva strana (min)
              </label>
              <input
                id="manual-left-min"
                type="number"
                min={0}
                max={90}
                value={manualLeftMin}
                onChange={(e) => setManualLeftMin(Number(e.target.value))}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            </div>
            <div>
              <label
                htmlFor="manual-right-min"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Desna strana (min)
              </label>
              <input
                id="manual-right-min"
                type="number"
                min={0}
                max={90}
                value={manualRightMin}
                onChange={(e) => setManualRightMin(Number(e.target.value))}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            </div>
          </div>

          <div>
            <span className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5">
              Završeno na strani
            </span>
            <div className="grid grid-cols-2 gap-2">
              {(["left", "right"] as BreastSide[]).map((side) => (
                <button
                  key={side}
                  type="button"
                  onClick={() => setManualLastSide(side)}
                  className={`min-h-12 rounded-xl text-base font-semibold border cursor-pointer ${
                    manualLastSide === side
                      ? "bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] border-[var(--terracotta)]/45"
                      : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                  }`}
                >
                  {SIDE_LABELS[side]}
                </button>
              ))}
            </div>
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <button
              type="button"
              onClick={() => setManualFeedOpen(false)}
              className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
            >
              Otkaži
            </button>
            <button
              type="submit"
              className="min-h-12 px-5 rounded-xl bg-[var(--terracotta)] hover:bg-[var(--terracotta-strong)] text-[var(--on-terracotta)] text-sm font-semibold cursor-pointer"
            >
              Sačuvaj podoj
            </button>
          </div>
        </form>
      </NurseryDialog>
    </div>
  );
}
