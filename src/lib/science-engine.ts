import {
  ActiveTimers,
  BabyProfile,
  BreastSide,
  CareLog,
  DiaperLog,
  FeedLog,
  SleepLog,
  TrackerLog,
  getLogTimestamp,
} from "@/types/baby";
import {
  SIDE_LABELS,
  displayBabyName,
  formatBabyAgeSr,
  formatDurationCompactSr,
  formatHoursDecimalSr,
  formatRelativeAgoSr,
  formatSrPlural,
  formatVolumeSr,
  getBabyAgeStats,
  isNurseryNightHour,
  selectSrPluralForm,
  toLocalDateKey,
} from "@/lib/serbian";

export type CalmTone = "thriving" | "calm" | "gentle" | "building";

export interface AgeBenchmarks {
  stageKey: "month1" | "bridge" | "steady";
  stageLabel: string;
  sleepTargetMinH: number;
  sleepTargetMaxH: number;
  sleepNormalMinH: number;
  sleepNormalMaxH: number;
  wakeSweetMin: number;
  wakeSweetMax: number;
  wakeWindDownMax: number;
  feedCountMin: number;
  feedCountMax: number;
  formulaMinMl: number;
  formulaMaxMl: number;
  wetDiapersTarget: number;
  dirtyDiapersTarget: number;
}

export interface ReassuranceSnapshot {
  isSparseData: boolean;
  totalLogs24h: number;
  benchmarks: AgeBenchmarks;
  careRingsBadge: string;
  hero: {
    headline: string;
    subline: string;
    tone: CalmTone;
  };
  sleep: {
    totalHours24h: number;
    totalMinutes24h: number;
    sessionsCount24h: number;
    shortNapsCount24h: number;
    progressRatio: number; // 0..1
    tone: CalmTone;
    statusTitle: string;
    reassuranceText: string;
  };
  wakeWindow: {
    isSleeping: boolean;
    minutesElapsed: number | null;
    stateLabel:
      | "Spava mirno"
      | "Budan i radoznao"
      | "Otvara se miran prozor za san"
      | "Spreman za uspavljivanje"
      | "Čeka prvi zapis sna";
    tone: CalmTone;
    progressRatio: number;
    reassuranceText: string;
  };
  feeding: {
    count24h: number;
    totalVolumeMl24h: number;
    lastFeedAt: number | null;
    lastBreastSide: BreastSide | null;
    nextSuggestedSide: BreastSide | null;
    isClusterFeeding: boolean;
    progressRatio: number;
    tone: CalmTone;
    statusTitle: string;
    reassuranceText: string;
  };
  diapers: {
    wetCount24h: number;
    dirtyCount24h: number;
    totalCount24h: number;
    progressRatio: number;
    tone: CalmTone;
    statusTitle: string;
    reassuranceText: string;
  };
  careToday: {
    vitaminDDone: boolean;
    tummyTimeCount: number;
    tummyTimeMinutes: number;
  };
}

export interface BrainMicroInsight {
  id: string;
  researcher: string;
  institution: string;
  title: string;
  body: string;
  scienceCardId: string;
  contextBadge: string;
}

export interface RadialSleepArc {
  startMinOfDay: number; // 0..1440
  endMinOfDay: number; // 0..1440
  isNight: boolean;
  isActive?: boolean;
}

export interface RadialFeedPoint {
  minOfDay: number; // 0..1440
  feedType: "breast" | "bottle";
}

export interface DayRhythmSummary {
  dateKey: string;
  dayIndex: number; // 0 = danas (spoljašnji prsten), 6 = pre 6 dana (unutrašnji)
  sleepArcs: RadialSleepArc[];
  feedPoints: RadialFeedPoint[];
  daySleepHours: number;
  nightSleepHours: number;
  totalSleepHours: number;
  feedCount: number;
  bottleVolumeMl: number;
  wetDiapers: number;
  dirtyDiapers: number;
}

export function getBenchmarksForAge(
  birthDateIso: string,
  nowMs: number
): AgeBenchmarks {
  const { weeks, months } = getBabyAgeStats(birthDateIso, nowMs);

  let stageKey: AgeBenchmarks["stageKey"] = "month1";
  let stageLabel = "1. mesec: Lepa nasumičnost";
  if (weeks >= 11 && months < 7) {
    stageKey = "bridge";
    stageLabel = "3–4. mesec: Cirkadijalni most";
  } else if (months >= 7) {
    stageKey = "steady";
    stageLabel = "8–12. mesec: Stabilan noćni ritam";
  }

  const isNewborn0to3m = weeks <= 13;
  const isInfant4to11m = weeks > 13 && months < 12;

  const sleepTargetMinH = isNewborn0to3m ? 14 : isInfant4to11m ? 12 : 11;
  const sleepTargetMaxH = isNewborn0to3m ? 17 : isInfant4to11m ? 16 : 14;
  const sleepNormalMinH = isNewborn0to3m ? 11 : isInfant4to11m ? 10 : 9;
  const sleepNormalMaxH = isNewborn0to3m ? 19 : isInfant4to11m ? 18 : 16;

  let wakeSweetMin = 35;
  let wakeSweetMax = 60;
  let wakeWindDownMax = 90;
  if (weeks > 6 && weeks <= 12) {
    wakeSweetMin = 55;
    wakeSweetMax = 85;
    wakeWindDownMax = 110;
  } else if (weeks > 12 && months < 5) {
    wakeSweetMin = 75;
    wakeSweetMax = 110;
    wakeWindDownMax = 135;
  } else if (months >= 5 && months < 8) {
    wakeSweetMin = 110;
    wakeSweetMax = 150;
    wakeWindDownMax = 180;
  } else if (months >= 8) {
    wakeSweetMin = 150;
    wakeSweetMax = 210;
    wakeWindDownMax = 240;
  }

  const feedCountMin = isNewborn0to3m ? 8 : 6;
  const feedCountMax = isNewborn0to3m ? 12 : 8;
  const formulaMinMl = isNewborn0to3m ? 710 : 750;
  const formulaMaxMl = isNewborn0to3m ? 800 : 950;
  const wetDiapersTarget = 6;
  const dirtyDiapersTarget = weeks <= 6 ? 3 : 1;

  return {
    stageKey,
    stageLabel,
    sleepTargetMinH,
    sleepTargetMaxH,
    sleepNormalMinH,
    sleepNormalMaxH,
    wakeSweetMin,
    wakeSweetMax,
    wakeWindDownMax,
    feedCountMin,
    feedCountMax,
    formulaMinMl,
    formulaMaxMl,
    wetDiapersTarget,
    dirtyDiapersTarget,
  };
}

function overlapMs(
  aStart: number,
  aEnd: number,
  bStart: number,
  bEnd: number
): number {
  const start = Math.max(aStart, bStart);
  const end = Math.min(aEnd, bEnd);
  return Math.max(0, end - start);
}

export function computeReassuranceSnapshot(
  profile: BabyProfile,
  logs: TrackerLog[],
  activeTimers: ActiveTimers,
  nowMs: number
): ReassuranceSnapshot {
  const benchmarks = getBenchmarksForAge(profile.birthDate, nowMs);
  const windowStart = nowMs - 24 * 60 * 60 * 1000;
  const todayKey = toLocalDateKey(nowMs);
  const { weeks } = getBabyAgeStats(profile.birthDate, nowMs);

  const sleepLogs = logs.filter((l): l is SleepLog => l.kind === "sleep");
  const feedLogs = logs.filter((l): l is FeedLog => l.kind === "feed");
  const diaperLogs = logs.filter((l): l is DiaperLog => l.kind === "diaper");
  const careLogs = logs.filter((l): l is CareLog => l.kind === "care");

  const recentLogsCount =
    logs.filter((l) => getLogTimestamp(l) >= windowStart).length +
    (activeTimers.sleep ? 1 : 0) +
    (activeTimers.feed ? 1 : 0);

  const isSparseData = recentLogsCount < 3;

  // --- SAN (Poslednja 24 sata) ---
  let sleepMs24h = 0;
  let sessionsCount24h = 0;
  let shortNapsCount24h = 0;

  for (const s of sleepLogs) {
    const ov = overlapMs(s.startTime, s.endTime, windowStart, nowMs);
    if (ov > 0) {
      sleepMs24h += ov;
      sessionsCount24h += 1;
      const durMin = (s.endTime - s.startTime) / 60000;
      if (durMin >= 15 && durMin <= 65) {
        shortNapsCount24h += 1;
      }
    }
  }
  if (activeTimers.sleep && activeTimers.sleep.startTime <= nowMs) {
    const ov = overlapMs(
      activeTimers.sleep.startTime,
      nowMs,
      windowStart,
      nowMs
    );
    sleepMs24h += ov;
    sessionsCount24h += 1;
  }

  const sleepMinutes24h = Math.round(sleepMs24h / 60000);
  const sleepHours24h = Math.round((sleepMinutes24h / 60) * 10) / 10;
  const sleepProgress = Math.min(1, sleepHours24h / benchmarks.sleepTargetMinH);

  let sleepTone: CalmTone = "thriving";
  let sleepTitle = "Dovoljno sna za njegov uzrast";
  let sleepText = "";

  if (isSparseData) {
    sleepTone = "building";
    sleepTitle = "Ritam sna se polako beleži";
    sleepText =
      sleepMinutes24h > 0
        ? `Za sada je spavao ${formatDurationCompactSr(sleepMinutes24h)}. Kako dan odmiče, ovde će se sklopiti potpuna slika od 24 sata.`
        : `Uobičajeno za ovaj uzrast je ${benchmarks.sleepTargetMinH}–${benchmarks.sleepTargetMaxH} sati sna u više kraćih ciklusa tokom 24 sata.`;
  } else if (
    sleepHours24h >= benchmarks.sleepTargetMinH &&
    sleepHours24h <= benchmarks.sleepTargetMaxH
  ) {
    sleepTone = "thriving";
    sleepTitle =
      weeks <= 8
        ? "Dovoljno sna za bebu od mesec dana"
        : "Odličan balans sna u poslednja 24 sata";
    sleepText = `Spavao je ${formatHoursDecimalSr(sleepHours24h)} u poslednja 24 sata. Kratki intervali spavanja su potpuno normalni u ovom uzrastu.`;
  } else if (
    sleepHours24h >= benchmarks.sleepNormalMinH &&
    sleepHours24h <= benchmarks.sleepNormalMaxH
  ) {
    sleepTone = "calm";
    sleepTitle =
      sleepHours24h > benchmarks.sleepTargetMaxH
        ? "Mirniji dan sa više odmora"
        : "Sasvim u zdravom rasponu sna";
    sleepText =
      sleepHours24h > benchmarks.sleepTargetMaxH
        ? `Spavao je ${formatHoursDecimalSr(sleepHours24h)} u poslednja 24 sata — bebe često spavaju duže pred skok u rastu.`
        : `Spavao je ${formatHoursDecimalSr(sleepHours24h)} (zdrav raspon je ${benchmarks.sleepNormalMinH}–${benchmarks.sleepNormalMaxH} sati). Sledeća mirna dremka lepo će zaokružiti dan.`;
  } else if (sleepHours24h < benchmarks.sleepNormalMinH) {
    sleepTone = "gentle";
    sleepTitle = "Nešto kraći san u protekla 24 sata";
    sleepText = `Do sada je zabeleženo ${formatHoursDecimalSr(sleepHours24h)}. Ako neka dremka nije uneta, dodaj je naknadno — ili mu ponudi mirnije uspavljivanje ranije.`;
  } else {
    sleepTone = "calm";
    sleepTitle = "Puno sna tokom intenzivnog rasta";
    sleepText = `Spavao je ${formatHoursDecimalSr(sleepHours24h)}. Dokle god se rado budi za obroke i ima dovoljno mokrih pelena, duži san prati rast.`;
  }

  // --- PROZOR BUDNOSTI ---
  const sortedSleepsByEnd = [...sleepLogs].sort(
    (a, b) => b.endTime - a.endTime
  );
  const latestSleep = sortedSleepsByEnd[0] ?? null;

  let wakeState: ReassuranceSnapshot["wakeWindow"]["stateLabel"] =
    "Čeka prvi zapis sna";
  let wakeTone: CalmTone = "building";
  let wakeMinutes: number | null = null;
  let wakeProgress = 0;
  let wakeText = `Idealno vreme budnosti za ovaj uzrast je ${benchmarks.wakeSweetMin}–${benchmarks.wakeSweetMax} minuta.`;

  if (activeTimers.sleep) {
    const sleepingMin = Math.max(
      0,
      Math.floor((nowMs - activeTimers.sleep.startTime) / 60000)
    );
    wakeMinutes = sleepingMin;
    wakeState = "Spava mirno";
    wakeTone = "thriving";
    wakeProgress = Math.min(1, sleepingMin / 90);
    wakeText =
      sleepingMin < 20
        ? `Utonuo je u san pre ${formatSrPlural(Math.max(1, sleepingMin), "minut", "minuta", "minuta")}. Na početku sna česti su blagi trzaji i grimase — to je zdrav aktivan san.`
        : `Spava već ${formatDurationCompactSr(sleepingMin)}. Pusti ga da odmara u svom ritmu — mozak upravo slaže današnje utiske.`;
  } else if (latestSleep) {
    const awakeMin = Math.max(
      0,
      Math.floor((nowMs - latestSleep.endTime) / 60000)
    );
    wakeMinutes = awakeMin;
    wakeProgress = Math.min(1, awakeMin / benchmarks.wakeSweetMax);

    if (awakeMin < benchmarks.wakeSweetMin) {
      wakeState = "Budan i radoznao";
      wakeTone = "calm";
      const remaining = benchmarks.wakeSweetMin - awakeMin;
      wakeText = `Odmoran je i budan. Idealni prozor za sledeću dremku otvara se za oko ${formatSrPlural(remaining, "minut", "minuta", "minuta")}.`;
    } else if (awakeMin <= benchmarks.wakeSweetMax) {
      wakeState = "Otvara se miran prozor za san";
      wakeTone = "thriving";
      wakeText =
        "Uskoro je idealno vreme za dremanje. Obrati pažnju na blage znake umora — kratko zevanje ili mirniji pogled.";
    } else if (awakeMin <= benchmarks.wakeWindDownMax) {
      wakeState = "Spreman za uspavljivanje";
      wakeTone = "gentle";
      wakeText = `Budan je ${formatDurationCompactSr(awakeMin)}. Mirno naručje, prigušeno svetlo ili blago ljuljuškanje pomoći će mu da lako zaspi.`;
    } else {
      wakeState = "Spreman za uspavljivanje";
      wakeTone = "gentle";
      wakeText = `Prošlo je ${formatDurationCompactSr(awakeMin)} od poslednjeg zabeleženog sna. Ako je već dremao u naručju, možeš brzo uneti tu dremku.`;
    }
  }

  // --- ISHRANA (Poslednja 24 sata) ---
  const feeds24h = feedLogs
    .filter((f) => f.startTime >= windowStart && f.startTime <= nowMs)
    .sort((a, b) => b.startTime - a.startTime);

  const feedCount24h = feeds24h.length + (activeTimers.feed ? 1 : 0);
  const totalVolumeMl24h = feeds24h.reduce(
    (sum, f) => sum + (f.volumeMl ?? 0),
    0
  );

  const sortedAllFeeds = [...feedLogs].sort(
    (a, b) => b.startTime - a.startTime
  );
  const latestFeed = sortedAllFeeds[0] ?? null;
  const lastFeedAt = activeTimers.feed
    ? activeTimers.feed.startTime
    : latestFeed?.startTime ?? null;

  const latestBreastFeed = sortedAllFeeds.find(
    (f) => f.feedType === "breast" && f.lastSide
  );
  const lastBreastSide: BreastSide | null =
    activeTimers.feed?.activeSide ?? latestBreastFeed?.lastSide ?? null;
  const nextSuggestedSide: BreastSide | null = lastBreastSide
    ? lastBreastSide === "left"
      ? "right"
      : "left"
    : null;

  const ninetyMinAgo = nowMs - 90 * 60 * 1000;
  const feedsInLast90m =
    feedLogs.filter((f) => f.startTime >= ninetyMinAgo && f.startTime <= nowMs)
      .length + (activeTimers.feed ? 1 : 0);
  const isClusterFeeding = feedsInLast90m >= 2;

  const isFormulaPrimary = profile.feedingMode === "formula";
  const targetFeedMin = isFormulaPrimary ? 6 : benchmarks.feedCountMin;
  const feedProgress =
    isFormulaPrimary && totalVolumeMl24h > 0
      ? Math.min(1, totalVolumeMl24h / benchmarks.formulaMinMl)
      : Math.min(1, feedCount24h / targetFeedMin);

  let feedTone: CalmTone = "thriving";
  let feedTitle = "Hranjenje je lepo usklađeno";
  let feedText = "";

  if (isSparseData) {
    feedTone = "building";
    feedTitle = "Beležimo današnje obroke";
    feedText =
      feedCount24h > 0
        ? `Za sada ${formatSrPlural(feedCount24h, "obrok", "obroka", "obroka")}${lastFeedAt ? ` · poslednji ${formatRelativeAgoSr(lastFeedAt, nowMs)}` : ""}.`
        : isFormulaPrimary
        ? `Za ovaj uzrast uobičajeno je 6–8 obroka (${formatVolumeSr(benchmarks.formulaMinMl, profile.volumeUnit)}–${formatVolumeSr(benchmarks.formulaMaxMl, profile.volumeUnit)}) u 24 sata.`
        : "Za bebu od mesec dana uobičajeno je 8–12 podoja u 24 sata (otprilike na svakih sat i po do tri sata).";
  } else if (isClusterFeeding) {
    feedTone = "thriving";
    feedTitle = "Češće klaster hranjenje";
    feedText = `Jeo je ${formatSrPlural(feedCount24h, "put", "puta", "puta")} u poslednja 24 sata. Češći obroci u kratkom razmaku su sasvim normalan znak rasta i traženja bliskosti.`;
  } else if (isFormulaPrimary) {
    if (
      feedCount24h >= 6 ||
      totalVolumeMl24h >= benchmarks.formulaMinMl * 0.85
    ) {
      feedTone = "thriving";
      feedTitle = "Odličan ritam obroka";
      feedText = `${formatSrPlural(feedCount24h, "obrok", "obroka", "obroka")} (${formatVolumeSr(totalVolumeMl24h, profile.volumeUnit)}) u poslednja 24 sata${lastFeedAt ? ` · poslednji ${formatRelativeAgoSr(lastFeedAt, nowMs)}` : ""}.`;
    } else {
      feedTone = "calm";
      feedTitle = "Obroci se lepo nadovezuju";
      feedText = `${formatSrPlural(feedCount24h, "obrok", "obroka", "obroka")} (${formatVolumeSr(totalVolumeMl24h, profile.volumeUnit)}) do sada. Uobičajeno je 6–8 obroka u 24 sata.`;
    }
  } else {
    if (feedCount24h >= benchmarks.feedCountMin) {
      feedTone = "thriving";
      feedTitle = "Zdrav i redovan ritam podoja";
      feedText = `${formatSrPlural(feedCount24h, "podoj", "podoja", "podoja")}${totalVolumeMl24h > 0 ? ` i ${formatVolumeSr(totalVolumeMl24h, profile.volumeUnit)} flašice` : ""} u poslednja 24 sata${nextSuggestedSide ? ` · sledeća preporučena: ${SIDE_LABELS[nextSuggestedSide]} strana` : ""}.`;
    } else {
      feedTone = "calm";
      feedTitle = "U ritmu hranjenja na zahtev";
      feedText = `${formatSrPlural(feedCount24h, "obrok", "obroka", "obroka")} u poslednja 24 sata${lastFeedAt ? ` · poslednji ${formatRelativeAgoSr(lastFeedAt, nowMs)}` : ""}.`;
    }
  }

  // --- PELENE I HIDRATACIJA (Poslednja 24 sata — AAP) ---
  const diapers24h = diaperLogs.filter(
    (d) => d.time >= windowStart && d.time <= nowMs
  );
  const wetCount24h = diapers24h.filter(
    (d) => d.diaperType === "wet" || d.diaperType === "both"
  ).length;
  const dirtyCount24h = diapers24h.filter(
    (d) => d.diaperType === "dirty" || d.diaperType === "both"
  ).length;
  const diaperProgress = Math.min(
    1,
    wetCount24h / benchmarks.wetDiapersTarget
  );

  let diaperTone: CalmTone = "thriving";
  let diaperTitle = "Hidratacija je sasvim na mestu";
  let diaperText = "";

  if (isSparseData) {
    diaperTone = "building";
    diaperTitle = "Pratimo pelene tokom dana";
    diaperText =
      diapers24h.length > 0
        ? `Za sada ${formatSrPlural(wetCount24h, "mokra pelena", "mokre pelene", "mokrih pelena")} i ${formatSrPlural(dirtyCount24h, "ukakana pelena", "ukakane pelene", "ukakanih pelena")}. Cilj u 24 sata je 5–6+ mokrih pelena.`
        : "Pet do šest ili više mokrih pelena u 24 sata je najpouzdaniji znak da beba dobija dovoljno mleka.";
  } else if (wetCount24h >= 5) {
    diaperTone = "thriving";
    diaperTitle = "Hidratacija je sasvim na mestu";
    diaperText = `${formatSrPlural(wetCount24h, "mokra pelena", "mokre pelene", "mokrih pelena")} i ${formatSrPlural(dirtyCount24h, "stolica", "stolice", "stolica")} u poslednja 24 sata — siguran dokaz da dobija dovoljno mleka.`;
  } else if (wetCount24h >= 4) {
    diaperTone = "calm";
    diaperTitle = "Dobar unos tečnosti";
    diaperText = `${formatSrPlural(wetCount24h, "mokra pelena", "mokre pelene", "mokrih pelena")} u 24 sata. Još jedna do dve mokre pelene i hidratacija je potpuno u cilju.`;
  } else {
    diaperTone = "gentle";
    diaperTitle = "Obrati pažnju na mokre pelene";
    const zabelezenaVerb = selectSrPluralForm(
      wetCount24h,
      "Zabeležena je",
      "Zabeležene su",
      "Zabeleženo je"
    );
    diaperText = `${zabelezenaVerb} ${formatSrPlural(wetCount24h, "mokra pelena", "mokre pelene", "mokrih pelena")} u 24 sata. Ako neka nije upisana, dodaj je — a ako ih je zaista manje od 4 u 24 sata, javi se pedijatru.`;
  }

  // --- DNEVNA NEGA (Vitamin D + Vreme na stomaku) ---
  const todayCare = careLogs.filter((c) => toLocalDateKey(c.time) === todayKey);
  const vitaminDDone = todayCare.some((c) => c.careType === "vitamin_d");
  const tummyLogs = todayCare.filter((c) => c.careType === "tummy_time");
  const tummyTimeCount = tummyLogs.length;
  const tummyTimeMinutes = tummyLogs.reduce(
    (s, c) => s + (c.durationMin ?? 3),
    0
  );

  // --- UKUPAN POZDRAV I KRUGOVI BRIGE ---
  const babyName = displayBabyName(profile.name);
  let heroHeadline = "Bravo mama, odlično napreduje danas";
  let heroSubline = `Dobio je sve što mu treba — dovoljno sna, toplih obroka i nežnosti. Sve ide baš kako treba.`;
  let heroTone: CalmTone = "thriving";
  let careRingsBadge = "U savršenom ritmu za 1. mesec";

  if (isSparseData) {
    heroTone = "building";
    heroHeadline = "Dan tek počinje — ritam se polako beleži";
    heroSubline = `Kako budeš beležila spavanja, podoje i pelene, ovde će te čekati topao i jasan pregled — ${babyName} će imati svoj ritam na jednom mestu.`;
    careRingsBadge = "Lepo se puni";
  } else if (activeTimers.sleep) {
    heroTone = "thriving";
    heroHeadline = `${babyName} trenutno mirno spava`;
    heroSubline = `U poslednja 24 sata spavao je ${formatHoursDecimalSr(sleepHours24h)} i imao ${formatSrPlural(wetCount24h, "mokru pelenu", "mokre pelene", "mokrih pelena")}. Mirno predahni, na pravom ste putu.`;
    careRingsBadge = "Odlično napreduje";
  } else if (
    sleepTone === "thriving" &&
    diaperTone === "thriving" &&
    feedTone === "thriving"
  ) {
    heroTone = "thriving";
    heroHeadline = "Bravo mama, odlično napreduje danas";
    heroSubline = `Spavao je ${formatHoursDecimalSr(sleepHours24h)}, jeo ${formatSrPlural(feedCount24h, "put", "puta", "puta")} i imao ${formatSrPlural(wetCount24h, "mokru pelenu", "mokre pelene", "mokrih pelena")} u poslednja 24 sata. Dobio je sve što mu treba.`;
    careRingsBadge =
      weeks <= 8 ? "U savršenom ritmu za 1. mesec" : "Odlično napreduje";
  } else if (diaperTone === "gentle") {
    heroTone = "gentle";
    heroHeadline = "Miran podsetnik za pelene i podoje";
    heroSubline =
      "Sve ostalo lepo teče — samo isprati da u 24 sata stignete do 5–6 mokrih pelena ili dopuni ako je neka promakla.";
    careRingsBadge = "Lepo se puni";
  } else {
    heroTone = "calm";
    heroHeadline = "Sve ide baš kako treba, u njegovom ritmu";
    heroSubline = `Bebe u ovom uzrastu nemaju strogu satnicu — ${formatHoursDecimalSr(sleepHours24h)} sna i ${formatSrPlural(feedCount24h, "obrok", "obroka", "obroka")} u 24 sata pokazuju da lepo napreduje.`;
    careRingsBadge = "Lepo se puni";
  }

  return {
    isSparseData,
    totalLogs24h: recentLogsCount,
    benchmarks,
    careRingsBadge,
    hero: {
      headline: heroHeadline,
      subline: heroSubline,
      tone: heroTone,
    },
    sleep: {
      totalHours24h: sleepHours24h,
      totalMinutes24h: sleepMinutes24h,
      sessionsCount24h,
      shortNapsCount24h,
      progressRatio: sleepProgress,
      tone: sleepTone,
      statusTitle: sleepTitle,
      reassuranceText: sleepText,
    },
    wakeWindow: {
      isSleeping: Boolean(activeTimers.sleep),
      minutesElapsed: wakeMinutes,
      stateLabel: wakeState,
      tone: wakeTone,
      progressRatio: wakeProgress,
      reassuranceText: wakeText,
    },
    feeding: {
      count24h: feedCount24h,
      totalVolumeMl24h,
      lastFeedAt,
      lastBreastSide,
      nextSuggestedSide,
      isClusterFeeding,
      progressRatio: feedProgress,
      tone: feedTone,
      statusTitle: feedTitle,
      reassuranceText: feedText,
    },
    diapers: {
      wetCount24h,
      dirtyCount24h,
      totalCount24h: diapers24h.length,
      progressRatio: diaperProgress,
      tone: diaperTone,
      statusTitle: diaperTitle,
      reassuranceText: diaperText,
    },
    careToday: {
      vitaminDDone,
      tummyTimeCount,
      tummyTimeMinutes,
    },
  };
}

export function getContextualBrainInsights(
  snapshot: ReassuranceSnapshot,
  nowMs: number
): BrainMicroInsight[] {
  const activeSleepInsight: BrainMicroInsight = {
    id: "twitching-sonar",
    researcher: "Dr Mark Blumberg",
    institution: "Univerzitet u Ajovi · dokumentarac „Babies”",
    contextBadge: snapshot.wakeWindow.isSleeping
      ? "Dok trenutno spava"
      : "Aktivan san",
    title: "Trzaji u snu su „sonarni signali” njegovog mozga",
    body: "Novorođenčad provode polovinu sna u aktivnom snu. Svaki sitni trzaj prsta, stopala ili osmeh šalje signal nazad u mozak i pomaže mu da nacrta unutrašnju mapu svojih mišića i zglobova.",
    scienceCardId: "blumberg",
  };

  const clusterFeedInsight: BrainMicroInsight = {
    id: "cluster-growth",
    researcher: "Dr Michelle Lampl",
    institution: "Univerzitet Emori · dokumentarac „Babies”",
    contextBadge: snapshot.feeding.isClusterFeeding
      ? "Upravo uočeno klaster hranjenje"
      : "Skokovi u rastu",
    title: "Česti podoji nisu znak da nema dovoljno mleka — beba raste",
    body: "Bebe ne rastu ravnomerno svakog dana, već u naglim skokovima. Češće traženje mleka u razmaku kraćem od sat i po prirodno pokreće signal telu da obezbedi energiju za novi skok u rastu.",
    scienceCardId: "lampl",
  };

  const shortNapsInsight: BrainMicroInsight = {
    id: "short-naps-memory",
    researcher: "Dr Rebecca Spencer",
    institution: "Univerzitet Masačusets · dokumentarac „Babies”",
    contextBadge:
      snapshot.sleep.shortNapsCount24h >= 3
        ? `${formatSrPlural(snapshot.sleep.shortNapsCount24h, "kratka dremka", "kratke dremke", "kratkih dremki")} danas`
        : "Snaga kratkih dremki",
    title: "Kratke dremke prazne mali hipokampus i čuvaju nova sećanja",
    body: "Bebino privremeno skladište uspomena je veoma malo i brzo se napuni. Česte kratke dremke pokreću vretena sna koja prebacuju tvoj glas, osmeh, miris i dodir u trajno pamćenje.",
    scienceCardId: "spencer",
  };

  const month1RandomnessInsight: BrainMicroInsight = {
    id: "beautiful-randomness",
    researcher: "Dr André Fenton i Dr Pascal Wallisch",
    institution: "Univerzitet u Njujorku (NYU) · dokumentarac „Babies”",
    contextBadge: isNurseryNightHour(nowMs)
      ? "Noćni mir"
      : "Razvoj u 1. mesecu",
    title: "Nasumično spavanje nije greška — to je biološki plan 1. meseca",
    body: "Analizom preko 6 miliona zapisa sna otkriveno je da u prvom mesecu hipotalamus i moždano stablo tek grade most. Nepravilni blokovi od 40 minuta do 3 sata su znak zdravog sazrevanja mozga.",
    scienceCardId: "fenton",
  };

  const windDownInsight: BrainMicroInsight = {
    id: "wake-window-sweet-spot",
    researcher: "Američka akademija pedijatara (AAP)",
    institution: "Smernice za novorođenčad",
    contextBadge: "Prozor budnosti",
    title: "Zašto je 35–60 minuta budnosti sasvim dovoljno",
    body: "U prvom mesecu bebin mozak obrađuje ogroman broj novih utisaka — svetlost, glasove i dodir. Kratak period budnosti sprečava premor i čini uspavljivanje blažim i mirnijim.",
    scienceCardId: "fenton",
  };

  const ordered: BrainMicroInsight[] = [];
  if (snapshot.wakeWindow.isSleeping) {
    ordered.push(activeSleepInsight);
  }
  if (snapshot.feeding.isClusterFeeding) {
    ordered.push(clusterFeedInsight);
  }
  if (snapshot.sleep.shortNapsCount24h >= 3) {
    ordered.push(shortNapsInsight);
  }
  if (
    !snapshot.wakeWindow.isSleeping &&
    (snapshot.wakeWindow.stateLabel === "Otvara se miran prozor za san" ||
      snapshot.wakeWindow.stateLabel === "Spreman za uspavljivanje")
  ) {
    ordered.push(windDownInsight);
  }

  for (const candidate of [
    month1RandomnessInsight,
    activeSleepInsight,
    shortNapsInsight,
    clusterFeedInsight,
    windDownInsight,
  ]) {
    if (!ordered.some((o) => o.id === candidate.id)) {
      ordered.push(candidate);
    }
  }
  return ordered;
}

export function buildFamilyPostcardText(
  profile: BabyProfile,
  snapshot: ReassuranceSnapshot,
  nowMs: number
): string {
  const name = displayBabyName(profile.name);
  const age = formatBabyAgeSr(profile.birthDate, nowMs);
  const sleepStr = formatDurationCompactSr(snapshot.sleep.totalMinutes24h);
  const feedWord =
    profile.feedingMode === "breastfeeding"
      ? formatSrPlural(snapshot.feeding.count24h, "podoj", "podoja", "podoja")
      : formatSrPlural(snapshot.feeding.count24h, "obrok", "obroka", "obroka");
  const volSuffix =
    snapshot.feeding.totalVolumeMl24h > 0
      ? ` (${formatVolumeSr(snapshot.feeding.totalVolumeMl24h, profile.volumeUnit)})`
      : "";
  const wetStr = formatSrPlural(
    snapshot.diapers.wetCount24h,
    "mokru pelenu",
    "mokre pelene",
    "mokrih pelena"
  );
  const dirtyStr = formatSrPlural(
    snapshot.diapers.dirtyCount24h,
    "stolicu",
    "stolice",
    "stolica"
  );

  return `Pozdrav od nas! Mali izveštaj za našeg dečaka (${name}, ${age}): u poslednja 24 sata spavao je ${sleepStr}, imao ${feedWord}${volSuffix}, ${wetStr} i ${dirtyStr}. Lepo napreduje, sit je i odmoran — šaljemo zagrljaj!`;
}

function getLocalDayStartMs(nowMs: number, daysAgo: number): number {
  const d = new Date(nowMs);
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() - daysAgo);
  return d.getTime();
}

export function computeSevenDayRhythm(
  logs: TrackerLog[],
  activeTimers: ActiveTimers,
  nowMs: number
): DayRhythmSummary[] {
  const sleepLogs = logs.filter((l): l is SleepLog => l.kind === "sleep");
  const feedLogs = logs.filter((l): l is FeedLog => l.kind === "feed");
  const diaperLogs = logs.filter((l): l is DiaperLog => l.kind === "diaper");

  const allSleepIntervals: Array<{
    start: number;
    end: number;
    isActive?: boolean;
  }> = sleepLogs.map((s) => ({ start: s.startTime, end: s.endTime }));

  if (activeTimers.sleep && activeTimers.sleep.startTime <= nowMs) {
    allSleepIntervals.push({
      start: activeTimers.sleep.startTime,
      end: nowMs,
      isActive: true,
    });
  }

  const summaries: DayRhythmSummary[] = [];

  for (let daysAgo = 0; daysAgo < 7; daysAgo++) {
    const dayStart = getLocalDayStartMs(nowMs, daysAgo);
    const dayEnd = dayStart + 24 * 60 * 60 * 1000;
    const dateKey = toLocalDateKey(dayStart);

    const morningBoundary = dayStart + (6 * 60 + 30) * 60 * 1000;
    const eveningBoundary = dayStart + 20 * 60 * 60 * 1000;

    const sleepArcs: RadialSleepArc[] = [];
    let daySleepMs = 0;
    let nightSleepMs = 0;

    for (const s of allSleepIntervals) {
      const clippedStart = Math.max(s.start, dayStart);
      const clippedEnd = Math.min(s.end, dayEnd);
      if (clippedEnd > clippedStart) {
        const startMin = (clippedStart - dayStart) / 60000;
        const endMin = (clippedEnd - dayStart) / 60000;
        const midMin = (startMin + endMin) / 2;
        const isNight = midMin < 390 || midMin >= 1200;

        sleepArcs.push({
          startMinOfDay: startMin,
          endMinOfDay: endMin,
          isNight,
          isActive: s.isActive,
        });

        daySleepMs += overlapMs(
          clippedStart,
          clippedEnd,
          morningBoundary,
          eveningBoundary
        );
        nightSleepMs +=
          overlapMs(clippedStart, clippedEnd, dayStart, morningBoundary) +
          overlapMs(clippedStart, clippedEnd, eveningBoundary, dayEnd);
      }
    }

    const dayFeeds = feedLogs.filter(
      (f) => f.startTime >= dayStart && f.startTime < dayEnd
    );
    const feedPoints: RadialFeedPoint[] = dayFeeds.map((f) => ({
      minOfDay: (f.startTime - dayStart) / 60000,
      feedType: f.feedType,
    }));

    const bottleVolumeMl = dayFeeds.reduce(
      (sum, f) => sum + (f.volumeMl ?? 0),
      0
    );

    const dayDiapers = diaperLogs.filter(
      (d) => d.time >= dayStart && d.time < dayEnd
    );
    const wetDiapers = dayDiapers.filter(
      (d) => d.diaperType === "wet" || d.diaperType === "both"
    ).length;
    const dirtyDiapers = dayDiapers.filter(
      (d) => d.diaperType === "dirty" || d.diaperType === "both"
    ).length;

    const daySleepHours = Math.round((daySleepMs / 3600000) * 10) / 10;
    const nightSleepHours = Math.round((nightSleepMs / 3600000) * 10) / 10;

    summaries.push({
      dateKey,
      dayIndex: daysAgo,
      sleepArcs,
      feedPoints,
      daySleepHours,
      nightSleepHours,
      totalSleepHours:
        Math.round(((daySleepMs + nightSleepMs) / 3600000) * 10) / 10,
      feedCount: dayFeeds.length,
      bottleVolumeMl,
      wetDiapers,
      dirtyDiapers,
    });
  }

  return summaries;
}
