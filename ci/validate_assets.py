#!/usr/bin/env python3
"""Validate the exact approved icon using only Python's standard library."""
import hashlib
import json
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
manifest = json.loads((ROOT / "ci/app-icon.json").read_text(encoding="utf-8"))
path = ROOT / manifest["path"]
data = path.read_bytes()
assert hashlib.sha256(data).hexdigest() == manifest["sha256"], "Approved App Icon checksum mismatch"
assert data[:8] == b"\x89PNG\r\n\x1a\n", "App Icon must be a PNG"
position = 8
compressed = bytearray()
dimensions = None
ended = False
while position < len(data):
    length = struct.unpack(">I", data[position:position + 4])[0]
    kind = data[position + 4:position + 8]
    payload = data[position + 8:position + 8 + length]
    crc = struct.unpack(">I", data[position + 8 + length:position + 12 + length])[0]
    assert zlib.crc32(kind + payload) & 0xffffffff == crc, "Corrupt PNG chunk"
    if kind == b"IHDR":
        width, height, depth, color, compression, filtering, interlace = struct.unpack(">IIBBBBB", payload)
        assert (width, height) == (1024, 1024), "App Icon must be 1024 by 1024"
        assert depth == 8 and color == 2, "App Icon must be opaque 8-bit RGB"
        assert (compression, filtering, interlace) == (0, 0, 0)
        dimensions = (width, height)
    if kind == b"tRNS":
        raise AssertionError("App Icon cannot include transparency")
    if kind == b"IDAT":
        compressed.extend(payload)
    position += length + 12
    if kind == b"IEND":
        assert position == len(data), "Unexpected bytes after PNG"
        ended = True
        break
assert ended and dimensions == (manifest["width"], manifest["height"]), "Incomplete icon PNG"
pixels = zlib.decompress(compressed)
stride = 1024 * 3 + 1
assert len(pixels) == stride * 1024, "Incomplete PNG image data"
assert all(pixels[row * stride] <= 4 for row in range(1024)), "Invalid PNG filter"
catalog = json.loads((path.parent / "Contents.json").read_text(encoding="utf-8"))
assert any(item.get("filename") == path.name and item.get("size") == "1024x1024"
           for item in catalog["images"]), "App Icon is missing from the asset catalog"
print("Approved App Icon verified: 1024x1024, opaque RGB, complete PNG, exact checksum.")
