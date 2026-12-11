#!/usr/bin/env python3
"""Generates Resources/AppIcon.png (1024x1024, no alpha) for the app.

A blue -> teal gradient with a stylised white floor plan (three wings around a hall)
and an orange map pin. Requires Pillow:  python3 -m pip install pillow
Usage (from the repository root):        python3 scripts/make_icon.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
SS = 4  # supersampling factor for smooth edges
S = SIZE * SS

TOP_LEFT = (14, 92, 178)      # deep blue
BOTTOM_RIGHT = (20, 178, 176)  # teal
PIN = (255, 112, 64)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient():
    # diagonal gradient built from a small image, then scaled up (fast and smooth)
    small = Image.new("RGB", (256, 256))
    px = small.load()
    for y in range(256):
        for x in range(256):
            t = (x + y) / 510
            px[x, y] = lerp(TOP_LEFT, BOTTOM_RIGHT, t)
    return small.resize((S, S), Image.BICUBIC)


def rr(draw, box, radius, **kw):
    draw.rounded_rectangle([int(v * SS) for v in box], radius=int(radius * SS), **kw)


def main():
    img = gradient()

    # soft light blob for depth
    glow = Image.new("L", (S, S), 0)
    ImageDraw.Draw(glow).ellipse([-200 * SS, -260 * SS, 760 * SS, 640 * SS], fill=90)
    glow = glow.filter(ImageFilter.GaussianBlur(120 * SS))
    img = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), img, glow)

    # floor plan card shadow
    shadow = Image.new("L", (S, S), 0)
    rr(ImageDraw.Draw(shadow), (196, 236, 828, 820), 70, fill=110)
    shadow = shadow.filter(ImageFilter.GaussianBlur(28 * SS))
    img = Image.composite(Image.new("RGB", (S, S), (6, 40, 80)), img, shadow)

    d = ImageDraw.Draw(img)
    white = (255, 255, 255)
    soft = (214, 238, 248)

    # building outline (rounded card)
    rr(d, (196, 216, 828, 800), 64, fill=(255, 255, 255))
    # rooms: top row
    blue = (66, 133, 200)
    teal = (28, 160, 170)
    rr(d, (236, 256, 404, 380), 22, fill=blue)
    rr(d, (420, 256, 604, 380), 22, fill=teal)
    rr(d, (620, 256, 788, 380), 22, fill=blue)
    # side columns
    rr(d, (236, 396, 330, 640), 22, fill=teal)
    rr(d, (694, 396, 788, 640), 22, fill=blue)
    # central hall
    rr(d, (346, 396, 678, 640), 22, fill=soft)
    # bottom row
    rr(d, (236, 656, 470, 760), 22, fill=blue)
    rr(d, (554, 656, 788, 760), 22, fill=teal)
    # entrance gap marker
    d.polygon([(512 * SS, 700 * SS), (482 * SS, 752 * SS), (542 * SS, 752 * SS)], fill=(14, 92, 178))

    # map pin over the hall
    cx, cy, r = 512, 470, 92
    pin_shadow = Image.new("L", (S, S), 0)
    ImageDraw.Draw(pin_shadow).ellipse([(cx - 70) * SS, (cy + 150) * SS, (cx + 70) * SS, (cy + 182) * SS], fill=120)
    pin_shadow = pin_shadow.filter(ImageFilter.GaussianBlur(10 * SS))
    img = Image.composite(Image.new("RGB", (S, S), (40, 60, 90)), img, pin_shadow)
    d = ImageDraw.Draw(img)
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=PIN)
    d.polygon([((cx - 80) * SS, (cy + 46) * SS), ((cx + 80) * SS, (cy + 46) * SS), (cx * SS, (cy + 168) * SS)], fill=PIN)
    d.ellipse([(cx - 38) * SS, (cy - 38) * SS, (cx + 38) * SS, (cy + 38) * SS], fill=white)

    out = img.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")
    target = Path(__file__).resolve().parent.parent / "Resources" / "AppIcon.png"
    out.save(target, optimize=True)
    print(f"wrote {target}")


if __name__ == "__main__":
    main()
