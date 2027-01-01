"""Renata the T. rex, body after her round 1 turnaround, head and faces after her expressions sheet.
Run: python art/renata.py [atlas size]"""
from girls import *

K = 0.0021  # Her side view is measured in pixels, 845 at the floor, 340 between front and back.
w = Girl("renata", "b03645", "f0988e", "e6d3a8", 1.03, 2.0)
def q(x, y, side=0.0): return (side * K, (845 - y) * K, (x - 340) * K)
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
Z = lambda *x: tuple((k - 340) * K for k in x)
Y = lambda *y: tuple((845 - k) * K for k in y)
R = lambda *x: tuple(k * K for k in x)
RED, CREAM = w.skin, w.belly; STRIPE, PINK, BROW, LIDS = w.looped("64202f", "9c4a56", 0.4), w.looped("f08a92", "ffc4c4", 0.35), w.felted("4a1522", 0.4), w.felted("8a2030", 0.4); CLAW = w.NAIL; TEAR = w.cloth(wood("9fd0f7"))
BUTTON = w.cloth(wood("d9a05c")); CALICO = w.cloth(cotton("f8ecd4", "e23a5c", "f2a13c", "f08a9a")); CHECK = w.cloth(gingham("fbf0d8", "e0607a", 0.0175))

# ---------------------------------------------------------------- bones
w.bone("hips", "", q(330, 575)); w.bone("chest", "hips", q(278, 520)); w.bone("neck", "chest", q(248, 425)); w.bone("head", "neck", q(238, 360))
w.bone("tail1", "hips", q(425, 545)); w.bone("tail2", "tail1", q(500, 546)); w.bone("tail3", "tail2", q(568, 546))
for s in (-1, 1):
    w.bone("arm%d_1" % s, "chest", q(282, 494, 122 * s)); w.bone("arm%d_2" % s, "arm%d_1" % s, q(232, 505, 128 * s))
    w.bone("leg%d_1" % s, "hips", q(345, 625, 88 * s)); w.bone("leg%d_2" % s, "leg%d_1" % s, q(352, 740, 97 * s))
    w.bone("tear%d_1" % s, "head", q(168, 262, 46 * s))

# ---------------------------------------------------------------- body
class Torso(Chain):  # Her shoulders slope straight down to her tail.
    def __call__(self, P):
        k = interp(P[:, 1], Y(700, 558, 500, 430, 380), (1.14, 1.14, 1.06, 0.92, 0.95)); k = 1 + (k - 1) * np.clip((Z(456)[0] - P[:, 2]) / (Z(436)[0] - Z(340)[0]), 0, 1)  # Slim neck, full middle.
        P = P / np.stack([k, 0 * k + 1, 0 * k + 1], 1); return smin(super().__call__(P), hump(P), 0.09)
hump = ball(q(318, 452), R(74, 92, 88))
sock = Torso(rows((232, 290, 0, 60), (240, 372, 0, 78), (247, 430, 0, 92), (264, 500, 0, 114), (288, 558, 0, 126), (375, 536, 0, 122), (456, 545, 0, 90), (528, 548, 0, 59), (595, 546, 0, 32), (640, 541, 0, 11)), many=240)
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
    return f
spine_ = w.run("neck", "head")[:1] + w.run("chest", "neck")[:1] + w.run("chest", tip=q(290, 545)) + w.run("hips", tip=q(300, 560)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", tip=q(645, 540))
body = w.part(sock, q(110, 710, -150), q(670, 280, 150), 13000, spine_, body_cloth, voxel=0.0052, soft=0.036, lumps=0.0014)
s_ = np.linspace(near(243, 398), near(618, 545), 300)
for side in (-1, 1): w.seam(body, lay(sock, *sock.ray(s_, side * panel(s_))), slant=0.0, gap=0.0205)
s_ = np.linspace(near(241, 380), L * 0.985, 300); w.seam(body, lay(sock, *sock.ray(s_, np.full(300, np.pi))), slant=0.0, gap=0.0205, length=0.0200)
w.patch(body, q(330, 545, 20), (0.93, 0.36, 0.05), box(0.100, 0.108), CALICO, turn=0.2, depth=0.14, length=0.0150)
w.patch(body, q(455, 545, -10), (-0.98, 0.10, 0.16), box(0.082, 0.078), CHECK, turn=-0.2, depth=0.14, length=0.0150)

# ---------------------------------------------------------------- head
K_ = 0.0034; EYE = ((104, 459, 19.7), 15.9); AT = q(180, 235)  # Measured on her sheet and her turnaround with tools/likeness.py.
SKULL = head_of_balls([(-32, 10, 0, 38, 43, 50, 1), (-20, 46, 0, 52, 50, 63, 26), (52, 41, 0, 51, 37, 55, 18), (32, 62, 0, 60, 37, 58, 14)], EYE, rim=3.0)
SMILE = [(0, 533), (30, 532), (55, 527), (72, 518)]
w.kin_face(AT, K_, SKULL, EYE, [(11, 432.5), (15, 431), (19, 431), (23, 432.5), (27, 435), (31, 438.5)], BROW, girth=(3.8, 4.6, 5.0, 5.0, 4.6, 3.8), lids=LIDS, stitches=False, purse=(0.8, 0.0),
           muzzle=dict(line=SMILE, nape=(184, 516), hub=(136, 503), nostril=(10, 492, 29, 4.6), droop=9.0, lift=15.0, hinge=(80, 514), swing=0.58, oo=dict(heart=(36, 530), nose=510), brow=1.55, brow_back=10))
FACE_ = next(p for p in w.parts if hasattr(p, "pattern")); IVORY = w.cloth(wool("f5e6c6"))
small_teeth(w, FACE_, [(0.10 + 0.185 * i, 0.054 - 0.003 * i, 0.044 - 0.003 * i) for i in range(5)], [(0.07 + 0.145 * i, 0.041 - 0.0015 * i, 0.038 - 0.002 * i) for i in range(6)], IVORY, taper=0.12, in_=6.5, low_in=6.5)
if os.environ.get("HEAD"): w.finish(); sys.exit()
for s in (-1, 1):  # Round pink cheeks, and a place for her tears.
    on = lambda P: estela_face.head_form(np.stack([(P[:, 2] - AT[2]) / K_ + EYE[0][0], EYE[0][1] - (P[:, 1] - AT[1]) / (K_ * 1.14), P[:, 0] / K_], 1)) * K_ * 0.8
    c = lay(on, A(q(216, 301, 30 * s)), unit(A([0.95 * s, 0.02, -0.30])), far=0.3, many=90)[0]; n = unit(gradient(on, c[None]))[0]; x, y, _ = (v[0] for v in frame(n[None]))
    w.lump("head", c, (0.052, 0.052, 0.011), PINK, 420, basis=np.stack([x, y, n], 1), voxel=0.0036, lumps=0.0008)
    drop = Chain(rows((162, 246, 47, 0.8), (158, 262, 50, 5.0), (154, 280, 54, 10.6), (152, 291, 56, 12.0)), many=24)
    w.part((lambda P, d=drop, s=s: d(P * A(s, 1, 1))), q(135, 305, 25 * s), q(185, 240, 75 * s), 320, [(w.id("tear%d_1" % s), A(0, 0, 0), A(0, 0, 1))], TEAR, voxel=0.0026, lumps=0.0)

# ---------------------------------------------------------------- arms and legs
for s in (-1, 1):
    flip = A(s, 1, 1); m = lambda f, s=s: (lambda P: f(P * A(s, 1, 1)))
    # Short arms that end in round mittens. Two stubby felt fingers hang from each, as thick as they are at the root and round at the end.
    arm = Chain(rows((296, 486, 92, 20), (272, 502, 114, 23), (238, 500, 118, 21), (206, 500, 104, 22)), belly=A(1, 0, 0), many=60); mitt = ball(q(194, 510, 98), R(25, 22, 25))
    def arm_shape(P, arm=arm): return smin(arm(P), mitt(P), 0.020)
    a_ = w.part(m(arm_shape), q(140, 565, 45 * s), q(335, 440, 175 * s), 2200, w.run("arm%d_1" % s, "arm%d_2" % s, tip=A(*q(185, 512, 95)) * flip), RED, voxel=0.0038, soft=0.018)
    u = np.linspace(0.03, arm.length[-1] - 0.02, 40); c, d = arm.ray(u, np.full(40, np.pi)); w.seam(a_, lay(m(arm_shape), c * flip, d * flip, far=0.15), slant=0.0, length=0.0150)
    for (x0, y0, z0), (x1, y1, z1) in (((187, 518, 107), (181, 543, 109)), ((184, 518, 84), (177, 543, 82))):
        finger = Chain(rows((x0, y0, z0, 12.5), ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, 13.0), (x1, y1, z1, 11.5)), many=20)
        w.part(m(finger), q(145, 575, 60 * s), q(220, 490, 160 * s), 360, [(w.id("arm%d_2" % s), A(0, 0, 0), A(0, 0, 1))], CLAW, voxel=0.0034, lumps=0.0008)
    w.button(lay(m(arm_shape), A(q(276, 501, 113)) * flip, A([0.92 * s, 0.30, -0.25]))[0], (0.92 * s, 0.30, -0.25), 0.0270, "arm%d_1" % s, BUTTON, "e23a5c")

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
