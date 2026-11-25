#!/usr/bin/env python3
"""Canonical bilingual copy, PrivacyInfo.xcprivacy, Info.plist export compliance,
and secret-hygiene linter for Mali Ritam / Little Rhythm (Linux & macOS).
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
    "dijagnoza", "lek", "leka", "leku", "lekom", "lekovi", "lekova", "lekove",
    "hydrated", "he", "she", "his", "her",
    "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
    "streak", "niz", "obavezno", "cilj",
    "terapije", "terapiju", "terapijom", "terapiji", "terapijama", "therapy",
}

FORBIDDEN_LOCALIZABLE_ONLY_WORDS = {"medication", "medications"}

FORBIDDEN_PHRASES = [
    "sve je u redu", "siguran dokaz", "dovoljno mleka",
    "dovoljno sna", "odlično napreduje", "zdrav ritam",
    "preporučena strana", "prozor budnosti", "trening sna",
    "moraš danas", "enough milk", "all is well", "healthy rhythm",
    "netflix", "hidratacija potvrđena",
    "nega i terapija", "care & therapy", "care &amp; therapy", "care and therapy",
]

INTERNAL_ENUM_MEDICATION_RE = re.compile(r"\.medication\b")
MEDICATION_WORD_RE = re.compile(r"\bmedications?\b")


def extract_words(text: str) -> set[str]:
    scrubbed = text.lower().replace("ne moraš", "")
    return {w for w in re.split(r"[^a-zA-ZčćšžđČĆŠŽĐ]+", scrubbed) if w}


def has_quoted_medication_literal(source: str) -> bool:
    scrubbed = INTERNAL_ENUM_MEDICATION_RE.sub("", source)
    return bool(MEDICATION_WORD_RE.search(scrubbed.lower()))


def main() -> int:
    repo_root = Path(__file__).resolve().parents[1]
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

    catalog_forbidden_words = FORBIDDEN_WORDS | FORBIDDEN_LOCALIZABLE_ONLY_WORDS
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
            bad_words = words & catalog_forbidden_words
            if bad_words:
                violations.append(f"Localizable.xcstrings [{key}][{lang}]: forbidden words {sorted(bad_words)}")
            for phrase in FORBIDDEN_PHRASES:
                if phrase in lower:
                    violations.append(f"Localizable.xcstrings [{key}][{lang}]: forbidden phrase '{phrase}'")

    # 2. Swift user-facing copy audit (internal Swift enum raw value `.medication` remains allowed)
    swift_dirs = [ios_root / "LittleRhythmApp", ios_root / "LittleRhythmWidgets"]
    core_catalogs = [
        ios_root / "LittleRhythmCore/Sources/RhythmContent/ScienceCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/MomSupportCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/SerbianFormatter.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/FamilyPostcardFormatter.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/FeedbackMessageBuilder.swift",
    ]
    swift_files = [p for d in swift_dirs for p in sorted(d.rglob("*.swift"))] + core_catalogs
    for path in swift_files:
        src = path.read_text(encoding="utf-8")
        lower = src.lower()
        words = extract_words(lower)
        if "moraš" in words:
            violations.append(f"{path.relative_to(repo_root)}: unnegated 'moraš'")
        bad_words = words & FORBIDDEN_WORDS
        if bad_words:
            violations.append(f"{path.relative_to(repo_root)}: forbidden words {sorted(bad_words)}")
        if has_quoted_medication_literal(src):
            violations.append(f"{path.relative_to(repo_root)}: forbidden UI string literal containing 'medication'")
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

    # 5. Deterministic WCAG 2.1 palette contrast & Widget parity audit (Day & Night)
    contrast_pairs_checked = check_palette_contrast(ios_root, violations)

    if violations:
        for v in violations:
            print(f"VIOLATION: {v}", file=sys.stderr)
        print(f"FAIL: {len(violations)} compliance violation(s) found.", file=sys.stderr)
        return 1

    print(
        f"PASS [lint-copy]: {len(strings)}/{len(strings)} bilingual keys, {len(swift_files)} Swift files, "
        f"{contrast_pairs_checked} WCAG Day/Night contrast pairs, "
        "PrivacyInfo.xcprivacy, Info.plist (ITSAppUsesNonExemptEncryption=NO), and secret hygiene clean."
    )
    return 0


def _relative_luminance(rgb: tuple[int, int, int]) -> float:
    def channel(value: int) -> float:
        c = value / 255.0
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4

    return 0.2126 * channel(rgb[0]) + 0.7152 * channel(rgb[1]) + 0.0722 * channel(rgb[2])


def _contrast_ratio(a: tuple[int, int, int], b: tuple[int, int, int]) -> float:
    la, lb = _relative_luminance(a), _relative_luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def _hex_to_rgb(hex_str: str) -> tuple[int, int, int]:
    val = int(hex_str, 16)
    return ((val >> 16) & 0xFF, (val >> 8) & 0xFF, val & 0xFF)


def check_palette_contrast(ios_root: Path, violations: list[str]) -> int:
    theme_path = ios_root / "LittleRhythmApp/Design/NurseryTheme.swift"
    widget_path = ios_root / "LittleRhythmWidgets/LatestLedgerWidget.swift"
    if not theme_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Design/NurseryTheme.swift")
        return 0

    theme_src = theme_path.read_text(encoding="utf-8")
    palettes: dict[str, dict[str, tuple[int, int, int]]] = {}
    for theme in ("day", "night"):
        match = re.search(rf"public static let {theme} = NurseryPalette\((.*?)\n    \)", theme_src, re.S)
        if not match:
            violations.append(f"NurseryTheme.swift: missing NurseryPalette.{theme}")
            continue
        tokens = {
            k: _hex_to_rgb(hx)
            for k, hx in re.findall(r"(\w+):\s*Color\(hex:\s*0x([0-9A-Fa-f]{6})\)", match.group(1))
        }
        palettes[theme] = tokens

    checked = 0
    for theme, tokens in palettes.items():
        for fg in ("primaryText", "secondaryText", "accent", "warningAccent"):
            for bg in ("background", "surface", "elevatedSurface"):
                if fg not in tokens or bg not in tokens:
                    violations.append(f"NurseryTheme.{theme}: missing color token '{fg}' or '{bg}'")
                    continue
                ratio = _contrast_ratio(tokens[fg], tokens[bg])
                checked += 1
                if ratio < 4.5:
                    violations.append(
                        f"WCAG AA contrast failure in NurseryPalette.{theme}: "
                        f"{fg} on {bg} is {ratio:.2f}:1 (< 4.50:1)"
                    )
        if "onAccentText" in tokens and "accent" in tokens:
            ratio = _contrast_ratio(tokens["onAccentText"], tokens["accent"])
            checked += 1
            if ratio < 4.5:
                violations.append(
                    f"WCAG AA contrast failure in NurseryPalette.{theme}: "
                    f"onAccentText on accent is {ratio:.2f}:1 (< 4.50:1)"
                )
        for chart_token in ("chartDaySleep", "chartNightSleep", "chartFeedMarker", "chartDiaperWet", "chartDiaperDirty"):
            if chart_token in tokens and "surface" in tokens:
                ratio = _contrast_ratio(tokens[chart_token], tokens["surface"])
                checked += 1
                if ratio < 3.0:
                    violations.append(
                        f"WCAG non-text contrast failure in NurseryPalette.{theme}: "
                        f"{chart_token} on surface is {ratio:.2f}:1 (< 3.00:1)"
                    )

    if widget_path.exists() and "day" in palettes and "night" in palettes:
        widget_src = widget_path.read_text(encoding="utf-8")
        widget_blocks = re.findall(r"WidgetNotebookPalette\((.*?)\n\s+\)", widget_src, re.S)
        if len(widget_blocks) >= 2:
            for theme, block in (("night", widget_blocks[0]), ("day", widget_blocks[1])):
                w_tokens = {
                    k: (int(float(r)), int(float(g)), int(float(b)))
                    for k, r, g, b in re.findall(
                        r"(\w+):\s*Color\(red:\s*([0-9.]+)\s*/\s*255\.0,\s*green:\s*([0-9.]+)\s*/\s*255\.0,\s*blue:\s*([0-9.]+)\s*/\s*255\.0\)",
                        block,
                    )
                }
                for key in ("background", "surface", "primaryText", "secondaryText", "accent", "border"):
                    if key in w_tokens and key in palettes[theme] and w_tokens[key] != palettes[theme][key]:
                        violations.append(
                            f"LatestLedgerWidget.swift ({theme}) token '{key}' {w_tokens[key]} "
                            f"drifted from NurseryTheme.swift {palettes[theme][key]}"
                        )
    return checked


if __name__ == "__main__":
    raise SystemExit(main())
