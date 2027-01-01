"""Estela the stegosaurus, traced off her round 1 turnaround and face sheets.
Run: python art/estela.py [atlas size]"""
from workshop import *
from scipy.interpolate import PchipInterpolator
import estela_face
from estela_face import make_face, eyelids
from round_mouth import round_mouth, show_face

K = 0.00155  # Her side view is measured in pixels, 866 at the floor, 392 between her legs.
w = Workshop("estela", 3072 if len(sys.argv) < 2 or not sys.argv[1].isdigit() else None, grow=1.28)
def q(x, y, side=0.0): return (side * K, (866 - y) * K, (x - 392) * K)
def px(P): return (P[:, 2] / K + 392, 866 - P[:, 1] / K, P[:, 0] / K)  # And back again: along, down, side.
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
HERE = os.path.dirname(os.path.abspath(__file__))
# Garment cuts use the bind surfaces without baking the wool scan.
WOOL = None if os.path.basename(sys.argv[0]) == "estela_dress.py" else Swatch(HERE + "/swatches/felt.jpg", 0.60)
def felted(tone, mottle=1.0): return w.cloth(dict(kind="scan", base=hexa(tone), swatch=WOOL, mottle=mottle, gap=0.105))
def looped(tone, strand, mottle=0.65, warm=(1.06, 1.02, 0.90), cool=(0.93, 0.97, 1.02), fine=520, bold=360):
    """Felt with springy hairs in loops on top. fine and bold are meters of hair per square meter."""
    return w.cloth(dict(kind="scan", base=hexa(tone), swatch=WOOL, mottle=mottle, gap=0.105, strand=hexa(strand), warm=A(*warm), cool=A(*cool), loops=((fine, 0.0052, 0.00055), (bold, 0.0060, 0.00072))))
GREEN = looped("778062", "cbc797", 0.70, (1.17, 1.05, 0.78), (0.85, 0.94, 1.04)); CREAM = looped("d6c594", "f2e6c2", 0.50); JAW = looped("d2c292", "f0e3be", 0.50)
SPOT = felted("4c644b", 0.8); BROW = felted("505a49", 0.6); NAIL = felted("f1e2c3", 0.30); HORN = felted("dcc9ad", 0.35)
MANGO = looped("e8862c", "fbcb7c", 0.60); CORAL = felted("dd6549", 0.55); MOUTH = felted("531216", 0.45); TONGUE = felted("df767f", 0.30)
STITCH = dict(gap=0.0245, length=0.0175, thick=0.0027, color=tuple(hexa("e6d3a6")), slant=0.10)

# ---------------------------------------------------------------- bones
HINGE = A(*q(134, 513))
w.bone("hips", "", q(500, 600)); w.bone("chest", "hips", q(330, 600)); w.bone("neck1", "chest", q(238, 606)); w.bone("neck2", "neck1", q(188, 570)); w.bone("head", "neck2", q(152, 528)); w.bone("jaw", "head", HINGE)
w.bone("tail1", "hips", q(575, 590)); w.bone("tail2", "tail1", q(632, 590)); w.bone("tail3", "tail2", q(688, 588)); w.bone("tail4", "tail3", q(732, 580))
for n, parent, x, y, side in (("leg_fl", "chest", 272, 672, -72), ("leg_fr", "chest", 272, 672, 72), ("leg_bl", "hips", 512, 620, -80), ("leg_br", "hips", 512, 620, 80)): w.bone(n, parent, q(x, y, side))
for n, x, y, side in (("fl", 266, 768, -88), ("fr", 266, 768, 88), ("bl", 520, 748, -84), ("br", 520, 748, 84)): w.bone("knee_" + n, "leg_" + n, q(x, y, side))
EYE = [A(*q(104, 459, 40 * s)) for s in (-1, 1)]; EYE_R = 24.5 * K; EYE_WAY = [unit(A(0.10 * s, 0.0, -0.995)) for s in (-1, 1)]
for s, n in ((-1, "l"), (1, "r")):
    c = EYE[(s + 1) // 2]
    w.bone("lid_" + n, "head", c); w.bone("under_" + n, "head", c)
    w.bone("brow_" + n, "head", q(103, 414, 36 * s)); w.bone("brow_in_" + n, "brow_" + n, q(99, 410, 24 * s)); w.bone("brow_out_" + n, "brow_" + n, q(115, 422, 52 * s))


# ---------------------------------------------------------------- body
class Loaf:
    """A stuffed body: along, top, bottom and half width, as the side and front drawings show them. Narrower on top."""
    def __init__(self, table, keel=0.20, many=400):
        x, top, bottom, wide = np.array(table, F).T; u = np.linspace(x[0], x[-1], many); g = lambda a: PchipInterpolator(x, a)(u)
        top, bottom = g(top), g(bottom); self.c = np.stack([u * 0, 866 * K - (top + bottom) / 2 * K, (u - 392) * K], 1); self.h, self.w, self.keel = (bottom - top) / 2 * K, g(wide) * K, keel
        self.length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(self.c, axis=0), axis=1))])
    def at(self, z, a): return np.interp(z, self.c[:, 2], a)
    def __call__(self, P):
        z = P[:, 2]; g = lambda a: self.at(z, a); h, wd = g(self.h), g(self.w); v = (P[:, 1] - g(self.c[:, 1])) / h; past = np.maximum(np.maximum(self.c[0, 2] - z, z - self.c[-1, 2]), 0); m = np.minimum(h, wd)
        return (np.sqrt(v * v + (P[:, 0] / (wd * (1 - self.keel * np.clip(v, -0.6, 1)))) ** 2 + (past / (7 * K)) ** 2) - 1) * m
    def where(self, P):
        z = P[:, 2]; g = lambda a: self.at(z, a); return g(self.length), np.arctan2(P[:, 0] / g(self.w), -(P[:, 1] - g(self.c[:, 1])) / g(self.h))
    def ray(self, along, angle):
        g = lambda a: np.interp(along, self.length, a); return np.stack([g(self.c[:, k]) for k in range(3)], 1), unit(A(0, -1, 0) * (np.cos(angle) * g(self.h))[:, None] + A(1, 0, 0) * (np.sin(angle) * g(self.w))[:, None])

loaf = Loaf([(101, 519, 563, 34), (112, 492, 586, 42), (128, 478, 610, 46), (140, 455, 624, 50), (156, 412, 638, 62), (172, 414, 660, 68), (186, 432, 680, 73), (202, 457, 697, 80), (220, 482, 711, 86), (240, 498, 721, 90), (260, 500, 728, 99), (300, 463, 735, 108), (340, 432, 738, 117), (380, 404, 737, 122), (420, 393, 731, 124),
             (460, 395, 720, 122), (500, 408, 701, 117), (540, 443, 680, 106), (580, 496, 657, 94), (620, 531, 642, 76), (660, 547, 630, 60), (700, 555, 616, 49), (740, 558, 599, 38), (765, 563, 587, 26), (778, 570, 579, 9)])
at_x = lambda x: np.interp((np.asarray(x) - 392) * K, loaf.c[:, 2], loaf.length)
panel = lambda s: interp(s, at_x((142, 158, 205, 275, 350, 420, 485, 540, 580, 615, 646, 660)), (1.35, 1.26, 1.05, 0.88, 0.76, 0.76, 0.77, 0.73, 0.61, 0.50, 0.34, 0.0))

# The face has its own edge loops and follows the head rigidly into the neck.
px_ball = lambda x, y, side, rx, ry, rs: ball(q(x, y, side), (rs * K, ry * K, rx * K))
shape = loaf


def body_cloth(P, N):
    s, a = loaf.where(P)
    return np.where((np.abs(a) < panel(s)) & (s < at_x(660)), CREAM, GREEN)

spine_ = w.run("neck2", "head")[:1] + w.run("neck1", "neck2")[:1] + w.run("chest", "neck1")[:1] + w.run("chest", tip=q(415, 595)) + w.run("hips", tip=q(425, 595)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", "tail4", tip=q(775, 568))
spine_ = [(w.id("head"), A(*q(150, 520)), A(*q(60, 510)))] + spine_
body = w.part(shape, q(80, 880, -160), q(790, 384, 160), 17500, spine_, body_cloth, voxel=0.0050, soft=0.026, lumps=0.0016)

def seam(part, line, **more): w.seam(part, line, **{**STITCH, **more})
s_ = np.linspace(at_x(153), at_x(660), 400)
for side in (-1, 1): seam(body, lay(shape, *loaf.ray(s_, side * panel(s_)), far=0.45, many=140))
for s in (-1, 1):  # Dark spots grouped over her hips.
    w.patch(body, q(508, 520, 30 * s), (0.80 * s, 0.62, 0.10), lambda a: oval(0.078, 0.092)(a) * (1 + 0.10 * np.sin(2 * a + 1) + 0.08 * np.sin(3 * a)), SPOT, turn=0.5 * s, sew=False, depth=0.13)
    w.patch(body, q(556, 562, 20 * s), (0.95 * s, 0.22, 0.22), lambda a: oval(0.052, 0.108)(a) * (1 + 0.10 * np.sin(2 * a)), SPOT, turn=0.30 * s, sew=False, depth=0.10)
    w.patch(body, q(560, 535, 20 * s), (0.70 * s, 0.68, 0.18), oval(0.018, 0.036), SPOT, sew=False, depth=0.08)

morphs, blush, forehead = make_face(w, K, q, px, GREEN, JAW, MOUTH, TONGUE, STITCH["color"])
round_mouth(w, *[p for p in w.parts if hasattr(p, "pattern")][:2], estela_face.head_form, q, px, K, lip=0.55)
if os.environ.get("FACE"): w.eyes = EYE; show_face(w, K)

# ---------------------------------------------------------------- lids and brows
LASH = w.cloth(plain("291e19"))
for i, (s, n) in enumerate(((-1, "l"), (1, "r"))):
    eyelids(w, EYE[i], EYE_WAY[i], EYE_R, n, GREEN, LASH)
    way_ = np.array([(24, 418), (30, 415.5), (36, 416), (42, 418.5), (48, 423), (53, 428)], F)
    girth = np.array([6.1, 7.2, 7.5, 7.2, 6.5, 5.2]) * K
    at = forehead(way_[:, 0] * s, way_[:, 1])
    at[:, 1] += K; at[:, 2] = np.polyval(np.polyfit(way_[:, 0], at[:, 2], 2), way_[:, 0]) - 3.0 * K  # One clean arch over the dome.
    brow = np.concatenate([at - A(0, 0, 0.38) * girth[:, None], girth[:, None]], 1)
    rib = Chain(brow, many=50, belly=A(0, 0, -1))
    w.part(rib, brow[:, :3].min(0) - 0.02, brow[:, :3].max(0) + 0.02, 1500, [(w.id("brow_in_" + n), brow[0, :3], brow[1, :3]), (w.id("brow_" + n), brow[2, :3], brow[3, :3]), (w.id("brow_out_" + n), brow[4, :3], brow[5, :3])], BROW, voxel=0.0026, soft=0.020, lumps=0.0012).face = lambda P: P[:, 0] < 9

# ---------------------------------------------------------------- legs
for s in (-1, 1):
    flip = A(s, 1, 1)
    for bone, spec, foot, size in (("leg_f", ((272, 668, 76, 33), (274, 700, 82, 40), (276, 750, 87, 41), (273, 805, 91, 41), (268, 838, 93, 42)), 262, 45),
                                   ("leg_b", ((510, 592, 72, 40), (512, 640, 79, 51), (522, 710, 84, 51), (531, 775, 86, 49), (530, 838, 87, 43)), 522, 45)):
        bone += "l" if s < 0 else "r"; front = foot == 262; knee = bone.replace("leg", "knee")
        tube = Chain(rows(*spec), many=90, belly=A(1, 0, 0), flat=0.96)
        def leg_shape(P, tube=tube, foot=foot, size=size, s=s):
            Q = P * A(s, 1, 1); d = smin(tube(Q), px_ball(foot, 846, 93, size + 7, 27, size + 1)(Q), 16 * K); return smax(d, 0.004 - P[:, 1], 0.014)
        leg = w.part(leg_shape, q(foot - 80, 880, 20 * s), q(foot + 90, 530, 160 * s), 3300, [(w.id(bone), A(*q(spec[0][0], spec[0][1], 84)) * flip, w.at(knee)), (w.id(knee), w.at(knee), A(*q(foot, 850, 92)) * flip)], GREEN, voxel=0.0046, lumps=0.0016)
        u = np.linspace(tube.length[-1] - 0.02, 0.0, 60); arch = np.linspace(0, np.pi, 44)
        c1, d1 = tube.ray(u, np.full(60, 0.50)); c2, d2 = tube.ray(u[::-1], np.full(60, np.pi - 0.40)); r_ = tube.r[0]
        arc = unit(np.stack([0.42 + 0.0 * arch, np.sin(arch) * 1.0, -np.cos(arch)], 1))
        seam(leg, lay(leg_shape, np.concatenate([c1, np.tile(tube.c[:1], (44, 1)), c2]) * flip, np.concatenate([d1, arc, d2]) * flip, far=0.2), gap=0.030)
        if not front: w.patch(leg, A(*q(540, 606, 70)) * flip, (0.96 * s, 0.10, 0.18), lambda a: oval(0.060, 0.092)(a) * (1 + 0.10 * np.sin(2 * a + 2)), SPOT, turn=0.4 * s, sew=False, depth=0.12)
        for a in (-0.66, 0.02, 0.70):
            out = A(np.sin(a), 0, -np.cos(a)); c = A(*q(foot, 851, 93)) + out * A(size - 4, 0, size + 3) * K
            nail = ball((0, 0, 0), (15 * K, 18.5 * K, 12 * K)); B = np.stack([A(np.cos(a), 0, np.sin(a)), unit(A(0, 1, 0) - 0.28 * out), -unit(out + A(0, 0.28, 0))], 1)
            w.part((lambda P, nail=nail, c=c, B=B, s=s: smax(nail((P * A(s, 1, 1) - c) @ B), 0.003 - P[:, 1], 0.006)), c * flip - 0.045, c * flip + 0.045, 340, [(w.id(knee), A(0, 0, 0), A(0, 0, 1))], NAIL, voxel=0.0028, lumps=0.0006)

# ---------------------------------------------------------------- plates and spikes
def spade(wd, h):
    side = spline([(0.33 * wd, -0.030), (0.42 * wd, 0.14 * h), (0.50 * wd, 0.42 * h), (0.40 * wd, 0.68 * h), (0.20 * wd, 0.88 * h), (0.0, h)], 16)
    return np.concatenate([side, side[:-1][::-1] * A(-1, 1)])
PLATES = []; BINDING = tuple(hexa("f08c66"))
# Root, tilt, height and width as the side drawing shows them. They stand in pairs down both sides of the seam and lean out,
# so that from the front they open around the biggest one like a fan. side is how far each leans. A pair moves together.
ROWS = ((212, -0.40, 54, 56, 0.95), (256, -0.30, 80, 80, 0.86), (314, -0.24, 92, 94, 0.70), (378, -0.14, 98, 98, 0.50), (456, 0.06, 122, 128, 0.0), (534, 0.40, 98, 102, 0.50), (589, 0.52, 92, 96, 0.68), (637, 0.44, 54, 60, 0.85))
for i, x0, slope, tall, wd, side in [(i, *r[:4], r[4] * s) for i, r in enumerate(ROWS) for s in ((1, -1) if r[4] else (1,))]:
    s = np.sign(side); lean = side; tall *= K * np.sqrt(1 + side * side / (1 + slope * slope)); turned = A(1, 0, -0.70 * s or 0.58); wd *= 1.14 if s else 1.06  # Each row also faces halfway forward, so the front sees petals and not edges.
    deep = np.interp(x0, loaf.c[:, 2] / K + 392, 866 - loaf.c[:, 1] / K); base = lay(loaf, np.array([q(x0, deep)]), np.array([[side * 0.42, 1, 0]]), far=0.5, many=160)[0] - A(0, 0.014, 0)
    grow_ = unit(A(lean, 1, slope)); parent = "neck2" if x0 < 220 else "neck1" if x0 < 270 else "chest" if x0 < 420 else "hips" if x0 < 560 else "tail1" if x0 < 620 else "tail2"
    if side >= 0: w.bone("plate%d" % i, parent, base * A(0, 1, 1))
    rim = interp(tall, (0.08, 0.22), (0.0085, 0.0125))
    f, edge_, creases = slab(base, grow_, turned, spade(wd * K, tall), rim, interp(tall, (0.08, 0.22), (0.014, 0.024)), cup=2.6 * s); PLATES.append((base, grow_, turned, tall, f, i))
    reach = tall / 2 + 0.05; mid = base + grow_ * tall / 2
    p = w.part(f, mid - reach, mid + reach, 3000 if tall > 0.13 else 1700, [(w.id("plate%d" % i), A(0, 0, 0), A(0, 0, 1))], (lambda P, N, edge_=edge_, rim=rim: np.where(edge_(P) > -2.05 * rim, CORAL, MANGO)), voxel=0.0038, lumps=0.0010)
    for line in creases: w.seam(p, line, closed=True, puff=0.0006, dent=0.0026, color=BINDING, gap=0.0125, length=0.0135, thick=0.0018, slant=0.25)
# The back seam, sewn down both sides of the plates, just clear of their feet.
s_ = np.linspace(at_x(190), at_x(766), 400); wide = np.maximum(np.interp(s_, loaf.length, loaf.w), 0.03)
marks = A((227, 541), (284, 520), (339, 490), (398, 452), (455, 428), (534, 460), (609, 543), (689, 567))  # Where the side view must show it.
out_ = np.abs(lay(shape, np.array([q(a, b) for a, b in marks]), np.tile(A(1, 0, 0), (len(marks), 1)), far=0.45, many=200)[:, 0])
clear = np.minimum(PchipInterpolator([at_x(190), *at_x(marks[:, 0]), at_x(766)], [0.6 * out_[0], *out_, 0.008])(s_), 0.92 * wide)
for side in (-1, 1): seam(body, lay(shape, *loaf.ray(s_, np.pi + side * np.arcsin(clear / wide)), far=0.45, many=140), puff=0.0016, slant=0.0, gap=0.030, length=0.019, thick=0.0031)
for s in (-1, 1):
    for r in (((694, 566, 12, 17), (700, 538, 24, 20), (707, 507, 38, 15.5), (713, 474, 50, 5.5)), ((734, 574, 12, 16), (750, 558, 28, 19), (773, 540, 46, 14.5), (795, 521, 60, 5.5))):
        spike = Chain(rows(*r), belly=A(1, 0, 0), many=40)
        w.part((lambda P, f=spike, s=s: f(P * A(s, 1, 1))), q(r[0][0] - 30, 600, -20 * s), q(r[3][0] + 14, r[3][1] - 16, 80 * s), 700, [(w.id("tail4" if r[0][0] > 700 else "tail3"), A(0, 0, 0), A(0, 0, 1))], HORN, voxel=0.0034, lumps=0.0010)


if __name__ == "__main__":
    w.finish(morphs=morphs, blush=blush)
