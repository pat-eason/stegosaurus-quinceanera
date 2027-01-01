"""Cousin one, the mastermind: a pink triceratops in teal velvet breeches and a ruffled shirt. Measured off the cousins' sheet.
python art/cousin0.py [atlas size]"""
from cousins import *

class Mastermind(Small):
    BONES = dict(hips=(0, 0.180, 0.0), chest=(0, 0.290, 0.0), neck=(0, 0.420, 0.0), head=(0, 0.480, 0.0))
    ARM = ((0.168, 0.365, 0.0), (0.212, 0.290, -0.012), (0.232, 0.225, -0.030)); TAIL = ((0, 0.20, 0.16), (0, 0.185, 0.215), (0, 0.205, 0.260)); FOOT = (0.108, 0.10, 0.0)

w = Mastermind("cousin0", "c4607a", "ec9aaa", "e8b0a8")
w.skin, w.belly = w.looped("cc6484", "f4a8ba", 0.45, (1.04, 0.98, 1.0), (0.97, 0.99, 1.02)), w.looped("dc8f98", "f6c4c0", 0.42)
CORAL, GLOW, VELVET, SHIRT, WOOD, TEAL = w.looped("dc5c3e", "f79a74", 0.4), w.looped("e8894a", "fbbf84", 0.45), w.cloth(plain("0f4f5c", "2f8890")), w.felted("f2e6d0", 0.25), w.cloth(wood("c08c50")), w.looped("1f6a74", "5aa6aa", 0.4)
DOTS = w.cloth(spotted("1f6c78", "f6ecd8", 0.0420))

w.stand([(0, 0.560, 0.030, 0.110), (0, 0.470, 0.010, 0.120), (0, 0.400, 0.004, 0.150), (0, 0.310, 0.000, 0.176), (0, 0.210, 0.002, 0.200), (0, 0.190, 0.002, 0.150)], w.skin, flat=0.92, tris=2200); w.legs(w.skin)
# Breeches: a velvet balloon with two cuffs.
def legs_(P): return np.minimum(ball((0.100, 0.150, 0.0), (0.124, 0.088, 0.135))(P), ball((-0.100, 0.150, 0.0), (0.124, 0.088, 0.135))(P))
def breeches(P): a = np.arctan2(P[:, 0], -P[:, 2]); return smax(-ball((0, 0.070, 0), (0.030, 0.075, 0.300))(P), smax(smin(w.trunk(P) - 0.020, legs_(P), 0.035) - 0.0035 * np.cos(17 * a) * np.clip(1 - np.abs(P[:, 1] - 0.2) / 0.12, 0, 1), np.maximum(P[:, 1] - 0.292, 0.088 - P[:, 1]), 0.014), 0.016)
p = w.part(breeches, (-0.26, 0.06, -0.24), (0.26, 0.32, 0.24), 5200, [(w.id("hips"), A(0, 0.2, 0), A(0, 0.28, 0))], VELVET, voxel=0.0052); a = np.linspace(0, 2 * np.pi, 90, endpoint=False)
for s in (-1, 1): w.seam(p, lay(breeches, np.tile(A(0.102 * s, 0.108, 0), (90, 1)), np.stack([np.sin(a), 0 * a, -np.cos(a)], 1), far=0.18), closed=True, slant=0.0, gap=0.0190, length=0.0120, thick=0.0022, color=TWINE)
w.seam(p, w.around(0 * a + 0.279, a, breeches), closed=True, slant=0.0, gap=0.0190, length=0.0120, thick=0.0022, color=TWINE)
shirt = lambda P: smax(w.trunk(P) - 0.014, np.maximum(P[:, 1] - 0.436, 0.270 - P[:, 1]), 0.008); w.part(shirt, (-0.24, 0.25, -0.22), (0.24, 0.46, 0.22), 2800, w.spine, SHIRT, voxel=0.0048)
def frillet(y0, out, deep, half=np.pi, waves=17, tall=0.03):  # A gathered collar.
    f = lambda P: (lambda a, r, k: smax(np.abs(r - np.interp(y0, (0.27, 0.45), (0.19, 0.145)) - out * k - deep * k * np.cos(waves * a)) * 0.7 - 0.0042, np.maximum(np.maximum(y0 - tall - P[:, 1], P[:, 1] - y0), np.abs(a) - half), 0.004))(np.arctan2(P[:, 0], -P[:, 2] * 1.08), np.hypot(P[:, 0], P[:, 2] * 1.08), np.clip((y0 - P[:, 1]) / tall, 0, 1))
    w.part(f, (-0.26, y0 - tall - 0.02, -0.26), (0.26, y0 + 0.02, 0.26), 2600, [(w.id("chest"), A(0, y0, 0), A(0, y0 + 0.01, 0))], SHIRT, voxel=0.0046, lumps=0.0003)
frillet(0.440, 0.034, 0.008)
for i in range(4):  # The jabot: four ruffles, one over the other.
    y0 = 0.345 - 0.028 * i; c = w.around(A(y0), A(0.0), shirt)[0]; f = lambda P, y0=y0, c=c: (lambda k: smax(np.abs(P[:, 2] - c[2] + 0.010 + 0.022 * k + 0.0125 * k * np.cos(P[:, 0] * 105 + y0 * 90)) * 0.68 - 0.0040, np.maximum(np.abs(P[:, 0]) - 0.052 - 0.010 * k, np.maximum(P[:, 1] - y0, y0 - 0.044 - P[:, 1])), 0.004))(np.clip((y0 - P[:, 1]) / 0.044, 0, 1))
    w.part(f, c - A(0.08, 0.07, 0.06), c + A(0.08, 0.02, 0.04), 1100, [(w.id("chest"), c, c + A(0, .01, 0))], SHIRT, voxel=0.0042, lumps=0.0003)
c = w.around(A(0.362), A(0.0), shirt)[0]; w.bow("chest", c + A(0, 0, -0.022), (0, 0.15, -1), 0.060, TEAL, fat=0.24)
for s in (-1, 1):
    c = A(0.178 * s, 0.365, 0.0); w.part(lambda P, c=c, s=s: smax(ball(c, (0.078, 0.066, 0.078))(P) - 0.004 * np.cos(9 * np.arctan2(P[:, 2], P[:, 1] - c[1])), (P - c) @ unit(A(0.75 * s, -0.66, 0)) - 0.046, 0.006), c - 0.10, c + 0.10, 1400, [(w.id("arm%d_1" % s), c, c + A(0, .01, 0))], SHIRT, voxel=0.0046)
    y = np.linspace(0.248, 0.418, 9); strap = w.around(y, s * np.interp(y, (0.25, 0.42), (0.70, 0.86)), lambda P: w.trunk(P) - 0.022); back = w.around(y[::-1], s * (np.pi - np.interp(y[::-1], (0.25, 0.42), (0.03, 0.66))), lambda P: w.trunk(P) - 0.022); over = (strap[-1] + back[0]) / 2 + A(0, 0.022, 0)
    w.band(np.concatenate([strap, over[None], back]), 0.0185, 0.0055, lambda q: unit(q - A(0, 0.33, 0)), VELVET, "chest", 1100); n = unit(strap[0] * A(1, 0, 1)); w.button(strap[0] + n * 0.010, n, 0.0330, "chest", WOOD, "f2e2c0")
n = A(0, 0.1, 1); c = w.around(A(0.262), A(np.pi), lambda P: w.trunk(P) - 0.030)[0]; w.button(c + A(0, 0, 0.004), n, 0.0420, "chest", WOOD, "f2e2c0")
w.arms([(0.165, 0.365, 0.000, 0.050), (0.206, 0.300, -0.010, 0.053), (0.230, 0.240, -0.026, 0.060), (0.236, 0.205, -0.036, 0.056)], w.skin, claw=0.011)
t = Chain([(0, 0.215, 0.130, 0.075), (0, 0.190, 0.205, 0.058), (0, 0.205, 0.255, 0.038), (0, 0.232, 0.285, 0.018)], many=50); w.part(t, (-0.10, 0.10, 0.05), (0.10, 0.31, 0.33), 800, w.run("tail1", "tail2", "tail3", tip=(0, 0.23, 0.285)), w.skin, voxel=0.0046, soft=0.02)
for u, l in ((0.075, 0.030), (0.115, 0.026), (0.150, 0.020)): c, d = t.ray(A(u), A(0.0)); q = lay(t, t.ray(A(u), A(0.0))[0], np.tile(unit(A(0, 1, 0.25)), (1, 1)), far=0.15)[0]; w.lump("tail2", q + A(0, l * 0.5, 0.004), (0.008, l, l * 0.7), CORAL, 200, voxel=0.0040)

# ---------------------------------------------------------------- a round head with a frill like a flower
K_ = 0.00225; EYE = ((104, 459, 35.0), 23.5); AT = (0, 0.600, -0.105)
w.kin_face(AT, K_, head_of(crown=((166, 466, 0), (98, 80, 84)), snout=((66, 498, 0), (52, 36, 48)), jaw=((92, 512, 0), (68, 42, 56)), cheek=((122, 496, 57), (48, 38, 32)), bridge=((94, 474, 0), (36, 33, 20)), eye=EYE), EYE, [(13, 420), (20, 414), (27, 412), (34, 413), (40, 418), (46, 425)], w.felted("4a2a28", 0.4), girth=(3.0, 4.6, 5.2, 5.0, 4.0, 2.6), stretch=(0.72, 1.0, 1.0))
w.cord("head", [(0, 0.560, -0.215, 0.027), (0, 0.588, -0.232, 0.0245), (0, 0.616, -0.243, 0.0165), (0, 0.638, -0.248, 0.006)], w.NAIL, 700, lumps=0.0010)
for s in (-1, 1): w.cord("head", [(0.082 * s, 0.728, -0.085, 0.034), (0.087 * s, 0.762, -0.098, 0.030), (0.091 * s, 0.793, -0.110, 0.020), (0.092 * s, 0.816, -0.116, 0.007)], w.NAIL, 800, lumps=0.0010)
fc = A(0, 0.600, 0.060)
def span(a): return 0.246 + 0.044 * (1 - np.abs(2 * ((np.abs(a) / 0.522 + 0.5) % 1.0) - 1) ** 1.1)  # Five pointed petals a side.
for s in (-1, 1):  # Each half has its own bone, so the frill can flare.
    w.bone("frill%d" % s, "head", (0.10 * s, 0.600, 0.050)); cup = lambda r: 0.55 * r * r
    def half(P, s=s): d = P - fc; r, a = np.hypot(d[:, 0], d[:, 1]), np.arctan2(d[:, 0] * s, d[:, 1]); rim = np.clip((r - span(a) + 0.045) / 0.02, 0, 1); return smax(np.abs(d[:, 2] - cup(r)) * 0.9 - 0.0105 - 0.0065 * rim * (1 - rim * 0.3), np.maximum(r - span(a), np.maximum(-d[:, 0] * s - 0.004, a - 2.45)), 0.010)
    p = w.part(half, fc + A(-0.02 * s, -0.30, -0.03), fc + A(0.33 * s, 0.33, 0.11), 2600, [(w.id("frill%d" % s), fc, fc + A(0.1 * s, 0, 0))], lambda P, N: (lambda d: np.where(np.hypot(d[:, 0], d[:, 1]) > span(np.arctan2(np.abs(d[:, 0]), d[:, 1])) - 0.042, CORAL, GLOW))(P - fc), voxel=0.0050)
    spot = lambda a, r, z: fc + np.stack([np.sin(a) * r * s, np.cos(a) * r, cup(r) + z], -1)
    for side in (-1, 1):
        a = np.linspace(0.02, 2.42, 130); w.seam(p, spot(a, span(a) - 0.044, side * 0.013), slant=0.0, gap=0.0165, length=0.0105, thick=0.0020, color=TWINE)
        for a0 in (0.26, 0.78, 1.305, 1.83, 2.35): r = np.linspace(0.150, 0.232, 7); w.seam(p, spot(0 * r + a0, r, side * 0.013), slant=0.0, gap=0.0165, length=0.0105, thick=0.0020, color=TWINE)
w.hat((0, 0.752, -0.010), (0, 0.965, 0.030), 0.082, DOTS, 0.046)
if __name__ == "__main__": w.finish()
