#!/usr/bin/env python3
"""Draws one app's exported art on cream, plus a phone-size row on pink: preview.py <app> <out.png>"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
OUT = Path(__file__).resolve().parent / "export"
app, out = sys.argv[1:3]
W = Image.new("RGB", (1500, 600), "#fff3dc")
d = ImageDraw.Draw(W)
d.rectangle((0, 480, 1500, 600), fill="#f7b3c8")
font = ImageFont.load_default(18)
def put(f, x, y, s=None):
    im = Image.open(OUT / app / f).convert("RGBA")
    if s:
        im = im.resize((s, round(im.height * s / im.width)), Image.LANCZOS)
    W.paste(im, (x, y), im)
put("wordmark-1600.png", 20, 20, 800)
put("mark-512.png", 850, 10, 260)
put("app-icon-1024.png", 1130, 10, 260)
put("mark-32.png", 1425, 20)
put("mark-64.png", 1410, 80)
put("app-icon-96.png", 1405, 170, 72)
for i, f in enumerate(sorted((OUT / app / "icons").glob("*.png"))):
    put(f"icons/{f.name}", i * 240 + 60, 300, 130)
    d.text((i * 240 + 125, 440), f.stem, fill="#3a1733", font=font, anchor="ma")
    put(f"icons/{f.name}", i * 240 + 105, 520, 40)
W.save(out)
