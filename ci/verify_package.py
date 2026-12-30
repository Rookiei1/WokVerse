#!/usr/bin/env python3
"""Verify the signed Archive and exported IPA before any upload."""
import argparse
import datetime
import os
import plistlib
import re
import shlex
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path


def run(*args):
    try:
        return subprocess.run(args, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout
    except subprocess.CalledProcessError as error:
        detail = (error.stderr or error.stdout or b"No command output").decode(errors="replace").strip()
        raise RuntimeError(f"{shlex.join(args)} failed (exit {error.returncode}):\n{detail}") from error


def extract_signing_certificate(app, directory):
    prefix = str(Path(directory) / "cert")
    run("codesign", "-d", f"--extract-certificates={prefix}", str(app))
    certificate = Path(prefix + "0")
    if not certificate.is_file() or certificate.stat().st_size == 0:
        raise RuntimeError(f"No signing certificate was extracted from {app}")
    return certificate


def verify(app, label, *, team, bundle, version, build):
    info = plistlib.loads((app / "Info.plist").read_bytes())
    assert info["CFBundleIdentifier"] == bundle, label + ": incorrect Bundle ID"
    assert info["CFBundlePackageType"] == "APPL"
    assert info["CFBundleShortVersionString"] == version
    assert str(info["CFBundleVersion"]) == build
    assert info["DTPlatformName"] == "iphoneos"
    assert "iPhoneOS" in info["CFBundleSupportedPlatforms"]
    sdk = re.fullmatch(r"iphoneos(\d+)(?:\..+)?", info["DTSDKName"])
    assert sdk and int(sdk[1]) >= 26, label + ": SDK does not meet current upload requirements"
    assert (app / info["CFBundleExecutable"]).is_file(), label + ": executable missing"
    assert info.get("ITSAppUsesNonExemptEncryption") is False
    primary = info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {})
    assert primary.get("CFBundleIconName") == "AppIcon", label + ": App Icon missing from bundle"
    assert (app / "Assets.car").is_file(), label + ": compiled asset catalog missing"
    assert list(app.glob("AppIcon*.png")), label + ": compiled App Icon PNG missing"
    assert (app / "PrivacyInfo.xcprivacy").is_file(), label + ": PrivacyInfo.xcprivacy missing"
    assert not list(app.glob("Watch/*.app")) and not list(app.glob("PlugIns/*.appex")), "Unexpected extra signing targets"
    run("codesign", "--verify", "--strict", "--verbose=2", str(app))
    profile = plistlib.loads(run("security", "cms", "-D", "-i", str(app / "embedded.mobileprovision")))
    assert team in profile["TeamIdentifier"]
    assert "ProvisionedDevices" not in profile and not profile.get("ProvisionsAllDevices", False), "Not App Store distribution"
    expiry = profile["ExpirationDate"]
    if expiry.tzinfo is None:
        expiry = expiry.replace(tzinfo=datetime.timezone.utc)
    assert expiry > datetime.datetime.now(datetime.timezone.utc), "Profile expired"
    entitlements = profile["Entitlements"]
    assert entitlements["application-identifier"] == team + "." + bundle
    assert entitlements.get("get-task-allow") is False, "Development profile cannot be uploaded"
    signed = plistlib.loads(run("codesign", "-d", "--entitlements", ":-", str(app)))
    assert signed["application-identifier"] == team + "." + bundle
    assert signed.get("com.apple.developer.team-identifier") == team
    assert not signed.get("get-task-allow", False)
    with tempfile.TemporaryDirectory(prefix="wokverse-certificate-") as directory:
        certificate_path = extract_signing_certificate(app, directory)
        certificate = certificate_path.read_bytes()
        assert certificate in profile["DeveloperCertificates"], "Signer not present in provisioning profile"
        run("openssl", "x509", "-inform", "DER", "-in", str(certificate_path), "-checkend", "0", "-noout")
        subject = run("openssl", "x509", "-inform", "DER", "-in", str(certificate_path), "-noout", "-subject").decode()
        assert "Apple Distribution" in subject, "Incorrect signing identity"
    print(label + ": Bundle ID, version, SDK, icon, certificate, profile and signature verified.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ("team", "bundle", "version", "build"):
        parser.add_argument(field)
    identity = vars(parser.parse_args())
    os.chdir(Path(__file__).resolve().parents[1])
    verify(Path("build/WokVerse.xcarchive/Products/Applications/WokVerse.app"), "Archive", **identity)
    ipa = Path("build/ios/ipa/WokVerse.ipa")
    assert ipa.is_file() and ipa.stat().st_size > 0, "IPA missing"
    with tempfile.TemporaryDirectory(prefix="wokverse-ipa-") as directory:
        root = Path(directory)
        with zipfile.ZipFile(ipa) as archive:
            for member in archive.infolist():
                target = (root / member.filename).resolve()
                assert target.is_relative_to(root.resolve()), "Unsafe IPA member"
            archive.extractall(root)
            for member in archive.infolist():
                mode = (member.external_attr >> 16) & 0o777
                if mode:
                    (root / member.filename).chmod(mode)
        apps = list((root / "Payload").glob("*.app"))
        assert len(apps) == 1 and apps[0].name == "WokVerse.app", "Unexpected IPA payload"
        verify(apps[0], "IPA", **identity)


if __name__ == "__main__":
    try:
        main()
    except (AssertionError, RuntimeError, OSError, ValueError, KeyError) as error:
        print(f"Package verification failed: {error}", file=sys.stderr)
        raise SystemExit(1)
