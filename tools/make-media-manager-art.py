#!/usr/bin/env python3
"""Media Manager's art for the console's home (contents/art/playpex-tv/).

Playpex TV is "Media Manager" on Playpex Console: its tiles (poster.jpg,
card.jpg) carry the Playpex mark alone (the home writes the name beside or on
them), on Playpex's ink with a warm glow from the top left; logo.png (shown
instead of the name above the row) is the mark and "Media Manager" in Jost
800. The mark is Media Manager's own (brand/media-manager.svg, a gold
clapperboard), not Playpex's; backdrop.jpg the ink and its glow alone (in Watch, Media Manager shows
what's next to watch behind it instead; this is for when there's nothing).

    tools/make-media-manager-art.py      (needs rsvg-convert and Pillow)
"""
import io
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
CONTENTS = ROOT / "shell/homescreen/org.kde.bigscreen.homescreen/contents"
OUT = CONTENTS / "art/playpex-tv"
MARK = CONTENTS / "brand/media-manager.svg"
JOST = CONTENTS / "fonts/Jost.woff2"
INK = (13, 13, 13)
GLOW = (58, 44, 24)


def mark(height):
    png = subprocess.run(["rsvg-convert", "-h", str(height), str(MARK)], check=True, capture_output=True).stdout
    return Image.open(io.BytesIO(png)).convert("RGBA")


def ground(w, h):
    """Playpex's ink, a warm glow from the top left (as the old art)."""
    im = Image.new("RGB", (w, h), INK)
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse((-w * 0.45, -h * 0.9, w * 0.55, h * 0.55), fill=255)
    glow = glow.filter(ImageFilter.GaussianBlur(min(w, h) * 0.3))
    return Image.composite(Image.new("RGB", (w, h), GLOW), im, glow)


def tile(w, h, mark_h, dy=0):
    im = ground(w, h)
    m = mark(mark_h)
    im.paste(m, ((w - m.width) // 2, (h - m.height) // 2 + dy), m)
    return im


def logo():
    font = ImageFont.truetype(str(JOST), 150)
    font.set_variation_by_axes([800])
    text = "Media Manager"
    box = font.getbbox(text)
    m = mark(150)
    gap = 44
    w = m.width + gap + (box[2] - box[0])
    h = 210
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    im.paste(m, (0, (h - m.height) // 2), m)
    ImageDraw.Draw(im).text((m.width + gap - box[0], (h - (box[3] - box[1])) // 2 - box[1]), text, font=font, fill=(255, 255, 255, 255))
    return im


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    tile(512, 512, 210).save(OUT / "poster.jpg", quality=92)
    tile(960, 540, 190, dy=-40).save(OUT / "card.jpg", quality=92)
    logo().save(OUT / "logo.png")
    ground(1920, 620).save(OUT / "backdrop.jpg", quality=90)
    print("wrote", ", ".join(sorted(p.name for p in OUT.iterdir())))
