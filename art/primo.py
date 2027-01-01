"""Primo Chuy: Estela's cousin in his embroidered party shirt, allergic to everything lovely. Measured off his sheet.
python art/primo.py [atlas size]"""
from kin import *
from tailor import smooth

class Cousin(Kin):
    BONES = dict(hips=(0, 0.36, 0.0), chest=(0, 0.50, 0.0), neck=(0, 0.72, -0.010), head=(0, 0.855, -0.035))
    ARM = ((0.128, 0.645, 0.0), (0.196, 0.545, 0.0), (0.228, 0.445, -0.018)); TAIL = ((0, 0.33, 0.12), (0, 0.22, 0.20), (0, 0.17, 0.285)); FOOT = (0.095, 0.14, 0.0)
    def part(self, shape, lo, hi, *rest, **more): return super().part(shape, np.minimum(lo, hi), np.maximum(lo, hi), *rest, **more)

w = Cousin("primo", "5b8fb4", "bcdcec", "ded6bc")
w.skin, w.belly = w.looped("5b90b6", "c4e0ee", 0.45, (0.97, 1.03, 0.98), (1.0, 0.98, 1.03)), w.looped("dfd6bd", "fbf3de", 0.40, (1.03, 1.00, 0.95), (0.95, 1.0, 0.99))
TEAL = w.looped("5c9fa0", "b4dcd8", 0.50, (1.0, 1.02, 0.96), (0.96, 0.98, 1.03)); SHIRT, GOLDEN = w.looped("dc9a2c", "f2bf58", 0.30), w.felted("dc9c2e", 0.4); DENIM = w.cloth(plain("5585ba", "8db6de"))
CORD, CUFF, NAVY, RUBBER = w.felted("262a55", 0.35), w.felted("283281", 0.35), w.looped("2b2c52", "5a5c86", 0.45), w.looped("dccfb8", "f6ecd8", 0.35); CAPPED, HAIR = w.looped("27379c", "5468cc", 0.45), w.felted("232c66", 0.4)
NOSE, PINK, RED, LEAF, WOODEN = w.looped("c23c44", "ee8a80", 0.45, (1.04, 1.0, 0.95), (0.96, 1.0, 1.0)), w.felted("d88893", 0.45), w.felted("c22c26", 0.45), w.felted("6a7640", 0.5), w.cloth(wood("6b422c")); PEG, SPOTS = w.cloth(wood("c39560")), w.cloth(spotted("3f66ae", "c6d6ee", 0.0170))
CREAMY, NIGHT = tuple(hexa("f6ecd8")), tuple(hexa("242d6c"))
for n, up, at in (("cap", "head", (0, 1.040, 0.0)), ("nose", "head", (0, 0.930, -0.185)), ("box", "chest", (-0.085, 0.47, -0.235))): w.bone(n, up, at)

# ---------------------------------------------------------------- body, corduroys and sneakers
turn = lambda P: np.arctan2(P[:, 0], -(P[:, 2] - np.interp(P[:, 1], (0.6, 0.78, 0.9), (0.0, -0.024, -0.05)))); throat = 1.05
def paint(P, N): return np.where(P[:, 1] < 0.46, CORD, np.where((np.abs(turn(P)) < throat) & (P[:, 1] > 0.5), w.belly, w.skin))
w.stand([(0, 1.000, -0.045, 0.062), (0, 0.930, -0.050, 0.080), (0, 0.860, -0.040, 0.082), (0, 0.790, -0.026, 0.073), (0, 0.720, -0.014, 0.075), (0, 0.660, 0.000, 0.092), (0, 0.550, 0.004, 0.112), (0, 0.450, 0.006, 0.128), (0, 0.400, 0.008, 0.138), (0, 0.370, 0.008, 0.095)], paint, flat=0.96, tris=4200)
for s in (-1, 1): w.sewn(w.body, w.around(np.linspace(0.70, 0.90, 26), s * throat))
for s in (-1, 1):
    hold = [(w.id("foot%d" % s), A(0.095 * s, 0.14, 0), A(0.095 * s, 0.05, -0.02)), (w.id("hips"), A(0.085 * s, 0.38, 0.01), A(0.085 * s, 0.24, 0.01))]
    leg = Chain([(0.072 * s, 0.400, 0.008, 0.076), (0.082 * s, 0.320, 0.006, 0.077), (0.088 * s, 0.220, 0.004, 0.072), (0.090 * s, 0.100, 0.002, 0.072)], many=60); trouser = lambda P, leg=leg: smax(leg(P), 0.110 - P[:, 1], 0.008)
    p = w.part(trouser, (-0.02 * s, 0.09, -0.11), (0.19 * s, 0.48, 0.12), 3400, hold, CORD, voxel=0.0040, folds=lambda P, s=s: 0.0021 * np.cos(30 * np.arctan2(P[:, 0] - 0.085 * s, -P[:, 2])) * (P[:, 1] > 0.15)); p.shape = trouser
    if s > 0: w.patch(p, (0.088, 0.245, 0.0), (0.18, 0.05, -1), lambda a: np.minimum(0.037 / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a))), 0.046), w.cloth(gingham("e8dcc4", "2b3468", 0.0145)), depth=0.11, color=STITCH["color"])
    c = A(0.090 * s, 0, 0.002); cuff = lambda P, c=c: smax(np.abs(np.hypot(P[:, 0] - c[0], P[:, 2] - c[2]) - 0.0745) - 0.0095, np.abs(P[:, 1] - 0.133) - 0.0265, 0.008)
    p = w.part(cuff, c + A(-0.10, 0.09, -0.10), c + A(0.10, 0.175, 0.10), 1500, hold[:1], CUFF, voxel=0.0040); a = np.linspace(0, 2 * np.pi, 90, endpoint=False); ring_ = np.stack([np.cos(a), 0 * a, np.sin(a)], 1); w.seam(p, c + ring_ * 0.0845 + A(0, 0.148, 0), closed=True, slant=0.0, gap=0.0165, length=0.0105, thick=0.0018, color=CREAMY)
    f0 = A(0.100 * s, 0, 0); low = lambda P, f0=f0: ((np.abs((P[:, 0] - f0[0]) / (0.074 - 0.010 * np.clip(P[:, 2] / 0.1, -0.2, 1))) ** 2.6 + np.abs((P[:, 2] + 0.040) / 0.124) ** 2.6) ** (1 / 2.6) - 1) * 0.074
    w.part(lambda P, low=low: smax(low(P), np.abs(P[:, 1] - 0.0185) - 0.0180, 0.008), f0 + A(-0.09, -0.01, -0.18), f0 + A(0.09, 0.05, 0.10), 1300, hold[:1], RUBBER, voxel=0.0042)
    boot = lambda P, f0=f0: smax(smin(ball(f0 + A(0, 0.036, -0.088), (0.067, 0.052, 0.068))(P), ball(f0 + A(0, 0.066, 0.016), (0.063, 0.066, 0.062))(P), 0.045), 0.024 - P[:, 1], 0.004)
    p = w.part(boot, f0 + A(-0.09, 0.01, -0.18), f0 + A(0.09, 0.15, 0.10), 2200, hold[:1], lambda P, N, f0=f0: np.where(P[:, 2] < -0.090 - 2.5 * (P[:, 0] - f0[0]) ** 2 * 4, RUBBER, NAVY), voxel=0.0040); p.shape = boot
    q = f0 + np.stack([0.074 * np.cos(a), 0 * a + 0.037, -0.040 + 0.122 * np.sin(a)], 1); w.seam(p, lay(boot, f0 + A(0, 0.040, -0.040) + 0 * q, unit(q - f0 - A(0, 0.040, -0.040)), far=0.2), closed=True, slant=0.0, gap=0.0150, length=0.0095, thick=0.0018, color=CREAMY)
    w.patch(p, f0 + A(0, 0.075, 0.018), (s, 0.1, 0.25), oval(0.019, 0.019), RUBBER, depth=0.10, color=CREAMY)
    eye = lambda x, z, f0=f0, boot=boot: lay(boot, (f0 + A(0, 0.045, z + 0.02))[None], unit(A(x * 12, 1, -0.6))[None], far=0.16)[0]
    for z in (-0.072, -0.052, -0.032):  # Cream laces, tied in a bow.
        k = np.linspace(-1, 1, 9); l, r = eye(-0.035, z), eye(0.035, z); m_ = eye(0, z); w.yarn(np.outer((1 - k) / 2, l) + np.outer((1 + k) / 2, r) + np.outer(1 - k * k, m_ - (l + r) / 2) + A(0, 0.004, -0.003), np.full(9, 0.0042), CREAMY, "foot%d" % s, up=(0, 1, -0.5), around=5)
    knot = eye(0, -0.040) + A(0, 0.010, -0.008)
    for o in (-1, 1): k = np.linspace(0, 2 * np.pi, 22); w.yarn(knot + np.stack([o * 0.030 * (1 - np.cos(k)) * 0.75, 0.010 * np.sin(k) + 0.006 * np.sin(k / 2), -0.012 * (1 - np.cos(k)) * 0.5 + 0.012 * np.sin(k)], 1), np.full(22, 0.0040), CREAMY, "foot%d" % s, around=5); k = np.linspace(0, 1, 8)[:, None]; w.yarn(knot + A(o * 0.030, -0.030, -0.034) * k + A(o * 0.012, 0.012, -0.010) * np.sin(k * np.pi), np.full(8, 0.0040), CREAMY, "foot%d" % s, around=5)
    w.lump("foot%d" % s, knot, 0.0080, RUBBER, 120, voxel=0.0028)

# ---------------------------------------------------------------- his guayabera: tucks, a placket, felt flowers
hem = lambda a: 0.372 + 0.020 * np.exp(-((np.abs(a) - 1.55) / 0.45) ** 2) + 0.018 * np.exp(-(a / 0.055) ** 2)
shirt, on = w.gown("chest", [(0.735, 0.072), (0.700, 0.096), (0.645, 0.120), (0.560, 0.131), (0.460, 0.149), (0.360, 0.170)], hem, 5, 0.0050, 0.0075, SHIRT, 6500, mid=lambda y: np.interp(y, (0.5, 0.72), (0.002, -0.006)))
a = np.linspace(-np.pi, np.pi, 300, endpoint=False); w.seam(shirt, on(a, hem(a) + 0.013), closed=True, slant=0.0, gap=0.0175, length=0.0115, thick=0.0019, color=CREAMY)
facing = lambda x, y: np.arcsin(np.clip(x / np.interp(y, (0.36, 0.46, 0.56, 0.645, 0.70), (0.170, 0.149, 0.131, 0.120, 0.096)), -1, 1)); lane = lambda x, y: on(facing(x, y), y); out = lambda x, y: np.stack([np.sin(facing(x, y)), 0 * y + 0.1, -np.cos(facing(x, y))], 1)
for x0 in (-0.022, 0.022): y = np.linspace(0.400, 0.640, 40); w.seam(shirt, lane(0 * y + x0, y), slant=0.0, gap=0.0165, length=0.0105, thick=0.0017, color=CREAMY)
for s in (-1, 1):
    for x0 in (0.036, 0.045, 0.108, 0.117): y = np.linspace(0.392, 0.640, 30); x = s * x0 * np.interp(y, (0.37, 0.64), (1.10, 0.84)); w.yarn(lane(x, y) + out(x, y) * 0.0005, np.full(30, 0.0034), tuple(hexa("c98c24")), "chest", up=out(x, y)[10], around=5)
    y = np.linspace(0.400, 0.655, 40); x = s * 0.077 * np.interp(y, (0.37, 0.64), (1.08, 0.90)); w.yarn(lane(x, y) + out(x, y) * 0.0015, np.full(40, 0.0028), tuple(hexa("5d6a38")), "chest", up=out(x, y)[10], around=5)
    for y0 in (0.628, 0.528, 0.428):
        x = s * 0.077 * np.interp(y0, (0.37, 0.64), (1.08, 0.90)); at, n = lane(A(x), A(y0))[0], out(A(x), A(y0))[0]; w.flower("chest", at + n * 0.002, n, 0.0295, RED, petals=6)
        if y0 < 0.6:
            for o in (-1, 1): at = lane(A(x + o * 0.014), A(y0 + 0.049))[0]; n = out(A(x), A(y0))[0]; side = unit(np.cross(A(0, 1, 0), n)); d = unit(-o * side * 0.9 + A(0, 0.5, 0)); d = d if (d[0] * o > 0) else unit(o * A(abs(side[0]), 0, 0) * 0.9 + A(0, 0.5, 0)); d = unit(d - n * (d @ n)); w.lump("chest", at, (0.0145, 0.0072, 0.0036), LEAF, 160, basis=np.stack([d, np.cross(n, d), n], 1), voxel=0.0026, lumps=0.0003)
for y0 in (0.598, 0.512, 0.426): at = lane(A(0.0), A(y0))[0]; w.button(at + A(0, 0, -0.003), (0, 0.06, -1), 0.0150, "chest", WOODEN, "2e1a12")
for s in (-1, 1):  # An open collar with pointed leaves, and a stand behind.
    o = [(0.000, -0.050), (0.030, -0.014), (0.062, 0.012), (0.050, 0.058), (0.010, 0.052), (-0.006, 0.0)]; n = unit(A(0.50 * s, 0.62, -0.66)); at = A(0.046 * s, 0.700, -0.083)
    f, _, cr = slab(at, (0.20 * s, 0.90, 0.35), n, [(x * (-1 if s > 0 else 1), y) for x, y in o], 0.0050, 0.0080); p = w.part(f, at - 0.10, at + 0.10, 900, [(w.id("chest"), at, at + A(0, 0, 1))], SHIRT, voxel=0.0036); w.seam(p, cr[0], closed=True, slant=0.0, gap=0.0150, length=0.0095, thick=0.0016, color=CREAMY)
ridge = lambda P: smax(np.abs(np.hypot(P[:, 0], P[:, 2] + 0.006) - 0.090 - 0.20 * (0.735 - P[:, 1])) * 0.9 - 0.0065, np.maximum(np.maximum(P[:, 1] - 0.752, 0.700 - P[:, 1]), -0.030 - P[:, 2]) * 0.8, 0.006)
p = w.part(ridge, (-0.13, 0.67, -0.06), (0.13, 0.78, 0.13), 1600, [(w.id("chest"), A(0, 0.7, 0), A(0, 0.71, 0))], SHIRT, voxel=0.0038)
w.bow("chest", (0, 0.684, -0.118), (0, 0.18, -1), 0.084, DENIM, fat=0.20)

# ---------------------------------------------------------------- sleeves, arms, and a clothes peg for his nose
for s in (-1, 1):
    m = A(s, 1, 1); run = w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.24 * s, 0.38, -0.04)); way = unit(A(0.60 * s, -0.80, 0)); end = A(0.196 * s, 0.560, 0)
    sleeve = Chain([(0.085 * s, 0.680, 0.0, 0.048), (0.140 * s, 0.640, 0.0, 0.062), (0.200 * s, 0.560, 0.0, 0.069), (0.215 * s, 0.540, 0.0, 0.070)], many=50); cut = lambda P, c=sleeve, way=way, end=end: smax(smax(c(P), (P - end) @ way, 0.008), -smax(c(P) + 0.011, -((P - end) @ way) - 0.022, 0.004), 0.003)
    p = w.part(cut, A(0.01, 0.48, -0.10) * m, A(0.31, 0.77, 0.10) * m, 2000, run[:1], SHIRT, voxel=0.0040); p.shape = cut; x, y, _ = (k[0] for k in frame(way[None])); k = np.linspace(0, 2 * np.pi, 80, endpoint=False); d = x * np.cos(k)[:, None] + y * np.sin(k)[:, None]
    for back in (0.014, 0.034): w.seam(p, lay(sleeve, np.tile(end - way * back, (80, 1)), d, far=0.12), closed=True, slant=0.0, gap=0.0165, length=0.0105, thick=0.0017, color=CREAMY)
    arm = Chain([(0.150 * s, 0.630, 0.0, 0.046), (0.196 * s, 0.555, 0.0, 0.050), (0.222 * s, 0.480, -0.008, 0.052), (0.234 * s, 0.415, -0.026, 0.050), (0.236 * s, 0.395, -0.036, 0.044)], many=80); p = w.part(arm, A(0.06, 0.31, -0.13) * m, A(0.33, 0.70, 0.09) * m, 1700, run, TEAL, voxel=0.0042, soft=0.026); u = np.linspace(0.10, arm.length[-1] - 0.01, 12); w.sewn(p, lay(arm, *arm.ray(u, 0 * u + (2.2 if s > 0 else -2.2))))
    for dx, dy, dz in ((0.026, 0.000, 0.004), (-0.004, -0.008, -0.010), (-0.034, 0.008, -0.004)): w.lump("arm%d_3" % s, A((0.238 + dx) * s, 0.372 + dy, -0.060 + dz), (0.0195, 0.0235, 0.0210), w.NAIL, 300, voxel=0.0034, lumps=0.0006)
for o in (-1, 1): b = A(-0.262, 0.570, 0.030 + 0.0052 * o); w.part(lambda P, b=b: smax(np.abs(P - b).max(1) * 0 + np.maximum(np.maximum(np.abs(P[:, 0] - b[0]) - 0.0065, np.abs(P[:, 1] - b[1]) - 0.034), np.abs(P[:, 2] - b[2]) - 0.0040), -np.hypot(P[:, 1] - b[1] - 0.012, P[:, 2] - b[2] - 0) - 1, 0.002), b - 0.045, b + 0.045, 260, [(w.id("arm-1_1"), b, b + A(0, .01, 0))], PEG, voxel=0.0026, lumps=0.0)
q = np.linspace(0, 2 * np.pi, 15); w.yarn(A(-0.262, 0.574, 0.030) + np.stack([0.0088 * np.cos(q), 0 * q, 0.0108 * np.sin(q)], 1), np.full(15, 0.0018), tuple(hexa("8a8a8c")), "arm-1_1", around=5)

# ---------------------------------------------------------------- tail
t = Chain([(0, 0.360, 0.080, 0.085), (0, 0.270, 0.150, 0.082), (0, 0.200, 0.215, 0.068), (0, 0.168, 0.290, 0.048), (0, 0.172, 0.355, 0.024), (0, 0.178, 0.378, 0.010)], many=90); p = w.part(t, (-0.11, 0.08, -0.02), (0.11, 0.47, 0.42), 1900, w.run("tail1", "tail2", "tail3", tip=(0, 0.175, 0.38)), lambda P, N: np.where(N[:, 1] < -0.5, w.belly, np.where(P[:, 2] > 0.24, TEAL, w.skin)), voxel=0.0044, soft=0.03); u = np.linspace(0.09, t.length[-1] - 0.03, 24); c_ = t.ray(u, 0 * u)[0]
for s in (-1, 1): w.sewn(p, lay(t, c_, unit(np.stack([0 * u + 0.90 * s, 0 * u - 0.43, 0 * u], 1)), far=0.2))
w.sewn(p, lay(t, c_, np.tile(unit(A(0, 0.8, 0.6)), (24, 1)), far=0.2))

# ---------------------------------------------------------------- head, and the nose
K_ = 0.00172; EYE = ((104, 459, 31.5), 25.0); AT = (0, 0.979, -0.100)
w.kin_face(AT, K_, head_of(crown=((140, 465, 0), (57, 66, 73)), snout=((66, 503, 0), (50, 34, 50)), jaw=((84, 524, 0), (60, 42, 63)), cheek=((110, 508, 52), (36, 33, 32)), bridge=((92, 476, 0), (34, 30, 18)), eye=EYE), EYE, [(11, 420), (18, 417), (25, 417), (32, 420), (39, 425), (47, 433)], HAIR, girth=(4.2, 6.2, 6.8, 6.5, 5.6, 3.6), lids=PINK, purse=(1.0, 9.0))
c = A(0, 0.916, -0.238); holes = lambda P: np.minimum(ball(c + A(0.017, 0.012, -0.044), (0.0065, 0.0100, 0.0100))(P), ball(c + A(-0.017, 0.012, -0.044), (0.0065, 0.0100, 0.0100))(P)); w.part(lambda P, c=c, holes=holes: smax(ball(c, (0.0540, 0.0515, 0.0500))(P), -holes(P), 0.006), c - 0.065, c + 0.065, 1800, [(w.id("nose"), c, c + A(0, .01, 0))], NOSE, voxel=0.0034, lumps=0.0016)

# ---------------------------------------------------------------- flat cap over a fringe of yarn
lean_ = np.radians(24); U = A(0, np.cos(lean_), np.sin(lean_)); F_ = A(0, np.sin(lean_), -np.cos(lean_)); B = np.stack([A(1, 0, 0), U, F_], 1); C = A(0, 1.084, 0.004)
flat = lambda P: (lambda Q: smin(smax((((Q[:, 0] / 0.130) ** 2 + (Q[:, 2] / 0.132) ** 2 + np.abs(Q[:, 1] / 0.064) ** 2) ** 0.5 - 1) * 0.064, -0.016 - Q[:, 1], 0.016), smax((((Q[:, 0] / 0.104) ** 2 + ((Q[:, 2] - 0.080) / 0.082) ** 2) ** 0.5 - 1) * 0.08, np.abs(Q[:, 1] + 0.012 + 0.9 * Q[:, 0] ** 2) - 0.0085, 0.007), 0.016))((P - C) @ B)
p = w.part(flat, (-0.16, 0.93, -0.19), (0.16, 1.19, 0.16), 2600, [(w.id("cap"), C, C + A(0, 0.01, 0))], CAPPED, voxel=0.0042, lumps=0.0016); k = np.linspace(0, 2 * np.pi, 120, endpoint=False); d = np.stack([np.sin(k), 0 * k, np.cos(k)], 1); w.seam(p, lay(flat, np.tile(C + U * 0.006, (120, 1)), d @ B.T, far=0.25), closed=True, slant=0.0, gap=0.0170, length=0.0110, thick=0.0018, color=CREAMY)
luck = np.random.default_rng(12)
for i, x in enumerate(np.linspace(-0.088, 0.074, 44)):  # A messy fringe of yarn under the peak.
    k = np.linspace(0, 1, 7)[:, None]; root = A(x * 0.8, 1.088 - 2.4 * x * x, -0.120 + 2.2 * x * x); drop = A(x * 0.45 - 0.016 + luck.normal(0, 0.010), -luck.uniform(0.014, 0.030), -0.026 + luck.normal(0, 0.006)); w.yarn(root + drop * k + A(0, 0.010, -0.010) * np.sin(k * np.pi), 0.0066 * np.array([1, 1, 1, 1, 1, 1, 0.8]), np.array(NIGHT) * luck.uniform(0.8, 1.4), "head", up=(0, 0.3, -1), around=5)
for i, b in enumerate(np.linspace(-1.75, 1.75, 44)):
    k = np.linspace(0, 1, 6)[:, None]; root = A(0.106 * np.sin(b), 1.005 - 0.012 * np.cos(b), -0.022 + 0.098 * np.cos(b)); w.yarn(root + A(0.030 * np.sin(b) + luck.normal(0, 0.006), -luck.uniform(0.050, 0.078), 0.026 * np.cos(b)) * k + A(0.010 * np.sin(b), 0, 0.012 * np.cos(b)) * np.sin(k * np.pi), 0.0066 * np.array([1, 1, 1, 1, 1, 0.8]), np.array(NIGHT) * luck.uniform(0.8, 1.4), "head", up=(np.sin(b), 0, np.cos(b)), around=5)
w.lump("head", (0, 1.006, 0.012), (0.092, 0.050, 0.072), HAIR, 600)

# ---------------------------------------------------------------- tissues, in a box of dotted felt
b = A(-0.085, 0.470, -0.235); p = w.part(lambda P, b=b: smax(smax(np.abs(P[:, 0] - b[0]) - 0.088, np.abs(P[:, 2] - b[2]) - 0.056, 0.008), np.abs(P[:, 1] - b[1]) - 0.054, 0.008), b - 0.11, b + 0.11, 900, [(w.id("box"), b, b + A(0, .01, 0))], SPOTS, voxel=0.0042); p.wrap = lambda P: np.stack([P[:, 0] + P[:, 2], P[:, 1] + 0.3 * P[:, 2]], 1); k = np.linspace(0, 2 * np.pi, 40); w.yarn(b + np.stack([0.046 * np.cos(k), 0 * k + 0.0545, 0.016 * np.sin(k)], 1), np.full(40, 0.0034), NIGHT, "box", around=5)
if __name__ == "__main__": w.finish()
