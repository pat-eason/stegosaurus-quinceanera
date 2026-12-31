"""Brígida the brachiosaurus, after her round 1 turnaround.
Run: python art/brigida.py [atlas size]"""
from workshop import *

K = 0.00117  # Her side view is measured in pixels, 1700 at the floor, 640 between her legs.
w = Workshop("brigida", 3072 if len(sys.argv) < 2 else None, grow=0.95)
def q(x, y, side=0.0): return (side * K, (1700 - y) * K, (x - 640) * K)
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
Z = lambda *x: tuple((k - 640) * K for k in x)
Y = lambda *y: tuple((1700 - k) * K for k in y)
R = lambda *x: tuple(k * K for k in x)
BLUE = w.cloth(felt("6b7dab", "4c5f8c", "c6cee2")); CREAM = w.cloth(felt("dfd3b0", "c4b58a", "f6efd4")); WHITE = w.cloth(felt("ece6da", "d3cbbd", "ffffff")); LILAC = w.cloth(felt("b79bcf", "9a7dba", "dccbe8"))
NAIL = w.cloth(wool("ecdcb8")); MOUTH = w.cloth(plain("a83a34", "c8645a")); TONGUE = w.cloth(plain("e27a72", "f09a92")); BUTTON = w.cloth(wood("d9a05c"))
CHECK = w.cloth(gingham("f6efdc", "6f8fce", 0.0165)); CALICO = w.cloth(cotton("f4ecdc", "8f6fc0", "5f86cf", "e79ab8"))

# ---------------------------------------------------------------- bones
w.bone("hips", "", q(730, 1240)); w.bone("chest", "hips", q(500, 1110))
for i, p in enumerate(((410, 960), (352, 810), (332, 665), (317, 525), (306, 410))): w.bone("neck%d" % (i + 1), "neck%d" % i if i else "chest", q(*p))
w.bone("head", "neck5", q(302, 335)); w.bone("jaw", "head", q(288, 318))
for i, p in enumerate(((830, 1250), (900, 1255), (965, 1261), (1030, 1264))): w.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", q(*p))
for s in (-1, 1):
    w.bone("front%d_1" % s, "chest", q(486, 1190, 135 * s)); w.bone("front%d_2" % s, "front%d_1" % s, q(484, 1440, 142 * s))
    w.bone("back%d_1" % s, "hips", q(800, 1365, 132 * s)); w.bone("back%d_2" % s, "back%d_1" % s, q(815, 1530, 139 * s))

# ---------------------------------------------------------------- body
sock = Chain(rows((303, 352, 0, 80), (308, 430, 0, 72), (320, 560, 0, 77), (332, 700, 0, 81), (358, 850, 0, 94), (424, 985, 0, 142), (508, 1112, 0, 198), (612, 1198, 0, 210), (735, 1250, 0, 163), (850, 1256, 0, 96), (960, 1262, 0, 60), (1050, 1265, 0, 31), (1090, 1264, 0, 14)), flat=0.98, many=260)
L = sock.length[-1]; tail_at = lambda x: np.interp(Z(x)[0], sock.c[120:, 2], sock.length[120:]); high = lambda y: np.interp(-Y(y)[0], -sock.c[:140, 1], sock.length[:140])
marks = [high(y) for y in (352, 560, 850, 985, 1112)] + [tail_at(x) for x in (612, 735, 850, 960, 1050)]
panel = lambda s: interp(s, marks, (0.90, 0.88, 0.88, 0.90, 0.92, 0.88, 0.82, 0.80, 0.70, 0.40))
def body_cloth(P, N):
    s, a = sock.where(P); mouth = (P[:, 1] > Y(350)[0]) & (P[:, 2] < Z(290)[0]) & (np.abs(P[:, 0]) < 0.060)
    return np.where(mouth, MOUTH, np.where((np.abs(a) < panel(s)) & (s < tail_at(1060)), CREAM, BLUE))
spine_ = [(w.id("head"), A(*q(300, 330)), A(*q(300, 360)))] + w.run("neck5", tip=q(303, 370)) + w.run("neck4", "neck5")[:1] + w.run("neck3", "neck4")[:1] + w.run("neck2", "neck3")[:1] + w.run("neck1", "neck2")[:1] + w.run("chest", "neck1")[:1] + w.run("chest", tip=q(590, 1170)) + w.run("hips", tip=q(640, 1205)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", "tail4", tip=q(1100, 1264))
body = w.part(sock, q(180, 1450, -240), q(1130, 250, 240), 15000, spine_, body_cloth, voxel=0.0050, soft=0.034, lumps=0.0013)
s_ = np.linspace(high(405), tail_at(1062), 340)
for side in (-1, 1): w.seam(body, lay(sock, *sock.ray(s_, side * panel(s_))), slant=0.0, gap=0.0195)
s_ = np.linspace(high(380), L * 0.985, 340); w.seam(body, lay(sock, *sock.ray(s_, np.full(340, np.pi))), slant=0.0, gap=0.0195)
a = np.linspace(-np.pi, np.pi, 160, endpoint=False)
for y in (405, 542, 698, 872): w.seam(body, lay(sock, *sock.ray(high(y) + 16 * K * np.cos(a), a)), closed=True, slant=0.0, gap=0.0195, puff=0.0026)
for s in (-1, 1):  # Clouds drift over her, white on one side where they are lilac on the other.
    one, two = (WHITE, LILAC) if s < 0 else (LILAC, WHITE)
    for x, y, inner, wd, ht, c, n in ((572, 1040, 440, 190, 150, one, (0.93, 0.36, -0.02)), (752, 1205, 400, 172, 150, two, (0.97, 0.22, 0.05)), (930, 1252, 400, 96, 78, one, (0.96, 0.10, 0.26)), (322, 560, 0, 96, 92, two, (0.93, 0.0, 0.36)), (350, 785, 0, 112, 106, one, (0.95, 0.10, 0.30))):
        w.patch(body, q(x, y, 6 * s), (n[0] * s, n[1], n[2]), cloud(wd * K, ht * K), c, depth=0.12, length=0.0110, gap=0.0170, thick=0.0016)

# ---------------------------------------------------------------- head
snout = snoutish(Z(84, 120, 180, 240, 300, 350), R(80, 92, 99, 104, 108, 92), Y(256, 222, 216, 226, 236, 250), Y(304, 312, 316, 316, 322, 340), 0.18, 2.3)
EYE = [(A(*q(228, 206, 62 * s)), 44 * K, unit(A(0.26 * s, 0.10, -0.95))) for s in (-1, 1)]
nape = Chain(rows((296, 230, 0, 82), (300, 320, 0, 84), (304, 385, 0, 76)), many=30)
lip = lambda z: interp(z, Z(84, 130, 190, 240, 280), Y(302, 308, 306, 294, 270))
def head_shape(P):
    d = smin(smin(snout(P), ball(q(292, 212), R(84, 92, 72))(P), 0.05), nape(P), 0.03)
    for s in (-1, 1): d = smin(d, ball(q(290, 296, 80 * s), R(37, 52, 45))(P), 0.03)
    d = smax(d, interp(P[:, 2], Z(80, 130, 190, 245, 270, 292, 330), Y(312, 318, 318, 312, 345, 520, 900)) - P[:, 1], 0.010)
    for c, r, way in EYE: d = smax(d, -ball(c, r * 0.96)(P), 0.010)
    for s in (-1, 1): d = smax(d, -ball(q(117, 250, 34 * s), (0.0095, 0.0105, 0.0120))(P), 0.006)
    return d
head = w.part(head_shape, q(60, 430, -150), q(400, 100, 150), 9000, [(w.id("head"), A(*q(295, 250)), A(*q(150, 260))), (w.id("neck5"), A(*q(303, 400)), A(*q(303, 380)))],
              lambda P, N: np.where((P[:, 1] < lip(P[:, 2]) - 0.006) & (np.abs(P[:, 0]) < 0.092) & (P[:, 2] < Z(286)[0]), MOUTH, BLUE), voxel=0.0036, lumps=0.0012)
w.seam(head, lay(head_shape, *muzzle(lip, Z(276)[0], Z(140)[0]), far=0.25, many=90), puff=0.0026, slant=0.0, length=0.0125)
z = np.linspace(0.85, 2.9, 70); w.seam(head, lay(head_shape, np.tile([q(285, 235)], (70, 1)), np.stack([z * 0, np.sin(z), -np.cos(z)], 1), far=0.25, many=90), slant=0.0)
for s in (-1, 1):  # Sleepy cheeks.
    w.patch(head, q(275, 275, 40 * s), (0.95 * s, -0.1, -0.2), oval(0.040, 0.034), LILAC, sew=False)

smooth_ = lambda P: np.clip((P[:, 1] - Y(385)[0]) / 0.05, 0, 1) * np.clip((Z(275)[0] - P[:, 2]) / 0.05, 0, 1)
jaw_shape = snoutish(Z(110, 140, 190, 240, 290, 322), R(40, 72, 97, 110, 106, 84), Y(358, 354, 342, 314, 276, 284), Y(374, 388, 394, 389, 366, 350), -0.10, 2.0)
def jaw_scoop(P):
    P = P - A(0, 1, 0) * (0.016 * np.clip(np.abs(P[:, 0]) / 0.087, 0, 1.2) ** 2 * smooth_(P))[:, None]  # The rim curls up into a smile.
    return smax(jaw_shape(P), -ball(q(214, 306), R(82, 54, 94))(P), 0.012)
def jaw_cloth(P, N): return np.where((np.hypot(P[:, 0] / R(76)[0], (P[:, 2] - Z(222)[0]) / R(92)[0]) < 1) & (N[:, 1] > -0.2) & (P[:, 1] > Y(382)[0]), MOUTH, CREAM)
bite = [(w.id("jaw"), A(*q(280, 330)), A(*q(140, 370)))]
w.part(jaw_scoop, q(80, 430, -150), q(345, 270, 150), 4500, bite, jaw_cloth, voxel=0.0036, lumps=0.0012)
w.part(lambda P: smax(ball(q(205, 356), R(55, 21, 74))(P), -Chain(rows((130, 332, 0, 3), (270, 324, 0, 3)), many=12)(P), 0.010), q(110, 400, -80), q(300, 310, 80), 800, bite, TONGUE, voxel=0.0034)

# ---------------------------------------------------------------- legs
for s in (-1, 1):
    flip = A(s, 1, 1)
    for bone, spec, foot in (("front", ((486, 1192, 134, 68), (485, 1310, 141, 71), (482, 1460, 143, 72), (480, 1625, 143, 76)), 478), ("back", ((800, 1366, 134, 67), (806, 1470, 139, 69), (818, 1560, 141, 71), (824, 1632, 141, 76)), 824)):
        name = "%s%d_" % (bone, s); front = bone == "front"; tube = Chain(rows(*spec), belly=A(1, 0, 0), many=90)
        def leg_shape(P, tube=tube, foot=foot, s=s):
            Q = P * A(s, 1, 1); return smax(smin(tube(Q), ball(q(foot - 14, 1652, 144), R(92, 54, 92))(Q), 0.03), 0.004 - P[:, 1], 0.016)
        leg = w.part(leg_shape, q(foot - 140, 1715, 30 * s), q(foot + 130, spec[0][1] - 90, 260 * s), 5000 if front else 3800, w.run(name + "1", name + "2", tip=A(*q(foot, 1650, 144)) * flip), BLUE, voxel=0.0042, soft=0.03, lumps=0.0013)
        u = np.linspace(tube.length[-1] - 0.02, 0.01, 60); fan = np.linspace(0, np.pi, 40)
        c1, d1 = tube.ray(u, np.full(60, 0.35)); c2, d2 = tube.ray(u[::-1], np.full(60, np.pi - 0.35)); arc = unit(np.stack([np.sin(fan) * 0.10 + 0.34, np.sin(fan), -np.cos(fan)], 1))
        w.seam(leg, lay(leg_shape, np.concatenate([c1, np.tile(tube.c[:1], (40, 1)), c2]) * flip, np.concatenate([d1, arc, d2]) * flip, far=0.2), slant=0.0, length=0.0185, gap=0.0195)
        x, y = spec[0][:2]
        w.button(lay(leg_shape, A(q(x, y + 4, spec[0][2])) * flip, A([s, 0.10, -0.05]))[0] + A(0.001 * s, 0, 0), (s, 0.10, -0.05), 0.0310, name + "1", BUTTON, "7d5bb0")
        if front == (s > 0): w.patch(leg, A(*q(spec[1][0], spec[1][1] + 60, 140)) * flip, (0.90 * s, 0, -0.42), box(0.088, 0.096), CHECK if front else CALICO, turn=0.14)
        for a_ in (-0.62, 0.05, 0.72):
            out = A(np.sin(a_), 0, -np.cos(a_)); c = A(*q(foot - 20, 1665, 144)) + out * A(80, 0, 90) * K
            nail = ball((0, 0, 0), (0.0290, 0.0335, 0.0300)); B = np.stack([A(np.cos(a_), 0, np.sin(a_)), A(0, 1, 0), -out], 1)
            w.part((lambda P, nail=nail, c=c, B=B, s=s: smax(nail((P * A(s, 1, 1) - c) @ B), 0.003 - P[:, 1], 0.008)), c * flip - 0.055, c * flip + 0.055, 420, [(w.id(name + "2"), A(0, 0, 0), A(0, 0, 1))], NAIL, voxel=0.0032)
if __name__ == "__main__":
    w.finish()
