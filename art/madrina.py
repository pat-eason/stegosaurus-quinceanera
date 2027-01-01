"""The Madrina: Estela's godmother, a triceratops who gave the cake and wears it on her hat. Measured off her sheet.
python art/madrina.py [atlas size]"""
from kin import *
from tailor import smooth

class Godmother(Kin):
    BONES = dict(hips=(0, 0.32, 0.0), chest=(0, 0.47, 0.0), neck=(0, 0.60, 0.0), head=(0, 0.70, -0.010))
    ARM = ((0.175, 0.580, 0.0), (0.240, 0.490, -0.012), (0.280, 0.420, -0.045)); TAIL = ((0, 0.27, 0.19), (0.010, 0.235, 0.27), (0.060, 0.228, 0.355)); FOOT = (0.098, 0.12, 0.0)
    def part(self, shape, lo, hi, *rest, **more): return super().part(shape, np.minimum(lo, hi), np.maximum(lo, hi), *rest, **more)

w = Godmother("madrina", "9c7672", "e4c4ac", "ead9ba")
w.skin, w.belly = w.looped("98736e", "e2c2aa", 0.42, (1.05, 0.99, 0.95), (0.95, 0.99, 1.04)), w.looped("ecdcc6", "fff4e6", 0.40, (1.04, 1.00, 0.97), (0.97, 0.98, 1.00))
FRILL, HAT = w.looped("876a78", "c4a6b0", 0.45, (1.04, 1.0, 1.0), (0.96, 0.98, 1.02)), w.looped("5f4a76", "8f7ba6", 0.40, (1.0, 1.0, 1.0), (0.97, 0.98, 1.03))
VELVET, SHOE, SILK, LACE = w.cloth(plain("0a3b3e", "226a69")), w.looped("4b3763", "7f6c98", 0.4), w.cloth(plain("efe2c8", "fffaf0")), w.felted("f4ead6", 0.25)
MAUVE, AMBER, PINK, ROSE, CREAM, LEAF = w.felted("a8607c", 0.4), w.felted("cf9440", 0.4), w.felted("e2a3a0", 0.4), w.felted("c77a90", 0.4), w.felted("f2e0c0", 0.3), w.felted("486049", 0.5)
LILAC, CHERRY, BRASS, PEARL, INK = w.felted("8d74a8", 0.5), w.cloth(wood("b0182c")), w.cloth(wood("d9a13a")), w.cloth(wood("fffaf2")), w.felted("3a2c34", 0.3)
LACY, GREEN, BLUSH, PLUME = tuple(hexa("f6ecd8")), tuple(hexa("6f7a48")), tuple(hexa("d98a96")), tuple(hexa("0f6a78"))
for n, up, at in (("hat", "head", (0, 0.935, 0.045)), ("feather", "hat", (-0.085, 1.030, 0.060)), ("skirt", "hips", (0, 0.40, 0.0)), ("rosette", "chest", (-0.100, 0.465, -0.155)), ("receipt", "arm1_3", (0.286, 0.400, -0.085)), ("photo", "arm-1_3", (-0.286, 0.405, -0.090))): w.bone(n, up, at)
turn = lambda P: np.arctan2(P[:, 0], -P[:, 2])

# ---------------------------------------------------------------- body, legs and low heels
throat = 1.05
def paint(P, N): return np.where((np.abs(turn(P)) < throat) & (P[:, 1] > 0.45) & (P[:, 1] < 0.735), w.belly, w.skin)
w.stand([(0, 0.830, 0.030, 0.070), (0, 0.780, 0.016, 0.086), (0, 0.720, 0.002, 0.090), (0, 0.660, 0.000, 0.088), (0, 0.610, 0.002, 0.108), (0, 0.550, 0.002, 0.130), (0, 0.480, 0.000, 0.138), (0, 0.400, 0.004, 0.165), (0, 0.320, 0.006, 0.185), (0, 0.270, 0.006, 0.150)], paint, flat=1.0, tris=3800)
for s in (-1, 1): w.sewn(w.body, w.around(np.linspace(0.60, 0.75, 18), s * throat))
def brooch(bone, at, n, size, heart=None):
    at, n = A(*at), unit(A(*n)); x, up, _ = (k[0] for k in frame(n[None])); B = np.stack([x, up, n], 1); w.lump(bone, at, (size, size, size * 0.34), BRASS, 420, basis=B, voxel=max(0.0024, size * 0.11), lumps=0.0002); w.lump(bone, at + n * size * 0.28, size * 0.46, PEARL if heart is None else heart, 240, voxel=max(0.0022, size * 0.10), lumps=0.0)
    q = np.linspace(0, 2 * np.pi, 72, endpoint=False); w.beads(at + n * size * 0.22 + 0.74 * size * (x * np.cos(q)[:, None] + up * np.sin(q)[:, None]), np.tile(n, (72, 1)), bone, size=size * 0.12, gap=2 * np.pi * 0.74 * size / 16, closed=True)
for s in (-1, 1):
    f0 = A(0.098 * s, 0, 0); leg = Chain([(0.090 * s, 0.32, 0.004, 0.066), (0.096 * s, 0.20, 0.002, 0.056), (0.098 * s, 0.10, 0.006, 0.052), (0.098 * s, 0.070, 0.006, 0.050)], many=40); hold = [(w.id("foot%d" % s), A(0.098 * s, 0.12, 0), A(0.098 * s, 0.04, -0.02)), (w.id("hips"), A(0.09 * s, 0.30, 0), A(0.09 * s, 0.18, 0))]
    p = w.part(leg, (0.0, 0.01, -0.08), (0.18 * s, 0.40, 0.09), 800, hold, w.skin, voxel=0.0042)
    last = lambda P, f0=f0: smin(ball(f0 + A(0, 0.034, -0.060), (0.052, 0.036, 0.054))(P), smin(ball(f0 + A(0, 0.052, 0.006), (0.047, 0.040, 0.050))(P), ball(f0 + A(0, 0.068, 0.052), (0.046, 0.044, 0.042))(P), 0.03), 0.03)
    top = lambda P, g=last, f0=f0: smax(smax(g(P), 0.008 - P[:, 1], 0.004), -ball(f0 + A(0, 0.118, 0.006), (0.040, 0.058, 0.060))(P), 0.004)
    p = w.part(top, f0 + A(-0.07, -0.01, -0.13), f0 + A(0.07, 0.13, 0.12), 1500, hold[:1], SHOE, voxel=0.0036, lumps=0.0008); w.part(lambda P, f0=f0: smax(ball(f0 + A(0, 0.020, 0.064), (0.036, 0.060, 0.032))(P), np.maximum(P[:, 1] - 0.045, 0.002 - P[:, 1]), 0.004), f0 + A(-0.05, -0.01, 0.02), f0 + A(0.05, 0.06, 0.11), 400, hold[:1], SHOE, voxel=0.0036)
    q = np.linspace(0, 2 * np.pi, 60, endpoint=False); w.seam(p, lay(last, np.tile(f0 + A(0, 0.022, -0.010), (60, 1)), np.stack([np.cos(q), 0 * q, np.sin(q)], 1), far=0.15), closed=True, slant=0.0, gap=0.0150, length=0.0090, thick=0.0016, color=LACY)
    n = unit(A(0, 1, -0.50)); brooch("foot%d" % s, lay(last, (f0 + A(0, 0.036, -0.056))[None], n[None], far=0.1)[0] + n * 0.002, n, 0.0185)

# ---------------------------------------------------------------- velvet skirt, open over silk, with cakes along its hem
def hem(a): return 0.158 - 0.014 * np.abs(np.sin(9 * a)) ** 0.8
slit = lambda y: 0.34 * np.clip((0.372 - y) / 0.22, 0, 1.2) ** 0.85  # Half the opening in front, in radians.
low_ = lambda a: np.where(np.abs(a) < 0.345, np.maximum(hem(a), 0.372 - 0.22 * (np.minimum(np.abs(a), 0.34) / 0.34) ** (1 / 0.85)), hem(a))
rows = [(0.470, 0.136), (0.430, 0.178), (0.370, 0.232), (0.290, 0.278), (0.140, 0.335)]
over, on = w.gown("skirt", rows, low_, 15, 0.0165, 0.0085, VELVET, 8500); flat_ = lambda a, y: on(a, y)
for top, r0, r1, low, waves, deep, tris in ((0.350, 0.205, 0.318, 0.104, 23, 0.0135, 7000), (0.330, 0.180, 0.290, 0.100, 19, 0.0100, 3000)): w.gown("skirt", [(top, r0), ((top + low) / 2, (r0 + r1) / 2 + 0.012), (low, r1)], lambda a, low=low: low + 0.002 * np.cos(a * 50), waves, deep, 0.0036, SILK, tris, voxel=0.0042)
for y0 in (0.285, 0.215):  # Gathered tiers showing through the opening.
    f = lambda P, y0=y0: smax(np.abs(np.hypot(P[:, 0], P[:, 2]) - np.interp(P[:, 1], (0.10, 0.35), (0.326, 0.222)) - 0.010 * np.clip((y0 - P[:, 1]) / 0.07, 0, 1) * (1 + 0.6 * np.cos(turn(P) * 46))) * 0.75 - 0.0032, np.maximum(np.abs(P[:, 1] - y0 + 0.036) - 0.036, np.abs(turn(P)) - 0.36) * 0.9, 0.003)
    w.part(f, (-0.14, y0 - 0.09, -0.37), (0.14, y0 + 0.02, -0.17), 1800, [(w.id("skirt"), A(0, y0, 0), A(0, y0 + 0.01, 0))], SILK, voxel=0.0036, lumps=0.0002)
a = np.linspace(0.0, 2 * np.pi, 720, endpoint=False); q = on(a, low_(np.where(a > np.pi, a - 2 * np.pi, a))); n_ = np.stack([np.sin(a), 0 * a + 0.2, -np.cos(a)], 1); t_ = a * 46
w.yarn(np.concatenate([q, q[:1]]), np.full(721, 0.0048), tuple(GOLD), "skirt", around=5); w.yarn(np.concatenate([q, q[:1]]) + np.concatenate([n_, n_[:1]]) * 0.004 + A(0, 1, 0) * np.append(0.010 + 0.0055 * np.cos(t_), 0.0155)[:, None], np.full(721, 0.0026), tuple(GOLD), "skirt", around=4); w.beads(q - A(0, 0.006, 0), n_, "skirt", size=0.0046, gap=0.0135, closed=True, color=LACY)
def cake(bone, c, B, size):
    """A two layer pink cake with cream icing and a cherry, on a gold stand. B: across, up, out."""
    c, x, up, n = A(*c), B[:, 0], B[:, 1], B[:, 2]; box_ = lambda o, r: (lambda P: smax(smax(np.abs((P - c) @ x - o[0] * size) - r[0] * size, np.abs((P - c) @ up - o[1] * size) - r[1] * size, 0.12 * size), np.abs((P - c) @ n) - r[2] * size, 0.10 * size)); m = size * 1.3; v = max(0.0022, size * 0.075)
    for o, r, cloth_, tris in (((0, 0.14), (0.50, 0.15, 0.24), ROSE, 300), ((0, 0.50), (0.48, 0.15, 0.24), PINK, 300), ((0, 0.33), (0.53, 0.055, 0.27), CREAM, 260), ((0, 0.70), (0.52, 0.085, 0.27), CREAM, 300), ((0, -0.08), (0.66, 0.050, 0.28), BRASS, 240), ((0, -0.26), (0.09, 0.16, 0.14), BRASS, 120), ((0, -0.42), (0.30, 0.045, 0.20), BRASS, 160)): w.part(box_(o, r), c - m, c + m, tris, [(w.id(bone), c, c + n * 0.01)], cloth_, voxel=v, lumps=0.0003)
    w.lump(bone, c + up * size * 0.88 + n * size * 0.05, size * 0.14, CHERRY, 120, voxel=max(0.0020, size * 0.06), lumps=0.0)
    for o in np.linspace(-0.42, 0.42, 7): w.beads(np.stack([c + x * size * o + up * size * 0.62 + n * size * 0.26, c + x * size * (o + 0.001) + up * size * 0.62 + n * size * 0.26]), n, bone, size=size * 0.075, gap=1, color=LACY)
def tile(a, y): n = unit(A(np.sin(a), 0.35, -np.cos(a))); up = unit(A(0, 1, 0) - n * n[1]); return on(A(a), A(y))[0], np.stack([np.cross(up, n), up, n], 1)
def vine(a0, y0, reach, lean, blooms):
    k = np.linspace(0, 1, 10); a_, y = a0 + lean * np.sin(k * 1.5) ** 1.5, y0 + reach * k; line = on(a_, y); n = A(np.sin(a0), 0.3, -np.cos(a0)); w.yarn(line, np.full(10, 0.0018), GREEN, "skirt", up=n, around=4)
    for i in range(1, 9):
        o = 1 if i % 2 else -1; at, B = tile(a_[i] + o * 0.030, y[i] + 0.004); d = unit(B[:, 0] * -o * 0.9 + B[:, 1] * 0.8); d = d if (on(A(a_[i] + o * 0.05), A(y[i]))[0] - line[i]) @ d > 0 else unit(-B[:, 0] * -o * 0.9 + B[:, 1] * 0.8)
        w.lump("skirt", at, (0.0092, 0.0050, 0.0032), (LEAF, AMBER, PINK)[i % 3], 90, basis=np.stack([d, np.cross(B[:, 2], d), B[:, 2]], 1), voxel=0.0024, lumps=0.0002)
    for da, y_, size, tone in blooms: at, B = tile(a0 + da, y_); w.flower("skirt", at, B[:, 2], size, tone, petals=7)
for a0 in (0.66, 1.62, 2.50, -0.66, -1.62, -2.50):
    o = np.sign(a0); at, B = tile(a0, 0.222); cake("skirt", at + B[:, 2] * 0.004, B, 0.056)
    vine(a0 - 0.22 * o, 0.190, 0.115, 0.05 * o, ((-0.02 * o, 0.262, 0.018, PINK), (-0.01 * o, 0.205, 0.0165, CREAM))); vine(a0 + 0.24 * o, 0.190, 0.095, -0.03 * o, ((0.02 * o, 0.232, 0.020, PINK), (0.09 * o, 0.205, 0.0145, AMBER)))

# ---------------------------------------------------------------- bodice, sash and the great rosette
neck = lambda a: 0.628 - 0.088 * np.clip(1 - np.abs(a) / 0.95, 0, 1) ** 0.85
p = w.part(lambda P: smax(w.trunk(P) - 0.015, np.maximum(P[:, 1] - neck(turn(P)), 0.440 - P[:, 1]) * 0.9, 0.007), (-0.20, 0.41, -0.20), (0.20, 0.67, 0.20), 3200, w.spine, VELVET, voxel=0.0044)
a = np.linspace(-np.pi, np.pi, 240, endpoint=False); q = w.around(neck(a), a, lambda P: w.trunk(P) - 0.014); w.yarn(np.concatenate([q, q[:1]]), np.full(241, 0.0046), tuple(hexa("1a5a58")), "chest", around=5); q = w.around(neck(a) - 0.006, a, lambda P: w.trunk(P) - 0.018); w.beads(q, unit(q * A(1, 0, 1)), "chest", size=0.0052, gap=0.0165, closed=True)
banded = lambda P, N: np.where(np.floor((P[:, 1] + 0.006 * np.sin(turn(P) * 3) - 0.452) / 0.0155).astype(int) % 2 == 0, MAUVE, AMBER)
w.part(lambda P: smax(np.abs(np.hypot(P[:, 0], P[:, 2]) - 0.1565 - 0.0022 * np.cos((P[:, 1] - 0.452) * 2 * np.pi / 0.0155)) - 0.0060, np.abs(P[:, 1] - 0.487 + 0.006 * np.sin(turn(P) * 3)) - 0.036, 0.006), (-0.19, 0.43, -0.19), (0.19, 0.55, 0.19), 2600, [(w.id("chest"), A(0, 0.49, 0), A(0, 0.5, 0))], banded, voxel=0.0036, lumps=0.0002)
c, n = A(-0.100, 0.462, -0.158), unit(A(-0.48, 0.10, -1)); x, up, _ = (k[0] for k in frame(n[None])); B = np.stack([x, up, n], 1)
for r0, r1, lift, m in ((0.030, 0.094, 0.000, 17), (0.022, 0.070, 0.013, 14), (0.010, 0.046, 0.025, 11)):  # Three rounds of gathered ribbon.
    def ruff(P, r0=r0, r1=r1, lift=lift, m=m, c=c, B=B): Q = (P - c) @ B; r, a_ = np.hypot(Q[:, 0], Q[:, 1]), np.arctan2(Q[:, 1], Q[:, 0]); k = np.clip((r - r0) / (r1 - r0), 0, 1); return smax(np.abs(Q[:, 2] - lift - 0.010 * k - 0.0085 * k * np.cos(m * a_)) * 0.62 - 0.0034, np.maximum(r - r1 - 0.003 * np.cos(m * a_), r0 * 0.3 - r), 0.003)
    w.part(ruff, c - 0.125, c + 0.125, 3000, [(w.id("rosette"), c, c + n * 0.01)], lambda P, N, c=c, B=B, r1=r1: np.where(np.abs(np.hypot(*((P - c) @ B)[:, :2].T) / r1 - 0.66) < 0.13, AMBER, MAUVE), voxel=0.0036, lumps=0.0003)
brooch("rosette", c + n * 0.040, n, 0.033); C_ROSE = c
lay_y = np.linspace(0.13, 0.46, 24); lay_r = np.max([np.hypot(*on(0 * lay_y + a_, lay_y)[:, [0, 2]].T) for a_ in np.linspace(-1.0, -0.5, 9)], 0)
for i, (o, long, lean) in enumerate(((-0.55, 0.250, -0.20), (0.0, 0.300, 0.02), (0.55, 0.235, 0.24))):  # Striped tails with notched ends, lying on the skirt.
    def tail_(P, i=i, o=o, long=long, lean=lean): v = (C_ROSE[1] - 0.045) - P[:, 1]; k = np.clip(v / long, 0, 1); a0 = -0.60 - 0.10 * o - lean * k; a_ = turn(P); r = np.hypot(P[:, 0], P[:, 2]); u = (a_ - a0) * r; R = np.interp(P[:, 1], lay_y, lay_r) + 0.010 + 0.008 * i + 0.006 * np.sin(k * 7 + i); return smax(np.abs(r - R) * 0.8 - 0.0034, np.maximum(np.maximum(np.abs(u) - 0.030 - 0.008 * k, -v), v - long + 0.8 * np.abs(u)) * 0.8, 0.003)
    w.part(tail_, (-0.36, 0.08, -0.38), (0.02, 0.46, -0.05), 1700, [(w.id("skirt"), A(0, 0.3, 0), A(0, 0.2, 0))], lambda P, N, o=o, long=long, lean=lean: np.where(np.floor(((turn(P) + 0.60 + 0.10 * o + lean * np.clip((C_ROSE[1] - 0.045 - P[:, 1]) / long, 0, 1)) * np.hypot(P[:, 0], P[:, 2])) / 0.0135 + 0.5).astype(int) % 2 == 0, AMBER, MAUVE), voxel=0.0036, lumps=0.0002)

# ---------------------------------------------------------------- puffed sleeves, lace cuffs, arms
for s in (-1, 1):
    m = A(s, 1, 1); c = A(0.212, 0.560, -0.002) * m; way = unit(A(0.60 * s, -0.80, -0.08)); x, y, _ = (k[0] for k in frame(way[None])); run = w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.30 * s, 0.37, -0.08))
    def puff(P, c=c, way=way, x=x, y=y): d = P - c; h = d @ way; u, v = d @ x, d @ y; a_ = np.arctan2(v, u); return (np.sqrt((h / 0.074) ** 2 + (np.hypot(u, v) / (0.094 + 0.0075 * np.cos(11 * a_ + np.sin(3 * a_)) * np.clip(np.abs(h) / 0.05, 0.25, 1))) ** 2) - 1) * 0.068
    w.part(puff, c - 0.11, c + 0.11, 2200, run[:1], VELVET, voxel=0.0042)
    k = np.linspace(0, 2 * np.pi, 120); ring_ = x * np.cos(k)[:, None] + y * np.sin(k)[:, None]; w.yarn(c + way * 0.061 + ring_ * 0.0545, np.full(120, 0.0050), tuple(GOLD), "arm%d_1" % s, up=way, around=5)
    def cuff(P, c=c, way=way, x=x, y=y): d = P - c; h = (d @ way - 0.060) / 0.036; a_ = np.arctan2(d @ y, d @ x); return smax(np.abs(np.hypot(d @ x, d @ y) - 0.050 - 0.018 * np.clip(h, 0, 1.2) - 0.007 * np.clip(h, 0, 1.2) * np.cos(13 * a_)) * 0.7 - 0.0032, np.maximum(-h, h - 1 - 0.10 * np.cos(52 * a_)) * 0.036, 0.003)
    w.part(cuff, c - 0.15, c + 0.15, 2400, run[:1], w.cloth(spotted("f4ead6", "b9a888", 0.0088)), voxel=0.0036, lumps=0.0002)
    n = unit(A(0.35 * s, 0.62, -0.72)); w.button(c + n * 0.092, n, 0.0300, "arm%d_1" % s, BRASS, "6a4070")
    arm = Chain([(0.195 * s, 0.560, 0.0, 0.044), (0.236 * s, 0.500, -0.012, 0.047), (0.262 * s, 0.450, -0.034, 0.046), (0.278 * s, 0.415, -0.056, 0.043)], many=70); p = w.part(arm, A(0.11, 0.34, -0.13) * m, A(0.35, 0.63, 0.07) * m, 1400, run, w.skin, voxel=0.0042, soft=0.024); u = np.linspace(0.09, arm.length[-1] - 0.005, 9); w.sewn(p, lay(arm, *arm.ray(u, 0 * u + (2.3 if s > 0 else -2.3))))
    for dx, dy, dz in ((0.026, 0.004, 0.000), (-0.002, -0.006, -0.012), (-0.030, 0.004, -0.006)): w.lump("arm%d_3" % s, A((0.286 + dx) * s, 0.385 + dy, -0.086 + dz), (0.0185, 0.0215, 0.0200), w.NAIL, 280, voxel=0.0034, lumps=0.0006)

# ---------------------------------------------------------------- tail, with an appliqué flower
t = Chain([(0, 0.310, 0.170, 0.120), (0.010, 0.235, 0.270, 0.100), (0.050, 0.225, 0.350, 0.072), (0.110, 0.255, 0.390, 0.042), (0.160, 0.290, 0.400, 0.014)], many=80); p = w.part(t, (-0.15, 0.08, 0.02), (0.20, 0.45, 0.48), 1700, w.run("tail1", "tail2", "tail3", tip=(0.16, 0.29, 0.40)), w.skin, voxel=0.0046, soft=0.03); u = np.linspace(0.14, t.length[-1] - 0.03, 18); c_ = t.ray(u, 0 * u)[0]; w.sewn(p, lay(t, c_, np.tile(unit(A(0, 1, 0.3)), (18, 1)), far=0.2))
for n in (unit(A(-0.6, 0.45, 0.9)),): w.flower("tail2", lay(t, A((0.035, 0.235, 0.325)), n[None], far=0.2)[0], n, 0.030, CREAM, LEAF, petals=8)

# ---------------------------------------------------------------- head and horns
K_ = 0.00170; EYE = ((102, 457, 35.0), 25.0); AT = (0, 0.838, -0.078)
w.kin_face(AT, K_, head_of(crown=((146, 456, 0), (62, 78, 76)), snout=((66, 499, 0), (48, 36, 41)), jaw=((88, 518, 0), (56, 43, 49)), cheek=((114, 500, 55), (34, 32, 31)), bridge=((92, 472, 0), (36, 34, 22)), eye=EYE), EYE, [(13, 417), (20, 411), (27, 409), (34, 410), (41, 415), (47, 422)], w.NAIL, girth=(3.0, 4.6, 5.2, 5.0, 4.0, 2.4), lids=LILAC, stretch=(1.07, 0.82, 1.0))
w.cord("head", [(0, 0.796, -0.180, 0.026), (0, 0.826, -0.196, 0.0235), (0, 0.854, -0.208, 0.0160), (0, 0.876, -0.214, 0.0055)], w.NAIL, 800, lumps=0.0010)
for s in (-1, 1):
    w.cord("head", [(0.082 * s, 0.900, -0.050, 0.034), (0.089 * s, 0.938, -0.070, 0.029), (0.097 * s, 0.976, -0.090, 0.019), (0.103 * s, 1.006, -0.106, 0.006)], w.NAIL, 900, lumps=0.0010)
    o = unit(A(0.18 * s, 1, -0.50)); c = A(0.087 * s, 0.930, -0.066); x, y, _ = (k[0] for k in frame(o[None])); k = np.linspace(0, 2 * np.pi, 30); w.yarn(c + (x * np.cos(k)[:, None] + y * np.sin(k)[:, None]) * 0.0325, np.full(30, 0.0060), tuple(GOLD), "head", up=o, around=6); n = unit(A(0.30 * s, 0.10, -1)); w.bow("head", c + n * 0.040, n, 0.034, BRASS, tails=0.030)
    e, n_ = w.eyes[(s + 1) // 2], "lr"[(s + 1) // 2]; R_ = EYE[1] * K_
    for b, l in ((0.62, 0.012), (0.84, 0.016), (1.04, 0.018), (1.22, 0.016)): d = unit(A(s * np.sin(b), np.cos(b), -0.28)); q = np.linspace(0, 1, 6); w.yarn(e + d * (R_ * 1.06 + l * q)[:, None] + A(0.25 * s, 0.5, -0.6) * (0.009 * q ** 2)[:, None], 0.0021 * np.array([1, 1, 0.95, 0.8, 0.55, 0.2]), tuple(hexa("1a1216")), "lid_" + n_, up=(0, 0.2, 1), around=4)
    w.lump("head", (0.132 * s, 0.800, -0.012), (0.020, 0.032, 0.024), w.skin, 420, voxel=0.0036); w.lump("head", (0.138 * s, 0.752, -0.020), 0.0165, PEARL, 260, voxel=0.0030, lumps=0.0); w.beads(A((0.137 * s, 0.772, -0.020), (0.137 * s, 0.7721, -0.020)), A(s, 0, 0), "head", size=0.0045, gap=1)

# ---------------------------------------------------------------- her frill: a scalloped fan of felt with lace and buttons
fc = A(0, 0.815, 0.040); span = lambda a: 0.198 + 0.032 * np.abs(np.cos(3.2 * a)) ** 0.6  # a: from straight up.
deep = lambda r: 0.9 * r * r
def frill(P): d = P - fc; r, a_ = np.hypot(d[:, 0], d[:, 1]), np.arctan2(d[:, 0], d[:, 1]); return smax(np.abs(d[:, 2] - deep(r) - 0.0035 * np.cos(18 * a_) * np.clip(r / 0.2, 0, 1)) * 0.9 - 0.0085, np.maximum(r - span(a_), np.abs(a_) - 2.45 + 0) * 0.9, 0.008)
p = w.part(frill, (-0.25, 0.58, 0.01), (0.25, 1.06, 0.13), 3600, [(w.id("head"), fc, fc + A(0, 0.01, 0))], FRILL, voxel=0.0044)
on_frill = lambda a_, r, lift=0.0: fc + np.stack([np.sin(a_) * r, np.cos(a_) * r, deep(r) - 0.0095 - lift], 1)
for a0 in np.linspace(-2.25, 2.25, 14): r = np.linspace(0.125, 0.190, 7); w.seam(p, on_frill(0 * r + a0, r), slant=1.57, gap=0.0165, length=0.0100, thick=0.0015, color=tuple(hexa("e6cf9a")))
a_ = np.linspace(-2.45, 2.45, 420); t_ = a_ * 46
for r_, amp, g in ((0.004, 0.0035, 0.0052), (0.0125, 0.0055, 0.0050)): e = span(a_) + r_ + amp * np.abs(np.sin(t_ / 2)); w.yarn(fc + np.stack([np.sin(a_) * e, np.cos(a_) * e, deep(e) + 0.001 * np.cos(t_)], 1), np.full(420, g), LACY, "head", up=(0, 0, 1), around=5)
for a0 in (0.70, 1.20, 1.72, 2.18):
    for s in (-1, 1): w.button(on_frill(A(a0 * s), A(0.186), 0.004)[0], (0.15 * s, 0, -1), 0.0210, "head", BRASS, "5a3a70")
for a0 in np.linspace(0, 2 * np.pi, 21)[:-1]: w.lump("neck", (0.116 * np.sin(a0), 0.628 - 0.032 * np.cos(a0), -0.004 - 0.124 * np.cos(a0)), 0.0165, PEARL, 200, voxel=0.0032, lumps=0.0)

# ---------------------------------------------------------------- the hat, with a slice of cake, a garden and a plume
U = unit(A(-0.36, 0.84, 0.30)); X = unit(A(1, 0, 0) - U * U[0]); F_ = np.cross(X, U); F_ = F_ if F_[2] < 0 else -F_; B = np.stack([X, U, F_], 1); C = A(-0.006, 0.970, 0.040)
disc = lambda P: (lambda Q: smin(smax(np.abs(Q[:, 1] - 0.10 * np.hypot(Q[:, 0], Q[:, 2]) ** 1.0 * 0 - 0.25 * Q[:, 0] ** 2) - 0.0085, np.hypot(Q[:, 0] / 1.06, Q[:, 2]) - 0.243, 0.008), smax((((Q[:, 0] / 0.110) ** 2 + (Q[:, 2] / 0.105) ** 2 + (Q[:, 1] / 0.080) ** 2) ** 0.5 - 1) * 0.08, -Q[:, 1], 0.006), 0.02))((P - C) @ B)
p = w.part(disc, C - 0.27, C + 0.27, 4200, [(w.id("hat"), C, C + U * 0.01)], HAT, voxel=0.0046, lumps=0.0014); k = np.linspace(0, 2 * np.pi, 160, endpoint=False); rim = np.stack([1.06 * np.sin(k), 0 * k, np.cos(k)], 1)
under = lambda r, side: C + (rim * r + A(0, 1, 0) * (0.25 * (rim[:, :1] * r) ** 2 + side * 0.0085)) @ B.T
for side in (-1, 1): w.seam(p, under(0.229, side), closed=True, slant=1.57, gap=0.0165, length=0.0105, thick=0.0017, color=tuple(hexa("e6cf9a")))
at = lambda x, z, lift=0.0: C + B @ A(x, np.sqrt(max(1 - (x / 0.110) ** 2 - (z / 0.105) ** 2, 0)) * 0.080 + 0.25 * x * x * (np.hypot(x, z) > 0.1) + 0.006 + lift, z)
cake_at = C + B @ A(0.012, 0.050, 0.120); Bc = np.stack([X, U, F_], 1); S_ = 0.082
for o, r, cloth_ in ((0.10, 0.10, PINK), (0.26, 0.05, CREAM), (0.42, 0.11, ROSE), (0.60, 0.09, CREAM), (-0.04, 0.05, BRASS)): w.part(lambda P, o=o, r=r: (lambda Q: smax(smax(np.abs(Q[:, 1] - o * S_ * 1.25) - r * S_ * 1.25, np.abs(Q[:, 2]) - 0.40 * S_ * (1.12 if r < 0.1 else 1), 0.005), np.abs(Q[:, 0]) - 0.52 * S_ * (1.12 if r < 0.1 else 1), 0.005))((P - cake_at) @ Bc), cake_at - 0.115, cake_at + 0.115, 300, [(w.id("hat"), C, C + U * 0.01)], cloth_, voxel=0.0030, lumps=0.0003)
w.lump("hat", cake_at + U * S_ * 0.99, 0.0130, CHERRY, 180, voxel=0.0026, lumps=0.0); k = np.linspace(0, 1, 6)[:, None]; w.yarn(cake_at + U * S_ * 1.15 + (U * 0.026 + X * 0.008) * k + X * 0.004 * np.sin(k * 3), np.full(6, 0.0014), tuple(hexa("5a3a20")), "hat", around=4)
for x, z, size, tone, petals in ((-0.062, 0.135, 0.036, AMBER, 8), (-0.118, 0.105, 0.032, PINK, 8), (-0.160, 0.060, 0.034, ROSE, 8), (-0.085, 0.060, 0.034, CREAM, 8), (-0.125, 0.020, 0.030, PINK, 8), (-0.150, -0.030, 0.034, AMBER, 8), (0.095, 0.120, 0.032, PINK, 8), (-0.110, 0.150, 0.020, CREAM, 6), (-0.155, 0.110, 0.020, CREAM, 6), (-0.085, -0.090, 0.036, PINK, 8), (-0.030, -0.120, 0.032, AMBER, 8), (0.040, -0.110, 0.034, ROSE, 8), (0.100, -0.060, 0.030, PINK, 8), (0.112, 0.010, 0.032, CREAM, 8), (0.082, 0.062, 0.030, PINK, 8), (-0.055, 0.020, 0.020, CREAM, 6), (-0.160, 0.065, 0.019, CREAM, 6), (-0.165, -0.010, 0.019, CREAM, 6), (0.0, -0.075, 0.024, MAUVE, 7)):
    n = unit(U + 1.1 * (X * x + F_ * z) / 0.14); w.flower("hat", at(x, z, 0.002) if np.hypot(x / 0.11, z / 0.105) < 1 else C + B @ A(x, 0.036 + 0.25 * x * x, z), n, size * 1.18, tone, petals=petals)
for x, z, a0 in ((-0.185, 0.085, 0.9), (-0.090, 0.165, 1.9), (0.060, 0.155, 1.2), (0.125, 0.095, 0.5), (-0.190, 0.020, 3.1), (-0.150, 0.045, 0.5), (-0.170, -0.040, 2.9), (-0.110, -0.125, 4.0), (0.010, -0.150, 4.7), (0.090, -0.110, 5.4), (0.145, -0.030, 0.2), (0.125, 0.055, 0.8), (0.060, 0.040, 1.2)): d = X * np.cos(a0) + F_ * np.sin(a0) + U * 0.5; d = unit(d); n = unit(U - d * (U @ d)); w.lump("hat", C + B @ A(x, 0.030 + 0.25 * x * x, z), (0.030, 0.017, 0.0050), LEAF, 260, basis=np.stack([d, np.cross(n, d), n], 1), voxel=0.0030, lumps=0.0005)
quill = spline([tuple(C + B @ A(-0.050, 0.055, 0.010)), (-0.105, 1.090, 0.050), (-0.185, 1.135, 0.060), (-0.265, 1.105, 0.080), (-0.315, 1.030, 0.095)], 60); tan = unit(np.gradient(quill, axis=0)); w.yarn(quill, np.linspace(0.0034, 0.0012, 60), PLUME, "feather", around=5); luck = np.random.default_rng(4)
for i in range(460):
    j = int(luck.uniform(4, 59)); k = np.linspace(0, 1, 6)[:, None]; s = 1 if i % 2 else -1; out = unit(np.cross(tan[j], A(0.1, 0.2, 1))) * s; long = 0.088 * np.sin(np.pi * np.clip(j / 62 + 0.10, 0, 1)) ** 0.6 * luck.uniform(0.75, 1.15)
    w.yarn(quill[j] + (out * 0.75 + tan[j] * 0.75 + A(0, 0, luck.normal(0, 0.28))) * long * k - A(0, 1, 0) * (0.022 * k ** 2) * luck.uniform(0.3, 1.3), 0.0017 * np.array([1, 1, 0.9, 0.75, 0.5, 0.2]), np.array(PLUME) * luck.uniform(0.7, 2.0), "feather", up=(0, 0, 1), around=3)

# ---------------------------------------------------------------- the receipt, as long as a train, and a portrait of the cake
h = A(0.286, 0.385, -0.118); PAPER = w.felted("f4e6cc", 0.15)
paper = lambda P, h=h: smax(np.abs(P[:, 2] - h[2] - 0.016 * np.sin((h[1] - P[:, 1]) * 26) * np.clip((h[1] - P[:, 1]) / 0.08, 0, 1)) * 0.8 - 0.0028, np.maximum(np.abs(P[:, 0] - h[0]) - 0.034, np.maximum(P[:, 1] - h[1] - 0.045, h[1] - 0.330 - P[:, 1])), 0.002)
w.part(paper, h + A(-0.05, -0.345, -0.03), h + A(0.05, 0.06, 0.03), 1600, [(w.id("receipt"), h, h + A(0, 0, 0.01))], PAPER, voxel=0.0034, lumps=0.0001)
for i, y in enumerate(np.arange(0.025, -0.315, -0.0165)): z = h[2] + 0.016 * np.sin(-y * 26) * np.clip(-y / 0.08, 0, 1) - 0.0042; l = luck.uniform(0.016, 0.026); x = np.linspace(-l, l, 9); w.yarn(np.stack([h[0] + x, h[1] + y + 0.0014 * np.sin(x * 900), 0 * x + z], 1), np.full(9, 0.0012), tuple(hexa("5a4038")), "receipt", up=(0, 0, 1), around=3)
h = A(-0.286, 0.470, -0.118); out = lambda P, r: np.maximum(np.abs(P[:, 0] - h[0]) - 0.062 * r, np.abs(P[:, 1] - h[1]) - 0.076 * r)
w.part(lambda P: smax(smax(smax(out(P, 1.0), np.abs(P[:, 2] - h[2]) - 0.0090, 0.006), -np.maximum(out(P, 0.76), P[:, 2] - h[2] + 0.001), 0.004), -99 + 0 * P[:, 0], 0.001), h - 0.10, h + 0.10, 1300, [(w.id("photo"), h, h + A(0, 0, 0.01))], lambda P, N: np.where(out(P, 0.78) < 0, PAPER, BRASS), voxel=0.0034, lumps=0.0003); cake("photo", h + A(0, -0.008, -0.004), np.stack([A(-1, 0, 0), A(0, 1, 0), A(0, 0, -1)], 1), 0.046)
if __name__ == "__main__": w.finish()
