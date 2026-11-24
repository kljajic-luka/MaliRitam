# Mali Ritam — Glavni kompas projekta (Jedino živo mesto istine)

> **Čemu služi ovaj dokument:** Ovo je jedina stranica koju treba da otvoriš na početku svake radne nedelje. Za 60 sekundi pokazuje šta je stvarno gotovo, šta radimo tačno sada (1–3 mala koraka), šta čeka ljudsku proveru i koja pravila nas čuvaju od gubljenja kontrole.

**Poslednje ažuriranje:** 24. novembar 2026.  
**Trenutna faza:** Faza 1 — Osnova, zaštita rezervnih kopija (`ADR-020`) i vizuelno-pristupačne provere spojene na `main` (`PR #1–#15` spojeni, 0 blokiranih fajlova); sledeći su besplatne lokalne Swift provere, usitnjavanje koda i lični test na pravom iPhone-u  
**Ritam rada:** Par sati nedeljno · Mali, bezbedni koraci  
**Prvi veliki prag:** Zatvoreno testiranje sa **10–30 stvarnih mama i porodica u Srbiji** (u narednih 4–8 nedelja), pa tek onda javna objava u Apple prodavnici.

---

## 1. Stanje projekta danas (pregled za 60 sekundi)

| Oblast | Trenutni status | Šta to tačno znači u praksi |
|---|---|---|
| **Srce aplikacije (logika, čuvanje, rezervne kopije, jezici)** | **GOTOVO I PROVERENO (`main @ 498af78`, `PR #14` spojen)** | Svi automatski testovi logike i otpornosti (uključujući 3-godišnji test baze, automatski snimak baze pre nadogradnje `ADR-020`, limit od `25 MB` pri uvozu i miran prikaz „Poslednja kopija”), 41 bezbednosna i jezička provera (`282/282` dvojezičnih poruka) i 36 provera kontrasta boja su spojeni na `main`. |
| **Sva 4 ekrana aplikacije (`Početna`, `Ritam`, `Nauka`, `Zapisi`)** | **IZGRAĐENO I SREĐENO** | Svi ekrani, tajmeri (spavanje + dojenje po stranama), privatna `Nega i terapija`, `Za smenu`, `Za pregled`, `Dnevna razglednica`, šifrovana rezervna kopija i uvoz zapisa su napravljeni i provereni na simulatoru iOS 26. |
| **Vizuelna i pristupačna provera ekrana (iOS 26 simulator)** | **100% PROVERENO (`PR #12` spojen)** | Svih **11 slika ekrana**, svi **4 taba uživo sa proverom kontrasta** i ceo tok unosa od standardnih do najkrupnijih slova (`AX5`) prolaze bez greške i odsecanja. |
| **GitHub standard, 3-nalog koordinacija i `$0` lokalne provere** | **AKTIVNO (`PR #13` i `PR #15` spojeni)** | `kljajic-luka/MaliRitam` ima zaštitu grane `main`, pravilo nula ručnih GitHub klikova posle tvog odobrenja, obavezni prompt za sledeću sesiju, zaštitu od duplog trošenja GitHub Actions minuta (Draft PR-ovi preskaču macOS) i besplatnu lokalnu Swift `6.3.2` proveru na Linux VM-u (`scripts/setup-linux-swift.sh`). |
| **Odluke osnivača za Apple prodavnicu** | **4/6 ZAKLJUČANO (`2026-11-24`)** | Zaključane su: **Kategorija** (`Lifestyle`, opciono `Reference`, *Regulated Medical Device* = `Ne`) i **Apple Developer / EU DSA** (`Individual` ~99 USD u Fazi 2 sa 25 h/mes. Xcode Cloud, uz poštanski fah + poseban e-mail i telefon podrške da kućna adresa nikad ne bude javna). Preostale otvorene odluke (#4 ime/domen i #6 pravni pregled politike privatnosti) su u [Odlukama osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md). |
| **Lični test na pravom iPhone-u u 3 ujutru** | **NIJE URAĐENO (`BLOCKED: potreban pravi telefon`)** | Zahteva tvoj pravi iPhone u mračnoj sobi (dodir jednom rukom, osećaj noćnih boja, vibracije, zaključani ekran i provera da iOS ne gasi aplikaciju u pozadini). |
| **Plaćeni Apple Developer nalog i TestFlight** | **ČEKA TVOJ TEST (Faza 2)** | Otvaraš tek kad na svom telefonu potvrdiš da je aplikacija mirna i spremna za prvih 10–30 mama. |
| **Potpisi pedijatra, patronažne sestre i lektora** | **NIJE URAĐENO (Faza 2–4)** | Gotov paket za pregled je spreman; šaljemo ga paralelno sa pilotom za mame, a sva tri potpisa tražimo pre javne objave u Apple prodavnici. |

---

## 2. Šta radimo tačno sada (Aktivni fokus — najviše 3 koraka)

1. **[Nalog B — Sesija 2, `$0` lokalno]** Svi zaključani fajlovi su oslobođeni posle spajanja **PR #14** i **PR #15**. Sledeći korak je bezbedno usitnjavanje velikih fajlova (`Models.swift` / `AppStore.swift` u Nalog B traci i `UtilitySheets.swift` u Nalog A traci), uz besplatne lokalne Swift `6.3.2` testove (`./scripts/check.sh`).
2. **[Tvoj lični test na telefonu — Faza 1 prag]** Kada budeš kod Mac-a, instaliraj aplikaciju kablom na tvoj iPhone za 3–5 dana testa u mraku po [Vodiču za testiranje na telefonu](QA_DEVICE_RUNBOOK.md).
3. **[Faza 2 priprema — bez žurbe]** Tek posle tvog testa na iPhone-u: otvori `Individual` Apple Developer nalog uz poštanski fah i poseban kontakt za EU DSA, rezerviši ime aplikacije i pokreni TestFlight pilot.

---

## 3. Plan od kraja do kraja (4 faze · 8 nedelja · par sati nedeljno)

### Faza 1 (Nedelje 1–2): Zaključavanje osnove i lični test u 3 ujutru
**Šta radimo:**
- Pregledamo svih 11 slika ekrana (mali i standardni iPhone, dan i noć, krupan tekst) i ispravimo svaku vizuelnu sitnicu ako se pojavi.
- Zaključamo početnu čistu verziju iPhone projekta i sačuvamo je na privatnom GitHub-u (stari veb prototip ostavljamo potpuno po strani).
- Prebacimo aplikaciju kablom na tvoj iPhone i ti je testiraš 3–5 dana po [Vodiču za testiranje na telefonu](QA_DEVICE_RUNBOOK.md): unos u 2 dodira jednom rukom, noćni izgled u mraku, tajmeri na zaključanom ekranu, vidžet, rezervna kopija i brisanje.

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
2. **[Tabla aktivnih zadataka (`TASK_BOARD.md`)](../docs/TASK_BOARD.md)** — Pregled otvorenih PR-ova (`#14`, `#15`), nedavno spojenih (`#12`, `#13`), zauzetih/zaključanih fajlova i blokada između naloga A, B i C.
3. **[Odluke osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md)** — Sažetak ljudskih odluka pre Apple prodavnice (kategorija, fizičko/pravno lice za EU DSA, rezervacija imena, pravni pregled).
4. **[GITHUB_STANDARD.md](GITHUB_STANDARD.md)** — Kratak vodič za čisto čuvanje verzija, prijave grešaka, utiske mama i besplatne GitHub provere.
5. **[QA_DEVICE_RUNBOOK.md](QA_DEVICE_RUNBOOK.md)** — Korak-po-korak vodič za prebacivanje na tvoj iPhone i lični test u mračnoj sobi (Faza 1).
6. **[CLINICAL_AND_COPY_REVIEW_PACK.md](CLINICAL_AND_COPY_REVIEW_PACK.md)** — Gotov paket za slanje pedijatru, patronažnoj sestri i lektoru sa mestom za potpis (Faze 2–4).
7. **[PRIVACY_AND_APP_STORE_PACK.md](PRIVACY_AND_APP_STORE_PACK.md)** — Gotova dvojezična stranica privatnosti i podrške (HTML) + spisak koraka za Apple prodavnicu (Faze 2 i 4).

### Tehničke reference (za arhitektu i buduće izmene — ne moraš ih čitati svake nedelje)
- [ARCHITECTURE.md](ARCHITECTURE.md) — Kako su složeni delovi aplikacije.
- [DECISIONS.md](DECISIONS.md) — Zapisnik svih ključnih odluka od početka projekta (`ADR-001` do `ADR-019`; `ADR-020` je u otvorenom PR #14).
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
