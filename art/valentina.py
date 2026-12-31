"""Valentina the velociraptor, after her round 1 turnaround.
Run: python art/valentina.py [atlas size]"""
from workshop import *

w = Workshop("valentina", 3072 if len(sys.argv) < 2 else None)
TEAL = w.cloth(felt("38666a", "24494f", "98b8ac")); CREAM = w.cloth(felt("d9caa0", "b9a677", "fbf3da"))
CLAW = w.cloth(wool("f0e4c8")); MOUTH = w.cloth(plain("a04a42", "bd6a5c")); TONGUE = w.cloth(plain("f08672", "f7a491"))
TOOTH = w.cloth(wool("f5e6c6")); BUTTON = w.cloth(wood("d9a05c")); BROW = w.cloth(felt("274d52", "193b41", "6b958f"))
CALICO = w.cloth(cotton("f6ead2", "e23a7c", "f2923c", "e8605f")); CHECK = w.cloth(gingham("fbf0d8", "e2467f", 0.0155)); SPOT = w.cloth(spotted("f2b13c", "fff3d6"))
MANGO, MAGENTA, CORAL, PEACH, LEAF = hexa("e09a30"), hexa("d02f6e"), hexa("ea5555"), hexa("eb9a6e"), hexa("3a6e70")

# ---------------------------------------------------------------- bones
w.bone("hips", "", (0, 0.555, 0.03)); w.bone("chest", "hips", (0, 0.61, -0.12))
w.bone("neck1", "chest", (0, 0.74, -0.205)); w.bone("neck2", "neck1", (0, 0.88, -0.215)); w.bone("head", "neck2", (0, 1.02, -0.185))
w.bone("jaw", "head", (0, 1.035, -0.165))
for s in (-1, 1): w.bone("brow%d" % s, "head", (0.082 * s, 1.165, -0.275))
w.bone("tail1", "hips", (0, 0.59, 0.15)); w.bone("tail2", "tail1", (0, 0.602, 0.25)); w.bone("tail3", "tail2", (0, 0.62, 0.34)); w.bone("tail4", "tail3", (0, 0.645, 0.42)); w.bone("plume", "tail4", (0, 0.66, 0.455))
for i, p in enumerate(((1.190, -0.225), (1.196, -0.180), (1.175, -0.135), (1.135, -0.105), (1.080, -0.090))): w.bone("crest%d" % i, "head", (0, *p))
w.bone("ruff", "chest", (0, 0.76, -0.12))
for s in (-1, 1):
    w.bone("arm%d_1" % s, "chest", (0.112 * s, 0.700, -0.150)); w.bone("arm%d_2" % s, "arm%d_1" % s, (0.163 * s, 0.585, -0.135)); w.bone("arm%d_3" % s, "arm%d_2" % s, (0.190 * s, 0.490, -0.205))
    w.bone("fan%d" % s, "arm%d_2" % s, (0.182 * s, 0.560, -0.140))
    w.bone("leg%d_1" % s, "hips", (0.098 * s, 0.500, 0.030)); w.bone("leg%d_2" % s, "leg%d_1" % s, (0.113 * s, 0.285, 0.100)); w.bone("leg%d_3" % s, "leg%d_2" % s, (0.158 * s, 0.095, 0.075))
    w.bone("claw%d" % s, "leg%d_3" % s, (0.121 * s, 0.10, 0.045))

# ---------------------------------------------------------------- body
sock = Chain([(0, 1.09, -0.170, 0.080), (0, 1.02, -0.172, 0.086), (0, 0.93, -0.198, 0.072), (0, 0.84, -0.218, 0.070), (0, 0.75, -0.203, 0.086), (0, 0.665, -0.155, 0.110),
              (0, 0.605, -0.080, 0.126), (0, 0.575, 0.005, 0.126), (0, 0.578, 0.090, 0.108), (0, 0.595, 0.175, 0.083), (0, 0.610, 0.260, 0.062), (0, 0.630, 0.350, 0.046), (0, 0.652, 0.430, 0.032), (0, 0.660, 0.460, 0.020)], flat=0.93, many=240)
L = sock.length[-1]
panel = lambda s: interp(s, [0.0, 0.12, 0.30, 0.45, 0.62, 0.80, L * 0.93], [1.25, 1.05, 0.98, 1.02, 0.92, 0.72, 0.18])
def body_cloth(P, N):
    s, a = sock.where(P); return np.where(P[:, 1] > 0.955, np.where(np.abs(a) < 1.5, MOUTH, TEAL), np.where((np.abs(a) < panel(s)) & (s < L * 0.93), CREAM, TEAL))
body = w.part(sock, (-0.16, 0.42, -0.33), (0.16, 1.17, 0.50), 9000,
              w.run("head", tip=(0, 1.1, -0.18)) + w.run("neck2", "head")[:1] + w.run("neck1", "neck2")[:1] + w.run("chest", "neck1")[:1] + w.run("chest", tip=(0, 0.58, -0.05))
              + w.run("hips", tip=(0, 0.575, -0.03)) + w.run("hips", "tail1")[:1] + w.run("tail1", "tail2", "tail3", "tail4", tip=(0, 0.67, 0.47)), body_cloth, soft=0.028)
s_ = np.linspace(0.150, L * 0.93, 200)
for side in (-1, 1): w.seam(body, lay(sock, *sock.ray(s_, side * panel(s_))), slant=0.0, thick=0.0024, gap=0.0205)
s_ = np.linspace(0.12, L * 0.985, 200)
w.seam(body, lay(sock, *sock.ray(s_, np.full(200, np.pi))), slant=0.0)
w.patch(body, (0.03, 0.63, 0.05), (0.80, 0.62, 0.05), box(0.082, 0.074), CALICO, turn=0.25)
w.patch(body, (-0.03, 0.66, -0.06), (-0.80, 0.62, 0.0), box(0.082, 0.092), CHECK, turn=-0.3)
w.patch(body, (-0.01, 0.875, -0.205), (-0.88, 0.0, 0.47), box(0.055, 0.060), SPOT, turn=0.2)

# ---------------------------------------------------------------- head
SPLAY = 0.034
def splay(P, s):
    k = np.clip((P[:, 1] - 0.10) / 0.28, 0, 1); Q = P.copy(); Q[:, 0] -= s * SPLAY * (1 - k * k * (3 - 2 * k)); return Q

EYE = [(A(0.080 * s, 1.108, -0.262), 0.055, unit(A(0.34 * s, 0.06, -0.94))) for s in (-1, 1)]
snout = snoutish((-0.555, -0.51, -0.44, -0.355, -0.27, -0.17, -0.10), (0.060, 0.066, 0.071, 0.082, 0.102, 0.114, 0.10), (1.038, 1.050, 1.070, 1.095, 1.120, 1.15, 1.15), (0.978, 0.976, 0.984, 1.000, 1.018, 1.030, 1.03), 0.36)
nape = Chain([(0, 1.08, -0.160, 0.092), (0, 1.02, -0.158, 0.088), (0, 0.965, -0.170, 0.076)], many=30)
skull = ball((0, 1.085, -0.200), (0.112, 0.112, 0.112))
lip = lambda z: interp(z, (-0.555, -0.46, -0.37, -0.27, -0.20, -0.165), (0.986, 0.986, 1.000, 1.024, 1.050, 1.074))
HOLE = {}
def head_shape(P):
    d = smin(snout(P), skull(P), 0.05)
    for s in (-1, 1): d = smin(d, ball((0.066 * s, 1.030, -0.135), (0.046, 0.060, 0.050))(P), 0.03)
    d = smin(d, nape(P), 0.03)
    # The roof of her mouth: nothing hangs below the lip in front.
    d = smax(d, interp(P[:, 2], (-0.58, -0.46, -0.37, -0.27, -0.18, -0.150, -0.10), (0.974, 0.976, 0.990, 1.014, 1.044, 0.92, 0.70)) - P[:, 1], 0.010)
    for c, r, way in EYE: d = smax(d, -ball(c, r * 0.96)(P), 0.010)
    for s in (-1, 1):
        n = A(0.029 * s, 1.034, -0.520)
        d = smin(d, ball(n, (0.0175, 0.0120, 0.018))(P), 0.016); d = smax(d, -ball(HOLE[s], (0.0120, 0.0110, 0.0125))(P), 0.004)
        d = smin(d, ball((0.112 * s, 1.052, -0.180), (0.022, 0.024, 0.028))(P), 0.02)  # Dimples at the ends of the smile.
    return d
for s in (-1, 1): HOLE[s] = A(0.0, 5.0, 0.0)
for s, at in [(s, lay(head_shape, np.array([[0.016 * s, 1.012, -0.500]]), unit(np.array([[0.42 * s, 0.62, -0.66]])), far=0.12)[0]) for s in (-1, 1)]: HOLE[s] = at
def head_cloth(P, N):
    inside = (P[:, 1] < lip(P[:, 2]) - 0.006) & (np.abs(P[:, 0]) < 0.092) & (P[:, 2] < -0.165)
    nostril = np.min([np.linalg.norm(P - HOLE[s], axis=1) for s in (-1, 1)], 0) < 0.0125
    return np.where(inside, MOUTH, np.where(nostril, BROW, TEAL))
stiff = [(w.id("head"), A(0, 1.1, -0.2), A(0, 1.1, -0.4))]
head = w.part(head_shape, (-0.16, 0.94, -0.59), (0.16, 1.22, -0.06), 8500, stiff, head_cloth, voxel=0.0033, lumps=0.0010)
w.seam(head, lay(head_shape, *muzzle(lip, -0.165, -0.50), far=0.2, many=90), puff=0.0026, slant=0.0, length=0.013)
z = np.linspace(-0.51, -0.24, 60); turn = np.linspace(0.0, 2.5, 60)
w.seam(head, lay(head_shape, np.concatenate([np.stack([z * 0, interp(z, (-0.51, -0.24), (1.01, 1.09)), z], 1), np.tile([[0, 1.085, -0.205]], (60, 1))]),
                 np.concatenate([np.tile([[0, 1.0, 0]], (60, 1)), np.stack([turn * 0, np.cos(turn), np.sin(turn)], 1)]), far=0.2, many=90), slant=0.0)

jaw_shape = snoutish((-0.478, -0.44, -0.36, -0.265, -0.175, -0.11), (0.036, 0.047, 0.066, 0.092, 0.112, 0.080), (0.922, 0.928, 0.956, 1.006, 1.060, 1.066), (0.888, 0.884, 0.894, 0.914, 0.944, 0.970), -0.10, 2.0)
gum = lambda z: interp(z, (-0.478, -0.44, -0.36, -0.265, -0.175), (0.914, 0.918, 0.945, 0.994, 1.044))
def jaw_scoop(P):  # A shallow bowl for the tongue.
    return smax(jaw_shape(P), -ball((0, 1.014, -0.285), (0.068, 0.068, 0.180))(P), 0.010)
jaw = w.part(jaw_scoop, (-0.14, 0.86, -0.51), (0.14, 1.09, -0.09), 3900, [(w.id("jaw"), A(0, 1, -0.2), A(0, 0.95, -0.4))],
             lambda P, N: np.where((N[:, 1] > 0.30) & (P[:, 1] > gum(P[:, 2]) - 0.05) & (N[:, 1] > 0.45) & (np.abs(P[:, 0]) < 0.084 * np.sqrt(np.clip((P[:, 2] + 0.455) / 0.30, 0, 1))), MOUTH, CREAM), voxel=0.0033, lumps=0.0010)
w.part(ball((0, 0.952, -0.325), (0.040, 0.018, 0.105)), (-0.07, 0.92, -0.45), (0.07, 0.99, -0.17), 400, [(w.id("jaw"), A(0, 1, -0.2), A(0, 0.95, -0.4))], TONGUE)
w.teeth(head_shape, *muzzle(lambda z: lip(z) - 0.004, -0.21, -0.50), [(0.0215, 0.0215), (0.0215, 0.0220), (0.0220, 0.0225), (0.0215, 0.0215), (0.0205, 0.0205), (0.0200, 0.0190), (0.0190, 0.0175), (0.0180, 0.0160)], 0.0105, "head", TOOTH, True, spread=1.36)
w.teeth(jaw_shape, *muzzle(gum, -0.21, -0.43), [(0.0170, 0.0150), (0.0170, 0.0150), (0.0165, 0.0140), (0.0160, 0.0130)], 0.0085, "jaw", TOOTH, False, spread=1.9)
for s in (-1, 1):  # Brows that have already decided. Soft enough to be funny.
    b = Chain([(0.142, 1.142, -0.262, 0.0095), (0.126, 1.166, -0.284, 0.0125), (0.094, 1.182, -0.300, 0.0140), (0.058, 1.173, -0.312, 0.0130), (0.030, 1.150, -0.316, 0.0100)], many=40)
    w.part((lambda s, b: lambda P: b(P * A(s, 1, 1)))(s, b), (0.005 * s, 1.11, -0.345), (0.17 * s, 1.21, -0.23), 420, [(w.id("brow%d" % s), w.at("brow%d" % s), w.at("brow%d" % s) + A(0.02, 0, 0))], BROW, voxel=0.0028, lumps=0.0016)

# ---------------------------------------------------------------- limbs
for s in (-1, 1):
    flip = A(s, 1, 1); m = lambda f, s=s: (lambda P: f(P * A(s, 1, 1)))
    ar = Chain([(0.085, 0.742, -0.152, 0.026), (0.112, 0.700, -0.150, 0.039), (0.142, 0.635, -0.140, 0.034), (0.163, 0.585, -0.140, 0.0315), (0.178, 0.535, -0.172, 0.0290), (0.190, 0.488, -0.208, 0.0290)], belly=A(1, 0, 0))
    palm = ball((0.193, 0.472, -0.218), (0.033, 0.034, 0.033))
    digits = [Chain([(0.193, 0.475, -0.218, 0.020), (x, 0.440, z, 0.0185), (x2, 0.412, z2, 0.0180)], many=24) for x, z, x2, z2 in ((0.176, -0.245, 0.168, -0.262), (0.212, -0.238, 0.219, -0.252))]
    thumb = Chain([(0.180, 0.488, -0.222, 0.016), (0.164, 0.468, -0.242, 0.0145), (0.154, 0.450, -0.252, 0.0135)], many=24)
    def arm_shape(P, ar=ar, palm=palm, d3=digits + [thumb]):
        d = smin(ar(P), palm(P), 0.02)
        for f in d3: d = smin(d, f(P), 0.010)
        return d
    arm = w.part(m(arm_shape), (0.03 * s, 0.37, -0.31), (0.27 * s, 0.79, -0.08), 2800, w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=A(0.193, 0.44, -0.235) * flip), TEAL, voxel=0.0031, soft=0.016)
    u = np.linspace(0.05, ar.length[-1] - 0.02, 70)
    for angle in (0.5, 3.0):
        c, d = ar.ray(u, np.full(70, angle)); w.seam(arm, lay(m(arm_shape), c * flip, d * flip, far=0.1), slant=0.0, length=0.0145)
    for f, (dx, dy, dz) in zip(digits + [thumb], ((-0.008, -0.058, -0.014), (0.008, -0.058, -0.010), (-0.012, -0.050, -0.016))):
        end = f.c[-1]; tip = Chain([(*(end + A(0, 0.006, 0)), 0.0190), (*(end + A(dx, dy, dz) * 0.50 + A(0, 0, -0.005)), 0.0175), (*(end + A(dx, dy, dz) * 1.05 + A(0, 0, 0.004)), 0.0095)], many=24)
        w.part(m(tip), (0.09 * s, 0.31, -0.32), (0.27 * s, 0.50, -0.20), 260, [(w.id("arm%d_3" % s), A(0, 0, 0), A(0, 0, 1))], CLAW, voxel=0.0028)
        x, y, _ = frame(f.t[-3][None]); a = np.linspace(0, 6.283, 40, endpoint=False)
    w.button(A(0.1525, 0.7135, -0.1575) * flip, (0.93 * s, 0.22, -0.22), 0.0235, "arm%d_1" % s, BUTTON, "e23a7c")

    lg = Chain([(0.078, 0.575, 0.025, 0.055), (0.096, 0.510, 0.022, 0.068), (0.100, 0.430, 0.014, 0.050), (0.104, 0.355, 0.050, 0.0395), (0.109, 0.292, 0.108, 0.0375), (0.115, 0.215, 0.104, 0.0290), (0.121, 0.140, 0.082, 0.0305), (0.123, 0.085, 0.075, 0.0400)], belly=A(1, 0, 0))
    toes = [Chain([(0.123, 0.055, 0.05, 0.036), ((0.123 + x) / 2, 0.044, 0.005, 0.0315), (x, 0.036, z_, 0.0305)], many=30) for x, z_ in ((0.090, -0.038), (0.160, -0.034))]
    spur = Chain([(0.116, 0.092, 0.058, 0.028), (0.100, 0.110, 0.028, 0.0250), (0.092, 0.122, 0.008, 0.0235)], many=24)
    def leg_shape(P, lg=lg, toes=toes, spur=spur, s=s):
        P = splay(P, s) * A(s, 1, 1); d = smin(lg(P), ball((0.123, 0.048, 0.070), (0.044, 0.046, 0.050))(P), 0.02)
        for t in toes + [spur]: d = smin(d, t(P), 0.012)
        return smax(d, 0.004 - P[:, 1], 0.012)
    leg = w.part(leg_shape, (0.01 * s, -0.01, -0.09), (0.25 * s, 0.65, 0.17), 5200, w.run("leg%d_1" % s, "leg%d_2" % s, "leg%d_3" % s, tip=A(0.123, 0.04, 0.03) * flip) + [(w.id("claw%d" % s), w.at("claw%d" % s), A(0.092, 0.125, 0.0) * flip)], TEAL, soft=0.020)
    # The thigh is a round panel sewn onto her side.
    a = np.linspace(0, 2 * np.pi, 100, endpoint=False)
    u = np.linspace(0.13, lg.length[-1] - 0.05, 90)
    for angle in (1.50, -1.7):
        c, d = lg.ray(u, np.full(90, angle)); w.seam(leg, lay(leg_shape, c * flip, d * flip, far=0.12), slant=0.0, length=0.0155)
    k = 0.325; c, d = lg.ray(np.full(100, k), a); w.seam(leg, lay(leg_shape, c * flip, d * flip, far=0.12), closed=True, slant=0.0, length=0.014, puff=0.0028)
    w.patch(leg, A(0.103, 0.415, 0.022) * flip, (0.92 * s, 0.0, -0.40), box(0.070, 0.066), CHECK if s < 0 else CALICO, turn=0.12 * s)
    w.button(A(0.1700, 0.5205, 0.009) * flip, (0.98 * s, 0.12, -0.16), 0.0270, "leg%d_1" % s, BUTTON, "e23a7c")
    w.button(A(0.1560, 0.297, 0.101) * flip, (0.96 * s, 0.0, -0.28), 0.0200, "leg%d_2" % s, BUTTON, "e23a7c")
    for x, z_ in ((0.090, -0.038), (0.160, -0.034)):
        o = (x - 0.123) * 0.35
        nail = Chain([(x, 0.0375, z_ - 0.004, 0.0290), (x + o * 0.6, 0.036, z_ - 0.034, 0.0270), (x + o, 0.022, z_ - 0.068, 0.0150)], many=24)
        w.part((lambda P, nail=nail, s=s: smax(nail(splay(P, s) * A(s, 1, 1)), 0.003 - P[:, 1], 0.008)), (0.03 * s, -0.01, -0.15), (0.26 * s, 0.09, 0.02), 320, [(w.id("leg%d_3" % s), A(0, 0, 0), A(0, 0, 1))], CLAW, voxel=0.0028)
    hook = Chain([(0.094, 0.120, 0.014, 0.0250), (0.084, 0.152, -0.014, 0.0290), (0.073, 0.160, -0.055, 0.0255), (0.066, 0.134, -0.086, 0.0195), (0.064, 0.106, -0.096, 0.0125)], many=40)
    w.part((lambda P, hook=hook, s=s: hook(splay(P, s) * A(s, 1, 1))), (0.0 * s, 0.07, -0.13), (0.18 * s, 0.21, 0.05), 620, [(w.id("claw%d" % s), A(0, 0, 0), A(0, 0, 1))], CLAW, voxel=0.0028)

    # Wing feathers in three layers along the arm, opening like a hand of cards.
    on = lambda t: ar.ray(np.array([ar.length[-1] * t]), np.array([0.0]))[0][0] * flip
    for many, hue, tip, long, wide, out, t0, t1, up_ in ((6, MAGENTA, CORAL, 0.172, 0.070, 0.004, 0.46, 0.97, 0.0), (5, MANGO, PEACH, 0.128, 0.064, 0.014, 0.36, 0.86, 0.10), (3, LEAF, None, 0.074, 0.044, 0.023, 0.30, 0.66, 0.15)):
        for i in range(many):
            k = i / (many - 1); a = 1.20 - 1.05 * k + up_  # From straight out behind to straight down.
            w.feather("fan%d" % s, on(t0 + (t1 - t0) * k) + A(0.70 * s, 0.10, -0.40) * out + A(0.010 * s, 0, 0.014), (0.95 * s * np.sin(a) + 0.14 * s, -np.cos(a), 0.55 * np.sin(a) + 0.08), (0.66 * s, 0.20, -0.72), long * (0.90 + 0.16 * np.sin(k * 3.1)), wide, hue, tip, bend=0.14, twist=w.luck.uniform(-0.12, 0.12))

# ---------------------------------------------------------------- crest and tail
for i in range(10):
    k = i / 9; a = 0.36 + 1.95 * k; o = (0.05, 0.62, -0.62, 0.22, -0.30, 0.50, -0.50, 0.18, -0.22, 0.05)[i]
    d = A(o * 0.85, np.cos(a - 0.05), np.sin(a - 0.05) + 0.18)
    root = A(o * 0.03, 1.085 + 0.098 * np.cos(a), -0.200 + 0.098 * np.sin(a))
    hue = (MAGENTA, MANGO, MANGO, MAGENTA, CORAL, MANGO, MAGENTA, CORAL, MANGO, MANGO)[i]
    w.feather("crest%d" % min(int(k * 5), 4), root, d, (0.80 if o >= 0 else -0.80, 0.15, -0.70), (0.255, 0.225, 0.245, 0.262, 0.232, 0.250, 0.222, 0.240, 0.205, 0.180)[i], 0.078, hue, MANGO if hue is CORAL else (CORAL if hue is MAGENTA else None), bend=0.30, twist=o * 0.5)
for row, (many, hues, long, wide, back) in enumerate(((8, (MAGENTA, CORAL, MANGO, PEACH, MAGENTA, PEACH, CORAL, MAGENTA), 0.345, 0.086, 0.440), (7, (MANGO, MAGENTA, MANGO, PEACH, MANGO, CORAL, MANGO), 0.250, 0.076, 0.415), (6, (LEAF,) * 6, 0.125, 0.052, 0.375))):
    for i in range(many):
        k = (i / (many - 1) * 2 - 1); a = k * 1.85
        o = A(np.sin(a), np.cos(a) * 0.85, 0)
        w.feather("plume" if row < 2 else "tail4", A(0, interp(back, (0.35, 0.46), (0.630, 0.660)), back) + o * (0.012 + 0.012 * row), o * A(0.42, 0.60, 0) * (1 - 0.12 * row) + A(0, 0.06, 1.0), o + A(0, 0.15, 0), long * w.luck.uniform(0.92, 1.07), wide, hues[i], None if row else CORAL, bend=-0.06)
    if row < 2:
        for k in (-0.5, 0.5): w.feather("plume", A(k * 0.02, interp(back, (0.35, 0.46), (0.618, 0.648)), back), (k * 0.6, -0.32, 1.0), (k * 0.4, -1, 0), long * 0.9, wide, (MANGO, MAGENTA)[row], bend=0.06)
if __name__ == "__main__":
    w.finish()
