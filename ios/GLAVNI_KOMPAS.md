# Mali Ritam — Glavni kompas projekta (Jedino živo mesto istine)

> **Čemu služi ovaj dokument:** Ovo je jedina stranica koju treba da otvoriš na početku svake radne nedelje. Za 60 sekundi pokazuje šta je stvarno gotovo, šta radimo tačno sada (1–3 mala koraka), šta čeka ljudsku proveru i koja pravila nas čuvaju od gubljenja kontrole.

**Poslednje ažuriranje:** 25. novembar 2026.  
**Trenutna faza:** **Mirni premijum redizajn (`ADR-024`, Sesije 1–14) pre prvog TestFlight izdanja (`Build #1`)** — osnivač je odlučio da **Build #1 (prvi TestFlight) direktno uključuje Mirni premijum izgled** (bez zasebne stare „as-is” verzije): zadržavamo mirnu noćnu osnovu, unos u 2 dodira i privatnost, a dodajemo nežne opružne animacije, taktilni odziv, SF Pro Rounded naslove i brojeve, meke nijanse kategorija, topliji noćni režim za 3 ujutru i našeg animiranog ježića (gvaš ježić 02) na praznim ekranima, čekanju i uvodu.  
**Ritam rada:** Jedan kratak razgovor = jedan mali zadatak = čisto zatvaranje četa (`1 Goal = Hard Stop`)  
**Prvi veliki prag:** Završetak redizajna (S1–S13) -> **Build #1** na tvom iPhone-u preko TestFlight-a (3–5 noći + Sesija 14 finese), zatim zatvoreno testiranje sa **10–30 stvarnih mama i porodica u Srbiji**, pa javna objava u Apple prodavnici.

---

## 1. Stanje projekta danas (pregled za 60 sekundi)

| Oblast | Trenutni status | Šta to tačno znači u praksi |
|---|---|---|
| **Srce aplikacije, tajmeri i zaključani ekran (`PR #18`, `#21`)** | **GOTOVO I PROVERENO (`main`)** | Svih **90/90 Linux testova jezgra**, otporni tajmeri za spavanje i dojenje, zaštitni red (`PendingIntentOps.jsonl`) koji čuva 3 ujutru klikove čak i kad je telefon zaključan ili sa Apple Watch-a, i 36 provera kontrasta prolaze bez greške. |
| **Sva 4 ekrana aplikacije i čist neklinički tekst (`PR #22`)** | **100% SPREMNO ZA APPLE PREGLED** | Svi ekrani, tajmeri, privatna **`Dnevna nega`** (ranije *Nega i terapija*, uz kategoriju *Lična beleška* i mirnu proveru duplog dodira), `Za smenu`, `Za pregled`, `Dnevna razglednica`, šifrovana rezervna kopija i uvoz zapisa su završeni, sa 282/282 čista dvojezična ključa. |
| **Vizuelna i pristupačna provera ekrana (iOS 26 simulator)** | **100% PROVERENO (`PR #12` spojen)** | Svih **11 slika ekrana**, sva **4 taba uživo sa proverom kontrasta**, sve ikone aplikacije (`1024×1024` bez providnosti) i ceo tok unosa do najkrupnijih slova (`AX5`) prolaze bez greške. |
| **Slanje na tvoj iPhone bez MacBook-a (`PR #23` spojen)** | **100% SPREMNO ZA 1 KLIK** | Gotov je ručni GitHub oblak tok (`.github/workflows/testflight-upload.yml`) + korak-po-korak uputstvo za **iPad Safari + besplatni oflajn `a-Shell`** u [`QA_DEVICE_RUNBOOK.md`](QA_DEVICE_RUNBOOK.md) (sa automatskom proverom slova `ć` / `ITMS-90035` i ikonica pre slanja). |
| **Pravni, poreski i komercijalni plan (`ADR-022`, `ADR-023`)** | **100% ZAKLJUČANO (`#1, #2, #3, #5, #6`)** | Zaključani su uzrast `9+`, isključenje Francuske dok se ne prijavi ANSSI, **Cloudflare Pages** + dopunski uslovi uz Apple EULA, **javni TestFlight link (30 mesta)** bez slanja mejlova, kao i raspored budućih verzija `v1.1`–`v2.0` (`v1.0.0` ostaje zamrznut). |
| **Potpisi pedijatra, patronažne sestre i lektora** | **SPREMNO ZA SLANJE (Faza 2–4)** | Osveženi [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) (sa nazivom `Dnevna nega` i `Lična beleška`) spreman je za slanje paralelno sa pilotom za mame; sva 3 potpisa tražimo pre javne objave. |

---

## 2. Šta radimo tačno sada (Plan Mirni premijum S1–S14 -> Build #1)

1. **[U toku — Redizajn „Mirni premijum” (`ADR-024`, Sesije 1–13 pre Build #1)]** Prvi TestFlight (**Build #1**) seče se direktno sa `main` grane tek kad završimo kratak, disciplinovan niz od 13 sesija (S1 pravila i specifikacija ježića `#31` spojeno -> S2 `$0` CI i video provera animacija u PR-u -> **S3 podela `HomeView.swift` sledeća** -> S4–S12 ekrani, meke nijanse, noćni režim v3, pokreti i animirani ježić -> S13 završna provera čim se resetuje besplatna CI kvota oko 1. decembra 2026.). Ježić se pojavljuje animirano na svim praznim ekranima, čekanju i uvodu (uspavani ježić je glavni motiv), dok glavni ekran unosa na `Početna` ostaje potpuno čist za brza 2 dodira u 3 ujutru. *(Interno cepanje fajla `UtilitySheets.swift` ostaje parkirano.)*
2. **[Posle S13 — Build #1 na pravom iPhone-u (3–5 noći) -> Sesija 14 („Poslednjih 40%”)]** Čim Apple potvrdi nalog i prođe S13, otvaraš [`QA_DEVICE_RUNBOOK.md`](QA_DEVICE_RUNBOOK.md) (Odeljak 1) na iPad Safari-ju + `a-Shell` i jednim klikom šalješ **Build #1** na TestFlight. Posle 3–5 noći ličnog testa u mraku, u **Sesiji 14** radimo završne finese pod palcem pre pozivanja prvih mama.
3. **[Paralelno kad god ti odgovara]** Pošalji sveže očišćeni [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) pedijatru, patronažnoj sestri i lektoru za srpski jezik, i pripremi finalne prozirne PNG verzije ježića (gvaš ježić 02) za ubacivanje u Sesiji 11 (`design/mascot/README.md`).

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
- **Besplatna javna postavka (`0 €` na Cloudflare Pages):** Postavimo dvojezičnu stranicu privatnosti, dopunskih uslova (uz Apple Standard EULA) i podrške iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md) na **Cloudflare Pages** (bez kolačića), otvorimo EU e-mail za podršku i anonimnu anketu od 2 pitanja o telefonu partnera.
- **Apple nalog i TestFlight (`Non-Trader` u test fazi):** Otvoriš plaćeni Apple Developer nalog (`$99`/god kao fizičko lice), označiš `Non-Trader` za TestFlight i podeliš **ograničeni javni TestFlight link (do 30 mesta)** u zatvorenoj Viber/WhatsApp grupi (tako nikada ne šaljemo mejlove mama na američke servere). Paralelno predaš zahtev za *Poštanski fah* i eSIM za kasniji EU `Trader` status.
- **Stručni pregled paralelno:** Pošaljemo gotov [Paket za klinički i jezički pregled](CLINICAL_AND_COPY_REVIEW_PACK.md) pedijatru, patronažnoj sestri i lektoru za srpski jezik, kako bi njihov pregled tekao dok mame testiraju.

**Tačka provere za prelazak u Fazu 3:**
- TestFlight instalacija (**Build #2**) radi bez greške na tvom telefonu (i na iPad-u), stranica privatnosti i uslova se otvara javno, a stručni paket je poslat.

---

### Faza 3 (Nedelje 5–7): Zatvoreno testiranje sa 10–30 stvarnih mama u Srbiji
**Šta radimo:**
- **Dva mirna talasa poziva:**
  - *Talas 1 (Nedelja 5):* 5–8 najbližih mama/porodica na 5–7 dana — da brzo primetimo eventualne sitne nejasnoće.
  - *Talas 2 (Nedelje 6–7):* Proširujemo na ukupno 10–30 mama i porodica.
- **3–5 kratkih sesija tihog posmatranja („gledaj dok dodiruju — bez prekidanja”, 10 min):** Pošto aplikacija namerno ima **nula analitike i nula mejlova** (`Data Not Collected`), ankete nisu dovoljne da otkriju *gde* roditelj zastane prvog dana. Sa 3–5 novih mama iz Talasa 1 uradi 10-minutnu sesiju uživo (preko ramena ili uz deljenje ekrana):
  - *Pravilo privatnosti:* Koristite probne unose bez snimanja ekrana sa pravim imenom bebe ili beleškama iz `Dnevne nege`.
  - *Zlatno pravilo tišine:* Zamoli roditelja da razmišlja naglas i **nemoj uskakati da objašnjavaš** ako zastane — svako oklevanje duže od 5 sekundi je tačna sitnica koju popravljamo u `Build #3`.
  - *5 konkretnih zadataka (ukupno ~10 min):* (1) Prvo otvaranje i prolazak kroz početni ekran bez uputstva; (2) Beleženje hranjenja ili pelene jednom rukom + testiranje dugmeta `Poništi`; (3) Pokretanje tajmera spavanja ili dojenja i provera na zaključanom ekranu; (4) Pronalaženje pregleda `Za smenu` i provera da li primećuje gde su noćni režim, vidžet i Siri prečice; (5) Kratak pogled na `Ritam` i `Nauka` (da li je prazna crtica `"—"` jasna i mirna).
- **Ljudska povratna sprega (uz potpunu privatnost):** Mala zatvorena Viber ili WhatsApp grupa (ili direktne poruke po želji mame) + dva kratka upitnika (7. dan i 21. dan).
- **Disciplina tokom testa:** U `Build #3` popravljamo samo stvarne bagove i nejasnoće koje smo videli na sesijama ili koje su prijavile mame. Nove velike ideje zapisujemo u „Parking za kasnije“, ne ubacujemo ih usred testa.

**Tačka provere za prelazak u Fazu 4:**
- Bar 3–5 tihih sesija odrađeno i bar 10 mama je koristilo aplikaciju više dana (uključujući noćne unose), nema ozbiljnih grešaka ni rušenja aplikacije, i imamo jasnu sliku šta mamama najviše pomaže.

---

### Faza 4 (Nedelja 8+): Tiha besplatna objava `v1.0` (Balkan + prve ocene) -> Veliki globalni zamah sa `v1.1`
**Šta radimo:**
- Prikupljamo sva **3 ljudska potpisa** (pedijatar, patronažna sestra, lektor) i unosimo eventualne jezičke ili stručne finese.
- Kupujemo sopstveni domen (npr. `maliritam.rs` / `maliritam.com`) i prebacujemo stranicu privatnosti i e-mail podrške na zvaničnu adresu.
- **Tiha objava `v1.0` (Srbija/Balkan + pilot ocene):** Objavljujemo potpuno besplatnu verziju `1.0` uz oznaku **„Ne prikuplja podatke“ (*Data Not Collected*)** i čistu listu provera iz [Paketa za privatnost i Apple prodavnicu](PRIVACY_AND_APP_STORE_PACK.md) da mirno potvrdimo dugoročno zadržavanje i prikupimo prvih 30–50 stvarnih ocena bez trošenja velikog globalnog talasa pre nego što stigne sinhronizacija partnera.
- **Veliki globalni ASO/SEO zamah čuvamo za `v1.1` (`Mali Ritam Pro` + rutinska iCloud `CKShare` sinhronizacija):** Pre izlaska `v1.1` ulažemo punih 3–4 dana u vrhunske noćne App Store slike i posvećenu Cloudflare stranicu sa vodičima za prelazak sa Nara/Huckleberry aplikacija.

**Tačka provere:**
- **Mali Ritam 1.0** je javno dostupan u Apple prodavnici, bezbedan, miran, pravno i stručno čist, sa stvarnim pilot ocenama i jasnim signalom za `v1.1`.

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
2. **[Tabla aktivnih zadataka (`TASK_BOARD.md`)](../docs/TASK_BOARD.md)** — Pregled aktivnih i nedavno spojenih PR-ova (`#1–#23` spojeni), zaključanih fajlova i sledećeg pojedinačnog zadatka.
3. **[Odluke osnivača (`FOUNDER_DECISIONS.md`)](../docs/FOUNDER_DECISIONS.md)** — Sažetak ljudskih odluka pre Apple prodavnice (kategorija, uzrast `9+`, Francuska ANSSI, EU DSA poštanski fah, pravni i poreski okvir).
4. **[GITHUB_STANDARD.md](GITHUB_STANDARD.md)** — Kratak vodič za čisto čuvanje verzija, prijave grešaka, utiske mama i besplatne GitHub provere.
5. **[QA_DEVICE_RUNBOOK.md](QA_DEVICE_RUNBOOK.md)** — Korak-po-korak vodič za lični test na tvom iPhone-u u mračnoj sobi (Faza 1).
6. **[CLINICAL_AND_COPY_REVIEW_PACK.md](CLINICAL_AND_COPY_REVIEW_PACK.md)** — Gotov paket za slanje pedijatru, patronažnoj sestri i lektoru sa mestom za potpis (Faze 2–4).
7. **[PRIVACY_AND_APP_STORE_PACK.md](PRIVACY_AND_APP_STORE_PACK.md)** — Gotova dvojezična stranica privatnosti, dopunskih uslova i podrške (Cloudflare Pages HTML) + spisak koraka i ASO ključnih reči za Apple prodavnicu.

### Tehničke reference (za arhitektu i buduće izmene — ne moraš ih čitati svake nedelje)
- [ARCHITECTURE.md](ARCHITECTURE.md) — Kako su složeni delovi aplikacije.
- [DECISIONS.md](DECISIONS.md) — Zapisnik svih ključnih odluka od početka projekta (`ADR-001` do `ADR-024`, uključujući `ADR-024` Mirni premijum).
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

