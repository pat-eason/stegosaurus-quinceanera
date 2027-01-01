"""Estela's family, built to her standard: her looped wool, and her sculpted
face with the same shapes, lids and brows, so FaceRig works them too."""
from guests import *
import estela_face
from estela_face import make_face, eyelids

HERE = os.path.dirname(os.path.abspath(__file__)); WOOL = Swatch(HERE + "/swatches/felt.jpg", 0.60)
GOLD = tuple(hexa("f0b23c")); STITCH = dict(gap=0.0205, length=0.0150, thick=0.0023, color=tuple(hexa("e6d3a6")), slant=0.08)


def head_of(crown=((146, 462, 0), (57, 76, 74)), snout=((63, 501, 0), (52, 39, 59)), jaw=((82, 523, 0), (60, 44, 63)), cheek=((110, 503, 54), (36, 31, 31)), bridge=((92, 474, 0), (33, 34, 19)), eye=((104, 459, 40), 24.5)):
    """Her head as soft balls run together, like estela_face.head_form, with other sizes. In her drawing's pixels."""
    def form(P):
        Q = P * A(1, 1, 0) + np.abs(P) * A(0, 0, 1); b = lambda c: ball(*c)(Q)
        d = smin(smin(b(crown), smin(b(snout), b(bridge), 12), 20), b(jaw), 9); d = smin(d, b(cheek), 16)
        e = Q - A(*eye[0]); far = np.linalg.norm(e, axis=1); way = unit(A(-.66, .36, .66))
        d = smin(d, np.maximum(far - eye[1] - 9.5, e @ way - 2.5), 7)
        return smax(d, eye[1] + 2 - np.linalg.norm(e - A(0, -1.4, 0), axis=1), 3)
    return form


class Kin(Relative):
    BONES = dict(hips=(0, 0.30, 0.02), chest=(0, 0.55, 0.01), neck=(0, 0.76, -0.01), head=(0, 0.87, -0.02))
    ARM = ((0.19, 0.66, -0.01), (0.27, 0.53, -0.02), (0.305, 0.42, -0.03)); TAIL = ((0, 0.25, 0.20), (0, 0.15, 0.31), (0, 0.08, 0.41)); FOOT = (0.115, 0.14, 0.0)

    def __init__(self, name, skin, strand, belly, size=3072):
        self.sketch = False
        Workshop.__init__(self, name, size if len(sys.argv) < 2 else None)
        self.skin = self.looped(skin, strand, 0.70, (1.17, 1.05, 0.78), (0.85, 0.94, 1.04)); self.belly = self.looped(belly, "f0e3be", 0.50)
        self.NAIL, self.HORN = self.felted("f1e2c3", 0.30), self.felted("dcc9ad", 0.35)
        self.skeleton()

    def felted(self, tone, mottle=1.0): return self.cloth(dict(kind="scan", base=hexa(tone), swatch=WOOL, mottle=mottle, gap=0.105))
    def looped(self, tone, strand, mottle=0.65, warm=(1.06, 1.02, 0.90), cool=(0.93, 0.97, 1.02), fine=520, bold=360):
        return self.cloth(dict(kind="scan", base=hexa(tone), swatch=WOOL, mottle=mottle, gap=0.105, strand=hexa(strand), warm=A(*warm), cool=A(*cool), loops=((fine, 0.0052, 0.00055), (bold, 0.0060, 0.00072))))

    def skeleton(self):
        up = ""
        for n in ("hips", "chest", "neck", "head"): self.bone(n, up, self.BONES[n]); up = n
        for i, at in enumerate(self.TAIL): self.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", at)
        for s in (-1, 1):
            for i, at in enumerate(self.ARM): self.bone("arm%d_%d" % (s, i + 1), "arm%d_%d" % (s, i) if i else "chest", A(*at) * A(s, 1, 1))
            self.bone("foot%d" % s, "hips", A(*self.FOOT) * A(s, 1, 1))

    # ------------------------------------------------ face
    def kin_face(self, at, size, form, eye, brow, brow_cloth, mouth="531216", tongue="df767f", stitches=True, girth=(6.1, 7.2, 7.5, 7.2, 6.5, 5.2), lash="291e19"):
        """at: the middle between her eyes. size: meters to a pixel of Estela's drawing. eye: its place and size in those pixels."""
        K, (ex, ey, es), er = size, *eye; c = A(*at); self.K = K
        q = lambda x, y, side=0.0: (c[0] + side * K, c[1] + (ey - y) * K, c[2] + (x - ex) * K)
        px = lambda P: ((P[:, 2] - c[2]) / K + ex, ey - (P[:, 1] - c[1]) / K, (P[:, 0] - c[0]) / K)
        self.q = q; estela_face.head_form, estela_face.EYE_AT, estela_face.EYE_SIZE = form, eye[0], er
        self.bone("jaw", "head", q(134, 513)); self.eyes = [A(*q(ex, ey, es * s)) for s in (-1, 1)]; ways = [unit(A(0.10 * s, 0.0, -0.995)) for s in (-1, 1)]
        for s, n in ((-1, "l"), (1, "r")):
            e = self.eyes[(s + 1) // 2]; self.bone("lid_" + n, "head", e); self.bone("under_" + n, "head", e)
            self.bone("brow_" + n, "head", q(ex, ey - 45, 36 * s)); self.bone("brow_in_" + n, "brow_" + n, q(ex - 4, ey - 49, 24 * s)); self.bone("brow_out_" + n, "brow_" + n, q(ex + 12, ey - 37, 52 * s))
        self.MOUTH, self.TONGUE = self.felted(mouth, 0.45), self.felted(tongue, 0.30)
        self.morphs, self.blush, self.forehead = make_face(self, K, q, px, self.skin, self.belly, self.MOUTH, self.TONGUE, STITCH["color"] if stitches else None)
        if stitches:  # Cream stitches from between the eyes up over the dome.
            y = np.array((452, 443, 434, 425, 416, 408), F); p = [self.forehead(0 * y + k, y) for k in (-5, 0, 5)]
            for l, c_, r in zip(*p): n = unit(np.cross(r - l, A(0, 0.8, 0.6))); self.yarn(np.stack([l - n * K * 0.6, c_ + n * K * 1.5, r - n * K * 0.6]), np.full(3, 1.45 * K), STITCH["color"], "head", up=n, around=5)
        dark = self.cloth(plain(lash)); self.brows = []
        for i, (s, n) in enumerate(((-1, "l"), (1, "r"))):
            eyelids(self, self.eyes[i], ways[i], er * K, n, self.skin, dark)
            way = np.array(brow, F); g = np.array(girth) * K; on = self.forehead(way[:, 0] * s, way[:, 1])
            on[:, 1] += K; on[:, 2] = np.polyval(np.polyfit(way[:, 0], on[:, 2], 2), way[:, 0]) - 3.0 * K
            r = np.concatenate([on - A(0, 0, 0.38) * g[:, None], g[:, None]], 1); rib = Chain(r, many=50, belly=A(0, 0, -1)); self.brows.append(rib)
            self.part(rib, r[:, :3].min(0) - 0.02, r[:, :3].max(0) + 0.02, 1500, [(self.id("brow_in_" + n), r[0, :3], r[1, :3]), (self.id("brow_" + n), r[2, :3], r[3, :3]), (self.id("brow_out_" + n), r[4, :3], r[5, :3])], brow_cloth, voxel=0.0026, soft=0.020, lumps=0.0012).face = lambda P: P[:, 0] < 99

    def finish(self): super().finish(morphs=self.morphs, blush=self.blush)

    # ------------------------------------------------ trimmings in yarn and metal
    def sewn(self, part, line, **more): self.seam(part, line, **{**STITCH, **more})

    def beads(self, line, n, key, size=0.0042, gap=0.0135, color=GOLD, closed=False):
        """A string of round metal beads, sitting half out of the cloth."""
        at, _ = resample(np.asarray(line, F), gap, closed); n = np.broadcast_to(np.asarray(n, F), np.shape(line)); pick = cKDTree(line).query(at)[1]
        for p, up in zip(at, unit(n[pick])):
            u = np.linspace(-1, 1, 5); side = unit(np.cross(up, A(0.31, 0.9, 0.2)))
            self.yarn(p + up * size * 0.35 + side * (u * size * 0.98)[:, None], size * np.sqrt(np.maximum(1 - u * u, 0.02)), np.asarray(color) * self.luck.uniform(0.88, 1.12), key, up=up, around=6)

    def curls(self, rib, key, many, size=0.0060, thick=0.0011, color="4a2d22", seed=3, along=(0.0, 1.0), turn=(-np.pi, np.pi), back=0.0008):
        """Springy hairs lying on a cord."""
        luck = np.random.default_rng(seed); L = rib.length[-1]; s = luck.uniform(along[0] * L, along[1] * L, many); a = luck.uniform(*turn, many)
        c, d = rib.ray(s, a); at = lay(rib, c, d, far=0.12, many=40); u = np.linspace(0, 1, 7)
        tan = unit(np.stack([np.interp(s, rib.length, rib.t[:, k]) for k in range(3)], 1)); tone = hexa(color)
        for i in range(many):
            across = unit(np.cross(d[i], tan[i])); w = luck.uniform(1.6, 3.4); ph = luck.uniform(0, 6); r = size * luck.uniform(0.35, 0.8); run = size * luck.uniform(2.0, 4.2); veer = luck.normal(0, 0.5)
            line = at[i] - d[i] * back + (tan[i] * np.cos(veer) + across * np.sin(veer)) * ((u - 0.5) * run)[:, None] + across * (r * np.sin(w * 2 * u + ph))[:, None] + d[i] * (r * 0.55 * (1 + np.cos(w * 2 * u + ph)) - 0.3 * thick)[:, None]
            self.yarn(line, thick * np.array([0.5, 1, 1, 1, 1, 1, 0.5]), tone * luck.uniform(0.75, 1.45), key, up=d[i], around=4)

    def on(self, y, a, shape=None): return self.around(y, a, shape or self.trunk)
    def around(self, y, a, shape=None, far=0.45):
        y, a = np.broadcast_arrays(np.asarray(y, F), np.asarray(a, F)); c = np.stack([0 * y, y, np.interp(y, self.trunk.c[::-1, 1], self.trunk.c[::-1, 2])], 1)
        return lay(shape or self.trunk, c, np.stack([np.sin(a), 0 * a, -np.cos(a)], 1), far=far, many=120)

    def front(self, x, y, shape):
        """Onto the front of a shape, straight at a place across and up."""
        x, y = np.broadcast_arrays(np.asarray(x, F), np.asarray(y, F)); return lay(shape, np.stack([x, y, 0 * y - 0.02], 1), np.tile(A(0, 0, -1), (len(y), 1)), far=0.45, many=120)

    def leaf(self, bone, at, up, face, tall, wide, rim, middle, tris=1500, thick=0.013, thread="f08c66"):
        """A back plate shaped like Estela's: pointed, rolled edge, whipped with thread."""
        side = spline([(0.30 * wide, -0.03), (0.42 * wide, 0.16 * tall), (0.50 * wide, 0.42 * tall), (0.40 * wide, 0.68 * tall), (0.20 * wide, 0.88 * tall), (0.0, tall)], 16); o = np.concatenate([side, side[:-1][::-1] * A(-1, 1)]); rim_ = interp(tall, (0.07, 0.17), (0.0070, 0.0110))
        f, edge_, creases = slab(at, up, face, o, rim_, thick); c = A(*at) + unit(A(*up)) * tall / 2; m = tall / 2 + 0.05
        p = self.part(f, c - m, c + m, tris, [(self.id(bone), A(*at), A(*at) + unit(A(*up)) * tall)], lambda P, N: np.where(edge_(P) > -2.05 * rim_, rim, middle), voxel=0.0036, lumps=0.0009)
        for line in creases: self.seam(p, line, closed=True, puff=0.0006, dent=0.0024, color=tuple(hexa(thread)), gap=0.0115, length=0.0110, thick=0.0016, slant=0.2)
        return p

    def flower(self, bone, at, n, size, petal, leaf=None, heart=GOLD, petals=5):
        at, n = A(*at), unit(A(*n)); x, y, _ = (k[0] for k in frame(n[None])); m = np.stack([x, y, n], 1)
        if leaf is not None:
            for a in (0.5, 2.5, 4.4): d = x * np.cos(a) + y * np.sin(a); self.lump(bone, at + d * size * 0.95 - n * 0.004, (size * 0.62, size * 0.30, 0.0045), leaf, 300, basis=np.stack([d, np.cross(n, d), n], 1), voxel=0.0030, lumps=0.0004)
        for i in range(petals):
            a = np.pi / 2 + i * 2 * np.pi / petals; d = x * np.cos(a) + y * np.sin(a); self.lump(bone, at + d * size * 0.56 + n * 0.003, (size * 0.46, size * 0.36, size * 0.17), petal, 420 if size > 0.03 else 160, basis=np.stack([d, np.cross(n, d), n], 1), voxel=min(0.0030, size * 0.13), lumps=0.0006)
        for i in range(7): a = i * 2.4; r = size * 0.075 * np.sqrt(i) * 1.15; p = at + n * size * 0.24 + (x * np.cos(a) + y * np.sin(a)) * r; self.beads(np.stack([p, p + x * 1e-4]), n, bone, size=size * 0.085, gap=1, color=heart)

    def stand(self, rows, paint, flat=0.86, tris=7000):
        """The body, from the top down, as one stuffed column."""
        self.trunk = self.sock = Chain(rows, flat=flat, many=220); g = lambda n: self.at(n); r = A(*rows); far = r[:, 3].max() + 0.04
        spine = [(self.id("hips"), A(0, r[-1][1], 0.01), g("hips") + A(0, 0.08, 0)), (self.id("chest"), g("chest") - A(0, 0.06, 0), g("neck") - A(0, 0.05, 0)), (self.id("neck"), g("neck"), g("head") - A(0, 0.02, 0)), (self.id("head"), g("head") + A(0, 0.03, 0), A(*r[0][:3]))]
        self.spine = spine; self.body = self.part(self.trunk, (-far, r[-1][1] - far, -far), (far, r[0][1] + 0.16, far), tris, spine, paint, voxel=0.0048, soft=0.030, lumps=0.0014); return self.body
