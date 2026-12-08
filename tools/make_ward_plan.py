"""Draws the ward's fire evacuation plan: the printed sheet that hangs framed in the hall
beside Observation 04, and that Paloma can take down and carry. Writes
assets/art/ward_plan.png, and assets/art/items/plan.png for the carried-objects tray.

The plan is drawn to the ward's real layout, north up. The game marks Paloma's position on
it with the same mapping (scripts/ui/ward_map.gd): pixel = MARGIN + (x - WEST, z - NORTH) * SCALE.

    python tools/make_ward_plan.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "assets" / "fonts"
SCALE = 24
WEST, NORTH = -15.6, -53.6
MARGIN = (120, 210)
W, H = 1000, 1900
INK = (46, 58, 66)
RED = (178, 38, 30)
rng = np.random.default_rng(404)

# (centre x, centre z, width, depth, name, openings)
ROOMS = [
    (0, 9, 8, 8, "OBSERVATION 04", "n"),
    (0, 0, 9.6, 10, "HALL", "nsew"),
    (-10, 0, 10.4, 10, "RESIDENCE", "e"),
    (10, 0, 10.4, 10, "RECORDS", "w"),
    (0, -10, 9.6, 10, "RELAY\nPLANT ROOM", "ns"),
    (0, -21, 12, 12, "WALKING\nGALLERY", "ns"),
    (0, -31, 9.6, 8, "ARCHIVE", "ns"),
    (0, -44, 14, 18, "SPECIMEN HOUSE", "s"),
]


def px(x, z):
    return MARGIN[0] + (x - WEST) * SCALE, MARGIN[1] + (z - NORTH) * SCALE


def font(name, size):
    return ImageFont.truetype(str(FONTS / name), size)


paper = np.full((H, W, 3), (232, 226, 208), np.float32)
paper += rng.normal(0, 4, (H, W, 1))
for _ in range(5):
    cy, cx, r = rng.integers(0, H), rng.integers(0, W), rng.integers(90, 260)
    yy, xx = np.ogrid[:H, :W]
    ring = np.exp(-((np.hypot(yy - cy, xx - cx) - r) / 9.) ** 2) * 18
    paper -= ring[..., None] * np.array([.4, .55, .9])
sheet = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8))
pen = ImageDraw.Draw(sheet)
title = font("BarlowCondensed-SemiBold.ttf", 54)
small = font("BarlowCondensed-SemiBold.ttf", 32)
label = font("BarlowCondensed-SemiBold.ttf", 42)

pen.text((60, 52), "ECHO INSTITUTE  ·  LISTENING WARD", font=title, fill=INK)
pen.text((62, 118), "FIRE EVACUATION PLAN  ·  FLOOR 1  ·  NORTH", font=small, fill=INK)
pen.line([(60, 160), (W - 60, 160)], fill=INK, width=3)
# A north arrow after the heading.
pen.polygon([(474, 122), (464, 146), (484, 146)], fill=INK)

for cx, cz, w, d, name, openings in ROOMS:
    x0, y0 = px(cx - w / 2, cz - d / 2)
    x1, y1 = px(cx + w / 2, cz + d / 2)
    pen.rectangle([x0, y0, x1, y1], fill=(222, 216, 197))
    gap = 1.7 * SCALE / 2
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    walls = {
        "n": ((x0, y0), (x1, y0), (mx - gap, y0), (mx + gap, y0)),
        "s": ((x0, y1), (x1, y1), (mx - gap, y1), (mx + gap, y1)),
        "w": ((x0, y0), (x0, y1), (x0, my - gap), (x0, my + gap)),
        "e": ((x1, y0), (x1, y1), (x1, my - gap), (x1, my + gap)),
    }
    for side, (a, b, g0, g1) in walls.items():
        if side in openings:
            pen.line([a, g0], fill=INK, width=6)
            pen.line([g1, b], fill=INK, width=6)
        else:
            pen.line([a, b], fill=INK, width=6)
    pen.multiline_text((mx, my), name, font=label, fill=INK, anchor="mm", align="center", spacing=4)

# Beds in Residence, the night desk in Records, the generator in the relay.
for i in range(4):
    bx, by = px(-13.6 + i * 2.2, -3.2)
    pen.rectangle([bx, by, bx + 0.9 * SCALE, by + 2 * SCALE], outline=INK, width=2)
x0, y0 = px(11.6, 2.2)
pen.rectangle([x0, y0, x0 + 2.6 * SCALE, y0 + 2.2 * SCALE], outline=INK, width=2)
pen.text((x0 + 4, y0 + 2.2 * SCALE + 4), "NIGHT DESK", font=small, fill=INK)

# You are here: the frame on the hall wall beside Observation 04.
hx, hy = px(2.4, 4.85)
pen.ellipse([hx - 13, hy - 13, hx + 13, hy + 13], fill=RED)
pen.text((hx + 20, hy - 34), "YOU ARE HERE", font=small, fill=RED)

pen.text((60, H - 86), "In case of fire do not use the gallery. Keep the relay door closed.  — Maintenance, E. Price",
         font=font("BarlowCondensed-SemiBold.ttf", 24), fill=INK)
sheet = sheet.filter(ImageFilter.GaussianBlur(.6))
sheet.save(ROOT / "assets/art/ward_plan.png")

# The tray picture: the sheet folded in quarters, at an angle.
thumb = sheet.resize((W // 6, H // 6))
card = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
card.paste(thumb.rotate(8, expand=True, fillcolor=(0, 0, 0, 0)).convert("RGBA"), (52, -10))
card.save(ROOT / "assets/art/items/plan.png")
print("plan", W, H)
