"""Draws the staff badges and the blank portrait used in the notebook's people pages.

Adults Mara never drew are shown by their ECHO Institute staff badge, with the photograph
missing. Anyone Paloma has no picture of yet gets a blank silhouette.

    python tools/make_staff_badges.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "art" / "people"
TYPED = ROOT / "assets" / "fonts" / "SpecialElite-Regular.ttf"
SANS = ROOT / "assets" / "fonts" / "Barlow-SemiBold.ttf"
W, H = 1200, 900

BADGES = {
    "price": ["PRICE, E.", "MAINTENANCE ENGINEER", "No. 0114", "RELAY · SHUTTERS"],
    "lund": ["LUND, H.", "ARCHIVIST", "No. 0087", "ARCHIVE · DRAWERS"],
    "director": ["", "DIRECTOR", "No. 0001", "ALL AREAS"],
}


def silhouette(draw, box, tone):
    x0, y0, x1, y1 = box
    cx = (x0 + x1) / 2
    w = x1 - x0
    h = y1 - y0
    draw.ellipse((cx - w * .2, y0 + h * .16, cx + w * .2, y0 + h * .52), fill=tone)
    draw.rounded_rectangle((cx - w * .38, y0 + h * .58, cx + w * .38, y1 + h * .2), radius=int(w * .2), fill=tone)


def badge(name, lines):
    img = Image.new("RGB", (W, H), (226, 222, 208))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, W, 150), fill=(46, 84, 80))
    sans = ImageFont.truetype(str(SANS), 64)
    d.text((60, 40), "ECHO INSTITUTE", font=sans, fill=(236, 232, 220))
    d.text((W - 290, 40), "STAFF", font=sans, fill=(226, 168, 96))
    photo = (70, 210, 470, 760)
    print_area = Image.new("RGB", (photo[2] - photo[0], photo[3] - photo[1]), (140, 150, 148))
    silhouette(ImageDraw.Draw(print_area), (0, 0, print_area.width, print_area.height), (24, 26, 28) if name == "director" else (96, 104, 104))
    img.paste(print_area, photo[:2])
    d.rectangle(photo, outline=(70, 76, 74), width=6)
    typed = ImageFont.truetype(str(TYPED), 78)
    small = ImageFont.truetype(str(TYPED), 52)
    y = 230
    d.text((530, y), lines[0] or "— — —", font=typed, fill=(34, 34, 32))
    d.text((530, y + 130), lines[1], font=small, fill=(60, 56, 50))
    d.text((530, y + 230), lines[2], font=small, fill=(60, 56, 50))
    d.text((530, y + 380), "ACCESS", font=ImageFont.truetype(str(SANS), 44), fill=(110, 100, 86))
    d.text((530, y + 440), lines[3], font=small, fill=(140, 52, 40))
    d.rectangle((0, H - 40, W, H), fill=(46, 84, 80))
    # Handled for years: a little wear and a dimple from the clip.
    grain = Image.effect_noise((W, H), 18).convert("RGB")
    img = Image.blend(img, grain, .06)
    ImageDraw.Draw(img).ellipse((W / 2 - 40, 168, W / 2 + 40, 200), fill=(170, 166, 154))
    return img.resize((W // 2, H // 2), Image.LANCZOS)


def blank():
    img = Image.new("RGB", (W, H), (32, 42, 42))
    d = ImageDraw.Draw(img)
    silhouette(d, (330, 120, 870, 900), (64, 78, 76))
    q = ImageFont.truetype(str(SANS), 200)
    d.text((W / 2, 330), "?", font=q, fill=(32, 42, 42), anchor="mm")
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    return img.resize((W // 2, H // 2), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, lines in BADGES.items():
        badge(name, lines).save(OUT / f"{name}.png")
    blank().save(OUT / "unknown.png")
    print("drew", ", ".join(list(BADGES) + ["unknown"]))


if __name__ == "__main__":
    main()
