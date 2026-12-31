"""What Estela's grown-up relatives share: a firm stuffed body that stands on two
short legs, a round 1 face with a real mouth, and clothes sewn from cloth."""
from workshop import *

M = lambda *v: A(*v)
SHOE = "3a2430"


class Relative(Workshop):
    """Bones are named and placed as scripts/relative.gd expects them."""
    SPINE = ((0, 0.90, -0.040, 0.086), (0, 0.80, 0.000, 0.098), (0, 0.71, 0.020, 0.122), (0, 0.59, 0.026, 0.166), (0, 0.44, 0.020, 0.200), (0, 0.31, 0.024, 0.202), (0, 0.22, 0.026, 0.165), (0, 0.17, 0.026, 0.110))

    def __init__(self, name, skin, belly, extras=(), size=None, grow=1.0):
        super().__init__(name, size if len(sys.argv) < 2 else None, grow=grow)
        self.skin, self.belly = self.cloth(skin), self.cloth(belly)
        self.CLAW, self.WOOD = self.cloth(wool("ecdcb8")), self.cloth(wood("d9a05c"))
        self.MOUTH, self.TONGUE, self.PINK = self.cloth(plain("8f2a30", "b24a48")), self.cloth(plain("e8705c", "f49a86")), self.cloth(felt("ef8a8c", "df6f74", "f9b8b2"))
        self.INK = self.cloth(plain("4a2438", "6d3d52"))
        self.skeleton()
        for n, parent, at in extras: self.bone(n, parent, at)

    def skeleton(self):
        self.bone("hips", "", (0, 0.30, 0.02)); self.bone("chest", "hips", (0, 0.55, 0.03)); self.bone("neck", "chest", (0, 0.74, 0.02)); self.bone("head", "neck", (0, 0.88, -0.04)); self.bone("jaw", "head", (0, 0.84, -0.06))
        for i, at in enumerate(((0, 0.24, 0.18), (0, 0.15, 0.31), (0, 0.11, 0.42))): self.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", at)
        for s in (-1, 1):
            for i, at in enumerate(((0.17 * s, 0.65, 0), (0.20 * s, 0.50, 0), (0.21 * s, 0.36, 0))): self.bone("arm%d_%d" % (s, i + 1), "arm%d_%d" % (s, i) if i else "chest", at)
            self.bone("foot%d" % s, "hips", (0.10 * s, 0.12, -0.02))

    # ------------------------------------------------ body
    def torso(self, dress=None, panel=lambda y: 0.95, tris=6000, seams=True):
        """dress(P, N, turn) gives a cloth, or -1 for bare skin. turn is 0 in front."""
        self.sock = sock = Chain(self.SPINE, many=200)
        def cloth(P, N):
            a = np.arctan2(P[:, 0], -(P[:, 2] - 0.022)); f = np.where(np.abs(a) < panel(P[:, 1]), self.belly, self.skin)
            if dress is None: return f
            d = dress(P, N, a); return np.where(d < 0, f, d)
        spine = [(self.id("hips"), A(0, 0.17, 0.02), A(0, 0.40, 0.02)), (self.id("chest"), A(0, 0.47, 0.03), A(0, 0.68, 0.025)), (self.id("neck"), A(0, 0.75, 0.02), A(0, 0.90, -0.03))]
        self.body = self.part(sock, (-0.27, 0.03, -0.27), (0.27, 1.02, 0.29), tris, spine, cloth, voxel=0.0048, soft=0.036, lumps=0.0013)
        self.body.wrap = lambda P: np.stack([np.arctan2(P[:, 0], -(P[:, 2] - 0.022)) * 0.19, P[:, 1]], 1)
        if seams:
            for s in (-1, 1):
                y = np.linspace(0.20, 0.80, 100); self.seam(self.body, self.around(y, s * panel(y)), slant=0.0)
            y = np.linspace(0.20, 0.84, 100); self.seam(self.body, self.around(y, y * 0 + np.pi), slant=0.0)
        return self.body

    def around(self, y, a, shape=None, far=0.45):
        """Places on the body at a height and a turn from the front."""
        y, a = np.broadcast_arrays(np.asarray(y, F), np.asarray(a, F)); c = np.stack([0 * y, y, 0 * y + 0.022], 1)
        return lay(shape or self.sock, c, np.stack([np.sin(a), 0 * a, -np.cos(a)], 1), far=far, many=110)

    def hem(self, y, part=None, shape=None, **more):
        """Running stitches all round, at one height."""
        a = np.linspace(-np.pi, np.pi, 200, endpoint=False); self.seam(part or self.body, self.around(0 * a + (y(a) if callable(y) else y), a, shape), closed=True, **more)

    def tail(self, fabric=None, rows=((0, 0.27, 0.10, 0.125), (0, 0.20, 0.25, 0.088), (0, 0.14, 0.38, 0.056), (0, 0.13, 0.48, 0.030), (0, 0.15, 0.545, 0.012))):
        t = Chain(rows, many=100); e = A(*rows[-1][:3])
        p = self.part(t, (-0.16, -0.0, 0.0), (0.16, 0.42, 0.60), 1700, self.run("tail1", "tail2", "tail3", tip=e), self.skin if fabric is None else fabric, voxel=0.0046, soft=0.03)
        u = np.linspace(0.05, t.length[-1] - 0.03, 60); self.seam(p, lay(t, *t.ray(u, u * 0 + np.pi)), slant=0.0); return p

    def arms(self, sleeve=None, cuff=0.40, fingers=None, girth=1.0, button=True):
        """sleeve: cloth of a shirt or jacket, down to the height of the cuff."""
        for s in (-1, 1):
            arm = Chain(((0.150 * s, 0.675, 0.004, 0.060 * girth), (0.180 * s, 0.61, 0.002, 0.061 * girth), (0.201 * s, 0.50, 0.0, 0.053 * girth), (0.210 * s, 0.38, 0.0, 0.049 * girth), (0.211 * s, 0.315, -0.004, 0.052 * girth), (0.211 * s, 0.285, -0.006, 0.046 * girth)), many=80)
            thumb = ball((0.172 * s, 0.312, -0.030), (0.020, 0.028, 0.020))
            shape = lambda P, arm=arm, thumb=thumb: smin(arm(P), thumb(P), 0.02)
            def cloth(P, N): return self.skin if sleeve is None else np.where(P[:, 1] > cuff, sleeve, self.skin)
            p = self.part(shape, (0.06 * s, 0.20, -0.09), (0.30 * s, 0.76, 0.09), 1500, self.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.211 * s, 0.26, 0)), (lambda P, N, c=cloth: np.broadcast_to(c(P, N), len(P))), voxel=0.0042, soft=0.022)
            p.wrap = lambda P, s=s: np.stack([np.arctan2(P[:, 2], P[:, 0] - 0.2 * s) * 0.055, P[:, 1]], 1)
            u = np.linspace(0.06, arm.length[-1] - 0.05, 50); self.seam(p, lay(arm, *arm.ray(u, 0 * u + (np.pi if s < 0 else 0))), slant=0.0, length=0.0150)
            for k in (-1, 0, 1):
                c = A((0.211 + 0.028 * k) * s, 0.246 + 0.009 * abs(k), -0.020)
                self.part(ball(c, (0.0160, 0.022, 0.0170)), c - 0.035, c + 0.035, 170, [(self.id("arm%d_3" % s), c, c + A(0, 0, 1))], self.CLAW if fingers is None else fingers, voxel=0.0036)
            if button: self.button(A(0.232 * s, 0.640, -0.018), (0.95 * s, 0.35, -0.25), 0.0235, "arm%d_1" % s, self.WOOD, "e23a5c")

    def legs(self, trousers=None, shoe=None, toes=True, wide=1.0, ankle=0.075, shine=None):
        for s in (-1, 1):
            leg = Chain(((0.098 * s, 0.245, 0.012, 0.088), (0.104 * s, 0.17, 0.004, 0.083), (0.106 * s, 0.10, 0.0, 0.074), (0.106 * s, 0.055, 0.0, 0.070)), many=50)
            foot = ball((0.108 * s, 0.042, -0.046), (0.080 * wide, 0.052, 0.116)); shape = lambda P, leg=leg, foot=foot: smax(smin(leg(P), foot(P), 0.026), 0.003 - P[:, 1], 0.012)
            def cloth(P, N, s=s):
                low = (P[:, 1] < ankle) | (P[:, 2] < -0.082); return np.where(low, self.skin if shoe is None else shoe, self.skin if trousers is None else trousers)
            p = self.part(shape, (0.0, -0.01, -0.19), (0.24 * s, 0.35, 0.13), 2000, [(self.id("foot%d" % s), A(0.10 * s, 0.17, 0), A(0.10 * s, 0.05, -0.05)), (self.id("hips"), A(0.08 * s, 0.34, 0.02), A(0.09 * s, 0.26, 0.02))], cloth, voxel=0.0044, soft=0.03)
            p.wrap = lambda P, s=s: np.stack([np.arctan2(P[:, 0] - 0.1 * s, -P[:, 2]) * 0.085, P[:, 1]], 1)
            y = np.linspace(0.08, 0.24, 24); self.seam(p, lay(leg, np.stack([0 * y + 0.102 * s, y, 0 * y], 1), np.tile([s, 0, 0.0], (24, 1)), far=0.16), slant=0.0)
            if shoe is not None: a = np.linspace(-2.2, 2.2, 50); self.seam(p, lay(shape, np.tile([[0.106 * s, ankle, 0]], (50, 1)), np.stack([np.sin(a), 0 * a, np.cos(a)], 1), far=0.16), slant=0.0, length=0.0120, gap=0.0150, thick=0.0019)
            if toes:
                for a in (-0.45, 0.0, 0.45):
                    c = A((0.108 + np.sin(a) * 0.082) * s, 0.026, -0.046 - np.cos(a) * 0.112); self.part((lambda P, c=c: smax(ball(c, (0.021, 0.022, 0.024))(P), 0.002 - P[:, 1], 0.006)), c - 0.04, c + 0.04, 200, [(self.id("foot%d" % s), c, c + A(0, 0, 1))], self.CLAW, voxel=0.0036)

    # ------------------------------------------------ face
    def face(self, eyes=(0.068, 0.992, -0.118, 0.060), skull=(0.138, 0.128, 0.130), nose=(0.116, 0.066, 0.108), at=(0, 0.940, -0.045), out=0.150, drop=0.046, cheeks=True, smile=1.0, teeth=False, extra=None, jaw_cloth=None, cloth=None, tris=5200, name="head", reach=0.0):
        """A round skull and a soft muzzle over a real mouth. eyes: across, up, forward, size."""
        c = A(*at); n = c + A(0, -drop, -out); ew = A(eyes[0], eyes[1], eyes[2]); self.eye = eyes
        hinge = n[2] + 0.030  # Where the corners of her mouth meet.
        lip = lambda P: n[1] - 0.022 + smile * 0.62 * np.maximum(np.abs(P[:, 0]) - 0.045, 0) + smile * 0.30 * np.maximum(P[:, 2] - (n[2] - 0.03), 0)
        a, b = ball(c, skull), ball(n, nose); chin = ball(c + A(0, -0.055, 0.012), A(*skull) * 0.86)
        def shape(P):
            d = smin(a(P), b(P), 0.055)
            if extra is not None: d = extra(P, d)
            mouth = np.maximum(lip(P) - P[:, 1], P[:, 2] - hinge); d = smax(d, mouth, 0.010)
            d = smin(d, smax(chin(P), hinge + 0.004 - P[:, 2], 0.012), 0.012)
            for s in (-1, 1):
                d = smax(d, -ball(ew * A(s, 1, 1), eyes[3] * 0.965)(P), 0.008)
                d = smax(d, -ball(n + A(0.034 * s, 0.026, -nose[2] * 0.93), (0.0085, 0.0105, 0.0140))(P), 0.006)
            return d
        self.skull = shape
        def paint(P, N):
            under = (P[:, 1] < lip(P) + 0.004) & (N[:, 1] < -0.35) & (P[:, 2] < hinge + 0.004) | (P[:, 2] < hinge + 0.010) & (N[:, 2] < -0.5) & (P[:, 1] < lip(P) + 0.002) & (np.abs(P[:, 0]) < nose[0] * 0.80)
            f = np.broadcast_to(self.skin if cloth is None else cloth(P, N), len(P)); return np.where(under, self.MOUTH, f)
        lo, hi = np.minimum(c - A(*skull), n - A(*nose)) - 0.05, np.maximum(c + A(*skull), n + A(*nose)) + 0.06 + A(0, reach, reach * 2)
        self.head = self.part(shape, lo, hi, tris, [(self.id(name), c, c + A(0, 0, 0.001))], paint, voxel=0.0040, lumps=0.0012)
        # The lower jaw follows the same lip, with a tongue in it.
        jb = ball(n + A(0, -0.026, 0.012), A(*nose) * A(0.97, 0.80, 0.98))
        def jaw(P):
            d = smax(jb(P), P[:, 1] - (lip(P) - 0.0045), 0.012); return smax(d, -ball(n + A(0, -0.010, 0.022), A(*nose) * A(0.80, 0.42, 0.84))(P), 0.010)
        inside = ball(n + A(0, -0.010, 0.022), A(*nose) * A(0.84, 0.48, 0.88)); bite = [(self.id("jaw"), n, n + A(0, 0, 0.001))]
        self.jaw = jaw; self.part(jaw, n - A(*nose) - 0.05, n + A(*nose) + 0.03, 2200, bite, lambda P, N: np.where((inside(P) < 0.002) & (N[:, 1] > -0.2), self.MOUTH, self.belly if jaw_cloth is None else jaw_cloth), voxel=0.0040, lumps=0.0010)
        t = n + A(0, -0.036, 0.004); self.part(ball(t, A(*nose) * A(0.50, 0.20, 0.62)), t - 0.09, t + 0.09, 420, bite, self.TONGUE, voxel=0.0040)
        # The lip, a seam over the crown, and felt cheeks.
        x = np.linspace(-1, 1, 90) * 1.75; ring_ = np.stack([np.sin(x), 0 * x, -np.cos(x)], 1); base = np.tile(n, (90, 1)); base[:, 2] += 0.02
        line = lay(shape, base + A(0, 0.004, 0), ring_, far=0.2); line[:, 1] = lip(line) + 0.004; self.seam(self.head, line, slant=0.0, length=0.0115, gap=0.0140, thick=0.0018, puff=0.0024)
        z = np.linspace(0.15, 2.6, 60); self.seam(self.head, lay(shape, np.tile(c, (60, 1)), np.stack([0 * z, np.sin(z), -np.cos(z)], 1), far=0.3), slant=0.0)
        if cheeks:
            for s in (-1, 1): self.patch(self.head, c + A(0.045 * s, -0.030, -0.030), (0.90 * s, -0.05, -0.42), oval(0.056, 0.056), self.PINK, depth=0.10, length=0.0080, gap=0.0120, thick=0.0014)
        return self.head

    def lips(self, tone, y=0.0, sizes=(0.004, 0.012, 0.0085, 0.012, 0.004)):
        """A painted mouth on its own three bones, so she can pout."""
        pts = [(-0.078, 0.866, -0.252), (-0.036, 0.848, -0.272), (0, 0.845, -0.278), (0.036, 0.848, -0.272), (0.078, 0.866, -0.252)]
        c = Chain([(x, h + y, z, r) for (x, h, z), r in zip(pts, sizes)], many=60)
        self.part(c, (-0.10, 0.80, -0.31), (0.10, 0.92, -0.20), 420, [(self.id("lip-1"), A(-0.08, 0.866, -0.25), A(-0.05, 0.855, -0.26)), (self.id("lip"), A(-0.015, 0.845, -0.275), A(0.015, 0.845, -0.275)), (self.id("lip1"), A(0.05, 0.855, -0.26), A(0.08, 0.866, -0.25))], tone, voxel=0.0032, lumps=0.0004)

    # ------------------------------------------------ clothes
    def bell(self, bone, rows, fabric, waves=9, deep=0.018, trim=None, tris=5200, z=0.022, thick=0.011, hem=True):
        """A stuffed skirt or cape. rows: (height, radius) from the top down."""
        y0, r0 = A(*[r[0] for r in rows])[::-1], A(*[r[1] for r in rows])[::-1]; top, low = rows[0][0], rows[-1][0]
        def out(P, a): k = np.clip((top - P[:, 1]) / (top - low), 0, 1); return interp(P[:, 1], y0, r0) + deep * k ** 1.3 * np.cos(waves * a + 0.7 * np.sin(2 * a + 1))
        lean = 1 / np.sqrt(1 + (max(r0) - min(r0)) ** 2 / (top - low) ** 2)
        def shape(P):
            v = P - A(0, 0, z); a = np.arctan2(v[:, 0], -v[:, 2]); d = (np.hypot(v[:, 0], v[:, 2]) - out(P, a)) * lean
            return smax(np.abs(d) - thick, np.maximum(P[:, 1] - top, low - P[:, 1]), 0.012)
        r = max(r0) + deep + 0.03; i = self.id(bone)
        def cloth(P, N): return np.where(P[:, 1] < low + (trim[1] if trim else -1), trim[0] if trim else fabric, fabric)
        p = self.part(shape, (-r, low - 0.02, z - r), (r, top + 0.02, z + r), tris, [(i, A(0, top, z), A(0, low, z))], cloth, voxel=0.0050, lumps=0.0008)
        p.wrap = lambda P: np.stack([np.arctan2(P[:, 0], -(P[:, 2] - z)) * (max(r0) + min(r0)) / 2, P[:, 1]], 1)
        if hem:
            a = np.linspace(-np.pi, np.pi, 260, endpoint=False); y = low + (trim[1] if trim else 0.028); q = np.stack([0 * a, 0 * a + y, 0 * a + z], 1); r_ = out(q, a) + thick
            self.seam(p, q + np.stack([np.sin(a), 0 * a, -np.cos(a)], 1) * r_[:, None], closed=True, slant=0.0)
        return p

    def cord(self, bone, rows, fabric, tris=700, voxel=0.0036, lumps=0.0006, sew=False, **more):
        """Any stuffed roll: a brow, a strap, a horn, a curl of hair."""
        c = Chain(rows, many=max(40, 12 * len(rows)), **more); r = A(*rows); fat = r[:, 3].max() + 0.012; b = [(self.id(bone), r[0, :3], r[-1, :3])] if isinstance(bone, str) else bone
        p = self.part(c, r[:, :3].min(0) - fat, r[:, :3].max(0) + fat, tris, b, fabric, voxel=voxel, lumps=lumps)
        if sew: u = np.linspace(0.02, c.length[-1] - 0.02, 50); self.seam(p, lay(c, *c.ray(u, 0 * u + np.pi)), slant=0.0, length=0.0110, gap=0.0140, thick=0.0018)
        return p

    def lump(self, bone, at, radii, fabric, tris=500, basis=None, voxel=0.0040, lumps=0.0010, shape=None):
        at, r = A(*at), np.broadcast_to(A(*radii) if np.ndim(radii) else np.asarray(radii, F), 3); f = shape or (ball(at, r) if basis is None else turned(ball((0, 0, 0), r), basis, at)); m = r.max() + 0.012
        return self.part(f, at - m, at + m, tris, [(self.id(bone), at, at + A(0, 0, 0.001))], fabric, voxel=voxel, lumps=lumps)

    def plate(self, bone, at, up, face, tall, wide, rim, middle, tris=900, thick=0.012):
        """One of a stegosaurus's plates, with a rolled edge."""
        k = np.linspace(0, 1, 15); half = wide / 2 * np.sin(np.minimum(np.pi * k ** 0.80 * 0.93 + 0.22, 3.0)) ** 0.9 * (1 - k ** 5); o = [(x, y * tall) for x, y in zip(half, k)] + [(-x, y * tall) for x, y in zip(half[::-1], k[::-1])][1:]
        f, edge_, creases = slab(at, up, face, o, 0.0085, thick); c = A(*at) + unit(A(*up)) * tall / 2; m = tall * 0.62 + 0.02
        p = self.part(f, c - m, c + m, tris, [(self.id(bone), A(*at), A(*at) + unit(A(*up)) * tall)], lambda P, N: np.where(edge_(P) > -0.0165, rim, middle), voxel=0.0036, lumps=0.0008)
        for line in creases: self.seam(p, line, closed=True, slant=0.0, length=0.0085, gap=0.0120, thick=0.0014, puff=0.0008)
        return p
