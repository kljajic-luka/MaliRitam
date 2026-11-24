# Mali Ritam — Glavni kompas projekta (Jedino živo mesto istine)

> **Čemu služi ovaj dokument:** Ovo je jedina stranica koju treba da otvoriš na početku svake radne nedelje. Za 60 sekundi pokazuje šta je stvarno gotovo, šta radimo tačno sada (1–3 mala koraka), šta čeka ljudsku proveru i koja pravila nas čuvaju od gubljenja kontrole.

**Poslednje ažuriranje:** 24. novembar 2026.  
**Trenutna faza:** Aplikacija 1.0 je 100% izgrađena i proverena na `main` (`PR #1–#19` spojeni, **0 otvorenih PR-ova**); pošto je MacBook trenutno u kvaru (**samo iPad + iPhone**), test na tvom iPhone-u ide **bez Mac-a preko GitHub oblaka i TestFlight-a** kada budeš spreman  
**Ritam rada:** Jedan kratak razgovor = jedan mali zadatak = čisto zatvaranje četa (`1 Goal = Hard Stop`)  
**Prvi veliki prag:** Lični test na tvom iPhone-u preko TestFlight-a (3–5 noći), zatim zatvoreno testiranje sa **10–30 stvarnih mama i porodica u Srbiji**, pa javna objava u Apple prodavnici.

---

## 1. Stanje projekta danas (pregled za 60 sekundi)

| Oblast | Trenutni status | Šta to tačno znači u praksi |
|---|---|---|
| **Srce aplikacije i tajmeri (`ADR-020`, `ADR-021`)** | **GOTOVO I PROVERENO (`main`)** | Svih 81 Linux testova jezgra, otporni tajmeri za spavanje i dojenje, snimak baze pre nadogradnje, 41 jezičko-bezbednosna provera i 36 provera kontrasta prolaze bez greške. |
| **Sva 4 ekrana aplikacije (`Početna`, `Ritam`, `Nauka`, `Zapisi`)** | **100% IZGRAĐENO ZA v1.0** | Svi ekrani, tajmeri, privatna `Nega i terapija`, `Za smenu`, `Za pregled`, `Dnevna razglednica`, šifrovana rezervna kopija i uvoz zapisa su završeni i provereni na iOS 26 simulatoru. |
| **Vizuelna i pristupačna provera ekrana (iOS 26 simulator)** | **100% PROVERENO (`PR #12` spojen)** | Svih **11 slika ekrana**, sva **4 taba uživo sa proverom kontrasta** i ceo tok unosa do najkrupnijih slova (`AX5`) prolaze bez greške i odsecanja. |
| **Koordinacija sesija i zaštita od vrtenja u krug** | **SREĐENO (`PR #16` spojen, `0` otvorenih PR-ova)** | Uvedeno pravilo **„1 zadatak = kraj četa“** i zapisano da trenutno koristiš **samo iPad i iPhone (bez MacBook-a)** — agenti više ne traže Mac komande niti ponavljaju već donete odluke. |
| **Lični test na tvom iPhone-u (bez MacBook-a)** | **ARHITEKTURA ZAKLJUČANA (`ADR-022`)** | Sa **iPad-a (Safari)** otvaraš Apple Developer nalog (`$99`/god), registruješ App Group i trajni `.p12` sertifikat (zaštita od Apple `ITMS-90035` greške sa slovom `ć`), a GitHub oblak šalje aplikaciju pravo na **TestFlight**. |
| **Pravni, poreski i komercijalni plan (`ADR-022`)** | **100% ZAKLJUČANO (`#1, #2, #3, #5, #6`)** | Zaključani su uzrast `9+`, isključenje Francuske dok se ne prijavi ANSSI, **Cloudflare Pages** + dopunski uslovi uz Apple EULA, **javni TestFlight link (30 mesta)** bez slanja mejlova, prelazak na naziv *„Dnevna nega“*, kao i `v1.1` Pro (`$9.99` za Srbiju, bez `watchOS`-a, uz rutinski iCloud `CKShare` i pumpanje). |
| **Potpisi pedijatra, patronažne sestre i lektora** | **NIJE URAĐENO (Faza 2–4)** | Gotov paket za pregled je spreman; šaljemo ga paralelno sa pilotom za mame, a sva tri potpisa + kratku proveru advokata tražimo pre javne objave. |

---

## 2. Šta radimo tačno sada (Jedan po jedan kratak čet — bez preklapanja)

1. **[Sledeći glavni korak — Milestone 2 (`ci/testflight-cloud-upload`, Nalog C, `$0` izrada)]** Pravimo potpuno spreman GitHub Actions tok za slanje na TestFlight bez Mac-a (trajni `-legacy` `.p12` + provera slova `ć` i ikonica) i kratko uputstvo korak-po-korak za iPad Safari.
2. **[Pre javne objave u prodavnici — 2 male zaštitne dorade u kodu (`$0` na Linux-u)]** (a) Dodajemo zaštitni red (`PendingIntentOps.jsonl`) za tajmere na zaključanom ekranu kada se klikne sa Apple Watch-a u mraku; (b) menjamo natpis *„Nega i terapija“* u mirnije *„Dnevna nega“* kako Apple pregled ne bi pomislio da je u pitanju medicinska aplikacija.
3. **[Paralelno kad god ti odgovara]** Možeš poslati gotov [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) pedijatru, patronažnoj sestri i lektoru.

---

## 3. Plan od kraja do kraja (4 faze · 8 nedelja · par sati nedeljno)

### Faza 1 (Nedelje 1–2): Zaključavanje osnove i lični test u 3 ujutru
**Šta radimo:**
- Pregledamo svih 11 slika ekrana (mali i standardni iPhone, dan i noć, krupan tekst) i ispravimo svaku vizuelnu sitnicu ako se pojavi.
- Zaključamo početnu čistu verziju iPhone projekta i sačuvamo je na privatnom GitHub-u (stari veb prototip ostavljamo potpuno po strani).
- Pošaljemo aplikaciju iz GitHub oblaka pravo na **TestFlight** na tvoj iPhone (dok je MacBook u kvaru — bez potrebe za kablom) i ti je testiraš 3–5 dana po [Vodiču za testiranje na telefonu](QA_DEVICE_RUNBOOK.md): unos u 2 dodira jednom rukom, noćni izgled u mraku, tajmeri na zaključanom ekranu, vidžet, rezervna kopija i brisanje.

**Tačka provere za prelazak u Fazu 2:**
- Ti lično potvrđuješ: *„Aplikacija je mirna, brza, ne bode oči noću i nemam stid da je pošaljem bliskim mamama.“*

---

### Faza 2 (Nedelje 3–4): Priprema za prvih 10–30 mama (minimalan trošak)
**Šta radimo:**
- **Besplatna javna postavka (`0 €` na Cloudflare Pages):** Postavimo dvojezičnu stranicu privatnosti, dopunskih uslova (uz Apple Standard EULA) i podrške iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md) na **Cloudflare Pages** (bez kolačića), otvorimo EU e-mail za podršku i anonimnu anketu od 2 pitanja o telefonu partnera.
- **Apple nalog i TestFlight (`Non-Trader` u test fazi):** Otvoriš plaćeni Apple Developer nalog (`$99`/god kao fizičko lice), označiš `Non-Trader` za TestFlight i podeliš **ograničeni javni TestFlight link (do 30 mesta)** u zatvorenoj Viber/WhatsApp grupi (tako nikada ne šaljemo mejlove mama na američke servere). Paralelno predaš zahtev za *Poštanski fah* i eSIM za kasniji EU `Trader` status.
- **Stručni pregled paralelno:** Pošaljemo gotov [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) pedijatru, patronažnoj sestri i lektoru za srpski jezik, kako bi njihov pregled tekao dok mame testiraju.

**Tačka provere za prelazak u Fazu 3:**
- TestFlight instalacija radi bez greške na tvom telefonu (i na iPad-u), stranica privatnosti i uslova se otvara javno, a stručni paket je poslat.

---

### Faza 3 (Nedelje 5–7): Zatvoreno testiranje sa 10–30 stvarnih mama u Srbiji
**Šta radimo:**
- **Dva mirna talasa poziva:**
  - *Talas 1 (Nedelja 5):* 5–8 najbližih mama/porodica na 5–7 dana — da brzo primetimo eventualne sitne nejasnoće.
  - *Talas 2 (Nedelje 6–7):* Proširujemo na ukupno 10–30 mama i porodica.
- **Ljudska povratna sprega (uz potpunu privatnost):** Mala zatvorena Viber ili WhatsApp grupa (ili direktne poruke po želji mame) + dva kratka upitnika (7. dan i 21. dan).
- **Disciplina tokom testa:** Popravljamo samo stvarne bagove i nejasnoće koje prijave mame. Nove velike ideje zapisujemo u „Parking za kasnije“, ne ubacujemo ih usred testa.

**Tačka provere za prelazak u Fazu 4:**
- Bar 10 mama je koristilo aplikaciju više dana (uključujući noćne unose), nema ozbiljnih grešaka ni rušenja aplikacije, i imamo jasnu sliku šta mamama najviše pomaže.

---

### Faza 4 (Nedelja 8+): Javna objava verzije 1.0 u Apple prodavnici
**Šta radimo:**
- Prikupljamo sva **3 ljudska potpisa** (pedijatar, patronažna sestra, lektor) i unosimo eventualne jezičke ili stručne finese.
- Kupujemo sopstveni domen (npr. `maliritam.rs` / `littlerhythm.app`) i prebacujemo stranicu privatnosti i e-mail podrške na zvaničnu adresu.
- Spremamo zvaničan opis, slike i podešavanja za Apple prodavnicu uz oznaku **„Ne prikuplja podatke“ (*Data Not Collected*)**, potpuno besplatnu verziju 1.0 i čistu listu provera iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md).
- Predajemo aplikaciju na Apple pregled i objavljujemo je.

**Tačka provere:**
- **Mali Ritam 1.0** je javno dostupan u Apple prodavnici, bezbedan, miran, pravno i stručno čist.

---

## 4. Fokus pitanja za prvih 10–30 mama (samo 3–4 ključne stvari)

Zadržavamo sva 4 ekrana aplikacije, ali mamama **ne** dajemo dugačke liste zadataka — pitamo ih kratko i ljudski:

### Posle 7 dana (kratka poruka ili 2-minutna forma)
1. **Test u 3 ujutru:** Kako ti je bilo beleženje hranjenja, pelene ili spavanja noću, jednom rukom? Da li je nešto trajalo predugo ili bolo oči?
2. **Jasnoća bez objašnjavanja:** Da li te je neki ekran, dugme ili izraz zbunio na prvi pogled?
3. **Šta ti je stvarno korisno:** Koji deo aplikacije si najviše otvarala u prvih 7 dana (`Početna`, `Ritam`, `Nauka`, `Zapisi` ili deljenje `Za smenu` / `Razglednica`)?
4. **Jedna stvar za popravku:** Ako bismo sutra smeli da popravimo samo jednu sitnicu za tebe, šta bi to bilo?

### Posle 21 dana (završni kratki upitnik)
1. **Navika i poverenje:** Da li bi nastavila da koristiš Mali Ritam i preporučila ga drugarici koja uskoro dobija bebu? Zašto da ili zašto ne?
2. **Deljenje sa porodicom:** Da li si koristila `Za smenu`, `Za pregled` ili `Dnevnu razglednicu` — i kako je reagovao partner, baka ili pedijatar?
3. **Dva pitanja za buduću verziju 2.0 (bez prikupljanja ličnih podataka):**
   - *Da li još neko pored tebe beleži ili prati bebine unose?*
   - *Koji telefon koristi druga osoba (iPhone, Android ili koristiš samo svoj telefon)?*

---

## 5. Zlatna pravila vođenja projekta (da ostanemo mirni i organizovani)

1. **Jedna mala tema -> provera -> sačuvana verzija:** Nikad ne menjamo 5 nepovezanih delova odjednom. Svaka mala izmena prođe proveru i zabeleži se kao jasna tačka u istoriji verzija.
2. **Stroga granica za verziju 1.0 („Parking za kasnije“):** Sve ideje za budućnost (Pro opcije, rutinski iCloud `CKShare` između dva iPhone-a, pumpanje, više beba, PDF za pedijatra, deljenje između iPhone i Android telefona) upisujemo u odeljak 7 ispod — ne ometaju prvu objavu.
3. **Jedno živo mesto istine:** Samo ovaj `GLAVNI_KOMPAS.md` prati gde smo danas i šta radimo ove nedelje. Ako se donese nova važna odluka, upišemo je ovde u jednoj rečenici.
4. **Stari veb prototip ostaje po strani:** Fajlove starog veb prototipa u glavnom folderu ne diramo i ne mešamo sa iPhone aplikacijom.
5. **Bez prečica na privatnosti i bezbednosti:** Podaci bebe ostaju samo na telefonu, `Dnevna nega` (`Nega i terapija`) nikad ne izlazi u deljene preglede niti u budući iCloud, a probni lažni podaci nikad ne ulaze u verziju za prave korisnike.
6. **Iskreni dokazi:** Simulator na računaru potvrđuje raspored i logiku, ali stvarni test u 3 ujutru i stručni potpisi se označavaju kao urađeni tek kad ih stvarna osoba zaista obavi.

---

## 6. Mapa dokumenata (šta zaista koristiš, a šta je arhiva)

Umesto razbacanih fajlova, za vođenje projekta pratiš samo ove aktivne dokumente:

### Aktivni dokumenti (ono što stvarno otvaraš)
1. **`GLAVNI_KOMPAS.md`** *(ovaj fajl)* — Tvoje jedino glavno mesto: gde smo danas, šta radimo ove nedelje i plan od 8 nedelja.
2. **[Tabla aktivnih zadataka (`TASK_BOARD.md`)](../docs/TASK_BOARD.md)** — Pregled aktivnih i nedavno spojenih PR-ova (`#1–#19` spojeni), zaključanih fajlova i sledećeg pojedinačnog zadatka.
3. **[Odluke osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md)** — Sažetak ljudskih odluka pre Apple prodavnice (kategorija, uzrast `9+`, Francuska ANSSI, EU DSA poštanski fah, pravni i poreski okvir).
4. **[GITHUB_STANDARD.md](GITHUB_STANDARD.md)** — Kratak vodič za čisto čuvanje verzija, prijave grešaka, utiske mama i besplatne GitHub provere.
5. **[QA_DEVICE_RUNBOOK.md](QA_DEVICE_RUNBOOK.md)** — Korak-po-korak vodič za lični test na tvom iPhone-u u mračnoj sobi (Faza 1).
6. **[CLINICAL_AND_COPY_REVIEW_PACK.md](CLINICAL_AND_COPY_REVIEW_PACK.md)** — Gotov paket za slanje pedijatru, patronažnoj sestri i lektoru sa mestom za potpis (Faze 2–4).
7. **[PRIVACY_AND_APP_STORE_PACK.md](PRIVACY_AND_APP_STORE_PACK.md)** — Gotova dvojezična stranica privatnosti, dopunskih uslova i podrške (Cloudflare Pages HTML) + spisak koraka i ASO ključnih reči za Apple prodavnicu.

### Tehničke reference (za arhitektu i buduće izmene — ne moraš ih čitati svake nedelje)
- [ARCHITECTURE.md](ARCHITECTURE.md) — Kako su složeni delovi aplikacije.
- [DECISIONS.md](DECISIONS.md) — Zapisnik svih ključnih odluka od početka projekta (`ADR-001` do `ADR-023`).
- [THREAT_MODEL.md](THREAT_MODEL.md) — Spisak bezbednosnih rizika i kako su zaštićeni.
- [COPY_GLOSSARY_SR.md](COPY_GLOSSARY_SR.md) — Rečnik dozvoljenih i zabranjenih izraza na srpskom i engleskom.
- [CHANGELOG.md](CHANGELOG.md) — Istorija završenih verzija.

### Arhiva početnog planiranja i specifikacije budućih verzija
- `docs/01-PRODUCT-REQUIREMENTS.md` do `docs/07-MONETIZATION-AND-GROWTH-PLAN.md`, [docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md](docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) i `docs/README.md` — Detaljni nacrt po kome je izgrađena verzija 1.0 i zaključan plan po talasima od `1.1.0` do `2.0` (`ADR-022`, `ADR-023`).
- `HANDOFF_RESUME.md` i `AUDIT.md` — Istorijske beleške iz rane faze gradnje.

---

## 7. Parking za posle verzije 1.0 (zaključan raspored po talasima — `ADR-022` i `ADR-023`)

Verzija `1.0.0` ostaje **100% zaključana** za TestFlight i pilot sa mamama (4–6 nedelja besplatnog prozora za prve ocene, bez ubacivanja novih funkcija). Sve istražene potrebe mama iz sveta raspoređene su u 4 mirna, strogo dozirana talasa u [Specifikaciji 08](docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md):

1. **Talas 1 — Verzija `1.1.0` (*Noćna lakoća u 3 ujutru + `Mali Ritam Pro`*):**
   - **Besplatno zauvek za sve mame:** iPhone *StandBy* noćni sat na punjaču (automatski crveni OLED prikaz bez otključavanja), unos u 1 dodir *„Ponovi poslednje“*, nežno skraćivanje zaboravljenog tajmera (bez alarma koji bude bebu), beležnica u 3 ujutru *„Pitaj pedijatra / patronažnu“*, tihi režim *„Teška noć“* (pauza grafika na 24–48h), mirni ekran podrške za večernji plač (*PURPLE crying* + 10-minutni predah), prilagodljiv početak dana (`06:00`/`07:00`), kartica bezbednog čuvanja izdojenog mleka u `Za smenu`, skrivanje kategorija koje više ne trebaju i `iOS 18+` prečice u Kontrolnom centru.
   - **Jednokratni porodični `Mali Ritam Pro` (`$9.99 USD` RS / `€24.99` EU / `$24.99` SAD, *Data Not Collected*):** Rutinska iCloud (`CKShare`) sinhronizacija između dva iPhone-a (samo hranjenje, spavanje i pelene — privatne beleške nikad ne idu na oblak), pregled izmuzanja/zaliha i težine novorođenčeta, `30–365` dana Ritma, 1-strani PDF za pedijatra (sa automatski ubačenim pitanjima za lekara i 1 besplatnim probnim PDF-om), blizanci/više beba uz uporedni prikaz, šabloni za smenu (`Tata`, `Baka`, `Dadilja`) i topla ćilibarna noćna tema proverenog kontrasta (`watchOS` ostaje van `1.1.0`).
2. **Talas 2 — Verzija `1.2.0` (*Nauka u 3 ujutru i briga o mami — 100% besplatno*):** Prošireni brzi vodič od **24 najčešća noćna straha** u `Nauka` (100% bez interneta i bez AI halucinacija, uz potpis pedijatra i patronažne sestre), deljive **Nežne naučne kartice za porodicu i bake** za Viber/WhatsApp (*voda/čaj pre 6m, promaja i utopljavanje, široki povoj, bezbedan krevetac*), strogo privatni **Mamin mirni kutak** (oporavak posle porođaja/carskog reza + 1-dodir *„Tihi signal“* poruka partneru, potpuno zaključan na telefonu kao `Dnevna nega`) i brzi čipovi za beleške u 1 dodir.
3. **Talas 3 — Verzija `1.3.0` (*Od 5. do 18. meseca i opcioni Apple Watch*):** Privremeni režim **Pojačano praćenje i udobnost** za dane sa temperaturom (čisto činjenična temperatura, mokre pelene i lične beleške — **nula doziranja lekova i nula alarma**), mirni dnevnik **Prve hrane i 9 glavnih alergena** (osnovni dnevnik i zaključavanje namirnice posle reakcije besplatni; 1-strani PDF za alergologa u `Pro`), povezano beleženje trostrukog hranjenja (`dojenje + dohrana + pumpica`) i opcioni `watchOS` dodatak u `Pro`.
4. **Talas 4 — Verzija `1.4.0` i uslovna `2.0.0`:** Štampana porodična knjiga uspomena za 1. rođendan (*Boshi Techo* PDF u `Pro` na samom telefonu, bez čuvanja slika u bazi), a `v2.0` (`Stage D` deljenje između iPhone i Android telefona uz *PiyoSup* kodove za bake/dadilje) gradi se **isključivo ako se ispune sva 3 stroga uslova**: `>= 12.000–15.000` mesečno aktivnih korisnika, potvrđen cenovni test i otvoren srpski `d.o.o.`.

