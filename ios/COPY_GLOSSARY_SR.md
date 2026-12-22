# Serbian Ekavica / Latinica Copy Glossary & Trust Contract (v2)

> **Canonical Compliance Spec:** Reconciled for **Mali Ritam / Little Rhythm v2** (4-tab companion). See [docs/04-CLINICAL-COPY-AND-COMPLIANCE.md](docs/04-CLINICAL-COPY-AND-COMPLIANCE.md) for the full 3-Layer Pediatric Trust Boundary and peer-reviewed citation register.

All primary user-facing text is **Serbian Ekavica in Latin script (`sr-Latn`)** with complete **English (`en`)** parity, strictly **gender-neutral** (`beba`, passive/neutral constructions) so it works naturally for any parent and any baby. Keys follow `screen.component.element` for `Localizable.xcstrings` compatibility.

## 1. Brand, Tabs & Navigation Labels

| Key | Serbian (`sr-Latn`) | English (`en`) | Notes |
|---|---|---|---|
| `app.name` | `Mali Ritam` | `Little Rhythm` | Localized `CFBundleDisplayName` |
| `theme.day.name` | `Jutarnji lan` | `Morning Linen` | Warm paper `#F7F4EF` + botanical green `#216052` |
| `theme.night.name` | `Noćni mir` | `Night Calm` | Deep ink `#121817` + botanical mint `#9FD9C2` |
| `tab.home` | `Početna` | `Home` | Layered bedside ledger + fast capture |
| `tab.rhythm` | `Ritam` | `Rhythm` | 24h concentric clock, 0–12m stages & 7-day factual charts |
| `tab.science` | `Nauka` | `Science` | Peer-reviewed articles & interactive sleep decoder |
| `tab.history` | `Zapisi` | `Log` | Day-grouped chronological timeline & `Dnevna nega` |
| `screen.handoff.title` | `Za smenu` | `Shift Handoff` | Same-phone / Share Sheet factual handoff |
| `screen.checkup.title` | `Za pregled` | `For Checkup` | 24h / 3-day factual timeline + CSV |
| `screen.postcard.title` | `Dnevna razglednica` | `Daily Postcard` | Gender-neutral, sparse-safe family update |
| `screen.settings.title` | `Podešavanja` | `Settings` | Profile, theme, backups, privacy, diagnostics, erase |

## 2. Core Factual, Timer, Rhythm, Science & Care Labels (Gender-Neutral)

| Key | Serbian (`sr-Latn`) | English (`en`) | Rule |
|---|---|---|---|
| `home.empty.title` | `Prvi zapis` | `Your first entry` | First screen, zero setup wall |
| `home.empty.privacy` | `Podaci ostaju samo na ovom iPhone-u i u tvojoj rezervnoj kopiji. Bez naloga i praćenja.` | `Records stay only on this iPhone and in your own device backup. No account, no tracking.` | Backup wording follows `ADR-032` |
| `home.empty.import` | `Uvezi zapise (CSV)` | `Import history (CSV)` | Names the file type |
| `home.ledger.title` | `Poslednji zapisi` | `Latest records` | Shared notebook ledger header |
| `home.lastFeed.prefix` | `Poslednje zabeleženo hranjenje` | `Last recorded feed` | Never implies completeness |
| `home.lastDiaper.prefix` | `Poslednja zabeležena pelena` | `Last recorded diaper` | |
| `home.lastSleep.prefix` | `Poslednje zabeleženo spavanje` | `Last recorded sleep` | Never masculine participle |
| `home.empty.feed` | `Još nema zapisa za hranjenje.` | `No feed records yet.` | Neutral empty state |
| `home.empty.diaper` | `Još nema zapisa za pelenu.` | `No diaper records yet.` | Neutral empty state |
| `home.empty.sleep` | `Još nema zapisa za spavanje.` | `No sleep records yet.` | Neutral empty state |
| `feed.lastSide.memory` | `Poslednje zabeleženo:` | `Last recorded:` | Neutral fact only; never `preporučena strana` |
| `feed.mode.quick` | `Brzi unos` | `Quick log` | Default 2-tap mode |
| `feed.mode.timer` | `Tajmer dojenja` | `Nursing timer` | Live dual-side L/R timer |
| `feed.bottle.breastMilk` | `Izdojeno mleko` | `Expressed milk` | Optional bottle content |
| `feed.bottle.formula` | `Adaptirana formula` | `Formula` | Optional bottle content |
| `sleep.tag.crib` | `Krevetac` | `Crib` | Optional sleep tag |
| `sleep.tag.contact` | `Naručje` | `Contact` | Optional sleep tag |
| `sleep.tag.stroller` | `Kolica` | `Stroller` | Optional sleep tag |
| `sleep.tag.active` | `Aktivan san` | `Active sleep` | Optional sleep tag |
| `tummyTime.title` | `Vreme na stomaku` | `Tummy time` | Neutral optional care action |
| `care.section.title` | `Dnevna nega` | `Daily care notes` | Scoped strictly to private local action log (replaces legacy clinical heading) |
| `care.category.customNote` | `Lična beleška` | `Custom note` | Non-clinical UI display label (internal SQLite enum raw value stays `'medication'` for backwards compatibility) |
| `care.duplicate.title` | `Već zabeleženo nedavno` | `Already recorded recently` | Calm accidental double-tap debounce prompt (zero dosing/clinical implication) |
| `care.duplicate.confirm` | `Dodaj još jedan unos` | `Add another entry` | Explicit confirmation to bypass accidental double-tap debounce |
| `care.privacy.badge` | `Sačuvano samo na ovom telefonu · Lična evidencija` | `Stored only on this phone · Private record` | Mandatory privacy cue |
| `care.disclaimer` | `Tvoja lična beleška — aplikacija ne daje doze niti rasporede.` | `Your personal note — this app does not provide doses or schedules.` | Mandatory non-prescriptive cue |
| `care.verb.giving` | `Zabeleži davanje` | `Log given` | Action button |
| `care.verb.applying` | `Zabeleži nanošenje` | `Log applied` | Action button |
| `rhythm.clock.title` | `24-časovni sat ritma` | `24-hour rhythm clock` | Factual recorded pattern view |
| `rhythm.disclaimer` | `Prikaz sadrži samo zabeležene unose. Dani bez zapisa ne znače da se događaj nije desio.` | `This view shows recorded entries only. Days without entries do not mean nothing occurred.` | Mandatory sparse-integrity footer |
| `science.header.title` | `Nauka koja donosi mir` | `Science that brings calm` | General developmental science |
| `science.decoder.title` | `Da li je ovo normalno?` | `Is this normal?` | Interactive Blumberg sleep-behavior reference |
| `science.disclaimer` | `Opšte naučne informacije o ranom razvoju — nisu zamena za savet pedijatra.` | `General developmental science — not a substitute for pediatric advice.` | Mandatory Layer-2 separation |
| `liveActivity.sleep.started` | `Spava od %@` | `Sleeping since %@` | Neutral Lock Screen Sleep Live Activity start line (flagged for proofreader, R3) |
| `liveActivity.sleep.calmFinalHeadline` | `Spava od %@ · više od 8 h` | `Sleeping since %@ · over 8 h` | Calm final Lock Screen line after 7 h 45 m (flagged for proofreader, R3) |
| `liveActivity.sleep.calmFinalFootnote` | `Tačno vreme vidiš u aplikaciji` | `Exact time is in the app` | Calm final Lock Screen guidance after 7 h 45 m (flagged for proofreader, R3) |
| `liveActivity.sleep.stop` | `Završi san` | `End sleep` | Neutral Lock Screen Sleep Live Activity action (flagged for proofreader, R3) |
| `liveActivity.feed.switch` | `Promeni` | `Switch` | Neutral Lock Screen Feed Live Activity side switch |
| `liveActivity.feed.save` | `Sačuvaj` | `Save` | Neutral Lock Screen Feed Live Activity save action |
| `handoff.disclaimer` | `Ovo su samo zabeleženi unosi, ne ceo pregled dana.` | `These are recorded observations only, not a complete daily record.` | Required on `Za smenu` & shares |
| `checkup.disclaimer` | `Prikaz sadrži samo ono što je zabeleženo.` | `This view shows only what was recorded.` | Required on `Za pregled` |
| `health.disclaimer` | `Aplikacija čuva zapise, ali ne procenjuje zdravlje bebe. Ako te nešto brine, obrati se pedijatru ili patronažnoj sestri.` | `This app stores your notes and does not evaluate your baby's health. If anything concerns you, contact a pediatrician or visiting nurse.` | Required in Onboarding, `Nauka`, Settings |

## 3. Forbidden Copy (Must Never Appear Anywhere in Production Code or Strings)

Automated CI verification fails if any of the following appear in `LittleRhythmCore`, `LittleRhythmApp`, `LittleRhythmWidgets`, or `Localizable.xcstrings`:

- **Gendered baby terms:** `spavao`, `spavala`, `jeo`, `jela`, `utonuo`, `utonula`, `dečak`, `devojčica`, `sin`, `ćerka`, `muško`, `žensko`, `napredovao`, `napredovala`, `dobio`, `dobila`, `njegov mozak`, `njen mozak`, `za našeg dečaka`.
- **Clinical / reassurance / diagnostic / prescriptive claims:** `sve je u redu`, `hidratacija potvrđena`, `siguran dokaz`, `dovoljno mleka`, `dovoljno sna`, `odlično napreduje`, `zdrav ritam`, `doza`, `dijagnoza`, `terapija` (`terapije`/`terapiju`/`terapijom`/`terapiji`/`terapijama`), `therapy`, `lek` (`leka`/`leku`/`lekom`/`lekovi`/`lekova`/`lekove`), UI-rendered `medication`/`medications`, `Nega i terapija`, `Care & therapy`, `preporučena strana`, `cilj`, `prozor budnosti`, `trening sna`, `sit je i odmoran`.
- **Third-party documentary branding:** `Netflix`, `dokumentarac „Babies”`, `serijal „Babies”` (cite peer-reviewed researchers, universities, AAP, and Halo Beba / UNICEF Serbia directly).
- **Pressure / streak / guilt language:** `niz`, `propustila`, `kasniš`, `obavezno`, `moraš danas`, `Niste zabeležili ništa već`.

*ADR-022 Lexical Lock & Backwards Compatibility:* All user-facing clinical labels (`Nega i terapija`, `Care & therapy`, `Lek`, `Medication`) are permanently banned from UI strings and `Localizable.xcstrings`. Only the internal SQLite/JSON raw enum value `CareCategory.medication` (`"medication"`) and `LegacyWebImporter` import mapping remain intact in storage/import code for seamless upgrade compatibility.

## 4. Pre-Launch Human Sign-Off Register

| Reviewer Role | Scope | Status | Date / Version |
|---|---|---|---|
| Serbian Pediatrician | Intended use, 3-layer boundary, `Nauka` articles, Blumberg decoder, stool notes, safe sleep/red flags, `Dnevna nega` framing, `Za pregled` & CSV headers | Pending (before external beta) | — |
| Patronažna sestra | Practical recall, `Za smenu`, `Za pregled`, `Dnevna razglednica` usefulness | Pending (before external beta) | — |
| Serbian Language Editor | Ekavica, Latinica diacritics, 3-form plurals, strict gender neutrality across all 4 tabs | Pending (before external beta) | — |
