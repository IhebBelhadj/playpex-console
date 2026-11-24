#!/usr/bin/env python3
"""The art of the console's own apps for the home (contents/art/<id>/):
Media Manager (playpex-tv), Downloads, Files and Add a game, and YouTube
(VacuumTube), for where the home shows a picture of them (the Library, the
Home overlay's cards; the row itself draws its glass tiles live).

As the quick settings' tiles: dark, neutral glass (Playpex's ink, a faint
cool light from the top left, a thin light edge; no colour of its own), the
app's white line icon top left (icons/ui/sys-<icon>.svg; YouTube its own
mark) and its name below in Jost 600. logo.png: the icon and the name in
white, side by side. backdrop.jpg: the ground alone.

    tools/make-app-art.py      (needs rsvg-convert and Pillow)
"""
import io
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
CONTENTS = ROOT / "shell/homescreen/org.kde.bigscreen.homescreen/contents"
APPS = [  # (art folder, icon: icons/ui/sys-<icon>.svg or brand/<mark>.svg, name)
    ("playpex-tv", "sys-media", "Media Manager"),
    ("playpex-downloads", "sys-downloads", "Downloads"),
    ("playpex-files", "sys-files", "Files"),
    ("playpex-add-game", "sys-add-game", "Add a game"),
    ("vacuumtube", "youtube", "YouTube"),  # VacuumTube, named YouTube
]
JOST = CONTENTS / "fonts/Jost.woff2"
INK = (20, 20, 20)
LIGHT = (44, 46, 50)       # the glass's faint light: neutral, a touch cool


def mark(height, name):
    svg = CONTENTS / "icons/ui" / (name + ".svg") if name.startswith("sys-") else CONTENTS / "brand" / (name + ".svg")
    png = subprocess.run(["rsvg-convert", "-h", str(height), str(svg)], check=True, capture_output=True).stdout
    return Image.open(io.BytesIO(png)).convert("RGBA")


def ground(w, h, edge=True):
    """dark neutral glass: ink, a faint light from the top left, a thin edge"""
    im = Image.new("RGB", (w, h), INK)
    light = Image.new("L", (w, h), 0)
    ImageDraw.Draw(light).ellipse((-w * 0.5, -h * 0.9, w * 0.6, h * 0.6), fill=255)
    light = light.filter(ImageFilter.GaussianBlur(min(w, h) * 0.3))
    im = Image.composite(Image.new("RGB", (w, h), LIGHT), im, light)
    if edge:
        d = ImageDraw.Draw(im, "RGBA")
        t = max(2, round(min(w, h) / 200))
        d.rectangle((0, 0, w - 1, h - 1), outline=(255, 255, 255, 40), width=t)
    return im


def font(size, weight):
    f = ImageFont.truetype(str(JOST), size)
    f.set_variation_by_axes([weight])
    return f


def tile(w, h, name, text):
    """as a quick settings tile: the icon top left, the name under it"""
    im = ground(w, h)
    pad = round(min(w, h) * 0.12)
    m = mark(round(h * 0.22), name)
    im.paste(m, (pad, pad), m)
    f = font(round(h * 0.11), 600)
    box = f.getbbox(text)
    ImageDraw.Draw(im).text((pad - box[0], h - pad - box[3]), text, font=f, fill=(255, 255, 255))
    return im


def logo(name, text):
    f = font(150, 800)
    box = f.getbbox(text)
    m = mark(150, name)
    gap = 44
    w = m.width + gap + (box[2] - box[0])
    h = 210
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    im.paste(m, (0, (h - m.height) // 2), m)
    ImageDraw.Draw(im).text((m.width + gap - box[0], (h - (box[3] - box[1])) // 2 - box[1]), text, font=f, fill=(255, 255, 255, 255))
    return im


if __name__ == "__main__":
    for folder, name, text in APPS:
        out = CONTENTS / "art" / folder
        out.mkdir(parents=True, exist_ok=True)
        tile(512, 512, name, text).save(out / "poster.jpg", quality=92)
        tile(960, 540, name, text).save(out / "card.jpg", quality=92)
        logo(name, text).save(out / "logo.png")
        ground(1920, 620, edge=False).save(out / "backdrop.jpg", quality=90)
        print("wrote", folder)
