/**
 * Izolacija radnih prostora (Workspace Sandboxing).
 *
 *  /                      -> household_id = "glavna-porodica" (prava, sestrina porodica)
 *  /?prostor=<slug>       -> household_id = "sandbox-<slug>"   (test poligon)
 *
 * Lokalni ključevi (localStorage / IndexedDB) koriste prefiks
 * `porodica:<household_id>:` pa se podaci nikada ne mešaju između prostora.
 */

export const MAIN_HOUSEHOLD_ID = "glavna-porodica";
export const SANDBOX_PREFIX = "sandbox-";
export const MAX_SLUG_LENGTH = 40;

const HOUSEHOLD_ID_PATTERN = /^(glavna-porodica|sandbox-[a-z0-9]+(?:-[a-z0-9]+)*)$/;

export interface Workspace {
  householdId: string;
  slug: string | null;
  isSandbox: boolean;
  /** Prefiks za sve lokalne ključeve, npr. "porodica:sandbox-moj-test:" */
  keyPrefix: string;
}

export function sanitizeSlug(raw: string | null | undefined): string | null {
  if (!raw) return null;
  const slug = raw
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, MAX_SLUG_LENGTH)
    .replace(/-+$/g, "");
  return slug.length > 0 ? slug : null;
}

export function isValidHouseholdId(id: unknown): id is string {
  return (
    typeof id === "string" &&
    id.length <= SANDBOX_PREFIX.length + MAX_SLUG_LENGTH &&
    HOUSEHOLD_ID_PATTERN.test(id)
  );
}

export function isSandboxHouseholdId(id: string): boolean {
  return id.startsWith(SANDBOX_PREFIX) && isValidHouseholdId(id);
}

export function workspaceFromSearch(search: string): Workspace {
  const slug = sanitizeSlug(new URLSearchParams(search).get("prostor"));
  if (!slug || slug === MAIN_HOUSEHOLD_ID) {
    return buildWorkspace(MAIN_HOUSEHOLD_ID, null);
  }
  return buildWorkspace(`${SANDBOX_PREFIX}${slug}`, slug);
}

function buildWorkspace(householdId: string, slug: string | null): Workspace {
  return {
    householdId,
    slug,
    isSandbox: slug !== null,
    keyPrefix: `porodica:${householdId}:`,
  };
}

let cached: { search: string; ws: Workspace } | null = null;

/** Klijentska strana: čita ?prostor= iz trenutnog URL-a. Na serveru vraća glavni prostor. */
export function getWorkspace(): Workspace {
  if (typeof window === "undefined") {
    return buildWorkspace(MAIN_HOUSEHOLD_ID, null);
  }
  const search = window.location.search;
  if (!cached || cached.search !== search) {
    cached = { search, ws: workspaceFromSearch(search) };
  }
  return cached.ws;
}

export function wsKey(name: string): string {
  return `${getWorkspace().keyPrefix}${name}`;
}

/** Briše SAMO lokalne podatke trenutnog prostora (localStorage + sessionStorage + IndexedDB). */
export async function wipeLocalWorkspaceData(): Promise<void> {
  if (typeof window === "undefined") return;
  const { keyPrefix } = getWorkspace();

  for (const store of [window.localStorage, window.sessionStorage]) {
    try {
      const doomed: string[] = [];
      for (let i = 0; i < store.length; i += 1) {
        const k = store.key(i);
        if (k && k.startsWith(keyPrefix)) doomed.push(k);
      }
      doomed.forEach((k) => store.removeItem(k));
    } catch {
      // Ignoriši
    }
  }

  try {
    if (typeof indexedDB !== "undefined") {
      await new Promise<void>((resolve) => {
        const req = indexedDB.deleteDatabase(`${keyPrefix}mali-ritam-db`);
        req.onsuccess = () => resolve();
        req.onerror = () => resolve();
        req.onblocked = () => resolve();
      });
    }
  } catch {
    // Ignoriši
  }
}
