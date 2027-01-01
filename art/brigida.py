"""Brígida the brachiosaurus: body after her round 1 turnaround, head and faces after her expressions sheet.
Run: python art/brigida.py [atlas size]"""
from girls import *

K = 0.00117  # Her side view is measured in pixels, 1700 at the floor, 640 between her legs.
w = Girl("brigida", "6f85bd", "cdd8f2", "e8d6b8", 0.95, 1.5)
def q(x, y, side=0.0): return (side * K, (1700 - y) * K, (x - 640) * K)
def rows(*r): return [(*q(x, y, side), radius * K) for x, y, side, radius in r]
Z = lambda *x: tuple((k - 640) * K for k in x)
Y = lambda *y: tuple((1700 - k) * K for k in y)
R = lambda *x: tuple(k * K for k in x)
BLUE, CREAM = w.skin, w.belly; WHITE, LILAC, INDIGO, LIDS = w.looped("ece6da", "ffffff", 0.35), w.looped("b097d4", "d8c8ee", 0.4), w.felted("434a94", 0.4), w.felted("8d70b8", 0.4)
NAIL = w.NAIL; BUTTON = w.cloth(wood("d9a05c"))
CHECK = w.cloth(gingham("f6efdc", "6f8fce", 0.0165)); CALICO = w.cloth(cotton("f4ecdc", "8f6fc0", "5f86cf", "e79ab8"))

# ---------------------------------------------------------------- bones
w.bone("hips", "", q(730, 1240)); w.bone("chest", "hips", q(500, 1110))
for i, p in enumerate(((410, 960), (352, 810), (332, 665), (317, 525), (306, 410))): w.bone("neck%d" % (i + 1), "neck%d" % i if i else "chest", q(*p))
w.bone("head", "neck5", q(302, 335))
for i, p in enumerate(((830, 1250), (900, 1255), (965, 1261), (1030, 1264))): w.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", q(*p))
for s in (-1, 1):
    w.bone("front%d_1" % s, "chest", q(486, 1190, 135 * s)); w.bone("front%d_2" % s, "front%d_1" % s, q(484, 1440, 142 * s))
    w.bone("back%d_1" % s, "hips", q(800, 1365, 132 * s)); w.bone("back%d_2" % s, "back%d_1" % s, q(815, 1530, 139 * s))

# ---------------------------------------------------------------- body
sock = Chain(rows((300, 285, 0, 66), (303, 352, 0, 70), (308, 430, 0, 72), (320, 560, 0, 77), (332, 700, 0, 81), (358, 850, 0, 94), (424, 985, 0, 142), (508, 1112, 0, 198), (612, 1198, 0, 210), (735, 1250, 0, 163), (850, 1256, 0, 96), (960, 1262, 0, 60), (1050, 1265, 0, 31), (1090, 1264, 0, 14)), flat=0.98, many=260)
L = sock.length[-1]; tail_at = lambda x: np.interp(Z(x)[0], sock.c[120:, 2], sock.length[120:]); high = lambda y: np.interp(-Y(y)[0], -sock.c[:140, 1], sock.length[:140])
marks = [high(y) for y in (352, 560, 850, 985, 1112)] + [tail_at(x) for x in (612, 735, 850, 960, 1050)]
panel = lambda s: interp(s, marks, (0.90, 0.88, 0.88, 0.90, 0.92, 0.88, 0.82, 0.80, 0.70, 0.40))
def body_cloth(P, N):
    s, a = sock.where(P)
    return np.where((np.abs(a) < panel(s)) & (s < tail_at(1060)), CREAM, BLUE)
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

# ---------------------------------------------------------------- head: a tall dome, heavy lilac lids, a broad slow smile
K_ = 0.00182; EYE = ((95, 452, 38.0), 29.0); AT = q(228, 206)
w.kin_face(AT, K_, head_of(crown=((150, 451, 0), (58, 70, 60)), snout=((62, 503, 0), (54, 33, 57)), jaw=((84, 521, 0), (62, 37, 60)), cheek=((114, 503, 53), (36, 36, 31)), bridge=((92, 478, 0), (34, 30, 17)), eye=EYE, rim=3.5), EYE, [(13, 416), (20, 410), (27, 408), (34, 409), (41, 414), (48, 421)], INDIGO, girth=(3.4, 5.2, 5.8, 5.6, 4.6, 3.0), lids=LIDS, snout="9aaed8", stitches=False)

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
