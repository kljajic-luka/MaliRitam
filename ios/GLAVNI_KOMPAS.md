# Mali Ritam — Glavni kompas projekta (Jedino živo mesto istine)

> **Čemu služi ovaj dokument:** Ovo je jedina stranica koju treba da otvoriš na početku svake radne nedelje. Za 60 sekundi pokazuje šta je stvarno gotovo, šta radimo tačno sada (1–3 mala koraka), šta čeka ljudsku proveru i koja pravila nas čuvaju od gubljenja kontrole.

**Poslednje ažuriranje:** 29. novembar 2026.  
**Tačni brojevi (testovi, ključevi, fajlovi):** namerno ih ne pišemo ovde jer brzo zastarevaju — uvek ih daje `./scripts/check.sh`.  
**Trenutna faza:** **`ADR-027` završni pre-Build-#1 „WOW“ paket (`WOW-001`–`004`, `#63`, svi testovi prolaze, svi dvojezični ključevi uparjeni, nula izmena SQLite šeme `v3`) i Xcode 26 / XCUITest stabilizacija (`#64`–`#66`) su spojeni na `main`! Na snazi je Odluka osnivača #13 (blago zamrzavanje pred pilot: samo hitne popravke za pilot + kratke pre-pilot pripreme dok čekamo Apple odobrenje naloga) — cilj za `Build #1` je `Apple odobrenje + ~5 dana`!**  
**Ritam rada:** Jedan kratak razgovor = jedan jasan cilj  
**Prvi veliki prag:** **`Pre-pilot red (#2–#5)` + Apple odobrenje -> TestFlight `Build #1` (`Apple odobrenje + ~5 dana`)** na tvom iPhone-u (`3–5` noći), **Talas 1** (`5` bliskih mama), kratak pregled pedijatra nad `Nauka` tekstovima pre Talasa 2, pa **Talas 2** (`10–15` mama u januaru), zatim tek posle pilota slike od 6.9", pravna/EU priprema i javna objava **`v1.0` prvo u Srbiji i na Balkanu** (dok debi za SAD/UK/EU/CH čuvamo za `v1.1`).

---

## 1. Stanje projekta danas (pregled za 60 sekundi)

| Oblast | Trenutni status | Šta to tačno znači u praksi |
|---|---|---|
| **Srce aplikacije, tajmeri i zaključani ekran (`PR #18`, `#21`, `#36`, `#50`, `#58`, `WOW-001`)** | **GOTOVO I PROVERENO (svi testovi prolaze)** | Svi **Linux testovi jezgra** i **provere u CLI alatu** prolaze, otporni tajmeri za spavanje i dojenje sa `< 20 min` nastavkom i sigurnim otkazivanjem, zaštitni red (`PendingIntentOps.jsonl`) za zaključan ekran/Watch, i **54 provere kontrasta** prolaze bez greške (`SQLite v3` netaknut). |
| **Mirni premijum (`ADR-024`), Taktilne finese (`ADR-025`), 3 ujutru oproštaj (`#58`) & WOW talas (`ADR-027`)** | **SPOJENO NA `main` (`#63`–`#66`) -> PRE-PILOT RED** | `ADR-024`–`ADR-027` (svi dvojezični ključevi uparjeni, bez izmene baze) i Xcode 26 / XCUITest stabilizacija su na `main`-u; na snazi je blago zamrzavanje (Odluka #13) dok završavamo pre-pilot korake `#2–#5` pred `Build #1` (`Apple odobrenje + ~5 dana`). |
| **Apple Developer Program (`$99/god`, fizičko lice)** | **PLAĆEN — ČEKA APPLE ODOBRENJE (poslato `< 7` dana)** | Nalog je plaćen i poslat pre `< 7` dana; **kontaktirati Apple Developer Support ako i dalje čeka oko 4. decembra 2026.** Čim Apple odobri nalog, otključavaju se rezervacija imena (`Mali Ritam` / `Little Rhythm`) i Bundle ID-ovi / App Group iz iPad Safari-ja ([`QA_DEVICE_RUNBOOK.md`](QA_DEVICE_RUNBOOK.md) §1). |
| **Slanje na tvoj iPhone bez MacBook-a (`PR #23` + `#48` spojeni)** | **100% SPREMNO POSLE `~1. DEC` RESET-A** | Koristimo GitHub macOS-only pipeline posle `~1. dec` resetovanja kvote (prihvaćen rizik; preispitujemo ako kvota ikada blokira hitnu popravku) + uputstvo za **iPad Safari + besplatni oflajn `a-Shell`** u [`QA_DEVICE_RUNBOOK.md`](QA_DEVICE_RUNBOOK.md). |
| **Pravni, komercijalni i plan izlaska (`ADR-022`–`ADR-028`, Odluke #8–#13)** | **100% ZAKLJUČANO (`#1–#13`)** | Zaključani su uzrast `9+`, isključenje Francuske dok se ne prijavi ANSSI, **namerno odbacivanje PostHog, Loops i Canny/UserJot alata**, **Odluka #13 (blago zamrzavanje pred pilot, `ADR-004` + miran podsetnik za backup, MetricKit potpis pada, pregled pedijatra nad `Nauka` pre Talasa 2, kriterijumi uspeha: `0` gubitka podataka / `>= 60%` aktivnih 14. dana / `>= 70%` u 3 ujutru)**, `v1.1` prstenovi rasta/uspomene i `v1.2` Mirni AI pratilac (`ADR-028`). |
| **Potpisi pedijatra, patronažne sestre i lektora** | **SPREMNO ZA SLANJE (Faza 2–4)** | Osveženi [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) (sa nazivom `Dnevna nega` i `Lična beleška`) spreman je za slanje paralelno sa pilotom za mame; sva 3 potpisa tražimo pre javne objave. |

---

## 2. Šta radimo tačno sada (Pre-pilot red `#2–#5` -> TestFlight `Build #1` na `Apple odobrenje + ~5 dana`)

> **Novo (1. dec): Premijum redizajn je završen (R10, `#128`).** Završna provera po rubrici iz specifikacije: prosek 4,67, nijedna stavka ispod 4. Ostaje tvoja provera na iPhone-u, oko 20 minuta, jednim palcem, noću, po [ovom spisku](../docs/plans/2026-12-01-r10-founder-iphone-checklist.md). Posle toga sledi S8, pa Build #1.
>
> **Novo (29. nov, Odluka #22 / `ADR-034`): Premijum redizajn ulazi u Build #1.** Blago zamrzavanje je skinuto samo za dizajn (baza, rezervne kopije i privatnost ostaju zaključani). Build #1 kasni do ~2 nedelje. Radimo 11 kratkih sesija R0–R10 (jedna po jedna, svaku pregleda drugi alat): boje i dubina → pokret i vibracije → zaključani ekran posle 8 h → nova Početna → tvoja nova ježić-umetnost → živi ježić → Ritam C → widgeti → onboarding i tekst → završna premijum provera. Plan: [`../docs/plans/2026-11-29-build1-premium-redesign-sessions.md`](../docs/plans/2026-11-29-build1-premium-redesign-sessions.md). Ti u međuvremenu praviš slike i video ježića po [uputstvu](../design/mascot/2026-11-29-build1-art-and-animation-brief.md); originale čuvaj u iCloud Drive → `Mali Ritam/Build1 art/`.

1. **[Pre-pilot red `#2–#5` pod blagim zamrzavanjem (Odluka #13)]** Redom završavamo: `(2)` Account A miran podsetnik za rezervnu kopiju + upozorenje u poruci dobrodošlice, `(3)` Account B/A MetricKit potpis pada u dijagnostici, `(4)` Account C pilot komplet u `docs/pilot/` + TestFlight metapodaci (za tvog asistenta), i `(5)` Account C provera i popravka inbox-a za podršku na stranici privatnosti.
2. **[Apple odobrenje + iPad Safari priprema]** Čim Apple odobri nalog (ako i dalje čeka oko `4. decembra 2026.`, javljamo se Apple Developer Support-u), po [`QA_DEVICE_RUNBOOK.md`](QA_DEVICE_RUNBOOK.md) §1 rezervišeš naziv aplikacije (`Mali Ritam` / `Little Rhythm`), podesiš Bundle ID-ove, App Group i 7 GitHub tajni (+ 5-minutno povezivanje `maliritam.com`).
3. **[TestFlight `Build #1` (`Apple odobrenje + ~5 dana`) -> Talas 1 (`5` mama) -> Talas 2 (`10–15` mama u januaru)]** Pokrećemo 1-klik `.github/workflows/testflight-upload.yml` za **Build #1**, testiraš aplikaciju `3–5` noći na svom iPhone-u (§6), zatim **Talas 1** sa `5` bliskih mama, kratak pregled pedijatra nad `Nauka` tekstovima, pa **Talas 2** sa `10–15` mama u januaru.

---

## 3. Plan od kraja do kraja (4 faze · 8 nedelja · par sati nedeljno)

### Faza 1 (Nedelje 1–2): Mirni premijum (S1–S13) -> Build #1 na pravom iPhone-u u 3 ujutru -> Sesija 14
**Šta radimo:**
- Završavamo kratak niz sesija S1–S13 za **Mirni premijum** (`ADR-024`: nežne opružne animacije, taktilni odziv, SF Pro Rounded naslovi i brojevi, meke nijanse kategorija, topliji noćni režim v3 i animirani ježić na praznim/uvodnim ekranima) pre nego što pošaljemo **Build #1**.
- Šaljemo **Build #1** (sa uključenim Mirnim premijumom) direktno iz GitHub oblaka na **TestFlight** (sa iPad-a, bez MacBook-a) i testiraš ga 3–5 noći po [Vodiču za testiranje na telefonu](QA_DEVICE_RUNBOOK.md): unos u 2 dodira jednom rukom, noćni izgled u potpunom mraku, osećaj vibracije, tajmeri na zaključanom ekranu, vidžet, rezervna kopija i brisanje.
- Posle tih 3–5 noći radimo **Sesiju 14** („Poslednjih 40%” finese na osnovu realnih beleški sa iPhone-a) i tek onda zovemo prve mame.

**Tačka provere za prelazak u Fazu 2:**
- Ti lično potvrđuješ na svom telefonu: *„Aplikacija je mirna, brza pod jednim palcem, ne bode oči noću i jasno se vidi kako se koriste vidžet i prečice.”*

---

### Faza 2 (Nedelje 3–4): Priprema za prvih 10–30 mama (minimalan trošak)
**Šta radimo:**
- **Mirna, email-free prezentacija (`0 €` na Cloudflare Pages — `maliritam.com`):** Postavljamo mirnu, statičnu **Cloudflare Pages** stranicu na **`maliritam.com`** bez prikupljanja mejlova, bez kolačića i bez alata za praćenje — koristimo iste polirane **Mirni premijum 6.9" App Store slike + ježića** uz dvojezičnu stranicu privatnosti, dopunske uslove (uz Apple Standard EULA) i podršku iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md), plus EU e-mail za podršku i anonimnu anketu od 2 pitanja o telefonu partnera.
- **Apple nalog (`plaćen, čeka Apple odobrenje`) i TestFlight (`Non-Trader` u test fazi):** Individualni Apple Developer nalog (`$99`/god) je **plaćen i čeka Apple odobrenje** (poslat pre `< 7` dana; kontaktirati Apple Developer Support ako i dalje čeka oko `4. decembra 2026.`). Čim stigne odobrenje, rezervišemo naziv aplikacije i podesimo eksplicitne Bundle ID-ove i App Group iz iPad Safari-ja, označimo `Non-Trader` za TestFlight i podelimo **ograničeni javni TestFlight link (do 30 mesta)** u zatvorenoj Viber/WhatsApp grupi (nikada ne šaljemo mejlove mama na američke servere). Paralelno pripremamo *Poštanski fah* i eSIM za kasniji EU `Trader` status pred `v1.1` izlazak u EU.
- **Stručni pregled paralelno:** Pošaljemo gotov [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) pedijatru, patronažnoj sestri i lektoru za srpski jezik, kako bi njihov pregled tekao dok mame testiraju.

**Tačka provere za prelazak u Fazu 3:**
- TestFlight instalacija (**Build #2**) radi bez greške na tvom telefonu (i na iPad-u), stranica privatnosti i uslova se otvara javno, a stručni paket je poslat.

---

### Faza 3 (Nedelje 5–7): Zatvoreno testiranje sa 10–30 stvarnih mama u Srbiji
**Šta radimo:**
- **Dva mirna talasa poziva:**
  - *Talas 1 (Nedelja 5):* 5–8 najbližih mama/porodica na 5–7 dana — da brzo primetimo eventualne sitne nejasnoće.
  - *Talas 2 (Nedelje 6–7):* Proširujemo na ukupno 10–30 mama i porodica.
- **Svesna odluka za potpunu privatnost (`Data Not Collected`):** **PostHog** analitiku, **Loops** automatske mejlove i **SSO table za predloge (Canny / UserJot)** smo **namerno odbacili** da sačuvamo nulti broj eksternih SDK-ova i Apple oznaku **`Data Not Collected`**. Umesto njih koristimo ugrađeni **`FeedbackSheet` (`PR #27`)**, **3–5 tihih 10-minutnih sesija posmatranja uživo** i **kratke provere 7. i 21. dana**.
- **3–5 kratkih sesija tihog posmatranja („gledaj dok dodiruju — bez prekidanja”, 10 min):** Pošto aplikacija namerno ima **nula analitike i nula mejlova** (`Data Not Collected`), ankete nisu dovoljne da otkriju *gde* roditelj zastane prvog dana. Sa 3–5 novih mama iz Talasa 1 uradi 10-minutnu sesiju uživo (preko ramena ili uz deljenje ekrana):
  - *Pravilo privatnosti:* Koristite probne unose bez snimanja ekrana sa pravim imenom bebe ili beleškama iz `Dnevne nege`.
  - *Zlatno pravilo tišine:* Zamoli roditelja da razmišlja naglas i **nemoj uskakati da objašnjavaš** ako zastane — svako oklevanje duže od 5 sekundi je tačna sitnica koju popravljamo u `Build #3`.
  - *5 konkretnih zadataka (ukupno ~10 min):* (1) Prvo otvaranje i prolazak kroz početni ekran bez uputstva; (2) Beleženje hranjenja ili pelene jednom rukom + testiranje dugmeta `Poništi`; (3) Pokretanje tajmera spavanja ili dojenja i provera na zaključanom ekranu; (4) Pronalaženje pregleda `Za smenu` i provera da li primećuje gde su noćni režim, vidžet i Siri prečice; (5) Kratak pogled na `Ritam` i `Nauka` (da li je prazna crtica `"—"` jasna i mirna).
- **Ljudska povratna sprega (uz potpunu privatnost):** Ugrađeni zero-SDK **`FeedbackSheet` (`PR #27`)** + mala zatvorena Viber ili WhatsApp grupa (ili direktne poruke po želji mame) + dva kratka upitnika (7. dan i 21. dan).
- **Disciplina tokom testa:** U `Build #3` popravljamo samo stvarne bagove i nejasnoće koje smo videli na sesijama ili koje su prijavile mame. Nove velike ideje zapisujemo u „Parking za kasnije“, ne ubacujemo ih usred testa.

**Tačka provere za prelazak u Fazu 4:**
- Bar 3–5 tihih sesija odrađeno i bar 10 mama je koristilo aplikaciju više dana (uključujući noćne unose), nema ozbiljnih grešaka ni rušenja aplikacije, i imamo jasnu sliku šta mamama najviše pomaže.

---

### Faza 4 (Nedelja 8+): Polirane 6.9" slike + `maliritam.com` -> Objava `v1.0` u Srbiji i na Balkanu -> Debi u SAD/UK/EU/CH sa `v1.1`
**Šta radimo:**
- Prikupljamo sva **3 ljudska potpisa** (pedijatar, patronažna sestra, lektor) i unosimo eventualne jezičke ili stručne finese.
- **Polirane Mirni premijum 6.9" App Store slike PRE javne objave `v1.0`:** Dizajniramo čist, smiren komplet 6.9" slika za Apple prodavnicu pre izlaska `v1.0` — i isti vizuelni komplet + ježića odmah koristimo na mirnoj, **email-free Cloudflare Pages** prezentaciji na **`maliritam.com`** (uz Privatnost, Dopunske uslove i Podršku; bez prikupljanja mejlova i bez kolačića).
- **Javna objava `v1.0` prvo u Srbiji i na Balkanu:** Objavljujemo potpuno besplatnu verziju `1.0` uz oznaku **„Ne prikuplja podatke“ (*Data Not Collected*)** i čistu listu provera iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md) da mirno potvrdimo dugoročno zadržavanje i prikupimo prvih 30–50 stvarnih ocena u regionu.
- **Debi za SAD / UK / EU / CH čuvamo za `v1.1` (`Mali Ritam Pro` + rutinska iCloud `CKShare` sinhronizacija):** Globalni izlazak na tržišta SAD, UK, EU i Švajcarske otvaramo tek sa verzijom `v1.1` kada stignu deljenje između partnera (rutinski `CKShare`) i `Mali Ritam Pro` (uz dopunu vodiča za prelazak na `maliritam.com`).

**Tačka provere:**
- **Mali Ritam 1.0** je javno dostupan u Apple prodavnici (Srbija/Balkan), sa poliranim 6.9" slikama i mirnom `maliritam.com` stranicom, bezbedan, pravno i stručno čist, sa stvarnim pilot ocenama i jasnim signalom za `v1.1`.

---

## 4. Fokus pitanja za prvih 10–30 mama (samo 3–4 ključne stvari)

Zadržavamo sva 4 ekrana aplikacije, ali mamama **ne** dajemo dugačke liste zadataka — pitamo ih kratko i ljudski:

### Posle 7 dana (kratka poruka ili 2-minutna forma)
1. **Test u 3 ujutru:** Kako ti je bilo beleženje hranjenja, pelene ili spavanja noću, jednom rukom? Da li je nešto trajalo predugo ili bolo oči?
2. **Jasnoća bez objašnjavanja:** Da li te je neki ekran, dugme ili izraz zbunio na prvi pogled?
3. **Šta ti je stvarno korisno:** Koji deo aplikacije si najviše otvarala u prvih 7 dana (`Početna`, `Ritam`, `Nauka`, `Zapisi` ili deljenje `Za smenu` / `Razglednica`)?
4. **Jedna stvar za popravku:** Ako bismo sutra smeli da popravimo samo jednu sitnicu za tebe, šta bi to bilo?

### Najvažnije pitanje (Odluka osnivača #16)
- **Da li te je aplikacija smirila?** I: *Koji broj si želela da ti neko objasni („da li je ovo u redu?“)?*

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
2. **[Tabla aktivnih zadataka (`TASK_BOARD.md`)](../docs/TASK_BOARD.md)** — Pregled aktivnih i nedavno spojenih PR-ova (`#1–#48+` spojeni), zaključanih fajlova i sledećeg pojedinačnog zadatka (`CRAFT-001`–`CRAFT-005`).
3. **[Odluke osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md)** — Sažetak ljudskih odluka pre Apple prodavnice (plaćeni Apple Developer nalog, kategorija, uzrast `9+`, Francuska ANSSI, odbacivanje eksternih SDK-ova za analitiku/mejl/table, `ADR-025` taktilne finese v4 pre Build #1, polirane 6.9" slike pre `v1.0`, Balkan-first `v1.0` -> SAD/UK/EU/CH `v1.1`, pravni i poreski okvir).
4. **[GITHUB_STANDARD.md](GITHUB_STANDARD.md)** — Kratak vodič za čisto čuvanje verzija, prijave grešaka, utiske mama i besplatne GitHub provere.
5. **[QA_DEVICE_RUNBOOK.md](QA_DEVICE_RUNBOOK.md)** — Korak-po-korak vodič za lični test na tvom iPhone-u u mračnoj sobi (Faza 1).
6. **[CLINICAL_AND_COPY_REVIEW_PACK.md](CLINICAL_AND_COPY_REVIEW_PACK.md)** — Gotov paket za slanje pedijatru, patronažnoj sestri i lektoru sa mestom za potpis (Faze 2–4).
7. **[PRIVACY_AND_APP_STORE_PACK.md](PRIVACY_AND_APP_STORE_PACK.md)** — Gotova dvojezična stranica privatnosti, dopunskih uslova i podrške (Cloudflare Pages HTML) + spisak koraka i ASO ključnih reči za Apple prodavnicu.

### Tehničke reference (za arhitektu i buduće izmene — ne moraš ih čitati svake nedelje)
- [ARCHITECTURE.md](ARCHITECTURE.md) — Kako su složeni delovi aplikacije.
- [DECISIONS.md](DECISIONS.md) — Zapisnik svih ključnih odluka od početka projekta (`ADR-001` do `ADR-031`, uključujući `ADR-024` Mirni premijum, `ADR-025` Taktilne finese v4, `ADR-026` oproštaj grešaka u 3 ujutru, `ADR-027` WOW talas, `ADR-028` Mirni AI saputnik za `v1.2.0` i `ADR-029`–`ADR-031` viziju i sloj radosti za posle pilota).
- [THREAT_MODEL.md](THREAT_MODEL.md) — Spisak bezbednosnih rizika i kako su zaštićeni.
- [COPY_GLOSSARY_SR.md](COPY_GLOSSARY_SR.md) — Rečnik dozvoljenih i zabranjenih izraza na srpskom i engleskom.
- [CHANGELOG.md](CHANGELOG.md) — Istorija završenih verzija.

### Arhiva početnog planiranja i specifikacije budućih verzija
- `docs/01-PRODUCT-REQUIREMENTS.md` do `docs/07-MONETIZATION-AND-GROWTH-PLAN.md`, [docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md](docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md) i `docs/README.md` — Detaljni nacrt po kome je izgrađena verzija 1.0 i zaključan plan po talasima od `1.1.0` do `2.0` (`ADR-022`, `ADR-023`, `ADR-026`, `ADR-027`, `ADR-028`).
- `HANDOFF_RESUME.md` i `AUDIT.md` — Istorijske beleške iz rane faze gradnje.

---

## 6a. Vizija proizvoda (Odluka osnivača #16 · `ADR-029`, 29. nov 2026)

- **Tri stuba:** *Beleži* (gotovo) · *Razumi* (nedostaje — glavna praznina) · *Pitaj* (AI, `v1.2`).
- **Umirivanje kroz uzrasne raspone:** broj bebe + objavljeni raspon za uzrast + izvor (npr. NSF: 14–17 h sna za 0–3 meseca). I dalje bez presuda („sve je u redu“), bez ocena, nizova i alarma. Svaki raspon pregleda pedijatar.
- **„Kada sledeće?“:** tiha rečenica na `Početna` („budna 1 h 10 min · bebe ovog uzrasta često postanu pospane posle 60–90 min“), bez obaveštenja.
- **Hranjenje:** podržavamo dojenje, adaptirano mleko i kombinovano podjednako — bez osude.
- **AI saputnik:** posebna mala pretplata (menja `ADR-028`); osnova besplatna, Pro jednokratan, 24 vodiča za noćne strahove besplatna. Pre AI u EU: konsultacija o medicinskim uređajima (MDR).
- **Signal iz prototipa:** sestri se beleženje svidelo, ali je htela da zna „da li je to u redu?“.
- Detalji: [`../docs/design/2026-11-29-product-vision-and-gap-analysis.md`](../docs/design/2026-11-29-product-vision-and-gap-analysis.md)

## 6b. Sloj radosti i izgled (Odluka osnivača #17 · `ADR-030`, 29. nov 2026)

- **Izgled:** pravac **B · Cute Pastel** (puter, lila, breskva, menta, zaobljena slova, jež u centru), uz proveru sa sestrom i još 4 mame.
- **Ponos bez krivice:** bebini „prvi put“ trenuci, kartica nedelje za Instagram priče, mesečna fotka (jednom mesečno, po želji), knjiga uspomena (`Uspomene`, Pro). Nikakvi nizovi dana.
- **Fotke:** samo na telefonu + šifrovana rezervna kopija; nikad u vidžetima, AI-ju ili izvozu.
- **Tabovi:** `Početna · Ritam · Nauka · Uspomene` (istorija prelazi u `Ritam`).
- **Učenje:** razgovori uživo sa mamama umesto analitike; i dalje „Data Not Collected“.
- Dizajn: https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb · detalji: [`../docs/design/2026-11-29-delight-and-visual-direction.md`](../docs/design/2026-11-29-delight-and-visual-direction.md)

## 6c. Fini osećaj po ekranima i Pastel izgled za Build #1 (Odluka osnivača #19 · `ADR-031`, 29. nov 2026; #18 ostaje rezervisan)

- **Pastel izgled ulazi u Build #1 (izmena Odluke #13 i `ADR-030`):** u TestFlight **Build #1** ulazi ublaženi pastel za dan (zelena `#216052` se povlači iz interfejsa), Night v3 `#101413` sa postojećim tekstom `#E4E6E1` i zagasitim lila/peščanim/žalfija akcentima, popravka kontrasta noćnih dugmadi `Hranjenje` / `Završi san` i miran ton teksta (bez uzvičnika, jedan format uzrasta). Provera sa 5 mama je samo provera utiska, ne rampa; noćni mir ostaje `21:00–07:00`.
- **Status (29. nov):** Pastel izgled je urađen u jednom PR-u (grana `claude/serene-hawking-xg0pfy`) i čeka pregled; izgled na iPhone-u proveravamo tek u Build #1.
- **Van Build #1 (posle potpisa pedijatra / posle pilota):** rasponi za uzrast iza dugmeta **„Zašto?“** (čekaju pregled pedijatra pre Talasa 2), `Uspomene` i fotke, proslava rekorda sna, nedeljna kartica, `Ritam` Koncept C (`Odluka #15`, bez stubičastih grafika) i `Pitaj` (`v1.2`, posebna pretplata).
- **Brojevi, izvori, prsten i rekordi sna (pravila za dalje):** `Početna` prikazuje samo brojeve, a izvori se sklapaju iza dodira samo na `Početna`, u podacima na `Ritam` i u noćnom pregledu — sve razvojne kartice (`Nauka`, neutralni `Obrazac nedelje`, `Prvi put`, mesečna fotka i `Pitaj`) zadržavaju jednu vidljivu liniju izvora i napomenu da aplikacija nije medicinski savet. Noćni prsten je statičan; proslava najdužeg sna važi samo danju, najviše jednom u 14 dana, za `>= 30 min` duži san i uz prekidač za isključivanje; ježić je dozvoljen i na vidžetima, StandBy prikazu i Aktivnostima uživo.
- Detalji: [`../docs/design/2026-11-29-feel-spec-gap-audit.md`](../docs/design/2026-11-29-feel-spec-gap-audit.md) · kanvas: https://claude.ai/artifact/Ec6zc9JSJnh215Sa4DcfFb#page-pastelb

## 7. Parking za posle verzije 1.0 (zaključan raspored po talasima — `ADR-022`, `ADR-023`, `ADR-026`, `ADR-027` i `ADR-028`)

Verzija `1.0.0` (sa `WOW-001`–`004` po `ADR-027`) ostaje zaključana za TestFlight i pilot sa mamama (4–6 nedelja besplatnog prozora za prve ocene). Sve istražene potrebe mama iz sveta raspoređene su u 4 mirna, strogo dozirana talasa u [Specifikaciji 08](docs/08-POST-V1-PRODUCT-ROADMAP-AND-SPECS.md):

1. **Talas 1 — Verzija `1.1.0` (*Noćna lakoća u 3 ujutru + `Mali Ritam Pro`*):**
   - **Besplatno zauvek za sve mame:** iPhone *StandBy* noćni sat na punjaču (automatski crveni OLED prikaz bez otključavanja), unos u 1 dodir *„Ponovi poslednje“*, nežno skraćivanje zaboravljenog tajmera (bez alarma koji bude bebu), beležnica u 3 ujutru *„Pitaj pedijatra / patronažnu“*, tihi režim *„Teška noć“* (pauza grafika na 24–48h), mirni ekran podrške za večernji plač (*PURPLE crying* + 10-minutni predah), prilagodljiv početak dana (`06:00`/`07:00`), 7-dnevni **prstenovi rasta (`Growth Rings`)**, taktilno listanje dana na satu, dnevne uspomene (*7 noći / Prvih 40 dana / 100 podoja*), kartica bezbednog čuvanja izdojenog mleka u `Za smenu`, skrivanje kategorija koje više ne trebaju i `iOS 18+` prečice u Kontrolnom centru.
   - **Jednokratni porodični `Mali Ritam Pro` (`$9.99 USD` RS / `€24.99` EU / `$24.99` SAD, *Data Not Collected*):** Rutinska iCloud (`CKShare`) sinhronizacija između dva iPhone-a (samo hranjenje, spavanje i pelene — privatne beleške nikad ne idu na oblak), pregled izmuzanja/zaliha i težine novorođenčeta, `30–365` dana Ritma + prstenovi rasta za štampu, 1-strani PDF za pedijatra (sa automatski ubačenim pitanjima za lekara i 1 besplatnim probnim PDF-om), blizanci/više beba uz uporedni prikaz, šabloni za smenu (`Tata`, `Baka`, `Dadilja`) i topla ćilibarna noćna tema + opcioni dnevni papirni šejder proverenog kontrasta (`watchOS` ostaje van `1.1.0`).
2. **Talas 2 — Verzija `1.2.0` (*Nauka 24/7, objedinjeni Mirni AI saputnik i briga o mami — `ADR-027` + `ADR-028`*):**
   - **Besplatno zauvek za sve mame (`0` podataka napušta telefon):** Objedinjeni brzi vodič od **24 najčešća pitanja i noćna straha** u `Nauka` (100% bez interneta, uz potpis pedijatra i patronažne sestre + trenutni `0 s` sigurnosni zid za znake uzbune), deljive **Nežne naučne kartice za porodicu i bake** za Viber/WhatsApp (*voda/čaj pre 6m, promaja i utopljavanje, široki povoj, bezbedan krevetac*), strogo privatni **Mamin mirni kutak** (oporavak posle porođaja/carskog reza + 1-dodir *„Tihi signal“* poruka partneru, potpuno zaključan na telefonu kao `Dnevna nega`), brzi čipovi za beleške u 1 dodir i nova dnevna stanja ježića (`morningStretch`/`tuckedLeaf` + dnevni dodir ježića).
   - **Posebna mala AI pretplata (`ADR-029` menja `ADR-028`; ranije: uključeno u Pro bez doplate):** **Mirni AI saputnik 24/7** sa tihim glasovnim mikrofonom i transkripcijom (srpska ekavica preko Cloudflare Whisper-a bez čuvanja zvuka + engleski direktno na telefonu, uz svestan ručni klik na `Pitaj`), pametnim čipovima i kratkim poljem za pitanje — čita samo anonimne brojeve i 5-dnevne/7-dnevne obrasce same bebe (nikad ime bebe, beleške ni `Dnevnu negu`), odmah prikazuje pilulu transparentnosti + uspavanog/čitalačkog ježića dok slaže jednu mirnu 3-delnu karticu (Gemini 2.5 Flash uz GPT-4.1-mini rezervu, fer granica `15/dan · 100/mes` uz automatski oflajn povratak) i čisto prelazi App Store oznaku na *„Data Not Linked to You“* uz jednokratnu jasnu saglasnost i regionalni prekidač za bezbedan pilot.
3. **Talas 3 — Verzija `1.3.0` (*Od 5. do 18. meseca i opcioni Apple Watch*):** Privremeni režim **Pojačano praćenje i udobnost** za dane sa temperaturom (čisto činjenična temperatura, mokre pelene i lične beleške — **nula doziranja lekova i nula alarma**), mirni dnevnik **Prve hrane i 9 glavnih alergena** (osnovni dnevnik i zaključavanje namirnice posle reakcije besplatni; 1-strani PDF za alergologa u `Pro`), povezano beleženje trostrukog hranjenja (`dojenje + dohrana + pumpica`) i opcioni `watchOS` dodatak u `Pro`.
4. **Talas 4 — Verzija `1.4.0` i uslovna `2.0.0`:** Štampana porodična knjiga uspomena za 1. rođendan (*Boshi Techo* PDF u `Pro` na samom telefonu, bez čuvanja slika u bazi), a `v2.0` (`Stage D` deljenje između iPhone i Android telefona uz *PiyoSup* kodove za bake/dadilje) gradi se **isključivo ako se ispune sva 3 stroga uslova**: `>= 12.000–15.000` mesečno aktivnih korisnika, potvrđen cenovni test i otvoren srpski `d.o.o.`.
