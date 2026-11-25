# Little Rhythm / Mali Ritam — Real-Device & 3 A.M. Hardware QA Runbook (v2.0 / Release 1.0)

This runbook guides **100% Mac-free iPad -> TestFlight cloud uploads**, physical iPhone installation, dark-room 3 a.m. **Quiet Bedside Notebook** ergonomic verification, accessibility auditing, dual Live Activities & Privacy-Safe Widget testing, and durability edge-case drills for **Mali Ritam / Little Rhythm v2.0 (Release 1.0)**.

> **Important Honesty Gate:** Automated simulator tests (`LittleRhythmAppUITests` + `LittleRhythmVisualQATests`) verify functional flows, `performAccessibilityAudit()`, and `SYNTHETIC SIMULATOR CAPTURE` screenshots on `iPhone SE (3rd gen)` and `iPhone 16`. Physical hardware checks below must be executed on a real iPhone before any external TestFlight or App Store release and remain marked **`NOT RUN (requires physical iPhone)`** until completed by the owner.

---

## 1. 100% Mac-Free iPad Setup & TestFlight Upload Guide (`ADR-022` — Zero MacBook Needed)

You can set up signing and ship **Build #1** straight to your iPhone using **only iPad Safari + the free offline `a-Shell` app** on iPad (and **TestFlight** on iPhone). Once configured, every future upload is **one tap** in GitHub Actions (~8–10 minutes on `macos-26`, `~$0.65` per upload).

> **CRITICAL PRIVACY & SECURITY WARNING — READ FIRST:**
> **NEVER paste, upload, or screenshot** your private key (`dist.key`), `.p12` certificate file, `.p12` password, `.mobileprovision` files, or App Store Connect `.p8` key into **any** AI chat, messaging app, or public webpage. Keep all private keys **100% offline on your iPad** and paste base64 strings **ONLY** into **GitHub -> Settings -> Secrets and variables -> Actions**.

### 1.1 One-Time Apple Developer Portal Setup (in iPad Safari)
Open **[developer.apple.com/account](https://developer.apple.com/account)** in iPad Safari (signed into your paid Individual Apple Developer Program account):

1. **Create the App Group:**
   - Go to **Certificates, Identifiers & Profiles -> Identifiers -> `+` -> App Groups**.
   - Description: `Mali Ritam Shared Widget Group`
   - Identifier: **`group.com.kljaja.littlerhythm`** -> **Continue -> Register**.
2. **Register Explicit App ID #1 (Main iPhone App):**
   - Go to **Identifiers -> `+` -> App IDs -> App**.
   - Description: `Mali Ritam`
   - Bundle ID (**Explicit**): **`com.kljaja.littlerhythm`**
   - Capabilities: check **App Groups** -> click **Configure** -> select **`group.com.kljaja.littlerhythm`** -> **Save -> Continue -> Register**.
   - *(Do NOT enable iCloud/CloudKit, Push Notifications, or In-App Purchase for Release 1.0.)*
3. **Register Explicit App ID #2 (Widgets & Live Activities Extension):**
   - Go to **Identifiers -> `+` -> App IDs -> App**.
   - Description: `Mali Ritam Widgets`
   - Bundle ID (**Explicit**): **`com.kljaja.littlerhythm.widgets`**
   - Capabilities: check **App Groups** -> click **Configure** -> select **`group.com.kljaja.littlerhythm`** -> **Save -> Continue -> Register**.
4. **Create the App Record in App Store Connect:**
   - Open **[appstoreconnect.apple.com](https://appstoreconnect.apple.com)** in iPad Safari -> **Apps -> `+` -> New App**.
   - Platform: **iOS**, Primary Language: **English (U.K.)**, Bundle ID: **`com.kljaja.littlerhythm`**, SKU: `maliritam-ios-v1`.

### 1.2 Generate Persistent `-legacy` Apple Distribution `.p12` Offline on iPad (`a-Shell`)
Install the free, open-source **[a-Shell](https://apps.apple.com/app/a-shell/id1473805438)** app on your iPad (or `a-Shell mini` — includes `openssl` and runs 100% offline).

1. **Generate your private key and Certificate Signing Request (CSR) offline in `a-Shell`:**
   ```sh
   mkdir -p ~/Documents/lr-signing && cd ~/Documents/lr-signing
   openssl genrsa -out dist.key 2048
   openssl req -new -key dist.key -out dist.csr -subj "/CN=Mali Ritam Distribution/C=RS"
   ```
   *(Tip: Use plain ASCII characters in `-subj` above so CSR creation never triggers encoding quirks.)*
2. **Issue your persistent Apple Distribution certificate in iPad Safari:**
   - Open **developer.apple.com -> Certificates -> `+` -> Apple Distribution** -> **Continue**.
   - Tap **Choose File** -> pick **`On My iPad -> a-Shell -> lr-signing -> dist.csr`** -> **Continue**.
   - Tap **Download** to save `distribution.cer` into iPad **Files (`Downloads`)**, then move/copy `distribution.cer` into **`On My iPad -> a-Shell -> lr-signing/`**.
3. **Bundle into a macOS-compatible `-legacy` `.p12` offline in `a-Shell`:**
   - OpenSSL 3 defaults break macOS `security import`, so **`-legacy` is mandatory**:
   ```sh
   cd ~/Documents/lr-signing
   openssl x509 -in distribution.cer -inform DER -out dist.pem -outform PEM
   openssl pkcs12 -export -legacy -out apple-dist.p12 -inkey dist.key -in dist.pem
   ```
   - Enter a strong passphrase when prompted and store it safely in Apple Passwords / iCloud Keychain (you will save it as `BUILD_CERTIFICATE_PASSWORD`).
   - *(If your `a-Shell` OpenSSL build ever reports `Error loading legacy provider` or `unknown option -legacy`, run `openssl pkcs12 -export -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1 -out apple-dist.p12 -inkey dist.key -in dist.pem` instead.)*
   - *(Why persistent `.p12`? It avoids Apple's Cloud-Managed signing `ITMS-90035` / `FB25351765` Unicode NFD bug for Serbian diacritics such as `Kljajić`, and the CI workflow verifies strict `codesign` + NFC `csreq` automatically before uploading.)*

### 1.3 Download Both Explicit App Store Provisioning Profiles & Admin API Key (iPad Safari)
1. **Provisioning Profile #1 (`com.kljaja.littlerhythm`):**
   - In **developer.apple.com -> Profiles -> `+` -> Distribution -> App Store Connect**.
   - App ID: **`com.kljaja.littlerhythm`** -> select your new **Apple Distribution** certificate -> Name: `MaliRitam_AppStore_App` -> **Generate -> Download**.
   - Move the downloaded file into **`On My iPad -> a-Shell -> lr-signing/`** and rename it `app.mobileprovision`.
2. **Provisioning Profile #2 (`com.kljaja.littlerhythm.widgets`):**
   - Repeat **Profiles -> `+` -> Distribution -> App Store Connect**.
   - App ID: **`com.kljaja.littlerhythm.widgets`** -> select the **same** Apple Distribution certificate -> Name: `MaliRitam_AppStore_Widgets` -> **Generate -> Download**.
   - Move it into **`On My iPad -> a-Shell -> lr-signing/`** and rename it `widgets.mobileprovision`.
3. **App Store Connect Admin API Key:**
   - Open **appstoreconnect.apple.com -> Users and Access -> Integrations -> App Store Connect API -> Team Keys -> `+`**.
   - Name: `MaliRitam_GitHub_TestFlight`, Access: **`Admin`** -> **Generate**.
   - Copy the **Issuer ID** (top of page) and the new **Key ID**.
   - Tap **Download** *(Apple allows only one download!)* and move `AuthKey_<KEY_ID>.p8` into **`On My iPad -> a-Shell -> lr-signing/`**.

### 1.4 Base64-Encode Offline in `a-Shell` & Save the 7 GitHub Repository Secrets
In `a-Shell`, encode the 4 binary/key files directly to your iPad clipboard one at a time using `openssl` (zero cloud intermediary; replace `<KEY_ID>` with your exact 10-character Key ID):

```sh
cd ~/Documents/lr-signing
openssl base64 -A -in apple-dist.p12 | tr -d '\r\n' | pbcopy           # -> paste into BUILD_CERTIFICATE_BASE64
openssl base64 -A -in app.mobileprovision | tr -d '\r\n' | pbcopy      # -> paste into APP_PROVISION_PROFILE_BASE64
openssl base64 -A -in widgets.mobileprovision | tr -d '\r\n' | pbcopy  # -> paste into WIDGET_PROVISION_PROFILE_BASE64
openssl base64 -A -in AuthKey_<KEY_ID>.p8 | tr -d '\r\n' | pbcopy      # -> paste into ASC_PRIVATE_KEY_BASE64
```

Open your GitHub repository in iPad Safari -> **Settings -> Secrets and variables -> Actions -> New repository secret** and add all **7** secrets:

| Secret Name | Value |
|---|---|
| `BUILD_CERTIFICATE_BASE64` | Base64 output of `apple-dist.p12` (copied above) |
| `BUILD_CERTIFICATE_PASSWORD` | The passphrase you set when creating `apple-dist.p12` |
| `APP_PROVISION_PROFILE_BASE64` | Base64 output of `app.mobileprovision` (`com.kljaja.littlerhythm`) |
| `WIDGET_PROVISION_PROFILE_BASE64` | Base64 output of `widgets.mobileprovision` (`com.kljaja.littlerhythm.widgets`) |
| `ASC_KEY_ID` | 10-character Key ID from App Store Connect |
| `ASC_ISSUER_ID` | UUID Issuer ID from App Store Connect |
| `ASC_PRIVATE_KEY_BASE64` | Base64 output of `AuthKey_<KEY_ID>.p8` |

> **Save a safe offline copy** of `dist.key`, `apple-dist.p12`, and `AuthKey_<KEY_ID>.p8` in your personal password manager or encrypted iPad Files folder, then clear clipboard history once secrets are saved.

### 1.5 Trigger Build #1 & Install on Your iPhone (1 Tap)
1. Ensure GitHub Actions billing/quota is available (CI runs on a `$0` budget with macOS verification tiers manual-only; each TestFlight upload runs on `macos-26`).
2. When you approve the upload after Apple Developer enrollment completes, **Build #1 is cut directly from `main`** (including the Calm Premium redesign per `ADR-024` — never from a separate freeze branch). In iPad Safari, open **GitHub -> Actions -> `TestFlight Cloud Upload (Mac-Free iPad Pipeline)` -> Run workflow**:
   - Branch: **`main`**
   - `build_number`: leave blank *(automatically uses `github.run_number` so every upload auto-increments without manual commits)*
   - `run_ui_smoke`: leave **`false`** *(keeps uploads fast & low-cost; flip to `true` when you want a Simulator smoke check before archiving)*
   - Tap **Run workflow**.
3. Wait ~8–12 minutes for the green checkmark (the workflow automatically runs `./scripts/check.sh`, `./scripts/gen-xcodeproj.sh`, `audit_copy_and_release.sh`, `sips -g hasAlpha` icon check, `ZERO_LEAKS` binary audit, `codesign --verify --strict`, `ITMS-90035` NFC `csreq` check, and TestFlight upload).
4. Wait ~5–15 minutes for Apple TestFlight processing, then open **TestFlight** on your **iPhone** (and **iPad** to confirm iPhone-compatibility layout!) and tap **Install**.

*(Because `ios/LittleRhythmApp/Info.plist` sets `ITSAppUsesNonExemptEncryption = NO`, TestFlight clears export compliance automatically without blocking every build.)*

---

## 2. Dark-Room Quiet Bedside Notebook (`#F7F4EF` Day / `#121817` Night) & 3 A.M. Ergonomics

Perform this checklist in a **dark room** after 2 minutes of dark adaptation, holding the iPhone in **one hand** (left or right thumb only) at ~25–30% screen brightness:

- [ ] **Quiet Bedside Notebook Palette Check (`Jutarnji lan` `#F7F4EF` / `Noćni mir` `#121817`):**
  - Tap the top toolbar moon/sun button (or test between `21:00–06:29` with Auto Night Calm enabled) so **`Noćni mir`** is active.
  - **Pass Criteria:** Deep warm ink background (`#121817`), elevated surface (`#171F1D` / `#1E2826`), soft border hairlines (`#2B3835`), warm off-white primary text (`#E6EEE9`), muted sage secondary text (`#A1B3AA`), and soft mint accent (`#9FD9C2`) produce zero harsh glare and zero white flash when opening or dismissing sheets.
  - Switch to **`Jutarnji lan`** in daylight and confirm warm linen paper (`#F7F4EF`), surface (`#FCFBF8`), deep pine ink (`#212B2A`), and botanical green accent (`#216052`).
- [ ] **Layered 3 A.M. Home Hierarchy & 2-Tap Fast Paths:**
  - Verify `Početna` keeps active timer strips (`Spavanje je u toku`, `Dojenje u toku`), the shared 3-row `Poslednji zapisi` ledger, and the three `>= 52 pt` primary action rows (`Hranjenje`, `Pelena`, `Spavanje`) above the hairline divider.
  - **2-Tap Feed:** Tap **`Hranjenje`** (Tap 1) -> tap **`Zabeleži sada`** (Tap 2). Sheet dismisses immediately, plays a subtle haptic tick, updates `Poslednji zapisi`, and shows **`Sačuvano · Poništi`** for 8 seconds.
  - **2-Tap Diaper:** Tap **`Pelena`** (Tap 1) -> tap **`Mokra`**, **`Prljava`**, **`Oba`**, or **`Zabeleži sada (bez detalja)`** (Tap 2). Sheet dismisses immediately on Tap 2.
  - **1-Tap Undo:** Tap **`Poništi`** within 8 seconds and verify the entry is immediately undone.
- [ ] **Live Dual-Side Breastfeeding Timer:**
  - Open **`Hranjenje`** -> switch segmented control to **`Tajmer dojenja`** -> tap **`Leva strana`**.
  - Verify the active nursing strip appears on `Početna` with `.monospacedDigit()` timers (`Leva`, `Ukupno`), **`Prebaci na: Desna`**, **`Pauziraj`**, **`Sačuvaj podoj`**, and **`Odbaci`**.
  - Switch to **`Desna`**, pause, resume, and tap **`Sačuvaj podoj`**. Verify per-side and total durations are saved in `Zapisi`.
- [ ] **Below-the-Fold Companions (`Dnevna nega`, `Vreme na stomaku`, Brain Micro-Insight):**
  - Scroll below the hairline on `Početna`.
  - Tap **`+3 min`** on `Vreme na stomaku` -> verify 1-tap save + Undo banner.
  - Tap **`Sledeća`** and **`Pročitaj u Nauka`** on the collapsible **`Šta bebin mozak radi sada`** card -> verify it switches to the `Nauka` tab and expands the cited research card.

---

## 3. 4-Tab Companion Verification (`Početna`, `Ritam`, `Nauka`, `Zapisi`)

- [ ] **Tab 2 — `Ritam` (24-Hour Concentric Radial Clock & 7-Day Factual Charts):**
  - Inspect the native SwiftUI `Canvas` 24-hour radial clock (`00`, `06`, `12`, `18` markers, `20:00–06:30` night shading, concentric 7-day rings, day sleep `#216052`/`#9FD9C2`, night sleep `#3B505C`/`#8BA9BC`, feed markers `#A85832`/`#E29E78`).
  - Tap through the horizontal day-selector chips (`Danas`, `Juče`, dates) and verify the factual breakdown card updates immediately.
  - Inspect the three 7-day Swift `Charts` (`San po danima`, `Hranjenja po danima`, `Pelene po danima`) and confirm sparse days display `"—"` with **zero** target lines, goal bands, or adequacy scores.
- [ ] **Tab 3 — `Nauka` (Blumberg Interactive Decoder & Peer-Reviewed Cards):**
  - Tap all 5 chips in **`Da li je ovo normalno?`** (`Trzanje u snu`, `Zvukovi i stenjanje`, `Osmeh u snu`, `Naglo buđenje`, `Kratke dremke`) and verify the explanation and *"Kada proveriti sa pedijatrom"* box update smoothly.
  - Expand all 5 research cards (NYU Fenton/Wallisch, Iowa Blumberg, UMass Spencer, Emory Lampl, AAP & Halo Beba Safe Sleep) and verify external links (`halobeba.rs`, `aap.org`) open in Safari.
- [ ] **Tab 4 — `Zapisi` & Private `Dnevna nega`:**
  - Verify day-grouped headers, category filter chips (`Sve`, `San`, `Hranjenje`, `Pelene`, `Vreme na stomaku`, `Dnevna nega`), and visible **`Izmeni`** / **`Obriši`** buttons on every row.
  - Tap **`Upravljaj negom`**, add **`Vitamin D`** via template, log an entry, and immediately tap **`Zabeleži davanje`** a second time -> verify the calm accidental double-tap debounce prompt (**`Već zabeleženo nedavno`** / **`Dodaj još jedan unos`**) appears before logging a duplicate.
  - Open **`Za smenu`**, **`Za pregled`**, and **`Dnevna razglednica`** from the top toolbar and confirm **`Vitamin D` never appears** in any shared view.

---

## 4. Accessibility Hardware Audit (VoiceOver, Dynamic Type `AX5`, Reduce Motion, Contrast)

- [ ] **VoiceOver Navigation & Zero Timer Chatter:**
  - Enable VoiceOver on physical iPhone (**Settings -> Accessibility -> VoiceOver**).
  - Verify toolbar buttons announce **`Za smenu`**, **`Pregledi`**, **`Jutarnji lan` / `Noćni mir`**, and **`Podešavanja`**.
  - While Sleep or Breastfeeding timer is running, focus the timer strip and confirm VoiceOver reads the spoken duration on focus without chattering on every 1-second tick.
  - Verify `RhythmRadialClockView` exposes a combined spoken summary of the selected day's sleep and feeds.
- [ ] **Dynamic Type `AX5` (`Accessibility Extra Extra Extra Large`):**
  - Set **Settings -> Accessibility -> Display & Text Size -> Larger Text -> AX5**.
  - Walk through all 4 tabs and modal sheets; confirm all `HStack` rows reflow cleanly into `VStack` layouts with zero text clipping or overlap.

---

## 5. Lock Screen Dual Live Activities, Home Screen Widget & Portability Drills

- [ ] **Drill 1 — Dual Lock Screen Live Activities & Locked-Nightstand Durability (`requiresAuthentication` + Class C Spool):**
  - Start both a Sleep timer and a Breastfeeding timer, then lock the iPhone.
  - **Pass Criteria:** Lock Screen and Dynamic Island render neutral `#121817` banners (`Spavanje · od HH:mm` with **`Zaustavi`**; `Dojenje · Leva/Desna` with **`Promeni`** and **`Sačuvaj`**) with zero baby nickname or notes.
  - Tap **`Promeni`** and **`Zaustavi`** on the Lock Screen -> verify iOS requires Face ID / Passcode unlock and updates SQLite in the background (`supportedModes = .background`).
  - *(If testing with a paired Apple Watch Smart Stack or tapping right as the phone locks)* confirm the action is durably spooled to Class C `PendingIntentOps.jsonl`, replays with exact monotonic duration upon unlock, and never silently drops a sleep or nursing record.
- [ ] **Drill 2 — Privacy-Safe Home Screen Widget (`LatestLedgerWidget`):**
  - Add the **Mali Ritam** Small and Medium widgets to the iOS Home Screen while `Vidžet na početnom ekranu` is OFF in `Podešavanja`.
  - **Pass Criteria:** Widget displays neutral placeholder *"Uključi vidžet u Podešavanjima"*.
  - Enable `Vidžet na početnom ekranu` in `Podešavanja` -> verify widget shows only the 3 latest timestamps (`Hranjenje`, `Pelena`, `Spavanje`).
  - Disable the toggle -> verify `WidgetProjection.json` is immediately deleted and widget reverts to the neutral placeholder.
- [ ] **Drill 3 — Encrypted JSON Backup (`.mrbak`), Legacy Web Import & Nara/Huckleberry CSV Import:**
  - In `Podešavanja -> Rezervna kopija i uvoz podataka`, create an encrypted JSON backup with an 8+ character passphrase (`.mrbak`), then test previewing and restoring it (verifying wrong passphrase rejection).
  - Test importing a Legacy Mali Ritam Web `.json` file and a Nara Baby / Huckleberry `.csv` file via the preview sheet.
- [ ] **Drill 4 — Double-Confirmed Full Local Erase (`Obriši sve podatke`):**
  - In `Podešavanja`, trigger **`Obriši sve podatke`** and complete both confirmation alerts.
  - **Pass Criteria:** SQLite tables (`babies`, `events`, `care_items`, `care_entries`, drafts, preferences), `PendingIntentOps.jsonl`, `WidgetProjection.json`, active Live Activities, pre-migration snapshots, and temp export files are permanently wiped (`WAL checkpoint + VACUUM`), returning the app to Onboarding.
- [ ] **Drill 5 — Spare-iPhone Quick Start / iCloud Device-Transfer Verification (`isExcludedFromBackup = true`):**
  - On a spare iPhone with synthetic records logged, first export an encrypted `.mrbak` backup to Files/AirDrop.
  - Perform an iCloud restore or Quick Start device transfer to a second test device (or erase & restore from device backup) and launch Mali Ritam.
  - **Pass Criteria:** Document the exact OS transfer outcome (expected: primary DB is excluded from iCloud/desktop backups, so the restored phone opens cleanly to Onboarding with zero leaked records). Then restore the `.mrbak` file via `Podešavanja -> Rezervna kopija i uvoz` and verify 100% of synthetic records, care items, and preferences return intact.

### TestFlight Beta Privacy Reminder (Before Inviting External Families)
- TestFlight's built-in screenshot feedback tool sends tester screenshots directly to App Store Connect. Before inviting Wave 1/Wave 2 beta families, explicitly remind testers **never to attach screenshots containing real baby names or private `Dnevna nega` notes** in TestFlight feedback or support emails.

---

<details>
<summary><strong>Appendix (Optional — Only if a MacBook Is Available Later): Legacy Mac Xcode &amp; USB Sideloading</strong></summary>

### Prerequisites
1. A Mac with **Xcode 26+ (iOS 26 SDK)** and **XcodeGen** (`brew install xcodegen`) installed, cloned to a **non-iCloud local path** (e.g. `~/Code/mali-ritam`, never `~/Desktop` or `~/Documents` if iCloud sync is enabled).
2. An iPhone running **iOS 17.0+** connected via USB-C or Lightning data cable with **Settings -> Privacy & Security -> Developer Mode -> On**.

### Build Configurations (`Debug`, `BetaSynthetic`, `Release`)
The project defines three isolated configurations under `ios/Config/`:
- **`Debug`** (`com.kljaja.littlerhythm.dev`, App Group `group.com.kljaja.littlerhythm.dev`): Local Xcode development and UI test scenarios.
- **`BetaSynthetic`** (`com.kljaja.littlerhythm.beta`, App Group `group.com.kljaja.littlerhythm.beta`): Internal visual/usability testing with synthetic scenario support isolated from real data.
- **`Release`** (`com.kljaja.littlerhythm`, App Group `group.com.kljaja.littlerhythm`): Strict production build with `UITestScenarioSeeder` and all synthetic fixture code paths completely compiled out.

### Sideloading Steps
1. Generate the gitignored Xcode project from `ios/project.yml`:
   - Run `./scripts/gen-xcodeproj.sh` from the repository root.
   - *(Optional)* To override `DEVELOPMENT_TEAM` locally without modifying tracked files, create a gitignored `ios/Local.xcconfig` with `DEVELOPMENT_TEAM = YOUR_TEAM_ID`.
2. Open `ios/LittleRhythm.xcodeproj` in Xcode (`open ios/LittleRhythm.xcodeproj`).
3. Confirm **`LittleRhythmApp`** and **`LittleRhythmWidgets`** targets under **Signing & Capabilities** show **Automatically manage signing** with your **Team** (persist any permanent build setting edits in `ios/project.yml`, never Xcode's GUI).
4. Select your physical iPhone in the Xcode run destination toolbar and press **`Cmd+R`**.
5. If using a free Personal Team on first install, trust your developer certificate on iPhone under **Settings -> General -> VPN & Device Management**.

</details>
