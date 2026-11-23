export type FeedingMode = "breastfeeding" | "formula" | "combo";
export type VolumeUnit = "ml" | "oz";
export type ThemePreference = "auto" | "light" | "dark";
export type ResolvedTheme = "light" | "dark";

export type SleepTag = "crib" | "contact" | "stroller" | "active_twitchy";
export type BreastSide = "left" | "right";
export type BottleContent = "breast_milk" | "formula";
export type DiaperType = "wet" | "dirty" | "both";
export type StoolNote = "mustard" | "yellow_green" | "seedy" | "brown";
export type CareType = "tummy_time" | "vitamin_d";

export type AccessMode = "parent" | "family";
export type CloudSyncStatus = "synced" | "syncing" | "offline" | "error";

export type CareCategory =
  | "nega_koze"
  | "kapi"
  | "dodatak_ishrani"
  | "lek"
  | "ostalo";

export type CareActionVerb = "davanje" | "nanosenje";
export type CareTemplateKey = "vitamin_d" | "pelenska_krema" | "fizioloski_nos";

export interface CareItem {
  id: string;
  name: string;
  category?: CareCategory;
  actionVerb: CareActionVerb;
  pediatricianNote?: string;
  pinned: boolean;
  archived: boolean;
  templateKey?: CareTemplateKey;
  createdAt: number;
  updatedAt: number;
}

export interface CareEntry {
  id: string;
  itemId: string;
  itemNameSnapshot: string;
  categorySnapshot?: CareCategory;
  actionVerb: CareActionVerb;
  recordedAt: number; // epoch ms
  createdAt: number; // epoch ms
  updatedAt: number; // epoch ms
  loggedByName?: string;
  loggedByVerified?: boolean;
  note?: string;
  idempotencyKey: string;
  legacyLogId?: string;
  syncState: "local_only" | "synced";
}

export interface CareTherapyState {
  schemaVersion: 1;
  items: CareItem[];
  entries: CareEntry[];
  deletedLegacyLogIds: string[];
  legacyVitaminDMigrated: boolean;
  localCaregiverName?: string;
}

export interface BabyProfile {
  name: string;
  birthDate: string; // YYYY-MM-DD
  feedingMode: FeedingMode;
  volumeUnit: VolumeUnit;
  vitaminDReminder: boolean;
  themePreference: ThemePreference;
  onboardingComplete: boolean;
  isSampleData: boolean;
}

export interface SleepLog {
  id: string;
  kind: "sleep";
  startTime: number; // epoch ms
  endTime: number; // epoch ms
  tags: SleepTag[];
  note?: string;
  updatedAt?: number;
  isSample?: boolean;
}

export interface FeedLog {
  id: string;
  kind: "feed";
  startTime: number; // epoch ms
  endTime: number; // epoch ms
  feedType: "breast" | "bottle";
  lastSide?: BreastSide;
  leftDurationSec?: number;
  rightDurationSec?: number;
  bottleContent?: BottleContent;
  volumeMl?: number;
  note?: string;
  updatedAt?: number;
  isSample?: boolean;
}

export interface DiaperLog {
  id: string;
  kind: "diaper";
  time: number; // epoch ms
  diaperType: DiaperType;
  stoolNote?: StoolNote;
  note?: string;
  updatedAt?: number;
  isSample?: boolean;
}

export interface CareLog {
  id: string;
  kind: "care";
  time: number; // epoch ms
  careType: CareType;
  durationMin?: number;
  note?: string;
  updatedAt?: number;
  isSample?: boolean;
}

export type TrackerLog = SleepLog | FeedLog | DiaperLog | CareLog;

export interface ActiveSleepTimer {
  startTime: number;
  tags: SleepTag[];
}

export interface ActiveFeedTimer {
  startTime: number;
  activeSide: BreastSide;
  isPaused: boolean;
  lastResumedAt: number | null;
  leftAccumSec: number;
  rightAccumSec: number;
}

export interface ActiveTimers {
  sleep: ActiveSleepTimer | null;
  feed: ActiveFeedTimer | null;
}

export interface AppState {
  profile: BabyProfile;
  logs: TrackerLog[];
  activeTimers: ActiveTimers;
  careTherapy: CareTherapyState;
}

export interface BackupPayload {
  app: "mali-ritam";
  version: 1;
  exportedAt: string;
  profile: BabyProfile;
  logs: TrackerLog[];
  activeTimers: ActiveTimers;
  careTherapy?: CareTherapyState;
}

export function getLogTimestamp(log: TrackerLog): number {
  if (log.kind === "sleep" || log.kind === "feed") {
    return log.startTime;
  }
  return log.time;
}

export function getLogEndTimestamp(log: TrackerLog): number {
  if (log.kind === "sleep" || log.kind === "feed") {
    return log.endTime;
  }
  return log.time;
}
