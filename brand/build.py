#!/usr/bin/env python3
"""Builds every icon, logo and store image from the paintings in brand/masters.

    python3 -m pip install pillow
    python3 brand/build.py            # writes brand/export and the game's own icons and logo
    python3 brand/build.py --check    # also checks sizes, formats and transparency

The .icns step needs macOS (iconutil). Everything else runs anywhere.
"""
import json
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
MASTERS, OUT, GAME = HERE / "masters", HERE / "export", HERE.parent
LANCZOS = Image.LANCZOS

# path, size, painting, crop focus (x, y), logo box as fractions (centre x, top, max width, max height)
# Logos stay in the upper two thirds everywhere, which Xbox certification requires.
TILES = [
    ("xbox/box-art-2160x2160.png", (2160, 2160), "key-square", (.5, .5), (.5, .075, .86, .31)),
    ("xbox/box-art-1080x1080.png", (1080, 1080), "key-square", (.5, .5), (.5, .075, .86, .31)),
    ("xbox/poster-art-1440x2160.png", (1440, 2160), "key-portrait", (.5, .5), (.5, .09, .9, .27)),
    ("xbox/poster-art-720x1080.png", (720, 1080), "key-portrait", (.5, .5), (.5, .09, .9, .27)),
    ("xbox/super-hero-art-3840x2160.png", (3840, 2160), "key-wide", (.5, .5), None),
    ("xbox/titled-hero-art-1920x1080.png", (1920, 1080), "key-title-wide", (.5, .5), (.5, .05, .5, .36)),
    ("xbox/featured-promo-square-1080x1080.png", (1080, 1080), "key-portrait", (.5, 1), None),
    ("xbox/splash-screen-1920x1080.png", (1920, 1080), "key-title-wide", (.5, .5), (.5, .05, .5, .36)),
    ("playstation/icon0-512x512.png", (512, 512), "key-square", (.5, .5), (.5, .06, .92, .34)),
    ("playstation/tile-master-2048x2048.png", (2048, 2048), "key-square", (.5, .5), (.5, .06, .92, .34)),
    ("playstation/background-3840x2160.png", (3840, 2160), "key-wide", (.5, .5), None),
    ("playstation/background-1920x1080.png", (1920, 1080), "key-wide", (.5, .5), None),
    ("playstation/key-art-titled-3840x2160.png", (3840, 2160), "key-title-wide", (.5, .5), (.5, .05, .5, .36)),
    ("switch/home-icon-256x256.jpg", (256, 256), "key-square", (.5, .5), (.5, .05, .94, .35)),
    ("switch/home-icon-1024x1024.jpg", (1024, 1024), "key-square", (.5, .5), (.5, .05, .94, .35)),
    ("switch/eshop-banner-1920x1080.jpg", (1920, 1080), "key-title-wide", (.5, .5), (.5, .05, .5, .36)),
    ("steam/header-capsule-920x430.png", (920, 430), "key-title-wide", (.5, 1), (.4, .03, .45, .37)),
    ("steam/main-capsule-1232x706.png", (1232, 706), "key-title-wide", (.5, .5), (.5, .05, .52, .37)),
    ("steam/vertical-capsule-748x896.png", (748, 896), "key-square-tall", (.5, .5), (.5, .08, .9, .32)),
    ("steam/library-capsule-600x900.png", (600, 900), "key-portrait", (.5, .5), (.5, .09, .9, .27)),
    ("steam/library-hero-3840x1240.png", (3840, 1240), "key-hero", (.5, .5), None),
]
# Copies the game uses. project.godot, export_presets.cfg and the title screen point at these.
IN_GAME = {
    "ios/app-icon-1024.png": "platform/ios.png",
    "ios/app-icon-dark-1024.png": "platform/ios-dark.png",
    "ios/app-icon-tinted-1024.png": "platform/ios-tinted.png",
    "mac/icon.icns": "platform/mac.icns",
    "windows/icon.ico": "platform/windows.ico",
    "windows/icon-256.png": "assets/brand/icon.png",
    "logo/logo.png": "assets/brand/logo.png",
    "apple/AppIcon.icon/icon.json": "platform/AppIcon.icon/icon.json",
    "apple/AppIcon.icon/Assets/estela.png": "platform/AppIcon.icon/Assets/estela.png",
    "apple/AppIcon.icon/Assets/estela-tinted.png": "platform/AppIcon.icon/Assets/estela-tinted.png",
}
ICO_SIZES = [16, 20, 24, 30, 32, 36, 40, 48, 60, 64, 72, 80, 96, 256]


def master(name, mode="RGB"):
    if name == "key-square-tall":
        return taller(master("key-square"), 748 / 896)
    if name == "icon-foreground":  # pull the cutout in a hair, so no marigold rim shows on dark
        im = Image.open(MASTERS / f"{name}.png").convert("RGBA")
        im.putalpha(im.getchannel("A").filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(1.2)))
        return im
    return Image.open(MASTERS / f"{name}.png").convert(mode)


def taller(im, aspect):
    """Adds height by stretching only the plain quilt behind the logo, so the whole cast stays in."""
    w, top, bottom = im.width, round(im.height * .13), round(im.height * .36)
    extra = round(w / aspect) - im.height
    out = Image.new("RGB", (w, im.height + extra))
    out.paste(im.crop((0, 0, w, top)), (0, 0))
    out.paste(im.crop((0, top, w, bottom)).resize((w, bottom - top + extra), LANCZOS), (0, top))
    out.paste(im.crop((0, bottom, w, im.height)), (0, bottom + extra))
    return out


def trimmed_logo():
    logo = master("logo", "RGBA")
    logo.putalpha(logo.getchannel("A").filter(ImageFilter.GaussianBlur(.8)))  # the painting's edge is hard pixels
    return logo.crop(logo.getchannel("A").point(lambda v: 255 * (v > 8)).getbbox())


def cover(im, size, focus=(.5, .5)):
    """Scales to fill the size, then crops around the focus point."""
    w, h = size
    s = max(w / im.width, h / im.height)
    cw, ch = w / s, h / s
    x, y = max(0, im.width - cw) * focus[0], max(0, im.height - ch) * focus[1]
    return im.resize(size, LANCZOS, box=(x, y, min(im.width, x + cw), min(im.height, y + ch)))


def fit(im, w, h):
    s = min(w / im.width, h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), LANCZOS)


def sew_on(art, logo, box):
    """Puts the logo on the scene with one soft shadow, so it sits like a patch."""
    w, h = art.size
    mark = fit(logo, w * box[2], h * box[3])
    at = (round(w * box[0] - mark.width / 2), round(h * box[1]))
    alpha = Image.new("L", art.size)
    alpha.paste(mark.getchannel("A"), (at[0], at[1] + round(h * .008)))
    alpha = alpha.filter(ImageFilter.GaussianBlur(h * .009)).point(lambda v: v * .55)
    art = Image.composite(Image.new("RGB", art.size, (58, 23, 51)), art, alpha)
    art.paste(mark, at, mark)
    return art


def save(im, rel):
    path = OUT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.suffix == ".jpg":
        im.convert("RGB").save(path, quality=95, subsampling=0)
    else:
        im.save(path)


def rounded(im, radius):
    """Rounds the corners, drawn at 4x so they stay smooth."""
    n = im.width
    mask = Image.new("L", (n * 4, n * 4))
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), n * 4 * radius, fill=255)
    out = im.convert("RGBA")
    out.putalpha(mask.resize((n, n), LANCZOS))
    return out


def icon_at(icon, n):
    """Small sizes crop in on Estela's face so her eyes survive."""
    zoom = .82 if n <= 24 else .9 if n <= 48 else 1
    m = icon.width * (1 - zoom) / 2
    small = icon.resize((n, n), LANCZOS, box=(m, m, icon.width - m, icon.width - m))
    return small.filter(ImageFilter.UnsharpMask(.6, 60, 0)) if n <= 48 else small


def build_icons():
    icon, front = master("icon"), master("icon-foreground", "RGBA")
    big = icon.resize((1024, 1024), LANCZOS)
    front = front.resize((1024, 1024), LANCZOS)

    save(big, "ios/app-icon-1024.png")
    save(front, "ios/app-icon-dark-1024.png")  # iOS draws its own dark background
    # Tinted: lift the midtones so the crown and plates show; the pupils stay dark.
    light = front.convert("L").point(lambda v: round(v + (255 * (v / 255) ** .55 - v) * min(1, v / 60)))
    grey = Image.new("L", big.size)
    grey.paste(light, mask=front.getchannel("A"))
    save(grey.convert("RGB"), "ios/app-icon-tinted-1024.png")

    # Icon Composer file for iOS 26 and macOS 26: flat marigold behind Estela, no glass over the felt.
    bundle = OUT / "apple/AppIcon.icon"
    (bundle / "Assets").mkdir(parents=True, exist_ok=True)
    front.save(bundle / "Assets/estela.png")
    Image.merge("RGBA", (light, light, light, front.getchannel("A"))).save(bundle / "Assets/estela-tinted.png")
    r, g, b = (v / 255 for v in icon.resize((1, 1), LANCZOS, box=(icon.width * .92, 0, icon.width, icon.height * .08)).getpixel((0, 0)))
    (bundle / "icon.json").write_text(json.dumps({
        "fill": {"solid": f"srgb:{r:.5f},{g:.5f},{b:.5f},1.00000"},
        "groups": [{
            "layers": [{
                "glass": False, "name": "estela",
                "image-name-specializations": [
                    {"value": "estela.png"}, {"appearance": "tinted", "value": "estela-tinted.png"}],
            }],
            "shadow": {"kind": "neutral", "opacity": .5},
            "translucency": {"enabled": False, "value": .5},
        }],
        "supported-platforms": {"squares": "shared"},
    }, indent=2) + "\n")

    # macOS: an 824 px tile inside 1024, with the standard small shadow.
    tile = rounded(icon.resize((824, 824), LANCZOS), .2237)
    mac = Image.new("RGBA", (1024, 1024))
    shade = Image.new("L", mac.size)
    shade.paste(tile.getchannel("A"), (100, 112))
    shade = shade.filter(ImageFilter.GaussianBlur(10)).point(lambda v: v * .3)
    mac.paste((0, 0, 0, 255), mask=shade)
    mac.alpha_composite(tile, (100, 100))
    save(mac, "mac/icon-1024.png")
    if shutil.which("iconutil"):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp) / "icon.iconset"
            folder.mkdir()
            for n in (16, 32, 128, 256, 512):
                mac.resize((n, n), LANCZOS).save(folder / f"icon_{n}x{n}.png")
                mac.resize((n * 2, n * 2), LANCZOS).save(folder / f"icon_{n}x{n}@2x.png")
            subprocess.run(["iconutil", "-c", "icns", folder, "-o", OUT / "mac/icon.icns"], check=True)
    else:
        print("Skipped mac/icon.icns: iconutil is only on macOS.")

    frames = [rounded(icon_at(icon, n), .16) for n in ICO_SIZES]
    (OUT / "windows").mkdir(parents=True, exist_ok=True)
    frames[-1].save(OUT / "windows/icon.ico", sizes=[(n, n) for n in ICO_SIZES], append_images=frames[:-1])
    save(frames[-1], "windows/icon-256.png")

    save(rounded(icon.resize((512, 512), LANCZOS), .16), "steam/shortcut-icon-512.png")
    save(icon.resize((184, 184), LANCZOS), "steam/app-icon-184.jpg")
    for n, name in ((480, "square-480x480-logo"), (150, "square-150x150-logo"),
                    (100, "store-logo-100x100"), (44, "square-44x44-logo")):
        save(icon_at(icon, n), f"xbox/{name}.png")


def build_logo(logo):
    save(logo, "logo/logo.png")
    save(fit(logo, 1280, 720), "logo/logo-1280.png")
    save(fit(logo, 1280, 720), "steam/library-logo-1280.png")
    # The small capsule is nearly all logo, because Steam shrinks it to 120 px wide.
    cloth = cover(master("key-hero"), (462, 174), (.5, .1)).filter(ImageFilter.GaussianBlur(6))
    mark = fit(logo, 440, 162)
    cloth.paste(mark, ((462 - mark.width) // 2, (174 - mark.height) // 2), mark)
    save(cloth, "steam/small-capsule-462x174.png")


def build_tile(tile):
    rel, size, name, focus, box = tile
    art = cover(master(name), size, focus)
    save(sew_on(art, trimmed_logo(), box) if box else art, rel)


def check(logo):
    bad = []
    for rel, size, _, _, box in TILES:
        im = Image.open(OUT / rel)
        if im.size != size or im.mode != "RGB":
            bad.append(f"{rel}: {im.size} {im.mode}")
        if box:
            bottom = box[1] + fit(logo, size[0] * box[2], size[1] * box[3]).height / size[1]
            if bottom > 2 / 3:
                bad.append(f"{rel}: logo ends at {bottom:.0%}, below the upper two thirds")
        if (OUT / rel).stat().st_size > 50e6:
            bad.append(f"{rel}: over 50 MB")
    if Image.open(OUT / "ios/app-icon-1024.png").mode != "RGB":
        bad.append("ios/app-icon-1024.png must not have transparency")
    if {s[0] for s in Image.open(OUT / "windows/icon.ico").info["sizes"]} != set(ICO_SIZES):
        bad.append("windows/icon.ico is missing sizes")
    front = master("icon-foreground", "RGBA").getchannel("A")
    if front.getextrema() != (0, 255) or logo.getchannel("A").getextrema() != (0, 255):
        bad.append("logo or icon foreground has no real transparency")
    print("\n".join(bad) or f"All {len(TILES)} tiles, the icons and the logo passed.")
    return not bad


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    logo = trimmed_logo()
    build_icons()
    build_logo(logo)
    with ProcessPoolExecutor(max_workers=6) as pool:
        list(pool.map(build_tile, TILES))
    if "--check" in sys.argv and not check(logo):
        sys.exit(1)
    for made, used in IN_GAME.items():
        if (OUT / made).exists():
            shutil.copyfile(OUT / made, GAME / used)


if __name__ == "__main__":
    main()
