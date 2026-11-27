#!/usr/bin/env python3
"""Static, offline checks for the TripMate source tree.

This does NOT compile Swift. It catches common project-integrity mistakes:
missing screens/files, missing translations, unbalanced delimiters, wrong ad IDs,
and source files forgotten by the generated Xcode project.

Run with:
    py -3 scripts/verify_sources.py
"""

from __future__ import annotations

import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "TripMate"
PBXPROJ = ROOT / "TripMate.xcodeproj" / "project.pbxproj"

EXPECTED_SCREENS = [
    "Views/Onboarding/SplashView.swift",
    "Views/Onboarding/OnboardingView.swift",
    "Views/Authentication/LoginView.swift",
    "Views/Authentication/RegisterView.swift",
    "Views/Home/HomeView.swift",
    "Views/Explore/ExploreView.swift",
    "Views/Explore/DestinationDetailView.swift",
    "Views/Favorites/FavoritesView.swift",
    "Views/Trips/TripsView.swift",
    "Views/Trips/CreateTripView.swift",
    "Views/Trips/TripDetailView.swift",
    "Views/Trips/ItineraryView.swift",
    "Views/Map/MapScreenView.swift",
    "Views/Profile/ProfileView.swift",
    "Views/Settings/SettingsView.swift",
    "Views/ConfigurationRequiredView.swift",
]

EXPECTED_AD_IDS = {
    "ca-app-pub-3940256099942544/2934735716",
    "ca-app-pub-3940256099942544/4411468910",
    "ca-app-pub-3940256099942544~1458002511",
}

errors: list[str] = []
warnings: list[str] = []


def fail(message: str) -> None:
    errors.append(message)


def warn(message: str) -> None:
    warnings.append(message)


def read_text(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError) as exc:
        fail(f"Cannot read {path.relative_to(ROOT)} as UTF-8: {exc}")
        return ""


def check_required_files() -> None:
    for relative in EXPECTED_SCREENS:
        if not (APP / relative).is_file():
            fail(f"Missing screen file: TripMate/{relative}")

    required = [
        "TripMate/Info.plist",
        "GoogleService-Info.plist",
        "firebase/firestore.rules",
        "firebase/firestore.indexes.json",
        "README.md",
        "docs/SETUP.md",
        "docs/ARCHITECTURE.md",
        "docs/TESTING.md",
        "TripMate.xcodeproj/project.pbxproj",
    ]
    for relative in required:
        if not (ROOT / relative).is_file():
            fail(f"Missing required file: {relative}")


def check_delimiters() -> None:
    for path in sorted(APP.rglob("*.swift")) + sorted((ROOT / "TripMateTests").rglob("*.swift")):
        text = read_text(path)
        # Strip line comments so braces inside comments do not count.
        clean = "\n".join(line.split("//", 1)[0] for line in text.splitlines())
        for opening, closing in [("{", "}"), ("(", ")"), ("[", "]")]:
            if clean.count(opening) != clean.count(closing):
                warn(
                    f"Unbalanced {opening}{closing} in {path.relative_to(ROOT)} "
                    f"({clean.count(opening)} vs {clean.count(closing)})"
                )


def parse_strings(path: Path) -> dict[str, str]:
    if not path.is_file():
        fail(f"Missing localization file: {path.relative_to(ROOT)}")
        return {}
    text = read_text(path)
    matches = re.findall(r'^\s*"([^"]+)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;', text, flags=re.MULTILINE)
    duplicates = [key for key, count in Counter(key for key, _ in matches).items() if count > 1]
    if duplicates:
        warn(f"{path.parent.name}.lproj has duplicate key(s): {', '.join(sorted(duplicates)[:12])}")
    return dict(matches)


def check_localization() -> None:
    languages = ["en", "fr", "ar"]
    resolved = {lang: parse_strings(ROOT / "TripMate" / "Resources" / f"{lang}.lproj" / "Localizable.strings")
                for lang in languages}
    used: set[str] = set()
    for path in sorted(APP.rglob("*.swift")):
        used.update(re.findall(r'L10n\["([^"]+)"\]', read_text(path)))

    key_sets = {lang: set(translations) for lang, translations in resolved.items()}
    baseline = key_sets.get("en", set())
    for lang, keys in key_sets.items():
        missing = sorted(baseline - keys)
        extra = sorted(keys - baseline)
        if missing:
            fail(f"{lang}.lproj missing {len(missing)} key(s) present in en: {', '.join(missing[:12])}")
        if extra:
            warn(f"{lang}.lproj has {len(extra)} key(s) not present in en: {', '.join(extra[:12])}")

    for lang, translations in resolved.items():
        missing = sorted(used - set(translations))
        if missing:
            fail(f"{lang}.lproj missing {len(missing)} key(s): {', '.join(missing[:12])}")
        if not translations:
            fail(f"{lang}.lproj has no translations")

    if resolved.get("en") and resolved.get("fr"):
        identical = [k for k in used if resolved["en"].get(k) == resolved["fr"].get(k)]
        if len(identical) > max(5, len(used) // 4):
            warn(f"Many English/French strings are identical ({len(identical)}); review translations")


def check_ads_and_config() -> None:
    config = read_text(APP / "Configuration" / "AppConfig.swift")
    found = set(re.findall(r"ca-app-pub-[0-9]+[~/][0-9]+", config))
    if found != EXPECTED_AD_IDS:
        fail(f"Ad IDs differ from required test IDs. Found: {sorted(found)}")
    for path in APP.rglob("*.swift"):
        text = read_text(path)
        for ad_id in re.findall(r"ca-app-pub-[0-9]+[~/][0-9]+", text):
            if ad_id not in EXPECTED_AD_IDS:
                fail(f"Unexpected ad unit/app ID in {path.relative_to(ROOT)}: {ad_id}")


def check_assets() -> None:
    assets = APP / "Resources" / "Assets.xcassets"
    icon = assets / "AppIcon.appiconset" / "AppIcon.png"
    if not icon.is_file():
        fail("Missing AppIcon.png in Assets.xcassets/AppIcon.appiconset")
    else:
        data = icon.read_bytes()
        if data[:8] != b"\x89PNG\r\n\x1a\n":
            fail("AppIcon.png is not a valid PNG file")
        if len(data) < 24:
            fail("AppIcon.png is truncated")
        else:
            width = int.from_bytes(data[16:20], byteorder="big")
            height = int.from_bytes(data[20:24], byteorder="big")
            if (width, height) != (1024, 1024):
                fail(f"AppIcon.png must be 1024x1024, found {width}x{height}")

    for contents in sorted(assets.rglob("Contents.json")):
        try:
            json.loads(contents.read_text(encoding="utf-8"))
        except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
            fail(f"Invalid asset catalog JSON {contents.relative_to(ROOT)}: {exc}")


def check_project() -> None:
    if not PBXPROJ.is_file():
        fail("Xcode project not generated. Run: py -3 scripts/generate_project.py")
        return
    text = read_text(PBXPROJ)
    for product in ["FirebaseCore", "FirebaseAuth", "FirebaseFirestore", "GoogleSignIn", "GoogleMobileAds"]:
        if product not in text:
            fail(f"Xcode project is missing SwiftPM product: {product}")
    for version in ["12.0.0", "10.1.0", "13.13.0"]:
        if version not in text:
            fail(f"Xcode project is missing dependency version: {version}")
    if "IPHONEOS_DEPLOYMENT_TARGET = 17.0" not in text:
        fail("Deployment target is not iOS 17.0")

    for path in sorted(APP.rglob("*.swift")):
        if path.name not in text:
            fail(f"Xcode project does not reference {path.relative_to(ROOT)}")
    for folder in ["en.lproj", "fr.lproj", "ar.lproj", "Assets.xcassets"]:
        if folder not in text:
            fail(f"Xcode project is missing resource: {folder}")
    if "TripMateTests.xctest" not in text or "TripMateTests.swift" not in text:
        fail("Xcode project is missing the TripMateTests target or test file")


def main() -> int:
    check_required_files()
    check_delimiters()
    check_localization()
    check_ads_and_config()
    check_assets()
    check_project()

    for message in warnings:
        print(f"WARNING: {message}")
    for message in errors:
        print(f"ERROR: {message}")

    print(
        f"Verified {len(list(APP.rglob('*.swift')))} app Swift files, "
        f"{len(list((ROOT / 'TripMateTests').glob('*.swift')))} test files, "
        f"{len(errors)} error(s), {len(warnings)} warning(s)."
    )
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
