---
trigger: model_decision
description: "Applies whenever editing user-facing English or Serbian copy, developmental science content, PrivacyInfo.xcprivacy, Info.plist compliance keys, os.Logger calls, or App Store metadata."
---

# Non-Clinical Copy, Localization & Privacy Guardrails

- **Apple Guideline 1.4.1 Compliance (3-Layer Pediatric Trust):**
  - Keep **Layer 1 (Factual Recorded Observations)** strictly separate from **Layer 2 (Peer-Reviewed Developmental Science in `Nauka`)**. Never emit **Layer 3 (Clinical Advice, Diagnosis, Adequacy Verdicts, or Dosing)**.
  - Frame rhythm summaries purely observationally (e.g., recent recorded pattern) with sparse-day `"—"` honesty — zero fake `0` counts, zero target bands, zero streaks, zero guilt copy.
  - Every developmental science card must include clickable peer-reviewed source citations directly beside the card (citing original researchers/universities, AAP, Halo Beba / UNICEF Serbia — never Netflix or *"Babies"*) plus an explicit non-medical reminder to consult a pediatrician or healthcare professional.
- **Gender-Neutral Bilingual Parity (`sr-Latn` Ekavica + `en`):**
  - Every user-facing string (UI, `Localizable.xcstrings`, `Nauka`, decoder, exports, `Dnevna razglednica`, errors) must ship in both `sr-Latn` (Ekavica with diacritics `č ć š ž đ`) and `en`.
  - Address caregivers neutrally without assuming parent role or baby gender; forbid gendered baby forms (`dečak`, `devojčica`, `spavao/spavala`, `jeo/jela`, `he/she/his/her`, `boy/girl`) and clinical/guilt words enforced by `ios/scripts/audit_copy_and_release.sh`.
- **Zero-PII Unified Logging (`os.Logger`):**
  - In Apple's `os.Logger`, dynamic numeric scalars (`Int`, `Double`, `Bool`) default to `.public`. Explicitly tag every dynamic number, duration, volume, timestamp, date, or identifier with `privacy: .private`.
  - Never log baby names or free-text care/therapy notes at all, and never transmit `MetricKit` payloads off-device automatically.
- **Privacy Manifest & Export Compliance Hygiene:**
  - Keep `ios/PrivacyInfo.xcprivacy` at `NSPrivacyTracking = false`, `NSPrivacyTrackingDomains = []`, and `NSPrivacyCollectedDataTypes = []`.
  - Declare ONLY active Required Reason API codes currently used (`CA92.1` for own `UserDefaults`, `C617.1` for container file timestamps; add `1C8F.1` only if App Group `UserDefaults` is used, and `E174.1` only if visibly reacting to free disk space).
  - Keep `ITSAppUsesNonExemptEncryption = false` in `ios/LittleRhythmApp/Info.plist` (relies solely on Apple OS `CryptoKit`/`CommonCrypto` with zero third-party cryptography).
