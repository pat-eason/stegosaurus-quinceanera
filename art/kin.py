"""Estela's family, built to her standard: her looped wool, and her sculpted
face with the same shapes, lids and brows, so FaceRig works them too."""
import json
from guests import *
import estela_face
from estela_face import make_face, eyelids
from muzzle import head_of_balls, muzzle_face, small_teeth
from round_mouth import keep_inside, round_mouth, show_face

HERE = os.path.dirname(os.path.abspath(__file__)); WOOL = Swatch(HERE + "/swatches/felt.jpg", 0.60)
GOLD = tuple(hexa("f0b23c")); STITCH = dict(gap=0.0205, length=0.0150, thick=0.0023, color=tuple(hexa("e6d3a6")), slant=0.08)


def head_of(crown=((146, 462, 0), (57, 76, 74)), snout=((63, 501, 0), (52, 39, 59)), jaw=((82, 523, 0), (60, 44, 63)), cheek=((110, 503, 54), (36, 31, 31)), bridge=((92, 474, 0), (33, 34, 19)), eye=((104, 459, 40), 24.5), rim=9.5, cup=(-.66, .36, .66)):
    """Her head as soft balls run together, like estela_face.head_form, with other sizes. In her drawing's pixels.
    rim: how thick the wool is around her eyes. Thin rims let them stand out of her head.
    cup: which way the wool around her eyes opens. Where it reaches over the top of them on the inside, she glares."""
    def form(P):
        Q = P * A(1, 1, 0) + np.abs(P) * A(0, 0, 1); b = lambda c: ball(*c)(Q)
        d = smin(smin(b(crown), smin(b(snout), b(bridge), 12), 20), b(jaw), 9); d = smin(d, b(cheek), 16)
        e = Q - A(*eye[0]); far = np.linalg.norm(e, axis=1); way = unit(A(*cup))
        d = smin(d, np.maximum(far - eye[1] - rim, e @ way - 2.5), 7)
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
    thick = 1.0  # How coarse the curls of wool are. Somebody twice as big in her drawing needs them twice as big.
    def looped(self, tone, strand, mottle=0.65, warm=(1.06, 1.02, 0.90), cool=(0.93, 0.97, 1.02), fine=520, bold=360):
        return self.cloth(dict(kind="scan", base=hexa(tone), swatch=WOOL, mottle=mottle, gap=0.105, strand=hexa(strand), warm=A(*warm), cool=A(*cool), loops=((fine / self.thick, 0.0052 * self.thick, 0.00055 * self.thick), (bold / self.thick, 0.0060 * self.thick, 0.00072 * self.thick))))

    def skeleton(self):
        up = ""
        for n in ("hips", "chest", "neck", "head"): self.bone(n, up, self.BONES[n]); up = n
        for i, at in enumerate(self.TAIL): self.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", at)
        for s in (-1, 1):
            for i, at in enumerate(self.ARM): self.bone("arm%d_%d" % (s, i + 1), "arm%d_%d" % (s, i) if i else "chest", A(*at) * A(s, 1, 1))
            hip, foot = A(self.FOOT[0] * 0.86, self.BONES["hips"][1] * 0.95, self.FOOT[2]), A(*self.FOOT); knee = (hip + foot) / 2 + A(0, 0, -0.012)
            for n, up, at in (("leg", "hips", hip), ("knee", "leg%d" % s, knee), ("foot", "knee%d" % s, foot)): self.bone("%s%d" % (n, s), up, at * A(s, 1, 1))

    def part(self, shape, low, high, tris, skin, *more, **extra):
        """A leg held by its foot and the hips gets its thigh and knee too."""
        ids = [b[0] for b in skin]
        for s in (-1, 1) if any(b[0] == "knee1" for b in self.bones) else ():
            if self.id("foot%d" % s) in ids and self.id("hips") in ids:
                hip, knee, foot = (self.at("%s%d" % (n, s)) for n in ("leg", "knee", "foot"))
                skin = [b for b in skin if b[0] != self.id("hips")] + [(self.id("knee%d" % s), knee, foot), (self.id("leg%d" % s), hip, knee), (self.id("hips"), hip + A(0, 0.09, 0), hip + A(0, 0.02, 0))]
        return super().part(shape, low, high, tris, skin, *more, **extra)

    # ------------------------------------------------ face
    def kin_face(self, at, size, form, eye, brow, brow_cloth, mouth="531216", tongue="df767f", stitches=True, girth=(6.1, 7.2, 7.5, 7.2, 6.5, 5.2), lash="291e19", lids=None, stretch=(1, 1, 1), lips=None, gather=True, purse=(1.0, 0.0), snout=None, muzzle=None):
        """at: the middle between her eyes. size: meters to a pixel of Estela's drawing. eye: its place and size in those pixels."""
        K, (ex, ey, es), er = size, *eye; c = A(*at); self.K, self.eye_size = K, er * K
        X, Y, S = (K * v for v in stretch)  # stretch: along the snout, up, and across.
        q = lambda x, y, side=0.0: (c[0] + side * S, c[1] + (ey - y) * Y, c[2] + (x - ex) * X)
        px = lambda P: ((P[:, 2] - c[2]) / X + ex, ey - (P[:, 1] - c[1]) / Y, (P[:, 0] - c[0]) / S)
        self.q = q; estela_face.head_form, estela_face.EYE_AT, estela_face.EYE_SIZE = form, eye[0], er
        self.bone("jaw", "head", q(134, 513)); self.eyes = [A(*q(ex, ey, es * s)) for s in (-1, 1)]; ways = [unit(A(0.10 * s, 0.0, -0.995)) for s in (-1, 1)]
        for s, n in ((-1, "l"), (1, "r")):
            e = self.eyes[(s + 1) // 2]; self.bone("lid_" + n, "head", e); self.bone("under_" + n, "head", e)
            h = 1.0 if er > 20 else er / 24.5  # Small eyes, small brows.
            self.bone("brow_" + n, "head", q(ex, ey - 45 * h, 36 * h * s)); self.bone("brow_in_" + n, "brow_" + n, q(ex - 4 * h, ey - 49 * h, 24 * h * s)); self.bone("brow_out_" + n, "brow_" + n, q(ex + 12 * h, ey - 37 * h, 52 * h * s))
        self.MOUTH, self.TONGUE = self.felted(mouth, 0.45), self.felted(tongue, 0.30)
        if muzzle:  # A mouth of her own, for long and big muzzles. See muzzle.py.
            self.morphs, self.blush, self.forehead = muzzle_face(self, form, K, q, px, eye, wool=self.skin, cream=self.belly, mouth=self.MOUTH, pink=self.TONGUE, **{k: v for k, v in muzzle.items() if k not in ("oo", "brow", "brow_back")})
            round_mouth(self, *[p for p in self.parts if hasattr(p, "pattern")][:2], form, q, px, K, *purse, **muzzle.get("oo", {}))
        else: self.morphs, self.blush, self.forehead = make_face(self, K, q, px, self.skin, self.belly, self.MOUTH, self.TONGUE, STITCH["color"] if stitches is True else None)
        if gather and not muzzle: keep_inside(*[p for p in self.parts if hasattr(p, "pattern")][:2], form, q, px)
        if gather and not muzzle: round_mouth(self, *[p for p in self.parts if hasattr(p, "pattern")][:2], form, q, px, K, *purse)
        if snout is not None:
            face = next(p for p in self.parts if hasattr(p, "pattern")); self.dye_snout(face, hexa(snout))
            if hasattr(face, "second_pose"): self.dye_snout(face.second_pose, hexa(snout))
        if os.environ.get("FACE"): show_face(self, K)
        if stitches == "snout":  # One long seam, from behind her nostrils over the top of her head.
            f = next(p for p in self.parts if hasattr(p, "pattern")); ridge, up = f.v[::112], f.n[::112]; i = np.arange(41, 76) if muzzle else np.arange(50, 72); far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(ridge[i], axis=0), axis=1))]); arc = np.linspace(-1, 1, 6)[:, None]
            for u in np.arange(0, far[-1], 9.5 * K):
                p, n = (A(*[np.interp(u, far, k[i, j]) for j in range(3)]) for k in (ridge, up)); n = unit(n); self.yarn(p + K * (arc * A(5.5, 0, 0) + (1.3 - 2.6 * arc ** 2) * n), np.full(6, 1.5 * K), STITCH["color"], "head", up=n, around=5)
        elif stitches:  # Cream stitches from between the eyes up over the dome.
            y = np.array((452, 443, 434, 425, 416, 408), F); p = [self.forehead(0 * y + k, y) for k in (-5, 0, 5)]
            for l, c_, r in zip(*p): n = unit(np.cross(r - l, A(0, 0.8, 0.6))); self.yarn(np.stack([l - n * K * 0.6, c_ + n * K * 1.5, r - n * K * 0.6]), np.full(3, 1.45 * K), STITCH["color"], "head", up=n, around=5)
        if lips is not None:
            face = next(p for p in self.parts if hasattr(p, "pattern")); flat = face.v.copy(); self.paint_lips(face, *lips)
            if gather: # Plump lips are for a closed mouth. Gathered, they would fill the opening.
                for key in ("round_o", "pucker"): face.targets[key] = face.targets[key] - (face.v - flat)
            if hasattr(face, "second_pose"): self.paint_lips(face.second_pose, lips[0], 0.995, 2.2 if gather else 3.2, 0.0, 4.62)  # Her round mouths, lipstick all the way round.
        dark = self.cloth(plain(lash)); self.brows = []
        for i, (s, n) in enumerate(((-1, "l"), (1, "r"))):
            eyelids(self, self.eyes[i], ways[i], er * K, n, self.skin if lids is None else lids, dark)
            way = np.array(brow, F); g = np.array(girth) * K
            if muzzle: # They lie on the ball of her eye, a little above it.
                d = A(1, 0) * (way[:, :1] - es) + A(0, 1) * (way[:, 1:] - ey); over = er * muzzle.get("brow", 1.42); on = np.column_stack(q(ex + muzzle.get("brow_back", 0) - np.sqrt(np.maximum(over ** 2 - (d ** 2).sum(1), 4)), way[:, 1], way[:, 0] * s))
            else:
                on = self.forehead(way[:, 0] * s, way[:, 1]); on[:, 1] += K; on[:, 2] = np.polyval(np.polyfit(way[:, 0], on[:, 2], 2), way[:, 0]) - 3.0 * K
            r = np.concatenate([on - A(0, 0, 0.38) * g[:, None], g[:, None]], 1); rib = Chain(r, many=50, belly=A(0, 0, -1)); self.brows.append(rib)
            room = max(0.02, 1.4 * g.max()); self.part(rib, r[:, :3].min(0) - room, r[:, :3].max(0) + room, 1500, [(self.id("brow_in_" + n), r[0, :3], r[1, :3]), (self.id("brow_" + n), r[2, :3], r[3, :3]), (self.id("brow_out_" + n), r[4, :3], r[5, :3])], brow_cloth, voxel=0.0026, soft=0.020, lumps=0.0012).face = lambda P: P[:, 0] < 99

    def dye_snout(self, face, tone):
        """Another shade over her snout, fading out toward her eyes and cheeks."""
        old = face.paint; ratio = tone / np.asarray(self.cloths[self.skin]["base"])
        def paint(pattern, *rest, **more):
            out = old(pattern, *rest, **more); pose = rest[0] if rest else more.get("pose", face); ring = pattern[:, 0]; on = np.clip((11.6 - ring) / 2.2, 0, 1) * np.clip((ring - 4.0) / 0.6, 0, 1) * (out == self.skin) * np.clip(1.4 - 1.2 * np.abs(pattern[:, 1] - 0.55), 0, 1)
            pose.tint = np.asarray(pose.tint) * (1 + on[:, None] * (ratio - 1)); return out
        face.paint = paint

    def paint_lips(self, face, cloth, reach=0.52, full=4.7, plump=0.0085, lining=3.6):
        """Lipstick on the front of the mouth, and plumper lips under it. reach: how far round towards the corners."""
        ring, c = face.pattern[:, 0], face.pattern[:, 1]; old = face.paint
        edge = lambda c: lining + full * np.sqrt(np.clip(1 - (1 - np.clip(c, -1, 1) ** 2) / reach ** 2, 0, 1)) * (1 - 0.16 * np.exp(-(np.sqrt(1 - np.clip(c, -1, 1) ** 2) / 0.10) ** 2) * (c > 0))
        if hasattr(face, 'band'): edge = lambda c: np.interp(c, *face.band)
        e = edge(c); k = np.clip((ring - lining + 1) / np.maximum(e - lining + 1, 0.1), 0, 1.25); face.v = face.v + face.n * (plump * np.clip((e - lining) / full, 0, 1) * np.sin(np.pi * k / 1.25) ** 0.8)[:, None]; face.n = mesh_normals(face.v, face.t)
        def paint(pattern, *rest, **more):
            out = old(pattern, *rest, **more); on = (pattern[:, 0] >= lining) & (pattern[:, 0] < edge(pattern[:, 1])); pose = rest[0] if rest else more.get("pose", face); pose.tint[on] = 1; return np.where(on, cloth, out)
        face.paint = paint

    # ------------------------------------------------ skirts and bows
    def gown(self, bone, rows, low, waves, deep, thick, fabric, tris, mid=lambda y: 0 * y, voxel=0.0046):
        """A gathered skirt. rows: (height, radius) from the top down; low(angle): its hem. Returns it and a way onto its outside."""
        y0, r0 = A(*[r[0] for r in rows])[::-1], A(*[r[1] for r in rows])[::-1]; top, base = rows[0][0], rows[-1][0]
        polar = lambda P: (np.arctan2(P[:, 0], -(P[:, 2] - mid(P[:, 1]))), np.hypot(P[:, 0], P[:, 2] - mid(P[:, 1])))
        def out(y, a): k = np.clip((top - y) / (top - base), 0, 1.1); return interp(y, y0, r0) + deep * k ** 1.2 * np.cos(waves * a + 0.9 * np.sin(2 * a + 1) + 0.6 * np.sin(3 * a))
        def shape(P): a, r = polar(P); return smax(np.abs((r - out(P[:, 1], a)) * 0.82) - thick, np.maximum(P[:, 1] - top, low(a) - P[:, 1]), 0.006)
        m = max(r0) + deep + 0.05; p = self.part(shape, (-m, base - 0.07, -m), (m, top + 0.02, m), tris, [(self.id(bone), A(0, top, 0), A(0, base, 0))], fabric, voxel=voxel, lumps=0.0006)
        p.wrap = lambda P: np.stack([polar(P)[0] * max(r0), P[:, 1]], 1)
        on = lambda a, y: np.stack([np.sin(a) * (out(y, a) + thick / 0.82), 0 * a + y, mid(0 * a + y) - np.cos(a) * (out(y, a) + thick / 0.82)], 1); return p, on

    def bow(self, bone, at, n, size, fabric, tails=0.0, up=(0, 1, 0), fat=0.17):
        """A ribbon bow: two puffed loops, a knot and, if asked, two tails that long."""
        at, n = A(*at), unit(A(*n)); up = unit(A(*up) - n * (A(*up) @ n)); x = np.cross(up, n); B = np.stack([x, up, n], 1)
        for s in (-1, 1):
            o = [(0.05 * size * s, -0.13 * size), (0.45 * size * s, -0.34 * size), (0.95 * size * s, -0.38 * size), (1.02 * size * s, 0.06 * size), (0.90 * size * s, 0.42 * size), (0.45 * size * s, 0.32 * size), (0.05 * size * s, 0.13 * size)][::s]
            f, _, _ = slab(at, up, n + 0.25 * s * x, [(-u, v) for u, v in o], 0.07 * size, fat * size); m = 1.25 * size; self.part(f, at - m, at + m, 700, [(self.id(bone), at, at + n * 0.01)], fabric, voxel=max(0.0026, size * 0.045), lumps=0.0004)
            if tails: k = np.linspace(0, 1, 7); g = lambda P, s=s: self._tail(P, at, x, up, n, s, size, tails); m = tails + size * 0.4; self.part(g, at - m, at + m, 700, [(self.id(bone), at, at - up * tails)], fabric, voxel=max(0.0028, size * 0.045), lumps=0.0003)
        self.lump(bone, at + n * 0.06 * size, (0.17 * size, 0.20 * size, 0.17 * size), fabric, 260, basis=B, voxel=max(0.0024, size * 0.04), lumps=0.0003)

    @staticmethod
    def _tail(P, at, x, up, n, s, size, long):
        d = P - at; v = -(d @ up); k = np.clip(v / long, 0, 1); u = d @ x - s * size * (0.10 + 0.55 * k); w_ = size * (0.10 + 0.22 * k); end = v - long + 0.9 * np.abs(u)
        return smax(np.abs(d @ n - size * 0.10 * np.sin(k * 5 + s)) * 0.8 - 0.0045 - 0.01 * size, np.maximum(np.maximum(np.abs(u) - w_, -v), end) * 0.75, 0.004)

    acts = None  # Filled in by dinosaur.py.

    def notes(self):
        """What the game has to know about her, beside her model: where her eyes are, and whatever her file says about moods and soft parts."""
        eye, size = self.eyes[1] * self.grow, self.eye_size * self.grow
        json.dump(dict(eyes=[round(float(v), 6) for v in eye], eye=round(float(size), 6), pupil=getattr(self, "pupil", 0.40), swing=getattr(self, "swing", 0.18), head=round(230 * self.K * self.grow, 4), four_legs=any(b[0] == "arm1_1" for b in self.bones) and getattr(self, "on_fours", False), **(self.acts or {})),
                  open(os.path.join(self.out, self.name + ".json"), "w"), indent="\t")

    def finish(self):
        if not os.environ.get("SKETCH"): self.notes()
        # Necks and collars stay out of an open mouth.
        q = self.q; c = A(*q(62, 520)); room = ball(c, np.abs(A(*q(112, 520 - 27, 37)) - c)[[0, 1, 2]])
        for p in self.parts:
            if getattr(p, "tris", 0) >= 2000 and not hasattr(p, "pattern") and p.shape(c[None])[0] < 0.06: p.shape = lambda P, old=p.shape: smax(old(P), -room(P), 0.012)
        super().finish(morphs=self.morphs, blush=self.blush)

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
