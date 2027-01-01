"""Tío Tanque: Estela's uncle, an ankylosaurus under a patchwork quilt, who baked all night. On all fours. Measured off his sheet.
python art/tio.py [atlas size]"""
from kin import *
from tailor import smooth

class Uncle(Kin):
    BONES = dict(hips=(0, 0.25, 0.10), chest=(0, 0.26, -0.03), neck=(0, 0.34, -0.11), head=(0, 0.42, -0.15))
    ARM = ((0.150, 0.265, -0.060), (0.160, 0.155, -0.066), (0.162, 0.060, -0.070)); TAIL = ((0, 0.215, 0.235), (0, 0.185, 0.290), (0, 0.155, 0.345)); FOOT = (0.150, 0.130, 0.150)

w = Uncle("tio", "a06f3e", "cf9c64", "ddc293")
w.skin, w.belly = w.looped("b5834e", "e2b982", 0.42, (1.05, 1.00, 0.92), (0.95, 0.99, 1.02)), w.looped("dcc195", "f2e2bd", 0.40, (1.03, 1.00, 0.96), (0.97, 0.98, 1.00))
FLOUR, COCOA, PLUM, MANE = w.looped("d8c8b0", "f6ecdc", 0.50), w.looped("5a3526", "8a5a44", 0.45), w.looped("6a3448", "9c6478", 0.45), w.felted("3d241c", 0.5)
NOSE, LIDS, NAVY, RED, MUSTARD = w.looped("bd6230", "e89a5c", 0.45, (1.04, 1.0, 1.0), (0.96, 1.0, 1.0)), w.felted("7a5644", 0.45), w.felted("232c4c", 0.4), w.looped("b83a26", "dc6a50", 0.4), w.felted("dc9a28", 0.4)
LINEN, BRASS, DIAL, INK, ICING, RUST, BUTTON = w.felted("ecdcc0", 0.25), w.cloth(wood("b08436")), w.cloth(wood("f6ecd6")), w.felted("2a211c", 0.3), w.felted("e88ab4", 0.4), w.felted("b4451f", 0.4), w.cloth(wood("5a3423"))
GREEN, ROSES, CALICO = w.cloth(gingham("dcd6b8", "2f6152", 0.0190)), w.cloth(cotton("cf7486", "f8ecd8", "f4e2c8", "fbf2e2")), w.cloth(cotton("ecd8b4", "c8606a", "6f8a58", "b8505a"))
TWINE, PINKY, CROSS = tuple(hexa("ead6a6")), tuple(hexa("e29aa6")), tuple(hexa("b8302a"))
for n, up, at in (("mask", "head", (0, 0.606, -0.225)), ("hat", "head", (-0.052, 0.600, -0.140)), ("pom", "hat", (-0.088, 0.705, -0.130)), ("brush1", "head", (0.012, 0.452, -0.345)), ("brush-1", "head", (-0.012, 0.452, -0.345)), ("curl1", "brush1", (0.120, 0.418, -0.312)), ("curl-1", "brush-1", (-0.120, 0.418, -0.312)), ("apron", "chest", (0, 0.235, -0.285))): w.bone(n, up, at)

# ---------------------------------------------------------------- a loaf of a body on four stout legs, dusted with flour
dust = lambda P: np.sin(P[:, 0] * 31 + 1.3 * np.sin(P[:, 1] * 27)) * np.sin(P[:, 1] * 24 + P[:, 2] * 19 + 1) + 0.35 * np.sin(P @ A(140, 190, 120)) * np.sin(P @ A(-170, 110, 150))
def paint(P, N): return np.where(dust(P) > 0.92, FLOUR, np.where((N[:, 1] < -0.55) & (P[:, 1] > 0.10), w.belly, w.skin))
loaf = Chain([(0, 0.350, -0.135, 0.100), (0, 0.280, -0.135, 0.158), (0, 0.255, -0.020, 0.176), (0, 0.250, 0.080, 0.190), (0, 0.240, 0.170, 0.172), (0, 0.220, 0.235, 0.110)], many=160); w.trunk = w.sock = loaf
spine = [(w.id("hips"), A(0, 0.25, 0.26), A(0, 0.25, 0.08)), (w.id("chest"), A(0, 0.26, -0.01), A(0, 0.28, -0.10)), (w.id("neck"), A(0, 0.34, -0.13), A(0, 0.38, -0.16)), (w.id("head"), A(0, 0.44, -0.17), A(0, 0.50, -0.18))]
w.body = w.part(loaf, (-0.24, 0.02, -0.34), (0.24, 0.55, 0.40), 3600, spine, paint, voxel=0.0050, soft=0.035, lumps=0.0016)
for s in (-1, 1):
    m = A(s, 1, 1); arm = Chain([(0.128 * s, 0.290, -0.055, 0.088), (0.150 * s, 0.215, -0.064, 0.090), (0.160 * s, 0.130, -0.068, 0.080), (0.162 * s, 0.060, -0.072, 0.082), (0.162 * s, 0.030, -0.074, 0.074)], many=70)
    f = lambda P, arm=arm: smax(arm(P), 0.004 - P[:, 1], 0.010); p = w.part(f, A(0.0, -0.01, -0.19) * m, A(0.28, 0.42, 0.07) * m, 2000, w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.162 * s, 0.01, -0.075)), paint, voxel=0.0046, soft=0.028); u = np.linspace(0.06, arm.length[-1] - 0.05, 9); w.sewn(p, lay(arm, *arm.ray(u, 0 * u + (1.35 if s > 0 else -1.35))))
    leg = Chain([(0.118 * s, 0.290, 0.140, 0.100), (0.145 * s, 0.200, 0.148, 0.096), (0.156 * s, 0.110, 0.152, 0.082), (0.158 * s, 0.040, 0.148, 0.080), (0.158 * s, 0.026, 0.146, 0.072)], many=70); f = lambda P, leg=leg: smax(leg(P), 0.004 - P[:, 1], 0.010)
    p = w.part(f, A(-0.01, -0.01, 0.02) * m, A(0.28, 0.42, 0.27) * m, 1900, [(w.id("foot%d" % s), A(0.156 * s, 0.12, 0.15), A(0.158 * s, 0.01, 0.146)), (w.id("hips"), A(0.10 * s, 0.34, 0.14), A(0.14 * s, 0.22, 0.14))], paint, voxel=0.0046, soft=0.028); u = np.linspace(0.07, leg.length[-1] - 0.05, 8); w.sewn(p, lay(leg, *leg.ray(u, 0 * u + (1.35 if s > 0 else -1.35))))
    for k in (-1, 0, 1):
        for b, c in (("arm%d_3" % s, A((0.162 + 0.050 * k) * s, 0.029, -0.146 + 0.014 * abs(k))), ("foot%d" % s, A((0.160 + 0.048 * k) * s, 0.027, 0.074 + 0.014 * abs(k)))): w.lump(b, c, (0.0265, 0.0275, 0.0280), w.NAIL, 360, voxel=0.0036, lumps=0.0010)

# ---------------------------------------------------------------- the shell: a dome of stuffed patches, balls round its rim
O, R_ = A(0, 0.275, 0.090), A(0.270, 0.305, 0.205); brim = lambda P: 0.262 - 0.48 * (P[:, 2] - 0.09); H = w.id("hips"); rigid = lambda c: [(H, c, c + A(0, 0.001, 0))]
dome = lambda P: smax(ball(O, R_ * 0.965)(P), (brim(P) - P[:, 1]) * 0.85, 0.02)
w.part(dome, O - R_ - 0.03, O + R_ + 0.03, 3000, rigid(O), COCOA, voxel=0.0056, lumps=0.0015)
place = lambda t, f: O + R_ * np.stack([np.sin(t) * np.sin(f), np.cos(t) + 0 * f, -np.sin(t) * np.cos(f)], -1)
def normal(t, f): return unit(np.stack([np.sin(t) * np.sin(f), np.cos(t) + 0 * f, -np.sin(t) * np.cos(f)], -1) / R_)
def pad(t, f, high, wide, cloth_):
    c, n = place(t, f), normal(t, f); d = unit(place(t + 0.02, f) - place(t - 0.02, f)) if t > 0.01 else A(0, 0, 1); d = unit(d - n * (d @ n)); x = np.cross(d, n); c = c - n * 0.006
    g = lambda P: ((((np.abs((P - c) @ x) / wide) ** 3.4 + np.abs((P - c) @ d) ** 3.4 / high ** 3.4) ** (2 / 3.4) + ((P - c) @ n / 0.034) ** 2) ** 0.5 - 1) * 0.030
    m_ = max(high, wide) + 0.02; p = w.part(g, c - m_, c + m_, 420, rigid(c), cloth_, voxel=0.0046, lumps=0.0010); p.wrap = lambda P: np.stack([(P - c) @ x, (P - c) @ d], 1); return c + n * 0.016, x, d, n
def tack(a, b, n): k = np.linspace(-1, 1, 5)[:, None]; w.yarn((a + b) / 2 + (b - a) / 2 * k + n * (0.0055 * (1 - k ** 2)), 0.0021 * np.array([0.8, 1, 1, 1, 0.8]), np.array(TWINE), "hips", up=n, around=5)
pad(0.0, 0.0, 0.050, 0.060, COCOA); ROWS = ((0.42, 6, (CALICO, COCOA, ROSES, COCOA, CALICO, ROSES)), (0.86, 10, (ROSES, COCOA, GREEN, PLUM, GREEN, CALICO, GREEN, PLUM, GREEN, COCOA)), (1.28, 12, (COCOA, ROSES, GREEN, COCOA, ROSES, GREEN, ROSES, GREEN, ROSES, COCOA, GREEN, ROSES)), (1.66, 14, (COCOA, COCOA, ROSES, COCOA, GREEN, COCOA, COCOA, ROSES, COCOA, COCOA, GREEN, COCOA, ROSES, COCOA)))
for r, (t, many, fabrics) in enumerate(ROWS):
    for i in range(many):
        f = (i + (0.5 if r % 2 else 0.0)) * 2 * np.pi / many; c = place(t, f)
        if c[1] < brim(c[None])[0] + 0.022: continue
        wide = np.hypot(R_[0] * np.cos(f), R_[2] * np.sin(f)) * np.sin(t) * np.pi / many * 1.0; at, x, d, n = pad(t, f, 0.058, wide, fabrics[i])
        for k in (-0.6, -0.2, 0.2, 0.6): e = at + d * 0.058 * k * 1.3 + x * wide - n * 0.005; tack(e - x * 0.009, e + x * 0.009, n); e = at - d * 0.060 + x * wide * k * 1.3 - n * 0.004; tack(e - d * 0.009, e + d * 0.009, n)
for i in range(16):  # Cream wool balls round the rim.
    f = (i + 0.5) * 2 * np.pi / 16; t = np.linspace(0.9, 2.3, 200); q = np.stack([place(k, np.array(f)) for k in t]); j = np.argmin(np.abs(q[:, 1] - brim(q) - 0.012)); c = q[j] + unit(q[j] - O) * 0.012
    if f < 0.35 or f > 2 * np.pi - 0.35: continue
    w.lump("hips", c, 0.0290, w.NAIL, 460, voxel=0.0042, lumps=0.0016); n = unit((c - O) * A(1, 0.5, 1)); x, y, _ = (k[0] for k in frame(n[None])); tack(c + n * 0.029 - x * 0.007, c + n * 0.029 + x * 0.007, n); tack(c + n * 0.029 - y * 0.007, c + n * 0.029 + y * 0.007, n)
a = np.linspace(0, 2 * np.pi, 15)[:-1] + 0.2; rim = []
for f in np.linspace(0, 2 * np.pi, 90): t = np.linspace(0.9, 2.3, 300); q = np.stack([place(k, np.array(f)) for k in t]); rim.append(q[np.argmin(np.abs(q[:, 1] - brim(q)))])
rim = A(*rim); hoop = Chain([(*q, 0.0200) for q in rim], many=200); w.part(hoop, rim.min(0) - 0.03, rim.max(0) + 0.03, 2200, rigid(O), COCOA, voxel=0.0052, lumps=0.0016)
for i, f in enumerate((np.pi / 2 + 0.12, np.pi, -np.pi / 2 - 0.12)):  # Three alarm clocks, and still he sleeps.
    b = "clock%d" % i; c, n = place(1.12, np.array(f)), normal(1.12, np.array(f)); n = unit(n * A(1, 0.5, 1)); c = c + n * 0.034; w.bone(b, "hips", c - A(0, 0.040, 0)); x = unit(np.cross(A(0, 1, 0), n)); y = np.cross(n, x); B = np.stack([x, y, n], 1); on = [(w.id(b), c, c + n * 0.01)]
    w.part(lambda P, c=c, B=B: (lambda Q: smax(np.hypot(Q[:, 0], Q[:, 1]) - 0.0440, np.abs(Q[:, 2]) - 0.0150, 0.006))((P - c) @ B), c - 0.06, c + 0.06, 900, on, lambda P, N, c=c, n=n: np.where(((P - c) @ n > 0.008) & (np.linalg.norm(np.cross(P - c, n), axis=1) < 0.0350), DIAL, BRASS), voxel=0.0036, lumps=0.0001)
    k = np.linspace(0, 2 * np.pi, 60, endpoint=False); ring_ = c + n * 0.0155 + 0.0385 * (x * np.cos(k)[:, None] + y * np.sin(k)[:, None]); w.beads(ring_, np.tile(n, (60, 1)), b, size=0.0042, gap=0.0055, closed=True, color=tuple(hexa("c89a44")))
    for h in range(12): e = np.sin(h * np.pi / 6) * x + np.cos(h * np.pi / 6) * y; w.yarn(c + n * 0.0162 + e * np.linspace(0.0270, 0.0325, 3)[:, None], np.full(3, 0.0011), tuple(hexa("2a211c")), b, up=n, around=4)
    for h, l, g in ((-0.9 + i * 0.5, 0.0185, 0.0021), (0.9, 0.0265, 0.0015)): w.yarn(c + n * 0.0172 + (np.sin(h) * x + np.cos(h) * y) * np.linspace(-0.004, l, 4)[:, None], np.full(4, g), tuple(hexa("2a211c")), b, up=n, around=5)
    for s in (-1, 1): e = unit(y + 0.62 * s * x); w.lump(b, c + e * 0.0535, (0.0185, 0.0150, 0.0185), BRASS, 300, basis=np.stack([np.cross(e, n), e, n], 1), voxel=0.0030, lumps=0.0); w.lump(b, c - unit(y + 0.75 * s * x) * 0.048, 0.0075, BRASS, 100, voxel=0.0026, lumps=0.0)
    w.cord(b, [(*(c + y * 0.042), 0.0030), (*(c + y * 0.066), 0.0030)], BRASS, 120, voxel=0.0024, lumps=0.0); w.lump(b, c + y * 0.068, 0.0062, BRASS, 90, voxel=0.0024, lumps=0.0)

# ---------------------------------------------------------------- a tail with a stitched wool ball for a club
t = Chain([(0, 0.245, 0.200, 0.090), (0, 0.205, 0.265, 0.058), (0, 0.175, 0.310, 0.040), (0, 0.158, 0.350, 0.034)], many=60); w.part(t, (-0.12, 0.08, 0.10), (0.12, 0.36, 0.41), 900, w.run("tail1", "tail2", "tail3", tip=(0, 0.145, 0.42)), w.skin, voxel=0.0046, soft=0.02)
c = A(0, 0.150, 0.405); w.lump("tail3", c, (0.074, 0.072, 0.074), w.NAIL, 1800, voxel=0.0050, lumps=0.0016); k = np.linspace(0, 2 * np.pi, 46)
for i in range(4):
    a = i * np.pi / 4 + 0.2; q = c + 0.0745 * np.stack([np.sin(k) * np.cos(a), np.sin(k) * np.sin(a), np.cos(k)], 1); w.yarn(q, np.full(46, 0.0024), TWINE, "tail3", up=(0.1, 1, 0.1), around=5)
    for j in range(2, 45, 3): n = unit(q[j] - c); x = unit(np.cross(n, q[j + 1] - q[j])); tack_ = np.linspace(-1, 1, 4)[:, None]; w.yarn(q[j] + x * 0.0075 * tack_ + n * 0.0025 * (1 - tack_ ** 2), np.full(4, 0.0019), TWINE, "tail3", up=n, around=4)
w.bow("hips", (0, 0.208, 0.285), (0, 0.30, 1), 0.055, LINEN, tails=0.055)

# ---------------------------------------------------------------- head: a broad loaf with small ears
K_ = 0.00185; WIDE, DEEP_ = 1.34, 0.74; EYE = ((104, 459, 29.0), 20.8); AT = (0, 0.500, -0.232)
w.kin_face(AT, K_, head_of(crown=((140, 462, 0), (54, 66, 72)), snout=((66, 499, 0), (48, 32, 46)), jaw=((88, 523, 0), (58, 50, 66)), cheek=((114, 500, 50), (38, 36, 27)), bridge=((92, 472, 0), (34, 32, 18)), eye=EYE), EYE, [(13, 420), (19, 414), (25, 412), (31, 413), (37, 417), (42, 424)], MANE, girth=(4.6, 6.8, 7.6, 7.2, 6.0, 3.8), lids=LIDS, stretch=(DEEP_, 1.0, WIDE))
for rib, n in zip(w.brows, "lr"): w.curls(rib, "brow_" + n, 80, size=0.0042, seed=ord(n), turn=(-1.8, 1.8))
c = A(0, 0.480, -0.372); holes = lambda P, c=c: np.minimum(ball(c + A(0.014, -0.014, -0.026), 0.0062)(P), ball(c + A(-0.014, -0.014, -0.026), 0.0062)(P)); w.part(lambda P, c=c: smax(ball(c, (0.0400, 0.0310, 0.0330))(P), -holes(P), 0.005), c - 0.05, c + 0.05, 1100, [(w.id("head"), c, c + A(0, .01, 0))], NOSE, voxel=0.0034, lumps=0.0016)
for s in (-1, 1):
    r = [(0.004 * s, 0.456, -0.366, 0.0150), (0.036 * s, 0.452, -0.368, 0.0205), (0.078 * s, 0.438, -0.350, 0.0215), (0.122 * s, 0.422, -0.318, 0.0175), (0.160 * s, 0.424, -0.286, 0.0115), (0.184 * s, 0.446, -0.270, 0.0082), (0.176 * s, 0.469, -0.268, 0.0065), (0.157 * s, 0.467, -0.272, 0.0052), (0.156 * s, 0.452, -0.274, 0.0038)]
    tash = Chain(r, many=100, belly=A(0, 0, -1)); p = w.part(tash, A(*r)[:, :3].min(0) - 0.045, A(*r)[:, :3].max(0) + 0.045, 2200, [(w.id("brush%d" % s), A(*r[0][:3]), A(*r[2][:3])), (w.id("curl%d" % s), A(*r[3][:3]), A(*r[5][:3]))], MANE, voxel=0.0034, lumps=0.0034, soft=0.020); w.curls(tash, p, 380, size=0.0075, thick=0.0013, seed=5 + s)
    w.lump("head", (0.172 * s, 0.520, -0.168), (0.036, 0.040, 0.026), w.skin, 600, basis=np.stack([unit(A(1, 0.4 * s, 0)), unit(A(-0.4 * s, 1, 0)), A(0, 0, 1)], 1), voxel=0.0038); w.lump("head", (0.180 * s, 0.520, -0.190), (0.020, 0.024, 0.012), w.belly, 260, voxel=0.0034)
c = A(-0.128, 0.440, -0.296)  # A splash of pink icing he hasn't noticed.
for dx, dy, r in ((0, 0, 0.0170), (0.014, 0.008, 0.0100), (-0.013, 0.010, 0.0110), (-0.010, -0.012, 0.0095), (0.008, -0.016, 0.0080)): w.lump("head", c + A(dx, dy, -0.3 * dx), (r, r, 0.0085), ICING, 220, voxel=0.0028, lumps=0.0006)

# ---------------------------------------------------------------- sleep mask pushed up his forehead, and a party hat
F_ = unit(A(0, 0.52, -1)); X, Y = A(1, 0, 0), unit(np.cross(A(1, 0, 0), F_)); Y = Y if Y[1] > 0 else -Y; B = np.stack([X, Y, F_], 1); C = A(0, 0.600, -0.262); bend = lambda u: -2.3 * u ** 2
outline = lambda u, v: np.maximum(smin(np.hypot((np.abs(u) - 0.056) / 0.062, (v + 0.002) / 0.047) - 1, np.hypot(u / 0.075, (v - 0.012) / 0.033) - 1, 0.25), -99) * 0.045
def mask(P): Q = (P - C) @ B; return smax(np.abs(Q[:, 2] - bend(Q[:, 0])) * 0.85 - 0.0100, outline(Q[:, 0], Q[:, 1]), 0.007)
w.part(mask, C - 0.15, C + 0.15, 1800, [(w.id("mask"), C, C + A(0, .01, 0))], NAVY, voxel=0.0040, lumps=0.0010); on_mask = lambda u, v, lift=0.0112: C + np.stack([u, v, bend(u) + lift], -1) @ B.T
k = np.linspace(0, 2 * np.pi, 400, endpoint=False); ray = np.linspace(0.01, 0.16, 300); edge = A(*[(lambda r: (r * np.cos(j), r * np.sin(j)))(ray[np.argmax(outline(ray * np.cos(j), ray * np.sin(j)) > -0.003)]) for j in k]); w.yarn(np.concatenate([on_mask(edge[:, 0], edge[:, 1], 0.0065)] * 1 + [on_mask(edge[:1, 0], edge[:1, 1], 0.0065)]), np.full(401, 0.0034), PINKY, "mask", up=F_, around=5)
for s in (-1, 1):
    u = np.linspace(-0.030, 0.030, 12); lid = lambda u: -0.004 - 0.014 * (1 - (u / 0.030) ** 2); w.yarn(on_mask(u + 0.056 * s, lid(u) + 0.10 * s * u), np.full(12, 0.0024), TWINE, "mask", up=F_, around=5)
    for u0 in np.linspace(-0.024, 0.024, 5): w.yarn(on_mask(u0 * np.linspace(1, 1.35, 4) + 0.056 * s, lid(u0) + 0.10 * s * u0 - np.linspace(0, 0.0125, 4)), np.array([1, 1, 0.8, 0.5]) * 0.0019, TWINE, "mask", up=F_, around=4)
    w.cord("mask", [(*on_mask(A(0.108 * s), A(0.0), 0.0)[0], 0.0090), (0.142 * s, 0.566, -0.212, 0.0095), (0.160 * s, 0.545, -0.160, 0.0095), (0.150 * s, 0.530, -0.090, 0.0095)], NAVY, 360)
base, tip = A(-0.052, 0.594, -0.145), A(-0.096, 0.726, -0.122); d = unit(tip - base); cone = lambda P: smax((lambda h, r: (r - np.interp(h, (0, 1), (0.054, 0.006))) * 0.88)(((P - base) @ d) / np.linalg.norm(tip - base), np.linalg.norm(np.cross(P - base, d), axis=1)), np.maximum(-(P - base) @ d, (P - tip) @ d), 0.005)
p = w.part(cone, np.minimum(base, tip) - 0.07, np.maximum(base, tip) + 0.07, 1200, [(w.id("hat"), base, tip)], RED, voxel=0.0042, lumps=0.0012); x, y, _ = (k[0] for k in frame(d[None])); L = np.linalg.norm(tip - base)
for h in (0.10, 0.42, 0.72): k = np.linspace(0, 2 * np.pi, 50, endpoint=False); r = np.interp(h, (0, 1), (0.054, 0.006)); w.seam(p, base + d * (h * L) + r * (x * np.cos(k)[:, None] + y * np.sin(k)[:, None]), closed=True, slant=0.3 if h < 0.2 else 1.2, gap=0.0145, length=0.0100, thick=0.0018, color=TWINE)
w.lump("pom", tip + d * 0.012, 0.0225, MUSTARD, 420, voxel=0.0036); luck = np.random.default_rng(6)
for i in range(420): n = unit(luck.normal(0, 1, 3)); k = np.linspace(0, 1, 4)[:, None]; w.yarn(tip + d * 0.012 + n * (0.020 + 0.0125 * k) + luck.normal(0, 0.0022, 3) * k, 0.0014 * np.array([1, 1, 0.9, 0.5]), np.array(hexa("e8a632")) * luck.uniform(0.75, 1.3), "pom", up=unit(np.cross(n, A(0.3, 0.5, 0.8))), around=3)

# ---------------------------------------------------------------- the baker's apron, bow tie and collar
za = lambda x, y: -0.290 + 1.1 * x ** 2 - 0.05 * np.clip(0.24 - y, 0, 1) + 0.0035 * np.sin(x * 60) * np.clip((0.16 - y) / 0.1, 0, 1)
wide = lambda y: np.interp(y, (0.06, 0.20, 0.245), (0.150, 0.118, 0.098)); low_ = lambda x: 0.066 + 0.004 * np.abs(np.sin(x * 70))
def apron(P): return smax(np.abs(P[:, 2] - za(P[:, 0], P[:, 1])) * 0.8 - 0.0052, np.maximum(np.abs(P[:, 0]) - wide(P[:, 1]), np.maximum(P[:, 1] - 0.243, low_(P[:, 0]) - P[:, 1])), 0.005)
AP = [(w.id("apron"), A(0, 0.2, -0.29), A(0, 0.1, -0.30))]; w.part(apron, (-0.17, 0.05, -0.33), (0.17, 0.26, -0.24), 2600, AP, LINEN, voxel=0.0044, lumps=0.0006)
w.part(lambda P: smax(np.abs(P[:, 2] - za(P[:, 0], P[:, 1]) + 0.0075) * 0.8 - 0.0042, np.maximum(np.abs(P[:, 0]) - 0.072, np.abs(P[:, 1] - 0.148) - 0.036), 0.005), (-0.09, 0.10, -0.34), (0.09, 0.20, -0.26), 900, AP, LINEN, voxel=0.0036, lumps=0.0006)
ap = lambda x, y, lift: np.stack([x, y, za(x, y) - lift], -1)
def crosses(x0, x1, y, many, lift):
    for x in np.linspace(x0, x1, many):
        for s in (-1, 1): k = np.linspace(-1, 1, 4); w.yarn(ap(x + 0.0058 * k, y + 0.0058 * s * k, lift + 0.0016 * (1 - k * k) + 0.0008 * (s > 0)), np.full(4, 0.0018), CROSS, "apron", up=(0, 0, 1), around=4)
crosses(-0.125, 0.125, 0.088, 17, 0.0070); crosses(-0.060, 0.060, 0.172, 8, 0.0128)
for s in (-1, 1):
    y = np.linspace(0.105, 0.225, 9)
    for q in y: w.yarn(ap(s * (wide(q) - 0.010) + 0 * np.zeros(3), q + np.linspace(0, 0.0085, 3), 0.0072), np.full(3, 0.0017), CROSS, "apron", up=(0, 0, 1), around=4)
    strap = [(0.096 * s, 0.232, -0.300), (0.118 * s, 0.290, -0.282), (0.136 * s, 0.340, -0.225), (0.150 * s, 0.360, -0.150), (0.170 * s, 0.340, -0.080)]; f, _ = (Chain([(*q, 0.0190) for q in strap], flat=0.34, many=60, belly=A(0, 0, -1)), 0)
    w.part(f, A(*strap).min(0) - 0.03, A(*strap).max(0) + 0.03, 800, [(w.id("chest"), A(*strap[0]), A(*strap[-1]))], LINEN, voxel=0.0042, lumps=0.0006)
    n = unit(A(0.2 * s, 0.05, -1)); w.button(ap(A(0.100 * s), A(0.222), 0.014)[0], n, 0.0250, "apron", BUTTON, "e8d6b0")
k = np.linspace(-1.5, 1.5, 15); w.cord("chest", [(0.150 * np.sin(q), 0.290 + 0.045 * (1 - np.cos(q)), -0.150 - 0.142 * np.cos(q), 0.0120) for q in k], RUST, 900)
w.bow("chest", (0, 0.272, -0.312), (0, 0.05, -1), 0.058, MUSTARD, fat=0.26)
if __name__ == "__main__": w.finish()
