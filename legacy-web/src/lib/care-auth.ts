/**
 * Serverska provera pristupa za modul „Nega i terapija”.
 *
 * BEZBEDNOSNO PRAVILO:
 * - URL parametar (?pregled=...), skriveno dugme, klijentsko zaglavlje (x-access-mode)
 *   ili zajednički podrazumevani PIN („2026”) NISU autorizacija.
 * - Za cloud čuvanje i sinhronizaciju privatnih zapisa nege i terapije neophodni su:
 *   1) verifikovana serverska prijava korisničkog naloga (sesija / token),
 *   2) serverska tabela članstva u domaćinstvu (household_members) sa ulogom
 *      roditelja/staratelja i dozvolom za upis.
 * - Dok ova infrastruktura ne bude uvedena, cloud rollout za „Nega i terapija” je
 *   namerno blokiran na serveru (fail-closed) i podaci ostaju isključivo lokalno
 *   na uređaju.
 */

export type CareAuthFailureCode =
  | "FAMILY_READ_ONLY"
  | "PIN_NOT_AUTHORIZED"
  | "CLOUD_CARE_AUTH_REQUIRED";

export type CareAuthResult =
  | {
      authorized: true;
      userId: string;
      caregiverName: string;
      householdId: string;
      role: "parent" | "caregiver";
    }
  | {
      authorized: false;
      status: 401 | 403;
      code: CareAuthFailureCode;
      cloudCareBlocked: true;
      error: string;
    };

const PRIVATE_CARE_EVENT_TYPES = new Set([
  "vitamin_d",
  "care_therapy",
  "care_item",
  "care_entry",
  "medication",
  "therapy",
]);

export function isPrivateCareEventType(
  eventType: unknown,
  payload?: Record<string, unknown> | null
): boolean {
  if (typeof eventType === "string") {
    const normalized = eventType.trim().toLowerCase();
    if (
      PRIVATE_CARE_EVENT_TYPES.has(normalized) ||
      normalized.startsWith("care_therapy") ||
      normalized.startsWith("care_item") ||
      normalized.startsWith("care_entry")
    ) {
      return true;
    }
  }

  if (payload && typeof payload === "object") {
    if (payload.privateCare === true) return true;
    if (typeof payload.careType === "string" && payload.careType === "vitamin_d") {
      return true;
    }
    if (
      typeof payload.pediatricianNote === "string" &&
      payload.pediatricianNote.trim().length > 0
    ) {
      return true;
    }
    if ("careItemId" in payload || "careEntryId" in payload) {
      return true;
    }
  }

  return false;
}

export function requestContainsPrivateCareWrite(
  body: Record<string, unknown>
): boolean {
  if (
    "careTherapy" in body ||
    "careItems" in body ||
    "careEntries" in body ||
    body.privateCare === true
  ) {
    return true;
  }

  if (Array.isArray(body.upserts)) {
    for (const item of body.upserts) {
      if (!item || typeof item !== "object") continue;
      const candidate =
        "log" in item && item.log && typeof item.log === "object"
          ? (item.log as Record<string, unknown>)
          : (item as Record<string, unknown>);
      if (
        candidate.kind === "care" &&
        isPrivateCareEventType(candidate.careType, candidate)
      ) {
        return true;
      }
      if (isPrivateCareEventType(candidate.kind, candidate)) {
        return true;
      }
    }
  }

  if (Array.isArray(body.rawEvents)) {
    for (const ev of body.rawEvents) {
      if (!ev || typeof ev !== "object") continue;
      const row = ev as Record<string, unknown>;
      const payload =
        row.payload && typeof row.payload === "object"
          ? (row.payload as Record<string, unknown>)
          : undefined;
      if (isPrivateCareEventType(row.event_type, payload)) {
        return true;
      }
    }
  }

  return false;
}

/**
 * Verifikuje serversku autorizaciju za čitanje/upis privatnih podataka „Nega i terapija”.
 * U trenutnoj verziji aplikacije ne postoje verifikovani roditeljski nalozi ni serverska
 * tabela članstva u domaćinstvu, pa svaki cloud zahtev biva bezbedno odbijen.
 */
export function verifyCareServerAccess(request: {
  headers: Pick<Headers, "get">;
  url: string;
}): CareAuthResult {
  let pregledParam = "";
  try {
    pregledParam = new URL(request.url).searchParams.get("pregled") || "";
  } catch {
    // Ignoriši ako je URL relativan
  }

  const accessHeader = (
    request.headers.get("x-access-mode") ||
    request.headers.get("x-parent-mode") ||
    ""
  )
    .trim()
    .toLowerCase();

  if (pregledParam === "porodica" || accessHeader === "family") {
    return {
      authorized: false,
      status: 403,
      code: "FAMILY_READ_ONLY",
      cloudCareBlocked: true,
      error:
        "Porodični pregled nema pristup privatnim podacima za Negu i terapiju i ne može da upisuje izmene.",
    };
  }

  const hasPinHeader = Boolean(request.headers.get("x-parent-pin"));
  if (hasPinHeader || accessHeader === "parent") {
    return {
      authorized: false,
      status: 403,
      code: "PIN_NOT_AUTHORIZED",
      cloudCareBlocked: true,
      error:
        "Zajednički PIN kod ili klijentsko zaglavlje nisu dovoljna autorizacija za cloud čuvanje Nege i terapije. Potrebna je prijava verifikovanim nalogom roditelja i serverska provera članstva u domaćinstvu.",
    };
  }

  return {
    authorized: false,
    status: 401,
    code: "CLOUD_CARE_AUTH_REQUIRED",
    cloudCareBlocked: true,
    error:
      "Sinhronizacija Nege i terapije u oblaku je blokirana dok ne bude uvedena serverska autentifikacija roditeljskih naloga i provera članstva u domaćinstvu.",
  };
}
