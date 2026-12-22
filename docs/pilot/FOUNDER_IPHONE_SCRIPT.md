# Founder iPhone Test Script — Build #1 Data Safety & 3 a.m. Round-Trip (≤ 15 min)

> **Session:** S8 of [`../plans/2026-11-29-five-of-five-roadmap.md`](../plans/2026-11-29-five-of-five-roadmap.md) · **Pair with:** [R10 Feel, Haptics, Widgets & A11y Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) · **Full runbook:** [`../../ios/QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md)
> **When:** First night Build #1 (`v1.0.0-beta.1`) arrives on your iPhone via TestFlight — **before inviting the 5 Wave 1 moms**.
> **Setup:** One thumb, dark room, night brightness, **synthetic test entries only** (use a test nickname like `Test` or leave it blank — never mix real family entries into the erase/restore drill).

## How to record results

Mark each step **PASS** or **FAIL** (+ one sentence if anything failed). If you take a screenshot, make sure it contains zero real baby names or private `Dnevna nega` notes.

---

## Step 1 — One-thumb night logging (~2 min)

1. Open **Mali Ritam** in **Noćni mir** (tap the moon icon in the header if it's daytime).
2. Confirm you land cleanly on **`Početna`**. Builds up to `1.0.0-beta.2` show the Welcome screen first: complete or skip it.
3. Log one of each with **one thumb**:
   - **Feed:** Tap **`Hranjenje`** → **`Zabeleži sada`** (2 taps). Confirm it appears in `Poslednji zapisi` and the Undo pill floats cleanly above the pads.
   - **Diaper:** Tap **`Pelena`** → **`Mokra`** (2 taps). Confirm `Danas` updates.
   - **Private Care note (isolation check):** Open **`Zapisi`** → **`Upravljaj negom`** → add **`Vitamin D`** (**`Sačuvaj stavku`**) and log 1 entry (this also verifies private care survives backup/restore and stays out of diagnostics).
   - **Sleep:** Return to **`Početna`** → tap **`Spavanje`** → **`Pokreni tajmer`** *(or long-press **`Spavanje`**)* to start a live sleep timer. Note the start time: `____:____`.
4. **Pass criteria:** Every save commits immediately with zero lag; sleep pad switches to **`Završi san`**; zero glare on `#101413` Night v3.

## Step 2 — Lock phone → stop timer from Lock Screen Live Activity → unlock (~2 min)

1. Lock the iPhone with the side button.
2. Wake the Lock Screen and check the Live Activity banner:
   - Shows the small sleeping hedgehog, neutral text (`Spava od HH:MM`), ticking timer, and **`Završi san`**.
   - Shows **zero** baby nickname, **zero** notes, and **zero** `Vitamin D`.
3. Tap **`Završi san`** directly on the Lock Screen.
4. Confirm iOS requires **Face ID / Passcode** authentication (`.requiresAuthentication`).
5. Unlock the iPhone, open **Mali Ritam**, and check **`Zapisi`**:
   - **Pass criteria:** The sleep timer stopped cleanly, the Live Activity dismissed, and `Zapisi` shows the completed sleep with the right duration (plus the feed, diaper, and `Vitamin D` entry).

## Step 3 — Export encrypted `.mrbak` backup (~3 min)

1. Open **`Podešavanja`** (top-right gear) → **`Rezervna kopija i uvoz`**.
2. Under **`Izvoz pune rezervne kopije (JSON)`**:
   - Enter a test passphrase of **at least 6 characters** in **`Opciona lozinka (min 6 znakova)`** (e.g. `test-pass-123`) and repeat it in **`Potvrdi lozinku`**.
   - Tap **`Pripremi JSON kopiju`**.
3. Tap **`Podeli ili sačuvaj kopiju`** and save the `.mrbak` file to **Files → On My iPhone** (note the filename).
4. **Pass criteria:** Confirmation reads *"Šifrovana rezervna kopija je spremna za deljenje."*, `Poslednja pripremljena kopija` updates to today's time, and the saved file ends in `.mrbak` (encrypted ciphertext, not readable JSON).

## Step 4 — Erase all data (`Obriši sve podatke`) (~2 min)

1. Return to **`Podešavanja`** → scroll to **`Brisanje lokalnih podataka`** → tap **`Obriši sve podatke`**.
2. Complete **both** confirmation prompts (**`Nastavi`**, then **`Trajno obriši sve`**).
3. **Pass criteria:**
   - App resets cleanly to the empty **`Početna`** (to the Welcome screen on builds up to `1.0.0-beta.2`).
   - If you enabled the Home Screen widget earlier, check the Home Screen: it reverts immediately to the neutral placeholder (`WidgetProjection.json` wiped).
   - Confirm `Početna` and `Zapisi` have **zero** entries (including zero `Dnevna nega` items).

## Step 5 — Restore encrypted backup & verify entries (~3 min)

1. Open **`Podešavanja`** → **`Rezervna kopija i uvoz`** → **`Izaberi JSON kopiju`**.
2. Pick the `.mrbak` file saved in Step 3.
3. *(Optional 15 s check)* Enter a **wrong** passphrase in **`Unesi lozinku kopije`** → tap **`Otključaj i prikaži pregled`** → confirm decryption is rejected cleanly with no partial data written.
4. Enter the **correct** passphrase in **`Unesi lozinku kopije`** → tap **`Otključaj i prikaži pregled`** → confirm *"Šifrovana kopija uspešno otključana"*, then tap **`Potvrdi spajanje kopije`** *(or **`Zameni sve podatke kopijom`** — private `Dnevna nega` records restore automatically)*.
5. Inspect **`Početna`**, **`Ritam`**, and **`Zapisi`**:
   - **Pass criteria:** All 4 test records return intact — the feed, wet diaper, completed sleep (with exact duration from Step 2), and private `Vitamin D` entry — with **zero** duplicates and **zero** missing timestamps.

## Step 6 — Preview & share zero-PII diagnostics (~3 min)

1. Open **`Podešavanja`** → **`Dijagnostika i medicinska pomoć`** → tap **`Pripremi dijagnostički paket (bez ličnih podataka)`** *(and/or **`Podešavanja`** → **`Pošalji utisak autoru`** → toggle **`Dodaj tehničku dijagnostiku (zapisi rada i padovi)`** ON)*.
2. Scroll through the full diagnostics preview **before** sharing:
   - Shows technical metadata only (app version, `schema_version: 3`, WAL status, coarse counts, MetricKit summary, and last-24h `com.kljaja.littlerhythm` log excerpt with `<private>` redactions).
   - Contains **zero** baby nickname, **zero** notes, **zero** timestamps of feeds/sleeps, and **zero** `Vitamin D` / `Dnevna nega` text.
3. Tap **`Podeli dijagnostiku`** and confirm the native iOS Share Sheet opens (cancel without sending if you don't need a copy).
4. **Pass criteria:** Preview is readable, strictly zero-PII, and the system Share Sheet opens cleanly with zero network prompts.

---

## Go / No-Go Sign-Off (Before Inviting Wave 1 Moms)

| Block | Time | Result (`PASS` / `FAIL`) | Notes |
|---|---|---|---|
| S8 Steps 1–6 (this script: log → Live Activity → `.mrbak` → erase → restore → diagnostics) | ≤ 15 min | `BLOCKED (needs TestFlight on iPhone)` | |
| [R10 Feel, Haptics, Widgets, Tinted, StandBy, 9h Live Activity & A11y Checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md) | ≤ 20 min | `BLOCKED (needs TestFlight on iPhone)` | |
| 3–5 Real Nights Scratch Log ([`QA_DEVICE_RUNBOOK.md`](../../ios/QA_DEVICE_RUNBOOK.md) §6.5) | 3–5 nights | `BLOCKED (needs TestFlight on iPhone)` | |

- **All PASS →** Ready to share the 30-seat TestFlight Public Link with the **5 Wave 1 moms** using [`PILOT_KIT.md`](PILOT_KIT.md).
- **Any FAIL →** Stop Wave 1 invite, open a small targeted fix PR, and re-verify on Build #2 (`v1.0.0-beta.2`).
