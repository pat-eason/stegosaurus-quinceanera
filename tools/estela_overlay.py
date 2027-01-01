"""Estela's outline over her turnaround, in the same pose, from the same four sides.
From the repo root: python tools/estela_overlay.py <picture.png>
Ours is a flat blue shape with a dark outline, drawn without perspective at the drawing's own scale:
one drawing pixel is 0.00155 * 1.28 game units, and the floor is at pixel 866 of 1152.
Prints how much of the two shapes overlaps: 1.00 is a perfect match. She is in her bind pose, mouth shut.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import binary_fill_holes, binary_opening, binary_erosion, binary_dilation
from estela_proportions import surfaces

PX = 0.00155 * 1.28
# The middle of her, her turn in degrees (0 shows her left side... nose to the left) and the part of the sheet.
VIEWS = {"side": (392, 0, (0, 800)), "front": (963, 90, (800, 1120)), "back": (1312, -90, (1165, 1460)), "three-quarter": (1745, 57, (1490, 2048))}
art = Image.open("review/estela/art/estela-turnaround.png").convert("RGB")
a = np.asarray(art.filter(ImageFilter.GaussianBlur(1.5)), float); r, g, b = a[..., 0], a[..., 1], a[..., 2]
theirs = binary_opening((b < 188) & (r - b > 22) | (a.mean(-1) < 150), iterations=2); theirs[846:] = False
for x, y, s in ((122, 462, 24), (80, 457, 15), (1528, 459, 24), (1607, 457, 24)):  # Their white eyes look like the paper.
    yy, xx = np.ogrid[:1152, :2048]; theirs |= (xx - x) ** 2 + (yy - y) ** 2 < s * s
tris = [d["POSITION"][f] for _, d, f in surfaces()]
t = np.linspace(0, 2 * np.pi, 25)
eyes = [(np.array([0.083328 * s, 0.807488, -0.555520]), 0.050592) for s in (-1, 1)]
out = np.asarray(art).astype(float)
for name, (mid, turn, (low, high)) in VIEWS.items():
    c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn)); im = Image.new("1", art.size); d = ImageDraw.Draw(im)
    see = lambda P: np.stack([mid + (P[..., 2] * c - P[..., 0] * s) / PX, 866 - P[..., 1] / PX], -1)
    for T in tris:
        for q in see(T): d.polygon([tuple(p) for p in q], fill=1)
    for at, size in eyes:
        x, y = see(at); d.ellipse((x - size / PX, y - size / PX, x + size / PX, y + size / PX), fill=1)
    ours = binary_dilation(np.asarray(im)); part = np.zeros_like(ours); part[:846, low:high] = True; o, h = ours & part, theirs & part
    print(f"{name}: {(o & h).sum() / (o | h).sum():.3f}"); edge = ours & ~binary_erosion(ours, iterations=2)
    out[ours] = out[ours] * 0.62 + np.array([40, 90, 235]) * 0.38; out[edge] = (20, 20, 90)
Image.fromarray(out.astype("uint8")).crop((0, 230, 2048, 900)).save(sys.argv[1])
