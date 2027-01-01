"""Papá: Estela's father, a stegosaurus in a plum tuxedo. Measured off his sheet: 2 mm to a pixel, feet at 757.
python art/papa.py [atlas size]"""
from kin import *

w = Kin("papa", "778062", "cbc797", "d2c292")
SUIT = w.looped("4a2029", "94585c", 0.55, (1.15, 0.98, 0.86), (0.92, 0.94, 1.08), fine=420, bold=240); VELVET = w.cloth(plain("45102c", "74284c")); WHITE = w.cloth(plain("eadfc8", "fbf4e4")); SATIN = w.cloth(plain("9a5a7c", "c08aa6"))
HAIR = w.felted("452a20", 0.8); CORAL, MANGO = w.felted("dd6549", 0.55), w.looped("e8862c", "fbcb7c", 0.60); TIE = w.cloth(spotted("d99022", "fdf2d8", 0.032)); ROSE, LEAF = w.felted("e88f98", 0.4), w.felted("65744a", 0.6)
WOODEN = w.cloth(wood("b07845")); SHOE = w.cloth(wood("54301c")); SOLE = w.cloth(wood("7a4a28")); TAPE = w.cloth(plain("ecd9a4")); CUSHION = w.cloth(plain("d4717f", "eb9aa2")); SLIPPER = w.cloth(wood("eeb4ae"))
for n, up, at in (("box", "chest", (0.05, 0.47, -0.37)), ("shoe", "arm1_3", (0.315, 0.33, -0.06)), ("brush1", "head", (0.010, 0.886, -0.300)), ("brush-1", "head", (-0.010, 0.886, -0.300)), ("curl1", "brush1", (0.088, 0.861, -0.288)), ("curl-1", "brush-1", (-0.088, 0.861, -0.288))): w.bone(n, up, at)

# ---------------------------------------------------------------- body and shirt
gap = lambda y: np.where(y > 0.405, 0.40 * (y - 0.405), 0.105 * np.clip((0.405 - y) / 0.125, 0, 1.2) ** 2.2)  # Half of how far the jacket stands open.
wide = lambda y: interp(y, (0.41, 0.50, 0.62, 0.675, 0.69, 0.76), (0.004, 0.036, 0.066, 0.076, 0.058, 0.052))  # Its lapels.
turn = lambda P: np.arctan2(P[:, 0], -(P[:, 2] + 0.005))
throat = 1.12
def paint(P, N):
    a = np.abs(turn(P)); skin = np.where(a < throat, w.belly, w.skin); return np.where(P[:, 1] > 0.742, skin, np.where((P[:, 1] > 0.398) & (a < 1.2), WHITE, SUIT))
w.stand([(0, 0.985, -0.030, 0.080), (0, 0.90, -0.026, 0.112), (0, 0.82, -0.022, 0.138), (0, 0.72, -0.020, 0.160), (0, 0.60, -0.008, 0.212), (0, 0.50, 0.000, 0.246), (0, 0.40, 0.006, 0.262), (0, 0.31, 0.010, 0.256), (0, 0.265, 0.014, 0.205), (0, 0.245, 0.014, 0.130)], paint)
w.body.shape = lambda P: smax(w.trunk(P), 0.185 - P[:, 1], 0.05)
for s in (-1, 1): y = np.linspace(0.79, 0.90, 24); w.sewn(w.body, w.around(y, s * throat))

def shell(thick, inside, *box, tris, fabric, lumps=0.0010, r=0.010, voxel=0.0044):
    """Cloth lying on the body: thick in meters, cut where inside is negative."""
    f = lambda P: smax(w.trunk(P) - thick, inside(P), r); return f, w.part(f, *box, tris, w.spine, fabric, voxel=voxel, soft=0.030, lumps=lumps)
back = lambda P: np.abs(turn(P)) / np.pi
low = lambda P: 0.285 - 0.015 * np.cos(2 * turn(P))
def cut(P):
    f = (gap(P[:, 1]) - np.abs(P[:, 0])) * 0.90; f = np.where(P[:, 2] < 0.02, f, -0.2); return smax(smax(f, low(P) - P[:, 1], 0.045), P[:, 1] - 0.700 - 0.11 * back(P), 0.01)
# The jacket flares out behind, over his tail.
flare = lambda P: 0.020 + 0.030 * np.clip((0.50 - P[:, 1]) / 0.2, 0, 1) * back(P) ** 1.5
jacket, JACKET = shell(0, cut, (-0.33, 0.22, -0.32), (0.33, 0.84, 0.36), tris=7000, fabric=SUIT, lumps=0.0016); JACKET.shape = jacket = lambda P: smax(w.trunk(P) - flare(P), cut(P), 0.010)
def collar(P):
    x, y, b = np.abs(P[:, 0]), P[:, 1], back(P); g = gap(y); lapel = np.maximum(np.maximum(g - x, x - g - wide(y)) * 0.9, np.maximum(y - 0.75, 0.405 - y)); lapel = np.where(P[:, 2] < 0, lapel, 0.2)
    top, foot = 0.752 + 0.098 * np.clip(b * 1.35 - 0.16, 0, 1), 0.700 + 0.085 * np.clip(b * 1.35 - 0.16, 0, 1); band = np.maximum(np.maximum(y - top, foot - y), (g - x) * 0.9 - np.where(P[:, 2] < 0, 0, 1)); return np.minimum(lapel, band)
velvet, LAPEL = shell(0.0285, collar, (-0.25, 0.38, -0.32), (0.25, 0.88, 0.24), tris=4600, fabric=VELVET, lumps=0.0006, r=0.006, voxel=0.0036)
linen, SHIRT = shell(0.014, lambda P: np.maximum(P[:, 1] - 0.736 - 0.055 * back(P) + 0.30 * np.maximum(0.05 - np.abs(P[:, 0]), 0) * (P[:, 2] < 0), 0.692 - P[:, 1]), (-0.22, 0.69, -0.24), (0.22, 0.83, 0.22), tris=1800, fabric=WHITE, lumps=0.0005, r=0.006, voxel=0.0036)

# Gold beads down the lapels, round the open corners and along the collar.
for s in (-1, 1):
    y = np.linspace(0.672, 0.425, 90); p = w.front(s * (gap(y) + wide(y) + 0.006), y, jacket); w.beads(p, unit(gradient(jacket, p)), JACKET)
    y = np.linspace(0.392, 0.305, 40); p = w.front(s * (gap(y) + 0.013), y, jacket); x = np.linspace(gap(0.300) + 0.022, 0.155, 24); p = np.concatenate([p, w.front(s * x, 0 * x + 0.292, jacket)]); w.beads(p, unit(gradient(jacket, p)), JACKET, gap=0.0150)
    a = np.linspace(0.95, np.pi - 0.03, 60); p = w.around(0.700 + 0.085 * np.clip(a / np.pi * 1.35 - 0.16, 0, 1) - 0.006, s * a, jacket); w.beads(p, unit(gradient(jacket, p)), JACKET, size=0.0034)
a = np.linspace(-np.pi, np.pi, 260, endpoint=False); a = a[np.abs(a) > 0.75]; p = w.around(0.285 - 0.015 * np.cos(2 * a) + 0.018, a, jacket); w.seam(JACKET, p, gap=0.016, length=0.0090, thick=0.0015, color=tuple(hexa("8d4a55")), slant=0.9)
# His shirt front: a placket of pearl buttons between soft ruffles.
def ruffle(P):
    x, y = np.abs(P[:, 0]), P[:, 1]; reach = 0.052 * interp(y, (0.46, 0.53, 0.64), (0.35, 0.85, 1)); k = np.clip((x - 0.010) / (reach - 0.010), 0, 1.1); lift = 0.008 + 0.010 * k * (1 - 0.4 * k) + 0.0075 * k * np.sin(y * 175 + 1.2 * np.sign(P[:, 0]) + 2.0 * k)
    return smax(np.abs(w.trunk(P) - lift) * 0.72 - 0.0030, np.maximum(np.maximum(x - reach - 0.003 * np.sin(y * 350), 0.008 - x), np.maximum(y - 0.655, 0.462 - y)), 0.003)
w.part(ruffle, (-0.075, 0.44, -0.33), (0.075, 0.67, -0.10), 4200, [(w.id("chest"), A(0, 0.5, 0), A(0, 0.6, 0))], WHITE, voxel=0.0030, lumps=0.0002)
for y in (0.606, 0.560, 0.514, 0.466): p = w.front([0.0], [y], w.trunk) - A(0, 0, 0.003); w.beads(np.concatenate([p, p + 1e-4]), A(0, 0, -1), "chest", size=0.0072, gap=1, color=hexa("f3dfae"))

# ---------------------------------------------------------------- bow tie, flower, pockets, tape
tie = A(0, 0.668, w.front([0.0], [0.668], w.trunk)[0, 2] - 0.022)
for s in (-1, 1):
    o = [(0.005, -0.014), (0.038, -0.033), (0.078, -0.041), (0.083, 0.0), (0.078, 0.041), (0.038, 0.033), (0.005, 0.014)]
    f, _, _ = slab(tie, (0, 1, 0.12), (0.22 * s, 0.10, -1), [(x * -s, y) for x, y in o], 0.010, 0.021); p = w.part(f, tie + A(-0.02 * s, -0.08, -0.06), tie + A(0.13 * s, 0.08, 0.07), 1200, [(w.id("chest"), tie, tie + A(0, 0, .01))], TIE, voxel=0.0034); p.wrap = lambda P: P[:, :2]
w.lump("chest", tie + A(0, 0, -0.012), (0.016, 0.022, 0.016), TIE, 300)
at = w.front([-0.140], [0.622], velvet)[0]; w.flower("chest", at + A(-0.002, 0, -0.010), (-0.42, 0.22, -1), 0.047, ROSE, LEAF)
for s in (-1, 1):
    c = w.front([s * 0.165], [0.408], jacket)[0]; n = unit(gradient(jacket, c[None]))[0]; f, _, cr = slab(c + n * 0.003, (0, 1, 0.05), n, [(-0.046, -0.022), (0.046, -0.022), (0.046, 0.018), (-0.046, 0.018)], 0.006, 0.007); p = w.part(f, c - 0.07, c + 0.07, 500, [(w.id("chest"), c, c + n)], SUIT, voxel=0.0034); w.seam(p, cr[0], closed=True, gap=0.011, length=0.0060, thick=0.0011, color=tuple(hexa("8d4a55")))
c = w.front([-0.172], [0.400], jacket)[0]; n = unit(gradient(jacket, c[None]))[0]; side = unit(np.cross(n, A(0, 1, 0))); c = c + n * 0.014
f, _, _ = slab(c, (0, 1, 0.05), n, [(-0.0145, -0.045), (0.0145, -0.045), (0.0145, 0.068), (-0.0145, 0.068)], 0.0032, 0.0035); w.part(f, c - 0.09, c + 0.09, 420, [(w.id("chest"), c, c + n)], TAPE, voxel=0.0028, lumps=0.0002)
for k, y in enumerate(np.arange(-0.038, 0.066, 0.0085)): b = c + n * 0.0045 + A(0, y, 0.05 * y) + side * 0.0140; w.yarn(np.stack([b, b - side * (0.014 if k % 3 == 0 else 0.008)]), np.full(2, 0.0009), hexa("3b2a22"), "chest", up=n, around=4)

# ---------------------------------------------------------------- sleeves, hands, trousers, shoes
for s in (-1, 1):
    m = A(s, 1, 1); arm = Chain([(0.150 * s, 0.680, -0.012, 0.064), (0.198 * s, 0.628, -0.014, 0.080), (0.238 * s, 0.545, -0.020, 0.080), (0.272 * s, 0.462, -0.028, 0.076), (0.302 * s, 0.415, -0.030, 0.076)], many=90)
    sleeve = lambda P, arm=arm: smax(arm(P), 0.437 - P[:, 1] - 0.10 * (P[:, 2] + 0.03), 0.008); run = w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.31 * s, 0.32, -0.03))
    p = w.part(sleeve, A(0.05, 0.40, -0.14) * m, A(0.40, 0.78, 0.12) * m, 3000, run, SUIT, voxel=0.0044, soft=0.030, lumps=0.0016)
    w.patch(p, A(0.27, 0.540, 0.0) * m, (0.86 * s, 0.05, 0.50), oval(0.074, 0.098), w.cloth(gingham("c8a880", "4a2b20", 0.0165)), depth=0.11, color=STITCH["color"])
    a = np.linspace(0, 2 * np.pi, 80, endpoint=False); ring_ = np.stack([np.cos(a), 0 * a, np.sin(a)], 1); y = 0.437 - 0.10 * 0.076 * np.sin(a) + 0.016; at = lay(arm, np.stack([0 * a + 0.294 * s, y, 0 * a - 0.028], 1), ring_, far=0.16); w.beads(at, ring_, p, closed=True, size=0.0038, gap=0.0145)
    def frill(P, s=s):  # His shirt cuff, in soft folds.
        v = P - A(0.298 * s, 0, -0.029); k = np.clip((0.455 - P[:, 1]) / 0.065, 0, 1); r = 0.060 + 0.020 * k + 0.0075 * k * np.cos(13 * np.arctan2(v[:, 2], v[:, 0]) + 0.8 * np.sin(3 * np.arctan2(v[:, 2], v[:, 0]))); return smax((np.hypot(v[:, 0], v[:, 2]) - r) * 0.85, np.maximum(P[:, 1] - 0.455, 0.392 - P[:, 1]), 0.006)
    w.part(frill, A(0.19, 0.37, -0.14) * m, A(0.41, 0.48, 0.08) * m, 2400, [(w.id("arm%d_3" % s), A(0.3 * s, 0.45, 0), A(0.3 * s, 0.4, 0))], WHITE, voxel=0.0036, lumps=0.0003)
    c = A(0.302 * s, 0.366, -0.034); hand = lambda P, c=c, s=s: smin(ball(c, (0.056, 0.054, 0.056))(P), ball(c + A(-0.044 * s, 0.006, -0.026), (0.021, 0.028, 0.022))(P), 0.02); w.part(hand, c - 0.09, c + 0.09, 1100, [(w.id("arm%d_3" % s), c, c + A(0, 0, .01))], w.skin, voxel=0.0040)
    for k in (-1, 0, 1): b = c + A(0.036 * k * s, -0.046 + 0.008 * abs(k), -0.022); w.lump("arm%d_3" % s, b, (0.0205, 0.0250, 0.0205), w.NAIL, 320, voxel=0.0034, lumps=0.0006)
    b = A(0.196 * s, 0.708, -0.075); w.button(b, (0.50 * s, 0.50, -0.72), 0.0325, "chest", WOODEN, "7a2f4a")

    leg = Chain([(0.098 * s, 0.300, 0.012, 0.118), (0.112 * s, 0.215, 0.006, 0.109), (0.118 * s, 0.150, 0.0, 0.100), (0.118 * s, 0.100, 0.0, 0.097)], many=60); trouser = lambda P, leg=leg: smax(leg(P), 0.108 - P[:, 1], 0.010); hold = [(w.id("foot%d" % s), A(0.118 * s, 0.15, 0), A(0.118 * s, 0.05, -0.02)), (w.id("hips"), A(0.09 * s, 0.36, 0.02), A(0.10 * s, 0.24, 0.01))]
    p = w.part(trouser, A(-0.02, 0.09, -0.15) * m, A(0.26, 0.42, 0.17) * m, 2600, hold, (lambda P, N, s=s: np.where((np.abs(P[:, 2] - 0.004) < 0.0125) & (P[:, 0] * s > 0.12), SATIN, SUIT)), voxel=0.0046, soft=0.030, lumps=0.0016)
    for z in (-0.0095, 0.0175): y = np.linspace(0.118, 0.275, 20); w.seam(p, lay(leg, np.stack([0 * y + 0.11 * s, y, 0 * y + z], 1), np.tile(A(s, 0, 0), (20, 1)), far=0.2), gap=0.0125, length=0.0060, thick=0.0012, color=tuple(hexa("caa0b4")), slant=1.2)
    a = np.linspace(0, 2 * np.pi, 80, endpoint=False); w.seam(p, lay(leg, np.stack([0 * a + 0.118 * s, 0 * a + 0.130, 0 * a], 1), np.stack([np.cos(a), 0 * a, np.sin(a)], 1), far=0.2), closed=True, gap=0.0150, length=0.0080, thick=0.0013, color=tuple(hexa("8d4a55")), slant=1.2)
    f0 = A(0.120 * s, 0, 0)
    def boot(P, f0=f0):
        d = smin(ball(f0 + A(0, 0.046, -0.092), (0.082, 0.062, 0.086))(P), ball(f0 + A(0, 0.060, 0.010), (0.078, 0.074, 0.092))(P), 0.03); return smax(d, 0.016 - P[:, 1], 0.006)
    w.part(boot, f0 + A(-0.12, 0.0, -0.21), f0 + A(0.12, 0.16, 0.13), 2200, hold[:1], SHOE, voxel=0.0040, lumps=0.0006)
    flat_ = lambda P, f0=f0: smin(ball(f0 + A(0, 0, -0.092), (0.090, 0.5, 0.094))(P), ball(f0 + A(0, 0, 0.010), (0.084, 0.5, 0.100))(P), 0.03); sole = lambda P, g=flat_: smax(g(P), np.abs(P[:, 1] - 0.0115) - 0.0105, 0.004); p = w.part(sole, f0 + A(-0.12, -0.01, -0.21), f0 + A(0.12, 0.05, 0.13), 900, hold[:1], SOLE, voxel=0.0036, lumps=0.0002)
    a = np.linspace(0, 2 * np.pi, 100, endpoint=False); welt = lay(lambda P, g=flat_: g(P) + 0.004, np.tile(f0 + A(0, 0.021, -0.04), (100, 1)), np.stack([np.cos(a), 0 * a, np.sin(a)], 1), far=0.2); w.seam(p, welt, closed=True, gap=0.0165, length=0.0120, thick=0.0020, color=tuple(hexa("d98f4e")), slant=np.pi / 2)
    eyelet = lambda x, z: lay(boot, (f0 + A(x, 0.03, z))[None], A(0, 1, 0)[None] * 1.0, far=0.16)[0]
    for k, z in enumerate((-0.088, -0.066)):
        for o in (-1, 1): p = eyelet(0.030 * o, z); g = np.linspace(0, 2 * np.pi, 9); w.yarn(p + 0.0055 * np.stack([np.cos(g), 0 * g, np.sin(g)], 1) + A(0, 0.002, 0), np.full(9, 0.0018), np.asarray(GOLD), "foot%d" % s, around=5)
    for a_, b_ in (((-0.030, -0.088), (0.030, -0.066)), ((0.030, -0.088), (-0.030, -0.066)), ((0.0, -0.060), (0.044, -0.050)), ((0.0, -0.060), (-0.044, -0.050))): p = np.stack([eyelet(a_[0] + (b_[0] - a_[0]) * k, a_[1] + (b_[1] - a_[1]) * k) for k in np.linspace(0, 1, 5)]); w.yarn(p + A(0, 0.003, 0), np.full(5, 0.0019), hexa("c08a50"), "foot%d" % s, around=5)

# ---------------------------------------------------------------- tail and plates
t = Chain([(0, 0.285, 0.150, 0.118), (0, 0.185, 0.265, 0.098), (0, 0.112, 0.360, 0.072), (0, 0.082, 0.440, 0.048), (0, 0.092, 0.505, 0.018)], many=100); under = lambda P, N: np.where(np.abs(t.where(P)[1]) < 0.85, w.skin, w.belly)
def under(P, N): s_, a_ = t.where(P); return np.where(np.abs(a_) > np.pi - 1.0, w.skin, w.skin) if False else np.where(N[:, 1] < -0.45, w.belly, w.skin)
p = w.part(lambda P: smax(t(P), 0.004 - P[:, 1], 0.012), (-0.16, -0.01, 0.0), (0.16, 0.44, 0.56), 2400, w.run("tail1", "tail2", "tail3", tip=(0, 0.09, 0.52)), under, voxel=0.0044, soft=0.030, lumps=0.0014)
u = np.linspace(0.06, t.length[-1] - 0.03, 60); c, _ = t.ray(u, 0 * u); tan = np.stack([np.interp(u, t.length, t.t[:, k]) for k in range(3)], 1)
for s in (-1, 1): w.sewn(p, lay(t, c, unit(np.stack([0 * u + 0.88 * s, 0 * u - 0.47, 0 * u], 1)), far=0.2)); w.sewn(p, lay(t, c, unit(np.cross(A(1, 0, 0), tan) * -1 + A(0.16 * s, 0, 0)), far=0.2), gap=0.024)
for s in (-1, 1):
    for z, y, l in ((0.405, 0.125, 0.105), (0.458, 0.110, 0.095)): w.cord("tail3", [(0.022 * s, y, z, 0.0185), (0.045 * s, y + 0.40 * l, z + 0.20 * l, 0.0200), (0.070 * s, y + 0.75 * l, z + 0.45 * l, 0.0140), (0.088 * s, y + l, z + 0.62 * l, 0.0045)], w.HORN, 600, lumps=0.0008)
LEAVES = [("head", (0, 1.050, 0.000), (0, 0.97, 0.22), 0.165, 0.150), ("head", (0, 0.965, 0.072), (0, 0.66, 0.75), 0.160, 0.145), ("neck", (0, 0.850, 0.112), (0, 0.52, 0.85), 0.150, 0.140), ("chest", (0, 0.725, 0.158), (0, 0.50, 0.87), 0.145, 0.135), ("chest", (0, 0.590, 0.222), (0, 0.44, 0.90), 0.140, 0.130), ("chest", (0, 0.455, 0.275), (0, 0.38, 0.92), 0.130, 0.120), ("hips", (0, 0.320, 0.262), (0, 0.50, 0.87), 0.120, 0.105), ("tail2", (0, 0.205, 0.335), (0, 0.60, 0.80), 0.070, 0.070)]
for i, (up, at, way, tall, broad) in enumerate(LEAVES): w.bone("plate%d" % i, up, at); w.leaf("plate%d" % i, at, way, (-0.72, 0, -0.69) if i == 0 else (-1, 0, -0.30), tall, broad, CORAL, MANGO)
for k, (up, at, way, tall, broad) in enumerate((("head", (0.072, 0.985, 0.030), (0.74, 0.64, 0.22), 0.145, 0.130), ("head", (0.112, 0.880, 0.040), (0.90, 0.36, 0.24), 0.135, 0.125), ("neck", (0.118, 0.775, 0.050), (0.95, 0.16, 0.26), 0.125, 0.115))):
    for s in (-1, 1): m = A(s, 1, 1); w.leaf(up, A(*at) * m, A(*way) * m, (-0.25 * s, 0.1, -1), tall, broad, CORAL, MANGO)
for s in (-1, 1): y = np.linspace(1.045, 0.86, 40); z = interp(y, (0.86, 0.95, 1.0, 1.045), (0.02, 0.0, -0.02, -0.04)); w.sewn(w.body, w.around(np.linspace(0.97, 0.86, 20), s * (np.pi - 0.22)))

# ---------------------------------------------------------------- head, brows and mustache
EYE = ((103, 460, 33.5), 21.5)
w.kin_face((0, 0.974, -0.110), 0.00208, head_of(crown=((146, 466, 0), (58, 68, 78)), jaw=((84, 526, 0), (61, 46, 69)), cheek=((110, 506, 57), (37, 33, 32)), eye=EYE), EYE, [(15, 423), (22, 417), (29, 415), (37, 416), (44, 420), (51, 427)], HAIR, girth=(4.6, 6.4, 7.2, 7.0, 6.0, 3.8))
for rib, n in zip(w.brows, "lr"): w.curls(rib, "brow_" + n, 90, size=0.0045, seed=ord(n), turn=(-1.8, 1.8))
for s in (-1, 1):
    r = [(0.004 * s, 0.893, -0.322, 0.015), (0.030 * s, 0.890, -0.327, 0.0225), (0.064 * s, 0.872, -0.312, 0.0255), (0.098 * s, 0.858, -0.278, 0.0205), (0.126 * s, 0.866, -0.246, 0.0130), (0.143 * s, 0.890, -0.234, 0.0085), (0.137 * s, 0.908, -0.238, 0.0045)]
    tash = Chain(r, many=90, belly=A(0, 0, -1)); p = w.part(tash, A(*r)[:, :3].min(0) - 0.045, A(*r)[:, :3].max(0) + 0.045, 2200, [(w.id("brush%d" % s), A(*r[0][:3]), A(*r[2][:3])), (w.id("curl%d" % s), A(*r[3][:3]), A(*r[-1][:3]))], HAIR, voxel=0.0034, lumps=0.0040, soft=0.020); w.curls(tash, p, 420, size=0.0085, thick=0.0013, seed=5 + s)

# ---------------------------------------------------------------- what he carries: her slipper on a cushion, and a handkerchief
c = A(0.05, 0.485, -0.37); pad = lambda P: (((np.abs((P[:, 0] - c[0]) / 0.105) ** 3.2 + np.abs((P[:, 2] - c[2]) / 0.085) ** 3.2) ** (2 / 3.2) + np.abs((P[:, 1] - c[1]) / 0.030) ** 2) ** 0.5 - 1) * 0.030
on = [(w.id("box"), c, c + A(0, .01, 0))]; p = w.part(pad, c - A(0.14, 0.06, 0.12), c + A(0.14, 0.06, 0.12), 1600, on, CUSHION, voxel=0.0040); a = np.linspace(0, 2 * np.pi, 100, endpoint=False); rim = lay(pad, np.tile(c, (100, 1)), np.stack([np.cos(a), 0 * a, np.sin(a)], 1), far=0.2); w.beads(rim, rim - c, "box", closed=True, size=0.0038, gap=0.0125)
b = c + A(0, 0.034, 0); foot = lambda P: smin(ball(b + A(-0.046, 0.010, 0), (0.040, 0.018, 0.026))(P), ball(b + A(0.030, 0.016, 0), (0.046, 0.024, 0.023))(P), 0.02); w.part(lambda P: smax(smax(foot(P), b[1] - 0.002 - P[:, 1], 0.003), -ball(b + A(0.022, 0.034, 0), (0.048, 0.024, 0.0165))(P), 0.004), b - 0.11, b + 0.11, 1100, on, SLIPPER, voxel=0.0028, lumps=0.0001)
w.flower("box", b + A(-0.040, 0.030, 0), (-0.3, 1, 0), 0.015, ROSE)
h = A(0.315, 0.290, -0.072)
def hanky(P):
    v = P - h; k = np.clip(-(v[:, 1] - 0.03) / 0.10, 0, 1); return smax(np.abs(v[:, 2] - 0.014 * k * np.sin(v[:, 0] * 75 + 1)) - 0.0035, np.maximum(np.abs(v[:, 0]) - 0.014 - 0.050 * k, np.maximum(v[:, 1] - 0.03, -0.075 - 0.02 * np.cos(v[:, 0] * 50) - v[:, 1])), 0.004) * 0.7
w.part(hanky, h - A(0.09, 0.12, 0.04), h + A(0.09, 0.06, 0.04), 1100, [(w.id("shoe"), h, h + A(0, 0, .01))], WHITE, voxel=0.0030, lumps=0.0002)
if __name__ == "__main__": w.finish()
