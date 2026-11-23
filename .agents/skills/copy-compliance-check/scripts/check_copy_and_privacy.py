#!/usr/bin/env python3
"""Deterministic bilingual copy, PrivacyInfo.xcprivacy, Info.plist export compliance,
and secret-hygiene verifier for Mali Ritam / Little Rhythm (runs on Linux and macOS).
"""

from __future__ import annotations

import json
import plistlib
import re
import sys
from pathlib import Path

FORBIDDEN_WORDS = {
    "spavao", "spavala", "jeo", "jela", "dečak", "devojčica",
    "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
    "dobio", "dobila", "hidratacija", "doza", "terapija",
    "dijagnoza", "lek", "hydrated", "he", "she", "his", "her",
    "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
    "streak", "niz", "obavezno", "cilj",
    "terapije", "terapiju", "terapijom", "therapy",
}

FORBIDDEN_PHRASES = [
    "sve je u redu", "siguran dokaz", "dovoljno mleka",
    "dovoljno sna", "odlično napreduje", "zdrav ritam",
    "preporučena strana", "prozor budnosti", "trening sna",
    "moraš danas", "enough milk", "all is well", "healthy rhythm",
    "netflix", "hidratacija potvrđena",
]

APPROVED_THERAPY_CONTEXTS = [
    "nega i terapija", "care & therapy", "care &amp; therapy",
    "care and therapy", "caretherapy", "carecategory",
]

APPROVED_CARE_MEDICATION_LINE = 'case .medication: return pick("lek", "medication")'


def extract_words(text: str, allow_care_medication_label: bool = False) -> set[str]:
    scrubbed = text.lower().replace("ne moraš", "")
    for ctx in APPROVED_THERAPY_CONTEXTS:
        scrubbed = scrubbed.replace(ctx, " ")
    if allow_care_medication_label:
        scrubbed = scrubbed.replace(APPROVED_CARE_MEDICATION_LINE, " ")
    return {w for w in re.split(r"[^a-zA-ZčćšžđČĆŠŽĐ]+", scrubbed) if w}


def main() -> int:
    repo_root = Path(__file__).resolve().parents[4]
    ios_root = repo_root / "ios"
    violations: list[str] = []

    # 1. Bilingual Localizable.xcstrings audit
    catalog_path = ios_root / "LittleRhythmApp/Resources/Localizable.xcstrings"
    data = json.loads(catalog_path.read_text(encoding="utf-8"))
    if data.get("version") != "1.0":
        violations.append("Localizable.xcstrings version must be '1.0'")
    if data.get("sourceLanguage") != "sr-Latn":
        violations.append("Localizable.xcstrings sourceLanguage must be 'sr-Latn'")

    strings = data.get("strings", {})
    if len(strings) < 250:
        violations.append(f"Expected >= 250 localization keys, found {len(strings)}")

    for key, entry in strings.items():
        locs = entry.get("localizations", {})
        sr = locs.get("sr-Latn", {}).get("stringUnit", {}).get("value", "")
        en = locs.get("en", {}).get("stringUnit", {}).get("value", "")
        if not sr or not en:
            violations.append(f"Missing sr-Latn/en parity on key '{key}'")
            continue
        for lang, val in (("sr-Latn", sr), ("en", en)):
            lower = val.lower()
            words = extract_words(lower)
            if "moraš" in words:
                violations.append(f"Localizable.xcstrings [{key}][{lang}]: unnegated 'moraš'")
            bad_words = words & FORBIDDEN_WORDS
            if bad_words:
                violations.append(f"Localizable.xcstrings [{key}][{lang}]: forbidden words {sorted(bad_words)}")
            for phrase in FORBIDDEN_PHRASES:
                if phrase in lower:
                    violations.append(f"Localizable.xcstrings [{key}][{lang}]: forbidden phrase '{phrase}'")

    # 2. Swift user-facing copy audit
    swift_dirs = [ios_root / "LittleRhythmApp", ios_root / "LittleRhythmWidgets"]
    core_catalogs = [
        ios_root / "LittleRhythmCore/Sources/LittleRhythmCore/Domain/ScienceCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/LittleRhythmCore/Formatting/MomSupportCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/LittleRhythmCore/Formatting/SerbianFormatter.swift",
        ios_root / "LittleRhythmCore/Sources/LittleRhythmCore/Formatting/FamilyPostcardFormatter.swift",
    ]
    swift_files = [p for d in swift_dirs for p in sorted(d.rglob("*.swift"))] + core_catalogs
    for path in swift_files:
        lower = path.read_text(encoding="utf-8").lower()
        words = extract_words(lower, allow_care_medication_label=(path.name == "CareTherapyViews.swift"))
        if "moraš" in words:
            violations.append(f"{path.relative_to(repo_root)}: unnegated 'moraš'")
        bad_words = words & FORBIDDEN_WORDS
        if bad_words:
            violations.append(f"{path.relative_to(repo_root)}: forbidden words {sorted(bad_words)}")
        for phrase in FORBIDDEN_PHRASES:
            if phrase in lower:
                violations.append(f"{path.relative_to(repo_root)}: forbidden phrase '{phrase}'")

    # 3. PrivacyInfo.xcprivacy & Info.plist XML validation
    privacy_path = ios_root / "PrivacyInfo.xcprivacy"
    if not privacy_path.exists():
        violations.append("Missing ios/PrivacyInfo.xcprivacy")
    else:
        pdata = plistlib.loads(privacy_path.read_bytes())
        if pdata.get("NSPrivacyTracking") is not False:
            violations.append("PrivacyInfo.xcprivacy: NSPrivacyTracking must be false")
        if pdata.get("NSPrivacyTrackingDomains"):
            violations.append("PrivacyInfo.xcprivacy: NSPrivacyTrackingDomains must be empty")
        if pdata.get("NSPrivacyCollectedDataTypes"):
            violations.append("PrivacyInfo.xcprivacy: NSPrivacyCollectedDataTypes must be empty")

    app_plist_path = ios_root / "LittleRhythmApp/Info.plist"
    if not app_plist_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Info.plist")
    else:
        apdata = plistlib.loads(app_plist_path.read_bytes())
        if apdata.get("ITSAppUsesNonExemptEncryption") is not False:
            violations.append("ios/LittleRhythmApp/Info.plist: ITSAppUsesNonExemptEncryption must be false")

    widgets_plist_path = ios_root / "LittleRhythmWidgets/Info.plist"
    if widgets_plist_path.exists():
        plistlib.loads(widgets_plist_path.read_bytes())

    # 4. Secret / sensitive artifact hygiene inside ios/
    forbidden_exts = (".p8", ".p12", ".cer", ".mobileprovision", ".mrbak", ".env")
    for p in ios_root.rglob("*"):
        if not p.is_file():
            continue
        if p.name.startswith(".env") or p.name == "Local.xcconfig" or p.suffix.lower() in forbidden_exts:
            violations.append(f"Forbidden secret/artifact file inside ios/: {p.relative_to(repo_root)}")

    if violations:
        for v in violations:
            print(f"VIOLATION: {v}", file=sys.stderr)
        print(f"FAIL: {len(violations)} compliance violation(s) found.", file=sys.stderr)
        return 1

    print(
        f"PASS: {len(strings)}/{len(strings)} bilingual keys, {len(swift_files)} Swift files, "
        "PrivacyInfo.xcprivacy, Info.plist (ITSAppUsesNonExemptEncryption=NO), and secret hygiene clean."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
