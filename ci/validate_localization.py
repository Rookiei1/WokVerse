#!/usr/bin/env python3
"""Validate 9-language String Catalogs, Swift L10n key coverage, PrivacyInfo.xcprivacy, and absence of IAP/tracking."""
import json
import plistlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REQUIRED_LOCALES = ["en", "zh-Hans", "zh-Hant", "ja", "ko", "ar", "es", "fr", "de"]
FORBIDDEN_SOURCE_PATTERNS = [
    r"\bimport\s+StoreKit\b",
    r"com\.apple\.InAppPurchase",
    r"\bASIdentifierManager\b",
    r"\bATTrackingManager\b",
]


def check_catalog(path: Path) -> set[str]:
    assert path.is_file(), f"Missing string catalog: {path}"
    data = json.loads(path.read_text(encoding="utf-8"))
    assert data.get("sourceLanguage") == "en", f"{path.name}: sourceLanguage must be en"
    strings = data.get("strings")
    assert isinstance(strings, dict) and strings, f"{path.name}: no strings defined"

    for key, entry in strings.items():
        localizations = entry.get("localizations", {})
        missing = [loc for loc in REQUIRED_LOCALES if loc not in localizations]
        assert not missing, f"{path.name}[{key}] missing locales: {missing}"
        for loc in REQUIRED_LOCALES:
            loc_entry = localizations[loc]
            assert "stringUnit" in loc_entry, f"{path.name}[{key}][{loc}] missing stringUnit"
            unit = loc_entry["stringUnit"]
            assert unit.get("state") == "translated", f"{path.name}[{key}][{loc}] not translated"
            value = unit.get("value", "")
            assert isinstance(value, str) and value.strip(), f"{path.name}[{key}][{loc}] empty value"
    return set(strings.keys())


def check_swift_key_coverage(defined_keys: set[str]) -> None:
    l10n_call = re.compile(r'L10n\.(?:tr|format)\("([^"]+)"')
    key_prop = re.compile(r'(?:titleKey|subtitleKey|bodyKey|labelKey|outcomeKey)\s*:\s*"([^"]+)"')
    return_key = re.compile(r'return\s+"((?:time|stage)\.[a-zA-Z0-9_.]+)"')
    missing = set()
    for swift_file in (ROOT / "WokVerse").rglob("*.swift"):
        content = swift_file.read_text(encoding="utf-8")
        for pat in (l10n_call, key_prop, return_key):
            for m in pat.finditer(content):
                if m.group(1) not in defined_keys:
                    missing.add(m.group(1))
    assert not missing, f"Missing keys in Localizable.xcstrings: {sorted(missing)}"


def check_privacy_manifest() -> None:
    manifest = ROOT / "WokVerse" / "PrivacyInfo.xcprivacy"
    assert manifest.is_file(), "PrivacyInfo.xcprivacy is missing"
    payload = plistlib.loads(manifest.read_bytes())
    assert payload.get("NSPrivacyTracking") is False, "NSPrivacyTracking must be false"
    assert payload.get("NSPrivacyCollectedDataTypes") == [], "NSPrivacyCollectedDataTypes must be empty"
    assert payload.get("NSPrivacyTrackingDomains") == [], "NSPrivacyTrackingDomains must be empty"


def check_no_iap_or_tracking() -> None:
    scan_paths = list((ROOT / "WokVerse").rglob("*.swift")) + [ROOT / "project.yml"]
    for file_path in scan_paths:
        content = file_path.read_text(encoding="utf-8")
        for pattern in FORBIDDEN_SOURCE_PATTERNS:
            assert not re.search(pattern, content), (
                f"Forbidden reference ({pattern}) found in {file_path.relative_to(ROOT)}"
            )


def main() -> int:
    loc_keys = check_catalog(ROOT / "WokVerse" / "Localizable.xcstrings")
    plist_keys = check_catalog(ROOT / "WokVerse" / "InfoPlist.xcstrings")
    check_swift_key_coverage(loc_keys)
    check_privacy_manifest()
    check_no_iap_or_tracking()
    print(
        f"WokVerse checks passed: {len(loc_keys)} Localizable keys x {len(REQUIRED_LOCALES)} locales, "
        f"{len(plist_keys)} InfoPlist keys, 100% Swift key coverage, PrivacyInfo.xcprivacy OK, zero IAP/tracking."
    )
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (AssertionError, json.JSONDecodeError, plistlib.InvalidFileException, OSError) as exc:
        print(f"Validation failed: {exc}", file=sys.stderr)
        raise SystemExit(1)
