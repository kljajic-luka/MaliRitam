# Little Rhythm / Mali Ritam — Privacy Policy, Supplemental Terms, Support & App Store Pack (Release 1.0)

This pack contains ready-to-publish bilingual (**Serbian `sr-Latn` + English `en`**) **Privacy Policy**, **Custom Supplemental Terms of Use** (incorporating Apple's Standard EULA), and **Support Page** copy (both Markdown and a zero-dependency single-file `index.html` styled in the **Quiet Bedside Notebook** `#F7F4EF` / `#121817` palette for **Cloudflare Pages**), plus the hardened **App Store Connect, Review Notes & Organic ASO** checklist for **Mali Ritam / Little Rhythm v1.0**.

---

## 1. Bilingual Privacy Policy, Supplemental Terms & Support Copy (Markdown)

### Politika privatnosti, dopunski uslovi i podrška — Mali Ritam (`sr-Latn`)

**Poslednje ažuriranje:** 5. decembar 2026.

**Mali Ritam** (*Little Rhythm*) je lokalna iOS aplikacija za beleženje svakodnevnih zapažanja o bebi (hranjenje, dojenje po stranama, pelena, spavanje, vreme na stomaku i privatne lične beleške o dnevnoj nezi), pregled 24-časovnog ritma (`Ritam`) i opšte razvojne nauke (`Nauka`). Vaša privatnost je zaštićena samom arhitekturom aplikacije:

1. **Nula prikupljenih podataka u aplikaciji (Data Not Collected — nismo rukovalac vašim zapisima o bebi):**
   - Aplikacija ne zahteva korisnički nalog, registraciju, e-poštu niti broj telefona.
   - Aplikacija ne sadrži analitičke alate, reklamne SDK-ove, kolačiće niti udaljene servere. Nijedan podatak o vama ili vašoj bebi nikada se ne šalje autoru aplikacije niti trećim stranama, pa autor aplikacije **nije rukovalac podacima o ličnosti** za vaše lokalne zapise o bebi u smislu Zakona o zaštiti podataka o ličnosti Republike Srbije (**ZZPL**) i **EU GDPR-a**.
2. **Isključivo lokalno čuvanje i šifrovanje na uređaju (`SQLite v3`):**
   - Svi zapisi, opcioni profil bebe, privatna sekcija `Dnevna nega` i podešavanja čuvaju se isključivo u lokalnoj **SQLite v3** bazi podataka (`WAL` režim, WAL-bezbedni lokalni snimci pre nadogradnje šeme i monotoni tajmeri otporni na promenu sata) u privatnom direktorijumu aplikacije (`0o700`) na vašem iPhone uređaju.
   - Baza podataka i prateće `-wal` / `-shm` datoteke zaštićeni su iOS zaštitom **`FileProtectionType.complete`**, što znači da su šifrovani na nivou operativnog sistema čim se telefon zaključa.
3. **Uključivanje u vašu šifrovanu iPhone rezervnu kopiju (iCloud / Finder):**
   - Radi očuvanja vaših zapisa pri zameni ili gubitku telefona, lokalna SQLite baza podataka (`little-rhythm.sqlite`, `-wal`, `-shm`) uključena je u vašu sopstvenu šifrovanu iCloud ili Finder/iTunes rezervnu kopiju iPhone-a (`isExcludedFromBackup = false`), dok zaštita `FileProtectionType.complete` ostaje aktivna. Mi vaše rezervne kopije nikada ne vidimo niti imamo pristup njima, a oznaka privatnosti ostaje **`Data Not Collected`**.
   - Pomoćne i privremene datoteke (snimci pre nadogradnje šeme `.pre-v*.bak`, privremeni CSV, JSON/`.mrbak` i vizuelni izvozi, privremeni red akcija sa zaključanog ekrana `PendingIntentOps.jsonl` i projekcija vidžeta `WidgetProjection.json`) ostaju isključene iz rezervnih kopija (`isExcludedFromBackup = true`).
   - **Preporuka:** Ako ne koristite iCloud ili Finder rezervne kopije, povremeno izvezite ručnu šifrovanu `.mrbak` ili `.json` kopiju kako biste mogli bezbedno da prenesete zapise.
4. **Šifrovane JSON rezervne kopije (`CryptoKit` AES-GCM) i lokalni uvoz (do `25 MB`):**
   - U ekranu **Podešavanja -> Rezervna kopija i uvoz** možete izvesti kompletnu JSON kopiju (`.json`) ili šifrovanu kopiju (`.mrbak`) zaštićenu vašom lozinkom pomoću `CryptoKit` 256-bitnog AES-GCM šifrovanja i PBKDF2-HMAC-SHA256 izvođenja ključa (`600.000` iteracija).
   - Lokalni uvoz iz veb verzije Mali Ritam (`.json`) ili iz drugih aplikacija za praćenje bebe (`.csv`, uz bezbednosno ograničenje veličine datoteke na `25 MB`) izvršava se 100% na vašem telefonu bez slanja datoteka na internet.
5. **Stroga lokalna izolacija privatne dnevne nege:**
   - Lične beleške o dnevnoj nezi ostaju isključivo na vašem telefonu i automatski su isključene iz pregleda `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV izvoza, Vidžeta na početnom ekranu i aktivnosti na zaključanom ekranu.
6. **Zaključani ekran (Live Activities), Vidžet na početnom ekranu i Siri prečice:**
   - Opcioni tajmeri spavanja i dojenja na zaključanom ekranu (*Live Activities*) prikazuju isključivo neutralni tekst (`Spavanje · od HH:mm` i `Dojenje · Leva/Desna`), bez nadimka bebe i bez beleški. Sve komande sa zaključanog ekrana i svih 6 Siri / Action Button prečica zahtevaju autentifikaciju uređaja.
   - Opcioni vidžet na početnom ekranu (*LatestLedgerWidget*) je podrazumevano isključen; kada ga uključite u `Podešavanjima`, čita isključivo poslednja vremena (hranjenje, pelena, spavanje), početak spavanja koje traje i današnji broj zapisa iz izolovane datoteke `WidgetProjection.json` bez imena bebe, beleški ili stavki dnevne nege, i briše je čim isključite vidžet. Dugmad za brzo beleženje na vidžetu rade tek kada otključate iPhone i upisuju podatke unutar same aplikacije.
7. **Dijagnostika bez ličnih podataka i sistemski Apple izveštaji:**
   - Opcioni lokalni dijagnostički sažetak u `Podešavanjima` sadrži samo tehničke metapodatke (verzija aplikacije, verzija šeme, status baze i brojače bez ličnih podataka). Ako ste u podešavanjima svog iOS uređaja uključili deljenje izveštaja o padu aplikacija sa programerima, Apple može dostaviti anonimizovane sistemske izveštaje o greškama u skladu sa sopstvenom politikom privatnosti.
8. **Trajno brisanje svih podataka (`Obriši sve podatke`):**
   - U ekranu **Podešavanja -> Obriši sve podatke** možete uz dvostruku potvrdu trajno obrisati sve zapise, profil, stavke dnevne nege, aktivne tajmere, snimke pre migracije, projekciju vidžeta i privremene datoteke (`DELETE` + `WAL checkpoint` + `VACUUM`).
9. **Veb-stranica podrške i e-pošta podrške (ZZPL čl. 64–65 i GDPR):**
   - Statična veb-stranica (`maliritam.com`) isporučuje se preko **Cloudflare Pages** mreže bez kolačića, bez analitičkih i reklamnih skripti i bez obrazaca za prikupljanje e-adresa. Radi tehničke isporuke i zaštite od napada (*legitimni interes*, GDPR čl. 6(1)(f) / ZZPL čl. 12), mrežna infrastruktura privremeno obrađuje IP adresu posetioca (za posetioce iz Evrope prvenstveno preko EU čvorova, uz primenu **Standardnih ugovornih klauzula — SCC** u smislu ZZPL čl. 65 i GDPR čl. 46 kada saobraćaj prolazi van EEP/Srbije).
   - Zatvoreno TestFlight testiranje koristi ograničeni javni TestFlight link kako autor ne bi prikupljao niti slao e-adrese testera.
   - Ako nam pišete e-poštom, obrađujemo vašu adresu i poruku isključivo radi odgovora na vaš upit (čuvanje na EU serveru u skladu sa ZZPL čl. 64) i brišemo rešene poruke u roku od **90 dana**. **Molimo vas da u porukama podršci nikada ne šaljete imena dece, datume rođenja niti stvarne zapise o bebi.**
10. **Opciono porodično deljenje (`Zajedno`) putem vašeg Apple iCloud naloga (`CloudKit`):**
   - Deljenje sa drugim roditeljem ili starateljem je podrazumevano **isključeno (dormantno)** — sve dok ga izričito ne uključite u aplikaciji, aplikacija ne poziva `CloudKit` niti pravi mrežne zahteve.
   - Kada ga uključite, sinhronizuju se isključivo osnovni zapisi ritma (hranjenje, pelena, spavanje, vreme na stomaku, opcioni nadimak i datum rođenja bebe, ime učesnika i kratki signali zagrljaja) unutar **vaše privatne Apple `iCloud` baze i deljene CloudKit zone** sa šifrovanim poljima (`CKRecord.encryptedValues`).
   - Privatna sekcija `Dnevna nega`, podaci za dijagnostiku i vidžet podaci **nikada** ne ulaze u `Zajedno` sinhronizaciju i ostaju isključivo na vašem telefonu.
   - Autor aplikacije nema pristup vašem `CloudKit` kontejneru, ključevima niti zapisima, i možete u svakom trenutku zaustaviti deljenje bez brisanja lokalne istorije ni na jednom telefonu.

#### Dopunski uslovi korišćenja (`sr-Latn`)

1. **Primena standardnog Apple EULA ugovora:** Korišćenje aplikacije Mali Ritam podleže standardnom ugovoru kompanije Apple za licencirane aplikacije (**Apple Standard EULA**: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`), koji je sastavni deo ovih uslova. U slučaju bilo kakvog neslaganja u pogledu licencnih prava ili položaja kompanije Apple kao trećeg lica-korisnika, primenjuje se Apple Standard EULA.
2. **Nemedicinska priroda aplikacije (isključivo lična beležnica i opšta edukacija):** Mali Ritam nije medicinsko sredstvo, ne postavlja dijagnoze, ne predlaže lečenje, ne izračunava doze niti procenjuje zdravstveno stanje deteta. Naučne kartice u sekciji `Nauka` predstavljaju opšte obrazovne sažetke javnih smernica i recenziranih studija. Pre svake odluke koja se tiče zdravlja, ishrane ili nege bebe uvek se posavetujte sa pedijatrom ili patronažnom sestrom.
3. **Obavezna provera uputstava kod ličnih beleški o nezi:** Privatna evidencija dnevne nege služi isključivo kao lični podsetnik. Roditelj ili staratelj je dužan da uvek samostalno proveri originalno uputstvo proizvođača, pakovanje i pisani savet pedijatra ili zdravstvenog radnika i da se **nikada ne oslanja isključivo na vremena ili beleške u aplikaciji** prilikom davanja suplemenata ili sredstava za negu.
4. **Ograničenje odgovornosti uz poštovanje prinudnih propisa:** U najvećoj meri dozvoljenoj merodavnim pravom, ukupna ugovorna i vanugovorna odgovornost autora aplikacije ograničena je na veći od sledeća dva iznosa: (a) ukupan iznos koji ste platili za aplikaciju u prethodnih 12 meseci ili (b) `50 EUR` (`50 USD`). **Ništa u ovim uslovima ne isključuje niti ograničava odgovornost koja se po prinudnim propisima Republike Srbije, Evropske unije (uključujući Direktivu `(EU) 2024/2853` o odgovornosti za proizvode) ili Ujedinjenog Kraljevstva ne može zakonski isključiti ili ograničiti.**
5. **Kontakt za podršku i privatnost:** `support@maliritam.com`.

---

### Privacy Policy, Supplemental Terms & Support — Little Rhythm (`en`)

**Last Updated:** December 5, 2026

**Little Rhythm** (*Mali Ritam*) is a local-first iOS companion for logging everyday infant observations (feeding, dual-side nursing timer, diapers, sleep, tummy time, and private daily care notes), visualizing 24-hour rhythm patterns (`Rhythm`), and reading peer-reviewed developmental science (`Science`). Privacy is enforced by architecture:

1. **Zero In-App Data Collection ("Data Not Collected" — Non-Controller Posture):**
   - Little Rhythm requires no user account, sign-in, email address, or mandatory profile.
   - The app contains zero analytics SDKs, crash-reporting trackers, advertising identifiers, or remote servers. Because zero infant records are sent to the developer or third parties (your entries remain on your iPhone and, if enabled in iOS, in your own encrypted iCloud or Finder backup unless you explicitly share an export via the iOS Share Sheet), the developer is **not a personal-data controller** for your on-device baby logs under the **Serbian Personal Data Protection Act (ZZPL)** or **EU/UK GDPR**.
2. **On-Device Encrypted Storage (`SQLite v3` & `FileProtectionType.complete`):**
   - All observations, optional baby profile details, private `Daily care notes`, and preferences are stored locally in an on-device **SQLite v3** WAL database (with WAL-safe pre-migration snapshots and sleep-safe `CLOCK_MONOTONIC_RAW` active timers) inside a private directory (`0o700`).
   - The database and its `-wal` / `-shm` sidecars enforce iOS **`FileProtectionType.complete`**, keeping your records encrypted whenever your iPhone is locked.
3. **Inclusion in Your Own Encrypted iPhone Backup (iCloud / Finder):**
   - To keep your history safe if you upgrade or lose your phone, your entries in the primary SQLite database (`little-rhythm.sqlite`, `-wal`, `-shm`) are included in your own encrypted iCloud or Finder/iTunes iPhone backup (`isExcludedFromBackup = false`) while keeping `FileProtectionType.complete`; we never see or have access to your backups, and our App Store privacy label stays **`Data Not Collected`**.
   - Auxiliary and temporary files (pre-migration snapshots `.pre-v*.bak`, temporary CSV, JSON/`.mrbak`, and visual exports, the lock-screen intent spool `PendingIntentOps.jsonl`, and `WidgetProjection.json`) remain excluded from device backups (`isExcludedFromBackup = true`).
   - **Tip:** If you keep iCloud and desktop device backups turned off, export a manual encrypted `.mrbak` or `.json` backup from time to time for portable recovery.
4. **Encrypted JSON Backups (`CryptoKit` AES-GCM) & Bounded On-Device Importers (`25 MB`):**
   - In **Settings -> Backup & import**, you can export a portable JSON backup (`.json`) or a passphrase-encrypted backup (`.mrbak`) using `CryptoKit` 256-bit AES-GCM and PBKDF2-HMAC-SHA256 (`600,000` iterations).
   - Importing from the Legacy Mali Ritam Web App (`.json`) or other baby-tracking apps (`.csv`, capped at `25 MB` for memory safety) runs 100% locally on your iPhone.
5. **Strict Local Isolation of Private `Daily care notes`:**
   - Personal daily care notes stay strictly on your phone and are never included in `Shift Handoff`, `For Checkup`, `Daily Postcard`, CSV exports, Home Screen Widgets, or Lock Screen Live Activities.
6. **Lock Screen Live Activities, Privacy-Safe Home Widget & Siri / Action Button Shortcuts:**
   - Optional Lock Screen timers (*Live Activities*) display strictly neutral text (`Sleep · since HH:mm` and `Nursing · Left/Right`), never baby nicknames or notes. Lock Screen intents and all 6 Siri / Action Button shortcuts enforce device authentication.
   - The optional Home Screen widget (*LatestLedgerWidget*) is off by default; when enabled, it reads only a sanitized `WidgetProjection.json` (latest times, the running sleep's start and today's counts; zero baby name, zero notes, zero daily care items), deleted immediately when disabled or erased. Its quick-log buttons work only after you unlock your iPhone and write inside the app itself.
7. **Zero-PII Diagnostics & Optional Apple OS Crash Reports:**
   - The user-copied diagnostic summary in `Settings` contains only technical metadata (app version, schema version, WAL state, feature flags, and integer counts). If you opt into *"Share With App Developers"* in iOS system settings, Apple may deliver anonymized OS crash/hang diagnostics under Apple's own Privacy Policy.
8. **Instant Full Local Erase:**
   - Permanently wipe all local records, profile details, daily care notes, active timers, pre-migration snapshots, widget projections, and temporary files at any time via **Settings -> Erase all data** (double-confirmed SQLite `DELETE` + `WAL checkpoint` + `VACUUM`).
9. **Support Website & Support Email (Serbian ZZPL Arts. 64–65 & GDPR):**
   - Our static website (`maliritam.com`) is served via **Cloudflare Pages** with zero cookies, zero analytics or tracking scripts, and zero email-capture forms. Cloudflare processes visitor IP addresses transiently for content delivery and DDoS security (*legitimate interest*, GDPR Art. 6(1)(f)), serving European traffic primarily from EU edge nodes and applying **Standard Contractual Clauses (SCCs)** (GDPR Art. 46 / Serbian ZZPL Art. 65) where edge routing crosses outside the EEA/Serbia.
   - Closed TestFlight testing uses a seat-capped TestFlight Public Link so tester email addresses are not collected by the developer.
   - Support emails are hosted on an EU-adequate provider (`ZZPL` Art. 64), used solely to answer your inquiry, and purged within **90 days** of resolution. **Please never include baby names, birth dates, or real care logs in support emails.**
10. **Optional Co-Caregiver Sharing (`Zajedno`) via Your Own Apple iCloud (`CloudKit`):**
   - Partner sharing is **dormant (off) by default** — until you explicitly opt in inside the app, Little Rhythm makes zero `CloudKit` or network calls.
   - When enabled, only core rhythm records (feeds, diapers, sleep, tummy time, optional baby nickname and birth date, caregiver display name, and brief pre-set hug pings) sync exclusively inside **your own private Apple `iCloud` database and shared CloudKit zone** using encrypted record fields (`CKRecord.encryptedValues`).
   - Private `Daily care notes`, diagnostics, and widget projections are **strictly excluded** from `Zajedno` sync and remain solely on your phone.
   - The developer has zero server access to your `CloudKit` container, encryption keys, or shared records, and either caregiver can stop sharing at any time without deleting local history on either device.

#### Custom Supplemental Terms of Use (`en`)

1. **Incorporation of Apple Standard EULA:** Your use of Little Rhythm is governed by Apple's Licensed Application End User License Agreement (**Apple Standard EULA**: `https://www.apple.com/legal/internet-services/itunes/dev/stdeula/`), incorporated herein by reference. If any conflict arises regarding license scope or Apple's third-party-beneficiary status under Apple Developer Program Schedule 2 Exhibit D, the Apple Standard EULA controls.
2. **Non-Medical Disclaimer (Personal Notebook & General Education Only):** Little Rhythm is a personal daily observation notebook and cited general developmental reference — **not** a medical device. It does not diagnose, treat, calculate doses, recommend schedules, or evaluate a child's health. Always consult your pediatrician or a qualified healthcare professional before making medical decisions.
3. **Care-Note & Label Verification Duty:** Private daily care notes are passive personal timestamps only. Caregivers must always verify physical product labels, packaging, and written clinician instructions independently and must **never rely solely on app timestamps or notes** when administering supplements, drops, or care items.
4. **Severable Liability Cap:** To the fullest extent permitted by applicable law, the developer's aggregate liability arising out of or relating to the app shall not exceed the greater of (a) the total amount paid by you for the app in the preceding 12 months or (b) `€50 EUR` (`$50 USD`) — **provided that nothing in these Supplemental Terms excludes or limits any liability that cannot lawfully be excluded or limited under mandatory EU (including Product Liability Directive `(EU) 2024/2853`), UK, or Serbian consumer or product-liability law**.
5. **Support & Privacy Contact:** `support@maliritam.com`.

---

## 2. Static HTML Snippet (`Cloudflare Pages` · Quiet Bedside Notebook `#F7F4EF` / `#121817`)

> **Superseded (2026-11-26):** The live, Calm Premium v3 site now lives in [`site/`](../site/README.md) (`/`, `/privacy/`, `/terms/`, `/feedback/`) and publishes §1 above word-for-word. The snippet below is kept for history only — do not deploy it.

Deploy the zero-dependency snippet below as `index.html` on **Cloudflare Pages** (zero cookies, zero third-party scripts) to serve the **Privacy Policy URL**, **Supplemental Terms URL**, and **Support URL**:

```html
<!DOCTYPE html>
<html lang="sr-Latn">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Mali Ritam / Little Rhythm — Privatnost, uslovi i podrška (Privacy, Terms &amp; Support)</title>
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
    h1, h2, h3 { line-height: 1.25; }
    a { color: #216052; }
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
  <span class="badge">Data Not Collected · SQLite v3 lokalno na telefonu</span>
  <h1>Mali Ritam / Little Rhythm</h1>
  <p>Politika privatnosti, dopunski uslovi i podrška · Privacy Policy, Supplemental Terms &amp; Support (v1.0 · 2026-11-24)</p>

  <section class="card" id="sr">
    <h2>Srpski (sr-Latn) — Politika privatnosti i dopunski uslovi</h2>
    <p><strong>Mali Ritam</strong> ne prikuplja, ne šalje niti deli nijedan vaš zapis o bebi. Aplikacija radi 100% lokalno na vašem iPhone uređaju, bez naloga, bez analitike i bez udaljenih servera (autor nije rukovalac vašim lokalnim zapisima u smislu ZZPL i GDPR).</p>
    <ul>
      <li><strong>Šifrovanje na uređaju (SQLite v3):</strong> Baza podataka i <code>-wal</code>/<code>-shm</code> datoteke u privatnom direktorijumu (<code>0o700</code>) koriste <code>FileProtectionType.complete</code> i šifrovani su čim je telefon zaključan.</li>
      <li><strong>Vaša šifrovana iPhone kopija:</strong> Lokalna baza uključena je u vašu sopstvenu šifrovanu iCloud ili Finder kopiju iPhone-a (<code>isExcludedFromBackup = false</code>, autor nikada nema pristup), dok pomoćne i privremene datoteke ostaju isključene (<code>isExcludedFromBackup = true</code>). Za prenosivu kopiju koristite ručni JSON, šifrovani <code>.mrbak</code> (<code>CryptoKit</code> AES-GCM, 600.000 PBKDF2 iteracija) ili CSV izvoz; lokalni uvoz ograničen je na <code>25 MB</code>.</li>
      <li><strong>Privatna dnevna nega:</strong> Lične beleške o nezi ostaju isključivo na telefonu i isključene su iz <em>Za smenu</em>, <em>Za pregled</em>, <em>Dnevne razglednice</em>, CSV izvoza, vidžeta i zaključanog ekrana.</li>
      <li><strong>Zaključani ekran, vidžet i Siri:</strong> Aktivnosti uživo prikazuju samo neutralno vreme, a opcioni vidžet čita samo poslednja vremena, početak spavanja koje traje i današnji broj zapisa (<code>WidgetProjection.json</code>) bez imena bebe i beleški.</li>
      <li><strong>Veb, anketa i e-podrška:</strong> Stranica na Cloudflare Pages ne koristi kolačiće (privremena obrada IP adrese radi bezbednosti uz SCC zaštitu po ZZPL čl. 65 / GDPR čl. 46; opciona anketa od 2 pitanja ne čuva IP). E-poruke podršci čuvaju se u EU i brišu u roku od 90 dana.</li>
    </ul>
    <h3 id="sr-terms">Dopunski uslovi korišćenja</h3>
    <p>Primenjuje se <a href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/">Apple Standard EULA</a> uz sledeće dopune: Mali Ritam nije medicinsko sredstvo, ne izračunava doze niti daje medicinske savete — uvek se posavetujte sa pedijatrom i samostalno proverite originalno pakovanje/uputstvo (nikada se ne oslanjajte isključivo na vremena u aplikaciji). U meri dozvoljenoj zakonom, odgovornost autora ograničena je na veći iznos od naknade plaćene u poslednjih 12 meseci ili 50 EUR/USD, bez isključenja odgovornosti koja je obavezna po prinudnim propisima RS, EU (Direktiva 2024/2853) ili UK.</p>
  </section>

  <section class="card" id="en">
    <h2>English — Privacy Policy &amp; Supplemental Terms</h2>
    <p><strong>Little Rhythm</strong> collects zero personal baby records. Everything stays locally on your iPhone with no account, no analytics SDKs, and no remote servers (non-controller household posture under Serbian ZZPL &amp; GDPR).</p>
    <ul>
      <li><strong>On-Device Encryption (SQLite v3):</strong> Local SQLite v3 WAL files (<code>.sqlite</code>, <code>-wal</code>, <code>-shm</code>) in private storage (<code>0o700</code>) enforce iOS <code>FileProtectionType.complete</code>.</li>
      <li><strong>Your Own Encrypted iPhone Backup:</strong> Primary database files are included in your own encrypted iCloud or Finder iPhone backup (<code>isExcludedFromBackup = false</code>; we never see them), while auxiliary and temporary files remain excluded (<code>isExcludedFromBackup = true</code>). Export manual JSON, passphrase-encrypted <code>.mrbak</code> (<code>CryptoKit</code> AES-GCM, 600k PBKDF2), or CSV backups anytime; local imports enforce a <code>25 MB</code> cap.</li>
      <li><strong>Private Daily Care Isolation:</strong> Personal care notes stay strictly local and are excluded from <em>Shift Handoff</em>, <em>For Checkup</em>, <em>Daily Postcard</em>, CSV exports, widgets, and Live Activities.</li>
      <li><strong>Lock Screen, Widget &amp; Siri Privacy:</strong> Live Activities show neutral timer text only; the opt-in Home Widget reads only a sanitized projection (latest times, the running sleep's start and today's counts).</li>
      <li><strong>Web, Poll &amp; Support Email:</strong> Served cookie-free on Cloudflare Pages (transient security IP logs under GDPR Art. 46 / ZZPL Art. 65 SCCs; optional 2-question poll drops IPs). EU-hosted support emails are purged within 90 days of resolution.</li>
    </ul>
    <h3 id="en-terms">Supplemental Terms of Use</h3>
    <p>Use is governed by the <a href="https://www.apple.com/legal/internet-services/itunes/dev/stdeula/">Apple Standard EULA</a> plus these terms: Little Rhythm is a personal observation notebook and cited educational reference, not a medical device or dosing tool — always consult your pediatrician and verify physical product labels independently. Where permitted by law, aggregate liability is capped at the greater of 12 months' fees paid or €50/$50, without limiting mandatory EU (Directive 2024/2853), UK, or Serbian consumer/product-liability rights.</p>
  </section>

  <section class="card" id="support">
    <h2>Kontakt za podršku / Support Contact</h2>
    <p>E-mail: <a href="mailto:support@maliritam.com">support@maliritam.com</a> — molimo vas da u porukama podršci nikada ne šaljete imena dece niti stvarne zapise o bebi / please never email baby names or real care logs.</p>
  </section>
</body>
</html>
```

---

## 3. App Store Connect, Review Notes & Organic ASO Guide (Release 1.0)

### 3.1 Core Storefront & Compliance Settings
- **Bundle Identifiers, App Group & iCloud Container:** `com.kljaja.littlerhythm` (App — App Group + iCloud CloudKit + Push Notifications), `com.kljaja.littlerhythm.widgets` (Widgets & Live Activities — App Group ONLY, zero iCloud/CloudKit/Push), `group.com.kljaja.littlerhythm`, and `iCloud.com.kljaja.littlerhythm` (register the App Group, iCloud Container, and both explicit App IDs manually in **iPad Safari** at `developer.apple.com` before archiving; API keys cannot create App Groups or iCloud Containers).
- **Category & Medical Device Declaration:** Primary = **`Lifestyle`**, Optional Secondary = **`Reference`**; **Regulated Medical Device Status = `No`**.
- **Age Rating (`9+` — Mandatory 2026 Matrix):** Select **`9+`** (*Health or Wellness Topics* = **`Yes`**, *Medical or Treatment Information* = **`None`** after UI copy cleanup; *Social Media* = **`No`**, *Shared Location* = **`No`**, *Dating and Relationships* = **`No`** ahead of the Jan 12, 2027 cutoff). **User-Generated Content (UGC) / Zajedno disclosure:** Answer App Store Connect prompts honestly if asked about user-entered text shared between devices: invited two-device co-parents using opt-in `Zajedno` sync (`CKShare` private invite only — zero public profiles, zero user discovery, zero open feeds) sync user-entered event notes and participant display names across their own invited Apple IDs, while hug pings use fixed presets and `Dnevna nega` / `Daily care` stays strictly device-local; *Unrestricted Web Access* = **`No`**. Avoid claiming `4+`, which triggers Guideline `2.3.6` rejections on infant wellness apps.
- **Monetization & Export/Territory Compliance (`v1.0`):** `100% Free` (`€0 / $0`), zero StoreKit / IAP entitlements linked; dormant opt-in CloudKit + `aps-environment` push entitlements are enabled solely on the main app (`com.kljaja.littlerhythm`) for optional private iCloud co-parent sync (`CKRecord.encryptedValues`, excluded from the widget extension and off by default). Keep `ITSAppUsesNonExemptEncryption = NO` in `Info.plist`, complete the App Store Connect encryption prompt honestly, and **uncheck France (`FR`)** in v1.0 territory availability until a French **ANSSI** encryption declaration is filed for `CryptoKit` `.mrbak` backups.
- **EU Digital Services Act (DSA) Rollout:**
  - **Stage A (Closed TestFlight):** Declare **`Non-Trader`** and invite the 10–30 Serbian beta families via a **30-seat TestFlight Public Link** (zero tester emails uploaded to US servers).
  - **Stage B (Public Free `v1.0`):** Submit **Individual Trader** verification using a *Pošta Srbije Poštanski fah* (biometric Serbian passport + stamped *Pošta* confirmation + certified English translation, keeping a paid natural-person Belgrade mailbox as backup) + prepaid Serbian eSIM + EU-hosted `support@` alias. If Apple's DSA review takes extra weeks, launch `v1.0` immediately in **Serbia, Bosnia & Herzegovina, Montenegro, UK, Switzerland, and US**, then enable **EU-27** once Trader P.O. Box verification clears.
- **Primary Metadata Locale:** `English (U.K.)` (`en-GB`), explicitly highlighting *"Full Serbian (Latinica, Ekavica) and English in-app interface"*. Never place Serbian copy inside the Croatian (`hr`) metadata slot.
- **App Privacy & Accessibility Nutrition Labels:**
  - **App Privacy:** **`Data Not Collected`** (`NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, `CA92.1` + `C617.1` bundled in both app and widget extension; optional `Zajedno` sync stores encrypted records exclusively in the user's private & shared Apple iCloud CloudKit zone, never collected by or accessible to the developer).
  - **Accessibility Nutrition Labels:** Enable **Dark Interface**, **Sufficient Contrast**, **Differentiate Without Color Alone**, **Larger Text**, and **VoiceOver**.
- **Screenshots, iPad Check & April 2027 Mandate:** Strip alpha channels from all app icons and screenshots (`sips -g hasAlpha` must report `no`), verify iPhone-compatibility layout on your physical **iPad** via TestFlight (App Review routinely tests iPhone apps on iPadOS), capture `6.9"` screenshots (`1260 × 2736`, synthetic data only — Lead Screenshot #1 in dark bedside mode: *"No Account · Data Not Collected · Free CSV Import & Siri Shortcuts"*, keeping competitor names strictly off store screenshots), and schedule **Xcode 27.1+ / iOS 27 SDK + iPhone Duo** (`1398 × 2034` & `2007 × 2853`) CI screenshot generation before **April 2027**.
- **Release Mode:** Select **Manually release this version**.

### 3.2 Mandatory App Store Description Footer Disclaimer (Guideline `1.4.1`)
Append verbatim at the bottom of the App Store description so metadata never fails Guideline `1.4.1`:
> **Important Non-Medical Notice:** Little Rhythm (Mali Ritam) is a personal daily observation notebook and cited developmental reference, not a medical device. It does not diagnose, treat, calculate doses, or provide medical advice. Always consult your pediatrician or a qualified healthcare professional in addition to using this app and before making any medical decisions.

### 3.3 Copy-Paste App Review Notes Template (Guidelines `2.1`, `2.3`, `1.4.1`, `1.4.2`, `2.5.19`)
> **100% Local-First Parenting Notebook (Zero Login / Zero SDKs / Optional Private iCloud Partner Sync Off by Default):**
> - **Instant Access (No Account Wall):** Launch directly into the `Home` (`Početna`) tab — no sign-up or developer server connection is used, and optional Apple iCloud (`CloudKit`) partner sync (`Zajedno`) remains strictly dormant (off) unless explicitly opted into by the user. Reviewers can verify all core logging, timer, chart, backup, and science features immediately without signing into iCloud. Switch between Serbian (`sr-Latn`) and English (`en`) anytime in top-right `Settings` (`Podešavanja`).
> - **Non-Medical Scope (Guidelines 1.4.1 & 1.4.2):** Mali Ritam records parent-entered timestamps only. It is not a medical device (`Regulated Medical Device = No`), integrates zero HealthKit APIs, and contains zero dosing calculators, medication schedules, diagnostic scores, or wake-window predictions. The `Science` (`Nauka`) tab displays static educational summaries with inline peer-reviewed university/AAP/UNICEF citations and explicit pediatrician disclaimers. `Daily care notes` (`Dnevna nega`) is a passive local timestamp note excluded from all exports, widgets, and Lock Screen views.
> - **2-Minute Verification Steps:** (1) Tap `Feed` or `Diaper` -> `Save now` (`<= 2` taps) and test the 8-second `Undo` banner; (2) Start a `Sleep` or `Nursing` timer and lock the device to inspect the neutral Lock Screen Live Activity; (3) Open `Settings -> Backup & import` to inspect local `.json`/`.mrbak` backup and offline CSV import; (4) Verify live Privacy Policy & Supplemental Terms URL linked in `Settings` and App Store Connect.

### 3.4 High-Intent Organic ASO Keyword Clusters & Custom Product Pages (`v1.0`)
> **Hard App Review Rule:** **Never** include competitor brand names (*Nara*, *Huckleberry*, *Bebbo*, *Sprout*) in App Store Connect Title, Subtitle, or 100-char Keywords fields (capture switcher queries strictly via static Cloudflare Pages migration guides linking to Custom Product Pages).

| Cluster | Target Storefronts | Recommended Keywords / Phrases | CPP & Asset Tie-In |
|---|---|---|---|
| **1. Privacy & Anti-Subscription** | US, UK, CA, AU, EU-EN | `private baby tracker, offline baby log, no account baby tracker, baby log no subscription, local baby tracker` | **CPP #1:** Lead with `"Data Not Collected"` + zero accounts + local encrypted backups. |
| **2. 3 a.m. Bedside & Hands-Free Siri** | US, UK, CA, AU, DACH-EN | `dark mode baby tracker, newborn feeding timer, breastfeeding timer, lock screen baby timer, siri baby log` | **CPP #2 / Default Storefront:** Dark `#121817` bedside visual + Live Activities + **6 free Siri / Action Button shortcuts**. |
| **3. Checkup & Routine Log** | US, UK, CA, AU | `pediatrician baby log, diaper feed sleep log, newborn daily log, tummy time tracker, expressed milk log` | **CPP #3:** Highlight clean `For Checkup` (`Za pregled`) timeline & non-anxiety sparse `"—"` charts. |
| **4. Serbian & BCMS Local + Diaspora** | RS, HR, BA, ME, DE, AT, CH | `dnevnik za bebe, pracenje dojenja, beba spavanje pelene, beleznica za bebu, dojenje tajmer, beba hranjenje` | Highlight native `sr-Latn` (Ekavica) + bilingual checkup summaries for diaspora families. |
| **5. Switcher Migration (Web SEO Only)** | Static Web / Search Only | `how to export nara baby csv, import huckleberry csv offline, private nara baby alternative` | Static Cloudflare Pages guides -> deep-link to **CPP #1** (zero competitor names in App Store Connect). |

