"""Draws the crayon pictures pinned above the beds in Residence.

Mara drew the people she knew on the ward, and herself; Inez drew herself with a fern.
The same pictures serve as portraits in Paloma's notebook. Each is drawn at twice its
final size with wobbling wax strokes whose paper grain shows through, then reduced.

    python tools/make_childrens_drawings.py [contact-sheet.png]
"""

import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1200, 900
OUT = Path(__file__).resolve().parent.parent / "assets" / "art" / "drawings"

# Crayon colours, as wax looks on cream paper.
BLACK = (40, 36, 40)
BROWN = (120, 72, 40)
DARK_HAIR = (52, 34, 28)
GREY = (128, 128, 132)
BLUE = (52, 96, 176)
SKY = (98, 160, 214)
RED = (206, 52, 44)
PINK = (232, 128, 140)
GREEN = (60, 150, 70)
DARK_GREEN = (34, 104, 52)
YELLOW = (240, 196, 40)
ORANGE = (226, 118, 40)
SKIN = (238, 178, 140)
CARAMEL = (196, 132, 92)
DARK_SKIN = (120, 78, 52)
PURPLE = (118, 70, 150)
WHITE_WAX = (250, 250, 246)

# Capital letters as strokes in a unit box, y downwards, for writing names in crayon.
LETTERS = {
    "A": [[(0, 1), (.5, 0), (1, 1)], [(.22, .58), (.78, .58)]],
    "D": [[(0, 0), (0, 1)], [(0, 0), (.5, .02), (.9, .3), (.92, .68), (.5, .98), (0, 1)]],
    "E": [[(.9, 0), (0, 0), (0, 1), (.9, 1)], [(0, .5), (.7, .5)]],
    "I": [[(.5, 0), (.5, 1)], [(.2, 0), (.8, 0)], [(.2, 1), (.8, 1)]],
    "J": [[(.2, 0), (.95, 0)], [(.65, 0), (.65, .78), (.5, .98), (.22, .96), (.05, .76)]],
    "L": [[(0, 0), (0, 1), (.85, 1)]],
    "M": [[(0, 1), (0, 0), (.5, .62), (1, 0), (1, 1)]],
    "N": [[(0, 1), (0, 0), (1, 1), (1, 0)]],
    "O": "ring",
    "P": [[(0, 1), (0, 0), (.7, 0), (.95, .16), (.95, .36), (.7, .52), (0, .52)]],
    "R": [[(0, 1), (0, 0), (.7, 0), (.95, .16), (.95, .36), (.7, .52), (0, .52)], [(.38, .52), (.95, 1)]],
    "S": [[(.92, .1), (.62, 0), (.28, 0), (.06, .18), (.14, .42), (.5, .52), (.86, .62), (.96, .82), (.74, 1), (.34, 1), (.04, .88)]],
    "T": [[(0, 0), (1, 0)], [(.5, 0), (.5, 1)]],
    "U": [[(0, 0), (0, .74), (.2, 1), (.8, 1), (1, .74), (1, 0)]],
    "Z": [[(0, 0), (1, 0), (0, 1), (1, 1)]],
    ".": "dot",
}


def ring(cx, cy, rx, ry, start=0., end=360., n=72, wobble=0., rng=None):
    pts = []
    for i in range(n + 1):
        a = math.radians(start + (end - start) * i / n)
        k = 1 + (rng.uniform(-wobble, wobble) if rng else 0)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return pts


def paper_grain(seed):
    """Paper tooth: where it is high the wax sticks, where it is low the paper shows."""
    noise = np.random.default_rng(seed).random((H, W)).astype(np.float32)
    fine = np.array(Image.fromarray((noise * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8)), np.float32) / 255
    coarse = np.array(Image.fromarray((noise * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3.)), np.float32) / 255
    tooth = (fine - .5) * 3.2 + (coarse - .5) * 4. + .78
    return np.clip(tooth, 0, 1)


class Drawing:
    def __init__(self, seed, paper=(239, 231, 211), neat=False):
        self.rng = random.Random(seed)
        self.neat = neat
        self.grain = paper_grain(seed)
        self.strokes = []
        base = np.ones((H, W, 3), np.float32) * np.array(paper, np.float32)
        fibre = np.random.default_rng(seed + 1).normal(0, 3.2, (H, W, 1)).astype(np.float32)
        yy, xx = np.mgrid[0:H, 0:W]
        shade = 1 - .07 * (((xx - W / 2) / W) ** 2 + ((yy - H / 2) / H) ** 2) * 4
        self.paper = np.clip(base * shade[..., None] + fibre, 0, 255)

    def wobble(self, pts, amount):
        """Densifies a path and lets a child's hand drift along it."""
        dense = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            steps = max(2, int(math.hypot(x1 - x0, y1 - y0) / 4))
            for i in range(steps):
                t = i / steps
                dense.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
        dense.append(pts[-1])
        if amount <= 0 or len(dense) < 3:
            return dense
        knots = max(3, len(dense) // 12)
        drift_x = np.interp(np.linspace(0, knots - 1, len(dense)), range(knots), [self.rng.uniform(-amount, amount) for _ in range(knots)])
        drift_y = np.interp(np.linspace(0, knots - 1, len(dense)), range(knots), [self.rng.uniform(-amount, amount) for _ in range(knots)])
        return [(x + dx, y + dy) for (x, y), dx, dy in zip(dense, drift_x, drift_y)]

    def line(self, pts, color, width=10, wobble=None, pressure=.92):
        wobble = (1.2 if self.neat else 3.) if wobble is None else wobble
        path = self.wobble(pts, wobble)
        mask = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(mask)
        d.line(path, fill=255, width=width, joint="curve")
        r = width / 2
        for x, y in (path[0], path[-1]):
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        self.strokes.append((mask, color, pressure))

    def shape(self, pts, color, width=10, closed=True):
        self.line(pts + ([pts[0]] if closed else []), color, width)

    def circle(self, cx, cy, rx, ry=None, color=BLACK, width=10):
        self.line(ring(cx, cy, rx, ry or rx, -90, 280 + self.rng.uniform(5, 30), wobble=.03, rng=self.rng), color, width)

    def dot(self, x, y, r, color=BLACK):
        self.line(ring(x, y, r * .55, r * .55, 0, 720, 30), color, int(r * 1.3), wobble=0)

    def scribble(self, polygon, color, spacing=13, angle=None, width=8, pressure=.82):
        """Fills an area the way children colour in: quick zigzags that stray past the edge."""
        angle = self.rng.uniform(-.5, .5) + (.7 if angle is None else angle)
        region = Image.new("L", (W, H), 0)
        ImageDraw.Draw(region).polygon(polygon, fill=255)
        region = region.filter(ImageFilter.MaxFilter(9))
        xs = [p[0] for p in polygon]
        ys = [p[1] for p in polygon]
        cx, cy = sum(xs) / len(xs), sum(ys) / len(ys)
        reach = max(max(xs) - min(xs), max(ys) - min(ys))
        ux, uy = math.cos(angle), math.sin(angle)
        vx, vy = -uy, ux
        zig = []
        k = -reach
        flip = 1
        while k < reach:
            zig.append((cx + vx * k + ux * reach * flip, cy + vy * k + uy * reach * flip))
            k += spacing
            flip = -flip
        mask = Image.new("L", (W, H), 0)
        ImageDraw.Draw(mask).line(self.wobble(zig, 2.), fill=255, width=width, joint="curve")
        mask = Image.fromarray(np.minimum(np.array(mask), np.array(region)))
        self.strokes.append((mask, color, pressure))

    def write(self, words, x, y, size, color, width=11):
        """Prints a word in capitals, letter by letter, each a little crooked."""
        for ch in words:
            if ch == " ":
                x += size * .55
                continue
            glyph = LETTERS[ch]
            s = size * self.rng.uniform(.9, 1.1)
            tilt = self.rng.uniform(-.12, .12) * (.4 if self.neat else 1)
            top = y + self.rng.uniform(-size * .08, size * .08) * (.4 if self.neat else 1)
            wide = .45 if ch in "I." else (.85 if ch in "MW" else .7)
            if glyph == "ring":
                self.line(ring(x + s * .35, top + s * .5, s * .36, s * .5, -90, 285, wobble=.04, rng=self.rng), color, width)
            elif glyph == "dot":
                self.dot(x + s * .1, top + s * .95, width * .7, color)
            else:
                for part in glyph:
                    pts = []
                    for u, v in part:
                        px = u * s * wide
                        py = v * s
                        pts.append((x + px * math.cos(tilt) - (py - s / 2) * math.sin(tilt), top + s / 2 + px * math.sin(tilt) + (py - s / 2) * math.cos(tilt)))
                    self.line(pts, color, width, wobble=1.2)
            x += s * wide + size * .28

    def render(self, path):
        img = self.paper.copy()
        for mask, color, pressure in self.strokes:
            a = np.array(mask, np.float32) / 255
            shift = (self.rng.randrange(0, H), self.rng.randrange(0, W))
            tooth = np.roll(self.grain, shift, axis=(0, 1))
            a = a * (tooth * .85 + .15) * pressure
            wax = np.array(color, np.float32)
            img = img * (1 - a[..., None]) + wax * a[..., None]
        out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
        out = out.resize((W // 2, H // 2), Image.LANCZOS)
        out.save(path)
        return out


# Parts of a child's figure, shared by the pictures.

def figure(d, cx, top, scale, skin, dress, dress_shape="triangle", smile=True, arms="down", legs=BLACK):
    head_r = 58 * scale
    hy = top + head_r
    d.scribble(ring(cx, hy, head_r * .92, head_r * .92, 0, 360, 24), skin, spacing=10, width=7, pressure=.55)
    d.circle(cx, hy, head_r, color=BLACK, width=int(9 * scale + 2))
    d.dot(cx - head_r * .36, hy - head_r * .1, 7 * scale)
    d.dot(cx + head_r * .36, hy - head_r * .1, 7 * scale)
    if smile:
        d.line(ring(cx, hy + head_r * .18, head_r * .42, head_r * .3, 20, 160, 20), RED, int(7 * scale + 2))
    else:
        d.line([(cx - head_r * .3, hy + head_r * .42), (cx + head_r * .3, hy + head_r * .4)], BLACK, int(7 * scale + 2))
    neck = hy + head_r
    body_top = neck + 6 * scale
    body_h = 210 * scale
    if dress_shape == "triangle":
        body = [(cx, body_top), (cx + 105 * scale, body_top + body_h), (cx - 105 * scale, body_top + body_h)]
    else:
        body = [(cx - 70 * scale, body_top), (cx + 70 * scale, body_top), (cx + 78 * scale, body_top + body_h), (cx - 78 * scale, body_top + body_h)]
    d.scribble(body, dress, spacing=12 * scale + 4, width=int(8 * scale + 2))
    d.shape(body, dress, width=int(9 * scale + 2))
    shoulder = body_top + 40 * scale
    hands = []
    for side in (-1, 1):
        sx = cx + side * (40 if dress_shape == "triangle" else 68) * scale
        if arms == "down":
            hand = (cx + side * 150 * scale, shoulder + 120 * scale)
        elif arms == "up":
            hand = (cx + side * 150 * scale, shoulder - 70 * scale)
        else:
            hand = (cx + side * 170 * scale, shoulder + 30 * scale)
        d.line([(sx, shoulder), hand], BLACK, int(8 * scale + 2))
        d.circle(hand[0], hand[1], 15 * scale, color=BLACK, width=int(7 * scale + 2))
        hands.append(hand)
    foot_y = body_top + body_h + 120 * scale
    for side in (-1, 1):
        lx = cx + side * 42 * scale
        d.line([(lx, body_top + body_h), (lx, foot_y)], legs, int(9 * scale + 2))
        d.line([(lx, foot_y), (lx + side * 34 * scale, foot_y)], legs, int(10 * scale + 2))
    return {"head": (cx, hy, head_r), "hands": hands, "feet": foot_y}


def grass(d, y, color=GREEN):
    pts = []
    x = 20
    while x < W - 20:
        pts += [(x, y + d.rng.uniform(-6, 6)), (x + 14, y - 34 + d.rng.uniform(-10, 10))]
        x += 30
    d.line(pts, color, 9)


def sun(d, x, y, r=60):
    d.scribble(ring(x, y, r, r, 0, 360, 30), YELLOW, spacing=12, width=9)
    d.circle(x, y, r, color=ORANGE, width=10)
    for i in range(9):
        a = math.radians(i * 40 + d.rng.uniform(-8, 8))
        d.line([(x + math.cos(a) * (r + 18), y + math.sin(a) * (r + 18)), (x + math.cos(a) * (r + 62), y + math.sin(a) * (r + 62))], ORANGE, 9)


def note(d, x, y, color=PURPLE):
    d.dot(x, y, 14, color)
    d.line([(x + 12, y), (x + 12, y - 62), (x + 40, y - 48)], color, 8)


def june():
    d = Drawing(11)
    sun(d, 1060, 330, 52)
    grass(d, 840)
    f = figure(d, 600, 210, 1.15, SKIN, BLUE, "triangle", arms="out")
    cx, hy, r = f["head"]
    # Grey hair in a bun, and her nurse's cap with its cross.
    d.scribble(ring(cx, hy - r * .55, r * 1.05, r * .55, 180, 360, 20) + [(cx + r, hy - r * .3), (cx - r, hy - r * .3)], GREY, spacing=9, width=7)
    d.circle(cx, hy - r * 1.35, r * .38, color=GREY, width=11)
    d.shape([(cx - r * .8, hy - r * .95), (cx + r * .8, hy - r * .95), (cx + r * .55, hy - r * 1.55), (cx - r * .55, hy - r * 1.55)], BLACK, 8)
    d.line([(cx, hy - r * 1.42), (cx, hy - r * 1.08)], RED, 10)
    d.line([(cx - r * .17, hy - r * 1.25), (cx + r * .17, hy - r * 1.25)], RED, 10)
    # Her apron, and the cup of cocoa she brings round at night.
    d.shape([(cx - 45, hy + r + 70), (cx + 45, hy + r + 70), (cx + 60, hy + r + 230), (cx - 60, hy + r + 230)], WHITE_WAX, 12)
    hx, hy2 = f["hands"][1]
    d.shape([(hx + 10, hy2 - 30), (hx + 66, hy2 - 30), (hx + 60, hy2 + 30), (hx + 16, hy2 + 30)], BROWN, 9)
    for k in range(3):
        d.line([(hx + 24 + k * 14, hy2 - 44), (hx + 18 + k * 14, hy2 - 90), (hx + 28 + k * 14, hy2 - 120)], GREY, 6)
    d.write("NURSE JUNE", 110, 60, 84, RED)
    d.write("M.", 1050, 790, 54, BLACK, 9)
    return d


def tom():
    d = Drawing(12)
    sun(d, 120, 140)
    grass(d, 840)
    f = figure(d, 560, 260, 1.3, CARAMEL, GREEN, "box", arms="up")
    cx, hy, r = f["head"]
    d.scribble(ring(cx, hy - r * .5, r * 1.02, r * .55, 180, 360, 20) + [(cx + r, hy - r * .35), (cx - r, hy - r * .35)], BROWN, spacing=9, width=8)
    # A little one riding on his back, arms round his neck.
    kx, ky = cx + 120, hy - 70
    d.scribble(ring(kx, ky, 40, 40, 0, 360, 20), SKIN, spacing=9, width=6, pressure=.55)
    d.circle(kx, ky, 44, color=BLACK, width=9)
    d.dot(kx - 15, ky - 4, 6)
    d.dot(kx + 15, ky - 4, 6)
    d.line(ring(kx, ky + 8, 18, 12, 20, 160, 12), RED, 7)
    d.scribble(ring(kx, ky - 30, 44, 22, 180, 360, 12) + [(kx + 44, ky - 22), (kx - 44, ky - 22)], YELLOW, spacing=8, width=6)
    d.line([(kx - 30, ky + 40), (cx + 30, hy + r + 40)], BLACK, 9)
    d.line([(kx + 30, ky + 40), (kx + 70, ky + 120)], BLACK, 9)
    d.write("TOM", 760, 70, 110, BLUE)
    d.write("M.", 1050, 790, 54, BLACK, 9)
    return d


def paloma():
    d = Drawing(13)
    grass(d, 840)
    f = figure(d, 470, 150, 1.2, CARAMEL, WHITE_WAX, "triangle", arms="out")
    cx, hy, r = f["head"]
    # Long dark hair, down past her shoulders.
    for k in range(-5, 6):
        x0 = cx + k * r * .18
        d.line([(x0, hy - r * 1.02), (cx + k * r * .26 + (r * 1.05 if k > 0 else -r * 1.05 if k < 0 else 0) * .9, hy + r * 1.9)], DARK_HAIR, 9)
    d.scribble(ring(cx, hy - r * .55, r * 1.04, r * .52, 180, 360, 20) + [(cx + r, hy - r * .3), (cx - r, hy - r * .3)], DARK_HAIR, spacing=8, width=8)
    d.shape([(cx - 105, hy + r + 6 + 210), (cx + 105, hy + r + 6 + 210), (cx, hy + r + 6)], GREY, 9)
    # Mara beside her, holding her hand, headphones on.
    m = figure(d, 830, 420, .72, SKIN, ORANGE, "triangle", arms="out")
    mx, my, mr = m["head"]
    for k in range(7):
        d.circle(mx - mr + k * mr * .33, my - mr * .8, mr * .2, color=BROWN, width=7)
    d.line(ring(mx, my, mr * 1.15, mr * 1.15, 200, 340, 20), BLACK, 9)
    d.dot(mx - mr * 1.1, my, 16)
    d.dot(mx + mr * 1.1, my, 16)
    d.line([f["hands"][1], m["hands"][0]], BLACK, 9)
    # A heart between them.
    hx, hy3 = 690, 250
    heart = [(hx, hy3 + 50)] + ring(hx - 26, hy3, 28, 28, 140, 360, 14) + ring(hx + 26, hy3, 28, 28, 180, 400, 14) + [(hx, hy3 + 50)]
    d.scribble(heart, RED, spacing=8, width=6)
    d.line(heart, RED, 8)
    d.write("PALOMA", 90, 50, 96, PURPLE)
    d.write("M.", 1050, 790, 54, BLACK, 9)
    return d


def mara():
    d = Drawing(14)
    # The sea under her, the thing she likes to tape.
    for k in range(3):
        y = 780 + k * 34
        d.line([(20 + i * 40, y + (14 if i % 2 else -14)) for i in range(30)], SKY if k % 2 else BLUE, 9)
    f = figure(d, 520, 210, 1.1, SKIN, ORANGE, "triangle", arms="out")
    cx, hy, r = f["head"]
    for k in range(8):
        d.circle(cx - r * 1.02 + k * r * .29, hy - r * .82 + (k % 2) * 8, r * .22, color=BROWN, width=8)
    d.line(ring(cx, hy, r * 1.18, r * 1.18, 195, 345, 24), BLACK, 11)
    for side in (-1, 1):
        d.scribble(ring(cx + side * r * 1.12, hy, 22, 34, 0, 360, 16), BLACK, spacing=7, width=6)
    # Her tape player, in her hand, with its two reels.
    hx, hy2 = f["hands"][1]
    box = [(hx - 10, hy2 - 50), (hx + 120, hy2 - 50), (hx + 120, hy2 + 30), (hx - 10, hy2 + 30)]
    d.scribble(box, GREY, spacing=9, width=6)
    d.shape(box, BLACK, 9)
    d.circle(hx + 28, hy2 - 10, 18, color=BLACK, width=7)
    d.circle(hx + 82, hy2 - 10, 18, color=BLACK, width=7)
    note(d, 860, 260)
    note(d, 960, 360, BLUE)
    note(d, 200, 330)
    d.write("ME", 130, 60, 110, ORANGE)
    d.write("M.", 1050, 720, 54, BLACK, 9)
    return d


def inez():
    d = Drawing(15, paper=(241, 236, 222), neat=True)
    grass(d, 846, DARK_GREEN)
    f = figure(d, 420, 200, 1.1, DARK_SKIN, PURPLE, "triangle", arms="out")
    cx, hy, r = f["head"]
    d.scribble(ring(cx, hy - r * .55, r * 1.04, r * .52, 180, 360, 20) + [(cx + r, hy - r * .3), (cx - r, hy - r * .3)], BLACK, spacing=7, width=7)
    for side in (-1, 1):
        bx = cx + side * r * 1.05
        d.line([(bx, hy - r * .2), (bx + side * 14, hy + r * .5), (bx, hy + r * 1.1), (bx + side * 14, hy + r * 1.6)], BLACK, 12)
        d.line([(bx - 16, hy + r * 1.7), (bx + 16, hy + r * 1.62)], RED, 8)
    for side in (-1, 1):
        d.circle(cx + side * r * .36, hy - r * .1, r * .26, color=BLACK, width=7)
    d.line([(cx - r * .1, hy - r * .1), (cx + r * .1, hy - r * .1)], BLACK, 6)
    # A fern frond, drawn leaf by leaf, as carefully as she presses them.
    hx, hy2 = f["hands"][1]
    tip = (hx + 230, hy2 - 400)
    d.line([(hx, hy2), tip], DARK_GREEN, 9)
    for k in range(1, 12):
        t = k / 12
        px = hx + (tip[0] - hx) * t
        py = hy2 + (tip[1] - hy2) * t
        length = 110 * (1 - t * .75)
        for side in (-1, 1):
            leaf = [(px, py), (px + side * length * .9 + 20, py - length * .35 - (10 if side > 0 else -10)), (px + 12, py - 26)]
            d.scribble(leaf, GREEN, spacing=7, width=5)
            d.line(leaf, DARK_GREEN, 6)
    d.write("INEZ", 640, 690, 96, DARK_GREEN, 10)
    d.write("I.", 1060, 790, 50, BLACK, 8)
    return d


def okafor():
    d = Drawing(16)
    # A storm cloud over him, scribbled hard.
    cloud = ring(860, 150, 200, 80, 0, 360, 30, wobble=.12, rng=d.rng)
    d.scribble(cloud, BLACK, spacing=10, width=9, pressure=.7)
    for x in (760, 860, 960):
        d.line([(x, 240), (x - 20, 320)], SKY, 7)
    f = figure(d, 450, 120, 1.25, SKIN, WHITE_WAX, "box", smile=False, arms="out")
    cx, hy, r = f["head"]
    d.scribble(ring(cx, hy - r * .6, r * .9, r * .4, 180, 360, 20) + [(cx + r * .9, hy - r * .45), (cx - r * .9, hy - r * .45)], BLACK, spacing=8, width=7)
    # Big headphones, and eyes coloured in black.
    d.line(ring(cx, hy, r * 1.3, r * 1.3, 190, 350, 24), BLACK, 16)
    for side in (-1, 1):
        d.scribble(ring(cx + side * r * 1.2, hy + 4, 30, 46, 0, 360, 16), BLACK, spacing=7, width=8)
        d.scribble(ring(cx + side * r * .36, hy - r * .1, 18, 18, 0, 360, 12), BLACK, spacing=5, width=6)
    d.shape([(cx - 92, hy + r + 6), (cx + 92, hy + r + 6), (cx + 98, hy + r + 270), (cx - 98, hy + r + 270)], GREY, 8)
    # A microphone on a long lead.
    hx, hy2 = f["hands"][1]
    d.scribble(ring(hx + 30, hy2 - 30, 22, 34, 0, 360, 14), GREY, spacing=6, width=6)
    d.circle(hx + 30, hy2 - 30, 26, color=BLACK, width=8)
    d.line([(hx + 30, hy2), (hx + 26, hy2 + 150), (hx - 40, hy2 + 250), (hx - 150, hy2 + 300)], BLACK, 7)
    d.write("DR O", 740, 560, 110, BLACK)
    d.write("M.", 1050, 790, 54, BLACK, 9)
    return d


PICTURES = {"june": june, "tom": tom, "paloma": paloma, "mara": mara, "inez": inez, "okafor": okafor}


def main(sheet=None):
    OUT.mkdir(parents=True, exist_ok=True)
    drawn = []
    for name, draw in PICTURES.items():
        drawn.append(draw().render(OUT / f"{name}.png"))
        print("drew", name)
    if sheet:
        cols = 3
        tile = (W // 2, H // 2)
        board = Image.new("RGB", (tile[0] * cols, tile[1] * math.ceil(len(drawn) / cols)), "black")
        for i, img in enumerate(drawn):
            board.paste(img, ((i % cols) * tile[0], (i // cols) * tile[1]))
        board.save(sheet)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else None)
