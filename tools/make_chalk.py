"""Draws Mara's chalk marks for the island: an arrow, a little boat and an M, in a child's
hand, as a transparent texture with the grain of chalk on wet wood. Writes
assets/art/chalk_trail.png.

    python tools/make_chalk.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
W, H = 768, 384
rng = np.random.default_rng(611)
ink = Image.new("L", (W, H), 0)
pen = ImageDraw.Draw(ink)


def stroke(points, width=11):
    """A wobbly line through the points, the way a child drags chalk."""
    pts = []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        for t in np.linspace(0, 1, 14):
            pts.append((x0 + (x1 - x0) * t + rng.normal(0, 1.6), y0 + (y1 - y0) * t + rng.normal(0, 1.6)))
    pen.line(pts, fill=255, width=width, joint="curve")


# The arrow, pointing on towards the gate.
stroke([(40, 190), (250, 178)])
stroke([(205, 140), (255, 178), (210, 222)])
# The little boat: a hull, a mast and a sail.
stroke([(300, 215), (330, 262), (470, 262), (500, 215), (300, 215)])
stroke([(400, 215), (402, 95)])
stroke([(402, 100), (465, 195), (404, 198)])
# M.
stroke([(560, 268), (575, 120), (628, 210), (680, 118), (700, 270)], 13)

grain = rng.random((H, W))
mask = np.asarray(ink.filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255
alpha = np.clip(mask * (0.45 + 0.75 * grain), 0, 1) * 0.92
rgba = np.zeros((H, W, 4), np.uint8)
rgba[..., :3] = 236
rgba[..., 3] = (alpha * 255).astype(np.uint8)
Image.fromarray(rgba, "RGBA").save(ROOT / "assets/art/chalk_trail.png")
print("chalk", W, H)
