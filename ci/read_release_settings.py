#!/usr/bin/env python3
"""Read the effective Release version without requiring an Info.plist source file."""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path


class ReleaseSettingsError(ValueError):
    """An application identity or effective version cannot be verified."""


def extract_release_settings(payload, target, bundle_id, team_id):
    if not isinstance(payload, list):
        raise ReleaseSettingsError("xcodebuild did not return a build-settings list")
    matches = [entry for entry in payload if isinstance(entry, dict) and entry.get("target") == target]
    if len(matches) != 1:
        raise ReleaseSettingsError(f"Expected exactly one Release target named {target}")
    settings = matches[0].get("buildSettings")
    if not isinstance(settings, dict):
        raise ReleaseSettingsError(f"No effective build settings for {target}")
    if settings.get("CONFIGURATION") != "Release":
        raise ReleaseSettingsError("Build settings are not from the Release configuration")
    if settings.get("PLATFORM_NAME") != "iphoneos":
        raise ReleaseSettingsError("Build settings are not for the iPhoneOS upload platform")
    if settings.get("PRODUCT_BUNDLE_IDENTIFIER") != bundle_id:
        raise ReleaseSettingsError(f"Release Bundle ID does not match {bundle_id}")
    if settings.get("DEVELOPMENT_TEAM") != team_id:
        raise ReleaseSettingsError(f"Release Apple Team does not match {team_id}")
    version = settings.get("MARKETING_VERSION", "")
    if not isinstance(version, str) or not re.fullmatch(r"[0-9]+(?:\.[0-9]+){0,2}", version):
        raise ReleaseSettingsError("Release MARKETING_VERSION is missing, unresolved or invalid")
    return {"version": version, "target": target, "bundle_id": bundle_id, "team_id": team_id}


def read_release_settings(project, scheme, target, bundle_id, team_id):
    project = Path(project).resolve()
    if not project.is_dir():
        raise ReleaseSettingsError(f"Generate the Xcode project before reading its version: {project.name}")
    command = [
        "xcodebuild", "-project", str(project), "-scheme", scheme,
        "-configuration", "Release", "-sdk", "iphoneos",
        "-destination", "generic/platform=iOS", "-showBuildSettings", "-json",
    ]
    try:
        result = subprocess.run(
            command, cwd=project.parent, capture_output=True, text=True, timeout=120, check=False
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise ReleaseSettingsError("Could not read Release build settings with xcodebuild") from error
    if result.returncode:
        raise ReleaseSettingsError(
            "xcodebuild -showBuildSettings failed:\n" + result.stderr[-3000:].strip()
        )
    try:
        payload = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        raise ReleaseSettingsError("xcodebuild returned invalid build-settings JSON") from error
    return extract_release_settings(payload, target, bundle_id, team_id)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", required=True)
    parser.add_argument("--scheme", required=True)
    parser.add_argument("--target", required=True)
    parser.add_argument("--bundle-id", required=True)
    parser.add_argument("--team-id", required=True)
    arguments = parser.parse_args(argv)
    try:
        result = read_release_settings(
            arguments.project, arguments.scheme, arguments.target,
            arguments.bundle_id, arguments.team_id
        )
    except ReleaseSettingsError as error:
        print(str(error), file=sys.stderr)
        return 1
    print(json.dumps(result, ensure_ascii=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
