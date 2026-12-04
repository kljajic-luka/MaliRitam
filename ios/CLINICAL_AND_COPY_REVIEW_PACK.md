# Mali Ritam (Little Rhythm) — Paket za klinički i jezički pregled (v2.0 / Release 1.0)

Ovaj dokument je pripremljen za stručni pregled i potpis pre javnog objavljivanja aplikacije **Mali Ritam (v2.0 / Release 1.0)** u Srbiji:
1. **Pedijatar** (granica namene u 3 sloja, odsustvo medicinskih tvrdnji i doziranja, pregled taba `Nauka`, Blumbergovog dekodera, privatne sekcije `Dnevna nega`, ekrana `Za pregled` i CSV/JSON izvoza)
2. **Patronažna sestra** (praktična upotrebljivost u prvim nedeljama i mesecima do 12. meseca, primopredaja smene `Za smenu`, `Dnevna razglednica`, opcione napomene o stolici i vreme na stomaku)
3. **Lektor za srpski jezik** (ekavski izgovor, latinica sa svim dijakritičkim znacima `č ć š ž đ`, stroga rodna neutralnost, trooblična množina brojeva)

> **Status ljudske verifikacije:** Automatska provera svih 282 dvojezična ključa (`sr-Latn` + `en`), 5 naučnih članaka, 5 stavki dekodera i 18 poruka podrške (`scripts/lint-copy.py` + `90/90` Linux testova jezgra) je **PASS**; potpuni macOS `audit_copy_and_release.sh` (`LittleRhythmCoreCLIHarness` 41/41) izvršava se u `macos-26` CI / TestFlight toku. Ljudski potpisi pedijatra, patronažne sestre i lektora ostaju označeni kao **`NOT RUN (zahteva ljudski stručni potpis pre javne objave)`**.

---

## 1. Izjava o nameni i bezbednosnim granicama u 3 sloja (3-Layer Pediatric Trust Boundary)

U skladu sa `04-CLINICAL-COPY-AND-COMPLIANCE.md` i Apple App Store smernicom **1.4.1**, svaki ekran aplikacije pripada isključivo jednom od dozvoljenih slojeva:

| Sloj | Gde se nalazi u aplikaciji | Šta je dozvoljeno | Šta je STROGO ZABRANJENO |
|---|---|---|---|
| **Sloj 1: Činjenični zabeleženi unosi** | `Početna` (`Poslednji zapisi` + aktivni tajmeri), forme za unos/izmenu, `Ritam` (24h radijalni sat i 7-dnevni grafikoni), `Zapisi`, `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV/JSON izvoz, Zaključani ekran i Vidžet | Tačna zabeležena vremena, trajanja (uključujući levo/desno dojenje), opcioni način/količina (`ml`/`oz`), oznake spavanja (`Krevetac`, `Naručje`, `Kolica`, `Aktivan san`), neutralni opis stolice (`Senf žuta`, `Žuto-zelena`, `Zrnasta`, `Smeđa`), minuti za `Vreme na stomaku`, privatna lokalna evidencija `Dnevna nega` ("šta je već zabeleženo i kada", sa kategorijama `Nega kože`, `Kapi`, `Dodatak ishrani`, `Lična beleška`, `Ostalo`). | Bilo kakva procena dovoljnosti ili zdravlja (`dovoljno mleka`, `dovoljno sna`, `hidratacija potvrđena`, `sve je u redu`, `odlično napreduje`, `zdrav ritam`), odbrojavanje „prozora budnosti“, ciljne linije na grafikonima, lažne nule (`0`) za dane bez zapisa, „nizovi“ (*streaks*). |
| **Sloj 2: Opšta razvojna nauka** | Tab `Nauka`, interaktivni dekoder *„Da li je ovo normalno?“*, opcioni mikro-uvidi *„Šta bebin mozak radi sada“* na `Početnoj`, razvojne faze spavanja (0–12 meseci) u tabu `Ritam` | Opšte recenzirane naučne informacije o razvoju novorođenčeta i bezbednom snu, direktno pripisane istraživačima, univerzitetima, AAP-u i Halo Bebi / UNICEF Srbija, uz jasnu ogradu: *„Opšte naučne informacije o ranom razvoju — nisu zamena za savet pedijatra.“* | Pominjanje Netflix-a ili dokumentarca *„Babies“*, personalizovane dijagnoze („tvoja beba je zdrava“), trening sna (*sleep training*), predviđanje sledećeg podoja ili spavanja. |
| **Sloj 3: Klinički savet / Dijagnoza / Doziranje** | **Nigde u aplikaciji** | Samo neutralno upućivanje na lekara: *„Aplikacija čuva zapise, ali ne procenjuje zdravlje bebe. Ako te nešto brine, obrati se pedijatru ili patronažnoj sestri.“* + standardni AAP / Halo Beba znaci kada se odmah javiti pedijatru. | Dijagnoze, preporuke doza, unapred upisane doze u `Dnevna nega`, rasporedi, podsetnici za propuštene doze, trijaža simptoma. |

---

## 2. Registar naučnih izvora i dekodera u tabu `Nauka` (`ScienceCatalog`)

Svi tekstovi u tabu `Nauka` citiraju isključivo izvorne naučne radove i zvanične javnozdravstvene smernice (bez pominjanja trećih medijskih brendova):

### 2.1 Interaktivni dekoder ranog sna: *„Da li je ovo normalno?“* (Dr Mark Blumberg, University of Iowa)

| ID | Oznaka dugmeta (`sr-Latn`) | Mirno objašnjenje (`calmSummarySr`) | Kada proveriti sa pedijatrom (`whenToCheckSr`) |
|---|---|---|---|
| `twitches` | `Kratki trzaji prstiju ili nogu u snu` | `Česta pojava u aktivnom (REM) snu` | `Ako su pokreti ritmični, simetrični i ne prestaju pri blagom dodiru, ako se javljaju dok je beba budna ili su praćeni promenom boje kože, obratite se pedijatru.` |
| `grunts` | `Tiho stenjanje i meškoljenje` | `Uobičajen prelaz između ciklusa sna` | `Ako čujete ubrzano disanje (> 60 udaha u minuti), uvlačenje rebara, širenje nozdrva ili neprekidno stenjanje pri svakom izdahu, odmah kontaktirajte pedijatra.` |
| `smiles` | `Kratki osmesi ili grimase zatvorenih očiju` | `Rana aktivnost facijalnih puteva u REM snu` | `Kratki osmesi u snu su očekivana razvojna pojava. Ako primetite ukočenost lica ili neobične pokrete u budnom stanju, posavetujte se sa pedijatrom.` |
| `breathing` | `Neujednačen ritam disanja u kratkim talasima` | `Periodično disanje novorođenčeta u snu` | `Ako pauza u disanju traje duže od 15–20 sekundi, ili ako beba promeni boju oko usana (bledilo ili plavičast ton), odmah potražite hitnu medicinsku pomoć.` |
| `half_open_eyes` | `Poluotvoreni kapci i pokreti očiju` | `Prepoznatljiv znak aktivne (REM) faze sna` | `Ako primetite crvenilo, otok kapaka ili gust sekret iz oka kada je beba budna, obratite se pedijatru ili patronažnoj sestri.` |

### 2.2 Pet proširivih naučnih kartica (`ScienceCatalog.articles`)

1. **`fenton`** — *Zašto novorođenče još nema dnevni i noćni raspored* (Dr André Fenton i Dr Pascal Wallisch, New York University / NYU): Sazrevanje veze između hipotalamusa i moždanog stabla od 1. meseca do „cirkadijalnog mosta“ u 3–4. mesecu.
2. **`blumberg`** — *Zašto trzaji u snu pomažu razvoju mozga* (Dr Mark Blumberg, University of Iowa): Senzomotorni povratni signali tokom aktivnog (REM) sna i zašto kratko meškoljenje ne mora značiti da je beba budna.
3. **`spencer`** — *Kratke dnevne dremke i rano pamćenje* (Dr Rebecca Spencer, University of Massachusetts Amherst): Kapacitet ranog hipokampusa i uloga vretena spavanja u učvršćivanju glasova, lica i čulnih utisaka.
4. **`lampl`** — *Češći večernji podoji i skokoviti rast* (Dr Michelle Lampl, Emory University): Skokovita (*saltatorna*) biologija rasta i zašto privremeno češće traženje podoja ne znači automatski problem sa količinom mleka.
5. **`safeSleep`** — *Principi bezbednog sna i kada se javiti pedijatru* (American Academy of Pediatrics — AAP & Halo Beba / UNICEF Srbija):
   - **Pravila bezbednog sna:** Spavanje na leđima, čvrsta i ravna podloga bez mekanih predmeta, sopstveni prostor za spavanje u istoj sobi sa roditeljima, prijatna temperatura bez pregrevanja.
   - **Znaci za hitan kontakt sa pedijatrom:** Povišena temperatura (`>= 38,0 °C` kod bebe mlađe od 3 meseca), otežano ili ubrzano disanje, izrazita pospanost ili teško buđenje, uporno odbijanje hranjenja ili znaci dehidratacije.
   - **Zvanični linkovi:** `https://www.halobeba.rs/` i `https://www.aap.org/`.

---

## 3. Privatna sekcija `Dnevna nega` i `Dnevna razglednica`

### 3.1 Stroga ograda za `Dnevna nega` (`Daily care notes`)
- Prikazuje isključivo ličnu evidenciju onoga što je roditelj već uradio (*„šta je zabeleženo i kada“*).
- Uvek prikazuje bedž: **`Sačuvano samo na ovom telefonu · Lična evidencija`** i napomenu: **`Tvoja lična beleška — aplikacija ne daje doze niti rasporede.`**
- Opcione kategorije prikazane u interfejsu su strogo nekliničke: `Nega kože`, `Kapi`, `Dodatak ishrani`, `Lična beleška` (`Custom note`) i `Ostalo`.
- Šabloni (`Vitamin D`, `Pelenska krema`, `Fiziološki za nos`) samo popunjavaju naziv i kategoriju u formi pre čuvanja, bez ikakvih predefinisanih doza ili medicinskih uputstava.
- Ugrađena mirna provera od slučajnog duplog dodira ako je ista beleška nedavno već sačuvana (*„Već zabeleženo nedavno — Provera postoji samo da spreči slučajni dupli dodir — želiš li da dodaš još jedan unos?“*).
- **Potpuna izolacija privatnosti:** Stavke i unosi iz sekcije `Dnevna nega` nikada ne ulaze u `Za smenu`, `Za pregled`, `Dnevna razglednica`, CSV izvoz, Vidžet na početnom ekranu niti aktivnosti na zaključanom ekranu.

### 3.2 Rodno neutralna `Dnevna razglednica` (`FamilyPostcardFormatter`)
- Tekst koristi nadimak u nominativu kada je deljenje nadimka uključeno. U suprotnom počinje sa „Naša beba“. Ističe najduži završeni san u prikazanom periodu ili broj hranjenja. Pregled sadrži samo zabeležene kategorije i izostavlja privatnu negu i beleške.
  - Primer sa unosima: *„Mia, dan 43 na ovom svetu. Najduži san: 3 h 10 min.“* Sledeći red: *„Za 24 sata: 9 h 30 min sna, 8 hranjenja, 6 pelena.“*
  - Primer bez unosa: *„Naša beba.“* Sledeći red: *„Za 24 sata: još nema zabeleženih unosa.“*

---

## 4. Struktura CSV izvoza v2 (`mali-ritam-zapisi-YYYY-MM-DD.csv`)

CSV izvoz u verziji 2 sadrži 18 činjeničnih kolona (bez internih UUID identifikatora, bez nadimka bebe i bez stavki iz sekcije `Dnevna nega`) i zaštićen je od izvršavanja formula (`=`, `+`, `-`, `@`, `\t`, `\r`, `\n`):

```csv
schema_version,occurred_at_utc,utc_offset,entered_tz,kind,ended_at_utc,feed_method,breast_side,left_duration_sec,right_duration_sec,bottle_content,volume_ml,volume_display,diaper_type,stool_note,sleep_tags,tummy_time_min,note
2,2026-11-20T20:00:00Z,UTC+01:00,Europe/Belgrade,sleep,2026-11-21T00:30:00Z,,,,,,,,,,crib,,Mirno spavanje
2,2026-11-21T00:35:00Z,UTC+01:00,Europe/Belgrade,feed,,bottle,,,,,110,110 ml,,,,,
2,2026-11-21T02:15:00Z,UTC+01:00,Europe/Belgrade,diaper,,,,,,,,,both,mustard,,,
```

---

## 5. Obrazac za stručnu saglasnost i potpis (Reviewer Sign-Off Form — Status: `NOT RUN`)

### 5.1 Pregled pedijatra (Serbian Pediatrician Sign-Off) — `NOT RUN`
- **Ime i prezime:** ________________________________________________
- **Ustanova / Broj licence:** _______________________________________
- **Pregledana verzija:** `Mali Ritam iOS v2.0 (Release 1.0)`
- **Potvrđujem da aplikacija:**
  - [ ] Dosledno odvaja činjenične zapise (Sloj 1) od opšte razvojne nauke u tabu `Nauka` (Sloj 2) i ne daje dijagnoze niti doziranja (Sloj 3).
  - [ ] Prikazuje pravila bezbednog sna i znake za hitno javljanje pedijatru u skladu sa preporukama AAP-a i Halo Bebe / UNICEF Srbija.
  - [ ] Čuva sekciju `Dnevna nega` isključivo kao ličnu, lokalnu evidenciju bez preporuka doza ili rasporeda.
- **Status:** `[ ] Odobreno bez izmena` / `[ ] Odobreno uz predložene izmene ispod`
- **Datum i potpis:** ________________________________________________

### 5.2 Pregled patronažne sestre (Visiting Nurse / Patronažna Sestra Sign-Off) — `NOT RUN`
- **Ime i prezime:** ________________________________________________
- **Dom zdravlja / Služba:** _________________________________________
- **Pregledana verzija:** `Mali Ritam iOS v2.0 (Release 1.0)`
- **Potvrđujem da aplikacija:**
  - [ ] Olakšava roditeljima beleženje dojenja (uključujući tajmer leve i desne strane), flašice, pelena, spavanja i vremena na stomaku bez osećaja krivice.
  - [ ] Pruža jasan i koristan pregled `Za smenu`, `Za pregled` i `Dnevna razglednica` uz zaštitu privatnosti.
- **Status:** `[ ] Odobreno bez izmena` / `[ ] Odobreno uz predložene izmene ispod`
- **Datum i potpis:** ________________________________________________

### 5.3 Pregled lektora za srpski jezik (Serbian Language Editor Sign-Off) — `NOT RUN`
- **Ime i prezime:** ________________________________________________
- **Zvanje / Referenca:** ____________________________________________
- **Pregledana verzija:** `Mali Ritam iOS v2.0 (Release 1.0)`
- **Potvrđujem da su svi tekstovi (baza ključeva, 5 naučnih članaka, dekoder i 18 poruka podrške):**
  - [ ] Dosledno napisani na srpskom jeziku (ekavski izgovor, latinično pismo `sr-Latn`) sa ispravnim dijakritičkim znacima (`č, ć, ž, š, đ`).
  - [ ] Potpuno rodno neutralni u odnosu na bebu i gramatički ispravni u oblicima množine (`1 sat / 2 sata / 5 sati`, `24 sata`, `1 pelena / 2 pelene / 5 pelena`).
  - [ ] **Za proveru lektora (UX appeal PR-4, umesto uvoda iz PR #80):** „Naša beba“, „{ime}, dan {broj} na ovom svetu.“, „Najduži san: {trajanje}.“, „Hranjenja: {broj}.“, „Za 24 sata: {pregled}.“, „Za 24 sata: još nema zabeleženih unosa.“ i oblici u pregledu „{trajanje} sna“, „{broj} hranjenje / hranjenja“, „{broj} pelena / pelene“.
  - [ ] **Za proveru lektora (UX appeal PR-3):** Brzi unos hranjenja — „Podoj“ (`feed.quick.nursing`), „Flašica · %@“ sa prikazanom količinom (`feed.quick.bottleAmount`).
  - [ ] **Za proveru lektora (UX appeal PR-3):** Dobrodošlica — „Kako hranite bebu?“ (`onboarding.feeding.question`), „Dojenje“ (`profile.feeding.breastfeeding`), „Flašica“ (`profile.feeding.bottle`), „Kombinovano“ (`profile.feeding.combined`), „Izbor možeš promeniti u podešavanjima.“ (`onboarding.feeding.settingsNote`), „Prelaziš sa Nara ili Huckleberry? Uvezi istoriju“ (`onboarding.importHistory`).
- **Status:** `[ ] Odobreno bez izmena` / `[ ] Odobreno uz predložene izmene ispod`
- **Datum i potpis:** ________________________________________________
