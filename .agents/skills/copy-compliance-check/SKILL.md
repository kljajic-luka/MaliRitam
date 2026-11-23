---
name: copy-compliance-check
description: Verify bilingual sr-Latn (Ekavica) + en parity across Localizable.xcstrings and Swift sources, enforce zero forbidden clinical/gendered/guilt copy, validate PrivacyInfo.xcprivacy, and confirm ITSAppUsesNonExemptEncryption = false.
---

# Copy & Privacy Compliance Check Skill (`/copy-compliance-check`)

Run the deterministic script below instead of manually reading localization catalogs or Swift copy files:

```bash
python3 .agents/skills/copy-compliance-check/scripts/check_copy_and_privacy.py
```

## What It Checks

1. `ios/LittleRhythmApp/Resources/Localizable.xcstrings`: version `1.0`, `sourceLanguage == "sr-Latn"`, `>= 250` keys, 100% `sr-Latn` + `en` parity, zero forbidden gendered/clinical/guilt words or phrases.
2. Swift sources under `ios/LittleRhythmApp`, `ios/LittleRhythmWidgets`, and user-facing catalogs in `ios/LittleRhythmCore`: same non-clinical, gender-neutral, zero-Netflix copy rules.
3. `ios/PrivacyInfo.xcprivacy`: valid Apple plist XML, `NSPrivacyTracking == false`, empty `NSPrivacyCollectedDataTypes`, no undeclared tracking domains.
4. `ios/LittleRhythmApp/Info.plist`: valid plist XML with `ITSAppUsesNonExemptEncryption == false`.
5. Hygiene: zero committed `.env*`, `.p8`, `.p12`, `.cer`, `.mobileprovision`, `.mrbak`, or `Local.xcconfig` files inside `ios/`.

## Reporting

Report results to the Product Owner in plain everyday Serbian (`sr-Latn`, Ekavica), clearly separating verified checks from any macOS/device-only checks (`BLOCKED (needs Mac/device)`).
