"use client";

import React, { useState } from "react";
import { Clock, Droplets, Milk, Moon, Sparkles } from "lucide-react";
import { BabyProfile } from "@/types/baby";
import {
  formatDateShortSr,
  formatDayHeadingSr,
  formatDayShortSr,
  formatHoursDecimalSr,
  formatSrPlural,
  formatVolumeSr,
  selectSrPluralForm,
} from "@/lib/serbian";
import { AgeBenchmarks, DayRhythmSummary } from "@/lib/science-engine";

interface RhythmTabProps {
  profile: BabyProfile;
  benchmarks: AgeBenchmarks;
  sevenDays: DayRhythmSummary[]; // index 0 = danas (spoljašnji), 6 = pre 6 dana (unutrašnji)
  nowMs: number;
}

const CX = 180;
const CY = 180;
const OUTER_R = 128;
const RING_STEP = 13;

function minutesToAngleRad(minOfDay: number): number {
  const deg = (minOfDay / 1440) * 360 - 90;
  return (deg * Math.PI) / 180;
}

function polarToCartesian(r: number, angleRad: number) {
  return {
    x: CX + r * Math.cos(angleRad),
    y: CY + r * Math.sin(angleRad),
  };
}

function describeArc(r: number, startMin: number, endMin: number): string {
  const clampedStart = Math.max(0, Math.min(1440, startMin));
  const clampedEnd = Math.max(clampedStart + 4, Math.min(1440, endMin));
  const span = clampedEnd - clampedStart;

  if (span >= 1435) {
    const p1 = polarToCartesian(r, minutesToAngleRad(0));
    const p2 = polarToCartesian(r, minutesToAngleRad(720));
    return `M ${p1.x.toFixed(2)} ${p1.y.toFixed(2)} A ${r} ${r} 0 1 1 ${p2.x.toFixed(2)} ${p2.y.toFixed(2)} A ${r} ${r} 0 1 1 ${p1.x.toFixed(2)} ${p1.y.toFixed(2)}`;
  }

  const startAngle = minutesToAngleRad(clampedStart);
  const endAngle = minutesToAngleRad(clampedEnd);
  const start = polarToCartesian(r, startAngle);
  const end = polarToCartesian(r, endAngle);
  const largeArc = span > 720 ? 1 : 0;

  return `M ${start.x.toFixed(2)} ${start.y.toFixed(2)} A ${r} ${r} 0 ${largeArc} 1 ${end.x.toFixed(2)} ${end.y.toFixed(2)}`;
}

function describeSectorPath(
  outerR: number,
  innerR: number,
  startMin: number,
  endMin: number
): string {
  const startRad = minutesToAngleRad(startMin);
  const endRad = minutesToAngleRad(endMin);
  const p1 = polarToCartesian(outerR, startRad);
  const p2 = polarToCartesian(outerR, endRad);
  const p3 = polarToCartesian(innerR, endRad);
  const p4 = polarToCartesian(innerR, startRad);
  const diff = (endMin - startMin + 1440) % 1440;
  const largeArc = diff > 720 ? 1 : 0;
  return [
    `M ${p1.x.toFixed(2)} ${p1.y.toFixed(2)}`,
    `A ${outerR} ${outerR} 0 ${largeArc} 1 ${p2.x.toFixed(2)} ${p2.y.toFixed(2)}`,
    `L ${p3.x.toFixed(2)} ${p3.y.toFixed(2)}`,
    `A ${innerR} ${innerR} 0 ${largeArc} 0 ${p4.x.toFixed(2)} ${p4.y.toFixed(2)}`,
    "Z",
  ].join(" ");
}

export function RhythmTab({
  profile,
  benchmarks,
  sevenDays,
  nowMs,
}: RhythmTabProps) {
  const [selectedDayIdx, setSelectedDayIdx] = useState<number>(0);

  const selectedDay = sevenDays[selectedDayIdx] ?? sevenDays[0];
  const chronoDays = [...sevenDays].reverse();

  const nowDate = new Date(nowMs);
  const nowMinOfDay = nowDate.getHours() * 60 + nowDate.getMinutes();
  const nowAngle = minutesToAngleRad(nowMinOfDay);
  const needleInner = polarToCartesian(OUTER_R - RING_STEP * 6 - 6, nowAngle);
  const needleOuter = polarToCartesian(OUTER_R + 10, nowAngle);

  const innerMostR = OUTER_R - RING_STEP * 6;
  const nightWedgePath = describeSectorPath(
    OUTER_R + 8,
    innerMostR - 6,
    20 * 60,
    6 * 60 + 30
  );

  const hourMarks = [0, 3, 6, 9, 12, 15, 18, 21];

  const daysWithSleep = sevenDays.filter((d) => d.totalSleepHours > 0);
  const totalWeekSleepAvg =
    daysWithSleep.length > 0
      ? daysWithSleep.reduce((s, d) => s + d.totalSleepHours, 0) /
        daysWithSleep.length
      : 0;

  const hasAnyLogs = sevenDays.some(
    (d) => d.totalSleepHours > 0 || d.feedCount > 0 || d.wetDiapers > 0
  );

  const maxSleepAxis = 20;
  const maxFeedAxis = Math.max(14, ...chronoDays.map((d) => d.feedCount + 2));
  const maxDiaperAxis = Math.max(
    12,
    ...chronoDays.map((d) => d.wetDiapers + d.dirtyDiapers + 2)
  );

  const stages = [
    {
      key: "month1" as const,
      title: "1. mesec",
      subtitle: "Lepa nasumičnost",
      desc: "Kratki ciklusi sna raspoređeni po celom krugu od 24 sata.",
    },
    {
      key: "bridge" as const,
      title: "3–4. mesec",
      subtitle: "Cirkadijalni most",
      desc: "Hipotalamus i moždano stablo se povezuju; noć postaje duža.",
    },
    {
      key: "steady" as const,
      title: "8–12. mesec",
      subtitle: "Stabilan noćni ritam",
      desc: "Jasni blokovi noćnog sna i 2 predvidive dnevne dremke.",
    },
  ];

  return (
    <div className="space-y-4">
      {/* 1. 24-ČASOVNI SAT RITMA (DR ANDRÉ FENTON, UNIVERZITET U NJUJORKU) */}
      <section className="nursery-card p-5 sm:p-6">
        <div className="flex items-start justify-between gap-3 mb-3">
          <div>
            <h1 className="font-editorial text-2xl font-semibold text-[var(--text)]">
              24-časovni sat ritma
            </h1>
            <p className="mt-1.5 text-base text-[var(--text-muted)] leading-relaxed">
              Spoljašnji prsten prikazuje današnji dan, a unutrašnji prethodnih
              6 dana — baš kao u studiji dr Andréa Fentona o snu novorođenčadi.
            </p>
          </div>
          <span className="inline-flex items-center justify-center w-11 h-11 rounded-2xl bg-[var(--slate-soft)] text-[var(--slate)] shrink-0">
            <Clock className="w-5 h-5" strokeWidth={1.75} aria-hidden="true" />
          </span>
        </div>

        {/* SVG Radial Clock */}
        <div className="flex flex-col items-center">
          <div className="w-full max-w-[350px] aspect-square relative">
            <svg
              viewBox="0 0 360 360"
              className="w-full h-full select-none"
              role="img"
              aria-label="Kružni 24-časovni prikaz sna i hranjenja u poslednjih 7 dana"
            >
              {/* Noćni deo dana (20:00 – 06:30) */}
              <path
                d={nightWedgePath}
                fill="var(--slate-soft)"
                opacity="0.72"
              />

              {/* Oznake sati */}
              {hourMarks.map((hr) => {
                const rad = minutesToAngleRad(hr * 60);
                const pIn = polarToCartesian(innerMostR - 6, rad);
                const pOut = polarToCartesian(OUTER_R + 8, rad);
                const pLbl = polarToCartesian(OUTER_R + 26, rad);
                return (
                  <g key={hr}>
                    <line
                      x1={pIn.x}
                      y1={pIn.y}
                      x2={pOut.x}
                      y2={pOut.y}
                      stroke="var(--border)"
                      strokeWidth="1"
                      strokeDasharray={hr % 6 === 0 ? undefined : "2 3"}
                    />
                    <text
                      x={pLbl.x}
                      y={pLbl.y}
                      textAnchor="middle"
                      dominantBaseline="central"
                      fill="var(--text-muted)"
                      fontSize="13.5"
                      fontWeight={hr % 6 === 0 ? "700" : "600"}
                      className="tabular-nums"
                    >
                      {String(hr).padStart(2, "0")}
                    </text>
                  </g>
                );
              })}

              {/* 7 koncentričnih prstenova za 7 dana */}
              {sevenDays.map((day, idx) => {
                const r = OUTER_R - idx * RING_STEP;
                const isSelected = idx === selectedDayIdx;
                const dimOpacity = isSelected ? 1 : 0.48;

                return (
                  <g
                    key={day.dateKey}
                    style={{
                      opacity: dimOpacity,
                      transition: "opacity 200ms ease",
                    }}
                    className="cursor-pointer"
                    onClick={() => setSelectedDayIdx(idx)}
                  >
                    <circle
                      cx={CX}
                      cy={CY}
                      r={r}
                      fill="none"
                      stroke="var(--border)"
                      strokeWidth={isSelected ? 7.5 : 5.5}
                      opacity={isSelected ? 0.85 : 0.45}
                    />

                    {day.sleepArcs.map((arc, aIdx) => (
                      <path
                        key={aIdx}
                        d={describeArc(r, arc.startMinOfDay, arc.endMinOfDay)}
                        fill="none"
                        stroke={arc.isNight ? "var(--slate)" : "var(--sage)"}
                        strokeWidth={isSelected ? 8.5 : 6.2}
                        strokeLinecap="round"
                      />
                    ))}

                    {day.feedPoints.map((fp, fIdx) => {
                      const pt = polarToCartesian(
                        r,
                        minutesToAngleRad(fp.minOfDay)
                      );
                      return (
                        <circle
                          key={fIdx}
                          cx={pt.x}
                          cy={pt.y}
                          r={isSelected ? 3.9 : 2.9}
                          fill="var(--terracotta)"
                          stroke="var(--surface)"
                          strokeWidth="1.25"
                        />
                      );
                    })}
                  </g>
                );
              })}

              {/* Kazaljka trenutnog vremena */}
              <line
                x1={needleInner.x}
                y1={needleInner.y}
                x2={needleOuter.x}
                y2={needleOuter.y}
                stroke="var(--terracotta)"
                strokeWidth="1.75"
                strokeDasharray="3 3"
                opacity="0.9"
              />
              <circle
                cx={needleOuter.x}
                cy={needleOuter.y}
                r="3.5"
                fill="var(--terracotta)"
              />

              {/* Središnji pregled izabranog dana */}
              <text
                x={CX}
                y={CY - 14}
                textAnchor="middle"
                fill="var(--text-muted)"
                fontSize="12"
                fontWeight="600"
              >
                {formatDayShortSr(selectedDay.dateKey, nowMs)}
              </text>
              <text
                x={CX}
                y={CY + 6}
                textAnchor="middle"
                fill="var(--text)"
                fontSize="15.5"
                fontWeight="700"
                className="tabular-nums"
              >
                {selectedDay.totalSleepHours.toFixed(1).replace(".", ",")}
              </text>
              <text
                x={CX}
                y={CY + 22}
                textAnchor="middle"
                fill="var(--text-muted)"
                fontSize="11.5"
                fontWeight="600"
              >
                {Number.isInteger(selectedDay.totalSleepHours)
                  ? `${selectSrPluralForm(selectedDay.totalSleepHours, "sat", "sata", "sati")} sna`
                  : "sati sna"}
              </text>
            </svg>
          </div>

          {/* Legenda (14px čitljiva slova) */}
          <div className="flex flex-wrap items-center justify-center gap-x-4 gap-y-2 mt-2 text-sm text-[var(--text-muted)]">
            <span className="inline-flex items-center gap-2">
              <span
                className="w-3.5 h-2.5 rounded-full bg-[var(--sage)]"
                aria-hidden="true"
              />
              <span>Dnevni san</span>
            </span>
            <span className="inline-flex items-center gap-2">
              <span
                className="w-3.5 h-2.5 rounded-full bg-[var(--slate)]"
                aria-hidden="true"
              />
              <span>Noćni san</span>
            </span>
            <span className="inline-flex items-center gap-2">
              <span
                className="w-3 h-3 rounded-full bg-[var(--terracotta)]"
                aria-hidden="true"
              />
              <span>Hranjenje</span>
            </span>
            <span className="inline-flex items-center gap-2">
              <span
                className="w-3.5 h-3 rounded-sm bg-[var(--slate-soft)] border border-[var(--border)]"
                aria-hidden="true"
              />
              <span>Noć (20:00–06:30)</span>
            </span>
          </div>

          {/* Biranje dana za pregled (bez preklapanja na 375px/390px) */}
          <div
            className="flex flex-wrap justify-center gap-2 w-full mt-4"
            role="tablist"
            aria-label="Izaberi dan na kružnom satu"
          >
            {sevenDays.map((d, idx) => {
              const active = idx === selectedDayIdx;
              return (
                <button
                  key={d.dateKey}
                  type="button"
                  role="tab"
                  aria-selected={active}
                  onClick={() => setSelectedDayIdx(idx)}
                  className={`min-h-11 px-3 py-1.5 rounded-xl text-sm font-semibold transition-colors cursor-pointer inline-flex items-center gap-1.5 ${
                    active
                      ? "bg-[var(--sage)] text-[var(--on-sage)]"
                      : "bg-[var(--surface-subtle)] text-[var(--text-muted)] hover:text-[var(--text)]"
                  }`}
                >
                  <span>{formatDayShortSr(d.dateKey, nowMs)}</span>
                  <span className="opacity-85 tabular-nums">
                    {formatDateShortSr(d.dateKey)}
                  </span>
                </button>
              );
            })}
          </div>

          {/* Detaljan ispis za izabrani dan */}
          <div className="w-full mt-3 rounded-2xl bg-[var(--surface-subtle)] border border-[var(--border)] p-4 space-y-2">
            <div className="text-base font-semibold text-[var(--text)]">
              {formatDayHeadingSr(selectedDay.dateKey, nowMs)}
            </div>
            <div className="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-sm text-[var(--text-muted)] tabular-nums">
              <span>
                San:{" "}
                <strong className="text-[var(--text)]">
                  {formatHoursDecimalSr(selectedDay.totalSleepHours)}
                </strong>
              </span>
              <span>
                Ishrana:{" "}
                <strong className="text-[var(--text)]">
                  {formatSrPlural(
                    selectedDay.feedCount,
                    "obrok",
                    "obroka",
                    "obroka"
                  )}
                </strong>
              </span>
              <span>
                Pelene:{" "}
                <strong className="text-[var(--text)]">
                  {formatSrPlural(
                    selectedDay.wetDiapers,
                    "mokra",
                    "mokre",
                    "mokrih"
                  )}
                  ,{" "}
                  {formatSrPlural(
                    selectedDay.dirtyDiapers,
                    "ukakana",
                    "ukakane",
                    "ukakanih"
                  )}
                </strong>
              </span>
            </div>
          </div>
        </div>

        {/* Razvojna linija ritma sna */}
        <div className="mt-5 pt-5 border-t border-[var(--border)] space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h2 className="font-semibold text-base text-[var(--text)] flex items-center gap-2">
              <Sparkles
                className="w-4.5 h-4.5 text-[var(--sage)]"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Razvojna faza ritma sna</span>
            </h2>
            <span className="text-sm font-semibold px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)]">
              Sada ste ovde
            </span>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-2.5">
            {stages.map((st) => {
              const isCurrent = st.key === benchmarks.stageKey;
              return (
                <div
                  key={st.key}
                  className={`rounded-2xl p-3.5 border transition-colors ${
                    isCurrent
                      ? "bg-[var(--sage-soft)] border-[var(--sage)]/45"
                      : "bg-[var(--surface-subtle)] border-[var(--border)] opacity-80"
                  }`}
                >
                  <div className="flex items-center justify-between gap-1">
                    <span
                      className={`text-sm font-bold ${
                        isCurrent
                          ? "text-[var(--sage-text)]"
                          : "text-[var(--text-muted)]"
                      }`}
                    >
                      {st.title}
                    </span>
                    {isCurrent && (
                      <span
                        className="w-2.5 h-2.5 rounded-full bg-[var(--sage)]"
                        aria-hidden="true"
                      />
                    )}
                  </div>
                  <div className="text-base font-semibold text-[var(--text)] mt-0.5">
                    {st.subtitle}
                  </div>
                  <p className="text-sm text-[var(--text-muted)] mt-1 leading-relaxed">
                    {st.desc}
                  </p>
                </div>
              );
            })}
          </div>
        </div>
      </section>

      {/* 2. 7-DNEVNI GRAFIKONI */}
      {/* A. Ukupan san po danima */}
      <section className="nursery-card p-5 space-y-3.5">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-start gap-2">
              <Moon
                className="w-5 h-5 text-[var(--slate)] shrink-0 mt-1"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Ukupan san po danima</span>
            </h2>
            <p className="text-sm text-[var(--text-muted)] mt-1 leading-relaxed">
              Zelena traka u pozadini označava zdrav cilj (
              {benchmarks.sleepTargetMinH}–{benchmarks.sleepTargetMaxH} sati) za
              njegov uzrast.
            </p>
          </div>
          {hasAnyLogs && (
            <span className="text-sm font-semibold px-3 py-1 rounded-full bg-[var(--sage-soft)] text-[var(--sage-text)] tabular-nums shrink-0">
              Prosek {formatHoursDecimalSr(totalWeekSleepAvg)}
            </span>
          )}
        </div>

        <div className="relative h-48 pt-6 pb-7 px-1">
          <div
            aria-hidden="true"
            className="absolute left-0 right-0 rounded-xl bg-[var(--sage-soft)]/80 border-y border-[var(--sage)]/25 pointer-events-none"
            style={{
              bottom: `${28 + (benchmarks.sleepTargetMinH / maxSleepAxis) * 124}px`,
              height: `${((benchmarks.sleepTargetMaxH - benchmarks.sleepTargetMinH) / maxSleepAxis) * 124}px`,
            }}
          />

          <div className="relative z-10 h-full grid grid-cols-7 gap-1.5 items-end">
            {chronoDays.map((d) => {
              const nightH = Math.min(
                124,
                (d.nightSleepHours / maxSleepAxis) * 124
              );
              const dayH = Math.min(
                124 - nightH,
                (d.daySleepHours / maxSleepAxis) * 124
              );
              const isSelected = d.dateKey === selectedDay.dateKey;

              return (
                <button
                  key={d.dateKey}
                  type="button"
                  onClick={() => setSelectedDayIdx(d.dayIndex)}
                  aria-label={`${formatDayHeadingSr(d.dateKey, nowMs)}: ${formatHoursDecimalSr(d.totalSleepHours)} sna`}
                  className="flex flex-col items-center justify-end h-full gap-1.5 cursor-pointer"
                >
                  <span className="text-sm font-semibold text-[var(--text-muted)] tabular-nums leading-none">
                    {d.totalSleepHours > 0
                      ? Math.round(d.totalSleepHours)
                      : "—"}
                  </span>
                  <div
                    className={`w-full max-w-8 rounded-lg overflow-hidden flex flex-col justify-end transition-transform ${
                      isSelected
                        ? "ring-2 ring-[var(--sage)] ring-offset-2 ring-offset-[var(--surface)]"
                        : ""
                    }`}
                    style={{ height: `${Math.max(4, nightH + dayH)}px` }}
                  >
                    <div
                      style={{ height: `${dayH}px` }}
                      className="w-full bg-[var(--sage)]"
                    />
                    <div
                      style={{ height: `${nightH}px` }}
                      className="w-full bg-[var(--slate)]"
                    />
                  </div>
                  <span className="text-sm font-medium text-[var(--text-muted)] leading-none">
                    {formatDayShortSr(d.dateKey, nowMs).slice(0, 3)}
                  </span>
                </button>
              );
            })}
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2 text-sm text-[var(--text-muted)] pt-2 border-t border-[var(--border)]/60">
          <div className="flex flex-wrap items-center gap-3.5">
            <span className="inline-flex items-center gap-1.5">
              <span
                className="w-3 h-3 rounded-sm bg-[var(--sage)]"
                aria-hidden="true"
              />
              <span>Dan: {formatHoursDecimalSr(selectedDay.daySleepHours)}</span>
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span
                className="w-3 h-3 rounded-sm bg-[var(--slate)]"
                aria-hidden="true"
              />
              <span>
                Noć: {formatHoursDecimalSr(selectedDay.nightSleepHours)}
              </span>
            </span>
          </div>
          <span className="font-semibold text-[var(--text)]">
            {formatDayHeadingSr(selectedDay.dateKey, nowMs)}
          </span>
        </div>
      </section>

      {/* B. Hranjenja po danima */}
      <section className="nursery-card p-5 space-y-3.5">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-start gap-2">
              <Milk
                className="w-5 h-5 text-[var(--terracotta)] shrink-0 mt-1"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Hranjenja po danima</span>
            </h2>
            <p className="text-sm text-[var(--text-muted)] mt-1 leading-relaxed">
              {profile.feedingMode === "formula"
                ? "Uobičajen raspon za 24 sata: 6–8 obroka."
                : `Uobičajen raspon za 24 sata: ${benchmarks.feedCountMin}–${benchmarks.feedCountMax} podoja.`}
            </p>
          </div>
          {selectedDay.bottleVolumeMl > 0 && (
            <span className="text-sm font-semibold px-3 py-1 rounded-full bg-[var(--terracotta-soft)] text-[var(--terracotta-text)] tabular-nums shrink-0">
              {formatVolumeSr(selectedDay.bottleVolumeMl, profile.volumeUnit)}
            </span>
          )}
        </div>

        <div className="relative h-44 pt-6 pb-7 px-1">
          <div
            aria-hidden="true"
            className="absolute left-0 right-0 rounded-xl bg-[var(--terracotta-soft)]/70 border-y border-[var(--terracotta)]/25 pointer-events-none"
            style={{
              bottom: `${28 + ((profile.feedingMode === "formula" ? 6 : benchmarks.feedCountMin) / maxFeedAxis) * 108}px`,
              height: `${(((profile.feedingMode === "formula" ? 8 : benchmarks.feedCountMax) - (profile.feedingMode === "formula" ? 6 : benchmarks.feedCountMin)) / maxFeedAxis) * 108}px`,
            }}
          />

          <div className="relative z-10 h-full grid grid-cols-7 gap-1.5 items-end">
            {chronoDays.map((d) => {
              const barH = Math.max(4, (d.feedCount / maxFeedAxis) * 108);
              const isSelected = d.dateKey === selectedDay.dateKey;
              return (
                <button
                  key={d.dateKey}
                  type="button"
                  onClick={() => setSelectedDayIdx(d.dayIndex)}
                  aria-label={`${formatDayHeadingSr(d.dateKey, nowMs)}: ${formatSrPlural(d.feedCount, "obrok", "obroka", "obroka")}`}
                  className="flex flex-col items-center justify-end h-full gap-1.5 cursor-pointer"
                >
                  <span className="text-sm font-semibold text-[var(--text-muted)] tabular-nums leading-none">
                    {d.feedCount > 0 ? d.feedCount : "—"}
                  </span>
                  <div
                    className={`w-full max-w-8 rounded-lg bg-[var(--terracotta)] transition-all ${
                      isSelected
                        ? "ring-2 ring-[var(--terracotta)] ring-offset-2 ring-offset-[var(--surface)]"
                        : "opacity-85"
                    }`}
                    style={{ height: `${barH}px` }}
                  />
                  <span className="text-sm font-medium text-[var(--text-muted)] leading-none">
                    {formatDayShortSr(d.dateKey, nowMs).slice(0, 3)}
                  </span>
                </button>
              );
            })}
          </div>
        </div>
      </section>

      {/* C. Pelene i hidratacija po danima */}
      <section className="nursery-card p-5 space-y-3.5">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h2 className="font-editorial text-xl font-semibold text-[var(--text)] flex items-start gap-2">
              <Droplets
                className="w-5 h-5 text-[var(--sage)] shrink-0 mt-1"
                strokeWidth={1.75}
                aria-hidden="true"
              />
              <span>Pelene i hidratacija po danima</span>
            </h2>
            <p className="text-sm text-[var(--text-muted)] mt-1 leading-relaxed">
              Pedijatrijska smernica za dobru hidrataciju: 5–6 ili više mokrih
              pelena dnevno.
            </p>
          </div>
          <span className="text-sm font-semibold text-[var(--sage-text)] bg-[var(--sage-soft)] px-3 py-1 rounded-full tabular-nums shrink-0">
            {formatSrPlural(
              selectedDay.wetDiapers,
              "mokra",
              "mokre",
              "mokrih"
            )}
          </span>
        </div>

        <div className="relative h-44 pt-6 pb-7 px-1">
          <div
            aria-hidden="true"
            className="absolute left-0 right-0 border-t border-dashed border-[var(--sage)]/70 pointer-events-none"
            style={{
              bottom: `${28 + (6 / maxDiaperAxis) * 108}px`,
            }}
          />

          <div className="relative z-10 h-full grid grid-cols-7 gap-1.5 items-end">
            {chronoDays.map((d) => {
              const wetH = (d.wetDiapers / maxDiaperAxis) * 108;
              const dirtyH = (d.dirtyDiapers / maxDiaperAxis) * 108;
              const isSelected = d.dateKey === selectedDay.dateKey;
              return (
                <button
                  key={d.dateKey}
                  type="button"
                  onClick={() => setSelectedDayIdx(d.dayIndex)}
                  aria-label={`${formatDayHeadingSr(d.dateKey, nowMs)}: ${formatSrPlural(d.wetDiapers, "mokra pelena", "mokre pelene", "mokrih pelena")} i ${formatSrPlural(d.dirtyDiapers, "ukakana pelena", "ukakane pelene", "ukakanih pelena")}`}
                  className="flex flex-col items-center justify-end h-full gap-1.5 cursor-pointer"
                >
                  <span className="text-sm font-semibold text-[var(--text-muted)] tabular-nums leading-none">
                    {d.wetDiapers + d.dirtyDiapers > 0
                      ? d.wetDiapers + d.dirtyDiapers
                      : "—"}
                  </span>
                  <div
                    className={`w-full max-w-8 rounded-lg overflow-hidden flex flex-col justify-end ${
                      isSelected
                        ? "ring-2 ring-[var(--sage)] ring-offset-2 ring-offset-[var(--surface)]"
                        : ""
                    }`}
                    style={{ height: `${Math.max(4, wetH + dirtyH)}px` }}
                  >
                    <div
                      style={{ height: `${dirtyH}px` }}
                      className="w-full bg-[var(--terracotta)]/85"
                    />
                    <div
                      style={{ height: `${wetH}px` }}
                      className="w-full bg-[var(--sage)]"
                    />
                  </div>
                  <span className="text-sm font-medium text-[var(--text-muted)] leading-none">
                    {formatDayShortSr(d.dateKey, nowMs).slice(0, 3)}
                  </span>
                </button>
              );
            })}
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-2 text-sm text-[var(--text-muted)] pt-2 border-t border-[var(--border)]/60">
          <div className="flex items-center gap-4">
            <span className="inline-flex items-center gap-1.5">
              <span
                className="w-3 h-3 rounded-sm bg-[var(--sage)]"
                aria-hidden="true"
              />
              <span>Mokre ({selectedDay.wetDiapers})</span>
            </span>
            <span className="inline-flex items-center gap-1.5">
              <span
                className="w-3 h-3 rounded-sm bg-[var(--terracotta)]/85"
                aria-hidden="true"
              />
              <span>Ukakane ({selectedDay.dirtyDiapers})</span>
            </span>
          </div>
          <span className="inline-flex items-center gap-1.5 text-[var(--sage-text)] font-medium">
            <span
              className="w-4 border-t border-dashed border-[var(--sage)]"
              aria-hidden="true"
            />
            <span>Cilj: 6+ mokrih</span>
          </span>
        </div>
      </section>
    </div>
  );
}
