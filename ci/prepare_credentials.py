#!/usr/bin/env python3
"""Prepare runner-only Apple API key without printing secret material."""
import os
import subprocess
from pathlib import Path

required = ["ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_PRIVATE_KEY"]
if os.environ.get("RELEASE_OPERATION") != "diagnose":
    required.extend(["MATCH_PASSWORD", "SIGNING_STORE_URL"])
missing = [name for name in required if not os.environ.get(name)]
if missing:
    raise SystemExit("Missing required configuration: " + ", ".join(missing))

content = os.environ["ASC_PRIVATE_KEY"].strip()
if "\n" not in content and "\\n" in content:
    content = content.replace("\\n", "\n")
if not content.startswith("-----BEGIN PRIVATE KEY-----") or not content.endswith("-----END PRIVATE KEY-----"):
    raise SystemExit("ASC_PRIVATE_KEY must contain the complete App Store Connect .p8 PEM key")

path = Path(os.environ["RUNNER_TEMP"]) / "WokVerse-ASC.p8"
descriptor = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
with os.fdopen(descriptor, "w") as file:
    file.write(content + "\n")

check = subprocess.run(["openssl", "pkey", "-in", str(path), "-check", "-noout"], capture_output=True)
if check.returncode:
    path.unlink(missing_ok=True)
    raise SystemExit("ASC_PRIVATE_KEY could not be parsed as a valid private key")

with open(os.environ["GITHUB_ENV"], "a") as file:
    file.write("ASC_KEY_PATH=" + str(path) + "\n")
print("Apple API key prepared.")
