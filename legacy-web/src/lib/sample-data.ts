import {
  BabyProfile,
  BreastSide,
  CareLog,
  DiaperLog,
  FeedLog,
  SleepLog,
  SleepTag,
  StoolNote,
  TrackerLog,
  getLogTimestamp,
} from "@/types/baby";

// Deterministic pseudo-random generator so sample data is rich, organic, and consistent
function mulberry32(seed: number) {
  let a = seed;
  return function () {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function generateSevenDaySampleLogs(
  profile: BabyProfile,
  nowMs: number = Date.now()
): TrackerLog[] {
  const rand = mulberry32(20260417);
  const logs: TrackerLog[] = [];
  let counter = 1;
  const nextId = (prefix: string) => `demo_${prefix}_${counter++}`;

  const minute = 60 * 1000;
  const hour = 60 * minute;
  const startOfWindow = nowMs - 7 * 24 * hour;

  // Walk forward chronologically from 7 days ago up to 34 minutes before now,
  // creating authentic 1-month-old NYU-style scattered bouts of 40–175 min sleep
  // separated by 35–65 min wake windows (with shorter evening wake/cluster windows!).
  let cursor = startOfWindow;
  let nextSide: BreastSide = "left";
  const lastWakeTarget = nowMs - 34 * minute;

  const sleepTagsPool: SleepTag[] = [
    "crib",
    "contact",
    "stroller",
    "active_twitchy",
  ];

  let prevFeedAt = startOfWindow - 2 * hour;

  while (cursor < lastWakeTarget - 45 * minute) {
    const d = new Date(cursor);
    const h = d.getHours();
    const isNight = h >= 21 || h < 6;
    const isEveningCluster = h >= 18 && h < 21;

    // Sleep duration: 1-month-old stretches are 45–175 min (slightly longer at night, shorter naps in evening)
    const minSleep = isNight ? 85 : isEveningCluster ? 38 : 48;
    const maxSleep = isNight ? 180 : isEveningCluster ? 85 : 130;
    let sleepMin = Math.round(minSleep + rand() * (maxSleep - minSleep));

    let sleepEnd = cursor + sleepMin * minute;
    if (sleepEnd > lastWakeTarget) {
      sleepEnd = lastWakeTarget;
      sleepMin = Math.round((sleepEnd - cursor) / minute);
    }

    if (sleepMin >= 25) {
      const tags: SleepTag[] = [];
      if (isNight) {
        tags.push("crib");
        if (rand() > 0.55) tags.push("active_twitchy");
      } else {
        const pick = rand();
        if (pick < 0.45) tags.push("crib");
        else if (pick < 0.78) tags.push("contact");
        else tags.push("stroller");
        if (rand() > 0.68) tags.push("active_twitchy");
      }

      const sleepLog: SleepLog = {
        id: nextId("sleep"),
        kind: "sleep",
        startTime: cursor,
        endTime: sleepEnd,
        tags,
        note:
          tags.includes("active_twitchy") && rand() > 0.75
            ? "Malo se trzao i smešio u snu"
            : undefined,
      };
      logs.push(sleepLog);
    }

    // Baby wakes up -> feeding if >= 80 min since last feed (or evening cluster >= 55 min)
    const wakeStart = sleepEnd;
    const minFeedGap = isEveningCluster ? 55 * minute : 95 * minute;

    if (wakeStart - prevFeedAt >= minFeedGap && wakeStart < nowMs - 10 * minute) {
      const feedStart = wakeStart + Math.round((4 + rand() * 8) * minute);
      if (feedStart < nowMs - 5 * minute) {
        const useBottle =
          profile.feedingMode === "formula" ||
          (profile.feedingMode === "combo" && rand() > 0.5);

        if (useBottle) {
          const bottleDurMin = Math.round(12 + rand() * 10);
          const volOptions = [90, 100, 110, 120, 130];
          const vol = volOptions[Math.floor(rand() * volOptions.length)];
          const feedLog: FeedLog = {
            id: nextId("feed"),
            kind: "feed",
            startTime: feedStart,
            endTime: Math.min(nowMs - 2 * minute, feedStart + bottleDurMin * minute),
            feedType: "bottle",
            bottleContent:
              profile.feedingMode === "formula"
                ? "formula"
                : rand() > 0.45
                ? "formula"
                : "breast_milk",
            volumeMl: vol,
          };
          logs.push(feedLog);
        } else {
          const leftSec = Math.round((7 + rand() * 8) * 60);
          const rightSec = rand() > 0.25 ? Math.round((5 + rand() * 7) * 60) : 0;
          const totalSec = leftSec + rightSec;
          const endSide: BreastSide = rightSec > 0 ? (nextSide === "left" ? "right" : "left") : nextSide;

          const feedLog: FeedLog = {
            id: nextId("feed"),
            kind: "feed",
            startTime: feedStart,
            endTime: Math.min(nowMs - 2 * minute, feedStart + totalSec * 1000),
            feedType: "breast",
            leftDurationSec: nextSide === "left" ? leftSec : rightSec,
            rightDurationSec: nextSide === "left" ? rightSec : leftSec,
            lastSide: endSide,
          };
          logs.push(feedLog);
          nextSide = endSide === "left" ? "right" : "left";
        }
        prevFeedAt = feedStart;

        // Diaper change paired with most wake cycles (~75% of wake cycles -> ~7-9 diapers/day)
        if (rand() < 0.78) {
          const diaperTime = Math.min(
            nowMs - 3 * minute,
            feedStart + Math.round((10 + rand() * 15) * minute)
          );
          const dPick = rand();
          const diaperType = dPick < 0.52 ? "wet" : dPick < 0.88 ? "both" : "dirty";
          const stoolChoices: StoolNote[] = ["mustard", "seedy", "yellow_green"];
          const diaperLog: DiaperLog = {
            id: nextId("diaper"),
            kind: "diaper",
            time: diaperTime,
            diaperType,
            stoolNote:
              diaperType !== "wet"
                ? stoolChoices[Math.floor(rand() * stoolChoices.length)]
                : undefined,
          };
          logs.push(diaperLog);
        }
      }
    }

    // Wake window length: 30-58 min (shorter at night: 22-38 min)
    const wakeMin = isNight
      ? Math.round(22 + rand() * 18)
      : Math.round(35 + rand() * 28);

    cursor = wakeStart + wakeMin * minute;
    // Keep sleepTagsPool referenced cleanly
    void sleepTagsPool;
  }

  // Ensure a recent feed right after the final wake-up (~26 min ago) so the "Today" tab feels alive
  const recentFeedStart = nowMs - 26 * minute;
  if (recentFeedStart - prevFeedAt > 45 * minute) {
    const recentFeed: FeedLog =
      profile.feedingMode === "formula"
        ? {
            id: nextId("feed"),
            kind: "feed",
            startTime: recentFeedStart,
            endTime: nowMs - 14 * minute,
            feedType: "bottle",
            bottleContent: "formula",
            volumeMl: 110,
          }
        : {
            id: nextId("feed"),
            kind: "feed",
            startTime: recentFeedStart,
            endTime: nowMs - 12 * minute,
            feedType: "breast",
            leftDurationSec: 480,
            rightDurationSec: 360,
            lastSide: "right",
          };
    logs.push(recentFeed);
  }

  // Ensure a recent wet diaper ~18 min ago
  logs.push({
    id: nextId("diaper"),
    kind: "diaper",
    time: nowMs - 18 * minute,
    diaperType: "both",
    stoolNote: "mustard",
  });

  // Add brief tummy time for the past 7 days (do not auto-activate Vitamin D or any care therapy items)
  for (let daysAgo = 0; daysAgo < 7; daysAgo++) {
    const dayDate = new Date(nowMs - daysAgo * 24 * hour);
    const tummyTime = new Date(
      dayDate.getFullYear(),
      dayDate.getMonth(),
      dayDate.getDate(),
      11,
      40
    ).getTime();
    if (tummyTime < nowMs - 5 * minute) {
      const tummyLog: CareLog = {
        id: nextId("care"),
        kind: "care",
        time: tummyTime,
        careType: "tummy_time",
        durationMin: 4,
      };
      logs.push(tummyLog);
    }
  }

  return logs.sort((a, b) => getLogTimestamp(b) - getLogTimestamp(a));
}
