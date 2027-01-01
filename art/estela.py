"""Estela the stegosaurus, traced off her round 1 turnaround and face sheets.
Run: python art/estela.py [atlas size]"""
from workshop import *

K = 0.00155  # Her side view is measured in pixels, 866 at the floor, 392 between her legs.
w = Workshop("estela", 3072 if len(sys.argv) < 2 or not sys.argv[1].isdigit() else None, grow=1.28)
def q(x, y, side=0.0): return (side * K, (866 - y) * K, (x - 392) * K)
def px(P): return (P[:, 2] / K + 392, 866 - P[:, 1] / K, P[:, 0] / K)  # And back again: along, down, side.
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
HERE = os.path.dirname(os.path.abspath(__file__)); WOOL = Swatch(HERE + "/swatches/felt.jpg", 0.60)
def felted(tone, mottle=1.0): return w.cloth(dict(kind="scan", base=hexa(tone), swatch=WOOL, mottle=mottle, gap=0.105))
GREEN = felted("818367"); CREAM = felted("d9cb9c", 0.55); JAW = felted("cfc494", 0.55); SPOT = felted("4c644b", 0.8); BROW = felted("5f6d53", 0.6); NAIL = felted("f1e2c3", 0.30); HORN = felted("dcc9ad", 0.35)
MANGO = felted("ec781e", 0.75); CORAL = felted("dd6549", 0.55); MOUTH = felted("531216", 0.45); TONGUE = felted("df767f", 0.30)
STITCH = dict(gap=0.0285, length=0.0235, thick=0.0031, color=tuple(hexa("e6d3a6")), slant=0.10)

# ---------------------------------------------------------------- bones
HINGE = A(*q(139, 513))
w.bone("hips", "", q(500, 600)); w.bone("chest", "hips", q(330, 600)); w.bone("neck1", "chest", q(238, 606)); w.bone("neck2", "neck1", q(188, 570)); w.bone("head", "neck2", q(152, 528)); w.bone("jaw", "head", HINGE)
w.bone("tail1", "hips", q(575, 590)); w.bone("tail2", "tail1", q(632, 590)); w.bone("tail3", "tail2", q(688, 588)); w.bone("tail4", "tail3", q(732, 580))
for n, parent, x, y, side in (("leg_fl", "chest", 272, 672, -72), ("leg_fr", "chest", 272, 672, 72), ("leg_bl", "hips", 512, 620, -80), ("leg_br", "hips", 512, 620, 80)): w.bone(n, parent, q(x, y, side))
EYE = [A(*q(96, 460, 42 * s)) for s in (-1, 1)]; EYE_R = 25.5 * K; EYE_WAY = [unit(A(0.10 * s, 0.0, -0.995)) for s in (-1, 1)]
for s, n in ((-1, "l"), (1, "r")):
    c = EYE[(s + 1) // 2]
    w.bone("lid_" + n, "head", c); w.bone("under_" + n, "head", c)
    w.bone("brow_" + n, "head", q(96, 414, 36 * s)); w.bone("brow_in_" + n, "brow_" + n, q(95, 412, 24 * s)); w.bone("brow_out_" + n, "brow_" + n, q(104, 422, 51 * s))


# ---------------------------------------------------------------- body
class Loaf:
    """A stuffed body: x, y, half height and half width along a curve, narrower on top."""
    def __init__(self, table, keel=0.20, many=300):
        t = spline(table, many) * K; self.c = np.stack([t[:, 0] * 0, 866 * K - t[:, 1], t[:, 0] - 392 * K], 1); self.h, self.w, self.keel = t[:, 2], t[:, 3], keel
        step = np.linalg.norm(np.diff(self.c, axis=0), axis=1); self.length = np.concatenate([[0], np.cumsum(step)]); self.t = unit(np.gradient(self.c, axis=0)); self.up = np.stack([self.t[:, 0], self.t[:, 2], -self.t[:, 1]], 1)
    def find(self, P):
        flat = np.stack([P[:, 0] * 0, P[:, 1], P[:, 2]], 1); s = Chain_near(flat, self.c); i = np.clip(s.astype(int), 0, len(self.c) - 2); f = s - i; g = lambda a: a[i] + (a[i + 1] - a[i]) * (f[:, None] if a.ndim > 1 else f)
        return s, g(self.h), g(self.w), ((P - g(self.c)) * unit(g(self.up))).sum(1), np.linalg.norm(flat - g(self.c), axis=1), g(self.length)
    def __call__(self, P): return slices(np.ascontiguousarray(P), self.c, self.h, self.w, unit(self.up), self.keel)
    def where(self, P):
        s, h, wd, v, far, l = self.find(P); return l, np.arctan2(P[:, 0] / wd, -v / h)
    def ray(self, along, angle):
        g = lambda a: np.stack([np.interp(along, self.length, a[:, k]) for k in range(3)], 1); h, wd = np.interp(along, self.length, self.h), np.interp(along, self.length, self.w)
        return g(self.c), unit(-g(self.up) * (np.cos(angle) * h)[:, None] + A(1, 0, 0) * (np.sin(angle) * wd)[:, None])
@njit(parallel=True, cache=True)
def slices(P, C, H, W, U, keel):
    """The union of all her slices, so that the hollow of her neck stays smooth."""
    out = np.empty(len(P))
    for i in prange(len(P)):
        best = 1e9
        for k in range(0, len(C) - 1):
            by, bz = C[k + 1, 1] - C[k, 1], C[k + 1, 2] - C[k, 2]; py, pz = P[i, 1] - C[k, 1], P[i, 2] - C[k, 2]
            f = min(max((py * by + pz * bz) / max(by * by + bz * bz, 1e-14), 0.0), 1.0); py -= f * by; pz -= f * bz
            h, w = H[k] + f * (H[k + 1] - H[k]), W[k] + f * (W[k + 1] - W[k]); v = py * U[k, 1] + pz * U[k, 2]; m = min(h, w); end = max(py * py + pz * pz - v * v, 0.0) / (m * m)
            u = P[i, 0] / (w * (1 - keel * min(max(v / h, -0.6), 1.0))); d = (np.sqrt(v * v / (h * h) + u * u + end) - 1) * m
            if d < best: best = d
        out[i] = best
    return out
@njit(parallel=True, cache=True)
def Chain_near(P, C):
    out = np.empty(len(P))
    for i in prange(len(P)):
        best = 1e9
        for k in range(len(C) - 1):
            by, bz = C[k + 1, 1] - C[k, 1], C[k + 1, 2] - C[k, 2]; py, pz = P[i, 1] - C[k, 1], P[i, 2] - C[k, 2]
            f = min(max((py * by + pz * bz) / max(by * by + bz * bz, 1e-14), 0.0), 1.0); e = (py - f * by) ** 2 + (pz - f * bz) ** 2
            if e < best: best = e; out[i] = k + f
    return out

loaf = Loaf([(140, 510, 40, 46), (158, 556, 47, 50), (205, 598, 74, 72), (270, 600, 118, 104), (345, 575, 158, 124), (420, 562, 171, 130), (485, 568, 155, 126), (538, 579, 111, 104), (580, 588, 76, 76), (622, 591, 55, 56), (683, 590, 37, 39), (732, 582, 24, 26), (768, 571, 10, 11)])
at_x = lambda x: np.interp((np.asarray(x) - 392) * K, loaf.c[:, 2], loaf.length)
panel = lambda s: interp(s, at_x((142, 158, 205, 275, 350, 420, 485, 540, 600, 680, 740, 765)), (1.35, 1.26, 1.05, 0.88, 0.76, 0.76, 0.80, 0.88, 0.94, 0.98, 0.9, 0.5))

# The face has its own edge loops and follows the head rigidly into the neck.
px_ball = lambda x, y, side, rx, ry, rs: ball(q(x, y, side), (rs * K, ry * K, rx * K))
shape = loaf

def body_cloth(P, N):
    s, a = loaf.where(P)
    return np.where((np.abs(a) < panel(s)) & (s < at_x(765)), CREAM, GREEN)

spine_ = w.run("neck2", "head")[:1] + w.run("neck1", "neck2")[:1] + w.run("chest", "neck1")[:1] + w.run("chest", tip=q(415, 595)) + w.run("hips", tip=q(425, 595)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", "tail4", tip=q(775, 568))
spine_ = [(w.id("head"), A(*q(150, 520)), A(*q(60, 510)))] + spine_
body = w.part(shape, q(80, 880, -160), q(790, 384, 160), 17500, spine_, body_cloth, voxel=0.0050, soft=0.026, lumps=0.0016)

def seam(part, line, **more): w.seam(part, line, **{**STITCH, **more})
s_ = np.linspace(at_x(153), at_x(762), 400)
for side in (-1, 1): seam(body, lay(shape, *loaf.ray(s_, side * panel(s_)), far=0.45, many=140))
s_ = np.linspace(at_x(232), at_x(766), 400)
for side in (-1, 1): seam(body, lay(shape, *loaf.ray(s_, np.pi + side * 0.045 / np.maximum(np.interp(s_, loaf.length, loaf.w), 0.03) * np.clip((at_x(775) - s_) / 0.25, 0.1, 1) * 0.7), far=0.45, many=140), puff=0.0010, slant=0.0, gap=0.034)
for s in (-1, 1):  # Dark spots over her hips and one shoulder.
    w.patch(body, q(496, 520, 30 * s), (0.88 * s, 0.46, 0.05), lambda a: oval(0.078, 0.092)(a) * (1 + 0.10 * np.sin(2 * a + 1) + 0.08 * np.sin(3 * a)), SPOT, turn=0.5 * s, sew=False, depth=0.13)
    w.patch(body, q(548, 575, 20 * s), (0.97 * s, 0.10, 0.22), lambda a: oval(0.052, 0.108)(a) * (1 + 0.10 * np.sin(2 * a)), SPOT, turn=0.30 * s, sew=False, depth=0.10)
    w.patch(body, q(556, 520, 20 * s), (0.86 * s, 0.46, 0.18), oval(0.018, 0.036), SPOT, sew=False, depth=0.08)
    w.patch(body, q(300, 560, 30 * s), (0.95 * s, 0.25, -0.12), lambda a: oval(0.062, 0.070)(a) * (1 + 0.12 * np.sin(3 * a + 2)), SPOT, turn=0.4 * s, sew=False, depth=0.10)
from estela_face import make_face

morphs, blush, forehead = make_face(w, K, q, px, GREEN, JAW, MOUTH, TONGUE)

# ---------------------------------------------------------------- lids and brows
for i, (s, n) in enumerate(((-1, "l"), (1, "r"))):
    c, z = EYE[i], EYE_WAY[i]; x = unit(np.cross(A(0, 1, 0), z)); y = np.cross(z, x); B = np.stack([x, y, z], 1)
    for bone, r0, r1, lean in (("lid_", 1.035, 1.13, np.radians(162)), ("under_", 1.02, 1.10, np.radians(-160))):
        n_ = y * np.sin(lean) + z * np.cos(lean)  # The way each shell bulges. Open, it sits behind the ball. Turning the bone draws it over.
        def lid(P, c=c, n_=n_, r0=r0, r1=r1):
            v = P - c; r = np.linalg.norm(v, axis=1); h = v @ n_; t = (r1 - r0) * EYE_R / 2; m = (r1 + r0) * EYE_R / 2
            shell = np.maximum(np.abs(r - m) - t, -h); rim = np.hypot(np.linalg.norm(v - h[:, None] * n_, axis=1) - m, h) - t * 1.3
            return np.minimum(shell, rim)
        p = w.part(lid, c - EYE_R * 1.35, c + EYE_R * 1.35, 1400, [(w.id(bone + n), A(0, 0, 0), A(0, 0, 1))], GREEN, voxel=0.0028, lumps=0.0005); p.face = lambda P: P[:, 0] < 9; p.lit = 0.88
    way_ = np.array([(21, 414), (28, 411), (34, 413), (42, 417), (49, 422), (53, 429)], F)
    girth = np.array([4.5, 7.3, 7.6, 6.6, 5.0, 3.1]) * K
    at = forehead(way_[:, 0] * s, way_[:, 1])
    brow = np.concatenate([at - A(0, 0, 0.45) * girth[:, None], girth[:, None]], 1)
    rib = Chain(brow, many=50, belly=A(0, 0, -1))
    w.part(rib, brow[:, :3].min(0) - 0.02, brow[:, :3].max(0) + 0.02, 1500, [(w.id("brow_in_" + n), brow[0, :3], brow[1, :3]), (w.id("brow_" + n), brow[2, :3], brow[3, :3]), (w.id("brow_out_" + n), brow[4, :3], brow[5, :3])], BROW, voxel=0.0026, soft=0.020, lumps=0.0012).face = lambda P: P[:, 0] < 9

# ---------------------------------------------------------------- legs
for s in (-1, 1):
    flip = A(s, 1, 1)
    for bone, spec, foot, size in (("leg_f", ((272, 668, 76, 33), (274, 700, 82, 40), (276, 750, 87, 41), (273, 805, 91, 41), (268, 838, 93, 42)), 262, 45),
                                   ("leg_b", ((510, 592, 78, 40), (512, 640, 86, 52), (522, 710, 91, 48), (531, 775, 93, 43), (530, 838, 94, 44)), 522, 47)):
        bone += "l" if s < 0 else "r"; front = foot == 262
        tube = Chain(rows(*spec), many=90, belly=A(1, 0, 0), flat=0.96)
        def leg_shape(P, tube=tube, foot=foot, size=size, s=s):
            Q = P * A(s, 1, 1); d = smin(tube(Q), px_ball(foot, 846, 93, size + 7, 27, size + 1)(Q), 16 * K); return smax(d, 0.004 - P[:, 1], 0.014)
        leg = w.part(leg_shape, q(foot - 80, 880, 20 * s), q(foot + 90, 530, 160 * s), 3300, [(w.id(bone), A(0, 0, 0), A(0, 0, 1))], GREEN, voxel=0.0046, lumps=0.0016)
        u = np.linspace(tube.length[-1] - 0.02, 0.0, 60); arch = np.linspace(0, np.pi, 44)
        c1, d1 = tube.ray(u, np.full(60, 0.50)); c2, d2 = tube.ray(u[::-1], np.full(60, np.pi - 0.40)); r_ = tube.r[0]
        arc = unit(np.stack([0.42 + 0.0 * arch, np.sin(arch) * 1.0, -np.cos(arch)], 1))
        seam(leg, lay(leg_shape, np.concatenate([c1, np.tile(tube.c[:1], (44, 1)), c2]) * flip, np.concatenate([d1, arc, d2]) * flip, far=0.2), gap=0.030)
        if not front: w.patch(leg, A(*q(527, 622, 70)) * flip, (0.96 * s, 0.10, 0.18), lambda a: oval(0.060, 0.092)(a) * (1 + 0.10 * np.sin(2 * a + 2)), SPOT, turn=0.4 * s, sew=False, depth=0.12)
        for a in (-0.66, 0.02, 0.70):
            out = A(np.sin(a), 0, -np.cos(a)); c = A(*q(foot, 848, 93)) + out * A(size - 1, 0, size + 6) * K
            nail = ball((0, 0, 0), (13.5 * K, 19.5 * K, 11 * K)); B = np.stack([A(np.cos(a), 0, np.sin(a)), A(0, 1, 0), -out], 1)
            w.part((lambda P, nail=nail, c=c, B=B, s=s: smax(nail((P * A(s, 1, 1) - c) @ B), 0.003 - P[:, 1], 0.006)), c * flip - 0.045, c * flip + 0.045, 340, [(w.id(bone), A(0, 0, 0), A(0, 0, 1))], NAIL, voxel=0.0028, lumps=0.0006)

# ---------------------------------------------------------------- plates and spikes
def spade(wd, h):
    side = spline([(0.33 * wd, -0.030), (0.42 * wd, 0.14 * h), (0.50 * wd, 0.42 * h), (0.40 * wd, 0.68 * h), (0.20 * wd, 0.88 * h), (0.0, h)], 16)
    return np.concatenate([side, side[:-1][::-1] * A(-1, 1)])
PLATES = []
# One line along her back, each a little to the other side of the seam.
for i, (x0, slope, tall, wd) in enumerate(((208, -0.42, 52, 44), (252, -0.34, 88, 60), (314, -0.24, 104, 76), (380, -0.14, 112, 80), (458, 0.10, 142, 112), (538, 0.42, 112, 86), (592, 0.52, 96, 78), (640, 0.44, 60, 52))):
    s = (-1 if i % 2 else 1) * (0 if i == 4 else 1); tall *= K; lean = 0.22 * s
    deep = np.interp(x0, loaf.c[:, 2] / K + 392, 866 - loaf.c[:, 1] / K); base = lay(loaf, np.array([q(x0, deep)]), np.array([[s * 0.05 + 1e-6, 1, 0]]), far=0.5, many=160)[0] - A(0, 0.016, 0) + A(4 * K * s, 0, 0)
    grow_ = unit(A(lean, 1, slope)); parent = "neck2" if x0 < 220 else "neck1" if x0 < 270 else "chest" if x0 < 420 else "hips" if x0 < 560 else "tail1" if x0 < 620 else "tail2"
    w.bone("plate%d" % i, parent, base); rim = interp(tall, (0.08, 0.22), (0.0085, 0.0125))
    f, edge_, creases = slab(base, grow_, A(1, 0, 0.30 * s), spade(wd * K, tall), rim, interp(tall, (0.08, 0.22), (0.014, 0.024))); PLATES.append((base, grow_, A(1, 0, 0), tall))
    reach = tall / 2 + 0.05; mid = base + grow_ * tall / 2
    p = w.part(f, mid - reach, mid + reach, 2100 if tall > 0.13 else 1400, [(w.id("plate%d" % i), A(0, 0, 0), A(0, 0, 1))], (lambda P, N, edge_=edge_, rim=rim: np.where(edge_(P) > -2.05 * rim, CORAL, MANGO)), voxel=0.0038, lumps=0.0010)
    for line in creases: w.seam(p, line, closed=True, puff=0.0006, dent=0.0026, sew=False)
for s in (-1, 1):
    for r in (((694, 566, 10, 15), (700, 535, 20, 17), (708, 500, 31, 12.5), (714, 464, 40, 4.5)), ((738, 572, 8, 13), (752, 556, 24, 15), (778, 536, 44, 11), (802, 516, 58, 4))):
        spike = Chain(rows(*r), belly=A(1, 0, 0), many=40)
        w.part((lambda P, f=spike, s=s: f(P * A(s, 1, 1))), q(r[0][0] - 30, 600, -20 * s), q(r[3][0] + 14, r[3][1] - 16, 80 * s), 700, [(w.id("tail4" if r[0][0] > 700 else "tail3"), A(0, 0, 0), A(0, 0, 1))], HORN, voxel=0.0034, lumps=0.0010)


if __name__ == "__main__":
    w.finish(morphs=morphs, blush=blush)
