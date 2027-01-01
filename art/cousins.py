"""What Estela's three little cousins share: party hats, paws and short legs. Each has a file of their own, cousin0.py to cousin2.py.
They are sculpted at twice their size, 0.0024 m to a pixel of their sheet, and scripts/cousin.gd halves them."""
from kin import *
from tailor import smooth

TWINE = tuple(hexa("ead6a6"))

class Small(Kin):
    FEET = 0.108
    def part(self, shape, lo, hi, *rest, **more): return super().part(shape, np.minimum(lo, hi), np.maximum(lo, hi), *rest, **more)

    def hat(self, base, tip, wide, cloth_, pom, trim=None, fuzz="f4e6cc"):
        """A felt cone with a wool pompom. Bones hat and pom."""
        base, tip = A(*base), A(*tip); d = unit(tip - base); L = np.linalg.norm(tip - base); self.bone("hat", "head", base); self.bone("pom", "hat", tip); b = [(self.id("hat"), base, tip)]
        cone = lambda P: (lambda h, r: smax((r - np.interp(h, (0, L), (wide, 0.008))) * 0.9, np.maximum(-h, h - L), 0.006))((P - base) @ d, np.linalg.norm(np.cross(P - base, d), axis=1))
        p = self.part(cone, np.minimum(base, tip) - wide - 0.02, np.maximum(base, tip) + wide + 0.02, 1500, b, cloth_, voxel=0.0046, lumps=0.0012); x, y, _ = (k[0] for k in frame(d[None]))
        p.wrap = lambda P: np.stack([np.arctan2((P - base) @ y, (P - base) @ x) * wide * 0.72, (P - base) @ d], 1); k = np.linspace(0, 2 * np.pi, 60, endpoint=False); round_ = x * np.cos(k)[:, None] + y * np.sin(k)[:, None]
        self.seam(p, base + d * 0.012 + round_ * wide * 0.96, closed=True, slant=0.2, gap=0.0165, length=0.0110, thick=0.0021, color=TWINE)
        if trim is not None: self.part(Chain([(*q, 0.0125) for q in np.concatenate([base + round_ * wide, base + round_[:1] * wide])], many=120), base - wide - 0.03, base + wide + 0.03, 1200, b, trim, voxel=0.0042, lumps=0.0014)
        self.lump("pom", tip + d * pom * 0.5, pom * 0.80, self.NAIL, 420, voxel=0.0046); luck = np.random.default_rng(6); c = tip + d * pom * 0.5; tone = np.array(hexa(fuzz))
        for i in range(460): n = unit(luck.normal(0, 1, 3)); k = np.linspace(0, 1, 5)[:, None]; s = unit(np.cross(n, luck.normal(0, 1, 3))); self.yarn(c + n * pom * (0.72 + 0.36 * np.sin(k * 2.6)) + s * pom * 0.45 * (k - 0.5), np.full(5, 0.0017), tone * luck.uniform(0.8, 1.2), "pom", up=n, around=3)

    def legs(self, cloth_, r=0.078, top=0.20, z=0.0):
        for s in (-1, 1):
            x = self.FEET * s; leg = Chain([(x * 0.94, top, 0.004 + z, r * 0.98), (x, 0.110, 0.002 + z, r), (x, 0.055, -0.006 + z, r * 1.02), (x, 0.040, -0.008 + z, r * 0.96)], many=50); f = lambda P, leg=leg: smax(leg(P), 0.004 - P[:, 1], 0.012)
            p = self.part(f, (x - 0.11, -0.01, -0.13 + z), (x + 0.11, top + 0.10, 0.12 + z), 1300, [(self.id("foot%d" % s), A(x, 0.10, z), A(x, 0.01, z - 0.01)), (self.id("hips"), A(x * 0.9, top + 0.06, z), A(x, 0.16, z))], cloth_, voxel=0.0048, soft=0.024); u = np.linspace(0.06, leg.length[-1] - 0.03, 5); self.sewn(p, lay(leg, *leg.ray(u, 0 * u + 1.4 * s)))
            for k in (-1, 0, 1): self.lump("foot%d" % s, A(x + r * 0.58 * k, 0.027, z - r * 0.98 + 0.014 * abs(k)), (r * 0.31, 0.0275, 0.0270), self.NAIL, 300, voxel=0.0040, lumps=0.0008)

    def arms(self, rows, cloth_, claw=0.018):
        for s in (-1, 1):
            m = A(s, 1, 1); r = [(x * s, *q) for x, *q in rows]; arm = Chain(r, many=60); lo, hi = A(*r)[:, :3].min(0) - 0.085, A(*r)[:, :3].max(0) + 0.085; end = A(*r[-1][:3])
            p = self.part(arm, lo, hi, 1400, self.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=tuple(end + A(0, -0.03, 0))), cloth_, voxel=0.0046, soft=0.024); u = np.linspace(0.05, arm.length[-1] - 0.01, 7); self.sewn(p, lay(arm, *arm.ray(u, 0 * u + (1.3 if s > 0 else -1.3))))
            g = r[-1][3]; self.lump("arm%d_3" % s, end + A(-0.72 * g * s, 0.010, -0.62 * g), (g * 0.42, g * 0.60, g * 0.42), cloth_, 260, voxel=0.0042)  # A thumb.
            for k in (-1, 0, 1): self.lump("arm%d_3" % s, end + A(g * 0.55 * k, -g * 0.86 + 0.006 * abs(k), -g * 0.36), (claw * 0.86, claw, claw * 0.9), self.NAIL if claw > 0.012 else cloth_, 160, voxel=0.0038, lumps=0.0006)

    def band(self, pts, half, thick, normal, cloth_, bone, tris=700):
        """A flat strap lying along a line."""
        line = spline([tuple(q) for q in pts], 60); n = unit(A(*[normal(q) for q in line])); t = unit(np.gradient(line, axis=0)); x = unit(np.cross(t, n)); from scipy.spatial import cKDTree; tree = cKDTree(line)
        def f(P): _, j = tree.query(P); d = P - line[j]; return smax(np.maximum(np.abs(np.einsum("ij,ij->i", d, x[j])) - half, np.abs(np.einsum("ij,ij->i", d, t[j])) - 0.012), np.abs(np.einsum("ij,ij->i", d, n[j])) - thick, 0.004)
        return self.part(f, line.min(0) - half - 0.02, line.max(0) + half + 0.02, tris, [(self.id(bone), line[0], line[-1])], cloth_, voxel=0.0042, lumps=0.0006)
