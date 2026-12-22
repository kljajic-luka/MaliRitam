#!/usr/bin/env bash
set -euo pipefail

IOS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
echo "==> [1/4] Auditing Localizable.xcstrings (bilingual sr-Latn/en parity + forbidden copy)..."

python3 - "$IOS_ROOT" <<'PY'
import json
import re
import sys
from pathlib import Path

ios_root = Path(sys.argv[1])
catalog_path = ios_root / "LittleRhythmApp/Resources/Localizable.xcstrings"
data = json.loads(catalog_path.read_text(encoding="utf-8"))

assert data.get("version") == "1.0", "Expected Localizable.xcstrings version 1.0"
assert data.get("sourceLanguage") == "sr-Latn", "Expected sourceLanguage sr-Latn"

strings = data.get("strings", {})
assert len(strings) >= 250, f"Expected >= 250 localization keys, found {len(strings)}"

forbidden_words = {
    "spavao", "spavala", "jeo", "jela", "dečak", "devojčica",
    "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
    "dobio", "dobila", "hidratacija", "doza", "terapija",
    "dijagnoza", "lek", "leka", "leku", "lekom", "lekovi", "lekova", "lekove",
    "hydrated", "he", "she", "his", "her",
    "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
    "streak", "niz", "obavezno", "cilj",
    "terapije", "terapiju", "terapijom", "terapiji", "terapijama", "therapy"
}

forbidden_localizable_only_words = {"medication", "medications"}

forbidden_phrases = [
    "sve je u redu", "siguran dokaz", "dovoljno mleka",
    "dovoljno sna", "odlično napreduje", "zdrav ritam",
    "preporučena strana", "prozor budnosti", "trening sna",
    "moraš danas", "enough milk", "all is well", "healthy rhythm",
    "netflix", "hidratacija potvrđena",
    "nega i terapija", "care & therapy", "care &amp; therapy", "care and therapy"
]

internal_enum_medication_re = re.compile(r"\.medication\b")
medication_word_re = re.compile(r"\bmedications?\b")

def extract_words(text: str) -> set[str]:
    scrubbed = text.lower().replace("ne moraš", "")
    return {w for w in re.split(r"[^a-zA-ZčćšžđČĆŠŽĐ]+", scrubbed) if w}

def has_quoted_medication_literal(source: str) -> bool:
    scrubbed = internal_enum_medication_re.sub("", source)
    return bool(medication_word_re.search(scrubbed.lower()))

missing_parity = []
violations = []
catalog_forbidden_words = forbidden_words | forbidden_localizable_only_words

for key, entry in strings.items():
    locs = entry.get("localizations", {})
    sr = locs.get("sr-Latn", {}).get("stringUnit", {}).get("value", "")
    en = locs.get("en", {}).get("stringUnit", {}).get("value", "")
    if not sr or not en:
        missing_parity.append(key)
    for lang, val in (("sr-Latn", sr), ("en", en)):
        lower = val.lower()
        words = extract_words(lower)
        if "moraš" in words:
            violations.append(f"Localizable.xcstrings [{key}][{lang}]: unnegated 'moraš'")
        bad_words = words & catalog_forbidden_words
        if bad_words:
            violations.append(f"Localizable.xcstrings [{key}][{lang}]: forbidden words {sorted(bad_words)}")
        for phrase in forbidden_phrases:
            if phrase in lower:
                violations.append(f"Localizable.xcstrings [{key}][{lang}]: forbidden phrase '{phrase}'")

if missing_parity:
    raise SystemExit(f"FAIL: Missing sr-Latn/en parity on keys: {missing_parity}")

# Audit Swift sources in LittleRhythmApp, LittleRhythmWidgets, plus user-facing catalogs in LittleRhythmCore
swift_dirs = [
    ios_root / "LittleRhythmApp",
    ios_root / "LittleRhythmWidgets",
]
core_catalog_files = [
    ios_root / "LittleRhythmCore/Sources/RhythmContent/ScienceCatalog.swift",
    ios_root / "LittleRhythmCore/Sources/RhythmContent/MomSupportCatalog.swift",
    ios_root / "LittleRhythmCore/Sources/RhythmContent/SerbianFormatter.swift",
    ios_root / "LittleRhythmCore/Sources/RhythmContent/FamilyPostcardFormatter.swift",
    ios_root / "LittleRhythmCore/Sources/RhythmContent/RitamExportBuilder.swift",
    ios_root / "LittleRhythmCore/Sources/RhythmSharedBridge/LiveActivityPhase.swift",
]

swift_files = [p for sdir in swift_dirs for p in sorted(sdir.rglob("*.swift"))] + core_catalog_files
swift_count = 0
for path in swift_files:
    swift_count += 1
    src = path.read_text(encoding="utf-8")
    lower = src.lower()
    words = extract_words(lower)
    if "moraš" in words:
        violations.append(f"{path.relative_to(ios_root)}: unnegated 'moraš'")
    bad_words = words & forbidden_words
    if bad_words:
        violations.append(f"{path.relative_to(ios_root)}: forbidden words {sorted(bad_words)}")
    if has_quoted_medication_literal(src):
        violations.append(f"{path.relative_to(ios_root)}: forbidden UI string literal containing 'medication'")
    for phrase in forbidden_phrases:
        if phrase in lower:
            violations.append(f"{path.relative_to(ios_root)}: forbidden phrase '{phrase}'")

if violations:
    for v in violations:
        print("VIOLATION:", v, file=sys.stderr)
    raise SystemExit(f"FAIL: {len(violations)} forbidden-copy violation(s) found.")

print(f"    PASS: {len(strings)}/{len(strings)} Localizable.xcstrings keys bilingual parity verified; {swift_count} Swift source files clean.")
PY

echo "==> [2/4] Validating Plists & Privacy Manifest..."
plutil -lint \
  "$IOS_ROOT/PrivacyInfo.xcprivacy" \
  "$IOS_ROOT/LittleRhythmApp/Info.plist" \
  "$IOS_ROOT/LittleRhythmWidgets/Info.plist" \
  "$IOS_ROOT/LittleRhythmApp/LittleRhythmApp.entitlements" \
  "$IOS_ROOT/LittleRhythmWidgets/LittleRhythmWidgets.entitlements"

echo "==> [3/4] Running LittleRhythmCoreCLIHarness (41/41 contract checks)..."
(cd "$IOS_ROOT/LittleRhythmCore" && swift run LittleRhythmCoreCLIHarness)

echo "==> [4/4] Building Release Simulator bundle & auditing binary symbol isolation..."
if [[ ! -d "$IOS_ROOT/LittleRhythm.xcodeproj" ]]; then
  echo "    LittleRhythm.xcodeproj not found — generating via scripts/gen-xcodeproj.sh..."
  "$IOS_ROOT/../scripts/gen-xcodeproj.sh"
fi
DERIVED_DATA_DIR="${TMPDIR:-/tmp}/LittleRhythmReleaseAuditDerivedData"
xcodebuild build \
  -project "$IOS_ROOT/LittleRhythm.xcodeproj" \
  -scheme LittleRhythmApp \
  -configuration Release \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$DERIVED_DATA_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  -quiet

APP_BUNDLE="$DERIVED_DATA_DIR/Build/Products/Release-iphonesimulator/LittleRhythmApp.app"
WIDGET_BUNDLE="$APP_BUNDLE/PlugIns/LittleRhythmWidgets.appex"
APP_BIN="$APP_BUNDLE/LittleRhythmApp"
WIDGET_BIN="$WIDGET_BUNDLE/LittleRhythmWidgets"

if [[ ! -f "$APP_BIN" || ! -f "$WIDGET_BIN" ]]; then
  echo "FAIL: Expected Release binaries not found at $APP_BIN / $WIDGET_BIN" >&2
  exit 1
fi

if [[ ! -f "$APP_BUNDLE/PrivacyInfo.xcprivacy" || ! -f "$WIDGET_BUNDLE/PrivacyInfo.xcprivacy" ]]; then
  echo "FAIL: PrivacyInfo.xcprivacy missing from Release app or widget extension bundle." >&2
  exit 1
fi

LEAKS="$(strings "$APP_BIN" "$WIDGET_BIN" | grep -E 'UITestResetLocalData|UITestSeedScenario|UITestScenarioSeeder|UITestClockISO|UITestTimeZone|UITestFirstLoad|SyntheticFixtures|SKProduct' || true)"
WIDGET_CK_LEAKS="$(strings "$WIDGET_BIN" | grep -E 'CKContainer' || true)"
if [[ -n "$LEAKS" || -n "$WIDGET_CK_LEAKS" ]]; then
  echo "FAIL: Forbidden test/monetization/widget-CloudKit symbols leaked into Release binary:" >&2
  printf '%s\n%s\n' "$LEAKS" "$WIDGET_CK_LEAKS" >&2
  exit 1
fi

echo "    PASS: Release binaries contain ZERO test seeder, synthetic fixture, or StoreKit symbols (and ZERO CloudKit symbols in widget extension), and both bundles ship PrivacyInfo.xcprivacy."
echo "ALL COPY & RELEASE ISOLATION AUDITS PASSED."
