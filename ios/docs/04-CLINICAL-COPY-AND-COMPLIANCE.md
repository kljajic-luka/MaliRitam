# 04 — Clinical Trust Boundary, Copy Contract & Compliance Specification (v2)

This document is the binding safety, language, clinical-review, and App Store compliance contract for **Mali Ritam / Little Rhythm**. Any string, UI element, chart label, or export that violates this contract is a **release blocker**.

---

## 1. The Three-Layer Pediatric Trust Boundary

To provide moms genuine calm and developmental knowledge **while staying safely outside medical-device / Apple Review Guideline 1.4.1 diagnosis claims**, every surface in the app belongs to exactly one layer:

| Layer | Where It Lives | Permitted | Strictly Prohibited |
|---|---|---|---|
| **Layer 1: Recorded Observation** | `Početna` ledger, Capture/Edit sheets, `Ritam` clock & 7-day charts, `Zapisi`, `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV/JSON exports, Live Activities, Home Widgets | Exact recorded timestamps, durations, optional method/side/volume, sleep tags, neutral stool appearance tags, tummy time minutes, private `Nega i terapija` action timestamps ("šta je zabeleženo i kada"). Explicit empty labels (`Još nema zapisa`, `Nema zapisa za ovaj period`). | Any adequacy/health judgment computed from logs (`dovoljno mleka`, `dovoljno sna`, `hidratacija potvrđena`, `sve je u redu`, `odlično napreduje`), wake-window countdowns, daily targets, goal lines on charts, fake `0` counts on sparse days, streaks, or guilt prompts. |
| **Layer 2: General Developmental Science Education** | `Nauka` tab, Interactive *"Da li je ovo normalno?"* sleep-behavior decoder, opt-in collapsible contextual Brain Micro-Insights on `Početna`, `Ritam` 0–12m developmental stage descriptions | General peer-reviewed newborn biology & safe-sleep information attributed directly to researchers, universities, AAP, and Halo Beba / UNICEF Serbia. Clear separation from personal logs (`Opšte naučne informacije — ne procenjuju zdravlje tvoje bebe`). | Claiming Netflix *"Babies"* affiliation/endorsement; personalizing into clinical verdicts ("tvoja beba je zdrava"); automated sleep training; predicting next feed/sleep; replacing pediatric care. |
| **Layer 3: Clinical Advice / Diagnosis / Dosing** | **Nowhere in the app** | Only neutral escalation wording: `Aplikacija čuva zapise, ali ne procenjuje zdravlje bebe. Ako te nešto brine, obrati se pedijatru ili patronažnoj sestri.` + standard AAP/Halo Beba emergency red-flag checklist in `Nauka`. | Diagnosis, dosing recommendations, dose presets in `Nega i terapija`, medication schedules, catch-up reminders for missed items, symptom triage logic, intake thresholds. |

---

## 2. Gender-Neutral Serbian (`sr-Latn`) & English (`en`) Copy Rules

1. **Primary Script & Dialect:** Serbian **Ekavica in Latin script (`sr-Latn`)** with proper diacritics (`č ć š ž đ`). Never substitute ASCII approximations (`c`, `s`, `z`, `dj`).
2. **Full Bilingual Parity:** Every screen, article, decoder item, care template, error message, accessibility label, and export header MUST have natural, idiomatic `sr-Latn` AND `en` copy stored in `Localizable.xcstrings` / structured `ScienceCatalog` resources.
3. **Strictly Gender-Neutral Baby References:**
   - **Forbidden gendered baby forms:** `spavao`, `spavala`, `jeo`, `jela`, `utonuo`, `utonula`, `dečak`, `devojčica`, `sin`, `ćerka`, `muško`, `žensko`, `napredovao`, `napredovala`, `dobio`, `dobila`, `njegov mozak`, `njen mozak`, `za našeg dečaka`.
   - **Approved neutral phrasing:** `beba`, `bebin mozak`, `spavanje je trajalo`, `zabeleženo hranjenje`, `beba trenutno spava`, `na pravom ste putu`, `mali izveštaj za našu bebu`.
   - Note: Addressing the primary reader softly (`tvoj mir`, `ako te nešto brine`, `tvoja lična beleška`) is fine; avoid unnecessarily gendered assumptions in shared caregiver surfaces (`Za smenu`).
4. **Serbian 3-Form Pluralization:** Reuse `SerbianFormatter` (`one` / `few` / `many` rules: `1 sat`, `2–4 sata`, `5+ sati`; `1 pelena`, `2–4 pelene`, `5+ pelena`; `1 minut`, `2–4 minuta`, `5+ minuta`) across all new Rhythm, Tummy Time, Postcard, and Care surfaces.

### 2.1 Updated Lexicon Boundaries (Reconciling `Nega i terapija` & `Nauka`)

| Term / Pattern | Status | Rule |
|---|---|---|
| `Nega i terapija` (section/filter name) | **Allowed (Scoped)** | Permitted **strictly** as a private, user-authored local record of actions already taken (`šta je već zabeleženo i kada`). Must display neutral badge `Sačuvano samo na ovom telefonu · Lična evidencija` and `Aplikacija ne daje doze niti rasporede`. |
| `Uputstvo koje si dobila od pedijatra (tvoja beleška)` | **Allowed (Scoped)** | Strictly optional user-typed note field; zero prefilled medical dosing text. |
| `Vreme na stomaku` (Tummy Time) | **Allowed** | Neutral motor-play duration log (`+3 min` or custom); never shows `0 min` warning or mandatory daily quota. |
| `Dnevna razglednica` (Family Postcard) | **Allowed (Rewritten)** | Must be strictly gender-neutral and sparse-safe — mentions ONLY categories with actual recorded entries in the last 24h and never includes `Nega i terapija` or clinical claims like *"sit je i odmoran"* / *"dovoljno mleka"*. |
| `prozor budnosti`, `preporučena strana`, `cilj`, `hidratacija potvrđena`, `siguran dokaz`, `dovoljno mleka`, `dovoljno sna`, `sve je u redu`, `odlično napreduje`, `zdrav ritam`, `doza`, `dijagnoza`, `trening sna`, `niz`, `propustila`, `kasniš`, `Netflix`, `dokumentarac „Babies”` | **STRICTLY FORBIDDEN** | Automated CI grep check (`forbidden-copy-audit`) fails builds if any forbidden term appears in `LittleRhythmCore`, `LittleRhythmApp`, `LittleRhythmWidgets`, or `Localizable.xcstrings` (outside test assertions validating the audit!). |

---

## 3. Peer-Reviewed Attribution Register (`Nauka` Tab)

All educational content in `ScienceCatalog` cites original scientific & public-health sources directly — **zero** Netflix trademark or documentary endorsement language:

| Article ID | Topic | Primary Attribution | Key Educational Scope |
|---|---|---|---|
| `fenton` | Why newborns do not yet have a day/night schedule | Dr. André Fenton & Dr. Pascal Wallisch, New York University (NYU) | Large-scale infant sleep-log research; gradual hypothalamus–brainstem circadian maturation from Month 1 through Month 3–4. |
| `blumberg` | Active sleep, twitches, grunts & sleep smiles (+ 5-item Interactive Decoder) | Dr. Mark Blumberg, University of Iowa | Sensorimotor feedback ("sonar" twitches) during active/REM newborn sleep; noisy sleep physiology; paired with clear red-flag check guidance. |
| `spencer` | Short daytime naps & early memory consolidation | Dr. Rebecca Spencer, University of Massachusetts Amherst | Small infant hippocampus capacity and role of sleep spindles in consolidating early sensory/voice/face learning. |
| `lampl` | Frequent evening feeds & saltatory growth spurts | Dr. Michelle Lampl, Emory University | Saltatory (step-like) infant growth biology and why temporary phases of more frequent feeding commonly occur around growth transitions (without diagnosing supply!). |
| `safe_sleep` | Safe sleep principles & when to contact a pediatrician | American Academy of Pediatrics (AAP) & Halo Beba / UNICEF Serbia | Back to sleep on a firm, flat, clear separate sleep surface in the parent's room; clear fever (>= 38.0 °C under 3 months), lethargy, breathing difficulty, and feeding-refusal escalation signs. Verified external links (`https://www.halobeba.rs/`, `https://www.aap.org/`). |

*Clinical Review Gate:* Before external TestFlight beta or App Store submission, the full `sr-Latn` string catalog, `ScienceCatalog` articles, Blumberg decoder wording, stool appearance notes, `Dnevna razglednica` templates, `Za pregled` & CSV headers must be reviewed and signed off by:
1. A **Serbian Pediatrician** (intended use, clinical boundary, red-flag wording, safe sleep alignment with local practice).
2. A **Patronažna sestra** (visiting nurse — practical newborn recall & checkup usefulness).
3. A **Serbian Language Editor** (Ekavica, Latinica diacritics, plural forms, gender neutrality).

Sign-offs are recorded in [../CLINICAL_AND_COPY_REVIEW_PACK.md](../CLINICAL_AND_COPY_REVIEW_PACK.md).

---

## 4. App Store Review, Privacy & Legal Governance Checklist

### 4.1 Apple App Store Review Guidelines
- **1.4.1 (Physical Harm / Medical Claims):** Satisfied by the 3-Layer Trust Boundary, zero diagnosis/adequacy verdicts, explicit non-clinical disclaimers on Onboarding, `Nauka`, `Za smenu`, `Za pregled`, `Nega i terapija`, and Settings.
- **2.1 (App Completeness):** Every flow works offline out of the box with zero login required. Reviewer notes document how to test all 4 tabs, timers, `Nega i terapija`, backup/restore, and Live Activities using synthetic walkthrough steps.
- **4.2 (Minimum Functionality):** Fully native SwiftUI experience with `Canvas` radial clock, `Charts`, `CoreHaptics`, `ActivityKit` Live Activities, `WidgetKit`, `AppIntents`, and `CryptoKit` encrypted backups.
- **5.1.1 (Data Collection & Privacy) & 5.1.1(ix) (Entity Verification):**
  - Release 1 collects **zero off-device data** (`Data Not Collected` in App Store Connect Privacy Nutrition Label; verified `PrivacyInfo.xcprivacy` with zero tracking domains and declared required-reason APIs if any).
  - Verify Individual vs Organization Apple Developer enrollment eligibility before paying the annual membership fee (especially if Release 2 cloud sync is planned).
- **Storefront Metadata Strategy (Serbia-First):**
  - Publish to Serbia storefront first. Because Apple App Store Connect uses `English (UK)` as Serbia's default metadata locale (and does not list Serbian as a metadata locale), supply crisp `en-GB` store metadata explicitly stating *"Full Serbian (Latinica) and English in-app interface"* paired with synthetic Serbian screenshots. Never mislabel Serbian text as Croatian.
- **Manual Release Only:** Configure App Store Connect with **Manually release this version** (never auto-release or preorder). Public release requires explicit owner sign-off after clinical + legal + hardware QA completion.

### 4.2 Legal & Data Protection Notes (Serbia ZZPL & Future EU/Germany Expansion)
- **Release 1 (Local-Only):** Still requires a hosted Privacy Policy URL & Support URL (updated from [../PRIVACY_AND_APP_STORE_PACK.md](../PRIVACY_AND_APP_STORE_PACK.md) to reflect JSON backup/restore, Legacy Web import, Dual Live Activities, and Opt-In Privacy-Safe Widget projection), plus legal review of any support email flow (support alias must explicitly instruct parents never to email real baby logs).
- **Release 2 (Cloud Sync) & EU/Germany Expansion Gate:** Requires qualified Serbian counsel review under Serbia's *Zakon o zaštiti podataka o ličnosti* (Official Gazette 87/2018 — lawful basis, Art. 17 special-category health data assessment, Art. 54 DPIA, processor DPA, retention/erasure including backups) and EU GDPR / Apple DSA trader-status review before targeting EU storefronts or enabling cloud accounts.
