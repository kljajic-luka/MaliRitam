# Mali Ritam — Glavni kompas projekta (Jedino živo mesto istine)

> **Čemu služi ovaj dokument:** Ovo je jedina stranica koju treba da otvoriš na početku svake radne nedelje. Za 60 sekundi pokazuje šta je stvarno gotovo, šta radimo tačno sada (1–3 mala koraka), šta čeka ljudsku proveru i koja pravila nas čuvaju od gubljenja kontrole.

**Poslednje ažuriranje:** 24. novembar 2026.  
**Trenutna faza:** Aplikacija 1.0 je 100% izgrađena i proverena na `main` (`PR #1–#18` spojeni, **0 otvorenih PR-ova**); pošto je MacBook trenutno u kvaru (**samo iPad + iPhone**), test na tvom iPhone-u ide **bez Mac-a preko GitHub oblaka i TestFlight-a** kada budeš spreman  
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
| **Lični test na tvom iPhone-u (bez MacBook-a)** | **MOGUĆE SA iPad + iPhone PREKO TESTFLIGHT-A** | Kablom bez Mac-a ne može, ali **sa iPad-a (Safari)** možeš otvoriti Apple Developer nalog (`$99`/god), napraviti API ključ, a GitHub oblak šalje aplikaciju pravo na **TestFlight** na tvom iPhone-u. |
| **Odluke osnivača, stranica privatnosti i pravni pregled** | **KLJUČNE ODLUKE ZAKLJUČANE (`#1, #2, #3, #5`)** | Kategorija (`Lifestyle`) i nalog (`Individual` + poštanski fah za EU DSA) su zaključani u [Odlukama osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md); pre javne objave ostaju provera imena i pravni pregled politike privatnosti. |
| **Potpisi pedijatra, patronažne sestre i lektora** | **NIJE URAĐENO (Faza 2–4)** | Gotov paket za pregled je spreman; šaljemo ga paralelno sa pilotom za mame, a sva tri potpisa tražimo pre javne objave u Apple prodavnici. |

---

## 2. Šta radimo tačno sada (Jedan po jedan kratak čet — bez preklapanja)

1. **[Opcija A — ako želiš aplikaciju na svom iPhone-u bez čekanja popravke MacBook-a]** U jednom kratkom četu (Nalog C) pravimo **automatsko slanje na TestFlight iz GitHub oblaka** + kratko uputstvo od 5 koraka za iPad Safari (Apple Developer `$99`/god + ~`$5` GitHub Actions limita).
2. **[Opcija B — ako još ne želiš trošak od `$99` dok se MacBook ne popravi]** Radimo besplatno (`$0`) unutrašnje sređivanje preostalih velikih fajlova po jedan kratak čet (sledeći je `UtilitySheets.swift`), bez ikakvog pritiska.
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
- **Besplatna javna postavka (0 €):** Postavimo već pripremljenu dvojezičnu stranicu privatnosti i podrške (iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md)) na besplatnu statičnu stranicu (npr. GitHub Pages), otvorimo poseban e-mail za podršku i napravimo kratku besplatnu formu za povratne informacije + 2 pitanja o telefonu partnera (za verziju 2.0).
- **Apple nalog i TestFlight:** Otvoriš plaćeni Apple Developer nalog (~99 USD godišnje) i podignemo prvu čistu test verziju na Apple TestFlight (mame dobiju jednostavan link za instalaciju i automatska ažuriranja).
- **Stručni pregled paralelno:** Pošaljemo gotov [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) pedijatru, patronažnoj sestri i lektoru za srpski jezik, kako bi njihov pregled tekao dok mame testiraju.

**Tačka provere za prelazak u Fazu 3:**
- TestFlight instalacija radi bez greške na tvom telefonu, stranica privatnosti se otvara javno, a stručni paket je poslat.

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
2. **Stroga granica za verziju 1.0 („Parking za kasnije“):** Sve ideje za budućnost (Pro opcije, više beba, PDF za pedijatra, Apple Watch, deljenje između iPhone i Android telefona) upisujemo u odeljak 7 ispod — ne ometaju prvu objavu.
3. **Jedno živo mesto istine:** Samo ovaj `GLAVNI_KOMPAS.md` prati gde smo danas i šta radimo ove nedelje. Ako se donese nova važna odluka, upišemo je ovde u jednoj rečenici.
4. **Stari veb prototip ostaje po strani:** Fajlove starog veb prototipa u glavnom folderu ne diramo i ne mešamo sa iPhone aplikacijom.
5. **Bez prečica na privatnosti i bezbednosti:** Podaci bebe ostaju samo na telefonu, `Nega i terapija` nikad ne izlazi u deljene preglede, a probni lažni podaci nikad ne ulaze u verziju za prave korisnike.
6. **Iskreni dokazi:** Simulator na računaru potvrđuje raspored i logiku, ali stvarni test u 3 ujutru i stručni potpisi se označavaju kao urađeni tek kad ih stvarna osoba zaista obavi.

---

## 6. Mapa dokumenata (šta zaista koristiš, a šta je arhiva)

Umesto razbacanih fajlova, za vođenje projekta pratiš samo ove aktivne dokumente:

### Aktivni dokumenti (ono što stvarno otvaraš)
1. **`GLAVNI_KOMPAS.md`** *(ovaj fajl)* — Tvoje jedino glavno mesto: gde smo danas, šta radimo ove nedelje i plan od 8 nedelja.
2. **[Tabla aktivnih zadataka (`TASK_BOARD.md`)](../docs/TASK_BOARD.md)** — Pregled aktivnih i nedavno spojenih PR-ova (`#1–#18` spojeni), zaključanih fajlova i sledećeg pojedinačnog zadatka.
3. **[Odluke osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md)** — Sažetak ljudskih odluka pre Apple prodavnice (kategorija, fizičko/pravno lice za EU DSA, rezervacija imena, pravni pregled).
4. **[GITHUB_STANDARD.md](GITHUB_STANDARD.md)** — Kratak vodič za čisto čuvanje verzija, prijave grešaka, utiske mama i besplatne GitHub provere.
5. **[QA_DEVICE_RUNBOOK.md](QA_DEVICE_RUNBOOK.md)** — Korak-po-korak vodič za lični test na tvom iPhone-u u mračnoj sobi (Faza 1).
6. **[CLINICAL_AND_COPY_REVIEW_PACK.md](CLINICAL_AND_COPY_REVIEW_PACK.md)** — Gotov paket za slanje pedijatru, patronažnoj sestri i lektoru sa mestom za potpis (Faze 2–4).
7. **[PRIVACY_AND_APP_STORE_PACK.md](PRIVACY_AND_APP_STORE_PACK.md)** — Gotova dvojezična stranica privatnosti i podrške (HTML) + spisak koraka za Apple prodavnicu (Faze 2 i 4).

### Tehničke reference (za arhitektu i buduće izmene — ne moraš ih čitati svake nedelje)
- [ARCHITECTURE.md](ARCHITECTURE.md) — Kako su složeni delovi aplikacije.
- [DECISIONS.md](DECISIONS.md) — Zapisnik svih ključnih odluka od početka projekta (`ADR-001` do `ADR-021`).
- [THREAT_MODEL.md](THREAT_MODEL.md) — Spisak bezbednosnih rizika i kako su zaštićeni.
- [COPY_GLOSSARY_SR.md](COPY_GLOSSARY_SR.md) — Rečnik dozvoljenih i zabranjenih izraza na srpskom i engleskom.
- [CHANGELOG.md](CHANGELOG.md) — Istorija završenih verzija.

### Arhiva početnog planiranja (istorijski materijal — čuva se kao podsetnik, ne uređuje se redovno)
- `docs/01-PRODUCT-REQUIREMENTS.md` do `docs/07-MONETIZATION-AND-GROWTH-PLAN.md` i `docs/README.md` — Detaljni početni nacrt po kome je izgrađena verzija 1.0 (i dugoročna ideja za 1.1 / 2.0).
- `HANDOFF_RESUME.md` i `AUDIT.md` — Istorijske beleške iz rane faze gradnje.

---

## 7. Parking za posle verzije 1.0 (svesno na čekanju)

Ove ideje su već pažljivo promišljene da ne opterećuju verziju 1.0, a da aplikacija za njih bude spremna kad dođe vreme:
- **Verzija 1.1 (`Mali Ritam Pro` — jednokratno porodično otključavanje, bez pretplate):** Dugoročni `Ritam` (30–365 dana), čist 1-strani PDF pregled za pedijatra (sa 1 besplatnim probnim PDF-om), podrška za više beba/blizance, sačuvani rasporedi za primopredaju (`Baka`, `Tata`, `Dadilja`) i Apple Watch aplikacija. Osnovno beleženje, noćni režim, 7-dnevni Ritam, Nauka i izvoz podataka ostaju **zauvek besplatni**.
- **Verzija 2.0 (Deljenje između više telefona):** Gradi se **isključivo** ako 2-pitanjska anketa od prvih 300–500 porodica potvrdi da veliki broj roditelja zaista traži zajedničko beleženje između iPhone-a i Androida.
