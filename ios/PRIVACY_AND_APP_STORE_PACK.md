# Little Rhythm / Mali Ritam — Privacy Policy, Support Page & App Store Connect Guide (v2.0 / Release 1.0)

This pack contains ready-to-publish bilingual (**Serbian `sr-Latn` + English `en`**) Privacy Policy and Support Page copy (both Markdown and a zero-dependency single-file HTML page styled in the **Quiet Bedside Notebook** `#F7F4EF` / `#121817` palette), plus the complete **App Store Connect** configuration checklist for **Mali Ritam / Little Rhythm v2.0 (Release 1.0)**.

---

## 1. Bilingual Privacy Policy & Support Page Copy (Markdown)

### Politika privatnosti i podrška — Mali Ritam (`sr-Latn`)

**Poslednje ažuriranje:** 22. novembar 2026.

**Mali Ritam** (*Little Rhythm*) je lokalna iOS aplikacija za beleženje osnovnih zapažanja o bebi (hranjenje, dojenje po stranama, pelena, spavanje, vreme na stomaku i privatna lična evidencija nege), pregled 24-časovnog ritma (`Ritam`) i opšte razvojne nauke (`Nauka`). Vaša privatnost je zaštićena samom arhitekturom aplikacije:

1. **Nula prikupljenih podataka (Data Not Collected):**
   - Aplikacija ne zahteva korisnički nalog, registraciju, e-poštu niti broj telefona.
   - Aplikacija ne koristi analitičke alate, reklamne SDK-ove, kolačiće niti udaljene servere. Nijedan podatak o vama ili vašoj bebi nikada se ne šalje proizvođaču aplikacije niti trećim stranama.
2. **Isključivo lokalno čuvanje i šifrovanje na uređaju:**
   - Svi zapisi, opcioni profil bebe, privatna sekcija `Nega i terapija` i podešavanja čuvaju se isključivo u lokalnoj SQLite bazi podataka (v2, WAL režim) u privatnom direktorijumu aplikacije (`0o700`) na vašem iPhone uređaju.
   - Baza podataka je zaštićena iOS zaštitom datoteka **`FileProtectionType.complete`**, što znači da su podaci šifrovani na nivou operativnog sistema čim se vaš telefon zaključa.
3. **Isključenje iz iCloud i računarskih rezervnih kopija:**
   - Radi sprečavanja neželjenog kopiranja zapisa van uređaja, lokalna baza podataka označena je atributom `isExcludedFromBackup = true` i ne ulazi u automatske iCloud, Finder ili iTunes rezervne kopije.
   - **Važna napomena:** Ako izgubite telefon ili obrišete aplikaciju bez prethodnog ručnog izvoza JSON ili CSV rezervne kopije, lokalni zapisi se ne mogu povratiti.
4. **Šifrovane JSON rezervne kopije (`CryptoKit` AES-GCM) i lokalni uvoz:**
   - U ekranu **Podešavanja -> Rezervna kopija i uvoz** možete izvesti kompletnu JSON rezervnu kopiju (`.json`) ili šifrovanu rezervnu kopiju (`.mrbak`) zaštićenu vašom lozinkom pomoću `CryptoKit` AES-GCM 256-bitnog šifrovanja i PBKDF2-HMAC-SHA256 izvođenja ključa (`600.000` iteracija).
   - Lokalni uvoz iz veb verzije aplikacije Mali Ritam (`.json`) ili iz aplikacija Nara Baby / Huckleberry (`.csv`) izvršava se 100% na vašem telefonu bez slanja datoteka na internet.
5. **Stroga privatnost sekcije `Nega i terapija`:**
   - Zapisi u sekciji `Nega i terapija` služe isključivo kao vaša lična evidencija na telefonu i automatski su isključeni iz pregleda `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV izvoza, Vidžeta na početnom ekranu i aktivnosti na zaključanom ekranu.
6. **Zaključani ekran (Live Activities), Vidžet na početnom ekranu i Siri prečice:**
   - Opcioni tajmeri spavanja i dojenja na zaključanom ekranu (*Live Activities*) prikazuju isključivo neutralni tekst (`Spavanje · od HH:mm` i `Dojenje · Leva/Desna`), bez nadimka bebe i bez beleški. Sve komande sa zaključanog ekrana i Siri prečice zahtevaju otključavanje uređaja (`.requiresAuthentication`).
   - Opcioni vidžet na početnom ekranu (*LatestLedgerWidget*) je podrazumevano isključen; kada ga uključite u `Podešavanjima`, čita isključivo tri poslednja vremena (hranjenje, pelena, spavanje) iz izolovane datoteke `WidgetProjection.json` bez imena bebe, beleški ili podataka o nezi, i briše je čim isključite vidžet.
7. **Dijagnostika bez ličnih podataka (`MetricKit` / `OSLog`):**
   - Lokalni dijagnostički izveštaj koji možete kopirati u `Podešavanjima` sadrži isključivo tehničke podatke o verziji aplikacije, šemi baze i uključenim opcijama — bez ijednog podatka o bebi, vremenima ili beleškama. **Molimo vas da u e-porukama podršci nikada ne šaljete stvarne zapise o bebi.**
8. **Trajno brisanje svih podataka (`Obriši sve podatke`):**
   - U ekranu **Podešavanja -> Obriši sve podatke** možete uz dvostruku potvrdu trajno obrisati sve zapise, profil, stavke nege, aktivne tajmere, projekciju vidžeta i privremene datoteke sa telefona (`DELETE` + `WAL checkpoint` + `VACUUM`).
9. **Medicinska napomena:**
   - Mali Ritam čuva vaše lične beleške i prikazuje opšte naučne informacije o razvoju, ali ne pruža medicinske savete, ne preporučuje doze niti procenjuje zdravlje bebe. Za sva pitanja o zdravlju i razvoju bebe obratite se pedijatru ili patronažnoj sestri.
10. **Kontakt za podršku:**
    - Za tehničku podršku ili pitanja o privatnosti pišite na: `support@littlerhythm.app` (zameniti stvarnom adresom podrške pre objave).

---

### Privacy Policy & Support — Little Rhythm (`en`)

**Last Updated:** November 22, 2026

**Little Rhythm** (*Mali Ritam*) is a local-first iOS companion for logging infant observations (feeding, dual-side nursing timer, diapers, sleep, tummy time, and private personal care logs), visualizing 24-hour rhythm patterns (`Rhythm`), and reading peer-reviewed developmental science (`Science`). Privacy is enforced by architecture:

1. **Zero Data Collection ("Data Not Collected"):**
   - Little Rhythm requires no user account, sign-in, email address, or mandatory profile.
   - The app contains zero analytics SDKs, crash-reporting trackers, advertising identifiers, or remote servers. No data ever leaves your device unless you explicitly share it via the iOS Share Sheet.
2. **On-Device Encrypted Storage (`FileProtectionType.complete`):**
   - All observations, optional baby profile details, private `Care & therapy` items, and preferences are stored locally in an on-device SQLite v2 WAL database inside a private directory (`0o700`) with iOS **`FileProtectionType.complete`**, keeping your database encrypted whenever your iPhone is locked.
3. **Exclusion from iCloud & Desktop Backups (`isExcludedFromBackup = true`):**
   - The database, WAL/SHM sidecars, widget projection file, and temporary export files are excluded from automatic iCloud and Finder/iTunes backups.
   - **Important:** Because automatic cloud backups are disabled, records cannot be recovered if your phone is lost or erased unless you have exported a manual JSON or CSV backup.
4. **Encrypted JSON Backups (`CryptoKit` AES-GCM) & On-Device Importers:**
   - In **Settings -> Backup & import**, you can export a full JSON v2 backup (`.json`) or an encrypted backup (`.mrbak`) protected with your passphrase using `CryptoKit` 256-bit AES-GCM and PBKDF2-HMAC-SHA256 (`600,000` iterations).
   - Importing from the Legacy Mali Ritam Web App (`.json`) or Nara Baby / Huckleberry (`.csv`) runs 100% locally on your iPhone.
5. **Strict Isolation of Private `Care & therapy` Records:**
   - Entries in `Care & therapy` are stored strictly as your private on-device record and are never included in `Shift Handoff`, `For Checkup`, `Daily Postcard`, CSV exports, Home Screen Widgets, or Lock Screen Live Activities.
6. **Lock Screen Live Activities, Privacy-Safe Home Widget & Siri Shortcuts:**
   - Optional Lock Screen timers (*Live Activities*) display strictly neutral text (`Sleep · since HH:mm` and `Nursing · Left/Right`), never baby nicknames or notes. All Lock Screen intents and Siri shortcuts enforce `.requiresAuthentication`.
   - The optional Home Screen widget (*LatestLedgerWidget*) is off by default; when enabled, it reads only a sanitized 3-timestamp `WidgetProjection.json` (zero baby name, zero notes, zero care items), which is deleted immediately when turned off or erased.
7. **Zero-PII Diagnostics:**
   - The optional diagnostic summary in `Settings` contains only technical metadata (app version, schema version, WAL status, feature toggles, and integer counts) with zero personal data. **Please never email real baby logs when contacting support.**
8. **Instant Full Local Erase:**
   - You can permanently wipe all local records, profile details, care items, active timers, widget projection, and temporary files at any time via **Settings -> Erase all data** (double-confirmed SQLite `DELETE` + `WAL checkpoint` + `VACUUM`).
9. **Non-Clinical Disclaimer:**
   - Little Rhythm stores your personal notes and presents general developmental science education; it does not provide medical advice, dosing, or health assessments. If anything concerns you, contact a pediatrician or visiting nurse.
10. **Support Contact:**
    - For technical support or privacy inquiries, contact: `support@littlerhythm.app` (replace with live support email before submission).

---

## 2. Static HTML Snippet (Quiet Bedside Notebook Palette `#F7F4EF` / `#121817`)

Save the snippet below as `index.html` on any static HTTPS host to serve both the **Privacy Policy URL** and **Support URL** required by App Store Connect:

```html
<!DOCTYPE html>
<html lang="sr-Latn">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Mali Ritam / Little Rhythm — Privatnost i podrška (Privacy &amp; Support)</title>
  <style>
    :root { color-scheme: light dark; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      max-width: 720px;
      margin: 0 auto;
      padding: 28px 20px 64px;
      line-height: 1.6;
      background: #F7F4EF;
      color: #212B2A;
    }
    @media (prefers-color-scheme: dark) {
      body { background: #121817; color: #E6EEE9; }
      .card { background: #171F1D; border-color: #2B3835; }
      .badge { background: #9FD9C2; color: #121817; }
      a { color: #9FD9C2; }
    }
    h1, h2 { line-height: 1.25; }
    .card {
      background: #FCFBF8;
      border: 1px solid #DDD5C7;
      border-radius: 16px;
      padding: 20px;
      margin-bottom: 24px;
    }
    .badge {
      display: inline-block;
      padding: 4px 10px;
      border-radius: 999px;
      font-size: 0.85rem;
      font-weight: 600;
      background: #216052;
      color: #FFFFFF;
    }
  </style>
</head>
<body>
  <span class="badge">Data Not Collected · Lokalno na telefonu</span>
  <h1>Mali Ritam / Little Rhythm</h1>
  <p>Politika privatnosti i korisnička podrška · Privacy Policy &amp; Support (v2.0 / Release 1.0)</p>

  <section class="card" id="sr">
    <h2>Srpski (sr-Latn) — Politika privatnosti</h2>
    <p><strong>Mali Ritam</strong> ne prikuplja, ne šalje niti deli nijedan vaš podatak. Aplikacija radi 100% lokalno na vašem iPhone uređaju, bez korisničkog naloga, bez analitike i bez udaljenih servera.</p>
    <ul>
      <li><strong>Šifrovanje na uređaju:</strong> Lokalna SQLite v2 baza koristi <code>FileProtectionType.complete</code> i šifrovana je čim je telefon zaključan.</li>
      <li><strong>Bez automatske iCloud kopije:</strong> Baza ima oznaku <code>isExcludedFromBackup = true</code>. Za čuvanje kopije van telefona koristite ručni JSON (sa opcionom <code>CryptoKit</code> AES-GCM lozinkom) ili CSV izvoz u aplikaciji.</li>
      <li><strong>Privatna Nega i terapija:</strong> Lična evidencija nege ostaje isključivo na telefonu i nikada se ne uključuje u <em>Za smenu</em>, <em>Za pregled</em>, <em>Dnevnu razglednicu</em>, vidžet niti zaključani ekran.</li>
      <li><strong>Zaključani ekran i vidžet:</strong> Aktivnosti uživo prikazuju samo neutralno vreme (<em>„Spavanje · od HH:mm“</em> / <em>„Dojenje · Leva“</em>), a opcioni vidžet prikazuje samo 3 poslednja vremena bez imena bebe i beleški.</li>
      <li><strong>Brisanje:</strong> Opcija <em>Podešavanja → Obriši sve podatke</em> trajno briše sve zapise sa uređaja.</li>
      <li><strong>Medicinska napomena:</strong> Aplikacija čuva vaše zapise i prikazuje opšte naučne informacije, ali ne procenjuje zdravlje bebe.</li>
    </ul>
  </section>

  <section class="card" id="en">
    <h2>English — Privacy Policy &amp; Support</h2>
    <p><strong>Little Rhythm</strong> collects zero personal data. Everything stays on your iPhone with no account, no analytics SDKs, and no remote servers.</p>
    <ul>
      <li><strong>On-Device Encryption:</strong> Local SQLite v2 storage enforces iOS <code>FileProtectionType.complete</code>.</li>
      <li><strong>Excluded from Cloud Backups:</strong> Database files enforce <code>isExcludedFromBackup = true</code>. Use in-app JSON backup (with optional <code>CryptoKit</code> AES-GCM encryption) or CSV export whenever you want an external copy.</li>
      <li><strong>Private Care &amp; Therapy Isolation:</strong> Personal care logs stay strictly local and are excluded from <em>Shift Handoff</em>, <em>For Checkup</em>, <em>Daily Postcard</em>, widgets, and Lock Screen Live Activities.</li>
      <li><strong>Lock Screen &amp; Widget Privacy:</strong> Live Activities show only neutral timer text, and the opt-in Home Widget reads only a sanitized 3-timestamp projection.</li>
      <li><strong>Full Local Erase:</strong> Use <em>Settings → Erase all data</em> to permanently wipe all local records, widget projections, and temporary exports.</li>
      <li><strong>Medical Disclaimer:</strong> This app stores your notes and shares general developmental science; it does not evaluate your baby's health.</li>
    </ul>
  </section>

  <section class="card" id="support">
    <h2>Kontakt za podršku / Support Contact</h2>
    <p>E-mail: <a href="mailto:support@littlerhythm.app">support@littlerhythm.app</a> (molimo vas da u porukama podršci ne šaljete stvarne zapise o bebi / please do not email real baby logs).</p>
  </section>
</body>
</html>
```

---

## 3. App Store Connect Configuration Guide (Release 1.0 — 100% Free Local Companion)

- **Bundle Identifiers:** `com.kljaja.littlerhythm` (App) and `com.kljaja.littlerhythm.widgets` (Widgets & Live Activities).
- **App Group:** `group.com.kljaja.littlerhythm` (used strictly for the opt-in 3-timestamp `WidgetProjection.json` and authenticated widget/Live Activity intents).
- **Monetization in Release 1.0:** 100% free download with **zero** StoreKit IAP entitlements and **zero** CloudKit entitlements linked.
- **Primary App Store Connect Metadata Locale (Serbia Storefront):** `English (U.K.)` (`en-GB`), explicitly stating *"Full Serbian (Latinica) and English in-app interface"*. Never mislabel Serbian metadata under Croatian (`hr`).
- **App Privacy Nutrition Label:** **Data Not Collected** (`NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`).
- **Age Rating:** **4+** (Adult caregiver utility — **NOT** "Made for Kids"). Answer the mandatory Nov 16, 2026 / Jan 12, 2027 Age Rating descriptors honestly: **Shared Location = `No`**, **Dating and Relationships = `No`**.
- **Regulated Medical Device Status (EEA / UK / US, required for new submissions & early 2027 for existing apps):** Select **`No`** if prompted (coordinate Primary Category *Lifestyle* vs. *Health & Fitness* in `docs/FOUNDER_DECISIONS.md`).
- **EU Digital Services Act (DSA) Trader Status:** Required for EU distribution; trader contact details are shown publicly on the EU storefront — align Individual vs. Legal Entity enrollment and non-home business contact address in `docs/FOUNDER_DECISIONS.md` before launch.
- **Screenshots & SDK Floor:** Capture iPhone 6.9-inch screenshots at **`1260 × 2736`** (synthetic data only). Track the **April 2027 iOS 27 SDK** deadline via `.github/workflows/xcode27-readiness.yml`.
- **App Review Notes (Guideline 2.1 & 1.4.1):** Explain that Mali Ritam has **zero login/account wall** (reviewers can tap right in and log a feed/diaper/sleep in 2 taps), restate the non-clinical personal-notebook disclaimer, and link the live Privacy Policy URL (Guideline 5.1.1(i)).
- **Release Mode:** Select **Manually release this version** (never auto-release without explicit owner sign-off after physical device QA, legal privacy-policy check, and clinical/language review).

