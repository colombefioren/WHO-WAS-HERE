"""Makes Mara's figure texture from Paloma's ward issue: the grey cloth is dyed oilskin red,
skin and hair are left alone. Writes assets/models/mara_oilskin.jpg.

    python tools/make_mara_oilskin.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
source = np.asarray(Image.open(ROOT / "assets/models/paloma_ward_issue.jpg").convert("RGB")).astype(np.float32)
r, g, b = source[..., 0], source[..., 1], source[..., 2]
value = source.max(-1)
# Cloth is grey: red and green nearly equal. Skin runs well redder than green.
cloth = (np.abs(r - g) < 14) & (value > 55)
shade = (value / 255.) ** 1.15
red = np.stack([150 + 70 * shade, 22 + 30 * shade, 16 + 22 * shade], -1) * (0.45 + 0.55 * shade)[..., None]
out = np.where(cloth[..., None], red, source)
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(ROOT / "assets/models/mara_oilskin.jpg", quality=90)
print("cloth", round(float(cloth.mean()), 3))
