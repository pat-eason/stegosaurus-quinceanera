#!/usr/bin/env python3
"""Cuts the social app paintings in masters/ into logos, app icons and button icons.

    python3 -m pip install pillow
    python3 brand/social/build.py [extinctagram facebones triceratok]
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
SRC, OUT = HERE / "masters", HERE / "export"
APPS = ["extinctagram", "facebones", "triceratok"]
COMMON = ["home", "search", "post", "profile", "stomp", "stomped", "roar", "share",
          "join-herd", "in-herd", "fossilize", "more", "play", "pause", "sound", "message"]
SPECIAL = {"extinctagram": ["story", "story-extinct", "camera", "flash", "graze", "filter"],
           "facebones": ["bone", "bone-thrown", "grumble", "dig-up", "bury", "family"],
           "triceratok": ["horn", "horned", "bellow", "headbutt", "stampede", "interview"]}


def cutout(path):
    """Opens a painting, turning a flat green background transparent if it has one."""
    im = Image.open(path).convert("RGBA")
    corners = [im.getpixel(p) for p in ((2, 2), (im.width - 3, 2), (2, im.height - 3))]
    if any(c[3] < 200 for c in corners):
        return im
    assert all(c[1] > 180 and c[0] < 110 and c[2] < 110 for c in corners), f"{path.name}: no clean background"
    r, g, b, _ = im.split()
    top = ImageChops.lighter(r, b)
    green = ImageChops.subtract(g, top)  # how much greener than anything else
    alpha = green.point(lambda v: 255 - min(255, max(0, v - 24) * 2)).filter(ImageFilter.MinFilter(3))
    return Image.merge("RGBA", (r, ImageChops.darker(g, top), b, alpha))


def trim(im):
    box = im.getchannel("A").point(lambda v: 255 * (v > 24)).getbbox()
    assert box, "empty cell"
    return im.crop(box)


def fit(im, size, fill=1.0):
    im = trim(im)
    scale = size * fill / max(im.size)
    im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size))
    out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def save(im, name):
    path = OUT / name
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, optimize=True)


def sheet(path, names, cols, folder):
    im = cutout(path)
    w, h = im.width / cols, im.height / (len(names) // cols)
    for i, name in enumerate(names):
        x, y = i % cols, i // cols
        cell = im.crop((round(x * w), round(y * h), round((x + 1) * w), round((y + 1) * h)))
        box = cell.getchannel("A").point(lambda v: 255 * (v > 24)).getbbox()
        if box and (box[0] < 2 or box[1] < 2 or box[2] > cell.width - 2 or box[3] > cell.height - 2):
            print(f"WARNING {folder}/{name}: touches the edge of its cell")
        save(fit(cell, 192, .94), f"{folder}/{name}.png")


def app(name):
    word = trim(cutout(SRC / f"{name}-wordmark.png"))
    for width in (1600, 640):
        save(word.resize((width, round(word.height * width / word.width)), Image.LANCZOS), f"{name}/wordmark-{width}.png")
    mark = cutout(SRC / f"{name}-mark.png")
    for size in (512, 128, 64, 32):
        save(fit(mark, size), f"{name}/mark-{size}.png")
    icon = Image.open(SRC / f"{name}-ground.png").convert("RGBA").resize((1024, 1024), Image.LANCZOS)
    icon.alpha_composite(fit(mark, 1024, .78))
    rounded = Image.new("L", (2048, 2048))
    ImageDraw.Draw(rounded).rounded_rectangle((0, 0, 2047, 2047), 460, fill=255)
    icon.putalpha(rounded.resize((1024, 1024), Image.LANCZOS))
    for size in (1024, 256, 96):
        save(icon.resize((size, size), Image.LANCZOS), f"{name}/app-icon-{size}.png")
    sheet(SRC / f"{name}-icons.png", SPECIAL[name], 3, f"{name}/icons")


if __name__ == "__main__":
    if (SRC / "common-icons.png").exists():
        sheet(SRC / "common-icons.png", COMMON, 4, "common/icons")
    for name in sys.argv[1:] or APPS:
        app(name)
        print("built", name)
