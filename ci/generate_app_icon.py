#!/usr/bin/env python3
"""Render an original hand-inked 1024x1024 opaque RGB App Icon for WokVerse."""
import hashlib
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ICON_PATH = ROOT / "WokVerse/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
MANIFEST_PATH = ROOT / "ci/app-icon.json"


def lerp_color(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def generate_icon():
    size = 1024
    # 1. Warm twilight urban sky gradient (amber horizon -> deep indigo night)
    img = Image.new("RGB", (size, size), (22, 26, 46))
    px = img.load()
    top = (18, 22, 44)
    mid = (49, 44, 84)
    horizon = (232, 134, 72)
    for y in range(size):
        t = y / (size - 1)
        if t < 0.58:
            c = lerp_color(top, mid, t / 0.58)
        else:
            c = lerp_color(mid, horizon, (t - 0.58) / 0.42)
        for x in range(size):
            px[x, y] = c

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    # Soft warm moon glow behind character
    d.ellipse((150, 90, 874, 814), fill=(255, 200, 118, 42))
    d.ellipse((230, 150, 794, 714), fill=(255, 220, 148, 52))

    # Stars
    stars = [(130, 150, 7), (210, 105, 5), (845, 138, 8), (900, 220, 5), (760, 100, 6), (110, 285, 5)]
    for sx, sy, sr in stars:
        d.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=(255, 245, 210, 220))

    # Stylized 2D city skyline silhouette
    buildings = [
        (0, 510, 155, 1024),
        (140, 420, 275, 1024),
        (735, 390, 885, 1024),
        (865, 480, 1024, 1024),
    ]
    for bx0, by0, bx1, by1 in buildings:
        d.rectangle((bx0, by0, bx1, by1), fill=(28, 30, 52, 235))
        # Warm apartment windows
        for wy in range(by0 + 28, 760, 46):
            for wx in range(bx0 + 22, bx1 - 28, 38):
                lit = ((wx * 13 + wy * 7) % 5) != 0
                col = (255, 206, 110, 220) if lit else (56, 60, 92, 180)
                d.rectangle((wx, wy, wx + 20, wy + 24), fill=col)

    # Cozy ground/street strip
    d.rectangle((0, 760, size, size), fill=(33, 35, 52, 255))
    d.line((0, 760, size, 760), fill=(255, 188, 92, 200), width=6)

    # --- Original Hand-Inked Wok Protagonist ---
    ink = (28, 28, 34, 255)
    paper_skin = (247, 242, 234, 255)
    shade_skin = (227, 218, 206, 255)

    # Shoulders / Hoodie (slate charcoal hoodie with warm drawstring)
    d.rounded_rectangle((225, 630, 795, 1040), radius=150, fill=(56, 62, 78, 255), outline=ink, width=18)
    # Hoodie collar fold
    d.arc((355, 610, 665, 760), start=15, end=165, fill=ink, width=16)
    # Drawstrings
    d.line((445, 725, 438, 865), fill=(240, 228, 200, 255), width=12)
    d.line((575, 725, 582, 865), fill=(240, 228, 200, 255), width=12)

    # Neck
    d.rectangle((455, 565, 565, 680), fill=shade_skin, outline=ink, width=16)

    # Iconic smooth-oval hand-inked Wok head
    d.ellipse((305, 190, 715, 615), fill=paper_skin, outline=ink, width=18)
    # Subtle side shading inside head
    d.arc((322, 206, 698, 598), start=300, end=75, fill=(224, 216, 204, 180), width=22)

    # Warm charcoal ribbed beanie hat (Doomer-meets-Bloomer vibe!)
    d.chord((285, 130, 735, 425), start=180, end=360, fill=(44, 48, 60, 255), outline=ink, width=18)
    # Beanie cuff
    d.rounded_rectangle((278, 255, 742, 342), radius=34, fill=(64, 70, 86, 255), outline=ink, width=18)
    # Ribbed lines on cuff
    for rx in range(328, 700, 48):
        d.line((rx, 268, rx - 4, 330), fill=ink, width=9)
    # Subtle warm ember patch on beanie
    d.rounded_rectangle((595, 276, 668, 320), radius=10, fill=(241, 134, 62, 255), outline=ink, width=7)

    # Expressive hand-inked face: calm determined eyes + subtle eyebags + warm rosy cheeks + knowing smirk
    # Left & right eyebrows
    d.line((376, 378, 466, 390), fill=ink, width=13)
    d.line((554, 390, 646, 374), fill=ink, width=13)

    # Eyes (clean expressive Wojak-inspired ovals with pupils)
    d.ellipse((382, 405, 462, 456), fill=(255, 255, 255, 255), outline=ink, width=12)
    d.ellipse((558, 405, 638, 456), fill=(255, 255, 255, 255), outline=ink, width=12)
    d.ellipse((414, 418, 444, 448), fill=ink)
    d.ellipse((590, 418, 620, 448), fill=ink)
    # Tiny bright specular dot in pupils
    d.ellipse((421, 422, 430, 431), fill=(255, 255, 255, 255))
    d.ellipse((597, 422, 606, 431), fill=(255, 255, 255, 255))

    # Slight relatable under-eye lines
    d.arc((386, 448, 458, 476), start=15, end=165, fill=(130, 122, 118, 200), width=6)
    d.arc((562, 448, 634, 476), start=15, end=165, fill=(130, 122, 118, 200), width=6)

    # Warm bloomer cheek blush
    d.ellipse((340, 465, 415, 505), fill=(246, 154, 134, 115))
    d.ellipse((605, 465, 680, 505), fill=(246, 154, 134, 115))

    # Minimal hand-inked nose
    d.line((512, 432, 526, 488), fill=ink, width=10)
    d.line((526, 488, 502, 496), fill=ink, width=10)

    # Confident gentle smile
    d.arc((438, 500, 592, 574), start=18, end=156, fill=ink, width=13)

    # --- Cast-Iron Wok Pan with Golden Flame Sparks (front-bottom) ---
    # Flame glow
    flame_glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flame_glow)
    fd.ellipse((240, 680, 780, 960), fill=(255, 148, 50, 95))
    flame_glow = flame_glow.filter(ImageFilter.GaussianBlur(24))
    overlay = Image.alpha_composite(overlay, flame_glow)
    d = ImageDraw.Draw(overlay)

    # Wok handle
    d.line((695, 795, 915, 730), fill=(138, 86, 48, 255), width=36)
    d.line((695, 795, 915, 730), fill=ink, width=10)
    # Wok bowl
    d.chord((210, 640, 770, 945), start=0, end=180, fill=(42, 46, 56, 255), outline=ink, width=16)
    # Wok rim highlight
    d.ellipse((210, 755, 770, 835), fill=(72, 78, 92, 255), outline=ink, width=14)
    # Golden fried rice / sizzling ingredients popping up!
    sparks = [
        (345, 710, 22, (255, 208, 72, 255)),
        (435, 678, 26, (255, 134, 62, 255)),
        (525, 695, 20, (124, 214, 118, 255)),
        (610, 712, 24, (255, 214, 88, 255)),
        (480, 635, 16, (255, 232, 132, 255)),
        (392, 745, 18, (255, 174, 70, 255)),
        (565, 748, 19, (255, 152, 64, 255)),
    ]
    for px0, py0, r, col in sparks:
        d.ellipse((px0 - r, py0 - r, px0 + r, py0 + r), fill=col, outline=ink, width=8)

    # Subtle comic steam curls
    d.arc((270, 625, 340, 730), start=120, end=300, fill=(255, 248, 235, 190), width=8)
    d.arc((645, 610, 715, 715), start=240, end=60, fill=(255, 248, 235, 190), width=8)

    # Flatten onto opaque RGB canvas (zero alpha channel for App Store compliance)
    final = Image.alpha_composite(img.convert("RGBA"), overlay).convert("RGB")
    ICON_PATH.parent.mkdir(parents=True, exist_ok=True)
    final.save(ICON_PATH, format="PNG", optimize=True)

    raw = ICON_PATH.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    manifest = {
        "path": "WokVerse/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png",
        "width": 1024,
        "height": 1024,
        "sha256": digest,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Generated AppIcon-1024.png ({len(raw):,} bytes, sha256={digest[:16]}...)")


if __name__ == "__main__":
    generate_icon()
