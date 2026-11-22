# Bezbednost i prijava propusta (Security Policy) — Mali Ritam / Little Rhythm

## Privatnost u samoj osnovi
**Mali Ritam** (*Little Rhythm*) čuva sve podatke isključivo lokalno na iPhone uređaju korisnika, bez naloga, bez udaljenih servera i bez analitičkih alata (`Data Not Collected`).

## Kako bezbedno prijaviti propust
Ako primetiš potencijalni bezbednosni ili privatnosni propust (npr. u šifrovanju rezervne kopije, izolaciji sekcije `Nega i terapija`, vidžetu, aktivnostima na zaključanom ekranu ili uvozu fajlova):

1. **NIKADA ne otvaraj javni GitHub Issue** sa detaljima ranjivosti.
2. **NIKADA ne šalji stvarne podatke bebe, imena roditelja ni prave zapise** — koristi isključivo izmišljene (*synthetic*) primere.
3. Prijavi problem privatno:
   - Putem opcije **GitHub Private Vulnerability Reporting** (kartica *Security -> Advisories*), ili
   - E-poštom na zvaničnu adresu podrške navedenu u `ios/PRIVACY_AND_APP_STORE_PACK.md`.

## Šta proveravamo prioritetno (In Scope)
- Zaštita lokalne SQLite baze (`FileProtectionType.complete`, `isExcludedFromBackup = true`)
- Šifrovanje i dešifrovanje JSON rezervnih kopija (`CryptoKit` AES-GCM + PBKDF2)
- Stroga izolacija privatne sekcije `Nega i terapija` od `Za smenu`, `Za pregled`, `Dnevne razglednice`, CSV izvoza, Vidžeta i zaključanog ekrana
- Čistoća produkcione `Release` verzije (nula probnih/test kodova i nula neiskorišćenih dozvola)
- Zaštita od CSV formula i bezbedno parsiranje uvezenih fajlova

## Očekivano vreme odgovora
Projekat vodi samostalni osnivač; potvrda prijema bezbednosne prijave stiže u roku od **72 sata**, uz jasan plan ispravke pre narednog izdanja.
