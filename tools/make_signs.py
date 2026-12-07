"""Generate the ward's signage: worn enamel plates and stencilled wall markings.

Run from the repository root:
    python3 tools/make_signs.py

Enamel plates are written to assets/art/signs/<id>.png (RGBA, rounded corners in alpha)
with a matching <id>_rough.png roughness map. Stencils are decal textures:
assets/art/signs/<id>.png (paint in alpha) and <id>_orm.png for Godot's Decal node.
All wear (chipped enamel, rust bleeding from screws, grime, flaking paint, drips) is
procedural, so the signs read as thirty years on a damp coast rather than as labels.
"""

import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = pathlib.Path("assets/art/signs")
FONTS = pathlib.Path("assets/fonts")
PLATE_FONT = FONTS / "BarlowCondensed-SemiBold.ttf"
STENCIL_FONT = FONTS / "AllertaStencil-Regular.ttf"
RNG = np.random.default_rng(1961)

# id: (small line, main line, style)
PLATES = {
    "door_ward_door": ("WARD 04", "OBSERVATION RELEASE", "enamel"),
    "door_relay_door": ("SERVICE ACCESS", "COASTAL RELAY", "enamel"),
    "door_gallery_door": ("KEEP CLEAR", "WALKING GALLERY", "enamel"),
    "door_archive_door": ("STAFF ONLY", "ACCESSION ARCHIVE", "enamel"),
    "door_glass_door": ("STAFF ONLY", "SPECIMEN HOUSE", "enamel"),
    "distribution": ("BACKUP SUPPLY · 3 A", "DISTRIBUTION", "enamel"),
    "way_residence": ("", "RESIDENCE", "way_left"),
    "way_records": ("", "RECORDS", "way_right"),
    "hazard_voltage": ("DANGER", "HIGH VOLTAGE", "hazard"),
}
# id: (large line, small line)
STENCILS = {
    "stencil_observation": ("04", "OBSERVATION"),
    "stencil_residence": ("06", "RESIDENCE"),
    "stencil_records": ("02", "RECORDS"),
    "stencil_archive": ("ACCESSION", "ECHO"),
}


def fbm(h: int, w: int, base: int = 4, octaves: int = 6) -> np.ndarray:
    total = np.zeros((h, w))
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        cells = base * 2**o
        grid = RNG.random((max(2, cells * h // max(h, w)) + 1, max(2, cells * w // max(h, w)) + 1))
        img = Image.fromarray(np.uint8(grid * 255)).resize((w, h), Image.BICUBIC)
        total += np.asarray(img, float) / 255 * amp
        norm += amp
        amp *= 0.5
    total /= norm
    return (total - total.min()) / (total.max() - total.min() + 1e-9)


def mask_of(img: Image.Image) -> np.ndarray:
    return np.asarray(img, float) / 255


def text_width(font: ImageFont.FreeTypeFont, text: str, spacing: float) -> float:
    return sum(font.getlength(c) for c in text) + spacing * max(0, len(text) - 1)


def spaced_text(pen: ImageDraw.ImageDraw, centre_x: float, top: float, text: str, font, spacing: float, fill) -> None:
    x = centre_x - text_width(font, text, spacing) / 2
    for c in text:
        pen.text((x, top), c, font=font, fill=fill)
        x += font.getlength(c) + spacing


def rounded_alpha(h: int, w: int, radius: int) -> np.ndarray:
    img = Image.new("L", (w, h))
    ImageDraw.Draw(img).rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
    return mask_of(img.filter(ImageFilter.GaussianBlur(0.7)))


def chips(h: int, w: int, count: int, edge_bias: float, size: tuple[float, float]) -> np.ndarray:
    """Irregular flakes where the enamel has broken away, mostly near the edges."""
    img = Image.new("L", (w, h))
    pen = ImageDraw.Draw(img)
    for _ in range(count):
        if RNG.random() < edge_bias:
            side = RNG.integers(4)
            x = RNG.uniform(0, w) if side < 2 else (RNG.uniform(0, 24) if side == 2 else w - RNG.uniform(0, 24))
            y = RNG.uniform(0, h) if side >= 2 else (RNG.uniform(0, 20) if side == 0 else h - RNG.uniform(0, 20))
        else:
            x, y = RNG.uniform(0, w), RNG.uniform(0, h)
        r = RNG.uniform(*size)
        pts = []
        for k in range(9):
            a = k / 9 * 2 * np.pi
            rr = r * RNG.uniform(0.45, 1.15)
            pts.append((x + np.cos(a) * rr, y + np.sin(a) * rr * RNG.uniform(0.6, 1.0)))
        pen.polygon(pts, fill=255)
    return mask_of(img.filter(ImageFilter.GaussianBlur(0.8)))


def bleed(h: int, w: int, sources: list[tuple[float, float]], length: tuple[float, float]) -> np.ndarray:
    """Rust washed down the plate from screws and chips by years of condensation."""
    out = np.zeros((h, w))
    yy = np.arange(h)[:, None]
    xx = np.arange(w)[None, :]
    for sx, sy in sources:
        run = RNG.uniform(*length)
        width = RNG.uniform(3, 9)
        wobble = 2.5 * np.sin((yy - sy) / RNG.uniform(9, 20))
        across = np.exp(-(((xx - sx - wobble) / width) ** 2))
        down = np.clip(1 - (yy - sy) / run, 0, 1) * (yy >= sy)
        out = np.maximum(out, across * down**1.6)
    return out


def plate(id_: str, small: str, main: str, style: str) -> None:
    h = 300
    big = ImageFont.truetype(str(PLATE_FONT), 132)
    little = ImageFont.truetype(str(PLATE_FONT), 44)
    arrow_w = 190 if style.startswith("way") else 0
    w = int(max(text_width(big, main, 10), text_width(little, small, 9)) + 150 + arrow_w)
    if style == "hazard":
        w = int(text_width(big, main, 8) + 150)
    w = (w + 15) // 16 * 16
    if style == "enamel":
        ground, ink = np.array([222, 215, 192]), (30, 37, 35)
    elif style == "hazard":
        ground, ink = np.array([226, 222, 206]), (24, 24, 22)
    else:
        ground, ink = np.array([34, 70, 58]), (226, 224, 210)

    face = Image.new("RGB", (w, h), tuple(int(c) for c in ground))
    pen = ImageDraw.Draw(face)
    pen.rounded_rectangle((15, 15, w - 16, h - 16), radius=16, outline=ink, width=6)
    if style == "hazard":
        pen.rectangle((22, 22, w - 23, 112), fill=(22, 22, 20))
        pen.rounded_rectangle((w / 2 - 170, 34, w / 2 + 170, 100), radius=32, fill=(178, 32, 28))
        spaced_text(pen, w / 2, 37, small, ImageFont.truetype(str(PLATE_FONT), 56), 10, (240, 236, 226))
        spaced_text(pen, w / 2, 128, main, big, 8, ink)
    elif style.startswith("way"):
        left = style == "way_left"
        ax = 60 + 75 if left else w - 135
        tip = -1 if left else 1
        pts = [(ax + tip * 70, 150), (ax, 95), (ax, 128), (ax - tip * 68, 128), (ax - tip * 68, 172), (ax, 172), (ax, 205)]
        pen.polygon(pts, fill=ink)
        cx = (w + (arrow_w if left else -arrow_w)) / 2
        spaced_text(pen, cx, 72, main, big, 10, ink)
    else:
        spaced_text(pen, w / 2, 34, small, little, 9, ink)
        pen.line((60, 96, w - 60, 96), fill=ink, width=3)
        spaced_text(pen, w / 2, 104, main, big, 10, ink)

    rgb = np.asarray(face, float)
    grime = fbm(h, w, 3)
    fine = fbm(h, w, 24, 4)
    # Ink fades unevenly and enamel yellows toward the bottom where damp collects.
    ink_mask = np.abs(rgb - ground).sum(-1) > 60
    rgb[ink_mask] = rgb[ink_mask] + (ground - rgb[ink_mask]) * (0.08 + 0.22 * grime[ink_mask])[:, None]
    yellow = np.array([0.96, 0.92, 0.80])
    bottom = np.linspace(0, 1, h)[:, None]
    rgb *= (1 - 0.22 * grime[..., None] * (0.4 + 0.6 * bottom[..., None])) * (yellow + (1 - yellow) * (1 - 0.6 * grime[..., None]))
    rgb *= (0.94 + 0.08 * fine)[..., None]

    screws = [(30, 30), (w - 31, 30), (30, h - 31), (w - 31, h - 31)]
    flake = chips(h, w, int(w / 150), 0.9, (4, 13))
    rust_ring = np.clip(np.asarray(Image.fromarray(np.uint8(flake * 255)).filter(ImageFilter.GaussianBlur(4)), float) / 255 * 1.6 - flake, 0, 1)
    sources = list(screws) + [(RNG.uniform(40, w - 40), RNG.uniform(h * 0.6, h - 20)) for _ in range(2)]
    runs = bleed(h, w, sources, (40, 170)) * (0.45 + 0.55 * fine)
    rust = np.array([112, 58, 30])
    steel = np.array([78, 66, 54])
    rgb = rgb * (1 - runs[..., None] * 0.7) + rust * runs[..., None] * 0.7
    rgb = rgb * (1 - rust_ring[..., None] * 0.8) + rust * rust_ring[..., None] * 0.8
    rgb = rgb * (1 - flake[..., None]) + (steel * (0.8 + 0.4 * fine[..., None])) * flake[..., None]

    face = Image.fromarray(np.uint8(np.clip(rgb, 0, 255)))
    pen = ImageDraw.Draw(face)
    for sx, sy in screws:
        pen.ellipse((sx - 10, sy - 10, sx + 10, sy + 10), fill=(58, 54, 48), outline=(120, 112, 98))
        pen.line((sx - 7, sy - 2, sx + 7, sy + 2), fill=(26, 24, 22), width=3)
    alpha = rounded_alpha(h, w, 26)
    rgba = np.dstack([np.asarray(face, float), alpha * 255])
    Image.fromarray(np.uint8(rgba)).save(OUT / f"{id_}.png")
    rough = 0.30 + 0.25 * grime + 0.5 * np.maximum(flake, runs * 0.8) + 0.1 * fine
    Image.fromarray(np.uint8(np.clip(rough, 0, 1) * 255)).save(OUT / f"{id_}_rough.png")


def stencil(id_: str, large: str, small: str) -> None:
    w, h = 1600, 800
    big = ImageFont.truetype(str(STENCIL_FONT), 400 if len(large) <= 3 else 210)
    little = ImageFont.truetype(str(STENCIL_FONT), 110)
    paint = Image.new("L", (w, h))
    pen = ImageDraw.Draw(paint)
    spacing = 30
    top = 40 if len(large) <= 3 else 150
    spaced_text(pen, w / 2, top, large, big, spacing, 255)
    spaced_text(pen, w / 2, 540, small, little, 22, 255)
    # Slight misregistration of the stencil board between letters.
    sharp = mask_of(paint)
    over = mask_of(paint.filter(ImageFilter.GaussianBlur(7))) * 0.22
    # Paint that ran before it dried.
    drips = Image.new("L", (w, h))
    dpen = ImageDraw.Draw(drips)
    cols = np.nonzero(sharp.max(0) > 0.5)[0]
    for _ in range(7):
        x = int(RNG.choice(cols))
        ys = np.nonzero(sharp[:, x] > 0.5)[0]
        y0 = int(ys.max())
        run = RNG.uniform(18, 80)
        dpen.line((x, y0, x + RNG.uniform(-2, 2), y0 + run), fill=200, width=int(RNG.uniform(4, 8)))
        dpen.ellipse((x - 5, y0 + run - 5, x + 5, y0 + run + 5), fill=200)
    drip = mask_of(drips.filter(ImageFilter.GaussianBlur(1.2)))
    body = np.maximum(sharp, drip * 0.85)
    # Flaking: fine pits everywhere, large bare patches where the wall stayed wet.
    pits = fbm(h, w, 48, 3)
    patches = fbm(h, w, 5, 5)
    wear = np.clip((pits - 0.16) * 5, 0, 1) * np.clip((patches - 0.04) * 5, 0, 1)
    alpha = np.clip(body * wear * (0.7 + 0.25 * patches) + over * wear, 0, 1)
    colour = np.array([214, 208, 186]) * (0.86 + 0.14 * patches)[..., None]
    rgba = np.dstack([colour, alpha * 255])
    Image.fromarray(np.uint8(np.clip(rgba, 0, 255))).save(OUT / f"{id_}.png")
    orm = np.dstack([np.full((h, w), 255.0), np.full((h, w), 200.0), np.zeros((h, w))])
    Image.fromarray(np.uint8(orm)).save(OUT / f"{id_}_orm.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for id_, (small, main_line, style) in PLATES.items():
        plate(id_, small, main_line, style)
    for id_, (large, small) in STENCILS.items():
        stencil(id_, large, small)


if __name__ == "__main__":
    main()
