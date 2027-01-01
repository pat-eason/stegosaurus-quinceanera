"""Cousin two, the lookout: a teal long neck in a tutu, tongue out. Measured off the cousins' sheet.
python art/cousin1.py [atlas size]"""
from cousins import *

class Lookout(Small):
    FEET = 0.082
    BONES = dict(hips=(0, 0.200, 0.0), chest=(0, 0.330, 0.0), neck=(0, 0.475, 0.0), neck1=(0, 0.620, 0.0), head=(0, 0.765, 0.0))
    ARM = ((0.118, 0.420, 0.0), (0.155, 0.350, -0.020), (0.165, 0.300, -0.060)); TAIL = ((0, 0.20, 0.15), (0, 0.145, 0.235), (0, 0.150, 0.310)); FOOT = (0.082, 0.10, 0.0)
    def skeleton(self):
        super().skeleton(); i = self.id("head"); self.bones[i][1] = len(self.bones); self.bone("neck1", "neck", self.BONES["neck1"])

w = Lookout("cousin1", "4f8f98", "8fc4c6", "e4dcc0")
w.skin, w.belly = w.looped("478590", "93c6c8", 0.45, (1.0, 1.02, 0.97), (0.96, 0.99, 1.03)), w.looped("e6dcc0", "fbf4de", 0.40)
GOLDEN, TEE, TULLE, PINK, GREEN, AMBER = w.looped("c98a1e", "ecb64c", 0.4), w.felted("f2e8d4", 0.25), w.cloth(plain("efe4cc", "fffaf0")), w.felted("d9607a", 0.4), w.felted("5d7c46", 0.5), w.felted("e0a032", 0.4)
BANDS = w.cloth(stripes("f4e8cf", "d2921f", 0.0480, 1))

front = lambda P: (np.abs(np.arctan2(P[:, 0], -P[:, 2])) < 0.72) & (P[:, 1] > 0.45)
rows = [(0, 0.840, 0.006, 0.076), (0, 0.760, 0.004, 0.070), (0, 0.660, 0.000, 0.071), (0, 0.560, 0.000, 0.082), (0, 0.480, 0.000, 0.104), (0, 0.400, 0.000, 0.128), (0, 0.300, 0.000, 0.142), (0, 0.210, 0.000, 0.144), (0, 0.175, 0.000, 0.120)]
w.trunk = w.sock = Chain(rows, flat=0.95, many=220); at = w.at
w.spine = [(w.id("hips"), A(0, 0.15, 0), at("hips") + A(0, 0.07, 0)), (w.id("chest"), at("chest") - A(0, 0.03, 0), at("neck") - A(0, 0.04, 0)), (w.id("neck"), at("neck"), at("neck1") - A(0, 0.03, 0)), (w.id("neck1"), at("neck1"), at("head") - A(0, 0.02, 0)), (w.id("head"), at("head") + A(0, 0.03, 0), A(0, 0.86, 0))]
w.body = w.part(w.trunk, (-0.19, 0.03, -0.19), (0.19, 0.95, 0.19), 2600, w.spine, lambda P, N: np.where(front(P), w.belly, w.skin), voxel=0.0048, soft=0.040); w.legs(w.skin, r=0.070, top=0.19)
for s in (-1, 1): y = np.linspace(0.50, 0.76, 15); w.sewn(w.body, w.around(y, 0 * y + 0.72 * s))
y = np.linspace(0.50, 0.90, 22); w.sewn(w.body, w.around(y, 0 * y + np.pi))
# A cotton tee with three flowers a side.
tee = lambda P: smax(w.trunk(P) - 0.014, np.maximum(P[:, 1] - 0.470, 0.255 - P[:, 1]), 0.008); w.part(tee, (-0.20, 0.23, -0.20), (0.20, 0.49, 0.20), 2600, w.spine, TEE, voxel=0.0048); a = np.linspace(0, 2 * np.pi, 100, endpoint=False); w.seam(w.parts[-1], w.around(0 * a + 0.285, a, tee), closed=True, slant=0.0, gap=0.0165, length=0.0105, thick=0.0019, color=TWINE)
for b in (-0.72, 0.0, 0.72, np.pi - 0.5, np.pi + 0.5):
    for a0, y0, size, tone in ((b, 0.392 if b else 0.372, 0.0190, PINK if b else AMBER),):
        q = w.around(A(y0), A(a0), tee)[0]; n = unit(q * A(1, 0, 1)); w.flower("chest", q, n, size, tone, petals=6); y = np.linspace(y0 - 0.014, y0 - 0.052, 8); stem = w.around(y, 0 * y + a0, tee); w.yarn(stem + n * 0.001, np.full(8, 0.0022), tuple(hexa("5d7c46")), "chest", up=n, around=5); x = np.cross(A(0, 1, 0), n)
        for s in (-1, 1): d = unit(x * s + A(0, 0.75, 0)); w.lump("chest", stem[5] + d * 0.012, (0.0120, 0.0060, 0.0040), GREEN, 120, basis=np.stack([d, np.cross(n, d), n], 1), voxel=0.0030, lumps=0.0003)
for s in (-1, 1):
    c = A(0.128 * s, 0.415, 0.0); w.part(lambda P, c=c, s=s: smax(ball(c, (0.060, 0.054, 0.062))(P), (P - c) @ unit(A(0.70 * s, -0.72, -0.1)) - 0.034, 0.005), c - 0.08, c + 0.08, 900, [(w.id("arm%d_1" % s), c, c + A(0, .01, 0))], TEE, voxel=0.0046)
w.arms([(0.115, 0.415, 0.000, 0.036), (0.150, 0.360, -0.016, 0.039), (0.164, 0.318, -0.048, 0.042), (0.160, 0.300, -0.078, 0.041)], w.skin, claw=0.011)
# The tutu: four layers of gathered tulle, each longer than the last.
w.bone("skirt", "hips", (0, 0.290, 0.0))
for i, (top, low, r0, r1, waves, deep) in enumerate(((0.300, 0.118, 0.135, 0.235, 22, 0.0150), (0.298, 0.132, 0.140, 0.246, 25, 0.0140), (0.300, 0.150, 0.146, 0.252, 21, 0.0135), (0.302, 0.172, 0.150, 0.250, 27, 0.0115))):
    w.gown("skirt", [(top, r0), ((top + low) / 2 + 0.02, (r0 + r1) / 2 + 0.014), (low, r1)], lambda a, low=low, i=i: low + 0.004 * np.cos(a * (11 + 2 * i) + i), waves, deep, 0.0030, TULLE, 4200, voxel=0.0042)
t = Chain([(0, 0.220, 0.090, 0.090), (0, 0.170, 0.190, 0.066), (0, 0.140, 0.270, 0.048), (0, 0.160, 0.335, 0.034), (0, 0.215, 0.365, 0.020), (0, 0.250, 0.358, 0.010)], many=80); p = w.part(t, (-0.12, 0.06, 0.0), (0.12, 0.33, 0.42), 1200, w.run("tail1", "tail2", "tail3", tip=(0, 0.25, 0.36)), w.skin, voxel=0.0046, soft=0.03); u = np.linspace(0.10, t.length[-1] - 0.03, 16); w.sewn(p, lay(t, t.ray(u, 0 * u)[0], np.tile(unit(A(0, 1, 0.4)), (16, 1)), far=0.2))
# A clown's ruff of mustard felt, in two tiers.
w.bone("ruff", "neck", (0, 0.505, 0.0))
for y0, r1, tall, waves in ((0.520, 0.158, 0.046, 15), (0.498, 0.168, 0.044, 16)):
    f = lambda P, y0=y0, r1=r1, tall=tall, waves=waves: (lambda a, r: (lambda k: smax(np.abs(P[:, 1] - y0 + 0.030 * k - 0.0145 * k * np.cos(waves * a)) * 0.60 - 0.0058, np.maximum(r - r1, 0.070 - r), 0.006))(np.clip((r - 0.085) / (r1 - 0.085), 0, 1)))(np.arctan2(P[:, 0], -P[:, 2]), np.hypot(P[:, 0], P[:, 2]))
    w.part(f, (-0.19, y0 - 0.07, -0.19), (0.19, y0 + 0.04, 0.19), 3600, [(w.id("ruff"), A(0, y0, 0), A(0, y0 + 0.01, 0))], GOLDEN, voxel=0.0044, lumps=0.0008)

# ---------------------------------------------------------------- a small head, mostly eyes
K_ = 0.00150; EYE = ((104, 459, 37.0), 31.0); AT = (0, 0.880, -0.052); SIDE = 0.92
w.kin_face(AT, K_, head_of(crown=((142, 462, 0), (64, 66, 68)), snout=((62, 501, 0), (50, 35, 46)), jaw=((84, 521, 0), (60, 38, 50)), cheek=((114, 506, 46), (36, 30, 27)), bridge=((92, 478, 0), (30, 28, 16)), eye=EYE), EYE, [(15, 410), (22, 405), (29, 403), (36, 405), (42, 410), (48, 417)], w.felted("2f2a30", 0.4), girth=(3.2, 5.0, 5.6, 5.4, 4.4, 2.8), stretch=(0.95, 1.0, SIDE))
for s in (-1, 1):
    e, n_ = w.eyes[(s + 1) // 2], "lr"[(s + 1) // 2]; R_ = EYE[1] * K_
    for b, l in ((0.80, 0.012), (1.02, 0.015), (1.22, 0.013)): d = unit(A(s * np.sin(b), np.cos(b), -0.22)); q = np.linspace(0, 1, 5); w.yarn(e + d * (R_ * 1.06 + l * q)[:, None] + A(0.2 * s, 0.4, -0.6) * (0.007 * q ** 2)[:, None], 0.0019 * np.array([1, 1, 0.9, 0.6, 0.25]), tuple(hexa("1a1216")), "lid_" + n_, up=(0, 0.2, 1), around=4)
# The tongue that is always out. Two bones, so it can wag.
m = w.q(22, 513, 10); w.bone("tongue1", "head", (m[0], m[1], m[2] + 0.030)); w.bone("tongue2", "tongue1", (m[0], m[1] - 0.030, m[2] - 0.018)); r = [(m[0], m[1] + 0.002, m[2] + 0.045, 0.0150), (m[0], m[1], m[2] + 0.005, 0.0185), (m[0], m[1] - 0.018, m[2] - 0.016, 0.0205), (m[0] - 0.002, m[1] - 0.046, m[2] - 0.022, 0.0205), (m[0] - 0.002, m[1] - 0.062, m[2] - 0.020, 0.0150)]
licker = Chain(r, many=50); wide_ = A(0.85, 1.0, 1.25)
w.part(lambda P: licker(A(*r[2][:3]) + (P - A(*r[2][:3])) * wide_) * 0.6, A(*r)[:, :3].min(0) - 0.045, A(*r)[:, :3].max(0) + 0.045, 600, w.run("tongue1", "tongue2", tip=(m[0], m[1] - 0.065, m[2] - 0.02)), w.felted("f08fa8", 0.3), voxel=0.0034, soft=0.012, lumps=0.0008)
w.hat((0, 0.960, 0.010), (0, 1.145, 0.065), 0.084, BANDS, 0.045, trim=GOLDEN, fuzz="dc9a28")
if __name__ == "__main__": w.finish()
