#!/usr/bin/env python3
"""Canonical bilingual copy, PrivacyInfo.xcprivacy, Info.plist export compliance,
and secret-hygiene linter for Mali Ritam / Little Rhythm (Linux & macOS).
"""

from __future__ import annotations

import json
import os
import plistlib
import re
import sys
from pathlib import Path

FORBIDDEN_WORDS = {
    "spavao", "spavala", "jeo", "jela", "dečak", "dečaka", "devojčica",
    "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
    "dobio", "dobila", "hidratacija", "doza", "terapija",
    "dijagnoza", "lek", "leka", "leku", "lekom", "lekovi", "lekova", "lekove",
    "hydrated", "he", "she", "his", "her",
    "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
    "streak", "streaks", "niz", "obavezno", "cilj",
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
    "excluded from icloud", "isključeni iz icloud", "bez automatske icloud",
    "no automatic cloud or desktop device backup",
    "switching phones does not automatically transfer local records",
    "zamena telefona ne prenosi automatski lokalne zapise",
]

INTERNAL_ENUM_MEDICATION_RE = re.compile(r"\.medication\b")
MEDICATION_WORD_RE = re.compile(r"\bmedications?\b")


def extract_words(text: str) -> set[str]:
    scrubbed = text.lower().replace("ne moraš", "")
    return {w for w in re.split(r"[^a-zA-ZčćšžđČĆŠŽĐ]+", scrubbed) if w}


def has_quoted_medication_literal(source: str) -> bool:
    scrubbed = INTERNAL_ENUM_MEDICATION_RE.sub("", source)
    return bool(MEDICATION_WORD_RE.search(scrubbed.lower()))


def check_localization_catalog(catalog_path: Path, violations: list[str]) -> dict:
    data = json.loads(catalog_path.read_text(encoding="utf-8"))
    if data.get("version") != "1.0":
        violations.append(f"{catalog_path.name} version must be '1.0'")
    if data.get("sourceLanguage") != "sr-Latn":
        violations.append(f"{catalog_path.name} sourceLanguage must be 'sr-Latn'")

    strings = data.get("strings", {})
    catalog_forbidden_words = FORBIDDEN_WORDS | FORBIDDEN_LOCALIZABLE_ONLY_WORDS
    format_token = re.compile(r"%(?:[1-9][0-9]*\$)?(?:@|lld|d|f)")
    for key, entry in strings.items():
        locs = entry.get("localizations", {})
        sr = locs.get("sr-Latn", {}).get("stringUnit", {}).get("value", "")
        en = locs.get("en", {}).get("stringUnit", {}).get("value", "")
        if not sr or not en:
            violations.append(f"Missing sr-Latn/en parity on key '{key}'")
            continue
        if entry.get("comment", "").startswith(("Build #1 R9", "Roadmap S5", "Roadmap S6")):
            if sorted(format_token.findall(sr)) != sorted(format_token.findall(en)):
                violations.append(f"{catalog_path.name} [{key}]: interpolation differs by language")
            if key.startswith(("home.morningBubble.waking.", "home.morningBubble.feed.")):
                if format_token.findall(sr) != ["%lld"]:
                    violations.append(f"{catalog_path.name} [{key}]: expected a numeric plural placeholder")
            for lang, val in (("sr-Latn", sr), ("en", en)):
                if "!" in val or re.search(r"[\U0001F300-\U0001FAFF]", val):
                    violations.append(f"{catalog_path.name} [{key}][{lang}]: exclamation mark or emoji")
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
    return strings


def main() -> int:
    repo_root = Path(__file__).resolve().parents[1]
    ios_root = repo_root / "ios"
    violations: list[str] = []

    # 1. Bilingual Localizable.xcstrings audit
    catalog_path = ios_root / "LittleRhythmApp/Resources/Localizable.xcstrings"
    strings = check_localization_catalog(catalog_path, violations)
    widget_strings = check_localization_catalog(ios_root / "LittleRhythmWidgets/Localizable.xcstrings", violations)
    for suffix in ("started", "calmFinalHeadline", "calmFinalFootnote", "stop"):
        key = f"liveActivity.sleep.{suffix}"
        if key not in widget_strings:
            violations.append(f"Missing sleep Live Activity localization '{key}'")
    if len(strings) < 250:
        violations.append(f"Expected >= 250 localization keys, found {len(strings)}")
    for noun in ("waking", "feed"):
        for form in ("one", "few", "other"):
            key = f"home.morningBubble.{noun}.{form}"
            if key not in strings:
                violations.append(f"Missing morning summary plural '{key}'")

    # 2. Swift user-facing copy audit (internal Swift enum raw value `.medication` remains allowed)
    swift_dirs = [ios_root / "LittleRhythmApp", ios_root / "LittleRhythmWidgets"]
    core_catalogs = [
        ios_root / "LittleRhythmCore/Sources/RhythmContent/ScienceCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/MomSupportCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/NightHelperTipsCatalog.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/SerbianFormatter.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/SerbianFormatter+MorningBubble.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/SerbianFormatter+BedsidePill.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/FamilyPostcardFormatter.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/RitamExportBuilder.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/FeedbackMessageBuilder.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmSharedBridge/LiveActivityPhase.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmSharedBridge/LedgerWidgetPresentation.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmSharedBridge/LedgerWidgetFreshness.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmSharedBridge/LedgerWidgetToday.swift",
        ios_root / "LittleRhythmCore/Sources/RhythmContent/ZajednoAlertNotificationContent.swift",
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

    # 2b. Guard against new hardcoded pick("...") literals in Views/** outside Design/L10n*.swift
    pick_allowlist = {
        "BackupImportSheets.swift", "CareEntryEditSheet.swift", "CareTherapyViews.swift",
        "EventEditDiaperSection.swift", "EventEditFeedSection.swift",
        "Nauka/NaukaArticleCard.swift", "Nauka/NaukaSafeSleepBlock.swift",
        "Ritam/RhythmSelectedDayBreakdown.swift", "Ritam/RhythmStageTimeline.swift",
        "UtilitySheets.swift",
    }
    views_root = ios_root / "LittleRhythmApp/Views"
    for path in sorted(views_root.rglob("*.swift")):
        rel_view = str(path.relative_to(views_root))
        if rel_view not in pick_allowlist and re.search(r'\bpick\(\s*"', path.read_text(encoding="utf-8")):
            violations.append(f"{path.relative_to(repo_root)}: use Localizable.xcstrings instead of inline pick(\"…\")")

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
    for p in _iter_ios_files(ios_root):
        if p.name.startswith(".env") or p.name == "Local.xcconfig" or p.suffix.lower() in forbidden_exts:
            violations.append(f"Forbidden secret/artifact file inside ios/: {p.relative_to(repo_root)}")

    # 5. Deterministic WCAG 2.1 palette contrast & Widget parity audit (Day & Night)
    contrast_pairs_checked = check_palette_contrast(ios_root, violations)
    check_retired_ui_colors(ios_root, violations)
    check_night_caption_floor(ios_root, violations)

    # 6. Apple 5.1.3(ii) v1.0 CloudKit/KVS ban & Anti-Hollow-Test static sensors
    scanned_all_swift, scanned_tests = check_cloudkit_and_hollow_tests(ios_root, repo_root, violations)

    # 7. Zero-PII os.Logger guard: forbid privacy: .public on dynamic numeric/code expressions
    check_public_numeric_logging(ios_root, repo_root, violations)
    check_ledger_widget_privacy(ios_root, repo_root, violations)
    check_app_icon_slots(ios_root, violations)
    check_home_copy_consistency(ios_root, repo_root, strings, violations)
    check_night_polish_guards(ios_root, repo_root, violations)
    check_feed_side_fact_badge(ios_root, repo_root, violations)
    check_bedside_pad_guards(ios_root, repo_root, violations)
    check_weekly_change_copy_and_neutrality(ios_root, repo_root, violations)

    if violations:
        for v in violations:
            print(f"VIOLATION: {v}", file=sys.stderr)
        print(f"FAIL: {len(violations)} compliance violation(s) found.", file=sys.stderr)
        return 1

    print(
        f"PASS [lint-copy]: {len(strings)}/{len(strings)} bilingual keys, {len(swift_files)} copy Swift files, "
        f"{scanned_all_swift} 5.1.3(ii) Swift files, {scanned_tests} test functions, "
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
        text_fgs = ["primaryText", "secondaryText", "accent", "warningAccent"]
        # ADR-031 per-category accents are optional (present since the Build #1 Pastel skin)
        text_fgs += [t for t in ("feedAccent", "diaperAccent", "sleepAccent") if t in tokens]
        surfaces = ["background", "surface", "elevatedSurface"]
        if "floatingFallbackSurface" in tokens:
            surfaces.append("floatingFallbackSurface")
        for fg in text_fgs:
            for bg in surfaces:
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
        # ADR-031 live-timer `Sačuvaj podoj` / `Završi san` filled buttons (onAccentText on category accent)
        for cat in ("feedAccent", "sleepAccent", "diaperAccent"):
            if cat in tokens and "onAccentText" in tokens:
                ratio = _contrast_ratio(tokens["onAccentText"], tokens[cat])
                checked += 1
                if ratio < 4.5:
                    violations.append(
                        f"WCAG AA contrast failure in NurseryPalette.{theme}: "
                        f"onAccentText on {cat} is {ratio:.2f}:1 (< 4.50:1)"
                    )
        if "accent" in tokens and "tonalActionFill" in tokens:
            ratio = _contrast_ratio(tokens["accent"], tokens["tonalActionFill"])
            checked += 1
            if ratio < 4.5:
                violations.append(
                    f"WCAG AA contrast failure in NurseryPalette.{theme}: "
                    f"accent on tonalActionFill is {ratio:.2f}:1 (< 4.50:1)"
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
            if chart_token in tokens and "background" in tokens:
                bg_ratio = _contrast_ratio(tokens[chart_token], tokens["background"])
                if bg_ratio < 3.0:
                    violations.append(
                        f"WCAG non-text contrast failure in NurseryPalette.{theme}: "
                        f"{chart_token} on background is {bg_ratio:.2f}:1 (< 3.00:1)"
                    )
        # ADR-024 / ADR-034 soft category tints and thumb-zone log pad pairs (all text >= 4.5:1)
        for tint_bg, tint_ink in (
            ("tintFeed", "tintFeedInk"),
            ("tintDiaper", "tintDiaperInk"),
            ("tintSleep", "tintSleepInk"),
            ("tintDelight", "tintDelightInk"),
            ("padFeedFill", "padFeedInk"),
            ("padDiaperFill", "padDiaperInk"),
            ("padSleepFill", "padSleepInk"),
        ):
            has_bg, has_ink = tint_bg in tokens, tint_ink in tokens
            if has_bg != has_ink:
                missing = tint_ink if has_bg else tint_bg
                present = tint_bg if has_bg else tint_ink
                violations.append(
                    f"NurseryTheme.{theme}: incomplete category tint pair ('{present}' defined without '{missing}')"
                )
            if has_bg and "primaryText" in tokens:
                ratio = _contrast_ratio(tokens["primaryText"], tokens[tint_bg])
                checked += 1
                if ratio < 4.5:
                    violations.append(
                        f"WCAG AA contrast failure in NurseryPalette.{theme}: "
                        f"primaryText on {tint_bg} is {ratio:.2f}:1 (< 4.50:1)"
                    )
            if has_ink and has_bg:
                # Tint & pad ink is rendered as text (pad labels, Night Calm tonal live-timer buttons, ADR-031/034)
                ratio = _contrast_ratio(tokens[tint_ink], tokens[tint_bg])
                checked += 1
                if ratio < 4.5:
                    violations.append(
                        f"WCAG AA contrast failure in NurseryPalette.{theme}: "
                        f"{tint_ink} on {tint_bg} is {ratio:.2f}:1 (< 4.50:1)"
                    )
            if has_ink and "surface" in tokens:
                ratio = _contrast_ratio(tokens[tint_ink], tokens["surface"])
                checked += 1
                if ratio < 3.0:
                    violations.append(
                        f"WCAG non-text contrast failure in NurseryPalette.{theme}: "
                        f"{tint_ink} on surface is {ratio:.2f}:1 (< 3.00:1)"
                    )

        # ADR-034 interactive log-pad edges: default edge must stay distinct from fill,
        # and Increase Contrast edge must meet >= 3.0:1 against both pad fill and canvas.
        for pad_fill, pad_edge, pad_hc in (
            ("padFeedFill", "padFeedEdge", "padFeedHighContrastEdge"),
            ("padDiaperFill", "padDiaperEdge", "padDiaperHighContrastEdge"),
            ("padSleepFill", "padSleepEdge", "padSleepHighContrastEdge"),
        ):
            if pad_fill in tokens and pad_edge in tokens and tokens[pad_edge] == tokens[pad_fill]:
                violations.append(f"NurseryPalette.{theme}: {pad_edge} must differ from {pad_fill}")
            if pad_hc in tokens and pad_fill in tokens:
                ratio = _contrast_ratio(tokens[pad_hc], tokens[pad_fill])
                checked += 1
                if ratio < 3.0:
                    violations.append(
                        f"WCAG non-text contrast failure in NurseryPalette.{theme}: "
                        f"{pad_hc} on {pad_fill} is {ratio:.2f}:1 (< 3.00:1)"
                    )
            if pad_hc in tokens and "background" in tokens:
                ratio = _contrast_ratio(tokens[pad_hc], tokens["background"])
                checked += 1
                if ratio < 3.0:
                    violations.append(
                        f"WCAG non-text contrast failure in NurseryPalette.{theme}: "
                        f"{pad_hc} on background is {ratio:.2f}:1 (< 3.00:1)"
                    )

    core_tokens_path = ios_root / "LittleRhythmCore/Sources/RhythmDomain/DesignTokens.swift"
    if core_tokens_path.exists() and "day" in palettes and "night" in palettes:
        core_src = core_tokens_path.read_text(encoding="utf-8")
        for theme in ("day", "night"):
            core_match = re.search(rf"public static let {theme} = RitamSurfaceTokens\((.*?)\n    \)", core_src, re.S)
            if not core_match:
                violations.append(f"DesignTokens.swift: missing RitamSurfaceTokens.{theme}")
                continue
            core_tokens = {
                k: _hex_to_rgb(hx)
                for k, hx in re.findall(r"(\w+):\s*0x([0-9A-Fa-f]{6})", core_match.group(1))
            }
            for key, rgb in core_tokens.items():
                if key in palettes[theme] and palettes[theme][key] != rgb:
                    violations.append(
                        f"DesignTokens.swift ({theme}) token '{key}' {rgb} drifted from NurseryTheme.swift {palettes[theme][key]}"
                    )
        # Verify sRGB-composited Increase Contrast card/sheet/floating edges >= 3.0:1
        for theme, const_name, edges, targets in (
            (
                "day",
                "dayIncreasedContrastEdgeOpacity",
                ["primaryText", "tintFeedInk", "tintDiaperInk", "tintSleepInk", "tintDelightInk"],
                ["surface", "floatingFallbackSurface", "background"],
            ),
            (
                "night",
                "nightIncreasedContrastEdgeOpacity",
                ["cardRimHex"],
                ["surface", "elevatedSurface", "floatingFallbackSurface", "background"],
            ),
        ):
            op_match = re.search(rf"{const_name}:\s*Double\s*=\s*([0-9.]+)", core_src)
            if not op_match:
                violations.append(f"DesignTokens.swift: missing {const_name}")
                continue
            alpha = float(op_match.group(1))
            for edge_key in edges:
                edge_rgb = _hex_to_rgb("E4E6E1") if edge_key == "cardRimHex" else palettes[theme].get(edge_key)
                if edge_rgb is None:
                    continue
                for bg_key in targets:
                    if bg_key not in palettes[theme]:
                        continue
                    bg_rgb = palettes[theme][bg_key]
                    blended = tuple(round(edge_rgb[i] * alpha + bg_rgb[i] * (1.0 - alpha)) for i in range(3))
                    ratio = _contrast_ratio(blended, bg_rgb)
                    checked += 1
                    if ratio < 3.0:
                        violations.append(
                            f"WCAG Increase Contrast edge failure in {theme}: "
                            f"{edge_key}@{alpha:.2f} over {bg_key} is {ratio:.2f}:1 (< 3.00:1)"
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
                widget_keys = (
                    "background", "surface", "primaryText", "secondaryText", "accent", "border",
                    "tintFeed", "tintFeedInk", "tintDiaper", "tintDiaperInk", "tintSleep", "tintSleepInk",
                )
                for key in widget_keys:
                    if key not in w_tokens:
                        violations.append(f"LatestLedgerWidget.swift ({theme}) is missing widget token '{key}'")
                        continue
                    if key in w_tokens and key in palettes[theme] and w_tokens[key] != palettes[theme][key]:
                        violations.append(
                            f"LatestLedgerWidget.swift ({theme}) token '{key}' {w_tokens[key]} "
                            f"drifted from NurseryTheme.swift {palettes[theme][key]}"
                        )
    return checked


# ADR-031 Build #1 Pastel skin: botanical green retired from app UI (optional on the app icon only)
RETIRED_UI_COLOR_RE = re.compile(r"216052|0\.129,\s*green:\s*0\.376|33\.0\s*/\s*255\.0,\s*green:\s*96\.0", re.I)


def check_retired_ui_colors(ios_root: Path, violations: list[str]) -> None:
    for sub in ("LittleRhythmApp", "LittleRhythmWidgets"):
        for path in sorted((ios_root / sub).rglob("*.swift")):
            for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if RETIRED_UI_COLOR_RE.search(line):
                    violations.append(
                        f"{path.relative_to(ios_root)}:{lineno}: retired #216052 botanical green in UI (ADR-031)"
                    )


# Spec §2 (ADR-034): Night captions never go below 13 pt; app captions go through `.calmCaption(...)`.
SMALL_CAPTION_RE = re.compile(
    r"(?:\.font|\.number|\.titleRounded|\.heroNumber)\(\s*\.caption2?\b"
    r"|\.system\(\s*\.caption2?\b|\bFont\.caption2?\b"
)
FIXED_SMALL_SIZE_RE = re.compile(r"\.system\(\s*size:\s*(\d+(?:\.\d+)?)\b")
SMALL_CAPTION_EXEMPT = {"Typography.swift", "RitamExportCanvasViews.swift"}  # export image is never a Night screen


def check_night_caption_floor(ios_root: Path, violations: list[str]) -> None:
    for path in sorted((ios_root / "LittleRhythmApp").rglob("*.swift")):
        if path.name in SMALL_CAPTION_EXEMPT:
            continue
        for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("//", 1)[0]
            small_fixed = any(float(m.group(1)) < 13 for m in FIXED_SMALL_SIZE_RE.finditer(code))
            if SMALL_CAPTION_RE.search(code) or small_fixed:
                violations.append(
                    f"{path.relative_to(ios_root)}:{lineno}: use .calmCaption(...) so Night captions stay >= 13 pt (Spec §2)"
                )


SWIFT_STR_COMMENT_RE = re.compile(r'"""[\s\S]*?"""|"(?:\\.|[^"\\])*"|/\*[\s\S]*?\*/|//[^\n]*')
CLOUDKIT_IMPORT_RE = re.compile(
    r"^\s*(?:@\w+\s+)*(?:(?:public|package|internal|fileprivate|private)\s+)?import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?CloudKit\b",
    re.M,
)
KVS_SYMBOL_RE = re.compile(r"\bNSUbiquitousKeyValueStore\b")
ASSERTION_RE = re.compile(r"#expect\b|#require\b|\bXCTAssert\w*\b|\bXCTFail\b|\bIssue\.record\b|\bperformAccessibilityAudit\b")
TAUTOLOGY_RE = re.compile(r"#expect\s*\(\s*true\s*\)|\bXCTAssertTrue\s*\(\s*true\s*\)")
EMPTY_CATCH_RE = re.compile(r"\bcatch\b[^{\n]*\{\s*\}")
FUNC_DECL_RE = re.compile(
    r"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|private|fileprivate|open|static|class|final|override|mutating|nonisolated)\s+)*func\s+([A-Za-z_]\w*)\s*\("
)
GRANDFATHERED_THROWING_TESTS = {("EventValidatorTests.swift", "sparseFeedAndDiaperAreValid")}


def _strip_swift(src: str, keep_strings: bool) -> str:
    return SWIFT_STR_COMMENT_RE.sub(
        lambda m: m.group(0) if keep_strings and not m.group(0).startswith(("//", "/*")) else "\n" * m.group(0).count("\n"),
        src,
    )


def check_cloudkit_v1_source(src: str, rel_path: str) -> list[str]:
    cleaned = _strip_swift(src, keep_strings=True)
    found: list[str] = []
    normalized = rel_path.replace("\\", "/")
    in_sync_module = normalized.startswith("ios/LittleRhythmApp/Sync/")
    if CLOUDKIT_IMPORT_RE.search(cleaned) and not in_sync_module:
        found.append(
            f"{rel_path}: forbidden 'import CloudKit' outside ios/LittleRhythmApp/Sync/ (Apple Guideline 5.1.3(ii) gate)"
        )
    if KVS_SYMBOL_RE.search(cleaned):
        found.append(f"{rel_path}: forbidden 'NSUbiquitousKeyValueStore' (Apple Guideline 5.1.3(ii) gate)")
    return found


# Lesson 2026-12-11: Foundation writes this mark a second time from a background queue, after the call returned.
FOUNDATION_BACKUP_MARK_RE = re.compile(
    r"\bisExcludedFromBackup\s*=\s*true\b|\bisExcludedFromBackupKey\s*:\s*true\b"
    r"|\bsetResourceValue\(\s*true\s*,\s*forKey\s*:\s*\.isExcludedFromBackupKey\b"
)
TEST_CODE_RE = re.compile(r"Tests/|/Tools/")


def check_foundation_backup_mark_source(src: str, rel_path: str) -> list[str]:
    if not TEST_CODE_RE.search(rel_path):
        return []
    code = _strip_swift(src, keep_strings=False)
    return [
        f"{rel_path}:{code.count(chr(10), 0, match.start()) + 1}: test code plants a backup mark through Foundation, whose late second write makes the test "
        "flaky (set the attribute itself, as LegacyBackupFlagFixture does)"
        for match in FOUNDATION_BACKUP_MARK_RE.finditer(code)
    ]


def check_hollow_tests_source(src: str, rel_path: str) -> tuple[int, list[str]]:
    code_lines = _strip_swift(src, keep_strings=False).splitlines()
    funcs: list[tuple[str, int, bool, str]] = []
    for idx, line in enumerate(code_lines):
        m = FUNC_DECL_RE.match(line)
        if not m:
            continue
        name = m.group(1)
        is_test = name.startswith("test") or any("@Test" in code_lines[j] for j in range(max(0, idx - 4), idx + 1))
        depth, started, body = 0, False, []
        for cl in code_lines[idx:]:
            for ch in cl:
                if ch == "{":
                    depth += 1
                    started = True
                elif ch == "}":
                    depth -= 1
            body.append(cl)
            if started and depth == 0:
                break
        if started:
            funcs.append((name, idx + 1, is_test, "\n".join(body)))

    helpers = {n for n, _, is_t, b in funcs if not is_t and ASSERTION_RE.search(b)}
    fname, errors, test_count = Path(rel_path).name, [], 0
    for name, line_no, is_test, body in funcs:
        if not is_test:
            continue
        test_count += 1
        if TAUTOLOGY_RE.search(body):
            errors.append(f"{rel_path}:{line_no} ({name}): tautological assertion (#expect(true)/XCTAssertTrue(true))")
        if EMPTY_CATCH_RE.search(body):
            errors.append(f"{rel_path}:{line_no} ({name}): empty catch {{}} block swallows errors")
        if not (
            ASSERTION_RE.search(body)
            or any(re.search(rf"\b{re.escape(h)}\s*\(", body) for h in helpers)
            or (fname, name) in GRANDFATHERED_THROWING_TESTS
        ):
            errors.append(f"{rel_path}:{line_no} ({name}): hollow test contains zero #expect/XCTAssert assertions")
    return test_count, errors


def _iter_ios_files(ios_root: Path) -> list[Path]:
    files: list[Path] = []
    for root, dirs, names in os.walk(ios_root):
        dirs[:] = sorted(d for d in dirs if d not in (".build", ".git", "DerivedData"))
        root_path = Path(root)
        for name in sorted(names):
            files.append(root_path / name)
    return files


def check_cloudkit_and_hollow_tests(ios_root: Path, repo_root: Path, violations: list[str]) -> tuple[int, int]:
    all_swift = [p for p in _iter_ios_files(ios_root) if p.suffix == ".swift"]
    total_tests = 0
    for path in all_swift:
        rel, src = str(path.relative_to(repo_root)), path.read_text(encoding="utf-8")
        violations.extend(check_cloudkit_v1_source(src, rel))
        violations.extend(check_foundation_backup_mark_source(src, rel))
        if any("Tests" in part for part in path.parts):
            t_count, t_errs = check_hollow_tests_source(src, rel)
            total_tests += t_count
            violations.extend(t_errs)
    return len(all_swift), total_tests


PUBLIC_NUMERIC_LOG_RE = re.compile(
    r"\\\([^)\n]*(?:\.code\b|\berrorCode\b|\bstatusCode\b|\.count\b|\bcount\b|\bduration\w*\b|\bvolume\w*\b|\bminutes\b|\bseconds\b|\bschemaVersion\b|\bInt\s*\(|\bDouble\s*\()[^)\n]*privacy:\s*\.public\b"
)
PUBLIC_PRIVACY_SUFFIX_RE = re.compile(r",\s*privacy\s*:\s*\.public\b", re.S)
CONSTANT_INTERPOLATION_RE = re.compile(r'^(?:"(?:\\.|[^"\\])*"|true|false|-?\d+(?:\.\d+)?)$', re.S)
GRANDFATHERED_PUBLIC_LOG_INTERPOLATIONS = {
    ("ios/LittleRhythmApp/Diagnostics/DiagnosticsManager.swift", "token"): 1,
    ("ios/LittleRhythmApp/Diagnostics/DiagnosticsManager.swift", "operation"): 1,
    ("ios/LittleRhythmApp/Diagnostics/DiagnosticsManager.swift", "structuralType"): 1,
    ("ios/LittleRhythmApp/Diagnostics/DiagnosticsManager.swift", "nsError.domain"): 1,
    ("ios/LittleRhythmApp/State/AppStore.swift", "hasPass"): 1,
    ("ios/LittleRhythmApp/Intents/IntentExecutionBridge.swift", "kind.rawValue"): 1,
    ("ios/LittleRhythmApp/Intents/LedgerWidgetIntents.swift", "kind.rawValue"): 1,
}


def _extract_interpolations(cleaned_src: str) -> list[tuple[int, str]]:
    results: list[tuple[int, str]] = []
    idx = 0
    length = len(cleaned_src)
    while idx < length - 1:
        if cleaned_src[idx] == "\\" and cleaned_src[idx + 1] == "(":
            start = idx + 2
            lineno = cleaned_src.count("\n", 0, idx) + 1
            depth = 1
            cursor = start
            in_quote = False
            while cursor < length and depth > 0:
                ch = cleaned_src[cursor]
                if ch == '"' and (cursor == 0 or cleaned_src[cursor - 1] != "\\"):
                    in_quote = not in_quote
                elif not in_quote:
                    if ch == "(":
                        depth += 1
                    elif ch == ")":
                        depth -= 1
                cursor += 1
            if depth == 0:
                results.append((lineno, cleaned_src[start : cursor - 1]))
        idx += 1
    return results


def check_public_log_interpolations_source(
    src: str,
    rel_path: str,
    budgets: dict[tuple[str, str], int] | None = None,
) -> list[str]:
    found: list[str] = []
    for lineno, line in enumerate(src.splitlines(), 1):
        if PUBLIC_NUMERIC_LOG_RE.search(line):
            found.append(
                f"{rel_path}:{lineno}: dynamic numeric/code value logged with 'privacy: .public' (must be 'privacy: .private')"
            )

    active_budgets = dict(GRANDFATHERED_PUBLIC_LOG_INTERPOLATIONS) if budgets is None else budgets
    cleaned = _strip_swift(src, keep_strings=True)
    for lineno, inner in _extract_interpolations(cleaned):
        match = PUBLIC_PRIVACY_SUFFIX_RE.search(inner)
        if not match:
            continue
        expr = inner[: match.start()].strip()
        if CONSTANT_INTERPOLATION_RE.match(expr):
            continue
        key = (rel_path, expr)
        if active_budgets.get(key, 0) > 0:
            active_budgets[key] -= 1
            continue
        found.append(
            f"{rel_path}:{lineno}: new non-constant '{expr}' logged with 'privacy: .public' (must be 'privacy: .private')"
        )
    return found


def check_public_numeric_logging(ios_root: Path, repo_root: Path, violations: list[str]) -> None:
    shipping_roots = [
        ios_root / "LittleRhythmApp",
        ios_root / "LittleRhythmWidgets",
        ios_root / "LittleRhythmCore/Sources",
    ]
    budgets = dict(GRANDFATHERED_PUBLIC_LOG_INTERPOLATIONS)
    for root in shipping_roots:
        if not root.exists():
            continue
        for path in sorted(root.rglob("*.swift")):
            rel = str(path.relative_to(repo_root))
            src = path.read_text(encoding="utf-8")
            violations.extend(check_public_log_interpolations_source(src, rel, budgets=budgets))


# Spec §6.6 / ADR-034: the Home Screen ledger widget reads only the sanitized WidgetProjection.
LEDGER_WIDGET_PRIVATE_RE = re.compile(
    r"\b(?:babyName|nickname|displayName|notes?|photos?|photo[A-Z]\w*|medication|careItem\w*|careEntr\w*|"
    r"SQLiteEventStore|EventService|DatabaseLocator)\b"
    # camelCase compounds such as feedNotes, babyPhoto, MedicationService, CareItemStore ("Notebook" passes)
    r"|[A-Za-z]*(?:Notes?|Photos?|Nickname|Medication\w*|CareItem\w*|CareEntr\w*)\b"
)
LEDGER_WIDGET_PROJECTION_FIELDS = {
    "locale", "lastFeedUtc", "lastDiaperUtc", "lastCompletedSleepStartUtc", "lastCompletedSleepEndUtc",
    "activeSleepStartedAtUtc", "zajednoSyncedAtUtc", "lastPartnerHugAtUtc",
}
LEDGER_WIDGET_PROJECTION_ACCESS_RE = re.compile(r"\bprojection\??\.(\w+)")


def check_ledger_widget_privacy(ios_root: Path, repo_root: Path, violations: list[str]) -> None:
    widget_dir = ios_root / "LittleRhythmWidgets"
    paths = [widget_dir / "LatestLedgerWidget.swift", *sorted(widget_dir.glob("LedgerWidget*.swift"))]
    for path in paths:
        if not path.exists():
            continue
        rel = path.relative_to(repo_root)
        for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            # Drop only `//` comments; string literals stay so "\(projection.x)" interpolation is checked.
            if line.lstrip().startswith("//"):
                continue
            code = re.sub(r"\s//.*$", "", line)
            bad_fields = {
                f for f in LEDGER_WIDGET_PROJECTION_ACCESS_RE.findall(code) if f not in LEDGER_WIDGET_PROJECTION_FIELDS
            }
            if LEDGER_WIDGET_PRIVATE_RE.search(code) or bad_fields:
                violations.append(
                    f"{rel}:{lineno}: ledger widget may only read the sanitized WidgetProjection fields "
                    f"{sorted(LEDGER_WIDGET_PROJECTION_FIELDS)} (no name, notes, photos, Dnevna nega or database)"
                )


def check_app_icon_slots(ios_root: Path, violations: list[str]) -> None:
    """Spec §6.7: one classic AppIcon with Any, Dark and Tinted 1024 px slots, wired in project.yml."""
    icon_dir = ios_root / "LittleRhythmApp/Resources/Assets.xcassets/AppIcon.appiconset"
    contents = icon_dir / "Contents.json"
    if not contents.exists():
        violations.append("AppIcon.appiconset/Contents.json is missing")
        return
    slots: set[str] = set()
    for image in json.loads(contents.read_text(encoding="utf-8")).get("images", []):
        appearance = next(
            (a.get("value") for a in image.get("appearances", []) if a.get("appearance") == "luminosity"),
            "any",
        )
        filename = image.get("filename")
        if image.get("size") == "1024x1024" and filename and (icon_dir / filename).exists():
            slots.add(appearance)
    missing = {"any", "dark", "tinted"} - slots
    if missing:
        violations.append(f"AppIcon.appiconset is missing 1024 px slots: {sorted(missing)}")
    if "ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon" not in (ios_root / "project.yml").read_text(encoding="utf-8"):
        violations.append("ios/project.yml must set ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon")


def _extract_swift_decl_block(src: str, pattern: str) -> str | None:
    match = re.search(pattern, src)
    if not match:
        return None
    brace_start = src.find("{", match.start())
    if brace_start == -1:
        return None
    depth = 0
    for idx in range(brace_start, len(src)):
        ch = src[idx]
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return src[brace_start : idx + 1]
    return None


def check_home_copy_consistency(ios_root: Path, repo_root: Path, strings: dict, violations: list[str]) -> None:
    """Audit v2 PR #2: one sleep-stop phrase on Home ("Završi san" / "End sleep") and uniform sentence-case Danas tiles."""
    home_sleep_surfaces = [
        ios_root / "LittleRhythmApp/Views/Home/HomeActiveSleepStrip.swift",
        ios_root / "LittleRhythmApp/Views/Home/HomeQuickCaptureActions.swift",
    ]
    for path in home_sleep_surfaces:
        if not path.exists():
            violations.append(f"Missing Home sleep-stop surface: {path.relative_to(repo_root)}")
            continue
        rel = path.relative_to(repo_root)
        code = _strip_swift(path.read_text(encoding="utf-8"), keep_strings=True)
        if re.search(r"\bsleepStopShortAction\b|\bsleepStopAction\b", code):
            violations.append(
                f"{rel}: Home sleep-stop surface must use l10n.homeSleepPadStopAction (not sleepStopShortAction/sleepStopAction)"
            )
        if re.search(r'"[^"]*\bZaustavi\b[^"]*"', code):
            violations.append(
                f"{rel}: Home sleep-stop surface must use 'Završi san' / 'End sleep' (not 'Zaustavi')"
            )
        if "homeSleepPadStopAction" not in code:
            violations.append(
                f"{rel}: Home sleep-stop surface must reference l10n.homeSleepPadStopAction"
            )

    l10n_home_path = ios_root / "LittleRhythmApp/Design/L10n+HomeRedesign.swift"
    if not l10n_home_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Design/L10n+HomeRedesign.swift")
    else:
        rel = l10n_home_path.relative_to(repo_root)
        src = l10n_home_path.read_text(encoding="utf-8")
        stop_block = _extract_swift_decl_block(src, r"\bvar\s+homeSleepPadStopAction\s*:\s*String\b")
        if not stop_block or re.findall(r'"([^"]+)"', stop_block) != ["Završi san", "End sleep"]:
            violations.append(
                f"{rel}: homeSleepPadStopAction must be pick(\"Završi san\", \"End sleep\")"
            )

        danas_decls = (
            ("homeDanasSleepTileLabel", r"\bvar\s+homeDanasSleepTileLabel\s*:\s*String\b"),
            ("homeDanasFeedsTileEmptyLabel", r"\bvar\s+homeDanasFeedsTileEmptyLabel\s*:\s*String\b"),
            ("homeDanasWetDiapersTileEmptyLabel", r"\bvar\s+homeDanasWetDiapersTileEmptyLabel\s*:\s*String\b"),
            ("homeDanasFeedTileLabel", r"\bfunc\s+homeDanasFeedTileLabel\s*\("),
            ("homeDanasWetDiaperTileLabel", r"\bfunc\s+homeDanasWetDiaperTileLabel\s*\("),
        )
        for decl_name, pattern in danas_decls:
            block = _extract_swift_decl_block(src, pattern)
            if not block:
                violations.append(f"{rel}: missing Danas tile label declaration '{decl_name}'")
                continue
            literals = re.findall(r'"([^"]+)"', block)
            if not literals:
                violations.append(f"{rel}: Danas tile label '{decl_name}' has no string literals")
                continue
            for literal in literals:
                if not literal[0].isupper():
                    violations.append(
                        f"{rel}: Danas tile label '{decl_name}' literal '{literal}' must use sentence case (uppercase initial)"
                    )

    sleep_pad_entry = strings.get("home.sleepPad.stop", {}).get("localizations", {})
    sleep_pad_sr = sleep_pad_entry.get("sr-Latn", {}).get("stringUnit", {}).get("value", "")
    sleep_pad_en = sleep_pad_entry.get("en", {}).get("stringUnit", {}).get("value", "")
    if sleep_pad_sr != "Završi san" or sleep_pad_en != "End sleep":
        violations.append(
            "Localizable.xcstrings [home.sleepPad.stop]: must be 'Završi san' / 'End sleep'"
        )

    if "liveTimer.sleepStopShort" in strings:
        short_entry = strings["liveTimer.sleepStopShort"].get("localizations", {})
        short_sr = short_entry.get("sr-Latn", {}).get("stringUnit", {}).get("value", "")
        short_en = short_entry.get("en", {}).get("stringUnit", {}).get("value", "")
        if short_sr != "Završi san" or short_en != "End sleep":
            violations.append(
                f"Localizable.xcstrings [liveTimer.sleepStopShort]: must be 'Završi san' / 'End sleep' (found '{short_sr}' / '{short_en}')"
            )

    danas_catalog_keys = (
        "home.danas.sleepTile",
        "home.danas.feedsEmpty",
        "home.danas.wetDiapersEmpty",
        "home.danas.wetDiaper.one",
        "home.danas.wetDiaper.few",
        "home.danas.wetDiaper.many",
    )
    for key in danas_catalog_keys:
        if key not in strings:
            violations.append(f"Localizable.xcstrings: missing Danas tile label key '{key}'")
            continue
        locs = strings[key].get("localizations", {})
        for lang in ("sr-Latn", "en"):
            val = locs.get(lang, {}).get("stringUnit", {}).get("value", "")
            if not val or not val[0].isupper():
                violations.append(
                    f"Localizable.xcstrings [{key}][{lang}]: Danas tile label '{val}' must use sentence case (uppercase initial)"
                )



_SAVE_HAPTIC_RE = re.compile(r"haptics\.play(?:LogCommit|FeedSaved|DiaperSaved|SleepStopped)\(")


def check_night_polish_guards(ios_root: Path, repo_root: Path, violations: list[str]) -> None:
    """Night polish (FD #25): save haptic and Undo pill in one step, no pad press tick, no raw Safari jump in Nauka."""
    state_dir = ios_root / "LittleRhythmApp/State"
    save_sites = 0
    for path in sorted(state_dir.glob("AppStore*.swift")):
        lines = path.read_text(encoding="utf-8").splitlines()
        rel = path.relative_to(repo_root)
        for index, line in enumerate(lines):
            if not _SAVE_HAPTIC_RE.search(line):
                continue
            save_sites += 1
            window = lines[index + 1 : index + 3]
            banner_at = next((i for i, nxt in enumerate(window) if "showUndoBanner(" in nxt), None)
            if banner_at is None or any("await " in nxt for nxt in window[: banner_at + 1]):
                violations.append(
                    f"{rel}:{index + 1}: save haptic must be followed within 2 lines by showUndoBanner(...) "
                    "with no await in between (haptic and Undo pill land on the same frame)."
                )
    if save_sites == 0:
        violations.append("Night polish guard found no save-haptic call sites in LittleRhythmApp/State/AppStore*.swift.")

    for path in sorted((ios_root / "LittleRhythmApp").rglob("*.swift")):
        code = _strip_swift(path.read_text(encoding="utf-8"), keep_strings=False)
        if re.search(r"\bpadPressIn\b|\bplayPrimaryPadPressIn\b", code):
            violations.append(f"{path.relative_to(repo_root)}: pad press-in tick is retired (one action = one haptic).")

    for path in sorted((ios_root / "LittleRhythmApp/Views/Nauka").glob("*.swift")):
        code = _strip_swift(path.read_text(encoding="utf-8"), keep_strings=False)
        if re.search(r"\bLink\s*\(\s*destination\s*:", code):
            violations.append(
                f"{path.relative_to(repo_root)}: use NightSafeLink for Nauka sources (no bright Safari jump at night)."
            )


def check_bedside_pad_guards(ios_root: Path, repo_root: Path, violations: list[str]) -> None:
    """FD #30 / ADR-042: holding a Home pad opens its full sheet (no hold-to-start-timer menu), and the nursing
    stop word on Home ("Završi podoj" / "End feed") comes from the one L10n key homeNursingPadStopAction."""
    home_views = sorted((ios_root / "LittleRhythmApp/Views/Home").glob("*.swift"))
    home_views.append(ios_root / "LittleRhythmApp/Views/HomeView.swift")
    for path in home_views:
        if not path.exists():
            continue
        rel = path.relative_to(repo_root)
        code = _strip_swift(path.read_text(encoding="utf-8"), keep_strings=True)
        if re.search(r"\bholdForTimerAction\b", code):
            violations.append(f"{rel}: Home pads never use holdForTimerAction; a 0.5 s hold opens the full sheet (ADR-042)")
        if re.search(r'"[^"]*\bZavr\u0161i podoj\b[^"]*"|"End feed"', code):
            violations.append(f"{rel}: the Home nursing stop word must come from l10n.homeNursingPadStopAction")

    pads_path = ios_root / "LittleRhythmApp/Views/Home/HomeQuickCaptureActions.swift"
    if not pads_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Views/Home/HomeQuickCaptureActions.swift")
    else:
        rel = pads_path.relative_to(repo_root)
        code = _strip_swift(pads_path.read_text(encoding="utf-8"), keep_strings=False)
        if re.search(r"\.contextMenu\b", code):
            violations.append(f"{rel}: Home pads must not attach a .contextMenu (hold opens the full sheet, ADR-042)")
        if "homeNursingPadStopAction" not in code:
            violations.append(f"{rel}: the nursing pad must read l10n.homeNursingPadStopAction while nursing runs")

    stop_literals = 0
    for path in sorted((ios_root / "LittleRhythmApp/Design").glob("L10n*.swift")):
        src = path.read_text(encoding="utf-8")
        stop_literals += len(re.findall(r'"Zavr\u0161i podoj"', src))
        block = _extract_swift_decl_block(src, r"\bvar\s+homeNursingPadStopAction\s*:\s*String\b")
        if block is not None and re.findall(r'"([^"]+)"', block) != ["Zavr\u0161i podoj", "End feed"]:
            violations.append(
                f"{path.relative_to(repo_root)}: homeNursingPadStopAction must be pick(\"Zavr\u0161i podoj\", \"End feed\")"
            )
    if stop_literals != 1:
        violations.append(
            f"L10n: 'Zavr\u0161i podoj' must be defined exactly once (homeNursingPadStopAction); found {stop_literals}"
        )


def check_feed_side_fact_badge(ios_root: Path, repo_root: Path, violations: list[str]) -> None:
    """FD #27 D8: nursing side badge states the last recorded side factually and never auto-labels a side as 'Next'."""
    l10n_path = ios_root / "LittleRhythmApp/Design/L10n+CaptureAndCare.swift"
    if not l10n_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Design/L10n+CaptureAndCare.swift")
    else:
        rel = l10n_path.relative_to(repo_root)
        l10n_code = _strip_swift(l10n_path.read_text(encoding="utf-8"), keep_strings=True)
        if re.search(r"\bfeedNextSideBadge\b", l10n_code):
            violations.append(f"{rel}: remove feedNextSideBadge (FD #27 D8 uses factual feedLastSideBadge instead)")

        quick_block = _extract_swift_decl_block(l10n_code, r"\bfunc\s+feedQuickLogOppositeSide\s*\(")
        if not quick_block:
            violations.append(f"{rel}: missing feedQuickLogOppositeSide declaration")
        elif "(sledeća)" in quick_block.lower() or "(next)" in quick_block.lower():
            violations.append(
                f"{rel}: feedQuickLogOppositeSide must not label a side as '(sledeća)' or '(next)' (FD #27 D8)"
            )

        badge_block = _extract_swift_decl_block(l10n_code, r"\bfunc\s+feedLastSideBadge\s*\(")
        if not badge_block:
            violations.append(f"{rel}: missing feedLastSideBadge declaration")
        else:
            for expected in ("Poslednja: Leva", "Last: Left", "Poslednja: Desna", "Last: Right"):
                if f'"{expected}"' not in badge_block:
                    violations.append(f"{rel}: feedLastSideBadge missing expected factual label '{expected}'")

    side_buttons_path = ios_root / "LittleRhythmApp/Views/FeedNursingSideButtons.swift"
    if not side_buttons_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Views/FeedNursingSideButtons.swift")
    else:
        rel = side_buttons_path.relative_to(repo_root)
        code = _strip_swift(side_buttons_path.read_text(encoding="utf-8"), keep_strings=True)
        if re.search(r"\bfeedNextSideBadge\b|\bisSuggested\b", code):
            violations.append(f"{rel}: must not reference feedNextSideBadge or isSuggested (use feedLastSideBadge/isLastRecordedSide)")
        if "feedLastSideBadge" not in code or "isLastRecordedSide" not in code:
            violations.append(f"{rel}: FeedStartSideButton must render feedLastSideBadge via isLastRecordedSide")

    timer_section_path = ios_root / "LittleRhythmApp/Views/FeedNursingTimerSection.swift"
    if not timer_section_path.exists():
        violations.append("Missing ios/LittleRhythmApp/Views/FeedNursingTimerSection.swift")
    else:
        rel = timer_section_path.relative_to(repo_root)
        code = _strip_swift(timer_section_path.read_text(encoding="utf-8"), keep_strings=True)
        if re.search(r"\bfeedNextSideBadge\b|\bisSuggested\b", code):
            violations.append(f"{rel}: must not pass isSuggested or feedNextSideBadge")
        if "lastRecordedSingleBreastSide" not in code:
            violations.append(f"{rel}: FeedNursingTimerSection must bind badge state to store.lastRecordedSingleBreastSide")


def check_weekly_change_copy_and_neutrality(ios_root: Path, repo_root: Path, violations: list[str]) -> None:
    """FD #27 D21 / spec §4: Weekly Change copy stays strictly neutral and ships required suppressed/footer copy."""
    l10n_weekly = ios_root / "LittleRhythmApp/Design/L10n+WeeklyChange.swift"
    if not l10n_weekly.exists():
        violations.append("Missing ios/LittleRhythmApp/Design/L10n+WeeklyChange.swift")
    else:
        rel = l10n_weekly.relative_to(repo_root)
        src = l10n_weekly.read_text(encoding="utf-8")
        for required in (
            "Nema dovoljno uporedivih noći za poređenje ove dve nedelje.",
            "Prikazano je samo ono što je zabeleženo.",
            "Showing only what's been recorded.",
        ):
            if required not in src:
                violations.append(f"{rel}: missing required spec §4 copy '{required}'")

    domain_dir = ios_root / "LittleRhythmCore/Sources/RhythmDomain"
    directional_re = re.compile(r"\b(?:better|worse|improvement|regression|trendDirection|score)\b", re.I)
    for path in sorted(domain_dir.glob("WeeklyChange*.swift")):
        rel = path.relative_to(repo_root)
        code = _strip_swift(path.read_text(encoding="utf-8"), keep_strings=False)
        match = directional_re.search(code)
        if match:
            violations.append(
                f"{rel}: directional/judgment identifier '{match.group(0)}' violates FD #27 D21 neutrality"
            )


if __name__ == "__main__":
    raise SystemExit(main())
