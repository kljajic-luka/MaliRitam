import {
  BreastSide,
  DiaperType,
  FeedingMode,
  ResolvedTheme,
  SleepTag,
  StoolNote,
  ThemePreference,
  VolumeUnit,
} from "@/types/baby";

/**
 * Tačna srpska pluralizacija (jednina / paukal 2-4 / genitiv množine 0, 5+).
 * Primeri:
 *  - formatSrPlural(1, "sat", "sata", "sati") -> "1 sat"
 *  - formatSrPlural(3, "sat", "sata", "sati") -> "3 sata"
 *  - formatSrPlural(5, "sat", "sata", "sati") -> "5 sati"
 *  - formatSrPlural(21, "pelena", "pelene", "pelena") -> "21 pelena"
 */
export function selectSrPluralForm(
  n: number,
  one: string,
  few: string,
  many: string
): string {
  const abs = Math.abs(Math.floor(n));
  const mod100 = abs % 100;
  const mod10 = abs % 10;
  if (mod10 === 1 && mod100 !== 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

export function formatSrPlural(
  n: number,
  one: string,
  few: string,
  many: string
): string {
  return `${n} ${selectSrPluralForm(n, one, few, many)}`;
}

export function getDefaultBirthDateIso(nowMs: number = Date.now()): string {
  const d = new Date(nowMs - 28 * 24 * 60 * 60 * 1000);
  const year = d.getFullYear();
  const month = String(d.getMonth() + 1).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function toLocalDateKey(ms: number): string {
  const d = new Date(ms);
  const year = d.getFullYear();
  const month = String(d.getMonth() + 1).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function parseLocalDate(isoDate: string): Date {
  const [y, m, d] = isoDate.split("-").map(Number);
  if (!y || !m || !d) return new Date(0);
  return new Date(y, m - 1, d, 0, 0, 0, 0);
}

export function getBabyAgeStats(birthDateIso: string, nowMs: number) {
  const birth = parseLocalDate(birthDateIso);
  const diffMs = Math.max(0, nowMs - birth.getTime());
  const totalDays = Math.floor(diffMs / (24 * 60 * 60 * 1000));
  const weeks = Math.floor(totalDays / 7);
  const remDays = totalDays % 7;
  const months = Math.floor(totalDays / 30.4375);
  return { totalDays, weeks, remDays, months };
}

export function formatBabyAgeSr(birthDateIso: string, nowMs: number): string {
  const { totalDays, weeks, remDays, months } = getBabyAgeStats(
    birthDateIso,
    nowMs
  );
  if (totalDays === 0) return "Danas rođen";
  if (totalDays < 7) {
    return formatSrPlural(totalDays, "dan", "dana", "dana");
  }
  if (weeks < 12) {
    const wStr = formatSrPlural(weeks, "nedelja", "nedelje", "nedelja");
    if (remDays === 0) return wStr;
    return `${wStr} i ${formatSrPlural(remDays, "dan", "dana", "dana")}`;
  }
  const remWeeks = Math.floor((totalDays - Math.round(months * 30.4375)) / 7);
  const mStr = formatSrPlural(months, "mesec", "meseca", "meseci");
  if (remWeeks > 0) {
    return `${mStr} i ${formatSrPlural(remWeeks, "nedelja", "nedelje", "nedelja")}`;
  }
  return mStr;
}

export function formatDurationSr(totalMinutes: number): string {
  const mins = Math.max(0, Math.round(totalMinutes));
  const h = Math.floor(mins / 60);
  const m = mins % 60;
  if (h === 0) return formatSrPlural(m, "minut", "minuta", "minuta");
  const hPart = formatSrPlural(h, "sat", "sata", "sati");
  if (m === 0) return hPart;
  return `${hPart} i ${formatSrPlural(m, "minut", "minuta", "minuta")}`;
}

export function formatDurationCompactSr(totalMinutes: number): string {
  const mins = Math.max(0, Math.round(totalMinutes));
  const h = Math.floor(mins / 60);
  const m = mins % 60;
  if (h === 0) return `${m} min`;
  const hPart = formatSrPlural(h, "sat", "sata", "sati");
  if (m === 0) return hPart;
  return `${hPart} ${m} min`;
}

export function formatHoursDecimalSr(hours: number): string {
  const rounded = Math.round(hours * 10) / 10;
  if (Number.isInteger(rounded)) {
    return formatSrPlural(rounded, "sat", "sata", "sati");
  }
  return `${rounded.toFixed(1).replace(".", ",")} sati`;
}

export function formatClockTimer(totalSeconds: number): string {
  const sec = Math.max(0, Math.floor(totalSeconds));
  const h = Math.floor(sec / 3600);
  const m = Math.floor((sec % 3600) / 60);
  const s = sec % 60;
  const mm = String(m).padStart(2, "0");
  const ss = String(s).padStart(2, "0");
  if (h > 0) {
    return `${String(h).padStart(2, "0")}:${mm}:${ss}`;
  }
  return `${mm}:${ss}`;
}

export function formatTime24(ms: number): string {
  const d = new Date(ms);
  return `${String(d.getHours()).padStart(2, "0")}:${String(
    d.getMinutes()
  ).padStart(2, "0")}`;
}

export function formatRelativeAgoSr(pastMs: number, nowMs: number): string {
  const diffMin = Math.max(0, Math.round((nowMs - pastMs) / 60000));
  if (diffMin < 1) return "upravo sada";
  if (diffMin < 60) {
    return `pre ${formatSrPlural(diffMin, "minut", "minuta", "minuta")}`;
  }
  const h = Math.floor(diffMin / 60);
  const m = diffMin % 60;
  const hPart = formatSrPlural(h, "sat", "sata", "sati");
  if (m === 0) return `pre ${hPart}`;
  return `pre ${hPart} i ${m} min`;
}

const WEEKDAYS_SR = [
  "Nedelja",
  "Ponedeljak",
  "Utorak",
  "Sreda",
  "Četvrtak",
  "Petak",
  "Subota",
];

const WEEKDAYS_SHORT_SR = ["Ned", "Pon", "Uto", "Sre", "Čet", "Pet", "Sub"];

const MONTHS_GEN_SR = [
  "januara",
  "februara",
  "marta",
  "aprila",
  "maja",
  "juna",
  "jula",
  "avgusta",
  "septembra",
  "oktobra",
  "novembra",
  "decembra",
];

export function formatDayHeadingSr(dateKey: string, nowMs: number): string {
  const todayKey = toLocalDateKey(nowMs);
  const yesterdayKey = toLocalDateKey(nowMs - 24 * 60 * 60 * 1000);
  if (dateKey === todayKey) return "Danas";
  if (dateKey === yesterdayKey) return "Juče";
  const d = parseLocalDate(dateKey);
  return `${WEEKDAYS_SR[d.getDay()]}, ${d.getDate()}. ${
    MONTHS_GEN_SR[d.getMonth()]
  }`;
}

export function formatDayShortSr(dateKey: string, nowMs: number): string {
  if (dateKey === toLocalDateKey(nowMs)) return "Danas";
  const d = parseLocalDate(dateKey);
  return WEEKDAYS_SHORT_SR[d.getDay()];
}

export function formatDateShortSr(dateKey: string): string {
  const d = parseLocalDate(dateKey);
  return `${d.getDate()}.${d.getMonth() + 1}.`;
}

export function mlToOz(ml: number): number {
  return Math.round((ml / 29.5735) * 10) / 10;
}

export function ozToMl(oz: number): number {
  return Math.round(oz * 29.5735);
}

export function formatVolumeSr(ml: number, unit: VolumeUnit): string {
  if (unit === "oz") {
    return `${mlToOz(ml).toFixed(1).replace(".", ",")} oz`;
  }
  return `${Math.round(ml)} ml`;
}

export function isNurseryNightHour(nowMs: number): boolean {
  if (!nowMs) return false;
  const d = new Date(nowMs);
  const mins = d.getHours() * 60 + d.getMinutes();
  // Noćni mir: 20:00 (1200) do 06:30 (390)
  return mins >= 20 * 60 || mins < 6 * 60 + 30;
}

export function resolveTheme(
  pref: ThemePreference,
  nowMs: number
): ResolvedTheme {
  if (pref === "light") return "light";
  if (pref === "dark") return "dark";
  return isNurseryNightHour(nowMs) ? "dark" : "light";
}

export const SLEEP_TAG_LABELS: Record<SleepTag, string> = {
  crib: "Krevetac ili kolevka",
  contact: "San na grudima",
  stroller: "Kolica",
  active_twitchy: "Aktivan san (trzaji)",
};

export const SLEEP_TAG_SHORT_LABELS: Record<SleepTag, string> = {
  crib: "Krevetac",
  contact: "Na grudima",
  stroller: "Kolica",
  active_twitchy: "Aktivan san",
};

export const FEEDING_MODE_LABELS: Record<FeedingMode, string> = {
  breastfeeding: "Dojenje",
  formula: "Formula",
  combo: "Kombinovano",
};

export const SIDE_LABELS: Record<BreastSide, string> = {
  left: "Leva",
  right: "Desna",
};

export const DIAPER_LABELS: Record<DiaperType, string> = {
  wet: "Mokra pelena",
  dirty: "Ukakana pelena",
  both: "Mokra i ukakana",
};

export const STOOL_NOTE_INFO: Record<
  StoolNote,
  { label: string; reassurance: string }
> = {
  mustard: {
    label: "Senf žuta (meka)",
    reassurance:
      "Sasvim tipična i zdrava stolica kod dojenih beba — sve je u redu.",
  },
  seedy: {
    label: "Žuta sa grudvicama",
    reassurance:
      "Zrnasta tekstura je potpuno normalna za mlečnu ishranu u prvom mesecu.",
  },
  yellow_green: {
    label: "Žućkasto-zelena",
    reassurance:
      "Normalna nijansa kod bebe na adaptiranoj formuli ili u kombinovanoj ishrani.",
  },
  brown: {
    label: "Svetlosmeđa (meka)",
    reassurance:
      "Uobičajena i zdrava stolica, posebno uz adaptiranu formulu.",
  },
};

export function toDatetimeLocalValue(ms: number): string {
  const d = new Date(ms);
  const y = d.getFullYear();
  const mo = String(d.getMonth() + 1).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  const h = String(d.getHours()).padStart(2, "0");
  const mi = String(d.getMinutes()).padStart(2, "0");
  return `${y}-${mo}-${day}T${h}:${mi}`;
}

export function fromDatetimeLocalValue(val: string): number {
  const parsed = new Date(val).getTime();
  return Number.isFinite(parsed) ? parsed : Date.now();
}

export function displayBabyName(name: string): string {
  const trimmed = name.trim();
  return trimmed.length > 0 ? trimmed : "Mali dečak";
}
