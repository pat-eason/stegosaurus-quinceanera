"""Pepita: Renata's best friend, a Microceratus the size of a teapot.
python art/pepita.py [atlas size]. Drawn at S times her size."""
from guests import *

S = 2.2
s_ = lambda *v: A(*v) * S
class Tiny(Relative):
    def skeleton(self):
        self.bone("hips", "", s_(0, 0.12, 0.01)); self.bone("chest", "hips", s_(0, 0.185, -0.005)); self.bone("head", "chest", s_(0, 0.255, -0.015)); self.bone("jaw", "head", s_(0, 0.272, -0.05)); self.bone("frill", "head", s_(0, 0.31, 0.02)); self.bone("bow", "head", s_(0.045, 0.385, -0.005)); self.bone("tail1", "hips", s_(0, 0.10, 0.07)); self.bone("tail2", "tail1", s_(0, 0.09, 0.13))
        for s in (-1, 1): self.bone("arm%d_1" % s, "chest", s_(0.056 * s, 0.21, -0.012)); self.bone("arm%d_2" % s, "arm%d_1" % s, s_(0.078 * s, 0.16, -0.015)); self.bone("leg%d_1" % s, "hips", s_(0.042 * s, 0.10, 0.0))

w = Tiny("pepita", felt("7fc0a2", "5f9f83", "bfe6d3", dot="eefaf0"), felt("f3e4c0", "dcc897", "fff6de"), size=2048, grow=1 / S)
SKIN, BEAK, CHIN, CORAL, CALICO, HORN, BOW, CHECK = w.cloth(felt("7fc0a2", "5f9f83", "bfe6d3")), w.cloth(felt("eeae3e", "d18e22", "fbd68e")), w.cloth(felt("dc9a30", "bd7c1e", "f5c876")), w.cloth(felt("e0664f", "bf4836", "f5a08c")), w.cloth(cotton("fcebd0", "e2557c", "f2a13c", "5fae8f")), w.cloth(wool("efe0be")), w.cloth(spotted("f2b544", "fff6e0", 0.026)), w.cloth(gingham("fbf0d8", "e0607a", 0.024))
sock = w.sock = Chain([(*s_(*r[:3]), r[3] * S) for r in ((0, 0.285, -0.012, 0.044), (0, 0.235, -0.010, 0.052), (0, 0.190, -0.006, 0.062), (0, 0.140, 0.0, 0.074), (0, 0.100, 0.008, 0.068), (0, 0.075, 0.010, 0.045))], many=120)
w.body = w.part(sock, s_(-0.09, 0.02, -0.09), s_(0.09, 0.34, 0.10), 3600, w.run("hips", "chest", tip=s_(0, 0.29, -0.01)), lambda P, N: np.where(np.abs(np.arctan2(P[:, 0], -P[:, 2])) < 0.90, w.belly, w.skin), voxel=0.0046, soft=0.028)
y = np.linspace(0.09, 0.25, 50) * S
for a in (-0.90, 0.90, np.pi): w.seam(w.body, lay(sock, np.stack([0 * y, y, 0 * y], 1), np.tile([np.sin(a), 0, -np.cos(a)], (50, 1)), far=0.4), slant=0.0)
w.patch(w.body, s_(0.03, 0.135, 0.02), (0.85, 0.05, 0.52), box(0.080, 0.076), CHECK, turn=0.15, depth=0.14)
t = Chain([(*s_(0, y_, z), r * S) for y_, z, r in ((0.110, 0.045, 0.050), (0.095, 0.100, 0.034), (0.098, 0.150, 0.020), (0.118, 0.190, 0.008))], many=60); p = w.part(t, s_(-0.06, 0.03, -0.02), s_(0.06, 0.18, 0.21), 1100, w.run("tail1", "tail2", tip=s_(0, 0.118, 0.19)), w.skin, voxel=0.0044); u = np.linspace(0.06, t.length[-1] - 0.02, 40); w.seam(p, lay(t, *t.ray(u, 0 * u + np.pi)), slant=0.0)
for s in (-1, 1):
    arm = Chain([(*s_(0.050 * s, 0.216, -0.010), 0.046), (*s_(0.066 * s, 0.190, -0.013), 0.044), (*s_(0.079 * s, 0.158, -0.015), 0.039), (*s_(0.087 * s, 0.122, -0.018), 0.043), (*s_(0.088 * s, 0.110, -0.019), 0.040)], many=50)
    p = w.part(arm, s_(0.02 * s, 0.07, -0.06), s_(0.13 * s, 0.26, 0.03), 1000, w.run("arm%d_1" % s, "arm%d_2" % s, tip=s_(0.089 * s, 0.10, -0.02)), SKIN, voxel=0.0042, soft=0.018); u = np.linspace(0.05, arm.length[-1] - 0.04, 34); w.seam(p, lay(arm, *arm.ray(u, 0 * u + (0 if s > 0 else np.pi))), slant=0.0, length=0.0130)
    for k in (-1, 0, 1): w.lump("arm%d_2" % s, s_((0.088 + 0.011 * k) * s, 0.095 + 0.003 * abs(k), -0.026), (0.0135, 0.0175, 0.0145), w.CLAW, 150, voxel=0.0036)
    w.button(s_(0.074 * s, 0.206, -0.022), (0.9 * s, 0.35, -0.35), 0.0235, "arm%d_1" % s, w.WOOD, "e23a5c")
    leg = Chain([(*s_(0.040 * s, 0.105, 0.004), 0.076), (*s_(0.045 * s, 0.065, 0.0), 0.066), (*s_(0.046 * s, 0.030, 0.0), 0.058)], many=30); foot = ball(s_(0.047 * s, 0.018, -0.016), s_(0.034, 0.021, 0.046)); g = lambda P, leg=leg, foot=foot: smax(smin(leg(P), foot(P), 0.022), 0.003 - P[:, 1], 0.010)
    p = w.part(g, s_(0.0, -0.005, -0.075), s_(0.10 * s, 0.15, 0.05), 1400, [(w.id("leg%d_1" % s), s_(0.044 * s, 0.09, 0), s_(0.046 * s, 0.02, 0)), (w.id("hips"), s_(0.03 * s, 0.17, 0), s_(0.035 * s, 0.13, 0))], w.skin, voxel=0.0044, soft=0.022); y = np.linspace(0.035, 0.100, 16) * S; w.seam(p, lay(leg, np.stack([0 * y + 0.045 * S * s, y, 0 * y], 1), np.tile([s, 0, 0.0], (16, 1)), far=0.16), slant=0.0)
    for a in (-0.45, 0, 0.45): c = s_((0.047 + np.sin(a) * 0.034) * s, 0.013, -0.016 - np.cos(a) * 0.044); w.lump("leg%d_1" % s, c, 0.021, w.CLAW, 170, shape=lambda P, c=c: smax(ball(c, 0.021)(P), 0.002 - P[:, 1], 0.006))
at, out, drop, nose = s_(0, 0.322, -0.020), 0.064 * S, 0.026 * S, s_(0.040, 0.029, 0.046); n = at + A(0, -drop, -out)
beak = lambda P: ball(n, nose * 1.10)(P)
w.face(eyes=(0.0350 * S, 0.3500 * S, -0.0560 * S, 0.0300 * S), skull=s_(0.076, 0.068, 0.070), nose=nose, at=tuple(at), out=out, drop=drop, smile=1.0, jaw_cloth=CHIN, cloth=lambda P, N: np.where(P[:, 2] < n[2] + 0.012 + 0.25 * np.maximum(P[:, 1] - n[1], 0), BEAK, w.skin))
a = np.linspace(-1.45, 1.45, 60); ln = lay(w.skull, np.tile(n + A(0, 0, 0.012), (60, 1)), np.stack([np.sin(a), np.cos(a), 0 * a], 1), far=0.2); w.seam(w.head, ln, slant=0.0, length=0.0110, gap=0.0140, thick=0.0018)
for s in (-1, 1): w.cord("head", [(*s_(0.066 * s, 0.302, -0.010), 0.030), (*s_(0.088 * s, 0.296, -0.010), 0.022), (*s_(0.106 * s, 0.296, -0.012), 0.008)], HORN, 300)
o = s_(0, 0.338, 0.030); B = np.stack([A(1, 0, 0), unit(A(0, 1, 0.34)), unit(A(0, -0.34, 1))], 1)
def frill(P): v = (P - o) @ B; a = np.arctan2(v[:, 0], v[:, 1]); r = np.hypot(v[:, 0], v[:, 1]); edge_ = 0.110 * S * (1 + 0.055 * np.abs(np.cos(a * 4.5)) - 0.15 * np.clip(-np.cos(a), 0, 1)); z = v[:, 2] + 0.35 * r * r; return smin(np.maximum(np.abs(z) - 0.0135, (r - edge_) * 0.95), np.hypot(r - edge_, z) - 0.0165, 0.003)
f = w.part(frill, o - 0.30, o + 0.30, 3000, [(w.id("frill"), o, o + 0.001)], lambda P, N: np.where((np.hypot(*((P - o) @ B)[:, :2].T) < 0.084 * S) & (N[:, 2] < 0), CALICO, CORAL), voxel=0.0046)
a = np.linspace(-np.pi, np.pi, 180, endpoint=False); w.seam(f, lay(frill, np.stack([np.sin(a) * 0.084 * S, np.cos(a) * 0.084 * S, 0 * a - 0.0135], 1) @ B.T + o, np.tile(-B[:, 2], (180, 1)), far=0.05), closed=True, slant=0.0)
b = s_(0.040, 0.392, -0.020)
for s in (-1, 1): r = 0.32; X = np.stack([A(np.cos(r), np.sin(r) * s, 0), A(-np.sin(r) * s, np.cos(r), 0), A(0, 0, 1)], 1); w.lump("bow", b + X @ A(0.050 * s, 0, 0), (0.054, 0.036, 0.024), BOW, 500, basis=X).wrap = lambda P: P[:, :2]
w.lump("bow", b + A(0, 0, -0.012), (0.021, 0.023, 0.021), CORAL, 200)
if __name__ == "__main__": w.finish()
