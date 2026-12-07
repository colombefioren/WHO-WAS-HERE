"""Typeset the ward's evidence from its Godot transcripts. Requires Pillow and NumPy."""
import json
import textwrap
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "assets/art/records"
DEST.mkdir(exist_ok=True)
data = (ROOT / "resources/listening_ward.tres").read_text()
records, _ = json.JSONDecoder().raw_decode(data.split("entries = ", 1)[1])
rng = np.random.default_rng(604)
# Stock, printed masthead, register number and carbon colour of each document.
forms = {
    "transfer": ((221, 201, 144), "Residential service", "T / 6", "#494c78"),
    "shutter": ((206, 212, 195), "Engineering   /   night watch", "W / 12", "#373c3a"),
    "diagram": ((218, 210, 190), "Electrical stores", "F / 3", "#314448"),
    "index": ((196, 206, 196), "Observation gallery", "OBS / 02", "#374a53"),
    "surf": ((225, 214, 193), "Sound library   /   reel card", "06 • B", "#454c65"),
    "echo": ((206, 211, 200), "Clinical accession book", "06 / 04", "#454554"),
    "second_donor": ((206, 211, 200), "Clinical accession book", "09 / 04", "#454554"),
    "reel": ((220, 206, 180), "Tape room   /   edit sheet", "MB / 3", "#3f483c"),
}
fonts = ROOT / "assets/fonts"
def font(name, size):
    return ImageFont.truetype(str(fonts / name), size)

for key, (stock, masthead, number, ink) in forms.items():
    w, h = 1200, 450
    grain = rng.normal(0, 2.8, (h, w))
    y, x = np.mgrid[:h, :w]
    fold = 6 * np.exp(-abs(x - 831 - .016*y) / 2.5)
    edge = np.minimum.reduce([x, w-1-x, y, h-1-y])
    paper = np.array(stock) + (grain - fold - 15*np.exp(-edge/6))[..., None]
    im = Image.fromarray(np.uint8(np.clip(paper, 0, 255)))
    d = ImageDraw.Draw(im)
    d.line((49, 0, 49, h), fill="#a69779", width=1)
    for pos in range(32, h, 54):
        d.ellipse((16, pos, 27, pos+10), fill="#6c685c", outline="#958b77", width=2)
    d.text((72, 26), masthead, font=font("CrimsonText-Regular.ttf", 52), fill="#3b403b")
    d.text((1113, 44), number, anchor="ra", font=font("IBMPlexMono-Regular.ttf", 24), fill="#604a42")
    d.line((72, 99, 1120, 99), fill="#7d7c68", width=3)
    d.text((76, 115), records[key][0], font=font("BarlowCondensed-SemiBold.ttf", 27), fill="#6e5446")
    lines = []
    for line in records[key][2].splitlines():
        lines.extend(textwrap.wrap(line, width=62, replace_whitespace=False) or [""])
    step = min(46, 246 // max(1, len(lines)))
    for i, line in enumerate(lines):
        base = 164 + i*step
        d.line((74, base+step-3, 1120, base+step-3), fill=tuple(c-36 for c in stock), width=1)
        d.text((79+int(rng.integers(-1, 2)),base), line, font=font("IBMPlexMono-Regular.ttf", min(28, step-4)), fill=ink)
    im.save(DEST / (key+".jpg"), quality=89, subsampling=0)
