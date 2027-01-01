"""Abuela Chelo: Estela's grandmother, a lilac stegosaurus in a crocheted shawl and an embroidered Sunday dress. Measured off her sheet.
python art/abuela.py [atlas size]"""
from kin import *
from tailor import smooth

class Grandmother(Kin):
    BONES = dict(hips=(0, 0.28, 0.01), chest=(0, 0.46, 0.0), neck=(0, 0.63, -0.04), head=(0, 0.755, -0.065))
    ARM = ((0.170, 0.555, 0.010), (0.228, 0.480, -0.015), (0.245, 0.405, -0.065)); TAIL = ((0, 0.25, 0.22), (0, 0.20, 0.31), (0, 0.215, 0.38)); FOOT = (0.085, 0.12, 0.0)
    def part(self, shape, lo, hi, *rest, **more): return super().part(shape, np.minimum(lo, hi), np.maximum(lo, hi), *rest, **more)

w = Grandmother("abuela", "93859c", "dccac0", "f0dac8")
w.belly = w.looped("f2dccb", "fff2e6", 0.40, (1.04, 1.00, 0.97), (0.97, 0.98, 1.00))
LINEN, LACE, EYELET = w.cloth(plain("efe4cf", "fffaf0")), w.felted("f4ead6", 0.25), w.cloth(spotted("f4ead6", "b9a888", 0.0088))
WINE, DEEP, PINK = w.felted("a8566a", 0.40), w.felted("6e3242", 0.4), w.felted("d57f86", 0.45); MAUVE = w.looped("9a5a68", "c48d92", 0.5)
HAIR, SHADE = w.felted("fff1e8", 0.15), w.felted("ead9cc", 0.3); TEAL = w.cloth(plain("0f5256", "2f8084")); SOLE = w.cloth(wood("8a6a44")); BRASS, PEARL, WOODEN = w.cloth(wood("d9a13a")), w.cloth(wood("f8dfd0")), w.cloth(wood("a9693c"))
YELLOW, ROSE, GREEN = w.felted("e09a2c", 0.4), w.felted("d9788c", 0.4), w.felted("5f6b3c", 0.5); BLUSHED = w.felted("b894a8", 0.6)
yarn_ = {n: tuple(hexa(c)) for n, c in dict(wine="9c5264", pink="d98890", lace="f6ecd8", pearl="f6e6d8", leaf="5f6b3c", teal="1d6a6e", hair="fff4ec", gold="eab040", lash="1d1512").items()}
for n, up, at in (("bun", "head", (0, 0.985, 0.0)), ("cushion", "chest", (-0.235, 0.36, -0.145)), ("needle1", "arm1_3", (0.245, 0.36, -0.13))): w.bone(n, up, at)

# ---------------------------------------------------------------- body, legs and slippers
throat = 0.90
def paint(P, N): a = np.abs(np.arctan2(P[:, 0], -(P[:, 2] + 0.06))); return np.where(a < throat, w.belly, w.skin)
w.stand([(0, 0.900, -0.060, 0.070), (0, 0.800, -0.066, 0.086), (0, 0.700, -0.064, 0.094), (0, 0.620, -0.045, 0.108), (0, 0.550, -0.018, 0.145), (0, 0.450, 0.000, 0.185), (0, 0.340, 0.008, 0.215), (0, 0.270, 0.010, 0.190)], paint, flat=0.97, tris=5200)
y = np.linspace(0.57, 0.80, 40)
for s in (-1, 1): w.sewn(w.body, w.around(y, s * throat))
for s in (-1, 1):
    f0 = A(0.088 * s, 0, 0); leg = Chain([(0.080 * s, 0.24, 0.006, 0.066), (0.086 * s, 0.15, 0.002, 0.060), (0.088 * s, 0.085, -0.002, 0.062), (0.088 * s, 0.060, -0.010, 0.060)], many=40); hold = [(w.id("foot%d" % s), A(0.088 * s, 0.12, 0), A(0.088 * s, 0.04, -0.02)), (w.id("hips"), A(0.08 * s, 0.30, 0), A(0.08 * s, 0.20, 0))]
    p = w.part(lambda P, leg=leg: smax(leg(P), 0.02 - P[:, 1], 0.01), A(0.0, 0.0, -0.10) * A(s, 1, 1), A(0.18, 0.33, 0.10) * A(s, 1, 1), 900, hold, w.skin, voxel=0.0042); y = np.linspace(0.07, 0.15, 8); w.sewn(p, lay(leg, np.stack([0 * y + 0.087 * s, y, 0 * y], 1), np.tile(A(0.3 * s, 0, -1), (8, 1)), far=0.15))
    shoe = lambda P, f0=f0: smin(ball(f0 + A(0, 0.036, -0.066), (0.073, 0.046, 0.072))(P), ball(f0 + A(0, 0.036, 0.022), (0.066, 0.046, 0.066))(P), 0.03)
    w.part(lambda P, g=shoe, leg=leg, f0=f0: smax(smax(g(P), 0.010 - P[:, 1], 0.004), -(smax(leg(P) - 0.001, f0[2] - 0.040 - P[:, 2], 0.02)), 0.004), f0 + A(-0.1, 0, -0.16), f0 + A(0.1, 0.11, 0.11), 1500, hold[:1], TEAL, voxel=0.0036, lumps=0.0005)
    w.part(lambda P, g=shoe: smax(g(P) - 0.003, np.abs(P[:, 1] - 0.007) - 0.0065, 0.003), f0 + A(-0.1, -0.01, -0.16), f0 + A(0.1, 0.04, 0.11), 500, hold[:1], SOLE, voxel=0.0036, lumps=0.0)
    c = f0 + A(0.010 * s, 0.088, -0.095); luck = np.random.default_rng(3 + s)  # A pompom of cut yarn.
    w.lump("foot%d" % s, c, 0.016, TEAL, 200)
    for d in unit(luck.normal(0, 1, (230, 3))): w.yarn(c + d * np.linspace(0.008, 0.034 * luck.uniform(0.93, 1.05), 3)[:, None], np.array([0.0012, 0.0017, 0.0013]), np.array(yarn_["teal"]) * luck.uniform(0.7, 1.7), "foot%d" % s, up=np.cross(d, A(0.3, 0.5, 0.8)), around=3)
    for x, z in ((-0.045, -0.090), (0.050, -0.080), (0.0, -0.130)): p = lay(shoe, (f0 + A(x, 0.03, z))[None], A(0, 1, -0.25)[None], far=0.1); w.beads(np.concatenate([p, p + 1e-4]), A(0, 1, -0.25), "foot%d" % s, size=0.0058, gap=1)

# ---------------------------------------------------------------- dress: linen, gathered lace, felt flowers
mid = lambda y: np.interp(y, (0.50, 0.62, 0.72), (0.004, -0.022, -0.050))
def round_(P): v = P[:, 2] - mid(P[:, 1]); return np.arctan2(P[:, 0], -v), np.hypot(P[:, 0], v)
def gown(name, rows, low, waves, deep, thick, fabric, tris, voxel=0.0046):
    y0, r0 = A(*[r[0] for r in rows])[::-1], A(*[r[1] for r in rows])[::-1]; top, base = rows[0][0], rows[-1][0]
    def out(y, a): k = np.clip((top - y) / (top - base), 0, 1.1); return interp(y, y0, r0) + deep * k ** 1.2 * np.cos(waves * a + 0.9 * np.sin(2 * a + 1) + 0.6 * np.sin(3 * a))
    def shape(P): a, r = round_(P); return smax(np.abs((r - out(P[:, 1], a)) * 0.82) - thick, np.maximum(P[:, 1] - top, low(a) - P[:, 1]), 0.006)
    m = max(r0) + deep + 0.03; p = w.part(shape, (-m, base - 0.05, -m), (m, top + 0.02, m), tris, [(w.id("hips"), A(0, top, 0), A(0, base, 0))], fabric, voxel=voxel, lumps=0.0006)
    p.wrap = lambda P: np.stack([round_(P)[0] * max(r0), P[:, 1]], 1)
    on = lambda a, y: np.stack([np.sin(a) * (out(y, a) + thick / 0.82), 0 * a + y, mid(0 * a + y) - np.cos(a) * (out(y, a) + thick / 0.82)], 1); return p, on
dress, cloth_ = gown("dress", [(0.540, 0.155), (0.46, 0.205), (0.36, 0.246), (0.215, 0.284)], lambda a: 0.208, 15, 0.0060, 0.008, LINEN, 6500)
for (top, r0, r1, r2, low, waves, deep), fabric in (((0.232, 0.276, 0.296, 0.312, 0.128, 17, 0.0190), EYELET), ((0.240, 0.290, 0.302, 0.310, 0.196, 30, 0.0060), LACE)):
    p, on = gown("lace", [(top, r0), ((top + low) / 2, r1), (low, r2)], lambda a, low=low: low + 0.0045 * np.abs(np.sin(a * 52)), waves, deep, 0.0036, fabric, 7000, 0.0038)
    a = np.linspace(-np.pi, np.pi, 420, endpoint=False); q = on(a, low + 0.0055 + 0.0045 * np.abs(np.sin(a * 52)))
    w.yarn(np.concatenate([q, q[:1]]), np.full(421, 0.0017), yarn_["lace"], "hips", around=4)
a = np.linspace(-np.pi, np.pi, 300, endpoint=False); top_ = on(a, 0.236); w.beads(top_ + A(0, 1, 0) * (0.0035 * np.sin(a * 23))[:, None], np.stack([np.sin(a), 0 * a, -np.cos(a)], 1), "hips", size=0.0058, gap=0.0265, closed=True); w.beads(top_ - A(0, 0.010, 0), np.stack([np.sin(a), 0 * a, -np.cos(a)], 1), "hips", size=0.0042, gap=0.0215, closed=True, color=yarn_["lace"])
def sprig(a, y, *what, size=1.0):
    """Felt flowers sewn on the dress, each (kind, across, up) from the foot of the stem."""
    foot = cloth_(np.array([a]), y)[0]; n = A(np.sin(a), 0.12, -np.cos(a)); luck = np.random.default_rng(int(abs(a) * 100) + 3)
    for kind, x, up in what:
        b = a + x * size / 0.26; at = cloth_(np.array([b]), y + up * size)[0]; n = A(np.sin(b), 0.14, -np.cos(b)); k = np.linspace(0, 1, 7)[:, None]
        stem = cloth_(a + (b - a) * k[:, 0] ** 1.5, 0); stem = np.stack([cloth_(np.array([a + (b - a) * q ** 1.6]), y + up * size * q)[0] for q in k[:, 0]]); w.yarn(stem, np.full(7, 0.0016), yarn_["leaf"], "hips", up=n, around=4)
        if kind == "big": w.flower("hips", at, n, 0.040 * size, YELLOW, petals=12)
        elif kind == "mid": w.flower("hips", at, n, 0.029 * size, YELLOW, petals=10)
        elif kind == "pink": w.flower("hips", at, n, 0.0165 * size, ROSE)
        else:
            side = unit(np.cross(A(0, 1, 0), n)); d = unit(side * np.sign(x or 1) * 0.8 + A(0, 0.7, 0)); w.lump("hips", at, (0.0125 * size, 0.0068 * size, 0.0038), GREEN, 180, basis=np.stack([d, np.cross(unit(n), d), unit(n)], 1), voxel=0.0026, lumps=0.0003)
for a, flip in ((0.0, 1), (1.30, -1), (-1.35, 1), (2.45, 1), (-2.45, -1)):
    f = lambda k, x, y: (k, x * flip, y)
    sprig(a + 0.24 * flip, 0.262, f("big", 0.0, 0.042), f("leaf", 0.045, 0.034), f("leaf", 0.052, 0.062), f("pink", 0.040, 0.005), f("pink", -0.012, 0.108), f("pink", 0.022, 0.100), f("leaf", -0.030, 0.006), f("pink", -0.002, 0.136))
    sprig(a - 0.12 * flip, 0.256, f("mid", 0.014, 0.020), f("leaf", -0.040, 0.020), f("leaf", -0.060, 0.036), f("leaf", -0.078, 0.028), f("pink", -0.022, 0.086), f("leaf", -0.040, 0.060), f("pink", -0.004, 0.074), f("leaf", -0.064, 0.010))

# ---------------------------------------------------------------- shawl
front = lambda a: np.clip(1 - np.abs(a) / 1.15, 0, 1)
edge_low = lambda a: 0.478 + 0.020 * front(a) - 0.118 * smooth(np.abs(a), 1.25, np.pi) ** 1.2
neck_top = lambda a: 0.738 - 0.205 * front(a) ** 0.85
def drape(y, a): return interp(y, (0.34, 0.42, 0.48, 0.54, 0.60, 0.66, 0.74), (0.334, 0.326, 0.308, 0.260, 0.198, 0.143, 0.110)) * (1 + 0.05 * np.cos(2 * a)) + 0.006 * np.cos(9 * a) * np.clip((0.62 - y) / 0.15, 0, 1)
SLOPE = 0.72
def shawl(P): a, r = round_(P); return smax(np.abs((r - drape(P[:, 1], a)) * SLOPE) - 0.0105, np.maximum(P[:, 1] - neck_top(a), edge_low(a) - P[:, 1]) * 0.8, 0.010)
def stitch(P):
    """Rows of crochet: fat leaning loops, every second row leaning the other way. 1 on top of the yarn, 0 in the gaps."""
    a, r = round_(P); down = np.interp(P[:, 1], (0.34, 0.48, 0.60, 0.74), (0.310, 0.170, 0.030, -0.120)) / 0.0205 + 0.15 * np.sin(5 * a); row = np.floor(down); v = down - row - 0.5; around = 82
    u = a * around / (2 * np.pi) + 0.5 * (row % 2) + 0.55 * v * (1 - 2 * (row % 2)); c = (u - np.floor(u) - 0.5); return np.clip(1 - (c / 0.50) ** 2 * 0.95 - (v / 0.50) ** 2 * 0.80, 0, 1) ** 0.5 + 0.10 * np.sin(c * 20 + v * 9)
p = w.part(shawl, (-0.38, 0.32, -0.38), (0.38, 0.77, 0.38), 16000, [(w.id("chest"), A(0, 0.50, 0), A(0, 0.62, 0)), (w.id("neck"), A(0, 0.66, -0.03), A(0, 0.76, -0.05))], lambda P, N: np.where(stitch(P) < 0.42, DEEP, WINE), voxel=0.0036, soft=0.03, folds=lambda P: 0.0078 * stitch(P), lumps=0.0006); p.shape = shawl
RING = 12; TURN = 2 * np.pi / RING; ROOT = 0.600
for i in range(RING): b = (i + 0.5) * TURN; r = drape(np.array([ROOT]), np.array([b]))[0] * 0.92; w.bone("shawl%d" % i, "chest", (np.sin(b) * r, ROOT, mid(ROOT) - np.cos(b) * r))
def sway(P, base=w.weigh, p=p):
    """The shawl hangs free below her shoulders, except in front where the brooch holds it."""
    j, k = base(p, P); order = np.argsort(-k, 1); j, k = np.take_along_axis(j, order, 1), np.take_along_axis(k, order, 1); a_, _ = round_(P); free = 0.95 * smooth(-P[:, 1], -ROOT, -0.44) * smooth(np.abs(a_), 0.15, 0.75); u = (a_ / TURN - 0.5) % RING; i = np.floor(u).astype(int) % RING; f = u - np.floor(u); first = w.id("shawl0")
    k[:, :2] *= ((1 - free) / np.maximum(k[:, :2].sum(1), 1e-9))[:, None]; j[:, 2], j[:, 3] = first + i, first + (i + 1) % RING; k[:, 2], k[:, 3] = free * (1 - f), free * f; return j, k
w.weigh = lambda q, P, shawl_=p, base=w.weigh: sway(np.atleast_2d(P)) if q is shawl_ else base(q, P)
SHAWL = p
a = np.linspace(0.10, 2 * np.pi - 0.10, 900); a = np.where(a > np.pi, a - 2 * np.pi, a); y = edge_low(a); ring_ = np.stack([np.sin(a), 0 * a, -np.cos(a)], 1); rim = np.stack([np.sin(a) * drape(y, a), y, mid(y) - np.cos(a) * drape(y, a)], 1)
t_ = np.linspace(0, 1, 900) * 2 * np.pi * 20
for k, (r, d0, big) in enumerate(((0.0066, 0.018, 0.004), (0.0074, 0.002, 0.020), (0.0076, -0.006, 0.0350), (0.0066, -0.011, 0.0460))):  # A border of fat pink scallops.
    lace = rim + ring_ * (0.012 + 0.0045 * np.cos(t_ * 4 + k * 2))[:, None] + A(0, 1, 0) * (d0 - big * np.abs(np.sin(t_ / 2)) + 0.5 * big + 0.0046 * np.sin(t_ * 4 + k * 2.1))[:, None]; w.yarn(lace, np.full(900, r), np.array(yarn_["pink"]) * (1.0, 0.92, 1.06, 0.80)[k], SHAWL, up=(0.1, 1, 0.1), around=5)
luck = np.random.default_rng(8)
for i in np.linspace(12, 888, 62).astype(int):  # The fringe: tassels of five strands.
    if abs(a[i]) > np.pi - 0.10 or 0.80 < abs(a[i]) < 1.42: continue
    for j in range(5):
        k = np.linspace(0, 1, 6); long = luck.uniform(0.105, 0.135); way = luck.normal(0, 0.012); tan = unit(np.cross(A(0, 1, 0), ring_[i])); line = rim[i] + ring_[i] * (0.010 + 0.004 * np.cos(j * 1.3) + 0.026 * k * (1 if y[i] > 0.42 else 0.3))[:, None] + tan * ((j - 2) * 0.0040 + way * k + 0.003 * np.sin(k * 7 + j))[:, None] - A(0, 1, 0) * (0.030 + long * k)[:, None]
        w.yarn(line, 0.0036 * np.array([0.9, 1, 1, 1, 1, 0.8]), np.array(yarn_["wine"]) * luck.uniform(0.8, 1.3), SHAWL, up=ring_[i], around=5)
c = A(0, 0.518, mid(0.518) - drape(np.array([0.518]), np.array([0.0]))[0] - 0.018); n = unit(A(0, 0.30, -1)); x, up, _ = (k[0] for k in frame(n[None])); B = np.stack([x, up, n], 1)
w.lump("chest", c, (0.032, 0.032, 0.0100), BRASS, 700, basis=B, voxel=0.0028, lumps=0.0002); w.lump("chest", c + n * 0.009, 0.0145, PEARL, 400, voxel=0.0028, lumps=0.0)
for r, m, size in ((0.0205, 18, 0.0030), (0.0300, 28, 0.0032)): q = np.linspace(0, 2 * np.pi, 120, endpoint=False); w.beads(c + n * (0.0075 if r < 0.025 else 0.0035) + r * (x * np.cos(q)[:, None] + up * np.sin(q)[:, None]), np.tile(n, (120, 1)), "chest", size=size, gap=2 * np.pi * r / m, closed=True)
for s in (-1, 1): k = np.linspace(0, 1, 12); w.yarn(c + A(0, -0.026, 0.004) + np.stack([s * 0.026 * np.sin(k * np.pi * 0.95), -0.034 * k, -0.006 * np.sin(k * 3)], 1), np.full(12, 0.0050), hexa("ead7a8"), "chest", up=n, around=6)

# ---------------------------------------------------------------- arms
for s in (-1, 1):
    m = A(s, 1, 1); arm = Chain([(0.140 * s, 0.550, 0.010, 0.050), (0.192 * s, 0.500, -0.004, 0.058), (0.246 * s, 0.438, -0.050, 0.067), (0.258 * s, 0.385, -0.100, 0.064), (0.256 * s, 0.366, -0.120, 0.058)], many=80); run = w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.245 * s, 0.35, -0.13))
    p = w.part(arm, A(0.06, 0.27, -0.20) * m, A(0.35, 0.66, 0.09) * m, 2000, run, w.skin, voxel=0.0042, soft=0.028); u = np.linspace(0.10, arm.length[-1] - 0.01, 16); w.sewn(p, lay(arm, *arm.ray(u, 0 * u + (2.1 if s > 0 else -2.1))))
    for k in (-1, 0, 1): w.lump("arm%d_3" % s, A((0.256 + 0.038 * k) * s, 0.340 + 0.006 * abs(k), -0.166 + 0.010 * abs(k)), (0.0215, 0.0255, 0.0235), w.NAIL, 320, voxel=0.0034, lumps=0.0006)

# ---------------------------------------------------------------- tail and lace-edged plates
t = Chain([(0, 0.285, 0.205, 0.112), (-0.010, 0.215, 0.305, 0.092), (-0.034, 0.200, 0.385, 0.070), (-0.064, 0.226, 0.445, 0.044), (-0.080, 0.258, 0.470, 0.018)], many=90)
p = w.part(t, (-0.18, 0.05, 0.08), (0.16, 0.44, 0.54), 2000, w.run("tail1", "tail2", "tail3", tip=(0.03, 0.26, 0.44)), lambda P, N: np.where(N[:, 1] < -0.5, w.belly, w.skin), voxel=0.0044, soft=0.03)
u = np.linspace(0.05, t.length[-1] - 0.03, 40); c_ = t.ray(u, 0 * u)[0]
for s in (-1, 1): w.sewn(p, lay(t, c_, unit(np.stack([0 * u + 0.86 * s, 0 * u - 0.5, 0 * u], 1)), far=0.2))
for z, y, x in ((0.320, 0.285, -0.014), (0.385, 0.258, -0.032), (0.435, 0.258, -0.056)): w.cord("tail2" if z < 0.40 else "tail3", [(x, y, z, 0.0240), (x, y + 0.036, z + 0.016, 0.0245), (x - 0.006, y + 0.078, z + 0.036, 0.0165), (x - 0.012, y + 0.110, z + 0.052, 0.0055)], w.HORN, 560, lumps=0.0008)
for i, (up, at, way, tall, broad) in enumerate((("neck", (0, 0.715, 0.055), (0, 0.66, 0.75), 0.165, 0.138), ("chest", (0, 0.620, 0.150), (0, 0.52, 0.85), 0.170, 0.148), ("chest", (0, 0.520, 0.235), (0, 0.42, 0.91), 0.165, 0.146), ("hips", (0, 0.415, 0.300), (0, 0.34, 0.94), 0.140, 0.126))):
    n = "plate%d" % i; w.bone(n, up, at); face = unit(A(-1, 0, -0.25 + 1.0 * (-1) ** i)); p = w.leaf(n, at, way, face, tall, broad, MAUVE, MAUVE, thread="c48d92"); way = unit(A(*way)); x_ = unit(np.cross(way, face))
    o = spline([(0.42 * broad, 0.06 * tall), (0.50 * broad, 0.42 * tall), (0.40 * broad, 0.68 * tall), (0.20 * broad, 0.88 * tall), (0.0, tall)], 60); o = np.concatenate([o, o[:-1][::-1] * A(-1, 1)]); o, along = resample(np.column_stack([o, 0 * o[:, 0]]), 0.0016); out = np.column_stack([along[:, 1], -along[:, 0]]) * np.sign(along[:, 1:2] * o[:, :1] - along[:, :1] * (o[:, 1:2] - 0.4 * tall)); q = np.arange(len(o)) * 0.0016 / 0.0165 * 2 * np.pi
    for r, amp, k, g in ((0.003, 0.0045, 2, 0.0028), (0.0090, 0.0085, 1, 0.0031)): e = o[:, :2] + out * (r + amp * np.abs(np.sin(q * k / 2)))[:, None]; w.yarn(A(*at) + x_ * e[:, :1] + way * e[:, 1:] + np.cross(x_, way) * (0.0016 * np.cos(q * 2))[:, None], np.full(len(e), g), yarn_["lace"], n, up=np.cross(x_, way), around=4)

# ---------------------------------------------------------------- head, ears, hair
K_ = 0.00157; EYE = ((104, 459, 38), 26.5); AT = (0, 0.862, -0.137)
w.kin_face(AT, K_, head_of(snout=((63, 502, 0), (52, 35, 49)), jaw=((82, 521, 0), (58, 42, 62)), eye=EYE), EYE, [(19, 417), (25, 411), (32, 408), (40, 408.5), (48, 412), (54, 418)], HAIR, girth=(3.0, 4.8, 5.4, 5.0, 4.2, 2.6), gather=False)
for s in (-1, 1):
    m = A(s, 1, 1); w.lump("head", A(0.138, 0.806, -0.062) * m, (0.027, 0.040, 0.032), BLUSHED, 500); w.lump("head", A(0.150, 0.757, -0.074) * m, 0.0195, PEARL, 380, lumps=0.0, voxel=0.0030); w.beads(A((0.144 * s, 0.787, -0.070), (0.144 * s, 0.7871, -0.070)), A(s, 0, 0), "head", size=0.0045, gap=1)
    e, n = w.eyes[(s + 1) // 2], "lr"[(s + 1) // 2]  # Lashes ride on the lid.
    for b, l in ((0.66, 0.012), (0.84, 0.0155), (1.02, 0.0165), (1.20, 0.014)): d = unit(A(s * np.sin(b), np.cos(b), -0.16)); q = np.linspace(0, 1, 5); w.yarn(e + d * (EYE[1] * K_ * 1.06 + l * q)[:, None] + A(0.15 * s, 0.1, -1) * (0.008 * q ** 2)[:, None], 0.0017 * np.array([1, 1, 0.9, 0.7, 0.35]), yarn_["lash"], "lid_" + n, up=(0, 0.2, 1), around=4)
arc = lambda r, y0, h, z, g, lo, hi, n=9, lean=0.0: [(r * np.sin(q), y0 + h * np.cos(q), z + lean * np.cos(q), g * (0.80 + 0.20 * np.cos(q * 0.8))) for q in np.linspace(lo, hi, n)]
locks = [arc(0.130, 0.872, 0.128, -0.066, 0.0360, -1.75, 0.30, lean=-0.022), arc(0.130, 0.872, 0.124, -0.062, 0.0370, -0.20, 1.75, lean=-0.022), arc(0.128, 0.882, 0.128, -0.014, 0.0460, -1.90, 1.90, 11), arc(0.106, 0.872, 0.122, 0.036, 0.0480, -2.05, 2.05, 11), arc(0.060, 0.850, 0.096, 0.060, 0.0480, -2.30, 2.30, 9)]
ring_of = lambda c, r, g, tilt, lo=0.0, hi=5.9, n=12: [(c[0] + r * np.cos(q), c[1] + r * np.sin(q) * np.sin(tilt) + 0.006 * q / 6, c[2] + r * np.sin(q) * np.cos(tilt), g * (0.75 + 0.25 * np.sin(q / 6 * np.pi))) for q in np.linspace(lo, hi, n)]
locks += [ring_of((0, 1.030, -0.030), 0.064, 0.0390, 0.30), ring_of((0.006, 1.080, -0.024), 0.036, 0.0350, 0.25, 1.0, 6.9), ring_of((0, 0.985, 0.110), 0.036, 0.0400, 1.25, 0.5, 6.4)]
w.lump("head", (0, 0.890, 0.000), (0.108, 0.104, 0.080), SHADE, 900)
def rolls(r, turns):
    """A lock as two plump strands twisted round each other."""
    c = Chain(r, many=90, belly=A(0, 0, -1)); L = c.length[-1]; u = np.linspace(0.001, L - 0.001, 22); g = lambda A_: np.stack([np.interp(u, c.length, A_[:, q]) for q in range(3)], 1); rr = np.interp(u, c.length, c.r)
    for k in (0, np.pi): f = k + 2 * np.pi * turns * u / L; yield np.column_stack([g(c.c) + (g(c.b) * np.cos(f)[:, None] + g(c.x) * np.sin(f)[:, None]) * (0.50 * rr)[:, None], rr * 0.70])
strands = [(i, q) for i, r in enumerate(locks) for q in rolls(r, (1.3, 1.3, 2.2, 2.4, 2.4, 2.2, 1.6, 1.6)[i])]
for j_, (i, r) in enumerate(strands):
    c_ = Chain([tuple(q) for q in r], many=90, belly=A(0, 0, -1)); b = "head" if i < 5 else "bun"; w.part(c_, r[:, :3].min(0) - 0.045, r[:, :3].max(0) + 0.045, 1100, [(w.id(b), r[0, :3], r[0, :3] + 0.001)], HAIR, voxel=0.0040, lumps=0.0016)
    luck = np.random.default_rng(20 + j_); L = c_.length[-1]
    for j in range(46):  # Long combed hairs lying along each strand, a few sprung loose.
        k = np.linspace(0, 1, 8); run = luck.uniform(0.06, 0.13); s0 = luck.uniform(0, max(L - run, 0.01)); u = np.clip(s0 + run * k, 0.001, L - 0.001); g = lambda A_: np.stack([np.interp(u, c_.length, A_[:, q]) for q in range(3)], 1); ang = luck.uniform(-np.pi, np.pi) + 0.5 * k + 0.06 * np.sin(k * 7 + j); d = unit(g(c_.b) * np.cos(ang)[:, None] + g(c_.x) * np.sin(ang)[:, None]); rr = np.interp(u, c_.length, c_.r)
        w.yarn(g(c_.c) + d * (rr + 0.0004 * np.sin(k * np.pi) + (0.006 * k ** 3 if j % 8 == 0 else 0))[:, None], 0.0013 * np.array([0.4, 1, 1, 1, 1, 1, 1, 0.4]), np.array(yarn_["hair"]) * luck.uniform(0.88, 1.06), b, up=d[4], around=3)
for pin, a_, b_ in (("pin1", (0.135, 1.120, -0.030), (-0.035, 1.030, 0.045)), ("pin-1", (-0.195, 1.030, 0.020), (0.045, 1.020, 0.060))): w.bone(pin, "bun", A(*a_) * 0.35 + A(*b_) * 0.65); w.cord(pin, [(*a_, 0.0062), (*((A(*a_) + A(*b_)) / 2), 0.0056), (*b_, 0.0050)], WOODEN, 260, voxel=0.0028, lumps=0.0); w.lump(pin, a_, 0.0170, WOODEN, 300, voxel=0.0030, lumps=0.0)

# ---------------------------------------------------------------- glasses on a chain of pearls
for s in (-1, 1):
    q = np.linspace(0, 2 * np.pi, 33); c = A(0.0675 * s, 0.852, -0.234); up = unit(A(0, 1, 0.12)); x = unit(A(1, 0, 0.16 * s)); w.yarn(c + 0.0365 * (x * np.cos(q)[:, None] + up * np.sin(q)[:, None] * 0.92), np.full(33, 0.0026), yarn_["gold"], "head", up=(0, 0, 1), around=6)
    hinge = c + x * 0.0365 * s + A(0, 0.006, 0); ear = A(0.130 * s, 0.832, -0.085); k = np.linspace(0, 1, 6)[:, None]; w.yarn(hinge + (ear - hinge) * k + A(0.006 * s, 0.002, 0) * np.sin(k * np.pi), np.full(6, 0.0023), yarn_["gold"], "head", around=5); w.beads(np.stack([hinge, hinge + 1e-4]), A(0, 0, -1), "head", size=0.0055, gap=1)
    a_, b_ = hinge + (ear - hinge) * 0.55, A(0.088 * s, 0.655, -0.150); k = np.linspace(0, 1, 30)[:, None]; line = a_ + (b_ - a_) * k + A(0.034 * s, -0.012, -0.004) * np.sin(k * np.pi)
    at, _ = resample(line, 0.0112)
    for i, p in enumerate(at): w.beads(np.stack([p, p + 1e-4]), A(s, 0, -1), "head", size=(0.0056, 0.0036)[i % 2], gap=1, color=yarn_["pearl"] if i % 2 == 0 else GOLD)
k = np.linspace(-1, 1, 9); w.yarn(np.stack([0.0320 * k, 0.858 + 0.010 * (1 - k * k), -0.238 - 0.004 * (1 - k * k)], 1), np.full(9, 0.0027), yarn_["gold"], "head", around=6)

# ---------------------------------------------------------------- what she carries: a velvet pincushion pillow, and a needle with teal yarn
c = A(-0.235, 0.365, -0.190); pad = lambda P, c=c: (((np.abs((P[:, 0] - c[0]) / 0.095) ** 3 + np.abs((P[:, 1] - c[1]) / 0.085) ** 3) ** (2 / 3) + np.abs((P[:, 2] - c[2]) / 0.034) ** 2) ** 0.5 - 1) * 0.034
w.part(pad, c - A(0.13, 0.12, 0.06), c + A(0.13, 0.12, 0.06), 1300, [(w.id("cushion"), c, c + A(0, .01, 0))], TEAL, voxel=0.0040); q = np.linspace(0, 2 * np.pi, 101); rim = lay(pad, np.tile(c, (101, 1)), np.stack([np.cos(q), np.sin(q), 0 * q], 1), far=0.2); w.yarn(rim, np.full(101, 0.0036), yarn_["gold"], "cushion", up=(0, 0, 1), around=5)
c = A(0.245, 0.345, -0.175); d = unit(A(-0.25, 0.9, -0.45)); w.cord("needle1", [(*(c - d * 0.03), 0.0062), (*(c + d * 0.05), 0.0058), (*(c + d * 0.130), 0.0016)], WOODEN, 260, voxel=0.0026, lumps=0.0); k = np.linspace(0, 1, 24)
w.yarn(c + d * 0.035 + np.stack([0.02 * np.sin(k * 5), -0.30 * k, -0.01 - 0.03 * np.sin(k * 4)], 1), np.full(24, 0.0030), yarn_["teal"], "needle1", around=5)
if __name__ == "__main__": w.finish()
