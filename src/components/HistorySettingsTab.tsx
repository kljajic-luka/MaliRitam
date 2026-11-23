"use client";

import React, { useMemo, useRef, useState } from "react";
import {
  Baby,
  CheckCircle2,
  Cloud,
  CloudOff,
  Database,
  Download,
  Droplets,
  Eye,
  HeartPulse,
  History,
  KeyRound,
  Link2,
  Lock,
  Milk,
  Moon,
  Pencil,
  RotateCcw,
  Settings,
  Shield,
  Smartphone,
  Sparkles,
  Sun,
  Trash2,
  Upload,
} from "lucide-react";
import {
  AccessMode,
  BabyProfile,
  BottleContent,
  BreastSide,
  CareEntry,
  CareTherapyState,
  CloudSyncStatus,
  DiaperLog,
  DiaperType,
  FeedLog,
  FeedingMode,
  SleepLog,
  SleepTag,
  StoolNote,
  ThemePreference,
  TrackerLog,
  VolumeUnit,
  getLogTimestamp,
} from "@/types/baby";
import {
  CARE_ACTION_LABELS,
  CARE_CATEGORY_LABELS,
  filterNonDuplicatedLegacyLogs,
  sanitizeLogsForFamilyView,
} from "@/lib/care-therapy";
import {
  DIAPER_LABELS,
  FEEDING_MODE_LABELS,
  SIDE_LABELS,
  SLEEP_TAG_SHORT_LABELS,
  STOOL_NOTE_INFO,
  formatBabyAgeSr,
  formatDayHeadingSr,
  formatDurationCompactSr,
  formatSrPlural,
  formatTime24,
  formatVolumeSr,
  fromDatetimeLocalValue,
  toDatetimeLocalValue,
  toLocalDateKey,
} from "@/lib/serbian";
import { NurseryDialog } from "@/components/NurseryDialog";

interface HistorySettingsTabProps {
  profile: BabyProfile;
  logs: TrackerLog[];
  careTherapy: CareTherapyState;
  nowMs: number;
  storageEngine: "indexeddb" | "localstorage";
  isStoragePersisted: boolean;
  accessMode: AccessMode;
  syncStatus: CloudSyncStatus;
  pendingCount: number;
  parentPin: string;
  onUpdateParentPin: (newPin: string) => void;
  onShareFamilyLink: () => void;
  onOpenUnlockParent: () => void;
  onSwitchAccessMode: (mode: AccessMode) => void;
  onUpdateProfile: (next: BabyProfile) => void;
  onUpdateLog: (log: TrackerLog) => void;
  onDeleteLog: (log: TrackerLog) => void;
  onUpdateCareEntry: (
    entryId: string,
    patch: { recordedAt: number; note?: string }
  ) => void;
  onDeleteCareEntry: (entry: CareEntry) => void;
  onExportJson: () => void;
  onImportJson: (raw: string) => void;
  onLoadSampleData: () => void;
  onResetFresh: () => void;
  onNotify: (message: string) => void;
}

type FilterKind =
  | "all"
  | "sleep"
  | "feed"
  | "diaper"
  | "care"
  | "care_therapy";

type TimelineRecord =
  | { recordType: "log"; timestamp: number; log: TrackerLog }
  | { recordType: "care_entry"; timestamp: number; entry: CareEntry };

export function HistorySettingsTab({
  profile,
  logs,
  careTherapy,
  nowMs,
  storageEngine,
  isStoragePersisted,
  accessMode,
  syncStatus,
  pendingCount,
  parentPin,
  onUpdateParentPin,
  onShareFamilyLink,
  onOpenUnlockParent,
  onSwitchAccessMode,
  onUpdateProfile,
  onUpdateLog,
  onDeleteLog,
  onUpdateCareEntry,
  onDeleteCareEntry,
  onExportJson,
  onImportJson,
  onLoadSampleData,
  onResetFresh,
  onNotify,
}: HistorySettingsTabProps) {
  const [section, setSection] = useState<"history" | "settings">("history");
  const [filter, setFilter] = useState<FilterKind>("all");
  const [editingLog, setEditingLog] = useState<TrackerLog | null>(null);
  const [editingCareEntry, setEditingCareEntry] = useState<CareEntry | null>(
    null
  );
  const [editCareEntryTime, setEditCareEntryTime] = useState("");
  const [editCareEntryNote, setEditCareEntryNote] = useState("");
  const [confirmResetOpen, setConfirmResetOpen] = useState(false);
  const [pinDraft, setPinDraft] = useState(parentPin);
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  const [editStart, setEditStart] = useState("");
  const [editEnd, setEditEnd] = useState("");
  const [editTags, setEditTags] = useState<SleepTag[]>([]);
  const [editNote, setEditNote] = useState("");
  const [editFeedType, setEditFeedType] = useState<"breast" | "bottle">(
    "breast"
  );
  const [editLeftMin, setEditLeftMin] = useState(0);
  const [editRightMin, setEditRightMin] = useState(0);
  const [editLastSide, setEditLastSide] = useState<BreastSide>("left");
  const [editBottleContent, setEditBottleContent] =
    useState<BottleContent>("formula");
  const [editVolumeMl, setEditVolumeMl] = useState(100);
  const [editDiaperType, setEditDiaperType] = useState<DiaperType>("wet");
  const [editStoolNote, setEditStoolNote] = useState<StoolNote | "">("");
  const [editTummyMin, setEditTummyMin] = useState(3);

  const openEditDialog = (log: TrackerLog) => {
    setEditingLog(log);
    setEditNote(log.note ?? "");
    if (log.kind === "sleep") {
      setEditStart(toDatetimeLocalValue(log.startTime));
      setEditEnd(toDatetimeLocalValue(log.endTime));
      setEditTags(log.tags);
    } else if (log.kind === "feed") {
      setEditStart(toDatetimeLocalValue(log.startTime));
      setEditEnd(toDatetimeLocalValue(log.endTime));
      setEditFeedType(log.feedType);
      setEditLeftMin(Math.round((log.leftDurationSec ?? 0) / 60));
      setEditRightMin(Math.round((log.rightDurationSec ?? 0) / 60));
      setEditLastSide(log.lastSide ?? "left");
      setEditBottleContent(log.bottleContent ?? "formula");
      setEditVolumeMl(log.volumeMl ?? 100);
    } else if (log.kind === "diaper") {
      setEditStart(toDatetimeLocalValue(log.time));
      setEditDiaperType(log.diaperType);
      setEditStoolNote(log.stoolNote ?? "");
    } else {
      setEditStart(toDatetimeLocalValue(log.time));
      setEditTummyMin(log.durationMin ?? 3);
    }
  };

  const handleSaveEdit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingLog) return;

    if (editingLog.kind === "sleep") {
      const s = fromDatetimeLocalValue(editStart);
      const end = fromDatetimeLocalValue(editEnd);
      if (end <= s) {
        onNotify("Vreme buđenja mora biti posle početka spavanja.");
        return;
      }
      const next: SleepLog = {
        ...editingLog,
        startTime: s,
        endTime: end,
        tags: editTags,
        note: editNote.trim() || undefined,
      };
      onUpdateLog(next);
    } else if (editingLog.kind === "feed") {
      const s = fromDatetimeLocalValue(editStart);
      const next: FeedLog =
        editFeedType === "breast"
          ? {
              ...editingLog,
              startTime: s,
              endTime: s + Math.max(1, editLeftMin + editRightMin) * 60 * 1000,
              feedType: "breast",
              leftDurationSec: editLeftMin * 60,
              rightDurationSec: editRightMin * 60,
              lastSide: editLastSide,
              bottleContent: undefined,
              volumeMl: undefined,
              note: editNote.trim() || undefined,
            }
          : {
              ...editingLog,
              startTime: s,
              endTime: s + 12 * 60 * 1000,
              feedType: "bottle",
              bottleContent: editBottleContent,
              volumeMl: editVolumeMl,
              leftDurationSec: undefined,
              rightDurationSec: undefined,
              lastSide: undefined,
              note: editNote.trim() || undefined,
            };
      onUpdateLog(next);
    } else if (editingLog.kind === "diaper") {
      const next: DiaperLog = {
        ...editingLog,
        time: fromDatetimeLocalValue(editStart),
        diaperType: editDiaperType,
        stoolNote:
          editDiaperType !== "wet" && editStoolNote
            ? (editStoolNote as StoolNote)
            : undefined,
        note: editNote.trim() || undefined,
      };
      onUpdateLog(next);
    } else {
      onUpdateLog({
        ...editingLog,
        time: fromDatetimeLocalValue(editStart),
        durationMin:
          editingLog.careType === "tummy_time" ? editTummyMin : undefined,
        note: editNote.trim() || undefined,
      });
    }

    setEditingLog(null);
    onNotify("Zapis je uspešno izmenjen.");
  };

  const openEditCareEntryDialog = (entry: CareEntry) => {
    setEditingCareEntry(entry);
    setEditCareEntryTime(toDatetimeLocalValue(entry.recordedAt));
    setEditCareEntryNote(entry.note ?? "");
  };

  const handleSaveEditCareEntry = (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingCareEntry) return;
    onUpdateCareEntry(editingCareEntry.id, {
      recordedAt: fromDatetimeLocalValue(editCareEntryTime),
      note: editCareEntryNote.trim() || undefined,
    });
    setEditingCareEntry(null);
  };

  const careItemMap = useMemo(() => {
    const map = new Map<string, { archived: boolean; pediatricianNote?: string }>();
    for (const item of careTherapy.items) {
      map.set(item.id, {
        archived: item.archived,
        pediatricianNote: item.pediatricianNote,
      });
    }
    return map;
  }, [careTherapy.items]);

  // PRIVATNOST: Porodični režim NIKADA ne vidi privatne zapise nege/terapije niti legacy Vitamin D.
  const visibleStandardLogs = useMemo(() => {
    return accessMode === "family"
      ? sanitizeLogsForFamilyView(logs)
      : filterNonDuplicatedLegacyLogs(logs);
  }, [logs, accessMode]);

  const visibleCareEntries = useMemo(() => {
    return accessMode === "parent" ? careTherapy.entries : [];
  }, [careTherapy.entries, accessMode]);

  const effectiveFilter: FilterKind =
    accessMode === "family" && filter === "care_therapy" ? "all" : filter;

  const totalVisibleCount =
    visibleStandardLogs.length + visibleCareEntries.length;

  const filteredTimeline = useMemo<TimelineRecord[]>(() => {
    const records: TimelineRecord[] = [];
    if (effectiveFilter !== "care_therapy") {
      for (const log of visibleStandardLogs) {
        if (effectiveFilter === "all" || log.kind === effectiveFilter) {
          records.push({
            recordType: "log",
            timestamp: getLogTimestamp(log),
            log,
          });
        }
      }
    }
    if (
      accessMode === "parent" &&
      (effectiveFilter === "all" || effectiveFilter === "care_therapy")
    ) {
      for (const entry of visibleCareEntries) {
        records.push({
          recordType: "care_entry",
          timestamp: entry.recordedAt,
          entry,
        });
      }
    }
    records.sort((a, b) => b.timestamp - a.timestamp);
    return records;
  }, [visibleStandardLogs, visibleCareEntries, effectiveFilter, accessMode]);

  const groupedByDay = useMemo(() => {
    const map = new Map<string, TimelineRecord[]>();
    for (const rec of filteredTimeline) {
      const key = toLocalDateKey(rec.timestamp);
      const arr = map.get(key) ?? [];
      arr.push(rec);
      map.set(key, arr);
    }
    return Array.from(map.entries());
  }, [filteredTimeline]);

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    try {
      const text = await file.text();
      onImportJson(text);
    } catch {
      onNotify("Nije moguće učitati izabranu datoteku.");
    } finally {
      e.target.value = "";
    }
  };

  const agePreview = formatBabyAgeSr(profile.birthDate, nowMs);

  return (
    <div className="space-y-4">
      {/* Header + 2-Way Switcher */}
      <header className="nursery-card p-5 space-y-4">
        <div>
          <h1 className="font-editorial text-2xl font-semibold text-[var(--text)]">
            Istorija i podešavanja
          </h1>
          <p className="text-base text-[var(--text-muted)] mt-1 leading-relaxed">
            {accessMode === "family"
              ? "Pregled svih zabeleženih aktivnosti u realnom vremenu (porodični režim samo za čitanje)."
              : "Pregledaj ili ispravi zapise jednim dodirom i prilagodi profil bebe."}
          </p>
        </div>

        <div
          role="tablist"
          aria-label="Odeljci istorije i podešavanja"
          className="grid grid-cols-2 gap-1.5 p-1 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)]"
        >
          <button
            type="button"
            role="tab"
            aria-selected={section === "history"}
            onClick={() => setSection("history")}
            className={`min-h-12 px-3 rounded-xl text-base font-semibold transition-colors cursor-pointer inline-flex items-center justify-center gap-2 ${
              section === "history"
                ? "bg-[var(--surface)] text-[var(--text)] shadow-sm"
                : "text-[var(--text-muted)] hover:text-[var(--text)]"
            }`}
          >
            <History className="w-4.5 h-4.5" strokeWidth={1.75} aria-hidden="true" />
            <span>Dnevnik ({totalVisibleCount})</span>
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={section === "settings"}
            onClick={() => setSection("settings")}
            className={`min-h-12 px-3 rounded-xl text-base font-semibold transition-colors cursor-pointer inline-flex items-center justify-center gap-2 ${
              section === "settings"
                ? "bg-[var(--surface)] text-[var(--text)] shadow-sm"
                : "text-[var(--text-muted)] hover:text-[var(--text)]"
            }`}
          >
            <Settings className="w-4.5 h-4.5" strokeWidth={1.75} aria-hidden="true" />
            <span>Podešavanja</span>
          </button>
        </div>
      </header>

      {section === "history" ? (
        <div className="space-y-4">
          {/* Filter Chips */}
          <div
            className="flex flex-wrap gap-2"
            role="group"
            aria-label="Filtriraj zapise po vrsti"
          >
            {(
              accessMode === "parent"
                ? ([
                    { id: "all", label: "Sve" },
                    { id: "sleep", label: "San" },
                    { id: "feed", label: "Hranjenje" },
                    { id: "diaper", label: "Pelene" },
                    { id: "care", label: "Nega" },
                    { id: "care_therapy", label: "Nega i terapija" },
                  ] as const)
                : ([
                    { id: "all", label: "Sve" },
                    { id: "sleep", label: "San" },
                    { id: "feed", label: "Hranjenje" },
                    { id: "diaper", label: "Pelene" },
                    { id: "care", label: "Nega" },
                  ] as const)
            ).map((chip) => {
              const active = effectiveFilter === chip.id;
              return (
                <button
                  key={chip.id}
                  type="button"
                  onClick={() => setFilter(chip.id)}
                  data-testid={`history-filter-${chip.id}`}
                  aria-pressed={active}
                  className={`min-h-11 px-4 rounded-full text-sm font-semibold border transition-colors cursor-pointer ${
                    active
                      ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)]"
                      : "bg-[var(--surface)] text-[var(--text-muted)] border-[var(--border)] hover:text-[var(--text)]"
                  }`}
                >
                  {chip.label}
                </button>
              );
            })}
          </div>

          {groupedByDay.length === 0 ? (
            <section className="nursery-card p-8 text-center space-y-3">
              <div className="w-12 h-12 rounded-2xl bg-[var(--sage-soft)] text-[var(--sage)] inline-flex items-center justify-center mx-auto">
                <History
                  className="w-6 h-6"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
              </div>
              <h2 className="font-editorial text-xl font-semibold text-[var(--text)]">
                Još nema zabeleženih aktivnosti
              </h2>
              <p className="text-base text-[var(--text-muted)] max-w-sm mx-auto leading-relaxed">
                Kada zabeležiš prvo spavanje, podoj ili pelenu na kartici Danas,
                ovde ćeš moći da ih pregledaš i izmeniš u svakom trenutku.
              </p>
            </section>
          ) : (
            groupedByDay.map(([dateKey, dayRecords]) => (
              <section key={dateKey} className="space-y-2">
                <h2 className="text-sm font-bold text-[var(--text-muted)] px-1 pt-2">
                  {formatDayHeadingSr(dateKey, nowMs)}
                </h2>
                <div className="nursery-card divide-y divide-[var(--border)] overflow-hidden">
                  {dayRecords.map((record) => {
                    if (record.recordType === "care_entry") {
                      const entry = record.entry;
                      const itemMeta = careItemMap.get(entry.itemId);
                      const isArchived = itemMeta?.archived ?? false;
                      return (
                        <div
                          key={entry.id}
                          data-testid={`history-care-entry-${entry.id}`}
                          className="p-4 flex items-start justify-between gap-3"
                        >
                          <div className="flex items-start gap-3 min-w-0">
                            <span className="w-11 h-11 rounded-xl bg-[var(--sage-soft)] text-[var(--sage)] inline-flex items-center justify-center shrink-0 mt-0.5">
                              <HeartPulse
                                className="w-5 h-5"
                                strokeWidth={1.75}
                                aria-hidden="true"
                              />
                            </span>
                            <div className="min-w-0 space-y-1">
                              <div className="flex flex-wrap items-baseline gap-2">
                                <span className="font-semibold text-base text-[var(--text)]">
                                  {entry.itemNameSnapshot}
                                </span>
                                <span className="text-sm text-[var(--text-muted)] tabular-nums">
                                  {formatTime24(entry.recordedAt)}
                                </span>
                                {isArchived && (
                                  <span className="text-xs font-semibold px-2 py-0.5 rounded-full bg-[var(--surface-subtle)] text-[var(--text-muted)] border border-[var(--border)]">
                                    Arhivirano
                                  </span>
                                )}
                              </div>
                              <p className="text-sm text-[var(--text-muted)]">
                                {CARE_ACTION_LABELS[entry.actionVerb].past}
                                {entry.categorySnapshot
                                  ? ` · ${CARE_CATEGORY_LABELS[entry.categorySnapshot]}`
                                  : ""}
                                {entry.loggedByName
                                  ? ` · ${entry.loggedByName}`
                                  : ""}
                              </p>
                              <div className="flex flex-wrap items-center gap-1.5 pt-0.5">
                                <span className="inline-flex items-center gap-1 text-xs font-medium px-2 py-0.5 rounded-full bg-[var(--surface-subtle)] text-[var(--text-muted)] border border-[var(--border)]">
                                  <Smartphone
                                    className="w-3 h-3 shrink-0"
                                    strokeWidth={1.75}
                                    aria-hidden="true"
                                  />
                                  <span>Sačuvano na ovom uređaju</span>
                                </span>
                              </div>
                              {entry.note && (
                                <p className="text-sm italic text-[var(--text-muted)]">
                                  {entry.note}
                                </p>
                              )}
                            </div>
                          </div>

                          {accessMode === "parent" && (
                            <div className="flex items-center gap-1.5 shrink-0">
                              <button
                                type="button"
                                onClick={() => openEditCareEntryDialog(entry)}
                                aria-label={`Izmeni unos ${entry.itemNameSnapshot}`}
                                className="w-11 h-11 rounded-xl bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--text)] inline-flex items-center justify-center transition-colors cursor-pointer"
                              >
                                <Pencil
                                  className="w-4.5 h-4.5"
                                  strokeWidth={1.75}
                                  aria-hidden="true"
                                />
                              </button>
                              <button
                                type="button"
                                onClick={() => onDeleteCareEntry(entry)}
                                aria-label={`Obriši unos ${entry.itemNameSnapshot}`}
                                className="w-11 h-11 rounded-xl bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--terracotta)] inline-flex items-center justify-center transition-colors cursor-pointer"
                              >
                                <Trash2
                                  className="w-4.5 h-4.5"
                                  strokeWidth={1.75}
                                  aria-hidden="true"
                                />
                              </button>
                            </div>
                          )}
                        </div>
                      );
                    }

                    const log = record.log;
                    return (
                    <div
                      key={log.id}
                      className="p-4 flex items-start justify-between gap-3"
                    >
                      <div className="flex items-start gap-3 min-w-0">
                        <span
                          className={`w-11 h-11 rounded-xl inline-flex items-center justify-center shrink-0 mt-0.5 ${
                            log.kind === "sleep"
                              ? "bg-[var(--slate-soft)] text-[var(--slate)]"
                              : log.kind === "feed"
                              ? "bg-[var(--terracotta-soft)] text-[var(--terracotta)]"
                              : log.kind === "diaper"
                              ? "bg-[var(--sage-soft)] text-[var(--sage)]"
                              : "bg-[var(--surface-subtle)] text-[var(--terracotta)]"
                          }`}
                        >
                          {log.kind === "sleep" && (
                            <Moon
                              className="w-5 h-5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                          )}
                          {log.kind === "feed" && (
                            <Milk
                              className="w-5 h-5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                          )}
                          {log.kind === "diaper" && (
                            <Droplets
                              className="w-5 h-5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                          )}
                          {log.kind === "care" && (
                            <Sparkles
                              className="w-5 h-5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                          )}
                        </span>

                        <div className="min-w-0 space-y-1">
                          {log.kind === "sleep" && (
                            <>
                              <div className="flex flex-wrap items-baseline gap-2">
                                <span className="font-semibold text-base text-[var(--text)]">
                                  Spavanje ·{" "}
                                  {formatDurationCompactSr(
                                    (log.endTime - log.startTime) / 60000
                                  )}
                                </span>
                                <span className="text-sm text-[var(--text-muted)] tabular-nums">
                                  {formatTime24(log.startTime)}–
                                  {formatTime24(log.endTime)}
                                </span>
                              </div>
                              {log.tags.length > 0 && (
                                <div className="flex flex-wrap gap-1.5 pt-0.5">
                                  {log.tags.map((t) => (
                                    <span
                                      key={t}
                                      className="text-sm font-medium px-2.5 py-0.5 rounded-full bg-[var(--surface-subtle)] text-[var(--text-muted)]"
                                    >
                                      {SLEEP_TAG_SHORT_LABELS[t]}
                                    </span>
                                  ))}
                                </div>
                              )}
                            </>
                          )}

                          {log.kind === "feed" && (
                            <>
                              <div className="flex flex-wrap items-baseline gap-2">
                                <span className="font-semibold text-base text-[var(--text)]">
                                  {log.feedType === "breast"
                                    ? `Dojenje · ${formatDurationCompactSr(
                                        ((log.leftDurationSec ?? 0) +
                                          (log.rightDurationSec ?? 0)) /
                                          60
                                      )}`
                                    : `Flašica · ${formatVolumeSr(
                                        log.volumeMl ?? 0,
                                        profile.volumeUnit
                                      )}`}
                                </span>
                                <span className="text-sm text-[var(--text-muted)] tabular-nums">
                                  {formatTime24(log.startTime)}
                                </span>
                              </div>
                              <p className="text-sm text-[var(--text-muted)] tabular-nums">
                                {log.feedType === "breast"
                                  ? `Leva ${Math.round(
                                      (log.leftDurationSec ?? 0) / 60
                                    )} min · Desna ${Math.round(
                                      (log.rightDurationSec ?? 0) / 60
                                    )} min${
                                      log.lastSide
                                        ? ` · završeno: ${SIDE_LABELS[log.lastSide]}`
                                        : ""
                                    }`
                                  : log.bottleContent === "breast_milk"
                                  ? "Izdojeno majčino mleko"
                                  : "Adaptirana formula"}
                              </p>
                            </>
                          )}

                          {log.kind === "diaper" && (
                            <>
                              <div className="flex flex-wrap items-baseline gap-2">
                                <span className="font-semibold text-base text-[var(--text)]">
                                  {DIAPER_LABELS[log.diaperType]}
                                </span>
                                <span className="text-sm text-[var(--text-muted)] tabular-nums">
                                  {formatTime24(log.time)}
                                </span>
                              </div>
                              {log.stoolNote && (
                                <p className="text-sm text-[var(--text-muted)]">
                                  {STOOL_NOTE_INFO[log.stoolNote].label}
                                </p>
                              )}
                            </>
                          )}

                          {log.kind === "care" && (
                            <div className="flex flex-wrap items-baseline gap-2">
                              <span className="font-semibold text-base text-[var(--text)]">
                                {log.careType === "vitamin_d"
                                  ? "Vitamin D"
                                  : `Vreme na stomaku (${formatSrPlural(log.durationMin ?? 3, "minut", "minuta", "minuta")})`}
                              </span>
                              <span className="text-sm text-[var(--text-muted)] tabular-nums">
                                {formatTime24(log.time)}
                              </span>
                            </div>
                          )}

                          {log.note && (
                            <p className="text-sm italic text-[var(--text-muted)]">
                              {log.note}
                            </p>
                          )}
                        </div>
                      </div>

                      {accessMode === "parent" && (
                        <div className="flex items-center gap-1.5 shrink-0">
                          <button
                            type="button"
                            onClick={() => openEditDialog(log)}
                            aria-label="Izmeni zapis"
                            className="w-11 h-11 rounded-xl bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--text)] inline-flex items-center justify-center transition-colors cursor-pointer"
                          >
                            <Pencil
                              className="w-4.5 h-4.5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                          </button>
                          <button
                            type="button"
                            onClick={() => onDeleteLog(log)}
                            aria-label="Obriši zapis"
                            className="w-11 h-11 rounded-xl bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--terracotta)] inline-flex items-center justify-center transition-colors cursor-pointer"
                          >
                            <Trash2
                              className="w-4.5 h-4.5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                          </button>
                        </div>
                      )}
                    </div>
                    );
                  })}
                </div>
              </section>
            ))
          )}
        </div>
      ) : (
        <div className="space-y-4">
          {/* PORODIČNO DELJENJE UŽIVO I OBLAK */}
          <section className="nursery-card p-5 space-y-4">
            <div className="flex flex-wrap items-start justify-between gap-2">
              <div>
                <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
                  <Cloud
                    className="w-5 h-5 text-[var(--sage)]"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Porodično deljenje uživo i oblak</span>
                </h2>
                <p className="text-base text-[var(--text-muted)] mt-1 leading-relaxed">
                  Svi zapisi se trajno čuvaju u oblaku (Neon Postgres) tako da
                  mama, tata, ujak i baka uvek vide isto stanje uživo na svim
                  uređajima.
                </p>
              </div>
              <span
                className={`inline-flex items-center gap-1.5 text-sm font-semibold px-3 py-1 rounded-full shrink-0 ${
                  syncStatus === "offline" || pendingCount > 0
                    ? "bg-[var(--terracotta-soft)] text-[var(--terracotta-text)]"
                    : "bg-[var(--sage-soft)] text-[var(--sage-text)]"
                }`}
              >
                {syncStatus === "offline" || pendingCount > 0 ? (
                  <CloudOff className="w-4 h-4 shrink-0" strokeWidth={2} aria-hidden="true" />
                ) : (
                  <CheckCircle2 className="w-4 h-4 shrink-0" strokeWidth={2} aria-hidden="true" />
                )}
                <span>
                  {syncStatus === "offline" || pendingCount > 0
                    ? "Sačuvano na ovom uređaju — sinhronizovaće se čim stigne mreža"
                    : "Sinhronizovano (san, podoji i pelene)"}
                </span>
              </span>
            </div>

            <button
              type="button"
              onClick={onShareFamilyLink}
              className="w-full min-h-14 px-4 py-3 rounded-2xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-base font-semibold transition-colors cursor-pointer inline-flex items-center justify-center gap-2 shadow-sm"
            >
              <Link2 className="w-4.5 h-4.5 shrink-0" strokeWidth={1.75} aria-hidden="true" />
              <span>Podeli link za porodicu (uživo pregled)</span>
            </button>

            <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-3">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div className="flex items-center gap-2 text-base font-semibold text-[var(--text)]">
                  {accessMode === "parent" ? (
                    <KeyRound className="w-4.5 h-4.5 text-[var(--sage)]" strokeWidth={1.75} aria-hidden="true" />
                  ) : (
                    <Eye className="w-4.5 h-4.5 text-[var(--sage)]" strokeWidth={1.75} aria-hidden="true" />
                  )}
                  <span>
                    {accessMode === "parent"
                      ? "Režim za mamu i tatu (puno beleženje)"
                      : "Porodični pregled uživo — Ujka / Baka režim"}
                  </span>
                </div>
              </div>

              {accessMode === "parent" ? (
                <div className="space-y-3">
                  <p className="text-sm text-[var(--text-muted)] leading-relaxed">
                    Jednostavan 4-cifreni porodični PIN štiti dnevnik od slučajnih
                    izmena na tuđem telefonu i omogućava mami ili tati da otključaju
                    beleženje na novom uređaju. Trenutni PIN:{" "}
                    <strong className="text-[var(--text)] tabular-nums">
                      {parentPin}
                    </strong>
                  </p>
                  <form
                    onSubmit={(e) => {
                      e.preventDefault();
                      const cleaned = pinDraft.trim();
                      if (!/^\d{4}$/.test(cleaned)) {
                        onNotify("Porodični PIN mora sadržati tačno 4 cifre.");
                        return;
                      }
                      onUpdateParentPin(cleaned);
                    }}
                    className="flex flex-wrap items-center gap-2"
                  >
                    <input
                      type="text"
                      inputMode="numeric"
                      pattern="\d{4}"
                      maxLength={4}
                      value={pinDraft}
                      onChange={(e) =>
                        setPinDraft(e.target.value.replace(/\D/g, "").slice(0, 4))
                      }
                      aria-label="Porodični 4-cifreni PIN"
                      placeholder="2026"
                      className="w-32 min-h-12 px-3.5 rounded-xl bg-[var(--surface)] border border-[var(--border)] text-base font-semibold text-[var(--text)] tabular-nums text-center tracking-widest"
                    />
                    <button
                      type="submit"
                      className="min-h-12 px-4 rounded-xl bg-[var(--surface)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] cursor-pointer"
                    >
                      Sačuvaj PIN
                    </button>
                    <button
                      type="button"
                      onClick={() => onSwitchAccessMode("family")}
                      className="min-h-12 px-4 rounded-xl bg-[var(--sage-soft)] text-sm font-semibold text-[var(--sage-text)] cursor-pointer inline-flex items-center gap-1.5"
                    >
                      <Eye className="w-4 h-4 shrink-0" strokeWidth={1.75} aria-hidden="true" />
                      <span>Isprobaj porodični pregled</span>
                    </button>
                  </form>
                </div>
              ) : (
                <div className="space-y-3">
                  <p className="text-sm text-[var(--text-muted)] leading-relaxed">
                    Ovaj uređaj je u sigurnom režimu samo za pregled. Ako si mama
                    ili tata na novom telefonu, otključaj puno beleženje pomoću
                    porodičnog PIN koda.
                  </p>
                  <button
                    type="button"
                    onClick={onOpenUnlockParent}
                    className="w-full min-h-12 px-4 rounded-xl bg-[var(--sage-soft)] border border-[var(--sage)]/35 text-base font-semibold text-[var(--sage-text)] inline-flex items-center justify-center gap-2 cursor-pointer"
                  >
                    <Lock className="w-4 h-4 shrink-0" strokeWidth={1.75} aria-hidden="true" />
                    <span>Otključaj režim za roditelje</span>
                  </button>
                </div>
              )}
            </div>
          </section>

          {/* PROFIL BEBE */}
          <section className="nursery-card p-5 space-y-4">
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
              <Baby
                className="w-5 h-5 text-[var(--sage)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Profil bebe</span>
            </h2>

            <div className="space-y-4">
              <div>
                <label
                  htmlFor="settings-name"
                  className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
                >
                  Ime bebe
                </label>
                <input
                  id="settings-name"
                  type="text"
                  value={profile.name}
                  placeholder="Mali dečak"
                  disabled={accessMode === "family"}
                  onChange={(e) =>
                    onUpdateProfile({ ...profile, name: e.target.value })
                  }
                  className="w-full min-h-12 px-4 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] disabled:opacity-70"
                />
              </div>

              <div>
                <div className="flex flex-wrap items-center justify-between gap-2 mb-1.5">
                  <label
                    htmlFor="settings-birth"
                    className="text-sm font-semibold text-[var(--text-muted)]"
                  >
                    Datum rođenja
                  </label>
                  <span className="text-sm font-semibold px-3 py-0.5 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)] tabular-nums">
                    Uzrast: {agePreview}
                  </span>
                </div>
                <input
                  id="settings-birth"
                  type="date"
                  value={profile.birthDate}
                  max={toLocalDateKey(nowMs)}
                  disabled={accessMode === "family"}
                  onChange={(e) =>
                    onUpdateProfile({ ...profile, birthDate: e.target.value })
                  }
                  className="w-full min-h-12 px-4 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums disabled:opacity-70"
                />
              </div>

              <div>
                <span className="block text-sm font-semibold text-[var(--text-muted)] mb-2">
                  Način hranjenja
                </span>
                <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                  {(
                    ["breastfeeding", "formula", "combo"] as FeedingMode[]
                  ).map((m) => {
                    const active = profile.feedingMode === m;
                    return (
                      <button
                        key={m}
                        type="button"
                        disabled={accessMode === "family"}
                        onClick={() =>
                          onUpdateProfile({ ...profile, feedingMode: m })
                        }
                        aria-pressed={active}
                        className={`min-h-12 px-3 rounded-xl text-sm font-semibold border cursor-pointer disabled:opacity-70 disabled:cursor-not-allowed ${
                          m === "combo" ? "col-span-2 sm:col-span-1" : ""
                        } ${
                          active
                            ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)]"
                            : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)]"
                        }`}
                      >
                        {FEEDING_MODE_LABELS[m]}
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
                <div>
                  <span className="block text-base font-semibold text-[var(--text)]">
                    Jedinica zapremine
                  </span>
                  <span className="text-sm text-[var(--text-muted)]">
                    Prikaz količine mleka u flašici
                  </span>
                </div>
                <div className="inline-flex p-1 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)]">
                  {(["ml", "oz"] as VolumeUnit[]).map((u) => (
                    <button
                      key={u}
                      type="button"
                      disabled={accessMode === "family"}
                      onClick={() =>
                        onUpdateProfile({ ...profile, volumeUnit: u })
                      }
                      aria-pressed={profile.volumeUnit === u}
                      className={`min-w-14 h-10 px-3 rounded-lg text-sm font-semibold cursor-pointer disabled:opacity-70 disabled:cursor-not-allowed ${
                        profile.volumeUnit === u
                          ? "bg-[var(--surface)] text-[var(--text)] shadow-sm"
                          : "text-[var(--text-muted)]"
                      }`}
                    >
                      {u}
                    </button>
                  ))}
                </div>
              </div>

              {accessMode === "parent" && (
                <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-1.5">
                  <div className="flex items-center gap-2 text-sm font-semibold text-[var(--text)]">
                    <Shield
                      className="w-4 h-4 text-[var(--sage)] shrink-0"
                      strokeWidth={1.75}
                      aria-hidden="true"
                    />
                    <span>Nega i terapija · privatno na ovom uređaju</span>
                  </div>
                  <p className="text-sm text-[var(--text-muted)] leading-relaxed">
                    Stavke (uključujući Vitamin D) i tvoje beleške uređuješ na
                    kartici <strong>Danas</strong> u odeljku Nega i terapija.
                    Ovi zapisi su isključeni iz porodičnog pregleda uživo,
                    razglednica i statistika, i ne otpremaju se u oblak dok
                    aplikacija ne dobije prijavu roditeljskih naloga sa
                    serverskom proverom članstva.
                  </p>
                </div>
              )}
            </div>
          </section>

          {/* IZGLED I NOĆNI MIR */}
          <section className="nursery-card p-5 space-y-3.5">
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
              <Moon
                className="w-5 h-5 text-[var(--slate)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Izgled i noćni mir</span>
            </h2>
            <p className="text-base text-[var(--text-muted)] leading-relaxed">
              Automatski režim sam uključuje prigušen tamni ekran bez plavog
              odsjaja između 20:00 i 06:30.
            </p>
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
              {(
                [
                  {
                    id: "auto",
                    label: "Automatski",
                    sub: "Noć 20:00–06:30",
                    Icon: Sparkles,
                  },
                  {
                    id: "light",
                    label: "Jutarnji lan",
                    sub: "Uvek svetlo",
                    Icon: Sun,
                  },
                  {
                    id: "dark",
                    label: "Noćni mir",
                    sub: "Uvek prigušeno",
                    Icon: Moon,
                  },
                ] as Array<{
                  id: ThemePreference;
                  label: string;
                  sub: string;
                  Icon: typeof Sun;
                }>
              ).map(({ id, label, sub, Icon }) => {
                const active = profile.themePreference === id;
                return (
                  <button
                    key={id}
                    type="button"
                    onClick={() =>
                      onUpdateProfile({ ...profile, themePreference: id })
                    }
                    aria-pressed={active}
                    className={`p-3.5 rounded-2xl border text-left transition-colors cursor-pointer flex items-center gap-3 ${
                      active
                        ? "bg-[var(--sage-soft)] border-[var(--sage)]/45 text-[var(--sage-text)]"
                        : "bg-[var(--surface-subtle)] border-[var(--border)] text-[var(--text)]"
                    }`}
                  >
                    <Icon
                      className="w-5 h-5 shrink-0"
                      strokeWidth={1.75}
                      aria-hidden="true"
                    />
                    <div>
                      <div className="text-base font-semibold">{label}</div>
                      <div className="text-sm opacity-85">{sub}</div>
                    </div>
                  </button>
                );
              })}
            </div>
          </section>

          {/* PODACI I REZERVNA KOPIJA */}
          <section className="nursery-card p-5 space-y-4">
            <div className="flex flex-wrap items-start justify-between gap-2">
              <div>
                <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-center gap-2">
                  <Database
                    className="w-5 h-5 text-[var(--sage)]"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Podaci i rezervna kopija</span>
                </h2>
                <p className="text-base text-[var(--text-muted)] mt-1 leading-relaxed">
                  Svi zapisi se bezbedno čuvaju i u memoriji tvog telefona (
                  {storageEngine === "indexeddb"
                    ? "dvostruko zaštićena lokalna memorija"
                    : "lokalna memorija telefona"}
                  ) i trajno u oblaku (Neon Postgres).
                </p>
              </div>
              <span className="inline-flex items-center gap-1.5 text-sm font-semibold px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)] shrink-0">
                <CheckCircle2
                  className="w-4 h-4"
                  strokeWidth={2}
                  aria-hidden="true"
                />
                <span>
                  {isStoragePersisted ? "Trajno zaštićeno" : "Sačuvano lokalno i u oblaku"}
                </span>
              </span>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
              <button
                type="button"
                onClick={onExportJson}
                className="min-h-14 px-4 py-3 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-base font-semibold text-[var(--text)] inline-flex items-center justify-center gap-2 cursor-pointer"
              >
                <Download
                  className="w-4.5 h-4.5 text-[var(--sage)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Sačuvaj rezervnu kopiju</span>
              </button>

              {accessMode === "parent" && (
                <>
                  <button
                    type="button"
                    onClick={() => fileInputRef.current?.click()}
                    className="min-h-14 px-4 py-3 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-base font-semibold text-[var(--text)] inline-flex items-center justify-center gap-2 cursor-pointer"
                  >
                    <Upload
                      className="w-4.5 h-4.5 text-[var(--terracotta)]"
                      strokeWidth={1.75}
                      aria-hidden="true"
                    />
                    <span>Učitaj rezervnu kopiju</span>
                  </button>
                  <input
                    ref={fileInputRef}
                    type="file"
                    accept="application/json,.json"
                    onChange={handleFileChange}
                    className="sr-only"
                    aria-label="Izaberi rezervnu kopiju"
                  />
                </>
              )}
            </div>

            {accessMode === "parent" && (
              <div className="pt-2 border-t border-[var(--border)] space-y-2.5">
                <button
                  type="button"
                  onClick={onLoadSampleData}
                  className="w-full min-h-14 px-4 py-3 rounded-2xl bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] border border-[var(--terracotta)]/25 text-base font-semibold inline-flex items-center justify-center gap-2 cursor-pointer"
                >
                  <Sparkles
                    className="w-4.5 h-4.5"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Učitaj 7-dnevni primer za pregled</span>
                </button>

                <button
                  type="button"
                  onClick={() => setConfirmResetOpen(true)}
                  className="w-full min-h-14 px-4 py-3 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--terracotta)]/45 text-base font-semibold text-[var(--text-muted)] hover:text-[var(--terracotta)] inline-flex items-center justify-center gap-2 cursor-pointer"
                >
                  <RotateCcw
                    className="w-4.5 h-4.5"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Obriši sve zapise i počni od nule</span>
                </button>
              </div>
            )}
          </section>

          {/* DODAJ NA POČETNI EKRAN */}
          <section className="nursery-card p-5 space-y-3.5">
            <div className="flex items-center gap-3.5">
              <div className="flex flex-col items-center gap-1 shrink-0">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src="/apple-touch-icon.png?v=2"
                  alt="Mali Ritam ikonica na početnom ekranu"
                  width={56}
                  height={56}
                  className="w-14 h-14 rounded-[14px] object-cover border border-[var(--border)] shadow-sm"
                />
                <span className="text-[11px] font-semibold text-[var(--text-muted)] leading-none">
                  Mali Ritam
                </span>
              </div>
              <div>
                <h2 className="font-editorial text-lg font-semibold text-[var(--text)] flex items-center gap-2">
                  <Smartphone
                    className="w-5 h-5 text-[var(--sage)] shrink-0"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Sačuvaj Mali Ritam kao aplikaciju na iPhone</span>
                </h2>
                <p className="text-sm text-[var(--text-muted)] mt-1 leading-relaxed">
                  Kada je dodaš na početni ekran, otvara se preko celog ekrana
                  kao prava telefonska aplikacija sa ovom ikonicom bebe na
                  mesecu.
                </p>
              </div>
            </div>
            <p className="text-base leading-relaxed text-[var(--text-muted)]">
              <strong className="text-[var(--text)]">
                Na iPhone-u (Safari):
              </strong>{" "}
              dodirni dugme „Deli” (kvadrat sa strelicom nagore pri dnu ekrana),
              pa izaberi <strong>„Dodaj na početni ekran”</strong> (
              <em>Add to Home Screen</em>) → <strong>Dodaj</strong>.{" "}
              <strong className="text-[var(--text)]">
                Na Android-u (Chrome):
              </strong>{" "}
              otvori meni u gornjem uglu i izaberi „Dodaj na početni ekran”.
            </p>
          </section>
        </div>
      )}

      {/* DIALOG: IZMENI ZAPIS */}
      <NurseryDialog
        open={Boolean(editingLog)}
        onClose={() => setEditingLog(null)}
        title="Izmeni zapis"
      >
        {editingLog && (
          <form onSubmit={handleSaveEdit} className="space-y-4">
            {editingLog.kind === "sleep" && (
              <>
                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  <div>
                    <label
                      htmlFor="edit-sleep-start"
                      className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                    >
                      Početak spavanja
                    </label>
                    <input
                      id="edit-sleep-start"
                      type="datetime-local"
                      value={editStart}
                      onChange={(e) => setEditStart(e.target.value)}
                      className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                    />
                  </div>
                  <div>
                    <label
                      htmlFor="edit-sleep-end"
                      className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                    >
                      Buđenje
                    </label>
                    <input
                      id="edit-sleep-end"
                      type="datetime-local"
                      value={editEnd}
                      onChange={(e) => setEditEnd(e.target.value)}
                      className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                    />
                  </div>
                </div>
                <div className="flex flex-wrap gap-2">
                  {(
                    [
                      "crib",
                      "contact",
                      "stroller",
                      "active_twitchy",
                    ] as SleepTag[]
                  ).map((t) => {
                    const sel = editTags.includes(t);
                    return (
                      <button
                        key={t}
                        type="button"
                        onClick={() =>
                          setEditTags((prev) =>
                            prev.includes(t)
                              ? prev.filter((x) => x !== t)
                              : [...prev, t]
                          )
                        }
                        className={`min-h-10 px-3.5 rounded-xl text-sm font-semibold border cursor-pointer ${
                          sel
                            ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/45"
                            : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                        }`}
                      >
                        {SLEEP_TAG_SHORT_LABELS[t]}
                      </button>
                    );
                  })}
                </div>
              </>
            )}

            {editingLog.kind === "feed" && (
              <>
                <div>
                  <label
                    htmlFor="edit-feed-start"
                    className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                  >
                    Vreme hranjenja
                  </label>
                  <input
                    id="edit-feed-start"
                    type="datetime-local"
                    value={editStart}
                    onChange={(e) => setEditStart(e.target.value)}
                    className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                  />
                </div>
                {editFeedType === "breast" ? (
                  <div className="grid grid-cols-2 gap-3">
                    <div>
                      <label
                        htmlFor="edit-left"
                        className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                      >
                        Leva (min)
                      </label>
                      <input
                        id="edit-left"
                        type="number"
                        min={0}
                        max={90}
                        value={editLeftMin}
                        onChange={(e) => setEditLeftMin(Number(e.target.value))}
                        className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                      />
                    </div>
                    <div>
                      <label
                        htmlFor="edit-right"
                        className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                      >
                        Desna (min)
                      </label>
                      <input
                        id="edit-right"
                        type="number"
                        min={0}
                        max={90}
                        value={editRightMin}
                        onChange={(e) =>
                          setEditRightMin(Number(e.target.value))
                        }
                        className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                      />
                    </div>
                  </div>
                ) : (
                  <div>
                    <label
                      htmlFor="edit-vol"
                      className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                    >
                      Količina (ml)
                    </label>
                    <input
                      id="edit-vol"
                      type="number"
                      min={10}
                      max={300}
                      step={5}
                      value={editVolumeMl}
                      onChange={(e) => setEditVolumeMl(Number(e.target.value))}
                      className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                    />
                  </div>
                )}
              </>
            )}

            {editingLog.kind === "diaper" && (
              <>
                <div>
                  <label
                    htmlFor="edit-diaper-time"
                    className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                  >
                    Vreme
                  </label>
                  <input
                    id="edit-diaper-time"
                    type="datetime-local"
                    value={editStart}
                    onChange={(e) => setEditStart(e.target.value)}
                    className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                  />
                </div>
                <div className="grid grid-cols-3 gap-2">
                  {(["wet", "dirty", "both"] as DiaperType[]).map((dt) => (
                    <button
                      key={dt}
                      type="button"
                      onClick={() => setEditDiaperType(dt)}
                      className={`min-h-12 px-2 rounded-xl text-sm font-semibold border cursor-pointer ${
                        editDiaperType === dt
                          ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)]"
                          : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)]"
                      }`}
                    >
                      {dt === "wet"
                        ? "Mokra"
                        : dt === "dirty"
                        ? "Ukakana"
                        : "Obe"}
                    </button>
                  ))}
                </div>
              </>
            )}

            {editingLog.kind === "care" && (
              <>
                <div>
                  <label
                    htmlFor="edit-care-time"
                    className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                  >
                    Vreme
                  </label>
                  <input
                    id="edit-care-time"
                    type="datetime-local"
                    value={editStart}
                    onChange={(e) => setEditStart(e.target.value)}
                    className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                  />
                </div>
                {editingLog.careType === "tummy_time" && (
                  <div>
                    <label
                      htmlFor="edit-tummy-min"
                      className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
                    >
                      Trajanje (min)
                    </label>
                    <input
                      id="edit-tummy-min"
                      type="number"
                      min={1}
                      max={60}
                      value={editTummyMin}
                      onChange={(e) => setEditTummyMin(Number(e.target.value))}
                      className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
                    />
                  </div>
                )}
              </>
            )}

            <div>
              <label
                htmlFor="edit-note"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
              >
                Beleška (opciono)
              </label>
              <input
                id="edit-note"
                type="text"
                value={editNote}
                onChange={(e) => setEditNote(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setEditingLog(null)}
                className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
              >
                Otkaži
              </button>
              <button
                type="submit"
                className="min-h-12 px-5 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
              >
                Sačuvaj izmene
              </button>
            </div>
          </form>
        )}
      </NurseryDialog>

      {/* DIALOG: IZMENI UNOS NEGE I TERAPIJE */}
      <NurseryDialog
        open={Boolean(editingCareEntry)}
        onClose={() => setEditingCareEntry(null)}
        title="Izmeni unos nege i terapije"
      >
        {editingCareEntry && (
          <form onSubmit={handleSaveEditCareEntry} className="space-y-4">
            <p className="text-sm text-[var(--text-muted)]">
              Stavka:{" "}
              <strong className="text-[var(--text)]">
                {editingCareEntry.itemNameSnapshot}
              </strong>
            </p>
            <div>
              <label
                htmlFor="history-edit-care-entry-time"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
              >
                Vreme unosa
              </label>
              <input
                id="history-edit-care-entry-time"
                type="datetime-local"
                required
                value={editCareEntryTime}
                onChange={(e) => setEditCareEntryTime(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base tabular-nums"
              />
            </div>
            <div>
              <label
                htmlFor="history-edit-care-entry-note"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
              >
                Beleška (opciono)
              </label>
              <input
                id="history-edit-care-entry-note"
                type="text"
                value={editCareEntryNote}
                onChange={(e) => setEditCareEntryNote(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base"
              />
            </div>
            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setEditingCareEntry(null)}
                className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
              >
                Otkaži
              </button>
              <button
                type="submit"
                className="min-h-12 px-5 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
              >
                Sačuvaj izmene
              </button>
            </div>
          </form>
        )}
      </NurseryDialog>

      {/* DIALOG: POTVRDA BRISANJA SVIH ZAPISA */}
      <NurseryDialog
        open={confirmResetOpen}
        onClose={() => setConfirmResetOpen(false)}
        title="Početi od nule?"
      >
        <div className="space-y-4">
          <p className="text-base leading-relaxed text-[var(--text-muted)]">
            Ovo će obrisati sve trenutno zabeležene aktivnosti (san, hranjenje,
            pelene i negu), dok će ime bebe i datum rođenja ostati sačuvani. Ako
            želiš, prethodno možeš sačuvati rezervnu kopiju.
          </p>
          <div className="flex justify-end gap-2 pt-1">
            <button
              type="button"
              autoFocus
              onClick={() => setConfirmResetOpen(false)}
              className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text)] cursor-pointer"
            >
              Odustani
            </button>
            <button
              type="button"
              onClick={() => {
                setConfirmResetOpen(false);
                onResetFresh();
              }}
              className="min-h-12 px-4 rounded-xl bg-[var(--terracotta)] text-[var(--on-terracotta)] text-sm font-semibold cursor-pointer"
            >
              Obriši sve zapise
            </button>
          </div>
        </div>
      </NurseryDialog>
    </div>
  );
}
