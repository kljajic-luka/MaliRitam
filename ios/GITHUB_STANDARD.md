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
| `.github/workflows/ios-ci.yml` | **Štedljivi automatski proverivač (0 €):** brza provera jezika i privatnosti na Linux-u (20s) na svaku izmenu; Swift testovi i čistoća `Release` verzije na macOS-u samo kad se menja kod; pun simulator i 11 slika na 1 klik ili za svaku `v*` verziju. |
| `.github/PULL_REQUEST_TEMPLATE.md` | Kontrolna lista od 5 stavki koja se sama pojavi pri svakom spajanju na `main`. |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | Šablon za prijavu greške sa ugrađenim upozorenjem za privatnost. |
| `.github/ISSUE_TEMPLATE/beta_feedback.yml` | Šablon za beleženje anonimnih utisaka prvih 10–30 mama. |
| `.github/ISSUE_TEMPLATE/feature_parking.yml` | Šablon za čuvanje dobrih ideja za verzije 1.1 i 2.0 bez ometanja verzije 1.0. |
| `.github/SECURITY.md` | Zvanična pravila kako se bezbedno prijavljuje bezbednosni propust. |
| `.github/CODEOWNERS` | Spremna lista vlasnika kritičnih fajlova (uključuješ kad upišeš svoje GitHub ime). |
| `.github/release.yml` | Automatski razvrstava beleške za svaku novu verziju (`v1.0.0-beta.1`, `v1.0.0`). |

---

## 3. Odvojen lični (Student) nalog samo za ovaj projekat — dok poslovni ostaje globalni

Sve je podešeno tako da se tvoj poslovni i lični GitHub **nikada** ne pomešaju (poslovni nalog i `hireai-me` pravila na ovom računaru ostaju 100% netaknuti):

### Šta je već lokalno podešeno u ovom folderu
- **Lokalni potpis promena (`--local`):** Samo za `/Users/kljaja01/Desktop/mali-ritam` zaključani su `user.name = kljajic-luka` i `user.email = luka.kljajic.21@singimail.rs`.
- **Odvojen SSH adresar (`origin`):** Ovaj projekat je vezan za adresu `git@github-personal:kljajic-luka/mali-ritam-ios.git` (umesto HTTPS-a, kako nikada ne bi povukao poslovni `gh` token).

### Jednokratna podešavanja na tvom Mac-u (2 minuta — bez pravljenja novih ključeva)
Na tvom Mac-u **već postoje** tvoj lični SSH ključ (`~/.ssh/id_ed25519` za `luka.kljajic.21@singimail.rs`) i već si ulogovan u `gh` sa oba naloga (poslovni je podrazumevani, a `kljajic-luka` je već sačuvan u Keychain-u). Ostaju samo ova **2 kratka koraka**:

1. **Dodaj lični SSH nadimak `github-personal` u `~/.ssh/config`** (potpuno isto kao što već imaš `github-hireai` za posao):
   ```bash
   cat <<'EOF' >> ~/.ssh/config

   # Lični Student nalog (kljajic-luka) za Mali Ritam
   Host github-personal
     HostName github.com
     User git
     IdentityFile ~/.ssh/id_ed25519
     IdentitiesOnly yes
   EOF
   ```
   *(Proveri na [github.com/settings/keys](https://github.com/settings/keys) dok si ulogovan kao `kljajic-luka` da je tvoj ključ `~/.ssh/id_ed25519.pub` već dodat na taj nalog; ako nije, kopiraj ga sa `pbcopy < ~/.ssh/id_ed25519.pub` i nalepi.)*

2. **Dodaj kratku prečicu `ghp` (*gh personal*) u `~/.zshrc`** — da običan `gh` uvek ostane poslovni, a `ghp` u letu koristi `kljajic-luka` bez prebacivanja aktivnog naloga:
   ```bash
   echo 'alias ghp='\''GH_TOKEN="$(gh auth token --user kljajic-luka)" gh'\''' >> ~/.zshrc && source ~/.zshrc
   ```
   - Običan `gh` i svi poslovni repozitorijumi ostaju **100% poslovni**.
   - Za *Mali Ritam* u terminalu koristiš `ghp` (npr. `ghp pr create`, `ghp issue list`, `ghp run list`).

> **Bonus tvog GitHub Student Education paketa (besplatan GitHub Pro):** Dobijaš **3.000 besplatnih minuta mesečno** (umesto 2.000), **besplatnu zaštitu glavne grane (`main`) na privatnom repozitorijumu** i lakši put za besplatnu stranicu privatnosti i podrške!

---

## 4. Jednokratno pravljenje privatnog repozitorijuma i podešavanja (5 minuta)

1. Kad budeš spreman da pošalješ prvu zaključanu verziju na GitHub, napravi **Privatni (Private)** prazan repozitorijum `kljajic-luka/mali-ritam-ios` i pošalji kod jednim korakom:
   ```bash
   ghp repo create kljajic-luka/mali-ritam-ios --private
   git -C /Users/kljaja01/Desktop/mali-ritam push -u origin main
   ```
   *(Ne koristimo `--source` kako `gh` ne bi zamenio naš SSH `github-personal` link za HTTPS.)*
2. Na GitHub stranici novog repozitorijuma uključi ove 4 stvari:
   - **Settings -> Branches / Rulesets -> `main`:** uključi *Require a pull request before merging*, *Require status checks to pass* (`1. Brza provera` + `2. Jezgro` kad se menja kod), *Block force pushes*. (Besplatno uz Student paket!)
   - **Settings -> General -> Pull Requests:** ostavi uključeno **Allow squash merging** (i uključi *Automatically delete head branches* da se stare radne grane same brišu posle spajanja).
   - **Settings -> Code security:** uključi **Secret scanning** i **Push protection** (besplatno blokira slučajno slanje lozinki).
   - **Issues -> Labels:** dodaj ove kratke oznake: `bug`, `beta-feedback`, `clinical-copy`, `privacy-security`, `docs`, `parking-v1.1`, `parking-v2.0`, `P0-blokira-test`, `P1-pre-objave`, `P2-kasnije`.
3. Opciono otvori **Projects -> New project (Board)** sa tačno **4 kolone**: `Čeka red` · `Ove nedelje (max 3)` · `Na proveri na telefonu` · `Završeno`.
4. `.github/CODEOWNERS` i `.github/ISSUE_TEMPLATE/config.yml` su već podešeni za `kljajic-luka/mali-ritam-ios`.

---

## 5. Kako zaključavamo prvu čistu iPhone tačku (bez diranja starog veb prototipa)

Pošto u istom folderu stoji i stari veb prototip, na našu čistu granu šaljemo **isključivo** iPhone projekat, pravila i GitHub konfiguraciju:
- Proverimo da su na listi za slanje **samo** `ios/`, `.github/`, `.agents/` i `.gitignore` (nikad `.env.local`, nikad neproverene izmene iz `src/` ili `lib/`).
- Prvu zaključanu tačku čuvamo porukom:
  `chore(ios): zaključana početna verzija Mali Ritam 1.0 sa dokumentacijom i GitHub proverama`
- Tek kad si spreman da je pošalješ na svoj privatni GitHub, povežemo adresu `git@github-personal:...` i pošaljemo je jednim čistim korakom.

---

## 6. Oznake verzija za mame (da uvek znaš ko šta ima na telefonu)

- **`v1.0.0-beta.1`, `v1.0.0-beta.2`...** — svaka verzija poslata na tvoj telefon ili na TestFlight za 10–30 mama.
- **`v1.0.0`** — prva javna verzija u Apple prodavnici.
- **`v1.0.1`** — brza popravka greške.
- **`v1.1.0`** — buduća verzija (`Mali Ritam Pro`).

Kada pravimo novu verziju za mame: ažuriramo [CHANGELOG.md](CHANGELOG.md), stavimo GitHub oznaku (`tag`, npr. `v1.0.0-beta.1`), GitHub automatski pokrene pun simulator i napravi uredne beleške o verziji (*Release Notes*).
