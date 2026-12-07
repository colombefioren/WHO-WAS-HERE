"""Generate the ward's projected decals: dried blood, water and structural damage.

Run from the repository root:
    python3 tools/make_decals.py

Each decal is an RGBA albedo PNG (alpha is the projection mask) and an ORM PNG
(red occlusion, green roughness, blue metallic) for Godot's Decal node.
"""

import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = pathlib.Path("assets/art/decals")
RNG = np.random.default_rng(1947)


def fbm(size: int, octaves: int = 6, base: int = 4) -> np.ndarray:
    """Fractal value noise in [0, 1]."""
    total = np.zeros((size, size))
    amp = 1.0
    norm = 0.0
    for o in range(octaves):
        cells = base * 2**o
        grid = RNG.random((cells + 1, cells + 1))
        img = Image.fromarray(np.uint8(grid * 255)).resize((size, size), Image.BICUBIC)
        total += np.asarray(img, float) / 255 * amp
        norm += amp
        amp *= 0.5
    total /= norm
    return (total - total.min()) / (total.max() - total.min())


def coords(size: int):
    y, x = np.mgrid[0:size, 0:size] / (size - 1) * 2 - 1
    return x, y


def save(name: str, rgb, alpha, rough, metal=0.0) -> None:
    alpha = np.clip(alpha, 0, 1)
    rgba = np.dstack([np.clip(rgb, 0, 1), alpha])
    Image.fromarray(np.uint8(rgba * 255)).save(OUT / f"{name}.png")
    rough = np.clip(rough, 0, 1)
    orm = np.dstack([np.ones_like(rough), rough, np.full_like(rough, metal)])
    Image.fromarray(np.uint8(orm * 255)).save(OUT / f"{name}_orm.png")


def blood_colour(depth, grain):
    """Dried blood: almost black-brown where thick, rust-red where it thins."""
    thick = np.array([0.075, 0.014, 0.012])
    thin = np.array([0.27, 0.06, 0.04])
    t = np.clip(depth, 0, 1)[..., None]
    rgb = thin * (1 - t) + thick * t
    return rgb * (0.82 + 0.3 * grain[..., None])


def pool() -> None:
    n = 1024
    x, y = coords(n)
    warp = fbm(n, 5, 3)
    r = np.sqrt((x * 1.08) ** 2 + (y * 1.35) ** 2) + (warp - 0.5) * 0.55
    body = np.clip((0.62 - r) / 0.03, 0, 1)
    # Satellite drops and a run along the floor's fall.
    drops = np.zeros((n, n))
    img = Image.new("L", (n, n))
    pen = ImageDraw.Draw(img)
    for _ in range(26):
        a = RNG.uniform(0, 2 * np.pi)
        d = RNG.uniform(0.62, 0.92)
        cx, cy = (np.cos(a) * d * 0.9 + 1) * n / 2, (np.sin(a) * d * 0.75 + 1) * n / 2
        s = RNG.uniform(3, 14)
        pen.ellipse((cx - s, cy - s, cx + s, cy + s), fill=255)
    drops = np.asarray(img.filter(ImageFilter.GaussianBlur(1.2)), float) / 255
    alpha = np.maximum(body, drops)
    depth = np.clip((0.55 - r) / 0.45, 0, 1) * 0.9 + 0.1
    rim = np.exp(-(((r - 0.6) / 0.025) ** 2)) * 0.6
    grain = fbm(n, 6, 16)
    rgb = blood_colour(np.clip(depth + rim, 0, 1), grain)
    rough = 0.28 + 0.45 * (1 - depth) + 0.15 * grain
    save("blood_pool", rgb, alpha * 0.97, rough)


def soak() -> None:
    """Blood that wicked into cloth: redder than a pool, with a feathered, tide-marked edge."""
    n = 512
    x, y = coords(n)
    warp = fbm(n, 5, 4)
    r = np.sqrt((x * 1.1) ** 2 + (y * 1.25) ** 2) + (warp - 0.5) * 0.7
    body = np.clip((0.66 - r) / 0.18, 0, 1)
    tide = np.exp(-(((r - 0.6) / 0.03) ** 2)) * 0.5
    weave = fbm(n, 3, 64)
    alpha = np.clip(body * (0.75 + 0.35 * weave) + tide, 0, 1)
    depth = np.clip((0.5 - r) / 0.5, 0, 1)
    rgb = np.array([0.42, 0.07, 0.05]) * (1 - depth[..., None]) + np.array([0.2, 0.03, 0.025]) * depth[..., None]
    rgb = rgb * (0.85 + 0.25 * weave[..., None])
    save("blood_soak", rgb, alpha * 0.92, 0.75 + 0.15 * weave)


def drag() -> None:
    w, h = 512, 2048
    img = Image.new("L", (w, h))
    pen = ImageDraw.Draw(img)
    # Two smeared tracks where a body was pulled, breaking up as the blood ran out.
    for lane, width in [(0.3, 120), (0.66, 140), (0.48, 70)]:
        pts = []
        for i in range(60):
            t = i / 59
            pts.append(((lane + 0.05 * np.sin(t * 7 + lane * 9)) * w, t * h))
        pen.line(pts, fill=255, width=width)
    track = np.asarray(img.filter(ImageFilter.GaussianBlur(6)), float) / 255
    yy = np.linspace(0, 1, h)[:, None]
    streak = fbm(2048, 6, 6)[:h, :w]
    lines = np.asarray(Image.fromarray(np.uint8(fbm(2048, 4, 2)[:, :512] * 255)).resize((w, h)).filter(ImageFilter.BoxBlur(0)), float) / 255
    fade = np.clip(1.15 - yy * 1.1, 0, 1)
    alpha = np.clip(track * (0.55 + streak) * fade * 1.9 - 0.2, 0, 1)
    alpha *= 0.75 + 0.25 * lines
    rgb = blood_colour(np.clip(alpha * 0.9, 0, 1) * 0.7, streak)
    save("blood_drag", rgb, alpha * 0.9, 0.55 + 0.3 * (1 - alpha))


def spatter() -> None:
    n = 1024
    img = Image.new("L", (n, n))
    pen = ImageDraw.Draw(img)
    for _ in range(7):
        cx, cy, s = n * RNG.uniform(0.44, 0.54), n * RNG.uniform(0.45, 0.53), RNG.uniform(14, 40)
        pen.ellipse((cx - s, cy - s * 0.8, cx + s, cy + s * 0.8), fill=255)
    for _ in range(140):
        a = RNG.normal(-0.35, 0.8)
        d = abs(RNG.normal(0, 0.28)) + 0.1
        cx = n / 2 + np.cos(a) * d * n * 0.8
        cy = n / 2 + np.sin(a) * d * n * 0.55
        s = RNG.uniform(1.5, 10) * (1.2 - d)
        pen.ellipse((cx - s, cy - s, cx + s, cy + s), fill=255)
        tail = s * RNG.uniform(2, 5)
        pen.line((cx, cy, cx + np.cos(a) * tail, cy + np.sin(a) * tail), fill=255, width=max(1, int(s * 0.6)))
    # Runs where it dripped down the wall.
    for _ in range(9):
        cx = n * RNG.uniform(0.38, 0.6)
        top = n * RNG.uniform(0.5, 0.6)
        pen.line((cx, top, cx + RNG.uniform(-4, 4), top + RNG.uniform(120, 380)), fill=255, width=int(RNG.uniform(3, 8)))
    alpha = np.asarray(img.filter(ImageFilter.GaussianBlur(1.0)), float) / 255
    grain = fbm(n, 6, 12)
    save("blood_spatter", blood_colour(alpha * 0.8, grain), alpha * 0.95, 0.45 + 0.2 * grain)


def handprint() -> None:
    n = 512
    img = Image.new("L", (n, n))
    pen = ImageDraw.Draw(img)
    pen.rounded_rectangle((180, 220, 340, 380), radius=55, fill=255)
    fingers = [(196, 120, 17, 105), (240, 92, 18, 132), (284, 100, 18, 122), (326, 132, 15, 95)]
    for fx, fy, r, length in fingers:
        pen.line(((fx, fy), (fx + 4, fy + length)), fill=255, width=r * 2)
        pen.ellipse((fx - r, fy - r, fx + r, fy + r), fill=255)
    # The thumb splays from the lower palm.
    pen.line(((188, 330), (118, 262)), fill=255, width=36)
    pen.ellipse((100, 244, 136, 280), fill=255)
    # The hand slid down as its owner fell.
    smear = img.copy()
    for k in range(1, 9):
        img.paste(255, mask=smear.transform(smear.size, Image.AFFINE, (1, 0, 0, 0, 1, -k * 7)).point(lambda v: int(v * (1 - k / 10) * 0.6)))
    alpha = np.asarray(img.filter(ImageFilter.GaussianBlur(2)), float) / 255
    grain = fbm(n, 6, 10)
    alpha *= np.clip(0.6 + grain * 0.7, 0, 1)
    save("blood_hand", blood_colour(alpha * 0.6, grain), alpha * 0.95, 0.6)


def puddle() -> None:
    n = 1024
    x, y = coords(n)
    shape = fbm(n, 5, 2)
    r = np.sqrt(x**2 + (y * 1.2) ** 2) - (shape - 0.5) * 0.9
    alpha = np.clip((0.55 - r) / 0.08, 0, 1)
    rgb = np.dstack([np.full_like(x, 0.06), np.full_like(x, 0.07), np.full_like(x, 0.07)])
    save("puddle", rgb, alpha * 0.55, 0.04 + 0.06 * fbm(n, 4, 8))


def water_streaks() -> None:
    w, h = 1024, 1024
    cols = fbm(1024, 5, 8)[0]
    yy = np.linspace(0, 1, h)[:, None]
    lengths = 0.25 + 0.75 * cols[None, :]
    streak = np.clip((lengths - yy) / 0.25, 0, 1) * np.clip((cols[None, :] - 0.35) * 2.5, 0, 1)
    mottled = fbm(1024, 6, 6)
    alpha = np.clip(streak * (0.4 + mottled * 0.8) + np.clip(0.18 - yy, 0, 1) * 2 * mottled, 0, 1)
    rgb = np.dstack([0.24 + 0.08 * mottled, 0.2 + 0.05 * mottled, 0.13 + 0.03 * mottled])
    save("water_stain", rgb, alpha * 0.75, 0.55 + 0.3 * mottled)


def cracks() -> None:
    n = 1024
    img = Image.new("L", (n, n))
    pen = ImageDraw.Draw(img)

    def branch(x, y, angle, length, width, depth):
        for _ in range(int(length)):
            angle += RNG.normal(0, 0.28)
            nx, ny = x + np.cos(angle) * 9, y + np.sin(angle) * 9
            pen.line((x, y, nx, ny), fill=255, width=max(1, int(width)))
            x, y = nx, ny
            width *= 0.985
            if depth < 3 and RNG.random() < 0.06:
                branch(x, y, angle + RNG.choice([-0.9, 0.9]), length * 0.45, width * 0.7, depth + 1)

    for a in np.linspace(0, 2 * np.pi, 6, endpoint=False):
        branch(n / 2, n / 2, a + RNG.normal(0, 0.3), 42, 5, 0)
    alpha = np.asarray(img.filter(ImageFilter.GaussianBlur(0.8)), float) / 255
    halo = np.asarray(img.filter(ImageFilter.GaussianBlur(9)), float) / 255
    rgb = np.dstack([0.05 + 0.25 * halo] * 3)
    save("crack", rgb * np.array([1, 0.97, 0.92]), np.maximum(alpha, halo * 0.35), 0.9)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pool()
    drag()
    spatter()
    handprint()
    puddle()
    water_streaks()
    cracks()
    soak()


if __name__ == "__main__":
    main()
