"""Tía: a crested glamour puss in stripes, head to hem. python art/tia.py [atlas size]"""
from guests import *

w = Relative("tia", felt("d98a58", "bf6f40", "f2bd92"), felt("f3dcb2", "dcc08e", "fdf0d2"), [
    ["crest", "head", (-0.02, 1.02, 0.03)], ["crest2", "crest", (-0.11, 1.10, 0.09)], ["lip-1", "head", (-0.076, 0.88, -0.204)], ["lip1", "head", (0.076, 0.88, -0.204)], ["lip", "head", (0, 0.88, -0.215)],
    ["skirt", "hips", (0, 0.40, 0.02)], ["swatch", "arm1_3", (0.21, 0.27, -0.02)], ["bag", "arm-1_2", (-0.205, 0.47, 0.0)]], size=2048)
STRIPE, BERRY, HAIR, GOLD, LIPS = w.cloth(stripes("fbeed6", "bf2a66", 0.052)), w.cloth(felt("b32a60", "931c4b", "dc6d97")), w.cloth(felt("522a40", "3a1b2c", "81506a")), w.cloth(wood("e8ad3a")), w.cloth(plain("b31b46", "d04a70"))
w.torso(lambda P, N, a: np.where(P[:, 1] > 0.672 + 0.030 * np.cos(a * 5), -1, STRIPE), seams=False); w.tail()
w.hem(lambda a: 0.672 + 0.030 * np.cos(a * 5), length=0.012, gap=0.0155, thick=0.0018)
# The skirt is a bell over a berry ruffle, and a sash holds it up.
w.bell("skirt", [(0.470, 0.196), (0.36, 0.246), (0.22, 0.318), (0.085, 0.362)], STRIPE, waves=9, deep=0.022, tris=7000)
w.bell("skirt", [(0.140, 0.338), (0.09, 0.372), (0.020, 0.402)], BERRY, waves=22, deep=0.016, tris=6500, hem=False)
k = np.linspace(0, 2 * np.pi, 25)
w.cord("chest", [(0.202 * np.sin(q), 0.470, 0.022 - 0.202 * np.cos(q), 0.021) for q in k], BERRY, 1300, sew=False)
for s in (-1, 1): w.lump("chest", (0.17 * s, 0.655, 0.004), (0.073, 0.060, 0.070), BERRY, 700)
w.arms(None, girth=0.94, button=False); w.legs(None, BERRY, toes=False, ankle=0.062)
for q in np.linspace(-1.75, 1.75, 11): w.lump("chest", (np.sin(q) * 0.128, 0.735 - 0.030 * np.cos(q), -0.004 - np.cos(q) * 0.136), 0.0225, GOLD, 200, lumps=0.0)  # Big beads.

w.face(eyes=(0.069, 0.998, -0.128, 0.060)); w.lips(LIPS, 0.004)
for s in (-1, 1):
    for i in range(3):  # Lashes, clear of the pupils.
        a = 0.60 + 0.36 * i; c = A(0.069 * s + 0.058 * np.sin(a) * s, 0.998 + 0.058 * np.cos(a), -0.150); d = A(np.sin(a) * s, np.cos(a), -0.35)
        w.cord("head", [(*(c), 0.0055), (*(c + d * 0.022 + A(0, 0.003, 0)), 0.0050), (*(c + d * 0.042 + A(0, 0.010, 0)), 0.0020)], HAIR, 160, voxel=0.0028, lumps=0.0)
    r = np.linspace(0, 2 * np.pi, 15); w.lump("head", (0.137 * s, 0.892, -0.050), 0.0165, GOLD, 160, lumps=0.0); w.cord("head", [(0.143 * s, 0.852 + 0.030 * np.cos(q), -0.050 + 0.030 * np.sin(q), 0.0065) for q in r], GOLD, 420, voxel=0.0030, lumps=0.0)
# A swept-back crest that doubles as her hairdo, with a striped band.
crest = [(0.010, 1.000, 0.000, 0.108), (-0.010, 1.060, 0.022, 0.105), (-0.065, 1.115, 0.055, 0.086), (-0.150, 1.130, 0.095, 0.080), (-0.215, 1.090, 0.118, 0.060), (-0.250, 1.025, 0.112, 0.032), (-0.236, 0.985, 0.105, 0.014)]
hair = w.cord([(w.id("head"), A(0.01, 0.98, 0), A(-0.01, 1.03, 0.01)), (w.id("crest"), A(-0.02, 1.07, 0.03), A(-0.09, 1.12, 0.07)), (w.id("crest2"), A(-0.13, 1.13, 0.09), A(-0.24, 1.02, 0.11))], crest, HAIR, 2600, voxel=0.0044, sew=True)
w.lump("head", (0.050, 1.082, -0.072), (0.070, 0.030, 0.046), HAIR, 500)
n = unit(A(-0.62, 0.70, 0.36)); x, y, _ = (g[0] for g in frame(n[None])); c = A(-0.045, 1.100, 0.045)
w.cord("crest", [(*(c + (x * np.cos(q) + y * np.sin(q)) * 0.093), 0.0135) for q in k], BERRY, 1000)
for i in range(5): a = i * 1.257; w.lump("crest", c + A(0.055, -0.010, -0.080) + A(0.021 * np.cos(a), 0.021 * np.sin(a), 0), (0.0165, 0.0165, 0.011), w.PINK, 140)
w.lump("crest", c + A(0.055, -0.010, -0.090), 0.011, GOLD, 120, lumps=0.0)
if __name__ == "__main__": w.finish()
