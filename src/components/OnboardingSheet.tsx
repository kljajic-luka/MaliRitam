"use client";

import React, { useState } from "react";
import { Baby, Calendar, Heart, Moon, Sparkles, Sun } from "lucide-react";
import {
  BabyProfile,
  FeedingMode,
  ResolvedTheme,
  VolumeUnit,
} from "@/types/baby";
import {
  FEEDING_MODE_LABELS,
  displayBabyName,
  formatBabyAgeSr,
  toLocalDateKey,
} from "@/lib/serbian";

interface OnboardingSheetProps {
  initialProfile: BabyProfile;
  nowMs: number;
  resolvedTheme: ResolvedTheme;
  onToggleTheme: () => void;
  onComplete: (profile: BabyProfile, withSampleData: boolean) => void;
}

export function OnboardingSheet({
  initialProfile,
  nowMs,
  resolvedTheme,
  onToggleTheme,
  onComplete,
}: OnboardingSheetProps) {
  const [name, setName] = useState(initialProfile.name);
  const [birthDate, setBirthDate] = useState(initialProfile.birthDate);
  const [feedingMode, setFeedingMode] = useState<FeedingMode>(
    initialProfile.feedingMode
  );
  const [volumeUnit, setVolumeUnit] = useState<VolumeUnit>(
    initialProfile.volumeUnit
  );

  const previewName = displayBabyName(name);
  const agePreview = formatBabyAgeSr(birthDate, nowMs);
  const maxDateIso = toLocalDateKey(nowMs);

  const submit = (withSampleData: boolean) => {
    onComplete(
      {
        ...initialProfile,
        name: name.trim(),
        birthDate,
        feedingMode,
        volumeUnit,
        onboardingComplete: true,
        isSampleData: withSampleData,
      },
      withSampleData
    );
  };

  return (
    <div className="min-h-dvh flex flex-col items-center justify-center px-4 py-8 safe-top safe-bottom">
      <div className="w-full max-w-lg">
        <div className="flex items-center justify-between mb-6 gap-3">
          <div className="flex items-center gap-2.5">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              src="/apple-touch-icon.png?v=2"
              alt="Mali Ritam ikonica"
              width={44}
              height={44}
              className="w-11 h-11 rounded-2xl object-cover border border-[var(--border)] shadow-xs shrink-0"
            />
            <span className="font-editorial text-xl font-semibold tracking-tight text-[var(--text)]">
              Mali Ritam
            </span>
          </div>
          <button
            type="button"
            onClick={onToggleTheme}
            aria-label={
              resolvedTheme === "dark"
                ? "Prebaci na dnevni izgled Jutarnji lan"
                : "Prebaci na noćni izgled Noćni mir"
            }
            className="inline-flex items-center gap-2 px-4 h-11 rounded-full nursery-surface-subtle text-sm font-semibold text-[var(--text)] hover:border-[var(--border-strong)] transition-colors cursor-pointer shrink-0"
          >
            {resolvedTheme === "dark" ? (
              <>
                <Sun
                  className="w-4 h-4 text-[var(--terracotta)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Dan</span>
              </>
            ) : (
              <>
                <Moon
                  className="w-4 h-4 text-[var(--slate)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Noćni mir</span>
              </>
            )}
          </button>
        </div>

        <section className="nursery-card p-6 sm:p-8">
          <div className="flex items-start gap-3.5 mb-5">
            <div className="inline-flex items-center justify-center w-12 h-12 rounded-2xl bg-[var(--terracotta-soft)] text-[var(--terracotta)] shrink-0">
              <Heart className="w-6 h-6" strokeWidth={1.75} aria-hidden="true" />
            </div>
            <div>
              <h1 className="font-editorial text-2xl sm:text-[1.75rem] font-semibold leading-tight text-[var(--text)]">
                Dobrodošla u mirnije dane i noći
              </h1>
              <p className="mt-2 text-base leading-relaxed text-[var(--text-muted)]">
                Mali Ritam pretvara beleške o spavanju, podojima i pelenama u
                toplu, naučno proverenu potvrdu da tvoj dečak dobija baš sve što
                mu treba — bez hladnih tabela i pritiska.
              </p>
            </div>
          </div>

          <form
            className="space-y-5 mt-6"
            onSubmit={(e) => {
              e.preventDefault();
              submit(false);
            }}
          >
            <div>
              <label
                htmlFor="baby-name-input"
                className="flex items-center gap-2 text-base font-semibold text-[var(--text)] mb-2"
              >
                <Baby
                  className="w-4.5 h-4.5 text-[var(--sage)]"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                Ime bebe
              </label>
              <input
                id="baby-name-input"
                type="text"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="Mali dečak (npr. Luka, Vuk, Relja)"
                autoComplete="given-name"
                className="w-full min-h-12 px-4 py-2.5 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-[var(--text)] placeholder:text-[var(--text-muted)]/75 text-base focus:border-[var(--sage)] transition-colors"
              />
            </div>

            <div>
              <div className="flex flex-wrap items-center justify-between gap-2 mb-2">
                <label
                  htmlFor="baby-birth-input"
                  className="flex items-center gap-2 text-base font-semibold text-[var(--text)]"
                >
                  <Calendar
                    className="w-4.5 h-4.5 text-[var(--sage)]"
                    strokeWidth={1.75}
                    aria-hidden="true"
                  />
                  Datum rođenja
                </label>
                <span className="text-sm font-semibold px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)] tabular-nums">
                  Uzrast: {agePreview}
                </span>
              </div>
              <input
                id="baby-birth-input"
                type="date"
                value={birthDate}
                max={maxDateIso}
                onChange={(e) => setBirthDate(e.target.value)}
                className="w-full min-h-12 px-4 py-2.5 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] text-[var(--text)] text-base tabular-nums focus:border-[var(--sage)] transition-colors"
              />
              <p className="mt-2 text-sm leading-relaxed text-[var(--text-muted)]">
                Preporuke za san i prozore budnosti automatski rastu sa njim od
                1. do 12. meseca.
              </p>
            </div>

            <div>
              <span className="block text-base font-semibold text-[var(--text)] mb-2">
                Način hranjenja
              </span>
              <div className="grid grid-cols-2 sm:grid-cols-3 gap-2">
                {(["breastfeeding", "formula", "combo"] as FeedingMode[]).map(
                  (mode) => {
                    const active = feedingMode === mode;
                    return (
                      <button
                        key={mode}
                        type="button"
                        onClick={() => setFeedingMode(mode)}
                        aria-pressed={active}
                        className={`min-h-12 px-3 py-2.5 rounded-2xl text-sm font-semibold border transition-all cursor-pointer ${
                          mode === "combo" ? "col-span-2 sm:col-span-1" : ""
                        } ${
                          active
                            ? "bg-[var(--sage)] text-[var(--on-sage)] border-[var(--sage)] shadow-sm"
                            : "bg-[var(--surface-subtle)] text-[var(--text)] border-[var(--border)] hover:border-[var(--border-strong)]"
                        }`}
                      >
                        {FEEDING_MODE_LABELS[mode]}
                      </button>
                    );
                  }
                )}
              </div>
            </div>

            <div className="flex flex-wrap items-center justify-between gap-3 py-1">
              <div>
                <span className="block text-base font-semibold text-[var(--text)]">
                  Jedinica za flašicu
                </span>
                <span className="text-sm text-[var(--text-muted)]">
                  Možeš promeniti u svakom trenutku
                </span>
              </div>
              <div
                role="group"
                aria-label="Jedinica zapremine"
                className="inline-flex p-1 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)]"
              >
                {(["ml", "oz"] as VolumeUnit[]).map((unit) => {
                  const active = volumeUnit === unit;
                  return (
                    <button
                      key={unit}
                      type="button"
                      onClick={() => setVolumeUnit(unit)}
                      aria-pressed={active}
                      className={`min-w-14 h-11 px-3.5 rounded-xl text-sm font-semibold transition-colors cursor-pointer ${
                        active
                          ? "bg-[var(--surface)] text-[var(--text)] shadow-sm"
                          : "text-[var(--text-muted)] hover:text-[var(--text)]"
                      }`}
                    >
                      {unit}
                    </button>
                  );
                })}
              </div>
            </div>

            <div className="pt-2 space-y-3">
              <button
                type="submit"
                className="w-full min-h-14 px-5 py-3.5 rounded-2xl bg-[var(--sage)] hover:bg-[var(--sage-strong)] text-[var(--on-sage)] font-semibold text-base transition-colors cursor-pointer flex items-center justify-center gap-2 shadow-sm"
              >
                <span>Započni praćenje · {previewName}</span>
              </button>

              <button
                type="button"
                onClick={() => submit(true)}
                className="w-full min-h-14 px-5 py-3.5 rounded-2xl bg-[var(--terracotta-soft)] hover:opacity-95 text-[var(--terracotta-text)] border border-[var(--terracotta)]/25 font-semibold text-base transition-all cursor-pointer flex items-center justify-center gap-2"
              >
                <Sparkles
                  className="w-5 h-5 shrink-0"
                  strokeWidth={1.75}
                  aria-hidden="true"
                />
                <span>Istraži uz 7-dnevni primer</span>
              </button>
            </div>
          </form>

          <div className="mt-6 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 flex items-center gap-3.5">
            <div className="flex flex-col items-center gap-1 shrink-0">
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src="/apple-touch-icon.png?v=2"
                alt="Ikonica za početni ekran iPhone-a"
                width={52}
                height={52}
                className="w-13 h-13 rounded-[13px] object-cover border border-[var(--border)] shadow-xs"
              />
              <span className="text-[11px] font-semibold text-[var(--text-muted)] leading-none">
                Mali Ritam
              </span>
            </div>
            <div className="text-sm leading-relaxed text-[var(--text-muted)]">
              <strong className="text-[var(--text)] block">
                Savet za iPhone aplikaciju:
              </strong>
              U Safariju dodirni <strong>Deli</strong> →{" "}
              <strong>„Dodaj na početni ekran”</strong> (
              <em>Add to Home Screen</em>) da dobiješ ovu slatku ikonicu na
              telefonu kao pravu aplikaciju.
            </div>
          </div>

          <p className="mt-4 text-center text-sm leading-relaxed text-[var(--text-muted)]">
            Svi zapisi se čuvaju na tvom telefonu i bezbedno u porodičnom oblaku —
            uvek dostupni mami, tati i porodici bez reklama.
          </p>
        </section>
      </div>
    </div>
  );
}
