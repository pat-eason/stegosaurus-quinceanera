"""Estela the stegosaurus, after her round 1 turnaround.
Run: python art/estela.py [atlas size]"""
from workshop import *

K = 0.000977  # Her side view is measured in pixels, 1243 at the floor, 800 between her legs.
w = Workshop("estela", 3072 if len(sys.argv) < 2 else None, grow=1.28)
def q(x, y, side=0.0): return (side * K, (1243 - y) * K, (x - 800) * K)
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
GREEN = w.cloth(felt("788660", "566447", "b9b688")); CREAM = w.cloth(felt("c9c096", "aba576", "ece5c0")); JAW = w.cloth(felt("b3b585", "8f9a68", "dcd8ac"))
SPOT = w.cloth(felt("44694a", "2f5038", "7d9a70")); NAIL = w.cloth(wool("e2d4b8")); HORN = w.cloth(wool("d9c8ac")); MOUTH = w.cloth(plain("a83a34", "c8645a")); TONGUE = w.cloth(plain("e8807e", "f3a09a"))
MANGO = w.cloth(felt("e88f22", "c96a18", "fbc45c")); CORAL = w.cloth(felt("dd5f45", "bd4434", "f28d70")); BUTTON = w.cloth(wood("d9a05c"))
CHECK = w.cloth(gingham("fbf0d8", "eda436", 0.0190)); CALICO = w.cloth(cotton("f8ecd4", "ee7f8f", "f2a13c", "e8605f"))

# ---------------------------------------------------------------- bones
w.bone("hips", "", q(960, 700)); w.bone("chest", "hips", q(680, 720)); w.bone("neck1", "chest", q(480, 720)); w.bone("neck2", "neck1", q(370, 690)); w.bone("head", "neck2", q(290, 590)); w.bone("jaw", "head", q(262, 575))
w.bone("tail1", "hips", q(1150, 660)); w.bone("tail2", "tail1", q(1260, 680)); w.bone("tail3", "tail2", q(1360, 686)); w.bone("tail4", "tail3", q(1440, 676))
for n, parent, x, y, side in (("leg_fl", "chest", 548, 860, -165), ("leg_fr", "chest", 548, 860, 165), ("leg_bl", "hips", 1025, 760, -185), ("leg_br", "hips", 1025, 760, 185)): w.bone(n, parent, q(x, y, side))

# ---------------------------------------------------------------- body
sock = Chain(rows((312, 655, 0, 98), (355, 692, 0, 114), (430, 735, 0, 160), (560, 715, 0, 250), (715, 672, 0, 308), (870, 648, 0, 322), (1000, 632, 0, 258), (1115, 650, 0, 176), (1235, 682, 0, 116), (1355, 690, 0, 76), (1465, 674, 0, 44), (1540, 650, 0, 20)), flat=0.80, many=240)
L = sock.length[-1]; at_x = lambda x: np.interp((np.asarray(x) - 800) * K, sock.c[:, 2], sock.length)
panel = lambda s: interp(s, at_x((312, 355, 430, 560, 715, 870, 1000, 1115, 1235, 1355, 1465, 1520)), (0.95, 0.92, 0.92, 0.84, 0.74, 0.72, 0.74, 0.80, 0.82, 0.80, 0.62, 0.30))
def body_cloth(P, N):
    s, a = sock.where(P); return np.where((P[:, 2] < (300 - 800) * K) & (P[:, 1] > (1243 - 640) * K) & (np.abs(P[:, 0]) < 0.075), MOUTH, np.where((np.abs(a) < panel(s)) & (s < at_x(1520)), CREAM, GREEN))
spine_ = w.run("head", tip=q(250, 560)) + w.run("neck2", "head")[:1] + w.run("neck1", "neck2")[:1] + w.run("chest", "neck1")[:1] + w.run("chest", tip=q(820, 700)) + w.run("hips", tip=q(840, 700)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", "tail4", tip=q(1560, 645))
body = w.part(sock, q(150, 1010, -300), q(1580, 290, 300), 15000, spine_, body_cloth, voxel=0.0052, soft=0.034, lumps=0.0014)
s_ = np.linspace(at_x(322), at_x(1520), 300)
for side in (-1, 1): w.seam(body, lay(sock, *sock.ray(s_, side * panel(s_))), slant=0.0)
s_ = np.linspace(at_x(330), L * 0.99, 300)
off = lambda s: 0.026 / np.maximum(np.interp(s, sock.length, sock.r), 0.03) * np.clip((L - s) / 0.25, 0, 1)
for side in (-1, 1): w.seam(body, lay(sock, *sock.ray(s_, np.pi + side * off(s_))), slant=0.0, puff=0.0012)
for s in (-1, 1):  # Dark spots over her hips, the same on both sides.
    w.patch(body, q(1022, 560, 20 * s), (0.86 * s, 0.50, 0.12), oval(0.100, 0.098), SPOT, turn=0.4 * s, gap=0.0165)
    w.patch(body, q(1130, 640, 20 * s), (0.96 * s, 0.10, 0.27), oval(0.062, 0.112), SPOT, turn=0.25 * s, gap=0.0165)
    w.patch(body, q(1112, 545, 20 * s), (0.85 * s, 0.50, 0.20), oval(0.026, 0.036), SPOT, sew=False)
w.patch(body, q(755, 640, -60), (-0.96, 0.18, -0.06), box(0.118, 0.108), CHECK, turn=-0.18, depth=0.11, length=0.0150)
w.patch(body, q(690, 600, 60), (0.90, 0.34, -0.10), box(0.088, 0.098), CALICO, turn=0.22, depth=0.11, length=0.0150)

# ---------------------------------------------------------------- head
zs = tuple((x - 800) * K for x in (45, 80, 130, 200, 260, 330)); up = lambda *y: tuple((1243 - k) * K for k in y); wide = lambda *x: tuple(k * K for k in x)
snout = snoutish(zs, wide(92, 104, 114, 122, 122, 110), up(488, 470, 452, 440, 446, 480), up(590, 592, 588, 580, 572, 600), 0.20, 2.3)
EYE = [(A(*q(238, 436, 89 * s)), 57 * K, unit(A(0.36 * s, 0.08, -0.93))) for s in (-1, 1)]
nape = Chain(rows((235, 530, 0, 98), (300, 600, 0, 104), (350, 680, 0, 108)), many=30)
lip = lambda z: interp(z, [(x - 800) * K for x in (45, 110, 170, 230, 262)], up(578, 582, 576, 562, 548))
def head_shape(P):
    d = smin(smin(snout(P), ball(q(225, 535), (0.108, 0.098, 0.096))(P), 0.05), nape(P), 0.04)
    for s in (-1, 1): d = smin(d, ball(q(278, 560, 92 * s), (0.036, 0.052, 0.046))(P), 0.03)
    d = smax(d, interp(P[:, 2], [(x - 800) * K for x in (40, 110, 170, 230, 258, 285, 330)], up(588, 592, 585, 570, 620, 900, 1100)) - P[:, 1], 0.010)
    for c, r, way in EYE: d = smax(d, -ball(c, r * 0.96)(P), 0.010)
    for s in (-1, 1): d = smax(d, -ball(q(82, 489, 38 * s), (0.0095, 0.0110, 0.0120))(P), 0.006)
    return d
head = w.part(head_shape, q(20, 720, -170), q(400, 400, 170), 9000, [(w.id("head"), A(*q(250, 540)), A(*q(120, 520)))] + [(w.id("neck2"), A(*q(350, 690)), A(*q(330, 650)))],
              lambda P, N: np.where((P[:, 1] < lip(P[:, 2]) - 0.006) & (np.abs(P[:, 0]) < 0.112) & (P[:, 2] < (268 - 800) * K), MOUTH, GREEN), voxel=0.0036, lumps=0.0012)
w.seam(head, lay(head_shape, *muzzle(lip, (258 - 800) * K, (110 - 800) * K), far=0.25, many=90), puff=0.0026, slant=0.0, length=0.0125)
z = np.linspace(0.6, 2.35, 70)
w.seam(head, lay(head_shape, np.tile([q(235, 530)], (70, 1)), np.stack([z * 0, np.sin(z), -np.cos(z)], 1), far=0.25, many=90), slant=0.0)

zs = tuple((x - 800) * K for x in (76, 110, 170, 230, 285, 325))
jaw_shape = snoutish(zs, wide(58, 98, 126, 138, 128, 100), up(652, 644, 626, 590, 552, 560), up(690, 710, 722, 714, 684, 650), -0.10, 1.85)
def jaw_scoop(P): return smax(jaw_shape(P), -ball(q(203, 590), (0.100, 0.068, 0.110))(P), 0.012)
def jaw_cloth(P, N):
    r = np.hypot(P[:, 0] / 0.108, (P[:, 2] - (212 - 800) * K) / 0.116); return np.where((r < 1) & (N[:, 1] > -0.2) & (P[:, 1] > (1243 - 688) * K), MOUTH, JAW)
bite = [(w.id("jaw"), A(*q(260, 600)), A(*q(120, 660)))]
jaw = w.part(jaw_scoop, q(50, 730, -170), q(345, 520, 170), 5000, bite, jaw_cloth, voxel=0.0036, lumps=0.0012)
def tongue(P): return smax(ball(q(190, 652), (0.068, 0.026, 0.088))(P), -Chain([(0, *q(105, 622)[1:], 0.004), (0, *q(270, 612)[1:], 0.004)], many=12)(P), 0.012)
w.part(tongue, q(80, 690, -90), q(320, 590, 90), 900, bite, TONGUE, voxel=0.0036)

# ---------------------------------------------------------------- legs
for s in (-1, 1):
    m = lambda f, s=s: (lambda P: f(P * A(s, 1, 1))); flip = A(s, 1, 1)
    for bone, spec, squash, foot in (("leg_f", ((548, 860, 158, 66), (548, 950, 176, 74), (548, 1060, 186, 78), (546, 1175, 190, 80)), 0.96, 548),
                                     ("leg_b", ((1022, 728, 172, 96), (1024, 830, 184, 110), (1038, 950, 190, 106), (1046, 1070, 190, 101), (1044, 1175, 190, 99)), 0.86, 1044)):
        bone += "l" if s < 0 else "r"; front = foot == 548; size = 80 if front else 99
        tube = Chain(rows(*spec), flat=squash, belly=A(1, 0, 0), many=90)
        def leg_shape(P, tube=tube, foot=foot, size=size, s=s):
            Q = P * A(s, 1, 1)
            d = smin(tube(Q), ball(q(foot - 14, 1196, 192), ((size + 6) * K, 58 * K, (size + 12) * K))(Q), 0.03)
            return smax(d, 0.004 - P[:, 1], 0.016)
        leg = w.part(leg_shape, q(foot - 190, 1260, 40 * s), q(foot + 160, 600, 340 * s), 5200, [(w.id(bone), A(0, 0, 0), A(0, 0, 1))], GREEN, voxel=0.0046, lumps=0.0014)
        # One seam runs up the front, over the shoulder and down the back.
        u = np.linspace(tube.length[-1] - 0.03, 0.01, 60); fan = np.linspace(0, np.pi, 40)
        c1, d1 = tube.ray(u, np.full(60, 0.42)); c2, d2 = tube.ray(u[::-1], np.full(60, np.pi - 0.42)); arc = unit(np.stack([np.sin(fan) * 0.10 + 0.40, np.sin(fan), -np.cos(fan)], 1))
        w.seam(leg, lay(leg_shape, np.concatenate([c1, np.tile(tube.c[:1], (40, 1)), c2]) * flip, np.concatenate([d1, arc, d2]) * flip, far=0.2), slant=0.0, length=0.0185)
        w.button(lay(leg_shape, A(q(spec[0][0], spec[0][1] - 4, spec[0][2])) * flip, A([s, 0.12, -0.05]))[0] + A(0.001 * s, 0, 0), (s, 0.12, -0.05), 0.0290 if front else 0.0340, bone, BUTTON, "e2694f")
        if not front: w.patch(leg, A(*q(1082, 800, 184)) * flip, (0.95 * s, 0.0, 0.32), oval(0.060, 0.100), SPOT, turn=0.3 * s)
        elif s > 0: w.patch(leg, A(*q(548, 1010, 180)), (0.93, 0, -0.36), box(0.080, 0.086), CHECK, turn=0.12)
        for a in (-0.52, 0.12, 0.78):
            out = A(np.sin(a), 0, -np.cos(a)); c = A(*q(foot - 14, 1205, 192)) + out * A(size - 4, 0, size + 6) * K
            nail = ball((0, 0, 0), (0.0285, 0.0400, 0.0230)); B = np.stack([A(np.cos(a), 0, np.sin(a)), A(0, 1, 0), -out], 1)
            w.part((lambda P, nail=nail, c=c, B=B, s=s: smax(nail((P * A(s, 1, 1) - c) @ B), 0.003 - P[:, 1], 0.008)), c * flip - 0.055, c * flip + 0.055, 420, [(w.id(bone), A(0, 0, 0), A(0, 0, 1))], NAIL, voxel=0.0032)

# ---------------------------------------------------------------- plates and spikes
def spade(wd, h):
    side = spline([(0.30 * wd, -0.030), (0.42 * wd, 0.18 * h), (0.49 * wd, 0.42 * h), (0.43 * wd, 0.64 * h), (0.24 * wd, 0.86 * h), (0.0, h)], 16)
    return np.concatenate([side, side[:-1][::-1] * A(-1, 1)])
PLATES = []
# Three pairs fan out over her shoulders, then five stand in a row down her back.
for x0, lean, tall, wd, aim_ in ((402, 0.56, 100, 100, (0.62, -0.20)), (505, 0.46, 158, 128, (0.62, -0.18)), (630, 0.33, 214, 168, (0.60, -0.16)),
                                 (752, 0.0, 205, 170, (0, -0.06)), (915, 0.0, 268, 236, (0, 0.18)), (1058, 0.0, 205, 172, (0, 0.48)), (1172, 0.0, 186, 164, (0, 0.54)), (1286, 0.0, 118, 102, (0, 0.34))):
    lean, aim_ = lean * 0.65, (aim_[0] * 0.78, aim_[1])  # Close to her spine, as in the art.
    for s in ((-1, 1) if lean else (0,)):
        i = len(PLATES); deep = interp(x0, (400, 505, 630, 752, 915, 1058, 1172, 1286), (700, 730, 700, 668, 640, 636, 664, 686))
        base = lay(sock, A(q(x0, deep)), unit(A([s * np.sin(lean) + 1e-6, np.cos(lean), 0])), far=0.5, many=120)[0] - A(s * 0.010, 0.012, 0)
        grow_ = unit(A(s * aim_[0], 1, aim_[1])); tall *= K; parent = "neck2" if x0 < 460 else "neck1" if x0 < 560 else "chest" if x0 < 800 else "hips" if x0 < 1100 else "tail1" if x0 < 1200 else "tail2"
        w.bone("plate%d" % i, parent, base); rim = (12 if wd > 110 else 9.5) * K; face = A(s, 0, -0.75) if s else A(1, 0, 0)
        f, edge_, creases = slab(base, grow_, face, spade(wd * K, tall * 0.95), rim, 0.030 if x0 == 915 else 0.0185); PLATES.append((base, grow_, face, tall))
        reach = tall / 2 + 0.05; mid = base + grow_ * tall / 2
        p = w.part(f, mid - reach, mid + reach, 2200 if wd > 110 else 1300, [(w.id("plate%d" % i), A(0, 0, 0), A(0, 0, 1))], (lambda P, N, edge_=edge_, rim=rim: np.where(edge_(P) > -2.05 * rim, CORAL, MANGO)), voxel=0.0040, lumps=0.0009)
        for line in creases: w.seam(p, line, closed=True, puff=0.0004, dent=0.0020, sew=False)
        tall /= K
for s in (-1, 1):
    for r in (((1400, 640, 26, 36), (1412, 590, 48, 41), (1428, 520, 84, 33), (1442, 458, 112, 15)), ((1470, 660, 24, 32), (1500, 625, 52, 38), (1552, 578, 94, 30), (1598, 540, 122, 14))):
        spike = Chain(rows(*r), belly=A(1, 0, 0), many=40)
        w.part((lambda P, f=spike, s=s: f(P * A(s, 1, 1))), q(r[0][0] - 60, 710, -10 * s), q(r[3][0] + 40, r[3][1] - 40, 160 * s), 700, [(w.id("tail4"), A(0, 0, 0), A(0, 0, 1))], HORN, voxel=0.0038)
if __name__ == "__main__":
    w.finish()
