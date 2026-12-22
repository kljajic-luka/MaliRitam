# Mali Ritam — Pilot Kit (Wave 1 & Wave 2)

> **Owner:** Drafted by the agents (`Founder Decision #13` #4/#6/#8, `Founder Decision #14` #6, `Founder Decision #16`, `Founder Decision #21`) · Run by the **founder's assistant** (and founder) during **Wave 1** (5 close moms, ~1 week) and **Wave 2** (10–15 moms in January).
> **Gate before sending invites:** Complete [`READINESS.md`](READINESS.md) and the founder's own iPhone pass ([`FOUNDER_IPHONE_SCRIPT.md`](FOUNDER_IPHONE_SCRIPT.md) + [R10 checklist](../plans/2026-12-01-r10-founder-iphone-checklist.md)).
> **Hard privacy rule (always on):** Use a **30-seat TestFlight Public Link** shared privately in Viber/WhatsApp (so the developer never collects or uploads tester email addresses to App Store Connect; EU DSA **`Non-Trader`** for closed TestFlight). **Never** paste tester names, emails, baby names, birth dates, or real `Dnevna nega` screenshots into GitHub Issues or AI sessions.

---

## 1. Pilot Success Criteria (`Founder Decision #13` #6)

Track these three numbers anonymously across Wave 1 + Wave 2 (e.g. `Mom #1`..`Mom #20`, zero real names in repo):

| Metric | Target | Wave 1 (`n = 5`) | Wave 2 (`n = 10–15`) |
|---|---|---|---|
| **Data loss incidents** (vanished entries, broken restore, lost timer) | **`0`** (hard stop if > 0) | *pending* | *pending* |
| **Still logging on Day 14** | **`>= 60%`** | *pending* | *pending* |
| **"Would keep using at 3 a.m."** (Day 14 / Day 21 check-in) | **`>= 70%`** | *pending* | *pending* |

**Wave 2 clinical gate (`FD #13` #4):** Pediatrician skim of `Nauka` ([`../../ios/CLINICAL_AND_COPY_REVIEW_PACK.md`](../../ios/CLINICAL_AND_COPY_REVIEW_PACK.md)) completes **before Wave 2** begins.

---

## 2. TestFlight Metadata — Copy-Paste into App Store Connect (`Build #1`)

### App Description / Beta App Description (`en-GB` primary slot, bilingual note)
> Mali Ritam (Little Rhythm) is a calm, 100% local iOS notebook for newborn feeding, sleep, diapers, tummy time, and private daily care notes — with full Serbian (Latinica, Ekavica) and English in-app support. No account, no trackers, Data Not Collected.
>
> Important Non-Medical Notice: Mali Ritam is a personal daily observation notebook and cited developmental reference, not a medical device. Always consult your pediatrician or visiting nurse before making any medical decisions.

### "What to Test" (`v1.0.0-beta.1` — `sr-Latn` + `en`)
> **Srpski:** Hvala što testiraš Mali Ritam (Build #1)! Isprobaj svakodnevno beleženje hranjenja, pelena i spavanja (posebno noću jednom rukom), zaključani ekran dok traje spavanje, vidžet na početnom ekranu (`Podešavanja → Vidžet poslednjih zapisa na početnom ekranu`), 24-časovni krug u `Ritam`, čitanje u `Nauka` i šifrovanu rezervnu kopiju (`Podešavanja → Rezervna kopija i uvoz`).
> **Privatnost:** Molimo te da u TestFlight povratnim porukama ili snimcima ekrana nikada ne šalješ ime bebe ni privatne beleške iz `Dnevne nege`.
>
> **English:** Thank you for testing Little Rhythm (Build #1). Please try one-handed day/night logging (feeds, diapers, sleep), Lock Screen sleep timer, the optional Home Screen widget (`Settings → Home Screen latest-records widget`), the 24-hour `Ritam` ring, `Nauka` reading, and encrypted backups (`Settings → Backup & import`).
> **Privacy reminder:** Please never include baby names or private `Daily care notes` in TestFlight feedback or screenshots.

---

## 3. Ready-to-Send Invite Message (Viber / WhatsApp — Wave 1)

Send individually or in a small closed group (replace `<TESTFLIGHT_PUBLIC_LINK>` once generated in App Store Connect):

> Ćao! Napravili smo **Mali Ritam** — mirnu iPhone beležnicu za praćenje hranjenja, spavanja i pelena (bez naloga, bez reklama, svi zapisi ostaju samo na tvom telefonu).
>
> Mnogo bi nam značilo da je isprobaš nedelju–dve onako kako ti stvarno odgovara, posebno noću jednom rukom:
> 1. Instaliraj besplatnu Apple aplikaciju **TestFlight** sa App Store-a (ako je već nemaš).
> 2. Otvori ovaj link i dodirni **Install**: `<TESTFLIGHT_PUBLIC_LINK>`
> 3. Koristi je potpuno opušteno — ne postoji „tačan“ način korišćenja.
>
> **Mala napomena za privatnost:** TestFlight ponekad nudi da pošalješ snimak ekrana kad prijavljuješ utisak — molimo te da **nikada ne šalješ snimak na kom se vidi ime bebe ili tvoje privatne beleške iz Dnevne nege** (samo nam napiši u poruci šta se desilo, ili pošalji tehničku dijagnostiku bez ličnih podataka iz `Podešavanja → Pošalji utisak autoru`).
>
> Javićemo ti se kratko posle 7 dana sa nekoliko brzih pitanja. Hvala ti od srca!

---

## 4. Ten-Minute Silent Observation Protocol (3–5 Wave 1 Moms)

Because Mali Ritam has **zero analytics SDKs** (`Data Not Collected`), live observation is how we catch Day-1 friction (`ios/GLAVNI_KOMPAS.md` §3):

- **Recruitment rule (`FD #25`):** Across Wave 1 + Wave 2, include **at least 2 two-parent households** where both parents care for the baby at night, so the lack of partner sync (planned for `v1.1`) is tested honestly rather than guessed.
- **Privacy rule:** Use **synthetic sample entries** during the 10-minute session (no real baby name or `Dnevna nega` notes on screen; do not record screens with personal data).
- **Golden rule of silence:** Ask the mom to think aloud and **do not jump in to explain** when she pauses. Any hesitation `> 5 seconds` is an exact friction point to log anonymously.
- **5 tasks (~10 min total):**
  1. First launch without instructions (does she find the three pads on `Početna` in `< 20 s`? Builds up to `1.0.0-beta.2` show Welcome first).
  2. Log one feed or diaper with **one hand** + try **`Poništi`** on the Undo pill.
  3. Start a sleep or nursing timer, lock the iPhone, and inspect the Lock Screen Live Activity.
  4. Find **`Za smenu`**, Night toggle, and see if she notices **`Podešavanja`** (widget / backup).
  5. Open **`Ritam`** and **`Nauka`** — ask what she thinks each element means without prompting.

---

## 5. Day-7 & Day-21 Check-In Questions (Assistant Script)

Keep check-ins warm, brief (2–3 minutes via Viber/WhatsApp voice or text), and **non-leading**:

### Day-7 Check-In (7 short questions)
1. **3 a.m. reality:** *Kako ti je bilo beleženje hranjenja, pelene ili spavanja noću, jednom rukom? Da li je nešto trajalo predugo ili smetalo očima?*
2. **Instant clarity:** *Da li te je neki ekran, dugme ili izraz zbunio na prvi pogled?*
3. **Ritam intent (`FD #14` #6 — NEVER ask "Do you compare days?"):** *Kad si poslednji put otvorila `Ritam`, šta si tražila?* *(Follow up only if she mentions the ring/strip: „Da li ti je 24-časovni krug i spisak 7 dana odmah bio jasan?”)*
4. **Multi-caregiver check (`FD #14` #6):** *Da li je još neko (partner, baka, dadilja) ove nedelje trebalo da zabeleži ili proveri bebin dan? Kako ste to rešili?*
5. **Reassurance (`FD #16`):** *Da li te je aplikacija smirila? Postoji li neki broj za koji si poželela da ti neko objasni „da li je ovo u redu?“*
6. **One thing to fix:** *Ako bismo sutra smeli da popravimo samo jednu sitnicu za tebe, šta bi to bilo?*
7. **Night surprises (`FD #25` night polish):** *Da li te je aplikacija noću ikada iznenadila — svetlom, vibracijom ili nečim što se pomerilo?*

### Day-21 Final Check-In (6 short questions)
1. **3 a.m. keeper & recommendation (`FD #13` #6):** *Da li i dalje beležiš i da li bi nastavila da koristiš Mali Ritam u 3 ujutru i preporučila ga drugarici koja dobija bebu? Zašto da ili zašto ne?*
2. **Ritam after 3 weeks (`FD #14` #6):** *Kad si poslednji put otvorila `Ritam`, šta si tražila i da li ti je ekran odmah odgovorio na to?*
3. **Family sharing (`Za smenu` / `Za pregled` / `Razglednica`):** *Da li si delila `Za smenu`, `Za pregled` ili `Dnevnu razglednicu` — i kako je reagovao partner, baka ili pedijatar?*
4. **Future multi-device pulse (no PII):** *Ako još neko prati bebine unose pored tebe, koji telefon koristi (iPhone ili Android)?*
4a. **Partner sync weight (`FD #25`, two-parent households only):** *Da li ste poželeli da i drugi roditelj na svom telefonu vidi iste unose? Koliko bi vam to značilo, od 1 (nimalo) do 5 (presudno)?*
5. **Optional nursery-sensing gut check (`FD #21`):** *Kad bi aplikacija (100% lokalno na telefonu, bez slanja zvuka bilo gde) umela samo da zabeleži trenutak kad beba zaplače noću, da li bi ti to bilo umirujuće ili nametljivo?*

---

## 6. Bug & Feedback Triage Discipline (During Pilot)

- **Log anonymously:** File bugs/friction via GitHub Issues (`.github/ISSUE_TEMPLATE/bug_report.yml` or `beta_feedback.yml`) using tester IDs (`W1-M1`..`W1-M5`) only.
- **If a mom hits a bug or vanishing timer:** Ask her to open **`Podešavanja → Pošalji utisak autoru`**, toggle **`Dodaj tehničku dijagnostiku (zapisi rada i padovi)`** ON, check the preview (zero names/notes), and share the zero-PII text via Viber/WhatsApp or `support@maliritam.com`.
- **Scope discipline:** During Wave 1–2, ship fixes **only** for real bugs, data-safety risks, or clear 3 a.m. friction. Park every new feature idea in `.github/ISSUE_TEMPLATE/feature_parking.yml` so the pilot stays calm and focused.
