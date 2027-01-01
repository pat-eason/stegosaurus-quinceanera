#!/usr/bin/env python3
"""Draws the approved look into ../export: python3 export.py (needs Pillow, and node with playwright).

Files are written over in place. Nothing is ever deleted.
"""
import json
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

from glyphs import COMMON, SPECIAL
from marks import svg

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "export"
C = json.loads((HERE.parent / "colors.json").read_text())
APPS = {"ex": "extinctagram", "fb": "facebones", "tt": "triceratok"}
INK = {"ex": "#161311", "fb": "#171b2e", "tt": "#101511"}
ON = {"stomped": C["extinctagram"]["brand"]["hex"], "bone-thrown": C["facebones"]["brand"]["hex"],
      "horned": C["triceratok"]["brand"]["hex"]}
EGG = "M10 0C15 0 20 8 20 14.500C20 20 15.500 24 10 24S0 20 0 14.500C0 8 5 0 10 0Z"
HORN = "M1 24C3 14 9 8 20 0C22 12 20 20 17 24Z"

items = []
count = 0


def felt(name, freq, depth, wobble, shadow):
    drop = f'<feDropShadow dx="0" dy="{shadow}" stdDeviation="{shadow * .7}" flood-opacity=".3"/>' if shadow else ""
    lift = "".join(f'<feFunc{c} type="linear" slope="1.16"/>' for c in "RGB")
    return f'''<filter id="{name}" x="-10%" y="-10%" width="120%" height="120%" color-interpolation-filters="sRGB">
<feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="4" seed="8" result="n"/>
<feDisplacementMap in="SourceGraphic" in2="n" scale="{wobble}" result="s"/>
<feDiffuseLighting in="n" surfaceScale="{depth}" lighting-color="#fff" result="l"><feDistantLight azimuth="250" elevation="58"/></feDiffuseLighting>
<feComposite in="l" in2="s" operator="in" result="t"/><feBlend in="s" in2="t" mode="multiply" result="b"/>
<feComponentTransfer in="b">{lift}</feComponentTransfer>{drop}</filter>'''


def add(path, size, html):
    items.append(f'<div class="x" data-p="{path}" style="width:{size}px;height:{size}px">{html}</div>')


def mark(key, color, textured):
    global count
    count += 1
    return svg(key, color, textured).replace('id="m-', f'id="m{count}-').replace("url(#m-", f"url(#m{count}-")


def glyph(group, name, body, color, folder):
    global count
    count += 1

    def draw(fill):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 24 24">'
                f'<mask id="g{count}" maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24" '
                f'stroke-linecap="round" stroke-linejoin="round">{body}</mask>'
                f'<rect width="24" height="24" fill="{fill}" mask="url(#g{count})"/></svg>')

    add(f"{group}/{folder}/{name}.png", 192, f'<div style="filter:url(#fg);width:192px;height:192px">{draw(color)}</div>')
    if folder == "icons":
        path = OUT / group / "svg" / f"{name}.svg"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(draw("#161311"))


def word(key, ink):
    def dot(shape, color):
        return f'<span class="i">ı<svg viewBox="0 0 20 24"><path fill="{color}" d="{shape}"/></svg></span>'
    text = {"ex": "Ext" + dot(EGG, C["extinctagram"]["brand"]["hex"]) + "nctagram",
            "fb": "Facebones",
            "tt": "Tr" + dot(HORN, "currentColor") + "ceraTok"}[key]
    return f'<span class="w {key}" style="color:{ink}">{text}</span>'


for folder in ("icons", "icons-white"):
    white = folder == "icons-white"
    for name, body in COMMON.items():
        glyph("common", name, body, "#fff" if white else ON.get(name, "#161311"), folder)
    for app, group in SPECIAL.items():
        plain = "#fff" if white or app == "triceratok" else "#161311"
        for name, body in group.items():
            glyph(app, name, body, plain if white else ON.get(name, plain), folder)

for key, app in APPS.items():
    brand, on = C[app]["brand"]["hex"], C[app]["mark_on_brand"]
    ground, front = (INK["tt"], brand) if key == "tt" else (brand, on)
    alone = INK["tt"] if key == "tt" else brand
    for size in (1024, 256, 96):
        add(f"{app}/app-icon-{size}.png", size,
            f'<div style="width:{size}px;height:{size}px;border-radius:22.5%;background:{ground};padding:{size * .15}px">'
            f'{mark(key, front, size > 96)}</div>')
    for size in (512, 128, 64, 32):
        add(f"{app}/mark-{size}.png", size, mark(key, alone, size > 64))
        add(f"{app}/mark-light-{size}.png", size, mark(key, front, size > 64))
    for tag, ink in (("", INK[key]), ("-light", "#fff")):
        items.append(f'<div class="x word" data-p="{app}/wordmark{tag}-raw.png">{word(key, ink)}</div>')

faces = "".join(f'@font-face{{font-family:{a};src:url({(HERE / "fonts" / f).as_uri()}.woff2);font-weight:100 900}}'
                for a, f in (("ex", "outfit"), ("fb", "bricolage-grotesque"), ("tt", "unbounded")))
page = f'''<!doctype html><meta charset="utf-8"><style>{faces}
*{{box-sizing:border-box}}body{{margin:0;background:transparent}}.x{{overflow:hidden}}.x svg{{display:block}}.word{{display:table;padding:40px}}
.w{{white-space:nowrap;display:block}}.ex{{font:600 300px/1.25 ex;letter-spacing:-.035em}}.fb{{font:800 300px/1.25 fb;letter-spacing:-.045em}}.tt{{font:800 260px/1.25 tt;letter-spacing:-.055em}}
.i{{position:relative}}.i svg{{position:absolute;left:50%;transform:translateX(-50%);width:.17em;top:.17em;overflow:visible}}.tt .i svg{{width:.24em;top:.08em}}</style>
<svg width="0" height="0" style="position:absolute">{felt("felt", .11, 1.9, 5, 9)}{felt("fg", .16, 1.1, 3, 0)}</svg>{"".join(items)}'''
script = '''const {chromium} = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const [, , file, out] = process.argv;
  const b = await chromium.launch();
  const p = await b.newPage({viewport: {width: 2400, height: 1100}});
  await p.goto('file://' + file);
  await p.evaluate(() => document.fonts.ready);
  for (const e of await p.$$('.x')) {
    const to = path.join(out, await e.getAttribute('data-p'));
    fs.mkdirSync(path.dirname(to), {recursive: true});
    await e.screenshot({path: to, omitBackground: true});
  }
  await b.close();
})()'''
work = Path(tempfile.mkdtemp(prefix="social-look-"))
(work / "page.html").write_text(page)
(work / "render.js").write_text(script)
subprocess.run(["node", str(work / "render.js"), str(work / "page.html"), str(work / "out")], check=True)

for source in sorted((work / "out").rglob("*.png")):
    target = OUT / source.relative_to(work / "out")
    target.parent.mkdir(parents=True, exist_ok=True)
    im = Image.open(source)
    if source.name.endswith("-raw.png"):
        im = im.crop(im.getbbox())
        for width in (1600, 640):
            im.resize((width, round(im.height * width / im.width)), Image.LANCZOS).save(
                target.with_name(source.name.replace("raw", str(width))))
    else:
        im.save(target)
print("wrote", len(list(OUT.rglob("*.png"))), "images")
