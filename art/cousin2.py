"""Cousin three, the accomplice: a butter yellow stegosaurus in gingham rompers, with the evidence all over her mouth. Measured off the cousins' sheet.
python art/cousin2.py [atlas size]"""
from cousins import *

class Accomplice(Small):
    BONES = dict(hips=(0, 0.170, 0.0), chest=(0, 0.270, 0.0), neck=(0, 0.345, 0.0), head=(0, 0.390, 0.0))
    ARM = ((0.160, 0.315, 0.0), (0.205, 0.255, -0.012), (0.225, 0.205, -0.035)); TAIL = ((0, 0.19, 0.16), (0, 0.130, 0.235), (0, 0.115, 0.320)); FOOT = (0.098, 0.09, 0.0); FEET = 0.098

w = Accomplice("cousin2", "d8a83e", "f6d888", "f0c86a")
w.skin, w.belly = w.looped("e4ae5c", "fbdfa4", 0.42, (1.03, 1.0, 0.95), (0.97, 1.0, 1.02)), w.looped("dcb254", "f8e09c", 0.40)
ROSE, GLOW, CHECK, COLLAR, PINK, WOOD, ICING = w.looped("d4506a", "f08e9c", 0.4), w.looped("e07a42", "f8b07c", 0.45), w.cloth(gingham("f4e2dc", "b4204e", 0.0300)), w.felted("f4ead6", 0.25), w.felted("e07a9a", 0.4), w.cloth(wood("c08c50")), w.felted("ec8fae", 0.35)
DOTS = w.cloth(spotted("dc5a88", "f8ecde", 0.0420))

w.stand([(0, 0.500, 0.030, 0.110), (0, 0.400, 0.010, 0.120), (0, 0.345, 0.004, 0.142), (0, 0.260, 0.000, 0.176), (0, 0.180, 0.002, 0.176), (0, 0.160, 0.002, 0.150)], w.skin, flat=0.94, tris=2000); w.legs(w.skin, r=0.074, top=0.17)
def bloom(P): return np.minimum(ball((0.092, 0.135, 0.0), (0.112, 0.085, 0.130))(P), ball((-0.092, 0.135, 0.0), (0.112, 0.085, 0.130))(P))
def romper(P): a = np.arctan2(P[:, 0], -P[:, 2]); return smax(-ball((0, 0.070, 0), (0.030, 0.075, 0.300))(P), smax(smin(w.trunk(P) - 0.020, bloom(P), 0.035) - 0.0045 * np.cos(19 * a) * np.clip(1 - np.abs(P[:, 1] - 0.10) / 0.06, 0, 1), np.maximum(P[:, 1] - 0.315, 0.078 - P[:, 1]), 0.014), 0.016)
p = w.part(romper, (-0.25, 0.05, -0.24), (0.25, 0.34, 0.24), 5200, w.spine, CHECK, voxel=0.0052); p.wrap = lambda P: np.stack([np.arctan2(P[:, 0], -P[:, 2]) * 0.20, P[:, 1]], 1); a = np.linspace(0, 2 * np.pi, 100)
for s in (-1, 1):  # Gathered cuffs.
    k = 0.082 + 0.0045 * np.cos(a * 16); w.part(Chain([(0.098 * s + np.sin(q) * r_, 0.084, -np.cos(q) * r_ * 1.02, 0.0125) for q, r_ in zip(a, k)], many=140), (0.098 * s - 0.12, 0.05, -0.12), (0.098 * s + 0.12, 0.12, 0.12), 1200, [(w.id("hips"), A(0, 0.1, 0), A(0, 0.11, 0))], CHECK, voxel=0.0044)
pocket = lambda P: smax(romper(P) - 0.010, np.maximum(np.abs(P[:, 0]) - 0.082, np.abs(P[:, 1] - 0.215 + 0.0) - 0.046) * 0.9 + 0.35 * np.maximum(np.hypot(P[:, 0], P[:, 1] - 0.262) - 0.092, 0), 0.007); pk = lambda P: np.maximum(pocket(P), P[:, 2] + 0.02)
w.part(pk, (-0.11, 0.14, -0.26), (0.11, 0.29, 0.0), 1400, [(w.id("hips"), A(0, 0.2, 0), A(0, 0.21, 0))], PINK, voxel=0.0042)
t = np.linspace(-1, 1, 14); line = w.front(0.072 * t, 0.250 + 0 * t, lambda P: romper(P) - 0.010); w.seam(w.parts[-1], line, slant=0.0, gap=0.0145, length=0.0095, thick=0.0018, color=TWINE); q = w.front(A(0.0), A(0.228), lambda P: romper(P) - 0.012)[0]; w.button(q, (0, 0.05, -1), 0.0360, "hips", WOOD, "f2e2c0")
for s in (-1, 1):
    y = np.linspace(0.262, 0.335, 6); w.band(w.around(y, 0 * y + 0.52 * s, lambda P: w.trunk(P) - 0.028), 0.0190, 0.0055, lambda q: unit(q - A(0, 0.27, 0)), PINK, "chest", 600); q = w.around(A(0.280), A(0.52 * s), lambda P: w.trunk(P) - 0.035)[0]; w.button(q, q * A(1, 0, 1), 0.0250, "chest", WOOD, "f2e2c0")
# A scalloped collar with eyelets.
def collar(P): a, r = np.arctan2(P[:, 0], -P[:, 2]), np.hypot(P[:, 0], P[:, 2]); k = np.clip((r - 0.10) / 0.10, 0, 1.2); return smax(np.abs(P[:, 1] - 0.366 + 0.030 * k ** 1.4 - 0.004 * k * np.cos(8 * a)) * 0.85 - 0.0062, np.maximum(r - 0.196 - 0.016 * np.abs(np.cos(8 * a)) ** 0.7, 0.09 - r), 0.006)
w.part(collar, (-0.24, 0.31, -0.24), (0.24, 0.40, 0.24), 4200, [(w.id("chest"), A(0, 0.36, 0), A(0, 0.37, 0))], COLLAR, voxel=0.0046, lumps=0.0006)
for i in range(16):
    a0 = (i + 0.0) * np.pi / 8; c = A(np.sin(a0) * 0.196, 0, -np.cos(a0) * 0.196); c[1] = 0.366 - 0.030 * 0.96 ** 1.4 + 0.004 * np.cos(8 * a0) + 0.0085; q = np.linspace(0, 2 * np.pi, 13); w.yarn(c + np.stack([0.0072 * np.cos(q), 0 * q, 0.0072 * np.sin(q)], 1), np.full(13, 0.0016), tuple(hexa("b8926a")), "chest", around=4); w.lump("chest", c - A(0, 0.001, 0), (0.0055, 0.0018, 0.0055), w.cloth(plain("8a6a50")) if i == 0 else len(w.cloths) - 1, 60, voxel=0.0022, lumps=0.0)
w.arms([(0.150, 0.315, 0.000, 0.052), (0.198, 0.262, -0.010, 0.056), (0.224, 0.215, -0.028, 0.062), (0.228, 0.185, -0.040, 0.057)], w.skin, claw=0.0175)
t = Chain([(0, 0.210, 0.110, 0.110), (0, 0.145, 0.215, 0.080), (0, 0.110, 0.290, 0.056), (0, 0.120, 0.350, 0.032), (0, 0.145, 0.385, 0.013)], many=70); w.part(t, (-0.14, 0.03, 0.0), (0.14, 0.33, 0.42), 1100, w.run("tail1", "tail2", "tail3", tip=(0, 0.14, 0.38)), w.skin, voxel=0.0046, soft=0.03)

# ---------------------------------------------------------------- a wide round face, cheeks full of cake
K_ = 0.00212; EYE = ((104, 459, 32.0), 27.5); AT = (0, 0.560, -0.105)
w.kin_face(AT, K_, head_of(crown=((166, 476, 0), (94, 76, 86)), snout=((66, 500, 0), (52, 34, 50)), jaw=((92, 516, 0), (68, 42, 64)), cheek=((122, 502, 58), (48, 38, 34)), bridge=((94, 476, 0), (36, 32, 20)), eye=EYE), EYE, [(12, 416), (19, 410), (26, 408), (33, 410), (40, 415), (46, 423)], w.felted("5a3426", 0.4), girth=(3.0, 4.8, 5.4, 5.2, 4.2, 2.6), stretch=(0.72, 1.0, 1.06), lips=(ICING, 1.55, 4.6, 0.0150))
import estela_face
cheek_ = lambda P: estela_face.head_form(np.stack([(P[:, 2] - AT[2]) / (K_ * 0.72) + 104, 459 - (P[:, 1] - AT[1]) / K_, P[:, 0] / (K_ * 1.06)], 1)) * K_ * 0.8
luck = np.random.default_rng(3); tones = [tuple(hexa(c)) for c in ("7fc4d8", "f6d060", "f8f0e0", "d85a8a", "8ac08a")]
for s in (-1, 1):  # Blobs on her cheeks, one dripping, and sprinkles.
    for dx, dy, r in ((0, 0, 0.0200), (0.016, 0.014, 0.0135), (-0.014, 0.012, 0.0120), (0.006, -0.022, 0.0100), (0.006, -0.036, 0.0080)):
        q = w.front(A((0.122 + dx) * s), A(0.478 + dy), cheek_)[0] - A(0, 0, 0.004); w.lump("head", q, (r * 1.25, r * 1.25, r * 0.75), ICING, 240, voxel=0.0034, lumps=0.0006)
    for i in range(7): q = w.front(A((0.122 + luck.uniform(-0.014, 0.018)) * s), A(0.478 + luck.uniform(-0.012, 0.022)), cheek_)[0] - A(0, 0, 0.022); d = unit(A(luck.normal(), luck.normal(), 0)); w.yarn(q + d * np.linspace(-0.0055, 0.0055, 4)[:, None], np.full(4, 0.0021), tones[i % 5], "head", up=(0, 0, 1), around=5)
for s in (-1, 1): w.cord("head", [(0.118 * s, 0.688, -0.030, 0.021), (0.128 * s, 0.712, -0.036, 0.017), (0.134 * s, 0.732, -0.040, 0.006)], w.NAIL, 300)
# Plates: three a side fan out behind her head, then a double row down her back. Bones, so they can perk up.
for s in (-1, 1):
    for i, (b, tall) in enumerate(((0.66, 0.095), (1.14, 0.102), (1.66, 0.095))):
        way = A(np.sin(b) * s, np.cos(b), 0.10); c = A(0, 0.540, 0.060) + way * A(0.165, 0.140, 0) ; n = "fan%d_%d" % (s, i); w.bone(n, "head", c); w.leaf(n, c, way, (0.15 * s, 0, -1), tall, tall * 0.72, ROSE, GLOW, tris=700)
    for i, (y, z, lean_, tall, up) in enumerate(((0.655, 0.105, 0.5, 0.100, "head"), (0.560, 0.165, 0.9, 0.105, "head"), (0.455, 0.160, 1.2, 0.095, "head"), (0.330, 0.170, 1.15, 0.100, "chest"), (0.235, 0.190, 1.15, 0.090, "hips"))):
        n = "back%d_%d" % (s, i); c = A(0.024 * s, y, z - 0.012); w.bone(n, up, c); w.leaf(n, c, (0.30 * s, np.cos(lean_), np.sin(lean_)), (1, 0, 0.1 * s), tall, tall * 0.74, ROSE, GLOW if i < 0 else ROSE, tris=600)
    for i, u in enumerate((0.155, 0.205, 0.250)): c, d = t.ray(A(u), A(0.0)); q = lay(t, c, np.tile(unit(A(0.28 * s, 1, 0.3)), (1, 1)), far=0.2)[0]; w.lump("tail%d" % (2 + (i > 0)), q + A(0.004 * s, 0.012, 0.004), (0.0095, 0.030 - 0.005 * i, 0.021 - 0.003 * i), ROSE, 240, voxel=0.0040)
w.hat((0, 0.680, -0.020), (0, 0.835, 0.006), 0.080, DOTS, 0.040, trim=w.felted("f6d8dc", 0.3))
if __name__ == "__main__": w.finish()
