"""Tía Raya: Estela's aunt, glamour in stripes from her shoulders to her hem. Measured off her sheet.
python art/tia.py [atlas size]"""
from kin import *
from tailor import smooth

class Aunt(Kin):
    BONES = dict(hips=(0, 0.36, 0.0), chest=(0, 0.52, 0.0), neck=(0, 0.69, 0.005), head=(0, 0.80, 0.0))
    ARM = ((0.165, 0.620, 0.0), (0.222, 0.535, -0.012), (0.262, 0.455, -0.045)); TAIL = ((0, 0.33, 0.15), (0, 0.27, 0.25), (0.01, 0.29, 0.335)); FOOT = (0.066, 0.13, 0.015)
    def part(self, shape, lo, hi, *rest, **more): return super().part(shape, np.minimum(lo, hi), np.maximum(lo, hi), *rest, **more)

w = Aunt("tia", "c48e58", "f0d3a2", "ead9ba")
w.skin, w.belly = w.looped("cb9266", "f4dab2", 0.42, (1.06, 1.00, 0.92), (0.96, 0.98, 1.00)), w.looped("edd9c4", "fff2e4", 0.40, (1.04, 1.00, 0.97), (0.97, 0.98, 1.00))
BERRY, CREAM, DARK = w.looped("8c2f5a", "c0668c", 0.45), w.looped("ecdcc8", "fff4e4", 0.40, (1.04, 1.00, 0.97), (0.97, 0.98, 1.00)), w.felted("5c1838", 0.5)
SATIN, NET, LACE = w.cloth(plain("74193f", "a44a6e")), w.cloth(spotted("9c4a70", "5e2242", 0.0062)), w.felted("f4ead6", 0.25)
HAIR, TEALED, LIPS, BROW = w.felted("3e2230", 0.5), w.felted("74aeb4", 0.5), w.felted("93304f", 0.45), w.felted("35202a", 0.3)
BRASS, PEARL, AMBER, WOODEN = w.cloth(wood("d9a13a")), w.cloth(wood("f8dfd0")), w.cloth(wood("edb92e")), w.cloth(wood("a9693c"))
LACY, DYED, YARN = tuple(hexa("f6ecd8")), tuple(hexa("842848")), tuple(hexa("4c2a38"))
for n, up, at in (("skirt", "hips", (0, 0.45, 0.0)), ("crest", "head", (0, 1.06, 0.18)), ("fan", "arm1_3", (0.275, 0.425, -0.075)), ("bag", "arm-1_2", (-0.245, 0.49, -0.03))): w.bone(n, up, at)
ROUND = 30; turn = lambda P: np.arctan2(P[:, 0], -P[:, 2]); stripe = lambda a, n=ROUND: np.where(np.floor(a * n / (2 * np.pi) + 0.5).astype(int) % 2 == 0, CREAM, BERRY)

# ---------------------------------------------------------------- body, legs and heels
throat = 1.0
def paint(P, N): return np.where((np.abs(turn(P)) < throat) & (P[:, 1] > 0.5), w.belly, w.skin)
w.stand([(0, 0.965, 0.020, 0.060), (0, 0.900, 0.010, 0.080), (0, 0.830, 0.004, 0.074), (0, 0.765, 0.008, 0.062), (0, 0.700, 0.006, 0.070), (0, 0.640, -0.006, 0.106), (0, 0.575, -0.016, 0.130), (0, 0.500, 0.000, 0.120), (0, 0.420, 0.006, 0.150), (0, 0.340, 0.008, 0.160), (0, 0.290, 0.008, 0.130)], paint, flat=1.0, tris=4200)
for s in (-1, 1): w.sewn(w.body, w.around(np.linspace(0.62, 0.83, 26), s * throat))
w.sewn(w.body, w.around(np.linspace(0.61, 0.80, 24), 0.0))
for s in (-1, 1):
    f0 = A(0.066 * s, 0, 0); leg = Chain([(0.066 * s, 0.33, 0.015, 0.060), (0.066 * s, 0.22, 0.016, 0.054), (0.066 * s, 0.13, 0.024, 0.044), (0.066 * s, 0.075, 0.026, 0.038)], many=40); hold = [(w.id("foot%d" % s), A(0.066 * s, 0.13, 0.015), A(0.066 * s, 0.05, 0)), (w.id("hips"), A(0.066 * s, 0.33, 0.01), A(0.066 * s, 0.20, 0.01))]
    p = w.part(leg, (0.0, 0.02, -0.06), (0.14 * s, 0.40, 0.10), 900, hold, w.skin, voxel=0.0042); y = np.linspace(0.11, 0.24, 11); w.sewn(p, lay(leg, np.stack([0 * y + 0.066 * s, y, 0 * y + 0.018], 1), np.tile(A(0, 0, -1), (11, 1)), far=0.15))
    last = lambda P, f0=f0: smin(ball(f0 + A(0, 0.030, -0.052), (0.040, 0.030, 0.050))(P), smin(ball(f0 + A(0, 0.052, 0.004), (0.034, 0.034, 0.045))(P), ball(f0 + A(0, 0.076, 0.046), (0.036, 0.042, 0.038))(P), 0.025), 0.025)
    w.part(lambda P, g=last, f0=f0: smax(smax(g(P), 0.004 - P[:, 1], 0.004), -ball(f0 + A(0, 0.115, 0.000), (0.0295, 0.060, 0.056))(P), 0.004), f0 + A(-0.06, -0.01, -0.12), f0 + A(0.06, 0.14, 0.11), 1500, hold[:1], SATIN, voxel=0.0032, lumps=0.0002)
    w.cord("foot%d" % s, [(0.066 * s, 0.060, 0.062, 0.0210), (0.066 * s, 0.030, 0.066, 0.0140), (0.066 * s, 0.004, 0.066, 0.0125)], SATIN, 300, voxel=0.0032, lumps=0.0)
    at = lay(last, (f0 + A(0, 0.030, -0.060))[None], A(0, 1, -0.55)[None], far=0.1)[0]; n = unit(A(0, 1, -0.55)); w.bow("foot%d" % s, at + n * 0.006, n, 0.036, SATIN, up=(0, 0.5, 1)); w.lump("foot%d" % s, at + n * 0.016, 0.0085, PEARL, 180, voxel=0.0026, lumps=0.0); q = np.linspace(0, 2 * np.pi, 25); x, up, _ = (k[0] for k in frame(n[None])); w.yarn(at + n * 0.014 + 0.0095 * (x * np.cos(q)[:, None] + up * np.sin(q)[:, None]), np.full(25, 0.0021), tuple(GOLD), "foot%d" % s, up=n, around=5)

# ---------------------------------------------------------------- the dress: a quilted bell in stripes over gathered net
def hem(a): return 0.240 - 0.030 * np.abs(np.sin(5 * a)) ** 0.8
STRIPED = lambda P, N: stripe(turn(P))
bell, on = w.gown("skirt", [(0.505, 0.126), (0.455, 0.150), (0.400, 0.196), (0.330, 0.240), (0.200, 0.300)], hem, ROUND / 2, 0.0050, 0.0085, STRIPED, 8000)
for (top, r0, r1, low, waves, deep), fabric in (((0.300, 0.222, 0.296, 0.150, 31, 0.0125), NET), ((0.290, 0.205, 0.276, 0.138, 27, 0.0110), NET)): w.gown("skirt", [(top, r0), ((top + low) / 2, (r0 + r1) / 2), (low, r1)], lambda a, low=low: low + 0.002 * np.cos(a * 60), waves, deep, 0.0028, fabric, 6500, voxel=0.0036)
a = np.linspace(-np.pi, np.pi, 520, endpoint=False); q = on(a, hem(a)); w.yarn(np.concatenate([q, q[:1]]), np.full(521, 0.0068), DYED, "skirt", around=6)
q = on(a, hem(a) + 0.015); out_ = np.stack([np.sin(a), 0 * a + 0.25, -np.cos(a)], 1); w.beads(q, out_, "skirt", size=0.0060, gap=0.0165, closed=True); w.beads(q + A(0, 0.0105, 0), out_, "skirt", size=0.0036, gap=0.0165, closed=True, color=hexa("fbe3a0"))
for i in range(10):  # Gold running stitches up the quilting, where the scallops meet.
    k = np.linspace(0.285, 0.385, 14); w.seam(bell, on(0 * k + i * np.pi / 5, k), gap=0.017, length=0.0100, thick=0.0015, color=GOLD)
neck = lambda a: 0.655 - 0.085 * np.clip(1 - np.abs(a) / 0.72, 0, 1) ** 0.75 + 0.016 * np.exp(-(a / 0.10) ** 2) * 0
bodice = lambda P: smax(w.trunk(P) - 0.013, np.maximum(P[:, 1] - neck(turn(P)), 0.485 - P[:, 1]) * 0.9, 0.007); top_ = w.part(bodice, (-0.20, 0.46, -0.21), (0.20, 0.70, 0.19), 4200, w.spine, STRIPED, voxel=0.0042, lumps=0.0010)
a = np.linspace(-np.pi, np.pi, 260, endpoint=False); q = w.around(neck(a) - 0.002, a, lambda P: w.trunk(P) - 0.014); t_ = np.arange(260) * 2 * np.pi / 260 * 48; w.yarn(np.concatenate([q, q[:1]]) + np.concatenate([A(0, 1, 0) * (0.0042 * np.abs(np.sin(t_ / 2)))[:, None], [A(0, 0, 0)]]), np.full(261, 0.0042), LACY, "chest", around=5)
band = lambda P: smax(np.abs(np.hypot(P[:, 0], P[:, 2]) - 0.137) - 0.0055, np.abs(P[:, 1] - 0.497 - 0.0012 * np.sin(P[:, 0] * 90)) - 0.0165, 0.005)
w.part(band, (-0.17, 0.46, -0.17), (0.17, 0.53, 0.17), 1500, [(w.id("chest"), A(0, 0.5, 0), A(0, 0.51, 0))], SATIN, voxel=0.0036, lumps=0.0003)
w.bow("hips", (0, 0.498, 0.156), (0, 0.52, 1), 0.112, SATIN, tails=0.200)
def brooch(bone, at, n, size):
    at, n = A(*at), unit(A(*n)); x, up, _ = (k[0] for k in frame(n[None])); B = np.stack([x, up, n], 1); w.lump(bone, at, (size, size, size * 0.34), BRASS, 500, basis=B, voxel=0.0028, lumps=0.0002); w.lump(bone, at + n * size * 0.28, size * 0.46, PEARL, 300, voxel=0.0028, lumps=0.0)
    for r, m, s_ in ((0.66, 16, 0.11), (0.95, 24, 0.10)): q = np.linspace(0, 2 * np.pi, 90, endpoint=False); w.beads(at + n * size * (0.24 if r < 0.8 else 0.10) + r * size * (x * np.cos(q)[:, None] + up * np.sin(q)[:, None]), np.tile(n, (90, 1)), bone, size=size * s_, gap=2 * np.pi * r * size / m, closed=True)
brooch("chest", (0, 0.497, -0.147), (0, 0.05, -1), 0.031)

# ---------------------------------------------------------------- puffed sleeves, arms and hands
for s in (-1, 1):
    m = A(s, 1, 1); c = A(0.182, 0.612, -0.002) * m; way = unit(A(0.62 * s, -0.78, -0.10)); x, y, _ = (k[0] for k in frame(way[None]))
    def puff(P, c=c, way=way, x=x, y=y): d = P - c; h = d @ way; u, v = d @ x, d @ y; a = np.arctan2(v, u); return (np.sqrt((h / 0.070) ** 2 + (np.hypot(u, v) / (0.080 + 0.0035 * np.cos(14 * a) * np.clip(np.abs(h) / 0.05, 0.25, 1))) ** 2) - 1) * 0.062
    run = w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.28 * s, 0.41, -0.08))
    w.part(puff, c - 0.105, c + 0.105, 1900, run[:1], lambda P, N, c=c, x=x, y=y: stripe(np.arctan2((P - c) @ y, (P - c) @ x), 14), voxel=0.0042)
    k = np.linspace(0, 2 * np.pi, 160); e = c + way * 0.060; w.yarn(e + (x * np.cos(k)[:, None] + y * np.sin(k)[:, None]) * (0.048 + 0.0045 * np.cos(k * 20))[:, None] + way * (0.0045 * np.sin(k * 20))[:, None], np.full(160, 0.0062), LACY, "arm%d_1" % s, up=way, around=5); w.yarn(e - way * 0.008 + (x * np.cos(k)[:, None] + y * np.sin(k)[:, None]) * 0.0475, np.full(160, 0.0055), LACY, "arm%d_1" % s, up=way, around=5)
    n = unit(A(0.30 * s, 0.62, -0.74)); w.button(c + n * 0.0810, n, 0.0290, "arm%d_1" % s, WOODEN, "5a3420")
    arm = Chain([(0.180 * s, 0.600, 0.0, 0.040), (0.222 * s, 0.535, -0.012, 0.045), (0.250 * s, 0.482, -0.032, 0.042), (0.266 * s, 0.445, -0.052, 0.036), (0.272 * s, 0.428, -0.064, 0.030)], many=80)
    p = w.part(arm, A(0.10, 0.36, -0.13) * m, A(0.34, 0.66, 0.07) * m, 1700, run, w.skin, voxel=0.0040, soft=0.026); u = np.linspace(0.07, arm.length[-1] - 0.01, 13); w.sewn(p, lay(arm, *arm.ray(u, 0 * u + (2.3 if s > 0 else -2.3))))
    for dx, dy, dz, r in ((0.022, -0.030, -0.018, 0.0165), (0.000, -0.036, -0.026, 0.0170), (-0.026, -0.022, -0.030, 0.0140)):
        b = A((0.272 + dx) * s, 0.428 + dy, -0.064 + dz); a_ = A((0.270 + dx * 0.4) * s, 0.436, -0.058); d = unit(b - a_); w.cord("arm%d_3" % s, [(*a_, r), (*b, r * 0.92)], w.skin, 260, voxel=0.0034); w.lump("arm%d_3" % s, b + d * r * 0.72, r * 0.52, w.NAIL, 120, voxel=0.0026, lumps=0.0003)

# ---------------------------------------------------------------- tail, with a scrap of flowered cotton
t = Chain([(0, 0.365, 0.100, 0.100), (0.000, 0.280, 0.230, 0.100), (0.014, 0.240, 0.330, 0.082), (0.034, 0.272, 0.415, 0.054), (0.046, 0.330, 0.458, 0.018)], many=90)
p = w.part(t, (-0.14, 0.12, -0.02), (0.18, 0.50, 0.52), 2000, w.run("tail1", "tail2", "tail3", tip=(0.03, 0.35, 0.39)), lambda P, N: np.where(N[:, 1] < -0.45, w.belly, w.skin), voxel=0.0044, soft=0.03); u = np.linspace(0.12, t.length[-1] - 0.03, 26); c_ = t.ray(u, 0 * u)[0]
for s in (-1, 1): w.sewn(p, lay(t, c_, unit(np.stack([0 * u + 0.88 * s, 0 * u - 0.47, 0 * u], 1)), far=0.2))
w.sewn(p, lay(t, c_, np.tile(A(0, 1, 0.25), (26, 1)), far=0.2))
for s in (-1, 1): w.patch(p, (0.010, 0.262, 0.300), (s, 0.25, 0.1), lambda a: np.minimum(0.031 / np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a))), 0.039), w.cloth(cotton("f0e4d0", "b5476b", "6a7a4a", "7a5a8a")), depth=0.10, color=STITCH["color"])

# ---------------------------------------------------------------- head, lips, lashes
K_ = 0.00170; EYE = ((104, 459, 43.5), 22.5); AT = (0, 0.905, -0.060)
w.kin_face(AT, K_, head_of(crown=((132, 455, 0), (46, 62, 72)), snout=((60, 500, 0), (54, 27, 36)), jaw=((80, 515, 0), (60, 28, 52)), cheek=((108, 500, 52), (30, 27, 30)), bridge=((90, 474, 0), (35, 28, 17)), eye=EYE), EYE, [(15, 420), (22, 411), (30, 406), (39, 406), (48, 411), (56, 420)], BROW, girth=(1.3, 2.1, 2.6, 2.6, 2.0, 1.0), lash="1a1216", lids=TEALED, stretch=(1.16, 0.90, 0.83), lips=(LIPS,), purse=(1.25, 2.0))
for s in (-1, 1):
    e, n = w.eyes[(s + 1) // 2], "lr"[(s + 1) // 2]; R_ = EYE[1] * K_
    for b, l in ((0.30, 0.013), (0.55, 0.018), (0.78, 0.023), (1.00, 0.026), (1.20, 0.025)): d = unit(A(s * np.sin(b), np.cos(b), -0.30)); q = np.linspace(0, 1, 6); w.yarn(e + d * (R_ * 1.06 + l * q)[:, None] + A(0.25 * s, 0.5, -0.6) * (0.011 * q ** 2)[:, None], 0.0030 * np.array([1, 1, 0.95, 0.8, 0.55, 0.2]), tuple(hexa("1a1216")), "lid_" + n, up=(0, 0.2, 1), around=4)
    w.lump("head", (0.107 * s, 0.858, -0.040), 0.0072, BROW, 120, voxel=0.0024, lumps=0.0)
    c = A(0.118 * s, 0.800, 0.020); n = A(s, 0.0, -0.30); brooch_n = unit(n); x, up, _ = (k[0] for k in frame(brooch_n[None])); B = np.stack([x, up, brooch_n], 1)
    w.lump("head", c, (0.0330, 0.0330, 0.0120), BRASS, 500, basis=B, voxel=0.0030, lumps=0.0002); w.lump("head", c + brooch_n * 0.008, (0.0200, 0.0200, 0.0120), AMBER, 320, basis=B, voxel=0.0028, lumps=0.0); q = np.linspace(0, 2 * np.pi, 90, endpoint=False); w.beads(c + brooch_n * 0.008 + 0.0265 * (x * np.cos(q)[:, None] + up * np.sin(q)[:, None]), np.tile(brooch_n, (90, 1)), "head", size=0.0034, gap=0.0075, closed=True)
for a in np.linspace(0, 2 * np.pi, 19)[:-1]: w.lump("neck", (0.100 * np.sin(a), 0.692 - 0.030 * np.cos(a), -0.008 - 0.108 * np.cos(a)), 0.0180, AMBER, 220, voxel=0.0032, lumps=0.0)

# ---------------------------------------------------------------- her hair: ropes of yarn wound into a beehive, a satin band, and the crest it hides
def rope(line, r, tone, key, up, twist=0.052):
    """Two plies of yarn twisted together along a line."""
    at, along = resample(np.asarray(line, F), 0.0085); up = np.broadcast_to(np.asarray(up, F), (len(line), 3))[cKDTree(line).query(at)[1]]; x = unit(np.cross(along, up)); y = np.cross(x, along); f = np.arange(len(at)) * 0.0085 * 2 * np.pi / twist
    for k in (0, np.pi): w.yarn(at + (x * np.cos(f + k)[:, None] + y * np.sin(f + k)[:, None]) * r * 0.52, np.full(len(at), r * 0.60), np.asarray(tone) * w.luck.uniform(0.85, 1.25), key, up=y, around=5)
cap, hive = ((0, 0.925, 0.046), (0.113, 0.120, 0.098)), ((0, 1.072, 0.095), (0.116, 0.092, 0.114))
w.lump("head", *cap, HAIR, 1100); w.lump("head", *hive, HAIR, 1100)
def coils(body, axis, angles, r, lo=0.0, hi=2 * np.pi, clip=None):
    c, R_ = A(*body[0]), A(*body[1]); z = unit(A(*axis)); x, y, _ = (k[0] for k in frame(z[None]))
    for i, b in enumerate(angles):
        q = np.linspace(lo, hi, 90) + i * 1.3; d = (x * np.cos(q)[:, None] + y * np.sin(q)[:, None]) * np.sin(b) + z * np.cos(b); p = c + d * (R_ + r * 0.5); p = p + z * (0.006 * np.sin(q * 2 + i))[:, None]
        rope(p, r, YARN, "head", d)
coils(cap, (0, 0.18, 1), np.linspace(1.62, 0.18, 8), 0.0125); coils(hive, (0, 0.93, 0.36), np.linspace(2.0, 0.16, 12), 0.0125)
n = unit(A(0, 0.74, 0.67)); d0 = n @ A(0, 1.050, -0.020); both = lambda P: smin(ball(*cap)(P), ball(*hive)(P), 0.02)
w.part(lambda P, n=n, d0=d0: smax(np.abs(both(P) - 0.0215) - 0.0042, np.abs(P @ n - d0 - 0.002 * np.sin(P[:, 0] * 70)) - 0.0135, 0.005), (-0.16, 0.86, -0.12), (0.16, 1.14, 0.24), 2200, [(w.id("head"), A(0, 1, 0), A(0, 1.01, 0))], SATIN, voxel=0.0038, lumps=0.0003)
c = A(-0.136, 1.000, 0.018); n = A(-1, 0.05, -0.25); w.bow("head", c + A(0.002, -0.022, 0.006), n, 0.066, SATIN, tails=0.070, up=(0, 1, 0.3)); brooch("head", c + A(-0.012, 0.010, -0.006), n, 0.025)
crest = [(0, 1.085, 0.170, 0.058), (0, 1.088, 0.222, 0.050), (0, 1.055, 0.272, 0.039), (0, 1.000, 0.300, 0.026), (0, 0.950, 0.304, 0.011)]; c_ = Chain(crest, many=80)
p = w.part(c_, (-0.08, 0.90, 0.08), (0.08, 1.17, 0.36), 1100, [(w.id("crest"), A(0, 1.08, 0.2), A(0, 1.0, 0.3))], w.skin, voxel=0.0040); u = np.linspace(0.06, c_.length[-1] - 0.02, 14); w.sewn(p, lay(c_, *c_.ray(u, 0 * u + np.pi)))

# ---------------------------------------------------------------- her folding fan and her purse
h = A(0.275, 0.425, -0.085); FOLDS = 14; SPREAD = 1.28
def fan(P, h=h):
    d = P - h; r = np.hypot(d[:, 0], d[:, 1]); a = np.arctan2(d[:, 0], d[:, 1]); fold = np.abs(((a / (2 * SPREAD) * FOLDS) % 1.0) - 0.5) * 2; return smax(np.abs(d[:, 2] - 0.010 * (fold - 0.5) * np.clip(r / 0.14, 0, 1.2)) * 0.8 - 0.0026, np.maximum(np.maximum(r - 0.150, 0.056 - r), (np.abs(a) - SPREAD) * 0.10), 0.002)
w.part(fan, h + A(-0.16, -0.01, -0.03), h + A(0.16, 0.17, 0.03), 2600, [(w.id("fan"), h, h + A(0, .01, 0))], lambda P, N: np.where(np.floor((np.arctan2(P[:, 0] - h[0], P[:, 1] - h[1]) / (2 * SPREAD) + 0.5) * FOLDS).astype(int) % 2 == 0, BERRY, CREAM), voxel=0.0028, lumps=0.0002)
for a in np.linspace(-SPREAD, SPREAD, FOLDS + 1): d = A(np.sin(a), np.cos(a), 0); w.yarn(h + d * np.linspace(0, 0.075, 4)[:, None] + A(0, 0, -0.004), np.array([0.0028, 0.0026, 0.0024, 0.0016]), tuple(GOLD), "fan", up=(0, 0, 1), around=4)
a = np.linspace(-SPREAD, SPREAD, 120); w.beads(h + 0.153 * np.stack([np.sin(a), np.cos(a), 0 * a], 1), A(0, 0, -1), "fan", size=0.0048, gap=0.0115); w.lump("fan", h + A(0, 0, -0.004), 0.0085, BRASS, 140, voxel=0.0028, lumps=0.0)
b = A(-0.262, 0.330, -0.040)
def purse(P, b=b): d = P - b; k = np.clip((0.045 - d[:, 1]) / 0.09, 0, 1); return ((np.abs(d[:, 2] / (0.062 + 0.018 * k)) ** 2.6 + np.abs(d[:, 1] / 0.050) ** 2.6 + np.abs(d[:, 0] / (0.020 + 0.016 * k)) ** 2.2) ** (1 / 2.5) - 1) * 0.030
w.part(purse, b - 0.10, b + 0.10, 1500, [(w.id("bag"), b, b + A(0, .01, 0))], lambda P, N, b=b: np.where(np.floor((P[:, 2] - b[2]) / 0.0155 + 0.5).astype(int) % 2 == 0, CREAM, BERRY), voxel=0.0036); q = np.linspace(-1, 1, 24)
w.yarn(b + np.stack([0 * q, 0.046 + 0.006 * (1 - q * q), 0.066 * q], 1), np.full(24, 0.0058), tuple(GOLD), "bag", around=6); w.lump("bag", b + A(-0.016, 0.046, 0), 0.0105, PEARL, 180, voxel=0.0028, lumps=0.0)
q = np.linspace(0, np.pi, 30); w.yarn(b + np.stack([0 * q + 0.004, 0.050 + 0.110 * np.sin(q), -0.055 * np.cos(q)], 1), np.full(30, 0.0055), DYED, "bag", around=6)
if __name__ == "__main__": w.finish()
