"use client";

import React, { useEffect, useId, useMemo, useRef, useState } from "react";
import {
  Archive,
  ArchiveRestore,
  Clock,
  Pencil,
  Pin,
  PinOff,
  Plus,
  RotateCcw,
  Settings2,
  Shield,
  Smartphone,
} from "lucide-react";
import {
  CareActionVerb,
  CareCategory,
  CareEntry,
  CareItem,
  CareTemplateKey,
  CareTherapyState,
} from "@/types/baby";
import {
  CARE_ACTION_LABELS,
  CARE_CATEGORY_LABELS,
  CARE_CATEGORY_ORDER,
  CARE_TEMPLATES,
  defaultActionVerbForCategory,
  findRecentSimilarCareEntry,
  findVitaminDItem,
  formatCareRecordedAtSr,
  getLatestEntryForItem,
} from "@/lib/care-therapy";
import {
  formatTime24,
  fromDatetimeLocalValue,
  toDatetimeLocalValue,
} from "@/lib/serbian";
import { generateId } from "@/lib/storage";
import { NurseryDialog } from "@/components/NurseryDialog";

interface CareTherapySectionProps {
  careTherapy: CareTherapyState;
  nowMs: number;
  onSaveItem: (input: {
    id?: string;
    name: string;
    category?: CareCategory;
    actionVerb: CareActionVerb;
    pediatricianNote?: string;
    pinned: boolean;
    templateKey?: CareTemplateKey;
  }) => void;
  onTogglePin: (itemId: string, pinned: boolean) => void;
  onSetArchived: (itemId: string, archived: boolean) => void;
  onRecordEntry: (input: {
    item: CareItem;
    recordedAt: number;
    note?: string;
    idempotencyKey: string;
  }) => CareEntry | null;
  onUpdateEntry: (
    entryId: string,
    patch: { recordedAt: number; note?: string }
  ) => void;
  onDeleteEntryWithUndo: (entry: CareEntry) => void;
  onUpdateLocalCaregiverName: (name: string) => void;
}

interface PendingDuplicatePrompt {
  item: CareItem;
  targetTimeMs: number;
  note?: string;
  recentEntry: CareEntry;
}

const DOUBLE_TAP_LOCK_MS = 700;

export function CareTherapySection({
  careTherapy,
  nowMs,
  onSaveItem,
  onTogglePin,
  onSetArchived,
  onRecordEntry,
  onUpdateEntry,
  onDeleteEntryWithUndo,
  onUpdateLocalCaregiverName,
}: CareTherapySectionProps) {
  const nameInputId = useId();
  const nameErrorId = useId();
  const noteInputId = useId();
  const caregiverInputId = useId();

  const [itemDialogOpen, setItemDialogOpen] = useState(false);
  const [manageDialogOpen, setManageDialogOpen] = useState(false);
  const [editingItemId, setEditingItemId] = useState<string | null>(null);
  const [selectedTemplateKey, setSelectedTemplateKey] = useState<
    CareTemplateKey | undefined
  >(undefined);
  const [itemName, setItemName] = useState("");
  const [itemNameTouched, setItemNameTouched] = useState(false);
  const [itemCategory, setItemCategory] = useState<CareCategory | undefined>(
    undefined
  );
  const [itemVerb, setItemVerb] = useState<CareActionVerb>("davanje");
  const [itemNote, setItemNote] = useState("");
  const [itemPinned, setItemPinned] = useState(true);

  // Log at custom time dialog
  const [customTimeItem, setCustomTimeItem] = useState<CareItem | null>(null);
  const [customLogTimeValue, setCustomLogTimeValue] = useState("");
  const [customLogNote, setCustomLogNote] = useState("");

  // Edit latest entry timestamp dialog
  const [editingEntry, setEditingEntry] = useState<CareEntry | null>(null);
  const [editEntryTimeValue, setEditEntryTimeValue] = useState("");
  const [editEntryNote, setEditEntryNote] = useState("");

  // Duplicate recent entry confirmation dialog
  const [duplicatePrompt, setDuplicatePrompt] =
    useState<PendingDuplicatePrompt | null>(null);

  // Local caregiver label draft
  const [caregiverDraft, setCaregiverDraft] = useState(
    careTherapy.localCaregiverName ?? ""
  );

  // Synchronous per-item double-tap guard
  const tapLockRef = useRef<Map<string, number>>(new Map());
  const prevEntryCountRef = useRef<number>(careTherapy.entries.length);
  const nameInputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    if (careTherapy.entries.length < prevEntryCountRef.current) {
      tapLockRef.current.clear();
    }
    prevEntryCountRef.current = careTherapy.entries.length;
  }, [careTherapy.entries.length]);

  const activeItems = useMemo(
    () => careTherapy.items.filter((i) => !i.archived),
    [careTherapy.items]
  );
  const pinnedItems = useMemo(
    () => activeItems.filter((i) => i.pinned),
    [activeItems]
  );
  const archivedItems = useMemo(
    () => careTherapy.items.filter((i) => i.archived),
    [careTherapy.items]
  );
  const existingVitaminD = useMemo(
    () => findVitaminDItem(careTherapy),
    [careTherapy]
  );

  const openAddItemDialog = () => {
    setEditingItemId(null);
    setSelectedTemplateKey(undefined);
    setItemName("");
    setItemNameTouched(false);
    setItemCategory(undefined);
    setItemVerb("davanje");
    setItemNote("");
    setItemPinned(true);
    setItemDialogOpen(true);
  };

  const openEditItemDialog = (item: CareItem) => {
    setEditingItemId(item.id);
    setSelectedTemplateKey(item.templateKey);
    setItemName(item.name);
    setItemNameTouched(false);
    setItemCategory(item.category);
    setItemVerb(item.actionVerb);
    setItemNote(item.pediatricianNote ?? "");
    setItemPinned(item.pinned);
    setManageDialogOpen(false);
    setItemDialogOpen(true);
  };

  const applyTemplateToForm = (key: CareTemplateKey) => {
    const tpl = CARE_TEMPLATES.find((t) => t.key === key);
    if (!tpl) return;

    // Single active Vitamin D control: if Vitamin D already exists, edit/open it instead of duplicating
    if (key === "vitamin_d" && existingVitaminD) {
      setEditingItemId(existingVitaminD.id);
      setSelectedTemplateKey("vitamin_d");
      setItemName(existingVitaminD.name);
      setItemNameTouched(false);
      setItemCategory(existingVitaminD.category ?? tpl.category);
      setItemVerb(existingVitaminD.actionVerb);
      setItemNote(existingVitaminD.pediatricianNote ?? "");
      setItemPinned(true);
      return;
    }

    setEditingItemId(null);
    setSelectedTemplateKey(tpl.key);
    setItemName(tpl.name);
    setItemNameTouched(false);
    setItemCategory(tpl.category);
    setItemVerb(tpl.defaultVerb);
  };

  const resetToCustomItemForm = () => {
    setEditingItemId(null);
    setSelectedTemplateKey(undefined);
    setItemName("");
    setItemNameTouched(false);
    setItemCategory(undefined);
    setItemVerb("davanje");
    setItemNote("");
    setItemPinned(true);
    window.setTimeout(() => nameInputRef.current?.focus(), 0);
  };

  const nameIsInvalid = itemNameTouched && itemName.trim().length === 0;

  const handleItemFormSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setItemNameTouched(true);
    if (itemName.trim().length === 0) {
      nameInputRef.current?.focus();
      return;
    }

    onSaveItem({
      id: editingItemId ?? undefined,
      name: itemName.trim(),
      category: itemCategory,
      actionVerb: itemVerb,
      pediatricianNote: itemNote.trim() || undefined,
      pinned: itemPinned,
      templateKey: selectedTemplateKey,
    });
    setItemDialogOpen(false);
  };

  const attemptLogEntry = (
    item: CareItem,
    targetTimeMs: number,
    note?: string
  ) => {
    const now = Date.now();
    const lastTap = tapLockRef.current.get(item.id) ?? 0;
    if (now - lastTap < DOUBLE_TAP_LOCK_MS) {
      return;
    }
    tapLockRef.current.set(item.id, now);

    const recent = findRecentSimilarCareEntry(
      careTherapy.entries,
      item.id,
      targetTimeMs
    );
    if (recent) {
      setDuplicatePrompt({
        item,
        targetTimeMs,
        note,
        recentEntry: recent,
      });
      return;
    }

    onRecordEntry({
      item,
      recordedAt: targetTimeMs,
      note,
      idempotencyKey: generateId("care_idem"),
    });
  };

  const confirmSeparateDuplicateEntry = () => {
    if (!duplicatePrompt) return;
    const { item, targetTimeMs, note } = duplicatePrompt;
    setDuplicatePrompt(null);
    onRecordEntry({
      item,
      recordedAt: targetTimeMs,
      note,
      idempotencyKey: generateId("care_idem"),
    });
  };

  const openCustomTimeDialog = (item: CareItem) => {
    setCustomTimeItem(item);
    setCustomLogTimeValue(toDatetimeLocalValue(nowMs));
    setCustomLogNote("");
  };

  const handleSaveCustomTimeLog = (e: React.FormEvent) => {
    e.preventDefault();
    if (!customTimeItem) return;
    const recordedAt = fromDatetimeLocalValue(customLogTimeValue);
    const targetItem = customTimeItem;
    const note = customLogNote.trim() || undefined;
    setCustomTimeItem(null);
    attemptLogEntry(targetItem, recordedAt, note);
  };

  const openEditEntryDialog = (entry: CareEntry) => {
    setEditingEntry(entry);
    setEditEntryTimeValue(toDatetimeLocalValue(entry.recordedAt));
    setEditEntryNote(entry.note ?? "");
  };

  const handleSaveEditEntry = (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingEntry) return;
    const nextTime = fromDatetimeLocalValue(editEntryTimeValue);
    onUpdateEntry(editingEntry.id, {
      recordedAt: nextTime,
      note: editEntryNote.trim() || undefined,
    });
    setEditingEntry(null);
  };

  const openManageDialog = () => {
    setCaregiverDraft(careTherapy.localCaregiverName ?? "");
    setManageDialogOpen(true);
  };

  return (
    <>
      <section
        aria-label="Nega i terapija"
        data-testid="care-therapy-section"
        className="nursery-card p-5 space-y-3.5"
      >
        {activeItems.length === 0 ? (
          /* TIHI OPCIONI ULAZ KADA NEMA STAVKI */
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <h2 className="font-editorial text-lg font-semibold text-[var(--text)]">
                  Nega i terapija
                </h2>
                <span className="text-xs font-semibold px-2.5 py-0.5 rounded-full bg-[var(--surface-subtle)] text-[var(--text-muted)] border border-[var(--border)]">
                  Opciono
                </span>
              </div>
              <p className="text-sm text-[var(--text-muted)] mt-0.5 leading-relaxed">
                Privatna evidencija šta je već zabeleženo i kada — čuva se samo na
                ovom uređaju.
              </p>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              {archivedItems.length > 0 && (
                <button
                  type="button"
                  onClick={openManageDialog}
                  className="min-h-11 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text-muted)] hover:text-[var(--text)] transition-colors cursor-pointer inline-flex items-center gap-1.5"
                >
                  <Archive className="w-4 h-4" strokeWidth={1.75} aria-hidden="true" />
                  <span>Arhiva ({archivedItems.length})</span>
                </button>
              )}
              <button
                type="button"
                onClick={openAddItemDialog}
                data-testid="care-add-item-btn"
                className="min-h-11 px-4 rounded-xl bg-[var(--surface-subtle)] hover:bg-[var(--sage-soft)] border border-[var(--border)] hover:border-[var(--sage)]/40 text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer inline-flex items-center gap-1.5"
              >
                <Plus className="w-4 h-4 text-[var(--sage)]" strokeWidth={2} aria-hidden="true" />
                <span>Dodaj stavku</span>
              </button>
            </div>
          </div>
        ) : (
          /* AKTIVNE / ZAKAČENE STAVKE */
          <>
            <div className="flex flex-wrap items-start justify-between gap-2.5">
              <div className="min-w-0">
                <h2 className="font-editorial text-xl font-semibold text-[var(--text)]">
                  Nega i terapija
                </h2>
                <div className="mt-1.5 flex flex-wrap items-center gap-1.5 text-xs font-medium text-[var(--text-muted)]">
                  <span
                    data-testid="care-storage-badge"
                    className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full bg-[var(--surface-subtle)] border border-[var(--border)] text-[var(--text)] font-semibold"
                  >
                    <Smartphone
                      className="w-3.5 h-3.5 text-[var(--sage)] shrink-0"
                      strokeWidth={1.75}
                      aria-hidden="true"
                    />
                    <span>Sačuvano na ovom uređaju</span>
                  </span>
                  <span className="inline-flex items-center gap-1">
                    <Shield
                      className="w-3.5 h-3.5 text-[var(--text-muted)] shrink-0"
                      strokeWidth={1.75}
                      aria-hidden="true"
                    />
                    <span>
                      Privatno · Unosi sa drugih uređaja možda nedostaju
                    </span>
                  </span>
                </div>
              </div>

              <div className="flex items-center gap-1.5 shrink-0">
                <button
                  type="button"
                  onClick={openManageDialog}
                  data-testid="care-manage-btn"
                  className="min-h-11 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer inline-flex items-center gap-1.5"
                >
                  <Settings2
                    className="w-4 h-4 text-[var(--text-muted)]"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  <span>Upravljaj</span>
                </button>
                <button
                  type="button"
                  onClick={openAddItemDialog}
                  data-testid="care-add-item-btn"
                  className="min-h-11 px-3.5 rounded-xl bg-[var(--sage-soft)] border border-[var(--sage)]/35 text-sm font-semibold text-[var(--sage-text)] hover:opacity-95 transition-opacity cursor-pointer inline-flex items-center gap-1.5"
                >
                  <Plus className="w-4 h-4" strokeWidth={2} aria-hidden="true" />
                  <span>Dodaj stavku</span>
                </button>
              </div>
            </div>

            {pinnedItems.length === 0 ? (
              <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 flex flex-wrap items-center justify-between gap-3">
                <p className="text-sm text-[var(--text-muted)] leading-relaxed">
                  Imaš sačuvane stavke ({activeItems.length}), ali nijedna nije
                  zakačena za brz unos na ekranu Danas.
                </p>
                <button
                  type="button"
                  onClick={openManageDialog}
                  className="min-h-11 px-3.5 rounded-xl bg-[var(--surface)] border border-[var(--border)] text-sm font-semibold text-[var(--text)] cursor-pointer"
                >
                  Zakači stavku
                </button>
              </div>
            ) : (
              <div className="space-y-3">
                {pinnedItems.map((item) => {
                  const latest = getLatestEntryForItem(
                    careTherapy.entries,
                    item.id
                  );
                  const verbMeta = CARE_ACTION_LABELS[item.actionVerb];
                  return (
                    <article
                      key={item.id}
                      data-testid={`care-pinned-card-${item.id}`}
                      className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-3"
                    >
                      <div className="flex items-start justify-between gap-2.5">
                        <div className="min-w-0 space-y-1">
                          <div className="flex flex-wrap items-center gap-2">
                            <h3 className="text-base font-bold text-[var(--text)] leading-snug">
                              {item.name}
                            </h3>
                            {item.category && (
                              <span className="text-xs font-semibold px-2.5 py-0.5 rounded-full bg-[var(--surface)] border border-[var(--border)] text-[var(--text-muted)]">
                                {CARE_CATEGORY_LABELS[item.category]}
                              </span>
                            )}
                          </div>

                          <p
                            data-testid={`care-last-entry-${item.id}`}
                            className="text-sm text-[var(--text-muted)] tabular-nums"
                          >
                            {latest ? (
                              <>
                                Poslednji unos:{" "}
                                <strong className="text-[var(--text)] font-semibold">
                                  {formatCareRecordedAtSr(
                                    latest.recordedAt,
                                    nowMs
                                  )}
                                </strong>
                                {latest.loggedByName ? (
                                  <span> · {latest.loggedByName}</span>
                                ) : null}
                              </>
                            ) : (
                              <span>Nema unosa</span>
                            )}
                          </p>
                        </div>

                        <button
                          type="button"
                          onClick={() => openEditItemDialog(item)}
                          aria-label={`Izmeni stavku ${item.name}`}
                          className="w-10 h-10 rounded-xl bg-[var(--surface)] border border-[var(--border)] text-[var(--text-muted)] hover:text-[var(--text)] inline-flex items-center justify-center shrink-0 cursor-pointer"
                        >
                          <Pencil
                            className="w-4 h-4"
                            strokeWidth={1.75}
                            aria-hidden="true"
                          />
                        </button>
                      </div>

                      {item.pediatricianNote && (
                        <div className="rounded-xl bg-[var(--surface)] border border-[var(--border)] px-3 py-2 text-sm leading-relaxed">
                          <span className="block text-xs font-semibold text-[var(--text-muted)] mb-0.5">
                            Uputstvo koje si dobila od pedijatra (tvoja beleška)
                          </span>
                          <span className="text-[var(--text)]">
                            {item.pediatricianNote}
                          </span>
                        </div>
                      )}

                      <div className="flex flex-wrap items-center gap-2">
                        <button
                          type="button"
                          onClick={() => attemptLogEntry(item, Date.now())}
                          data-testid={`care-log-btn-${item.id}`}
                          className="flex-1 min-w-[10.5rem] min-h-12 px-4 py-2.5 rounded-xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-sm font-semibold transition-colors cursor-pointer inline-flex items-center justify-center gap-2 shadow-xs"
                        >
                          <span>{verbMeta.button}</span>
                        </button>

                        <button
                          type="button"
                          onClick={() => openCustomTimeDialog(item)}
                          data-testid={`care-custom-time-btn-${item.id}`}
                          className="min-h-12 px-3.5 rounded-xl bg-[var(--surface)] border border-[var(--border)] hover:border-[var(--border-strong)] text-sm font-semibold text-[var(--text)] transition-colors cursor-pointer inline-flex items-center gap-1.5"
                        >
                          <Clock
                            className="w-4 h-4 text-[var(--text-muted)]"
                            strokeWidth={1.75}
                            aria-hidden="true"
                          />
                          <span>Drugo vreme</span>
                        </button>
                      </div>

                      {latest && (
                        <div className="flex flex-wrap items-center justify-between gap-2 pt-2 border-t border-[var(--border)]/70 text-xs">
                          <button
                            type="button"
                            onClick={() => openEditEntryDialog(latest)}
                            data-testid={`care-edit-latest-btn-${item.id}`}
                            className="min-h-9 px-2.5 rounded-lg text-[var(--text-muted)] hover:text-[var(--text)] hover:bg-[var(--surface)] font-semibold inline-flex items-center gap-1.5 cursor-pointer"
                          >
                            <Pencil
                              className="w-3.5 h-3.5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                            <span>Izmeni vreme ({formatTime24(latest.recordedAt)})</span>
                          </button>

                          <button
                            type="button"
                            onClick={() => {
                              tapLockRef.current.delete(item.id);
                              onDeleteEntryWithUndo(latest);
                            }}
                            data-testid={`care-undo-latest-btn-${item.id}`}
                            className="min-h-9 px-2.5 rounded-lg text-[var(--text-muted)] hover:text-[var(--terracotta-text)] hover:bg-[var(--terracotta-soft)] font-semibold inline-flex items-center gap-1.5 cursor-pointer"
                          >
                            <RotateCcw
                              className="w-3.5 h-3.5"
                              strokeWidth={1.75}
                              aria-hidden="true"
                            />
                            <span>Poništi poslednji</span>
                          </button>
                        </div>
                      )}
                    </article>
                  );
                })}
              </div>
            )}
          </>
        )}
      </section>

      {/* DIALOG 1: DODAJ ILI IZMENI STAVKU */}
      <NurseryDialog
        open={itemDialogOpen}
        onClose={() => setItemDialogOpen(false)}
        title={editingItemId ? "Izmeni stavku nege" : "Dodaj stavku"}
      >
        <form onSubmit={handleItemFormSubmit} noValidate className="space-y-4">
          {!editingItemId && (
            <div className="space-y-2">
              <span className="block text-sm font-semibold text-[var(--text-muted)]">
                Brzi predlozi (popunjavaju samo naziv i kategoriju)
              </span>
              <div className="flex flex-wrap gap-2">
                {CARE_TEMPLATES.map((tpl) => {
                  const active = selectedTemplateKey === tpl.key;
                  const vitDExists =
                    tpl.key === "vitamin_d" && Boolean(existingVitaminD);
                  return (
                    <button
                      key={tpl.key}
                      type="button"
                      onClick={() => applyTemplateToForm(tpl.key)}
                      data-testid={`care-template-${tpl.key}`}
                      className={`min-h-11 px-3.5 py-2 rounded-xl text-sm font-semibold border transition-colors cursor-pointer text-left inline-flex items-center gap-2 ${
                        active
                          ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/50"
                          : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)] hover:border-[var(--border-strong)]"
                      }`}
                    >
                      <span>{tpl.name}</span>
                      {vitDExists && (
                        <span className="text-xs px-2 py-0.5 rounded-full bg-[var(--surface)] text-[var(--text-muted)]">
                          Već dodato
                        </span>
                      )}
                    </button>
                  );
                })}
                <button
                  type="button"
                  onClick={resetToCustomItemForm}
                  data-testid="care-template-custom"
                  className={`min-h-11 px-3.5 py-2 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                    selectedTemplateKey === undefined && !editingItemId
                      ? "bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] border-[var(--terracotta)]/40"
                      : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)] hover:border-[var(--border-strong)]"
                  }`}
                >
                  Dodaj svoju stavku
                </button>
              </div>
              <p className="text-xs text-[var(--text-muted)] leading-relaxed">
                Ništa se ne uključuje automatski — stavka se čuva tek kada
                dodirneš „Sačuvaj stavku”.
              </p>
            </div>
          )}

          <div>
            <label
              htmlFor={nameInputId}
              className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
            >
              Naziv stavke (obavezno)
            </label>
            <input
              ref={nameInputRef}
              id={nameInputId}
              type="text"
              required
              autoFocus
              value={itemName}
              aria-invalid={nameIsInvalid ? "true" : "false"}
              aria-describedby={nameIsInvalid ? nameErrorId : undefined}
              onBlur={() => setItemNameTouched(true)}
              onChange={(e) => setItemName(e.target.value)}
              placeholder="npr. Kapi za grčeve, Krema za lice"
              className="care-input w-full min-h-12 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)]"
            />
            {nameIsInvalid && (
              <p
                id={nameErrorId}
                className="mt-1.5 text-sm font-semibold text-[var(--terracotta-text)]"
              >
                Unesi naziv stavke da bi mogla da je sačuvaš.
              </p>
            )}
          </div>

          <div>
            <span className="block text-sm font-semibold text-[var(--text-muted)] mb-2">
              Kategorija (opciono)
            </span>
            <div className="flex flex-wrap gap-2">
              {CARE_CATEGORY_ORDER.map((cat) => {
                const selected = itemCategory === cat;
                return (
                  <button
                    key={cat}
                    type="button"
                    aria-pressed={selected}
                    onClick={() => {
                      const next = selected ? undefined : cat;
                      setItemCategory(next);
                      setItemVerb(defaultActionVerbForCategory(next));
                    }}
                    className={`min-h-10 px-3.5 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                      selected
                        ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)]"
                        : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)]"
                    }`}
                  >
                    {CARE_CATEGORY_LABELS[cat]}
                  </button>
                );
              })}
            </div>
          </div>

          <div>
            <span className="block text-sm font-semibold text-[var(--text-muted)] mb-2">
              Radnja na dugmetu
            </span>
            <div className="grid grid-cols-2 gap-2">
              {(["davanje", "nanosenje"] as CareActionVerb[]).map((verb) => {
                const selected = itemVerb === verb;
                return (
                  <button
                    key={verb}
                    type="button"
                    aria-pressed={selected}
                    onClick={() => setItemVerb(verb)}
                    className={`min-h-11 px-3 rounded-xl text-sm font-semibold border transition-colors cursor-pointer ${
                      selected
                        ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/45"
                        : "bg-[var(--surface-subtle)] text-[var(--text-muted)] border-[var(--border)]"
                    }`}
                  >
                    {CARE_ACTION_LABELS[verb].button}
                  </button>
                );
              })}
            </div>
          </div>

          <div>
            <label
              htmlFor={noteInputId}
              className="block text-sm font-semibold text-[var(--text-muted)] mb-1"
            >
              Uputstvo koje si dobila od pedijatra (opciono)
            </label>
            <p className="text-xs text-[var(--text-muted)] mb-1.5 leading-relaxed">
              Tvoja lična beleška — aplikacija ne daje medicinske savete, doze
              niti rasporede.
            </p>
            <textarea
              id={noteInputId}
              rows={2}
              value={itemNote}
              onChange={(e) => setItemNote(e.target.value)}
              placeholder="Opciono: zapiši sopstvenu belešku sa pregleda"
              className="w-full px-3.5 py-2.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] resize-y"
            />
          </div>

          <label className="flex items-center justify-between gap-3 py-1 cursor-pointer min-h-12">
            <div>
              <span className="block text-sm font-semibold text-[var(--text)]">
                Zakači na karticu „Danas”
              </span>
              <span className="text-xs text-[var(--text-muted)]">
                Prikazuje stavku za brz unos na početnom ekranu
              </span>
            </div>
            <input
              type="checkbox"
              checked={itemPinned}
              onChange={(e) => setItemPinned(e.target.checked)}
              className="w-5 h-5 accent-[var(--sage)] cursor-pointer shrink-0"
            />
          </label>

          <div className="flex justify-end gap-2 pt-2">
            <button
              type="button"
              onClick={() => setItemDialogOpen(false)}
              className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
            >
              Otkaži
            </button>
            <button
              type="submit"
              data-testid="care-save-item-submit"
              className="min-h-12 px-5 rounded-xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
            >
              Sačuvaj stavku
            </button>
          </div>
        </form>
      </NurseryDialog>

      {/* DIALOG 2: UPRAVLJANJE STAVKAMA I ARHIVOM */}
      <NurseryDialog
        open={manageDialogOpen}
        onClose={() => setManageDialogOpen(false)}
        title="Upravljaj stavkama nege"
      >
        <div className="space-y-5">
          {/* Opciona lokalna oznaka osobe koja beleži */}
          <div className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-3.5 space-y-2">
            <label
              htmlFor={caregiverInputId}
              className="block text-sm font-semibold text-[var(--text)]"
            >
              Ko beleži na ovom uređaju (opciono)
            </label>
            <p className="text-xs text-[var(--text-muted)] leading-relaxed">
              Ako želiš da se uz nove unose prikaže ko ih je zabeležio na ovom
              uređaju (npr. Mama ili Tata). Ostavi prazno ako ne želiš oznaku.
            </p>
            <div className="flex items-center gap-2">
              <input
                id={caregiverInputId}
                type="text"
                value={caregiverDraft}
                onChange={(e) => setCaregiverDraft(e.target.value)}
                placeholder="npr. Mama"
                className="flex-1 min-h-11 px-3 rounded-xl bg-[var(--surface)] border border-[var(--border)] text-sm text-[var(--text)]"
              />
              <button
                type="button"
                onClick={() => onUpdateLocalCaregiverName(caregiverDraft.trim())}
                className="min-h-11 px-3.5 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer shrink-0"
              >
                Sačuvaj
              </button>
            </div>
          </div>

          <div className="space-y-2.5">
            <div className="flex items-center justify-between gap-2">
              <h3 className="text-sm font-bold text-[var(--text)]">
                Aktivne stavke ({activeItems.length})
              </h3>
              <button
                type="button"
                onClick={() => {
                  setManageDialogOpen(false);
                  openAddItemDialog();
                }}
                className="text-sm font-semibold text-[var(--sage)] hover:underline cursor-pointer"
              >
                + Dodaj stavku
              </button>
            </div>

            {activeItems.length === 0 ? (
              <p className="text-sm text-[var(--text-muted)]">
                Nema aktivnih stavki.
              </p>
            ) : (
              <div className="space-y-2">
                {activeItems.map((item) => {
                  const latest = getLatestEntryForItem(
                    careTherapy.entries,
                    item.id
                  );
                  return (
                    <div
                      key={item.id}
                      data-testid={`care-manage-item-${item.id}`}
                      className="rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-3.5 space-y-2.5"
                    >
                      <div className="flex items-start justify-between gap-2">
                        <div className="min-w-0">
                          <div className="font-semibold text-base text-[var(--text)]">
                            {item.name}
                          </div>
                          <div className="text-xs text-[var(--text-muted)] mt-0.5">
                            {item.category
                              ? `${CARE_CATEGORY_LABELS[item.category]} · `
                              : ""}
                            {latest
                              ? `Poslednji unos: ${formatCareRecordedAtSr(
                                  latest.recordedAt,
                                  nowMs
                                )}`
                              : "Nema unosa"}
                          </div>
                        </div>
                      </div>

                      <div className="flex flex-wrap gap-2">
                        <button
                          type="button"
                          onClick={() => onTogglePin(item.id, !item.pinned)}
                          data-testid={`care-pin-toggle-${item.id}`}
                          className={`min-h-10 px-3 rounded-xl text-xs font-semibold border cursor-pointer inline-flex items-center gap-1.5 ${
                            item.pinned
                              ? "bg-[var(--sage-soft)] text-[var(--sage-text)] border-[var(--sage)]/40"
                              : "bg-[var(--surface)] text-[var(--text)] border-[var(--border)]"
                          }`}
                        >
                          {item.pinned ? (
                            <>
                              <PinOff className="w-3.5 h-3.5" aria-hidden="true" />
                              <span>Otkači sa Danas</span>
                            </>
                          ) : (
                            <>
                              <Pin className="w-3.5 h-3.5" aria-hidden="true" />
                              <span>Zakači na Danas</span>
                            </>
                          )}
                        </button>

                        <button
                          type="button"
                          onClick={() => openEditItemDialog(item)}
                          className="min-h-10 px-3 rounded-xl text-xs font-semibold bg-[var(--surface)] text-[var(--text)] border border-[var(--border)] cursor-pointer inline-flex items-center gap-1.5"
                        >
                          <Pencil className="w-3.5 h-3.5" aria-hidden="true" />
                          <span>Izmeni</span>
                        </button>

                        <button
                          type="button"
                          onClick={() => onSetArchived(item.id, true)}
                          data-testid={`care-archive-btn-${item.id}`}
                          className="min-h-10 px-3 rounded-xl text-xs font-semibold bg-[var(--surface)] text-[var(--text-muted)] hover:text-[var(--terracotta-text)] border border-[var(--border)] cursor-pointer inline-flex items-center gap-1.5"
                        >
                          <Archive className="w-3.5 h-3.5" aria-hidden="true" />
                          <span>Arhiviraj</span>
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </div>

          {archivedItems.length > 0 && (
            <div className="space-y-2.5 pt-3 border-t border-[var(--border)]">
              <h3 className="text-sm font-bold text-[var(--text-muted)]">
                Arhivirane stavke ({archivedItems.length})
              </h3>
              <p className="text-xs text-[var(--text-muted)] leading-relaxed">
                Arhivirane stavke su sakrivene iz brzih akcija, ali njihova
                istorija unosa ostaje sačuvana.
              </p>
              <div className="space-y-2">
                {archivedItems.map((item) => (
                  <div
                    key={item.id}
                    data-testid={`care-archived-item-${item.id}`}
                    className="rounded-2xl bg-[var(--surface-subtle)]/70 border border-[var(--border)] p-3 flex items-center justify-between gap-2"
                  >
                    <div className="min-w-0">
                      <div className="text-sm font-semibold text-[var(--text)] truncate">
                        {item.name}
                      </div>
                      {item.category && (
                        <div className="text-xs text-[var(--text-muted)]">
                          {CARE_CATEGORY_LABELS[item.category]}
                        </div>
                      )}
                    </div>
                    <button
                      type="button"
                      onClick={() => onSetArchived(item.id, false)}
                      data-testid={`care-unarchive-btn-${item.id}`}
                      className="min-h-10 px-3 rounded-xl bg-[var(--surface)] border border-[var(--border)] text-xs font-semibold text-[var(--text)] cursor-pointer inline-flex items-center gap-1.5 shrink-0"
                    >
                      <ArchiveRestore className="w-3.5 h-3.5" aria-hidden="true" />
                      <span>Vrati</span>
                    </button>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>
      </NurseryDialog>

      {/* DIALOG 3: UNOS U DRUGO VREME */}
      <NurseryDialog
        open={Boolean(customTimeItem)}
        onClose={() => setCustomTimeItem(null)}
        title={
          customTimeItem
            ? `${CARE_ACTION_LABELS[customTimeItem.actionVerb].button}: ${customTimeItem.name}`
            : "Izaberi vreme"
        }
      >
        {customTimeItem && (
          <form onSubmit={handleSaveCustomTimeLog} className="space-y-4">
            <div className="flex flex-wrap gap-1.5">
              {[
                { label: "Sada", offsetMin: 0 },
                { label: "Pre 10 min", offsetMin: 10 },
                { label: "Pre 30 min", offsetMin: 30 },
                { label: "Pre 1 sat", offsetMin: 60 },
              ].map((opt) => (
                <button
                  key={opt.label}
                  type="button"
                  onClick={() =>
                    setCustomLogTimeValue(
                      toDatetimeLocalValue(Date.now() - opt.offsetMin * 60_000)
                    )
                  }
                  className="min-h-10 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-sm font-semibold text-[var(--text)] cursor-pointer"
                >
                  {opt.label}
                </button>
              ))}
            </div>

            <div>
              <label
                htmlFor="care-custom-time-input"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Vreme unosa
              </label>
              <input
                id="care-custom-time-input"
                type="datetime-local"
                required
                value={customLogTimeValue}
                onChange={(e) => setCustomLogTimeValue(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            </div>

            <div>
              <label
                htmlFor="care-custom-note-input"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Kratka beleška uz unos (opciono)
              </label>
              <input
                id="care-custom-note-input"
                type="text"
                value={customLogNote}
                onChange={(e) => setCustomLogNote(e.target.value)}
                placeholder="npr. posle kupanja"
                className="w-full min-h-12 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)]"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setCustomTimeItem(null)}
                className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
              >
                Otkaži
              </button>
              <button
                type="submit"
                className="min-h-12 px-5 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
              >
                Sačuvaj unos
              </button>
            </div>
          </form>
        )}
      </NurseryDialog>

      {/* DIALOG 4: IZMENI VREME POSLEDNJEG UNOSA */}
      <NurseryDialog
        open={Boolean(editingEntry)}
        onClose={() => setEditingEntry(null)}
        title="Izmeni vreme unosa"
      >
        {editingEntry && (
          <form onSubmit={handleSaveEditEntry} className="space-y-4">
            <p className="text-sm text-[var(--text-muted)]">
              Stavka:{" "}
              <strong className="text-[var(--text)]">
                {editingEntry.itemNameSnapshot}
              </strong>
            </p>
            <div>
              <label
                htmlFor="care-edit-entry-time"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Vreme unosa
              </label>
              <input
                id="care-edit-entry-time"
                type="datetime-local"
                required
                value={editEntryTimeValue}
                onChange={(e) => setEditEntryTimeValue(e.target.value)}
                className="w-full min-h-12 px-3 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)] tabular-nums"
              />
            </div>

            <div>
              <label
                htmlFor="care-edit-entry-note"
                className="block text-sm font-semibold text-[var(--text-muted)] mb-1.5"
              >
                Beleška (opciono)
              </label>
              <input
                id="care-edit-entry-note"
                type="text"
                value={editEntryNote}
                onChange={(e) => setEditEntryNote(e.target.value)}
                className="w-full min-h-12 px-3.5 rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] text-base text-[var(--text)]"
              />
            </div>

            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setEditingEntry(null)}
                className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text-muted)] cursor-pointer"
              >
                Otkaži
              </button>
              <button
                type="submit"
                data-testid="care-edit-entry-submit"
                className="min-h-12 px-5 rounded-xl bg-[var(--sage)] text-[var(--on-sage)] text-sm font-semibold cursor-pointer"
              >
                Sačuvaj izmene
              </button>
            </div>
          </form>
        )}
      </NurseryDialog>

      {/* DIALOG 5: POTVRDA ODVOJENOG UNOSA KADA POSTOJI NEDAVNI SLIČAN UNOS */}
      <NurseryDialog
        open={Boolean(duplicatePrompt)}
        onClose={() => setDuplicatePrompt(null)}
        title="Već postoji nedavni unos"
      >
        {duplicatePrompt && (
          <div className="space-y-4">
            <p className="text-base leading-relaxed text-[var(--text)]">
              Za <strong>{duplicatePrompt.item.name}</strong> već postoji unos u{" "}
              <strong className="tabular-nums">
                {formatTime24(duplicatePrompt.recentEntry.recordedAt)}
              </strong>
              {duplicatePrompt.recentEntry.loggedByName
                ? ` (${duplicatePrompt.recentEntry.loggedByName})`
                : ""}
              . Da li želiš da zabeležiš još jedan odvojen unos?
            </p>
            <p className="text-sm leading-relaxed text-[var(--text-muted)] rounded-xl bg-[var(--surface-subtle)] border border-[var(--border)] p-3">
              Ova provera služi samo kao pomoć pri beleženju i nije garancija
              protiv duplog davanja. Ako nisi sigurna, proveri sa drugim
              roditeljem ili pedijatrom.
            </p>
            <div className="flex flex-wrap justify-end gap-2 pt-1">
              <button
                type="button"
                autoFocus
                onClick={() => setDuplicatePrompt(null)}
                data-testid="care-duplicate-cancel"
                className="min-h-12 px-4 rounded-xl bg-[var(--surface-subtle)] text-sm font-semibold text-[var(--text)] cursor-pointer"
              >
                Odustani
              </button>
              <button
                type="button"
                onClick={confirmSeparateDuplicateEntry}
                data-testid="care-duplicate-confirm"
                className="min-h-12 px-4 rounded-xl bg-[var(--terracotta)] hover:bg-[var(--terracotta-strong)] text-[var(--on-terracotta)] text-sm font-semibold cursor-pointer"
              >
                Sačuvaj odvojen unos
              </button>
            </div>
          </div>
        )}
      </NurseryDialog>
    </>
  );
}
