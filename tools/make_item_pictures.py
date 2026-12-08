"""Draw the pictures of the objects Paloma can carry, for her notebook and the screen's carried tray.

Each object is painted at 1024 pixels with an ink outline, simple shading and a soft shadow,
then centred and saved at 256 pixels in assets/art/items. Run from the repository root.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path("assets/art/items")
FONTS = Path("assets/fonts")
S = 1024
SIZE = 256
INK = (22, 25, 24)
Y, X = np.mgrid[0:S, 0:S].astype(np.float32)

STEEL = [(0, (88, 95, 97)), (.28, (210, 216, 215)), (.42, (240, 243, 241)), (.62, (146, 154, 154)), (1, (74, 80, 82))]
BRASS = [(0, (104, 72, 26)), (.3, (214, 172, 86)), (.45, (244, 210, 132)), (.7, (156, 112, 42)), (1, (90, 60, 20))]
COPPER = [(0, (104, 56, 28)), (.3, (214, 142, 76)), (.45, (242, 186, 118)), (.7, (146, 80, 38)), (1, (84, 44, 20))]
RED = [(0, (88, 18, 15)), (.3, (190, 46, 36)), (.42, (222, 88, 72)), (.62, (154, 30, 24)), (1, (72, 12, 10))]
RUBBER = [(0, (16, 17, 17)), (.3, (66, 69, 68)), (.45, (90, 94, 92)), (.62, (34, 36, 36)), (1, (10, 11, 11))]
OLIVE = [(0, (24, 28, 27)), (.18, (66, 74, 70)), (.32, (86, 94, 90)), (.55, (44, 50, 48)), (1, (18, 21, 20))]
CREAM = [(0, (172, 168, 156)), (.3, (244, 241, 232)), (.7, (222, 217, 204)), (1, (156, 151, 140))]
CERAMIC = [(0, (168, 166, 158)), (.28, (236, 235, 229)), (.42, (252, 252, 248)), (.7, (212, 210, 202)), (1, (150, 148, 140))]
GREEN = [(0, (16, 38, 28)), (.3, (50, 104, 78)), (.45, (68, 128, 96)), (.65, (28, 68, 48)), (1, (10, 28, 20))]
KRAFT = [(0, (214, 182, 134)), (.6, (190, 156, 110)), (1, (150, 118, 80))]


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / name), size)


def drawn(paint) -> Image.Image:
    mask = Image.new("L", (S, S), 0)
    paint(ImageDraw.Draw(mask))
    return mask


def poly(points) -> Image.Image:
    return drawn(lambda d: d.polygon([tuple(p) for p in points], fill=255))


def ellipse(box) -> Image.Image:
    return drawn(lambda d: d.ellipse(box, fill=255))


def rounded(box, radius) -> Image.Image:
    return drawn(lambda d: d.rounded_rectangle(box, radius, fill=255))


def line(points, width, caps=True) -> Image.Image:
    def paint(d):
        d.line([tuple(p) for p in points], fill=255, width=width, joint="curve")
        if caps:
            for x, y in (points[0], points[-1]):
                d.ellipse((x - width / 2, y - width / 2, x + width / 2, y + width / 2), fill=255)
    return drawn(paint)


def arr(mask: Image.Image) -> np.ndarray:
    return np.asarray(mask, dtype=np.float32) / 255


def back(a: np.ndarray) -> Image.Image:
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L")


def union(*masks) -> Image.Image:
    return back(np.maximum.reduce([arr(m) for m in masks]))


def minus(a: Image.Image, b: Image.Image) -> Image.Image:
    return back(arr(a) - arr(b))


def within(a: Image.Image, b: Image.Image) -> Image.Image:
    return back(np.minimum(arr(a), arr(b)))


def grow(mask: Image.Image, r: int) -> Image.Image:
    """The mask widened by r pixels in every direction."""
    a = arr(mask)
    out = a.copy()
    for k in range(1, r + 1):
        out = np.maximum(out, np.roll(a, k, 1))
        out = np.maximum(out, np.roll(a, -k, 1))
    a = out.copy()
    for k in range(1, r + 1):
        out = np.maximum(out, np.roll(a, k, 0))
        out = np.maximum(out, np.roll(a, -k, 0))
    return back(out)


def ramp(t: np.ndarray, stops) -> np.ndarray:
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,), np.float32)
    for c in range(3):
        out[..., c] = np.interp(t, [s[0] for s in stops], [s[1][c] for s in stops])
    return out


def linear(mask: Image.Image, stops, angle: float) -> Image.Image:
    """Colours a mask with a gradient across it. Angle 0 runs left to right, 90 top to bottom."""
    a = arr(mask)
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    proj = X * c + Y * s
    inside = proj[a > 0]
    low, high = (inside.min(), inside.max()) if inside.size else (0, 1)
    rgb = ramp((proj - low) / max(high - low, 1), stops)
    return Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA")


def radial(mask: Image.Image, stops, centre, radius: float) -> Image.Image:
    a = arr(mask)
    t = np.hypot(X - centre[0], Y - centre[1]) / radius
    return Image.fromarray(np.dstack([ramp(t, stops), a * 255]).astype(np.uint8), "RGBA")


def flat(mask: Image.Image, colour, alpha=1.) -> Image.Image:
    a = arr(mask) * alpha
    rgb = np.empty((S, S, 3), np.float32)
    rgb[...] = colour
    return Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA")


class Picture:
    def __init__(self):
        self.im = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    def part(self, mask, paint, ink=8):
        """Lays one shaded part over the picture, with an ink outline around it."""
        if ink:
            self.im.alpha_composite(flat(grow(mask, ink), INK))
        self.im.alpha_composite(paint)

    def light(self, shape, clip, colour=(255, 255, 255), alpha=.4, blur=10):
        """A soft highlight or shade, kept inside the part it falls on."""
        soft = shape.filter(ImageFilter.GaussianBlur(blur))
        self.im.alpha_composite(flat(within(soft, clip), colour, alpha))

    def text(self, xy, words, face, fill, anchor="la"):
        ImageDraw.Draw(self.im).text(xy, words, font=face, fill=fill, anchor=anchor)

    def turned(self, angle, centre=None):
        self.im = self.im.rotate(angle, Image.BICUBIC, center=centre)
        return self

    def merge(self, other: "Picture"):
        self.im.alpha_composite(other.im)


def finish(picture: Picture, name: str, sheet: list):
    """Centres the object, adds its shadow and saves it small."""
    im = picture.im
    box = im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
    im = im.crop(box)
    scale = min(860 / im.width, 820 / im.height)
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    at = ((S - im.width) // 2, (S - im.height) // 2 - 14)
    shadow = Image.new("L", (S, S), 0)
    shadow.paste(im.getchannel("A"), (at[0] + 16, at[1] + 26))
    shadow = shadow.filter(ImageFilter.GaussianBlur(16))
    canvas.alpha_composite(flat(shadow, (0, 0, 0), .5))
    canvas.alpha_composite(im, at)
    small = canvas.resize((SIZE, SIZE), Image.LANCZOS)
    small.save(OUT / f"{name}.png", optimize=True)
    sheet.append((name, small))


def spoon() -> Picture:
    p = Picture()
    handle = union(
        poly([(600, 488), (520, 500), (420, 501), (300, 489), (210, 480), (210, 544), (300, 535), (420, 523), (520, 524), (600, 536)]),
        ellipse((126, 470, 262, 554)),
    )
    bowl = ellipse((560, 400, 884, 624))
    whole = union(handle, bowl)
    p.part(whole, linear(whole, STEEL, 90))
    inner = ellipse((592, 426, 858, 600))
    p.im.alpha_composite(linear(inner, [(0, (64, 70, 72)), (.45, (140, 148, 148)), (.8, (226, 231, 229)), (1, (176, 182, 182))], 100))
    p.light(ellipse((744, 536, 834, 584)), inner, alpha=.85, blur=9)
    p.light(line([(230, 496), (420, 505), (560, 500)], 10), handle, alpha=.7, blur=4)
    return p.turned(32)


def walkie() -> Picture:
    p = Picture()
    antenna = rounded((574, 96, 626, 360), 26)
    p.part(antenna, linear(antenna, RUBBER, 0))
    tip = ellipse((564, 76, 636, 136))
    p.part(tip, linear(tip, RUBBER, 0))
    knob = rounded((420, 250, 492, 330), 12)
    p.part(knob, linear(knob, RUBBER, 0))
    led = ellipse((516, 270, 548, 302))
    p.part(led, radial(led, [(0, (255, 140, 120)), (.6, (200, 40, 30)), (1, (110, 16, 12))], (526, 280), 26), 5)
    ptt = rounded((332, 420, 376, 610), 16)
    p.part(ptt, linear(ptt, RUBBER, 0))
    body = rounded((360, 300, 680, 900), 50)
    p.part(body, linear(body, OLIVE, 0))
    for y in range(378, 580, 30):
        slot = rounded((412, y, 628, y + 15), 7)
        p.im.alpha_composite(flat(slot, (10, 12, 12), .95))
        p.im.alpha_composite(flat(rounded((416, y + 16, 624, y + 19), 2), (120, 130, 126), .35))
    screen = rounded((414, 610, 626, 694), 12)
    p.part(screen, linear(screen, [(0, (34, 58, 50)), (1, (12, 24, 20))], 90), 5)
    p.text((520, 652), "CH 2", font("IBMPlexMono-Regular.ttf", 50), (128, 214, 158), "mm")
    for x in (430, 500, 570):
        key = rounded((x, 730, x + 50, 770), 10)
        p.part(key, linear(key, RUBBER, 90), 4)
    p.light(rounded((388, 330, 418, 870), 14), body, alpha=.22, blur=8)
    return p.turned(-8)


def torch(lit: bool) -> Picture:
    p = Picture()
    if lit:
        beam = poly([(818, 404), (1010, 300), (1010, 724), (818, 620)])
        fade = linear(beam, [(0, (255, 236, 170)), (1, (255, 236, 170))], 0)
        a = arr(beam) * np.clip(1 - (X - 818) / 192, 0, 1) * .6
        fade.putalpha(back(a))
        p.im.alpha_composite(fade)
    loop = drawn(lambda d: d.ellipse((96, 470, 172, 554), outline=255, width=12))
    p.part(loop, flat(loop, (40, 40, 38)), 4)
    tail = rounded((150, 454, 232, 570), 24)
    p.part(tail, linear(tail, RUBBER, 90))
    switch = rounded((404, 414, 484, 456), 14)
    p.part(switch, linear(switch, [(0, (120, 40, 20)), (.4, (196, 84, 42)), (1, (96, 30, 14))], 90))
    barrel = rounded((200, 444, 642, 580), 30)
    p.part(barrel, linear(barrel, RUBBER, 90))
    for x in range(262, 600, 24):
        p.im.alpha_composite(flat(within(drawn(lambda d, x=x: d.rectangle((x, 440, x + 9, 584), fill=255)), barrel), (8, 8, 8), .55))
    head = poly([(630, 444), (760, 390), (760, 634), (630, 580)])
    p.part(head, linear(head, RUBBER, 90))
    bezel = rounded((750, 378, 808, 646), 14)
    p.part(bezel, linear(bezel, STEEL, 90))
    lens = ellipse((786, 392, 832, 632))
    if lit:
        p.part(lens, radial(lens, [(0, (255, 255, 240)), (.7, (255, 232, 160)), (1, (240, 196, 110))], (812, 512), 120), 5)
        glow = ellipse((740, 330, 900, 694)).filter(ImageFilter.GaussianBlur(30))
        p.im.alpha_composite(flat(glow, (255, 226, 150), .45))
    else:
        p.part(lens, linear(lens, [(0, (120, 128, 128)), (.5, (58, 64, 64)), (1, (34, 38, 38))], 90), 5)
    p.light(line([(230, 470), (620, 470)], 12), barrel, alpha=.25, blur=5)
    return p.turned(28)


def extinguisher() -> Picture:
    p = Picture()
    body = union(rounded((396, 340, 624, 906), 54), ellipse((396, 284, 624, 420)))
    p.part(body, linear(body, RED, 0))
    band = within(drawn(lambda d: d.rectangle((380, 540, 640, 720), fill=255)), body)
    p.im.alpha_composite(linear(band, CREAM, 0))
    p.text((510, 552), "FIRE", font("BarlowCondensed-SemiBold.ttf", 76), (122, 24, 20), "ma")
    for y in (650, 672, 694):
        p.im.alpha_composite(flat(drawn(lambda d, y=y: d.rectangle((438, y, 582, y + 8), fill=255)), (70, 64, 58), .7))
    p.im.alpha_composite(flat(within(drawn(lambda d: d.rectangle((380, 862, 640, 910), fill=255)), body), (40, 6, 5), .45))
    p.light(rounded((438, 330, 470, 884), 14), body, alpha=.35, blur=9)
    neck = rounded((468, 238, 552, 304), 8)
    p.part(neck, linear(neck, BRASS, 0))
    lever = poly([(462, 236), (632, 196), (638, 214), (470, 258)])
    p.part(lever, linear(lever, RUBBER, 90))
    handle = poly([(454, 268), (612, 252), (614, 272), (458, 290)])
    p.part(handle, linear(handle, RUBBER, 90))
    gauge = ellipse((540, 286, 600, 346))
    p.part(gauge, flat(gauge, (236, 232, 220)), 5)
    p.im.alpha_composite(flat(drawn(lambda d: d.arc((548, 294, 592, 338), 200, 260, fill=255, width=7)), (190, 40, 30)))
    p.im.alpha_composite(flat(drawn(lambda d: d.arc((548, 294, 592, 338), 280, 340, fill=255, width=7)), (60, 150, 80)))
    p.im.alpha_composite(flat(line([(570, 316), (551, 323)], 5), INK))
    hose = line([(470, 262), (408, 284), (352, 330), (324, 420), (318, 580), (328, 700)], 30)
    p.part(hose, linear(hose, RUBBER, 0), 6)
    nozzle = rounded((304, 690, 352, 800), 12)
    p.part(nozzle, linear(nozzle, RUBBER, 0), 6)
    return p.turned(-6)


def crowbar() -> Picture:
    p = Picture()
    a, b = np.array([230., 830.]), np.array([640., 330.])
    d = (b - a) / np.linalg.norm(b - a)
    n = np.array([-d[1], d[0]])
    c = b + n * 96
    start = math.atan2(b[1] - c[1], b[0] - c[0])
    angle = math.radians(-20)
    bent = np.array([d[0] * math.cos(angle) - d[1] * math.sin(angle), d[0] * math.sin(angle) + d[1] * math.cos(angle)])
    path = [a - bent * 90] + [a + (b - a) * t for t in np.linspace(0, 1, 12)]
    path += [c + 96 * np.array([math.cos(start - k), math.sin(start - k)]) for k in np.linspace(0, math.radians(205), 26)[1:]]
    path = [tuple(q) for q in path]

    def offset(points, by):
        out = []
        for i, q in enumerate(points):
            prev, nxt = np.array(points[max(i - 1, 0)]), np.array(points[min(i + 1, len(points) - 1)])
            t = (nxt - prev) / max(np.linalg.norm(nxt - prev), 1e-6)
            out.append(tuple(np.array(q) + np.array([t[1], -t[0]]) * by))
        return out

    whole = line(path, 54)
    tips = union(line(path[:3], 56), line(path[-7:], 56))
    paint = flat(minus(whole, tips), (176, 46, 32))
    paint.alpha_composite(flat(within(tips, whole), (150, 156, 156)))
    p.part(whole, paint)
    p.light(line(offset(path, 12), 9), whole, alpha=.55, blur=3)
    p.light(line(offset(path, -13), 13), whole, (0, 0, 0), .45, 4)
    return p


def batteries() -> Picture:
    p = Picture()
    for cx, top, angle in ((420, 300, 4), (612, 336, -9)):
        cell = Picture()
        nub = rounded((cx - 32, top, cx + 32, top + 44), 8)
        cell.part(nub, linear(nub, STEEL, 0), 6)
        body = rounded((cx - 96, top + 32, cx + 96, top + 432), 24)
        cell.part(body, linear(body, GREEN, 0))
        cap = within(drawn(lambda d: d.rectangle((cx - 120, top + 20, cx + 120, top + 116), fill=255)), body)
        cell.im.alpha_composite(linear(cap, COPPER, 0))
        cell.text((cx, top + 128), "+", font("BarlowCondensed-SemiBold.ttf", 70), (30, 20, 12), "ma")
        cell.text((cx, top + 270), "1.5 V", font("BarlowCondensed-SemiBold.ttf", 56), (226, 220, 196), "mm")
        base = within(drawn(lambda d: d.rectangle((cx - 120, top + 404, cx + 120, top + 440), fill=255)), body)
        cell.im.alpha_composite(linear(base, STEEL, 0))
        cell.light(rounded((cx - 66, top + 130, cx - 46, top + 400), 10), body, alpha=.3, blur=6)
        p.merge(cell.turned(angle, (cx, top + 230)))
    return p


def card() -> Picture:
    p = Picture()
    for x in (436, 588):
        strap = poly([(x - 24, 40), (x + 24, 40), (512 + (x - 512) * .22 + 22, 334), (512 + (x - 512) * .22 - 22, 334)])
        p.part(strap, linear(strap, [(0, (96, 26, 22)), (.4, (150, 44, 36)), (1, (88, 22, 18))], 0), 6)
    face = rounded((298, 350, 726, 642), 26)
    p.part(face, linear(face, CREAM, 70))
    header = within(drawn(lambda d: d.rectangle((280, 340, 740, 424), fill=255)), face)
    p.im.alpha_composite(linear(header, [(0, (44, 82, 84)), (1, (22, 48, 50))], 90))
    p.text((322, 400), "ECHO", font("IBMPlexMono-Regular.ttf", 30), (222, 232, 224), "ls")
    p.text((702, 400), "INSTITUTE", font("IBMPlexMono-Regular.ttf", 30), (222, 232, 224), "rs")
    photo = drawn(lambda d: d.rectangle((328, 448, 452, 600), fill=255))
    p.part(photo, linear(photo, [(0, (146, 158, 164)), (1, (100, 112, 118))], 90), 4)
    figure = within(union(ellipse((362, 470, 418, 532)), ellipse((334, 528, 446, 650))), photo)
    p.im.alpha_composite(flat(figure, (58, 66, 72)))
    p.text((476, 452), "DR S. OKAFOR", font("BarlowCondensed-SemiBold.ttf", 52), (30, 36, 36))
    p.text((478, 514), "ARCHIVE /", font("IBMPlexMono-Regular.ttf", 23), (66, 72, 72))
    p.text((478, 542), "LISTENING ROOM", font("IBMPlexMono-Regular.ttf", 23), (66, 72, 72))
    rng = np.random.default_rng(6)
    x = 478
    while x < 700:
        w = int(rng.integers(3, 10))
        ImageDraw.Draw(p.im).rectangle((x, 580, x + w, 620), fill=(34, 36, 36))
        x += w + int(rng.integers(3, 9))
    clip = rounded((488, 300, 536, 376), 10)
    p.part(clip, linear(clip, STEEL, 0), 6)
    return p.turned(-9)


def keys() -> Picture:
    p = Picture()
    centre, radius = (512, 300), 111
    for spot, number in ((122, "02"), (102, "04"), (80, "07"), (58, "11")):
        key = Picture()
        pivot = (centre[0] + radius * math.cos(math.radians(spot)), centre[1] + radius * math.sin(math.radians(spot)))
        cx, top = pivot[0], pivot[1] - 39
        bow = minus(ellipse((cx - 72, top - 2, cx + 72, top + 132)), ellipse((cx - 24, top + 16, cx + 24, top + 62)))
        blade = union(
            rounded((cx - 24, top + 118, cx + 24, top + 470), 8),
            drawn(lambda d: d.rectangle((cx - 34, top + 124, cx + 34, top + 152), fill=255)),
            *[drawn(lambda d, y=y, w=w: d.rectangle((cx + 20, y, cx + 20 + w, y + 24), fill=255)) for y, w in ((300, 22), (340, 14), (372, 26), (414, 16))],
        )
        whole = union(bow, blade)
        key.part(whole, linear(whole, BRASS, 0), 7)
        key.text((cx, top + 98), number, font("IBMPlexMono-Regular.ttf", 34), (92, 62, 20), "mm")
        key.light(rounded((cx - 14, top + 160, cx - 6, top + 450), 4), blade, alpha=.5, blur=3)
        p.merge(key.turned(90 - spot, pivot))
    outer, inner = radius + 12, radius - 12
    ring = minus(
        ellipse((centre[0] - outer, centre[1] - outer, centre[0] + outer, centre[1] + outer)),
        ellipse((centre[0] - inner, centre[1] - inner, centre[0] + inner, centre[1] + inner)),
    )
    p.part(ring, linear(ring, STEEL, 45), 6)
    return p


def reel() -> Picture:
    p = Picture()
    box = Picture()
    lid = rounded((150, 130, 690, 670), 10)
    box.part(lid, linear(lid, KRAFT, 60))
    box.im.alpha_composite(flat(drawn(lambda d: d.rectangle((176, 156, 664, 644), outline=255, width=6)), (120, 90, 56), .8))
    pencil = font("IMFellEnglish-Italic.ttf", 72)
    grease = (150, 40, 32)
    box.text((206, 176), "Mara V. 06", pencil, grease)
    arrow = [(214, 304), (282, 304)]
    ImageDraw.Draw(box.im).line(arrow, fill=grease, width=8)
    ImageDraw.Draw(box.im).polygon([(296, 304), (270, 288), (270, 320)], fill=grease)
    box.text((306, 262), "Paloma 04", pencil, grease)
    p.merge(box.turned(7, (420, 400)))
    c = (640, 660)
    flange = ellipse((c[0] - 262, c[1] - 262, c[0] + 262, c[1] + 262))
    p.part(flange, linear(flange, [(0, (128, 136, 140)), (.5, (72, 78, 82)), (1, (40, 44, 46))], 45))
    for k in range(3):
        mid = math.radians(90 + k * 120)
        arc = np.linspace(mid - .62, mid + .62, 24)
        outer = [(c[0] + 222 * math.cos(t), c[1] + 222 * math.sin(t)) for t in arc]
        inner = [(c[0] + 104 * math.cos(t), c[1] + 104 * math.sin(t)) for t in arc[::-1]]
        window = poly(outer + inner)
        p.im.alpha_composite(flat(window, (24, 24, 24)))
        pack = within(window, ellipse((c[0] - 196, c[1] - 196, c[0] + 196, c[1] + 196)))
        p.im.alpha_composite(radial(pack, [(0, (112, 74, 48)), (.7, (84, 52, 32)), (1, (60, 36, 22))], c, 196))
    hub = ellipse((c[0] - 84, c[1] - 84, c[0] + 84, c[1] + 84))
    p.part(hub, linear(hub, [(0, (214, 218, 216)), (.5, (176, 180, 178)), (1, (120, 124, 122))], 45), 6)
    hole = ellipse((c[0] - 28, c[1] - 28, c[0] + 28, c[1] + 28))
    p.part(hole, flat(hole, (18, 18, 18)), 0)
    p.light(drawn(lambda d: d.arc((c[0] - 246, c[1] - 246, c[0] + 246, c[1] + 246), 190, 260, fill=255, width=16)), flange, alpha=.4, blur=5)
    return p


def fuse() -> Picture:
    p = Picture()
    body = rounded((330, 440, 702, 584), 26)
    p.part(body, linear(body, CERAMIC, 90))
    p.text((470, 512), "3 A", font("BarlowCondensed-SemiBold.ttf", 70), (64, 64, 60), "mm")
    p.text((600, 512), "250 V", font("IBMPlexMono-Regular.ttf", 28), (98, 98, 92), "mm")
    for x0 in (262, 680):
        cap = rounded((x0, 426, x0 + 90, 598), 12)
        p.part(cap, linear(cap, STEEL, 90))
        for dx in (26, 52):
            p.im.alpha_composite(flat(drawn(lambda d, x=x0 + dx: d.rectangle((x, 428, x + 5, 596), fill=255)), (60, 64, 64), .7))
    return p.turned(25)


PICTURES = {
    "spoon": spoon,
    "radio": walkie,
    "dead_torch": lambda: torch(False),
    "torch": lambda: torch(True),
    "extinguisher": extinguisher,
    "crowbar": crowbar,
    "batteries": batteries,
    "card": card,
    "keys": keys,
    "tape_reel": reel,
    "fuse": fuse,
}


def main(sheet_path: str = ""):
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = []
    for name, draw in PICTURES.items():
        finish(draw(), name, sheet)
    if sheet_path:
        board = Image.new("RGB", (SIZE * 4, SIZE * 3), (215, 210, 189))
        dark = Image.new("RGB", (SIZE * 4, SIZE * 3), (20, 26, 26))
        for i, (_, im) in enumerate(sheet):
            at = ((i % 4) * SIZE, (i // 4) * SIZE)
            board.paste(im, at, im)
            dark.paste(im, at, im)
        both = Image.new("RGB", (SIZE * 8, SIZE * 3))
        both.paste(board, (0, 0))
        both.paste(dark, (SIZE * 4, 0))
        both.save(sheet_path)


if __name__ == "__main__":
    import sys
    main(sys.argv[1] if len(sys.argv) > 1 else "")
