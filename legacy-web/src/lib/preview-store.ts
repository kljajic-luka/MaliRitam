import type { CareEventRow, HouseholdRow } from "@/lib/db";
import { getDefaultBirthDateIso } from "@/lib/serbian";
import { hashPin, DEFAULT_PARENT_PIN } from "@/lib/pin-hash";

/**
 * Potpuno izolovano sintetičko skladište u memoriji za preview i test okruženja.
 * Garantuje da nijedan upit u izolovanom pregledu ili testu NIKADA ne dodirne
 * produkcionu Neon Postgres bazu ni stvarne porodične podatke.
 */

interface PreviewHouseholdBucket {
  household: HouseholdRow;
  events: Map<string, CareEventRow>;
}

const globalKey = "__maliRitamIsolatedPreviewStore__";

function getStoreMap(): Map<string, PreviewHouseholdBucket> {
  const g = globalThis as unknown as Record<
    string,
    Map<string, PreviewHouseholdBucket> | undefined
  >;
  if (!g[globalKey]) {
    g[globalKey] = new Map<string, PreviewHouseholdBucket>();
  }
  return g[globalKey]!;
}

export function resetAllPreviewStore(): void {
  getStoreMap().clear();
}

export function resetPreviewHousehold(householdId: string): void {
  getStoreMap().delete(householdId);
}

export function getOrCreatePreviewBucket(
  householdId: string
): PreviewHouseholdBucket {
  const store = getStoreMap();
  const existing = store.get(householdId);
  if (existing) return existing;

  const bucket: PreviewHouseholdBucket = {
    household: {
      id: householdId,
      baby_name: "",
      birth_date: getDefaultBirthDateIso(),
      feeding_mode: "breastfeeding",
      unit_pref: "ml",
      edit_pin_hash: hashPin(DEFAULT_PARENT_PIN),
      vitamin_d_reminder: false,
      theme_preference: "auto",
      onboarding_complete: false,
      is_sample_data: false,
      active_timers: { sleep: null, feed: null },
      updated_at: new Date().toISOString(),
    },
    events: new Map<string, CareEventRow>(),
  };
  store.set(householdId, bucket);
  return bucket;
}

export function upsertPreviewEvent(
  householdId: string,
  row: CareEventRow
): void {
  const bucket = getOrCreatePreviewBucket(householdId);
  const prev = bucket.events.get(row.id);
  if (prev) {
    const prevMs = new Date(prev.updated_at).getTime();
    const nextMs = new Date(row.updated_at).getTime();
    if (Number.isFinite(prevMs) && Number.isFinite(nextMs) && nextMs < prevMs) {
      return;
    }
  }
  bucket.events.set(row.id, row);
}
