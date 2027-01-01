"""Abuela: a stegosaurus grandmother who knits on a velvet cushion. python art/abuela.py [atlas size]"""
from guests import *

class Seated(Relative):
    SPINE = ((0, 0.895, -0.050, 0.070), (0, 0.835, 0.025, 0.080), (0, 0.73, 0.056, 0.086), (0, 0.63, 0.050, 0.098), (0, 0.55, 0.043, 0.125), (0, 0.44, 0.030, 0.195), (0, 0.32, 0.022, 0.222), (0, 0.20, 0.020, 0.215), (0, 0.13, 0.020, 0.160))
    def skeleton(self):
        self.bone("hips", "", (0, 0.22, 0.02)); self.bone("chest", "hips", (0, 0.42, 0.03)); self.bone("neck", "chest", (0, 0.55, 0.045)); self.bone("neck1", "neck", (0, 0.64, 0.05)); self.bone("neck2", "neck1", (0, 0.78, 0.05)); self.bone("head", "neck2", (0, 0.885, -0.10)); self.bone("jaw", "head", (0, 0.86, -0.18))
        for i, at in enumerate(((0, 0.16, 0.22), (0, 0.11, 0.34), (0, 0.08, 0.45))): self.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", at)
        self.bone("knitting", "hips", (0, 0.22, 0.02))
        for s in (-1, 1):
            for i, at in enumerate(((0.21 * s, 0.47, -0.06), (0.30 * s, 0.34, -0.165), (0.12 * s, 0.34, -0.33))): self.bone("arm%d_%d" % (s, i + 1), "arm%d_%d" % (s, i) if i else "chest", at)
            self.bone("needle%d" % s, "knitting", (0.095 * s, 0.35, -0.335))

w = Seated("abuela", felt("9a7cc0", "7c5da4", "c9b2e2"), felt("eedfc0", "d4c096", "fbf0d8"), [
    ["plate0", "neck1", (0, 0.66, 0.12)], ["plate1", "chest", (0, 0.55, 0.14)], ["plate2", "chest", (0, 0.42, 0.23)], ["plate3", "hips", (0, 0.28, 0.235)],
    ["bun", "head", (0, 1.045, 0.01)], ["bag", "hips", (0.313, 0.242, -0.085)], ["opera", "hips", (-0.21, 0.21, -0.29)]], size=2048)
FLORAL, ROSE, RED, LACE, TEAL, SILVER, VELVET, RIM, PLATE, GOLD, CREAM = w.cloth(cotton("faecd2", "e0578a", "9272bd", "f2a13c")), w.cloth(felt("d95486", "b83c6c", "f294b8")), w.cloth(felt("b83a52", "96283e", "de7a8a")), w.cloth(felt("f0c46a", "d9a848", "fbe2a8")), w.cloth(felt("4fa79d", "3a857d", "93d0c8")), w.cloth(felt("dedbe6", "bdb8cc", "fbfafd")), w.cloth(felt("27767c", "1b575d", "5fa5a8")), w.cloth(felt("74509f", "5a3a82", "a585c8")), w.cloth(spotted("e58bb0", "fff0d6", 0.022)), w.cloth(wood("e8ad3a")), w.cloth(felt("f0e4cb", "d9c9a4", "fffaf0"))
neck = Chain(Seated.SPINE, many=200)
w.sock = neck; panel = lambda y: 0.85
def skin(P, N): a = np.arctan2(P[:, 0], -(P[:, 2] - 0.045)); return np.where(P[:, 1] < 0.42, FLORAL, np.where(np.abs(a) < 0.85, w.belly, w.skin))
spine = w.run("hips", "chest", "neck", "neck1", "neck2", tip=(0, 0.89, -0.05))
body = w.part(neck, (-0.26, -0.03, -0.24), (0.26, 1.0, 0.28), 5200, spine, skin, voxel=0.0050, soft=0.034, lumps=0.0013); w.body = body
y = np.linspace(0.50, 0.86, 60)
for s in (-1, 1): w.seam(body, lay(neck, np.stack([0 * y, y, 0 * y + 0.045], 1), np.tile([np.sin(0.85) * s, 0, -np.cos(0.85)], (60, 1)), far=0.3), slant=0.0)
w.seam(body, lay(neck, np.stack([0 * y, y, 0 * y + 0.045], 1), np.tile([0, 0, 1.0], (60, 1)), far=0.3), slant=0.0)
w.tail(rows=((0, 0.20, 0.10, 0.125), (0, 0.145, 0.26, 0.090), (0, 0.10, 0.40, 0.056), (0, 0.10, 0.50, 0.026), (0, 0.125, 0.55, 0.010)))
# Sunday dress over a velvet cushion, and a shawl with a scalloped edge.
w.lump("hips", (0, 0.058, 0.020), (0.425, 0.060, 0.400), VELVET, 2200, voxel=0.0060)
q = np.linspace(0, 2 * np.pi, 41); w.cord("hips", [(0.425 * np.sin(a), 0.058, 0.020 - 0.400 * np.cos(a), 0.0125) for a in q], GOLD, 1600)
w.bell("hips", [(0.400, 0.216), (0.28, 0.262), (0.185, 0.320), (0.125, 0.352)], FLORAL, waves=9, deep=0.022, tris=6500)
w.bell("hips", [(0.165, 0.335), (0.12, 0.362), (0.070, 0.388)], ROSE, waves=20, deep=0.015, tris=6000, hem=False)
def cape(P):
    v = P - A(0, 0, 0.024); a = np.arctan2(v[:, 0], -v[:, 2]); r = np.hypot(v[:, 0], v[:, 2]); out = interp(P[:, 1], (0.31, 0.38, 0.45, 0.52, 0.585), (0.288, 0.262, 0.226, 0.176, 0.126)) + 0.012 * np.clip((0.55 - P[:, 1]) / 0.2, 0, 1) * np.cos(7 * a)
    low = 0.335 - 0.020 * np.abs(np.cos(a * 7)); return smax(np.abs((r - out) * 0.85) - 0.0115, np.maximum(P[:, 1] - 0.578, low - P[:, 1]), 0.012)
c = w.part(cape, (-0.33, 0.27, -0.31), (0.33, 0.60, 0.36), 5600, [(w.id("chest"), A(0, 0.5, 0.02), A(0, 0.3, 0.02))], lambda P, N: np.where(P[:, 1] < 0.362 - 0.020 * np.abs(np.cos(np.arctan2(P[:, 0], -(P[:, 2] - 0.024)) * 7)), LACE, RED), voxel=0.0048)
a = np.linspace(-np.pi, np.pi, 260, endpoint=False); w.seam(c, lay(cape, np.stack([0 * a, 0.364 - 0.020 * np.abs(np.cos(a * 7)), 0 * a + 0.024], 1) + np.stack([np.sin(a), 0 * a, -np.cos(a)], 1) * 0.20, np.stack([np.sin(a), 0 * a, -np.cos(a)], 1), far=0.2)[:, :] + np.stack([np.sin(a), 0 * a, -np.cos(a)], 1) * 0.0, closed=True, slant=0.0)
w.button((0, 0.500, -0.186), (0, 0.45, -0.9), 0.026, "chest", w.WOOD, "e23a5c")
for s in (-1, 1):  # Slippers with pompoms, and arms bent over her knitting.
    f = A(0.120 * s, 0.128, -0.375); w.lump("hips", f, (0.074, 0.050, 0.098), TEAL, 700); w.lump("hips", f + A(0, 0.046, -0.052), 0.029, CREAM, 300, lumps=0.003)
    arm = Chain([(0.180 * s, 0.500, -0.030, 0.056), (0.238 * s, 0.430, -0.090, 0.058), (0.300 * s, 0.340, -0.165, 0.053), (0.215 * s, 0.335, -0.255, 0.049), (0.130 * s, 0.340, -0.325, 0.050), (0.108 * s, 0.342, -0.350, 0.044)], many=90)
    p = w.part(arm, (0.03 * s, 0.24, -0.43), (0.39 * s, 0.59, 0.06), 1700, w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=(0.10 * s, 0.342, -0.36)), w.skin, voxel=0.0044, soft=0.020)
    u = np.linspace(0.07, arm.length[-1] - 0.07, 50); w.seam(p, lay(arm, *arm.ray(u, 0 * u + (0 if s > 0 else np.pi))), slant=0.0, length=0.0150)
    for k in (-1, 0, 1): c_ = A((0.106 + 0.028 * k) * s, 0.350, -0.388 + 0.007 * abs(k)); w.lump("arm%d_3" % s, c_, (0.0160, 0.0155, 0.0210), w.CLAW, 170, voxel=0.0036)

# Her head droops kindly over the work.
w.face(eyes=(0.071, 0.980, -0.212, 0.060), skull=(0.128, 0.118, 0.124), nose=(0.108, 0.062, 0.104), at=(0, 0.925, -0.128), out=0.140, drop=0.050, smile=1.25)
for s in (-1, 1): w.lump("head", (0.128 * s, 0.872, -0.120), 0.0185, GOLD, 180, lumps=0.0)
curls = [(np.sin(a) * 0.112, 0.998 - 0.055 * np.sin(a) ** 2 + 0.02 * np.cos(a), -0.128 - 0.030 * np.cos(a) + 0.02) for a in np.linspace(-1.75, 1.75, 9)]
curls += [(np.sin(a) * 0.098, 1.005 - 0.060 * np.sin(a) ** 2, -0.060 + 0.012 * np.cos(a)) for a in np.linspace(-1.7, 1.7, 7)] + [(np.sin(a) * 0.080, 0.955 - 0.05 * np.sin(a) ** 2, -0.018) for a in np.linspace(-1.3, 1.3, 5)]
def hair(P):
    d = ball((0, 0.965, -0.075), (0.108, 0.074, 0.080))(P)
    for x, y_, z in curls: d = smin(d, ball((x, y_, z), 0.042)(P), 0.012)
    return d
w.part(hair, (-0.20, 0.84, -0.25), (0.20, 1.10, 0.08), 3400, [(w.id("head"), A(0, 0.95, -0.05), A(0, 0.96, -0.05))], SILVER, voxel=0.0044, lumps=0.0022)
b = lambda P: smin(ball((0, 1.080, 0.004), 0.068)(P), ball((0, 1.112, 0.004), 0.050)(P), 0.02); bun = w.part(b, (-0.09, 0.99, -0.08), (0.09, 1.18, 0.09), 1400, [(w.id("bun"), A(0, 1.08, 0), A(0, 1.09, 0))], SILVER, voxel=0.0042, lumps=0.0024)
for k in (0.0, 1.0, 2.0): z = np.linspace(-0.2, 2.4, 40); w.seam(bun, lay(b, np.tile([[0, 1.085, 0.004]], (40, 1)), np.stack([np.sin(z) * np.sin(k * 2.1 + z), np.cos(z), np.sin(z) * np.cos(k * 2.1 + z)], 1), far=0.12), sew=False, puff=0.0030, dent=0.0040)
w.cord("bun", [(-0.115, 1.030, 0.010, 0.0065), (0.0, 1.088, 0.012, 0.0065), (0.118, 1.146, 0.014, 0.0065)], w.WOOD, 260, voxel=0.0030, lumps=0.0); w.lump("bun", (0.122, 1.148, 0.014), 0.0165, RED, 160)
for i, (at, up, tall, wide) in enumerate((((0, 0.665, 0.128), (0, 0.80, 0.60), 0.125, 0.105), ((0, 0.560, 0.150), (0, 0.62, 0.78), 0.150, 0.130), ((0, 0.425, 0.262), (0, 0.42, 0.91), 0.150, 0.140), ((0, 0.300, 0.300), (0, 0.30, 0.95), 0.120, 0.120))):
    w.plate("plate%d" % i, A(*at) - unit(A(*up)) * 0.016, up, (1, 0, 0), tall, wide, RIM, PLATE).wrap = lambda P: P[:, 1:]
if __name__ == "__main__": w.finish()
