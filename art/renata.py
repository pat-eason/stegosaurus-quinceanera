"""Renata the T. rex, after her round 1 turnaround.
Run: python art/renata.py [atlas size]"""
from workshop import *

K = 0.0021  # Her side view is measured in pixels, 845 at the floor, 340 between front and back.
w = Workshop("renata", 3072 if len(sys.argv) < 2 else None, grow=1.03)
def q(x, y, side=0.0): return (side * K, (845 - y) * K, (x - 340) * K)
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
Z = lambda *x: tuple((k - 340) * K for k in x)
Y = lambda *y: tuple((845 - k) * K for k in y)
R = lambda *x: tuple(k * K for k in x)
RED = w.cloth(felt("a02f3e", "77202c", "c4635d")); CREAM = w.cloth(felt("dfcda0", "c4ac78", "f7ecc9")); STRIPE = w.cloth(felt("5e1a2c", "46111f", "94454f")); PINK = w.cloth(felt("ec8088", "d9646f", "f9b0ae"))
CLAW = w.cloth(wool("ecdcb8")); TOOTH = w.cloth(wool("f3e6c8")); MOUTH = w.cloth(plain("85201f", "a83c36")); TONGUE = w.cloth(plain("e8705c", "f49a86")); BROW = w.cloth(felt("4a1522", "350d17", "7a3644")); TEAR = w.cloth(plain("b4d6f5", "eef8ff"))
BUTTON = w.cloth(wood("d9a05c")); CALICO = w.cloth(cotton("f8ecd4", "e23a5c", "f2a13c", "f08a9a")); CHECK = w.cloth(gingham("fbf0d8", "e0607a", 0.0175))

# ---------------------------------------------------------------- bones
w.bone("hips", "", q(330, 575)); w.bone("chest", "hips", q(278, 520)); w.bone("neck", "chest", q(248, 425)); w.bone("head", "neck", q(238, 360)); w.bone("jaw", "head", q(215, 338))
w.bone("tail1", "hips", q(425, 545)); w.bone("tail2", "tail1", q(500, 546)); w.bone("tail3", "tail2", q(568, 546))
for s in (-1, 1):
    w.bone("arm%d_1" % s, "chest", q(282, 494, 122 * s)); w.bone("arm%d_2" % s, "arm%d_1" % s, q(232, 505, 128 * s))
    w.bone("leg%d_1" % s, "hips", q(345, 625, 88 * s)); w.bone("leg%d_2" % s, "leg%d_1" % s, q(352, 740, 97 * s))
    w.bone("brow%d" % s, "head", q(178, 200, 34 * s)); w.bone("tear%d_1" % s, "head", q(168, 262, 46 * s))

# ---------------------------------------------------------------- body
class Torso(Chain):  # Her shoulders slope straight down to her tail.
    def __call__(self, P):
        k = interp(P[:, 1], Y(700, 558, 500, 430, 380), (1.14, 1.14, 1.06, 0.92, 0.95)); k = 1 + (k - 1) * np.clip((Z(456)[0] - P[:, 2]) / (Z(436)[0] - Z(340)[0]), 0, 1)  # Slim neck, full middle.
        P = P / np.stack([k, 0 * k + 1, 0 * k + 1], 1); return smin(super().__call__(P), hump(P), 0.09)
hump = ball(q(318, 452), R(74, 92, 88))
sock = Torso(rows((240, 372, 0, 76), (247, 430, 0, 92), (264, 500, 0, 114), (288, 558, 0, 126), (375, 536, 0, 122), (456, 545, 0, 90), (528, 548, 0, 59), (595, 546, 0, 32), (640, 541, 0, 11)), many=240)
L = sock.length[-1]; near = lambda x, y: sock.length[np.argmin(np.linalg.norm(sock.c - A(*q(x, y)), axis=1))]
marks = [near(*p) for p in ((240, 372), (247, 430), (264, 500), (288, 558), (375, 536), (456, 545), (528, 548), (595, 546))]
panel = lambda s: interp(s, marks, (0.95, 1.02, 1.10, 1.12, 1.00, 0.86, 0.78, 0.62))
# Stripes as they lie in her side view: from a point above her back to a tip on her side, and half width.
bars = [((322, 300), (292, 396), 17), ((400, 360), (342, 480), 21), ((458, 410), (412, 550), 22), ((524, 446), (492, 572), 19), ((576, 476), (553, 562), 14), ((616, 500), (604, 556), 10)]
def body_cloth(P, N):
    s, a = sock.where(P); back = np.pi - np.abs(a); f = np.where((np.abs(a) < panel(s)) & (s < near(612, 545)), CREAM, RED)
    x, y = P[:, 2] / K + 340, 845 - P[:, 1] / K; f = np.where((np.abs(a) < panel(s)) & (s < near(612, 545)), CREAM, RED)
    for (x0, y0), (x1, y1), half in bars:  # Wide over her spine, round at the tip.
        d = np.hypot(x1 - x0, y1 - y0); u, v = (x1 - x0) / d, (y1 - y0) / d; k = ((x - x0) * u + (y - y0) * v) / d; off = np.abs((x - x0) * v - (y - y0) * u) + 1.2 * noise(P, 60, 5)
        f = np.where((k < 1) & (off < half * np.sqrt(np.clip(1 - np.clip(k, 0, 1) ** 2.6, 0, 1))) & (f == RED) & (P[:, 1] < Y(290)[0]), STRIPE, f)
    return np.where((P[:, 1] > Y(406)[0]) & (P[:, 2] < Z(208)[0]) & (np.abs(P[:, 0]) < 0.110), MOUTH, f)
spine_ = w.run("neck", "head")[:1] + w.run("chest", "neck")[:1] + w.run("chest", tip=q(290, 545)) + w.run("hips", tip=q(300, 560)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", tip=q(645, 540))
body = w.part(sock, q(110, 710, -150), q(670, 280, 150), 13000, spine_, body_cloth, voxel=0.0052, soft=0.036, lumps=0.0014)
s_ = np.linspace(near(243, 398), near(618, 545), 300)
for side in (-1, 1): w.seam(body, lay(sock, *sock.ray(s_, side * panel(s_))), slant=0.0, gap=0.0205)
s_ = np.linspace(near(241, 380), L * 0.985, 300); w.seam(body, lay(sock, *sock.ray(s_, np.full(300, np.pi))), slant=0.0, gap=0.0205, length=0.0200)
w.patch(body, q(330, 545, 20), (0.93, 0.36, 0.05), box(0.100, 0.108), CALICO, turn=0.2, depth=0.14, length=0.0150)
w.patch(body, q(455, 545, -10), (-0.98, 0.10, 0.16), box(0.082, 0.078), CHECK, turn=-0.2, depth=0.14, length=0.0150)

# ---------------------------------------------------------------- head
snout = snoutish(Z(26, 60, 110, 160, 210, 270), R(80, 88, 94, 101, 103, 82), Y(262, 250, 243, 246, 262, 300), Y(352, 358, 359, 350, 344, 370), 0.24, 2.3)
EYE = [(A(*q(180, 235, 27 * s)), 26 * K, unit(A(0.10 * s, 0.05, -0.99))) for s in (-1, 1)]
nape = Chain(rows((246, 280, 0, 82), (244, 350, 0, 84), (245, 405, 0, 84)), many=30)
lip = lambda z: interp(z, Z(26, 70, 120, 165, 200), Y(348, 354, 350, 326, 290))
def head_shape(P):
    d = smin(smin(snout(P), ball(q(232, 250), R(77, 70, 70))(P), 0.05), nape(P), 0.05)
    for s in (-1, 1): d = smin(d, ball(q(222, 314, 62 * s), R(42, 48, 42))(P), 0.04)  # Cheeks.
    d = smax(d, interp(P[:, 2], Z(20, 70, 120, 165, 192, 212, 250), Y(358, 364, 361, 334, 322, 480, 700)) - P[:, 1], 0.010)
    for c, r, way in EYE: d = smax(d, -ball(c, r * 0.96)(P), 0.010)
    for s in (-1, 1): d = smax(d, -ball(q(42, 279, 45 * s), (0.0105, 0.0135, 0.0170))(P), 0.008)
    return d
head = w.part(head_shape, q(5, 500, -125), q(345, 160, 125), 11000, [(w.id("head"), A(*q(235, 260)), A(*q(80, 300))), (w.id("neck"), A(*q(247, 425)), A(*q(246, 405)))],
              lambda P, N: np.where((P[:, 1] < lip(P[:, 2]) - 0.008) & (np.abs(P[:, 0]) < 0.178) & (P[:, 2] < Z(205)[0]), MOUTH, RED), voxel=0.0042, lumps=0.0014)
w.seam(head, lay(head_shape, *muzzle(lip, Z(196)[0], Z(100)[0]), far=0.35, many=110), puff=0.0030, slant=0.0, sew=False)
z = np.linspace(0.95, 3.0, 70); w.seam(head, lay(head_shape, np.tile([q(232, 270)], (70, 1)), np.stack([z * 0, np.sin(z), -np.cos(z)], 1), far=0.35, many=110), slant=0.0, gap=0.0205, length=0.0200)
for s in (-1, 1): w.patch(head, q(222, 296, 40 * s), (0.97 * s, 0.05, -0.24), oval(0.104, 0.104), PINK, depth=0.12, length=0.0110, gap=0.0165, thick=0.0016)

jaw_shape = snoutish(Z(56, 85, 125, 170, 215, 262), R(30, 55, 72, 84, 87, 74), Y(394, 391, 370, 334, 298, 314), Y(410, 424, 424, 412, 386, 372), -0.08, 1.85)
def jaw_scoop(P): return smax(jaw_shape(P), -ball(q(143, 338), R(69, 62, 88))(P), 0.014)
def jaw_cloth(P, N): return np.where((np.hypot(P[:, 0] / R(71)[0], (P[:, 2] - Z(147)[0]) / R(88)[0]) < 1) & (N[:, 1] > -0.2) & (P[:, 1] > Y(424)[0]), MOUTH, RED)
bite = [(w.id("jaw"), A(*q(215, 350)), A(*q(90, 410)))]
w.part(jaw_scoop, q(35, 460, -120), q(285, 290, 120), 5500, bite, jaw_cloth, voxel=0.0042, lumps=0.0014)
w.part(lambda P: smax(ball(q(146, 392), R(42, 17, 52))(P), -Chain(rows((96, 373, 0, 2), (198, 363, 0, 2)), many=12)(P), 0.012), q(60, 440, -60), q(215, 365, 60), 900, bite, TONGUE, voxel=0.0038)
# Blunt little pegs. She has never used them on anybody.
w.teeth(head_shape, *muzzle(lambda z: lip(z) - 0.006, Z(180)[0], Z(100)[0]), [(0.053, 0.030), (0.051, 0.030), (0.047, 0.028), (0.042, 0.025), (0.036, 0.021)], 0.012, "head", TOOTH, True, spread=1.12, far=0.35)
rim = A(*[(x, y, z) for z, y, x in ((66, 399, 0), (67, 399, 20), (74, 397, 38), (88, 393, 52), (108, 383, 62), (130, 368, 70), (155, 347, 77), (182, 322, 81))])
half = np.stack([np.interp(np.linspace(0, 7, 60), np.arange(8), rim[:, k]) for k in range(3)], 1); half = np.stack([half[:, 0] * K, (845 - half[:, 1]) * K, (half[:, 2] - 340) * K], 1)
w.teeth(None, np.concatenate([half[:0:-1] * A(-1, 1, 1), half]), None, [(0.044, 0.034), (0.043, 0.033), (0.040, 0.030), (0.036, 0.027), (0.032, 0.023)], 0.017, "jaw", TOOTH, False, spread=1.06)
for s in (-1, 1):  # Worried brows.
    b = Chain(rows((188, 184, 14, 4.2), (176, 184, 20, 6.2), (170, 192, 36, 6.8), (175, 206, 52, 6.0), (184, 208, 52, 4.0)), many=40)
    w.part((lambda P, b=b, s=s: b(P * A(s, 1, 1))), q(150, 230, 2 * s), q(205, 165, 72 * s), 420, [(w.id("brow%d" % s), w.at("brow%d" % s), w.at("brow%d" % s) + A(0.02, 0, 0))], BROW, voxel=0.0034, lumps=0.0016)
    drop = Chain(rows((163, 250, 47, 0.6), (160, 262, 49, 3.6), (157, 276, 52, 7.6), (156, 284, 53, 8.4)), many=24)
    w.part((lambda P, d=drop, s=s: d(P * A(s, 1, 1))), q(135, 305, 25 * s), q(185, 240, 75 * s), 320, [(w.id("tear%d_1" % s), A(0, 0, 0), A(0, 0, 1))], TEAR, voxel=0.0026, lumps=0.0)

# ---------------------------------------------------------------- arms and legs
for s in (-1, 1):
    flip = A(s, 1, 1); m = lambda f, s=s: (lambda P: f(P * A(s, 1, 1)))
    arm = Chain(rows((292, 488, 112, 19), (264, 500, 131, 21), (230, 504, 128, 18.5), (202, 506, 110, 18)), belly=A(1, 0, 0), many=60)
    fingers = [Chain(rows((202, 506, 110, 13), (x, y, z_, 11.5)), many=16) for x, y, z_ in ((184, 514, 102), (192, 520, 88))]
    def arm_shape(P, arm=arm, fingers=fingers):
        d = arm(P)
        for f in fingers: d = smin(d, f(P), 0.014)
        return d
    a_ = w.part(m(arm_shape), q(150, 565, 55 * s), q(325, 450, 165 * s), 2200, w.run("arm%d_1" % s, "arm%d_2" % s, tip=A(*q(185, 515, 100)) * flip), RED, voxel=0.0038, soft=0.018)
    u = np.linspace(0.03, arm.length[-1] - 0.02, 40); c, d = arm.ray(u, np.full(40, np.pi)); w.seam(a_, lay(m(arm_shape), c * flip, d * flip, far=0.15), slant=0.0, length=0.0150)
    for (x0, y0, z0), (x1, y1, z1) in (((182, 515, 101), (172, 536, 95)), ((190, 521, 87), (183, 541, 80))):
        claw = Chain(rows((x0, y0, z0, 11.5), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, 10.5), (x1, y1, z1, 7)), many=20)
        w.part(m(claw), q(150, 565, 60 * s), q(215, 495, 120 * s), 300, [(w.id("arm%d_2" % s), A(0, 0, 0), A(0, 0, 1))], CLAW, voxel=0.0034)
    w.button(lay(m(arm_shape), A(q(272, 497, 129)) * flip, A([0.92 * s, 0.30, -0.25]))[0], (0.92 * s, 0.30, -0.25), 0.0270, "arm%d_1" % s, BUTTON, "e23a5c")

    leg = Chain(rows((345, 628, 86, 62), (350, 690, 94, 60), (353, 750, 97, 51), (353, 800, 98, 50)), belly=A(1, 0, 0), many=80)
    def leg_shape(P, leg=leg, s=s):
        Q = P * A(s, 1, 1); d = smin(leg(Q), ball(q(326, 818, 101), R(68, 33, 76))(Q), 0.03)
        for a in (-0.42, 0.04, 0.50): d = smin(d, ball(A(*q(326, 822, 101)) + A(np.sin(a) * 68, 0, -np.cos(a) * 62) * K, R(22, 22, 26))(Q), 0.012)
        return smax(d, 0.004 - P[:, 1], 0.016)
    l_ = w.part(leg_shape, q(220, 855, 15 * s), q(435, 545, 195 * s), 6500, w.run("leg%d_1" % s, "leg%d_2" % s, tip=A(*q(340, 815, 100)) * flip), RED, voxel=0.0048, soft=0.034, lumps=0.0014)
    u = np.linspace(leg.length[-1] - 0.03, 0.01, 60); fan = np.linspace(0, np.pi, 40)
    c1, d1 = leg.ray(u, np.full(60, 0.35)); c2, d2 = leg.ray(u[::-1], np.full(60, np.pi - 0.35)); arc = unit(np.stack([np.sin(fan) * 0.10 + 0.36, np.sin(fan), -np.cos(fan)], 1))
    w.seam(l_, lay(leg_shape, np.concatenate([c1, np.tile(leg.c[:1], (40, 1)), c2]) * flip, np.concatenate([d1, arc, d2]) * flip, far=0.25), slant=0.0, length=0.0200, gap=0.0205)
    w.button(lay(leg_shape, A(q(345, 630, 88)) * flip, A([s, 0.05, -0.12]), far=0.25)[0] + A(0.001 * s, 0, 0), (s, 0.05, -0.12), 0.0360, "leg%d_1" % s, BUTTON, "e23a5c")
    w.patch(l_, A(*q(352, 725, 95)) * flip, (0.86 * s, 0, -0.50), box(0.094, 0.090), CHECK if s > 0 else CALICO, turn=0.12 * s, length=0.0150)
    for a in (-0.42, 0.04, 0.50):
        out = A(np.sin(a), 0, -np.cos(a)); c = A(*q(326, 825, 101)) + A(np.sin(a) * 74, 0, -np.cos(a) * 80) * K; B = np.stack([A(np.cos(a), 0, np.sin(a)), A(0, 1, 0), -out], 1)
        w.part((lambda P, c=c, B=B, s=s: smax(ball((0, 0, 0), R(17.5, 19, 19))((P * A(s, 1, 1) - c) @ B), 0.003 - P[:, 1], 0.008)), c * flip - 0.055, c * flip + 0.055, 420, [(w.id("leg%d_2" % s), A(0, 0, 0), A(0, 0, 1))], CLAW, voxel=0.0034)
if __name__ == "__main__":
    w.finish()
