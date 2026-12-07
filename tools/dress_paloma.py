"""Repaint Paloma's casual clothes as the ward's institutional issue.

Run from the repository root:
    python3 tools/dress_paloma.py

Reads the fitted Rocketbox body map (assets/models/paloma_ward08_body.jpg, extracted
from paloma.glb) and writes assets/models/paloma_ward_issue.jpg and a matching normal map. The UV islands are
fixed by the avatar, so garments are selected by their atlas rectangles and keep the
source fabric's folds as shading.
"""

import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SOURCE = pathlib.Path("assets/models/paloma_ward08_body.jpg")
TARGET = pathlib.Path("assets/models/paloma_ward_issue.jpg")
NORMAL_SOURCE = pathlib.Path("assets/models/paloma_ward08_body-normal.jpg")
NORMAL_TARGET = pathlib.Path("assets/models/paloma_ward_issue_normal.jpg")
FONT = pathlib.Path("assets/fonts/IBMPlexMono-Regular.ttf")
RNG = np.random.default_rng(404)


def noise(size: int, cells: int) -> np.ndarray:
    grid = RNG.random((cells, cells))
    img = Image.fromarray(np.uint8(grid * 255)).resize((size, size), Image.BICUBIC)
    return np.asarray(img, float) / 255


def fbm(size: int) -> np.ndarray:
    total = sum(noise(size, 4 * 2**o) * 0.5**o for o in range(6))
    return (total - total.min()) / (total.max() - total.min())


def region(n: int, x0: float, x1: float, y0: float, y1: float) -> np.ndarray:
    mask = np.zeros((n, n), bool)
    mask[int(y0 * n) : int(y1 * n), int(x0 * n) : int(x1 * n)] = True
    return mask


def main() -> None:
    src = Image.open(SOURCE).convert("RGB")
    n = src.width
    rgb = np.asarray(src, float) / 255
    # Lift the source's printed ward number so the new pocket can carry it.
    lifted = src.convert("L")
    box = (int(0.515 * n), int(0.495 * n), int(0.575 * n), int(0.535 * n))
    lifted.paste(lifted.crop((box[0], box[1] - (box[3] - box[1]), box[2], box[1])), box[:2])
    luma = np.asarray(lifted.filter(ImageFilter.GaussianBlur(1.6)), float) / 255
    grime = fbm(n)
    hsv = np.asarray(src.convert("HSV"), float)
    skin = (hsv[..., 0] < 30) & (hsv[..., 1] > 70) & (hsv[..., 2] > 120)

    # Ward tunic: unbleached cotton gone grey at the seams.
    tunic = region(n, 0.34, 0.665, 0.0, 0.765)
    folds = luma / max(luma[tunic].mean(), 1e-3)
    cloth = np.array([0.63, 0.625, 0.58]) * np.clip(0.5 + 0.55 * folds, 0.2, 1.35)[..., None]
    cloth *= (0.86 + 0.18 * grime)[..., None]
    rgb[tunic] = cloth[tunic]

    # Drawstring trousers in the same issue, a shade darker; the belt becomes waistband.
    legs = (region(n, 0.0, 0.335, 0.565, 1.0) | region(n, 0.665, 1.0, 0.565, 1.0)) & ~skin
    # Broad folds only: the denim's pockets, rivets and belt loops dissolve into plain cotton.
    broad = np.asarray(src.convert("L").filter(ImageFilter.GaussianBlur(n * 0.007)), float) / 255
    folds = broad / max(broad[legs].mean(), 1e-3)
    weave = noise(n, 900) * 0.06
    fabric = np.array([0.44, 0.435, 0.405]) * np.clip(0.55 + 0.45 * folds + weave, 0.2, 1.4)[..., None]
    hem = np.clip((np.linspace(0, 1, n)[:, None] - 0.93) / 0.07, 0, 1)
    fabric *= (0.84 + 0.2 * grime - 0.25 * hem * grime)[..., None]
    rgb[legs] = fabric[legs]

    # The watch becomes surgical tape over a cannula site.
    for box in [region(n, 0.345, 0.66, 0.775, 0.855), region(n, 0.925, 0.975, 0.31, 0.48)]:
        tape = np.array([0.83, 0.81, 0.74]) * (0.8 + 0.25 * grime)[..., None]
        rgb[box] = tape[box]

    # What is left of the old slippers above the shoe line reads as charcoal knit socks.
    knit = noise(n, 700) * 0.12
    for box in [region(n, 0.165, 0.335, 0.11, 0.285), region(n, 0.665, 0.835, 0.11, 0.285)]:
        sock = box & ~skin
        folds = luma / max(luma[sock].mean(), 1e-3)
        wool = np.array([0.13, 0.13, 0.14]) * np.clip(0.75 + 0.25 * folds + knit, 0.4, 1.3)[..., None]
        rgb[sock] = wool[sock]

    out = Image.fromarray(np.uint8(np.clip(rgb, 0, 1) * 255))
    pen = ImageDraw.Draw(out, "RGBA")
    font = ImageFont.truetype(str(FONT), int(0.018 * n))
    # Stencilled ward number on the chest and a dried fleck of someone else's blood at the hem.
    # Patch pocket with the ward number, a buttoned placket and the trouser drawstring.
    pen.rectangle((0.515 * n, 0.49 * n, 0.585 * n, 0.555 * n), outline=(96, 98, 90, 150), width=max(2, n // 700))
    pen.text((0.523 * n, 0.5 * n), "W–04", font=font, fill=(58, 66, 64, 190))
    pen.line((0.5 * n, 0.47 * n, 0.5 * n, 0.53 * n), fill=(110, 110, 100, 140), width=max(2, n // 600))
    for k in range(3):
        y = (0.48 + 0.022 * k) * n
        pen.ellipse((0.495 * n, y, 0.505 * n, y + 0.01 * n), fill=(196, 192, 176, 230), outline=(90, 90, 82, 200))
    for x in (0.05, 0.28, 0.72, 0.95):
        pen.line((x * n, 0.585 * n, x * n, 0.99 * n), fill=(38, 42, 44, 70), width=max(2, n // 900))
    for side in (0.17, 0.83):
        pen.line((side * n, 0.595 * n, (side + 0.006) * n, 0.66 * n), fill=(205, 200, 184, 220), width=max(3, n // 400))
    for _ in range(14):
        cx = n * RNG.normal(0.6, 0.02)
        cy = n * RNG.normal(0.7, 0.025)
        r = RNG.uniform(1.5, 6) * n / 2048
        pen.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(70, 16, 14, 200))
    out = out.filter(ImageFilter.UnsharpMask(1.2, 40, 2))
    out.save(TARGET, quality=90)
    # Flatten the denim's stitched pockets and seams out of the trousers' normal map.
    normal = Image.open(NORMAL_SOURCE).convert("RGB")
    smooth = normal.filter(ImageFilter.GaussianBlur(n * 0.006))
    mask = Image.fromarray(np.uint8(legs * 255)).filter(ImageFilter.GaussianBlur(4))
    normal.paste(smooth, mask=mask)
    normal.save(NORMAL_TARGET, quality=92)


if __name__ == "__main__":
    main()
