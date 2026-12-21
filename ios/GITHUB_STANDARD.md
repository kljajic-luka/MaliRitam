# Mali Ritam — Kratak vodič za GitHub i čisto vođenje verzija

Ovo je naš jednostavan standard na jednoj strani za vođenje **Malog Ritma** na GitHub-u — napravljen po praksi ozbiljnih aplikacija, a dovoljno lagan za rad od par sati nedeljno.

---

## 1. Zlatna pravila (uvek važe)

1. **`main` je „čista polica“:** Na glavnoj grani uvek stoji samo proverena verzija koja se pali bez greške i može odmah na telefon.
2. **Jedna mala tema = jedna radna grana:**
   - `fix/...` — popravka greške (npr. `fix/nocni-tajmer-poravnanje`)
   - `feat/...` — nova mogućnost (npr. `feat/pro-checkup-pdf`)
   - `docs/...` — dokumentacija i tekstovi (npr. `docs/kompas-nedelja-2`)
   - `chore/...` — podešavanja i GitHub provere
   - `release/v1.0.0` — kratka grana za zaključavanje verzije pred TestFlight ili Apple prodavnicu
3. **Čitljive poruke promena (dnevnik broda):**
   - Format: `tip(oblast): kratak opis šta je urađeno`
   - Primer: `fix(home): ispravljeno prelamanje dugmeta kod krupnog teksta`
   - U opisu dodaj 1 rečenicu **zašto** i broj tiketa (`Fixes #12`).
4. **Spajanje preko zahteva (*Pull Request* -> *Squash & Merge*):**
   - Automatski otvara našu kratku kontrolnu listu (`.github/PULL_REQUEST_TEMPLATE.md`) i pokreće proveru.
   - *Squash & Merge* spaja sve sitne probe iz radne grane u **jedan čist zapis** na `main`.
5. **Privatnost bez izuzetka:**
   - U tiketima, porukama promena i logovima **NIKADA** ne upisujemo prava imena mama/beba, datume rođenja ni stvarne zapise.
   - Stari veb prototip (`src/`, `lib/`) i lokalni tajni fajl `.env.local` **ne idu** na našu čistu iPhone granu.

---

## 2. Šta je već automatski podešeno u folderu `.github/`

| Fajl | Čemu služi u praksi |
|---|---|
| `.github/workflows/ios-ci.yml` | **Štedljivi automatski proverivač (Linux PR):** brza provera jezika, privatnosti i Linux Core testova na svaki PR (`Tier 1–2`), dok je macOS `Tier 3` ručni (`ADR-035`; macOS PR kapija i simulator QA rade u `codemagic.yaml`). |
| `.github/workflows/testflight-upload.yml` | **Ručno slanje na TestFlight bez Mac-a:** gradi `Release` arhivu sa `main` ili `v*` oznake, proverava `ZERO_LEAKS` / ikonice / `codesign`, šalje na TestFlight preko `App Manager` API ključa (`ADR-022` D5) i pravi anotiranu oznaku `build/<N>` na tačan `SHA` komita. |
| `.github/PULL_REQUEST_TEMPLATE.md` | Kontrolna lista koja se sama pojavi pri svakom spajanju na `main`. |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | Šablon za prijavu greške sa ugrađenim upozorenjem za privatnost. |
| `.github/ISSUE_TEMPLATE/beta_feedback.yml` | Šablon za beleženje anonimnih utisaka prvih 10–30 mama. |
| `.github/ISSUE_TEMPLATE/feature_parking.yml` | Šablon za čuvanje dobrih ideja za verzije 1.1 i 2.0 bez ometanja verzije 1.0. |
| `.github/SECURITY.md` | Zvanična pravila kako se bezbedno prijavljuje bezbednosni propust. |
| `.github/CODEOWNERS` | Spremna lista vlasnika kritičnih fajlova (uključuješ kad upišeš svoje GitHub ime). |
| `.github/release.yml` | Automatski razvrstava beleške za svaku novu verziju (`v1.0.0-beta.1`, `v1.0.0`). |

---

## 3. Najlakše povezivanje sa ličnim (Student) nalogom — radi iz bilo kog foldera

Sve smo zapakovali u **jednu bezbednu skriptu** koju možeš da pokreneš iz **bilo kog foldera** na svom Mac-u (ne menja tvoj globalni poslovni nalog):

```bash
bash /Users/kljaja01/Desktop/mali-ritam/ios/scripts/setup_personal_github.sh && source ~/.zshrc
```

### Šta ta jedna komanda automatski radi za tebe
1. **Lokalni potpis samo za ovaj projekat (`--local`):** Zaključava `kljajic-luka <luka.kljajic.21@singimail.rs>` i SSH adresu `git@github-personal:kljajic-luka/mali-ritam-ios.git` (tako da nikad ne povuče poslovni nalog).
2. **Odvojen SSH nadimak (`github-personal` u `~/.ssh/config`):** Koristi tvoj postojeći lični ključ `~/.ssh/id_ed25519` — poslovni `github-hireai` ostaje netaknut. *(Ako taj ključ još nije dodat na GitHub pod nalogom `kljajic-luka`, skripta će ti ga sama kopirati u clipboard i reći tačno gde da ga nalepiš.)*
3. **Pametni `gh` + `ghp` u `~/.zshrc`:**
   - **Svuda drugde na računaru:** običan `gh` ostaje **100% tvoj poslovni nalog** (`luka-hireai`).
   - **Kad si u folderu `mali-ritam`:** i običan `gh` automatski koristi `kljajic-luka` (uz izuzetak `gh auth` komandi).
   - **Iz bilo kog foldera na računaru:** komanda `ghp` (npr. `ghp pr list` ili `ghp issue list`) uvek koristi `kljajic-luka`.
4. **Automatsko podešavanje celog GitHub-a (bez ručnog kliktanja):**
   - Pravi privatni repozitorijum `kljajic-luka/mali-ritam-ios` i šalje zaključanu čistu granu `main`.
   - Podešava **Squash & Merge** i automatsko brisanje starih radnih grana.
   - Pravi svih **10 standardnih oznaka (Labels)**.
   - Uključuje **zaštitu glavne grane (`main`)**, privatnu prijavu bezbednosnih propusta i (gde plan dozvoljava) zaštitu od curenja lozinki (*Secret scanning & Push protection*).

> **Jedine 2 sitnice koje po želji klikneš na GitHub stranici (1 minut):**
> 1. Pod **Settings -> Code security** proveri da su **Secret scanning** i **Push protection** uključeni (ako ih već imaš na Student Pro paketu).
> 2. Pod **Projects -> New project (Board)** napravi jednostavnu tablu sa 4 kolone: `Čeka red` · `Ove nedelje (max 3)` · `Na proveri na telefonu` · `Završeno`.

> **Bonus tvog GitHub Student Education paketa (besplatan GitHub Pro):** Dobijaš **3.000 besplatnih minuta mesečno** (umesto 2.000), **besplatnu zaštitu glavne grane (`main`) na privatnom repozitorijumu** i lakši put za besplatnu stranicu privatnosti i podrške!

---

## 4. Kako svakodnevno radiš iz bilo kog foldera (kratki primeri)

- **Provera stanja aplikacije iz bilo kog foldera:** `ghp run list -R kljajic-luka/mali-ritam-ios`
- **Otvaranje nove radne grane i spajanje (kad si u projektu):**
  ```bash
  git switch -c fix/moj-zadatak
  # ... izmene i commit ...
  git push -u origin fix/moj-zadatak
  gh pr create
  ```
  *(Unutar foldera `mali-ritam` i sam `gh` već zna da koristi `kljajic-luka`, a `ghp` radi isto to iz bilo kog foldera!)*

---

## 5. Kako zaključavamo prvu čistu iPhone tačku (bez diranja starog veb prototipa)

Pošto u istom folderu stoji i stari veb prototip, na našu čistu granu šaljemo **isključivo** iPhone projekat, pravila i GitHub konfiguraciju:
- Proverimo da su na listi za slanje **samo** `ios/`, `.github/`, `.agents/` i `.gitignore` (nikad `.env.local`, nikad neproverene izmene iz `src/` ili `lib/`).
- Prvu zaključanu tačku čuvamo porukom:
  `chore(ios): zaključana početna verzija Mali Ritam 1.0 sa dokumentacijom i GitHub proverama`
- Tek kad si spreman da je pošalješ na svoj privatni GitHub, povežemo adresu `git@github-personal:...` i pošaljemo je jednim čistim korakom.

---

## 6. Oznake verzija i sledljivost do TestFlight-a (`v1.0.0-beta.N` → `build/<N>`)

- **`v1.0.0-beta.1`, `v1.0.0-beta.2` (`v1.0.0-beta.N`)** — svaka beta verzija spremna za tvoj telefon ili TestFlight pilot sa mamama.
- **`build/<N>`** — anotirana Git oznaka koju `.github/workflows/testflight-upload.yml` **automatski** pravi i šalje na tačan `SHA` komita odmah posle uspešnog slanja na TestFlight (uz ispis verzije, broja gradnje, `SHA` i oznake u *Step Summary* kartici), tako da se svaki TestFlight broj gradnje uvek može vratiti na tačan kod.
- **`v0.9.0-pre-audit`** — zaključana sigurnosna početna tačka (ne briše se; zastarele `preview-*` oznake su uklonjene).
- **`v1.0.0`** — prva javna verzija u Apple prodavnici (`v1.0.1` brza popravka, `v1.1.0` buduća verzija `Mali Ritam Pro`).

### Korak-po-korak protokol za svaku beta verziju (`v1.0.0-beta.N`)

1. **Seci `[Unreleased]` u dnevniku promena (na radnoj grani → PR na `main`):**
   - Pokreni `./scripts/release.sh --cut-changelog v1.0.0-beta.N`.
   - Skripta prebacuje stavke iz `## [Unreleased]` i sve fajlove iz `ios/changelog.d/` (jedan mali fajl po PR-u) u sekciju sa datumom `## [1.0.0-beta.N] - YYYY-MM-DD` u [CHANGELOG.md](CHANGELOG.md), a iznad nje ostavlja prazan `## [Unreleased]` naslov (obavezan za `scripts/check-docs-drift.py`) i briše te fajlove. Pregled unapred: `python3 scripts/changelog.py preview`.
   - Spoji tu izmenu na `main` kroz PR.
2. **Napravi i pošalji SemVer oznaku sa čistog `main`-a:**
   - Pokreni `./scripts/release.sh v1.0.0-beta.N` (proverava čist radni direktorijum, `MARKETING_VERSION` u `ios/project.yml`, postojanje `## [1.0.0-beta.N]` u `CHANGELOG.md`, pokreće `./scripts/check.sh` i pravi lokalnu anotiranu oznaku).
   - Pregledaj `git show v1.0.0-beta.N` i pošalji oznaku: `git push origin v1.0.0-beta.N`.
3. **Pošalji na TestFlight (`Actions` iz iPad Safari-ja):**
   - Otvori **GitHub → Actions → `TestFlight Cloud Upload (Mac-Free iPad Pipeline)` → Run workflow**.
   - Izaberi granu `main` sa poljem `release_tag: v1.0.0-beta.N` (ili direktno oznaku `v1.0.0-beta.N` u padajućem meniju) — workflow ostaje ručan po `ADR-035` radi uštede macOS minuta, koristi least-privilege **`App Manager`** API ključ (`ADR-022` D5) i po završetku upisuje `build/<N>` na tačan izgrađeni `SHA`.
