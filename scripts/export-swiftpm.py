#!/usr/bin/env python3
"""Export a self-contained MaliRitam.swiftpm App Playground bundle for iPad Swift Playgrounds 4.7+.

Copies all pure-Apple LittleRhythmCore targets (excluding Linux-only CSQLite) and the
standalone LittleRhythmApp SwiftUI shell (excluding App Extensions, App Groups, and
Xcode-only AppIntents metadata files) into a single sandbox-safe `.swiftpm` bundle and
writes a matching `.swiftpm.zip` archive ready for iPad Files / Swift Playgrounds.
"""

from __future__ import annotations

import argparse
import json
import plistlib
import shutil
import sys
import zipfile
from pathlib import Path

CORE_MODULES = [
    "RhythmDomain",
    "RhythmContent",
    "RhythmSharedBridge",
    "RhythmStorage",
    "RhythmBackup",
    "LittleRhythmCore",
]

EXCLUDED_APP_RELATIVE_PATHS = {
    "Info.plist",
    "LittleRhythmApp.entitlements",
    "Resources/Localizable.xcstrings",
    "Intents/IntentExecutionBridge.swift",
    "Intents/LittleRhythmShortcuts.swift",
    "Intents/LittleRhythmShortcutsProvider.swift",
    "LiveActivity/FeedActivityAttributes.swift",
    "LiveActivity/FeedLiveActivityIntents.swift",
    "LiveActivity/FeedLiveActivityStateBridge.swift",
    "LiveActivity/SleepActivityAttributes.swift",
    "LiveActivity/StopSleepLiveActivityIntent.swift",
}

PACKAGE_SWIFT_TEMPLATE = """// swift-tools-version: 6.0

import AppleProductTypes
import PackageDescription

let package = Package(
    name: "MaliRitam",
    defaultLocalization: "sr-Latn",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "Mali Ritam",
            targets: ["AppModule"],
            bundleIdentifier: "com.kljaja.littlerhythm.playgrounds",
            displayVersion: "1.0.0",
            bundleVersion: "1",
            appIcon: .asset("AppIcon"),
            accentColor: .presetColor(.green),
            supportedDeviceFamilies: [
                .pad,
                .phone,
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad])),
            ],
            appCategory: .lifestyle,
            additionalInfoPlistContentFilePath: "AppInfo.plist"
        )
    ],
    targets: [
        .target(
            name: "RhythmDomain",
            path: "Sources/RhythmDomain",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "RhythmContent",
            dependencies: ["RhythmDomain"],
            path: "Sources/RhythmContent",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "RhythmSharedBridge",
            dependencies: ["RhythmDomain", "RhythmContent"],
            path: "Sources/RhythmSharedBridge",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "RhythmStorage",
            dependencies: ["RhythmDomain", "RhythmContent", "RhythmSharedBridge"],
            path: "Sources/RhythmStorage",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "RhythmBackup",
            dependencies: ["RhythmDomain", "RhythmSharedBridge", "RhythmStorage"],
            path: "Sources/RhythmBackup",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "LittleRhythmCore",
            dependencies: [
                "RhythmDomain",
                "RhythmContent",
                "RhythmSharedBridge",
                "RhythmStorage",
                "RhythmBackup",
            ],
            path: "Sources/LittleRhythmCore",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .executableTarget(
            name: "AppModule",
            dependencies: ["LittleRhythmCore"],
            path: "Sources/AppModule",
            resources: [
                .process("Assets.xcassets"),
                .copy("PrivacyInfo.xcprivacy"),
            ],
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .define("SWIFT_PLAYGROUNDS"),
            ]
        ),
    ]
)
"""

APP_INFO_PLIST = """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>ITSAppUsesNonExemptEncryption</key>
\t<false/>
</dict>
</plist>
"""


TEXT_EXTENSIONS = {".swift", ".json", ".plist", ".xcprivacy"}


def _ignore_junk(_dir: str, names: list[str]) -> set[str]:
    return {name for name in names if name in {".DS_Store", ".build", ".swiftpm", "xcuserdata"}}


def _copy_normalized(src_path: str | Path, dest_path: str | Path) -> None:
    src = Path(src_path)
    dest = Path(dest_path)
    if src.suffix.lower() in TEXT_EXTENSIONS:
        raw = src.read_bytes().replace(b"\r\n", b"\n")
        dest.write_bytes(raw)
    else:
        shutil.copy2(src, dest)


def _copy_app_sources(ios_root: Path, app_module_dir: Path) -> None:
    app_src = ios_root / "LittleRhythmApp"
    for src_path in sorted(app_src.rglob("*")):
        if src_path.is_dir():
            continue
        rel = src_path.relative_to(app_src)
        rel_posix = rel.as_posix()
        if src_path.name == ".DS_Store":
            continue
        if rel_posix in EXCLUDED_APP_RELATIVE_PATHS:
            continue
        if rel_posix.startswith("Resources/Assets.xcassets/"):
            inner_rel = rel.relative_to("Resources")
            dest_path = app_module_dir / inner_rel
        elif rel_posix.startswith("Resources/"):
            continue
        else:
            dest_path = app_module_dir / rel
        dest_path.parent.mkdir(parents=True, exist_ok=True)
        _copy_normalized(src_path, dest_path)

    privacy_src = ios_root / "PrivacyInfo.xcprivacy"
    if not privacy_src.is_file():
        raise FileNotFoundError(f"Missing required privacy manifest: {privacy_src}")
    _copy_normalized(privacy_src, app_module_dir / "PrivacyInfo.xcprivacy")


def _write_zip(bundle_dir: Path, zip_path: Path) -> None:
    if zip_path.exists():
        zip_path.unlink()
    parent_dir = bundle_dir.parent
    files = sorted(p for p in bundle_dir.rglob("*") if p.is_file() and p.name != ".DS_Store")
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for file_path in files:
            arcname = file_path.relative_to(parent_dir).as_posix()
            zf.write(file_path, arcname=arcname)


def validate_bundle(bundle_dir: Path, zip_path: Path | None) -> dict[str, int]:
    errors: list[str] = []

    manifest = bundle_dir / "Package.swift"
    if not manifest.is_file():
        errors.append("Missing Package.swift")
    else:
        manifest_text = manifest.read_text(encoding="utf-8")
        for expected in (
            "import AppleProductTypes",
            ".iOSApplication(",
            'define("SWIFT_PLAYGROUNDS")',
            'additionalInfoPlistContentFilePath: "AppInfo.plist"',
        ):
            if expected not in manifest_text:
                errors.append(f"Package.swift missing '{expected}'")

    plist_path = bundle_dir / "AppInfo.plist"
    if not plist_path.is_file():
        errors.append("Missing AppInfo.plist")
    else:
        plist_raw = plist_path.read_text(encoding="utf-8")
        if "$(" in plist_raw:
            errors.append("AppInfo.plist contains unexpanded Xcode build variable '$('")
        pdata = plistlib.loads(plist_path.read_bytes())
        if pdata.get("ITSAppUsesNonExemptEncryption") is not False:
            errors.append("AppInfo.plist ITSAppUsesNonExemptEncryption must be false")

    sources_dir = bundle_dir / "Sources"
    for module in CORE_MODULES + ["AppModule"]:
        mod_dir = sources_dir / module
        if not mod_dir.is_dir() or not any(mod_dir.rglob("*.swift")):
            errors.append(f"Missing or empty Swift module directory: Sources/{module}")

    if (sources_dir / "CSQLite").exists():
        errors.append("Linux-only CSQLite directory must not be included in .swiftpm bundle")

    app_dir = sources_dir / "AppModule"
    for excluded in EXCLUDED_APP_RELATIVE_PATHS:
        if (app_dir / excluded).exists():
            errors.append(f"Excluded file leaked into AppModule: {excluded}")

    for asset_rel in (
        "Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png",
        "Assets.xcassets/AppIcon.appiconset/AppIcon-Dark-1024.png",
        "Assets.xcassets/Mascot/mascot_idle_day.imageset/Contents.json",
        "Assets.xcassets/Mascot/mascot_sleeping_night.imageset/Contents.json",
        "PrivacyInfo.xcprivacy",
    ):
        if not (app_dir / asset_rel).is_file():
            errors.append(f"Missing required AppModule resource: {asset_rel}")

    if list(bundle_dir.rglob("*.xcstrings")):
        errors.append("Unexpected .xcstrings catalog inside .swiftpm bundle")

    swift_files = list(bundle_dir.rglob("*.swift"))
    for sf in swift_files:
        if sf.is_symlink():
            errors.append(f"Symlink not allowed inside .swiftpm bundle: {sf}")

    zip_entries = 0
    if zip_path is not None:
        if not zip_path.is_file():
            errors.append(f"Missing zip archive: {zip_path}")
        else:
            with zipfile.ZipFile(zip_path, "r") as zf:
                bad_member = zf.testzip()
                if bad_member is not None:
                    errors.append(f"Corrupt zip member: {bad_member}")
                names = zf.namelist()
                zip_entries = len(names)
                if not names or not all(name.startswith("MaliRitam.swiftpm/") for name in names):
                    errors.append("Zip archive entries must all live under top-level 'MaliRitam.swiftpm/'")

    if errors:
        for err in errors:
            print(f"FAIL [export-swiftpm]: {err}", file=sys.stderr)
        raise SystemExit(1)

    return {
        "swift_files": len(swift_files),
        "zip_entries": zip_entries,
        "zip_bytes": zip_path.stat().st_size if zip_path else 0,
    }


def export_bundle(repo_root: Path, output_dir: Path, build_zip: bool) -> dict[str, int]:
    ios_root = repo_root / "ios"
    core_sources = ios_root / "LittleRhythmCore/Sources"
    if not core_sources.is_dir():
        raise FileNotFoundError(f"Missing LittleRhythmCore sources at {core_sources}")

    output_dir.mkdir(parents=True, exist_ok=True)
    bundle_dir = output_dir / "MaliRitam.swiftpm"
    if bundle_dir.exists():
        shutil.rmtree(bundle_dir)
    bundle_dir.mkdir(parents=True, exist_ok=True)

    (bundle_dir / "Package.swift").write_text(PACKAGE_SWIFT_TEMPLATE, encoding="utf-8", newline="\n")
    (bundle_dir / "AppInfo.plist").write_text(APP_INFO_PLIST, encoding="utf-8", newline="\n")

    sources_dest = bundle_dir / "Sources"
    sources_dest.mkdir(parents=True, exist_ok=True)

    for module in CORE_MODULES:
        shutil.copytree(
            core_sources / module,
            sources_dest / module,
            ignore=_ignore_junk,
            copy_function=_copy_normalized,
        )

    app_module_dir = sources_dest / "AppModule"
    app_module_dir.mkdir(parents=True, exist_ok=True)
    _copy_app_sources(ios_root, app_module_dir)

    zip_path = (output_dir / "MaliRitam.swiftpm.zip") if build_zip else None
    if zip_path is not None:
        _write_zip(bundle_dir, zip_path)

    return validate_bundle(bundle_dir, zip_path)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Build self-contained MaliRitam.swiftpm bundle (+ .zip) for iPad Swift Playgrounds."
    )
    parser.add_argument(
        "--output",
        default="dist",
        help="Output directory where MaliRitam.swiftpm and MaliRitam.swiftpm.zip are written (default: dist).",
    )
    parser.add_argument(
        "--no-zip",
        action="store_true",
        help="Skip creating MaliRitam.swiftpm.zip.",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[1]
    output_dir = Path(args.output)
    if not output_dir.is_absolute():
        output_dir = repo_root / output_dir

    stats = export_bundle(repo_root, output_dir, build_zip=not args.no_zip)
    summary = {
        "bundle": str((output_dir / "MaliRitam.swiftpm").resolve()),
        "zip": str((output_dir / "MaliRitam.swiftpm.zip").resolve()) if not args.no_zip else None,
        **stats,
    }
    print(f"PASS [export-swiftpm]: {json.dumps(summary)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
