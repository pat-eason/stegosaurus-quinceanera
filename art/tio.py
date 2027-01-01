"""Tío: an ankylosaurus who brought his own pillow and sleep mask. python art/tio.py [atlas size]"""
from guests import *

HEAD = A(0, 0.713, -0.10); MASK = A(0, 0.222, -0.015); TAIL = [(0, 0.235, 0.15), (0.05, 0.18, 0.28), (0.18, 0.18, 0.29), (0.314, 0.234, 0.17)]
class Napper(Relative):
    SPINE = ((0, 0.700, -0.045, 0.100), (0, 0.620, -0.024, 0.138), (0, 0.52, -0.010, 0.196), (0, 0.40, 0.0, 0.226), (0, 0.29, 0.0, 0.218), (0, 0.205, 0.0, 0.165), (0, 0.17, 0.0, 0.110))
    def skeleton(self):
        self.bone("hips", "", (0, 0.27, 0)); self.bone("chest", "hips", (0, 0.51, 0)); self.bone("neck", "chest", (0, 0.61, -0.05)); self.bone("head", "neck", HEAD); self.bone("jaw", "head", HEAD)
        for i, at in enumerate(TAIL): self.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", at)
        for s in (-1, 1):
            e = "l" if s < 0 else "r"; self.bone("leg_b" + e, "hips", (0.119 * s, 0.23, 0)); self.bone("arm%d_1" % s, "chest", (0.204 * s, 0.53, -0.042)); self.bone("arm%d_2" % s, "arm%d_1" % s, (0.228 * s, 0.39, -0.055)); self.bone("leg_f" + e, "arm%d_2" % s, (0.228 * s, 0.29, -0.055)); self.bone("moustache%d" % s, "head", HEAD + A(0.012 * s, 0.005, -0.195))
        self.bone("hat", "head", HEAD + A(0, 0.15, -0.015)); self.bone("hat_top", "hat", HEAD + A(0, 0.376, -0.015)); self.bone("mask", "head", HEAD + MASK)

w = Napper("tio", felt("bb8450", "9a6838", "deb383"), felt("efdcb4", "d6bd8b", "fcefd2"), size=2048)
RED, GOLD, HAIR, BLUE, THREAD_, RIM, QUILT1, QUILT2, QUILT3, HORN, CLUB, NOSE, TEALB = w.cloth(felt("c14440", "9e302f", "e88a80")), w.cloth(felt("f0b03a", "d5911f", "fbd68c")), w.cloth(felt("4b3029", "35201b", "7b584c")), w.cloth(felt("2a6076", "1d4757", "6497a8")), w.cloth(plain("f6ecd6")), w.cloth(felt("704434", "553125", "a0705c")), w.cloth(gingham("f7e6c8", "c94f45", 0.022)), w.cloth(felt("3f978d", "2d756d", "83c6bc")), w.cloth(cotton("f3d9a4", "c94f45", "3f978d", "8a5a40")), w.cloth(wool("efe0be")), w.cloth(felt("96603f", "78482c", "c08e6c")), w.cloth(felt("cf5a45", "ad4232", "ee9a86")), w.cloth(wood("4fa7a3"))
w.torso(None, panel=lambda y: interp(y, (0.2, 0.45, 0.62, 0.8), (1.0, 1.05, 0.95, 0.8)))
t = w.cord([*w.run("tail1", "tail2", "tail3", "tail4", tip=(0.335, 0.245, 0.150))], [(0, 0.255, 0.10, 0.125), (0.010, 0.205, 0.215, 0.090), (0.075, 0.178, 0.300, 0.066), (0.180, 0.182, 0.292, 0.056), (0.270, 0.215, 0.215, 0.052), (0.320, 0.238, 0.165, 0.048)], w.skin, 1700, voxel=0.0046, sew=True)
# A tail club: two cushions bound at the waist.
T = np.stack([A(0.707, 0, 0.707), A(0, 1, 0), A(-0.707, 0, 0.707)], 1); c = A(*TAIL[3]) + A(0.010, 0.004, -0.012)
for s in (-1, 1):
    m = c + T @ A(0, 0, 0.054 * s); w.lump("tail4", m, (0.076, 0.072, 0.070), CLUB if s > 0 else RIM, 900, basis=T, lumps=0.002); w.cord("tail4", [(*(m + A(0, 0.052, 0)), 0.024), (*(m + A(0, 0.088, 0) + T @ A(0, 0, 0.014 * s)), 0.016), (*(m + A(0, 0.112, 0) + T @ A(0, 0, 0.024 * s)), 0.006)], HORN, 240)
k = np.linspace(0, 2 * np.pi, 17); w.cord("tail4", [(*(c + T @ A(np.cos(q) * 0.054, np.sin(q) * 0.054, 0)), 0.0165) for q in k], RED, 700)
# His shell is a quilt of six stuffed scraps with buttons where the seams meet.
a_ = np.radians(64); Q = np.stack([A(1, 0, 0), A(0, np.cos(a_), np.sin(a_)), A(0, -np.sin(a_), np.cos(a_))], 1); o = A(0, 0.339, -0.094) + Q @ A(0, 0.25, 0.01)
def local(P): q = (P - o) @ Q; return q, np.arctan2(q[:, 0], q[:, 2] / 0.91), np.hypot(q[:, 0], q[:, 2] / 0.91)
def shell(P):
    q, a, r = local(P); d = ball((0, -0.012, 0), (0.305, 0.246, 0.278))(q); d = smax(d, -0.050 - q[:, 1], 0.05); return d
turns = np.arange(6) * np.pi / 3 + np.pi / 6
def scraps(P, N): q, a, r = local(P); i = np.floor((a - turns[0]) / (np.pi / 3)).astype(int) % 6; f = np.array([QUILT1, QUILT2, QUILT3])[i % 3]; return np.where(r < 0.112, np.where(q[:, 1] > 0, RED, RIM), np.where(q[:, 1] < -0.006, RIM, f))
s1 = w.part(shell, o - 0.36, o + 0.36, 6000, [(w.id("hips"), o, o + A(0, 0.001, 0))], scraps, voxel=0.0056, lumps=0.0016); s1.wrap = lambda P: local(P)[0][:, [0, 2]]
out = lambda a: np.stack([np.sin(a), 0 * a, 0.91 * np.cos(a)], 1)
for a in turns: r = np.linspace(0.114, 0.292, 40); w.seam(s1, lay(shell, np.stack([np.sin(a) * r, 0 * r - 0.02, 0.91 * np.cos(a) * r], 1) @ Q.T + o, np.tile(Q[:, 1], (40, 1)), far=0.34), puff=0.0050, dent=0.0040, slant=0.0, length=0.0200, gap=0.0215, thick=0.0030)
q = np.linspace(-np.pi, np.pi, 160, endpoint=False); w.seam(s1, lay(shell, out(q) * 0.113 @ Q.T + o, np.tile(Q[:, 1], (160, 1)), far=0.34), closed=True, puff=0.0040, dent=0.0040, slant=0.0, length=0.0200, gap=0.0215, thick=0.0030)
q = np.linspace(0, 2 * np.pi, 41); w.cord("hips", [(*(out(A(a))[0] * 0.302 @ Q.T + o + Q[:, 1] * -0.006), 0.0290) for a in q], RIM, 2600, voxel=0.0048)
top = lambda a, r: lay(shell, out(A(a)) * r @ Q.T + o, Q[:, 1][None], far=0.34)[0]
for a in list(turns): w.button(top(a, 0.114), Q @ unit(A(0.45 * np.sin(a), 1, 0.45 * np.cos(a))), 0.0215, "hips", w.WOOD, "e23a5c")
w.button(top(0.0, 0.002), Q[:, 1], 0.027, "hips", TEALB, "fff3dc")
for d in (-150, -115, -80, -45, -14, 14, 45, 80, 115, 150):  # Stuffed spikes round the rim.
    a = np.radians(d); b = out(A(a))[0]; f = [(0.318, 0.004, 0.031), (0.352, 0.022, 0.024), (0.380, 0.044, 0.015), (0.396, 0.060, 0.006)]; w.cord("hips", [(*(Q @ (b * r + A(0, y, 0)) + o), g) for r, y, g in f], HORN, 260)
for s in (-1, 1):
    e = "l" if s < 0 else "r"; flip = A(s, 1, 1)
    leg = Chain([(0.122, 0.262, -0.004, 0.094), (0.140, 0.185, -0.012, 0.090), (0.152, 0.110, -0.022, 0.078), (0.156, 0.060, -0.028, 0.076)], many=50); foot = ball((0.164, 0.044, -0.060), (0.088, 0.052, 0.110))
    f = lambda P, leg=leg, foot=foot, s=s: smax(smin(leg(P * A(s, 1, 1)), foot(P * A(s, 1, 1)), 0.026), 0.003 - P[:, 1], 0.012); p = w.part(f, (0.01 * s, -0.01, -0.20), (0.28 * s, 0.38, 0.12), 2000, [(w.id("leg_b" + e), A(0.14 * s, 0.18, -0.01), A(0.16 * s, 0.05, -0.04)), (w.id("hips"), A(0.10 * s, 0.36, 0), A(0.115 * s, 0.27, 0))], w.skin, voxel=0.0044, soft=0.03)
    y = np.linspace(0.07, 0.25, 24); w.seam(p, lay(f, np.stack([0 * y + 0.14 * s, y, 0 * y - 0.012], 1), np.tile([s, 0, -0.2], (24, 1)), far=0.16), slant=0.0); w.button(lay(f, A([0.125 * s, 0.245, -0.01]), A([0.8 * s, 0.25, -0.62]))[0], (0.8 * s, 0.25, -0.62), 0.0260, "leg_b" + e, TEALB, "fff3dc")
    for a in (-0.45, 0.0, 0.45): c_ = A((0.164 + np.sin(a) * 0.088) * s, 0.027, -0.060 - np.cos(a) * 0.106); w.lump("leg_b" + e, c_, (0.024, 0.024, 0.026), w.CLAW, 200, shape=lambda P, c_=c_: smax(ball(c_, (0.024, 0.024, 0.026))(P), 0.002 - P[:, 1], 0.006))
    arm = Chain([(0.180, 0.560, -0.036, 0.062), (0.212, 0.490, -0.046, 0.066), (0.228, 0.390, -0.055, 0.058), (0.229, 0.300, -0.055, 0.053), (0.229, 0.245, -0.057, 0.060), (0.229, 0.225, -0.058, 0.054)], many=80); g = lambda P, arm=arm, s=s: smin(arm(P * A(s, 1, 1)), ball((0.190, 0.262, -0.088), (0.022, 0.030, 0.022))(P * A(s, 1, 1)), 0.02)
    p = w.part(g, (0.09 * s, 0.14, -0.15), (0.32 * s, 0.65, 0.05), 1600, w.run("arm%d_1" % s, "arm%d_2" % s, "leg_f" + e, tip=(0.229 * s, 0.20, -0.057)), w.skin, voxel=0.0043, soft=0.022); u = np.linspace(0.06, arm.length[-1] - 0.05, 50); cc, dd = arm.ray(u, 0 * u); w.seam(p, lay(arm, cc, dd) * flip, slant=0.0, length=0.0150)
    for j in (-1, 0, 1): w.lump("leg_f" + e, ((0.229 + 0.031 * j) * s, 0.186 + 0.010 * abs(j), -0.074), (0.0175, 0.0225, 0.0185), w.CLAW, 170)
    w.button((0.262 * s, 0.530, -0.082), (0.72 * s, 0.25, -0.65), 0.0250, "arm%d_1" % s, TEALB, "fff3dc")

face_ = w.face(eyes=(0.071, 0.822, -0.214, 0.060), skull=(0.158, 0.130, 0.136), nose=(0.134, 0.072, 0.098), at=(0, 0.752, -0.130), out=0.132, drop=0.040, smile=0.7)
w.lump("head", HEAD + A(0, 0.044, -0.262), (0.036, 0.027, 0.024), NOSE, 420)
for s in (-1, 1):  # A single sweep of felt from under the nose to a turned-in tip.
    M_ = [(-0.004, 0.000, -0.262, 0.020), (0.050, -0.010, -0.264, 0.037), (0.110, -0.024, -0.236, 0.031), (0.166, -0.008, -0.200, 0.020), (0.190, 0.030, -0.180, 0.012), (0.172, 0.052, -0.178, 0.006)]
    w.cord("moustache%d" % s, [(HEAD[0] + x * s, HEAD[1] + y, HEAD[2] + z, r) for x, y, z, r in M_], HAIR, 1100); w.cord("head", [((0.016 * s, 0.0, 0.0) + HEAD * 0 + A(x * s, 0.893 + y, z)).tolist() + [r] for x, y, z, r in ((0.0, 0.0, -0.246, 0.009), (0.040, 0.012, -0.242, 0.0145), (0.082, 0.0, -0.222, 0.0125), (0.104, -0.016, -0.204, 0.006))], HAIR, 420)
# A party hat that has been slept in.
H = HEAD + A(0, 0.128, -0.005); hat = Chain([(*H, 0.118), (*(H + A(0, 0.08, 0.004)), 0.082), (*(H + A(0.006, 0.16, 0.004)), 0.046), (*(H + A(0.002, 0.225, -0.004)), 0.020)], many=60); cone = lambda P: smax(hat(P), H[1] - P[:, 1], 0.012)
h = w.part(cone, H - A(0.15, 0.03, 0.15), H + A(0.15, 0.28, 0.15), 1700, [(w.id("hat"), H, H + A(0, 0.16, 0)), (w.id("hat_top"), H + A(0, 0.24, 0), H + A(0, 0.27, 0))], w.cloth(spotted("c14440", "f7e6c8", 0.050)), voxel=0.0044, soft=0.02); h.wrap = lambda P: np.stack([np.arctan2(P[:, 0], -(P[:, 2] - H[2])) * 0.08, P[:, 1]], 1)
w.lump("hat_top", H + A(0.002, 0.248, -0.004), 0.036, GOLD, 420, lumps=0.004); w.cord("hat", [(H[0] + 0.113 * np.cos(a), H[1] + 0.006, H[2] + 0.113 * np.sin(a), 0.0150) for a in np.linspace(0, 2 * np.pi, 25)], GOLD, 900)
# The mask slides down over his eyes for a proper nap.
C = HEAD + MASK
def mask(P):
    d = 1e9
    for s in (-1, 1): d = np.minimum(d, ball(C + A(0.064 * s, 0, -0.098), (0.080, 0.050, 0.030))(P))
    return smin(d, ring(C + A(0, 0, -0.006), (0, 1, 0), 0.112, 0.013)(P), 0.012)
m = w.part(mask, C - A(0.17, 0.08, 0.16), C + A(0.17, 0.08, 0.14), 2000, [(w.id("mask"), C, C + A(0, 0.001, 0))], BLUE, voxel=0.0042)
for s in (-1, 1): w.cord("mask", [(*(C + A((0.064 + x) * s, y, -0.128 + 0.9 * x * x)), r) for x, y, r in ((-0.044, 0.008, 0.003), (-0.022, -0.008, 0.0060), (0.0, -0.013, 0.0066), (0.022, -0.008, 0.0060), (0.044, 0.008, 0.003))], THREAD_, 260, voxel=0.0028, lumps=0.0)
if __name__ == "__main__": w.finish()
