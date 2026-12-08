"""Draws the textures the interface is built from, so screens look made rather than flat.

    panel.png    a dark enamelled steel plate, grained and worn at the edges, for screens
    paper.png    a sheet of aged ward paper with fibres and foxing, for cards and records
    brush.png    a dry stroke of amber ink, laid behind whatever the player points at
    tape.png     a torn strip of masking tape, for names written on it in marker
    shade.png    a soft black fade, for the strip dialogue sits on at the foot of the screen

Each is drawn at twice its size and reduced, and the plates and paper are used as
nine-patches, so their worn edges stay crisp at any size.

    python tools/make_ui_textures.py
"""

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "ui"
rng = np.random.default_rng(7)


def noise(w, h, blur, seed):
    field = np.random.default_rng(seed).random((h, w)).astype(np.float32)
    img = Image.fromarray((field * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(img, np.float32) / 255
    return (a - a.mean()) / (a.std() + 1e-6)


def rough_mask(w, h, inset, radius, wobble, seed):
    """A rounded rectangle whose edge wanders a little, as worn or torn things do."""
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((inset, inset, w - inset, h - inset), radius, fill=255)
    m = np.asarray(mask.filter(ImageFilter.GaussianBlur(wobble)), np.float32) / 255
    m = m + noise(w, h, 2.5, seed) * .09 + noise(w, h, 9, seed + 1) * .06
    return np.clip((m - .5) * 9 + .5, 0, 1)


def save(arr, name, size):
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    img = img.resize(size, Image.LANCZOS)
    img.save(OUT / name)


def panel():
    w = h = 512
    base = np.array([16, 25, 25], np.float32)
    grain = noise(w, h, .7, 1)[..., None] * 2.2 + noise(w, h, 14, 2)[..., None] * 3.5
    brushed = noise(w, h, 0, 3)
    brushed = np.asarray(Image.fromarray(((brushed * 40) + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(0)).resize((w // 8, h), Image.BILINEAR).resize((w, h), Image.BILINEAR), np.float32)
    brushed = (brushed - 128) / 40
    rgb = base + grain + brushed[..., None] * 1.6
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    edge = np.minimum.reduce([xx, yy, w - 1 - xx, h - 1 - yy])
    # A lighter bevel just inside the edge, and paint worn back to bare steel at the rim.
    bevel = np.exp(-((edge - 9) ** 2) / 6) * 16
    wear = np.clip(1 - edge / 14, 0, 1) * np.clip(noise(w, h, 3, 4) * .8 + .3, 0, 1) * 30
    rgb = rgb + bevel[..., None] * np.array([.75, .9, .85]) + wear[..., None] * np.array([.8, .85, .8])
    # Scratches, mostly near the edges where hands hold it.
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    for _ in range(70):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        a = rng.uniform(0, math.pi)
        length = rng.uniform(6, 40)
        d.line((x, y, x + math.cos(a) * length, y + math.sin(a) * length), fill=int(rng.uniform(20, 70)), width=1)
    rgb = rgb + (np.asarray(img, np.float32) / 255 * 22)[..., None]
    alpha = rough_mask(w, h, 3, 22, 1.2, 5) * 252
    save(np.dstack([rgb, alpha]), "panel.png", (256, 256))


def paper():
    w = h = 512
    base = np.array([233, 224, 202], np.float32)
    fibre = noise(w, h, .6, 11)[..., None] * 4 + noise(w, h, 6, 12)[..., None] * 5 + noise(w, h, 30, 13)[..., None] * 6
    rgb = base + fibre
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    edge = np.minimum.reduce([xx, yy, w - 1 - xx, h - 1 - yy])
    rgb = rgb - (np.clip(1 - edge / 60, 0, 1) ** 2 * 26)[..., None] * np.array([.7, .8, 1.1])
    # Foxing: small brown spots where the damp got in.
    spots = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(spots)
    for _ in range(26):
        x, y, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(1.5, 6)
        d.ellipse((x - r, y - r, x + r, y + r), fill=int(rng.uniform(40, 110)))
    s = np.asarray(spots.filter(ImageFilter.GaussianBlur(2.5)), np.float32) / 255
    rgb = rgb - s[..., None] * np.array([18, 30, 46])
    alpha = rough_mask(w, h, 4, 6, 1.0, 14) * 255
    save(np.dstack([rgb, alpha]), "paper.png", (256, 256))


def brush():
    w, h = 1024, 160
    stroke = np.zeros((h, w), np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    t = xx / w
    centre = h * .5 + np.sin(t * 5.2) * 6
    thick = h * .47 * (1 - (2 * t - 1) ** 8) * (.9 + .1 * np.sin(t * 9))
    body = np.clip(1 - (np.abs(yy - centre) / np.maximum(thick, 1)) ** 3, 0, 1)
    # Bristles drag the ink into streaks, and the end of the stroke runs dry.
    streaks = noise(w, h, 0, 21)
    streaks = np.asarray(Image.fromarray(((streaks * 50) + 128).clip(0, 255).astype(np.uint8)).resize((w // 32, h), Image.BILINEAR).resize((w, h), Image.BICUBIC), np.float32)
    streaks = (streaks - 128) / 50
    dry = np.clip(1.25 - t * .9 + streaks * .35, 0, 1)
    stroke = np.clip(body * 2.2, 0, 1) * np.clip(.75 + streaks * .3, 0, 1) * dry
    stroke = np.clip((stroke - .2) * 1.6, 0, 1)
    rgb = np.ones((h, w, 3), np.float32) * np.array([227, 168, 95], np.float32)
    save(np.dstack([rgb, stroke * 105]), "brush.png", (512, 80))


def tape():
    w, h = 512, 96
    rgb = np.ones((h, w, 3), np.float32) * np.array([222, 205, 160], np.float32)
    rgb = rgb + noise(w, h, .8, 31)[..., None] * 4 + noise(w, h, 12, 32)[..., None] * 6
    mask = np.ones((h, w), np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # Torn ends, and the faint creases of tape pressed down by a thumb.
    for side in (0, 1):
        tear = 14 + noise(1, h, 0, 33 + side)[:, 0] * 5 + np.sin(np.arange(h) * .9) * 3
        edge = tear if side == 0 else w - tear
        mask = mask * (xx > edge[:, None] if side == 0 else xx < edge[:, None])
    mask = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8)), np.float32) / 255
    save(np.dstack([rgb, mask * 235]), "tape.png", (256, 48))


def shade():
    w, h = 16, 256
    t = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    alpha = np.clip(t, 0, 1) ** 1.6 * 245
    rgb = np.ones((h, w, 3), np.float32) * np.array([5, 9, 9], np.float32)
    save(np.dstack([rgb, alpha]), "shade.png", (w, h))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for draw in (panel, paper, brush, tape, shade):
        draw()
        print("drew", draw.__name__)
