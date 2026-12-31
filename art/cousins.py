"""The three cousins: a horned mastermind, a long-necked lookout and a baby
stegosaurus accomplice. python art/cousins.py [atlas size]. Drawn at S times their size."""
from guests import *

S = 1.6
s_ = lambda *v: A(*v) * S
CREAM_ = ("f1e0b8", "d9c394", "fdf2d8")
LOOKS = [
    dict(skin=("dc9a30", "bb7a1c", "f6cd7e"), hat=("b83a56", "f7e6c8"), scrap="c84462", wide=1.12, neck=[(0, 0.34, -0.01), (0, 0.408, -0.03)], lean=-0.08, tall=0.166, curl=0.063, eyes=(0.043, 0.050)),
    dict(skin=("3f9896", "2d7573", "85c9c5"), hat=("eaaa36", "f7e6c8"), scrap="e7a532", wide=0.92, neck=[(0, 0.44, 0.03), (0, 0.59, 0.025), (0, 0.745, -0.045)], lean=-0.22, tall=0.215, curl=0.063, eyes=(0.049, 0.042)),
    dict(skin=("d9728c", "ba516d", "f3acbd"), hat=("3f9896", "f7e6c8"), scrap="3d9c9b", wide=1.0, neck=[(-0.022, 0.316, -0.05), (-0.046, 0.378, -0.10)], lean=-0.08, tall=0.145, curl=0.034, eyes=(0.049, 0.043)),
]

class Cousin(Relative):
    def __init__(self, which, look):
        self.look, self.which = look, which; super().__init__("cousin%d" % which, felt(*look["skin"]), felt(*CREAM_), size=1536, grow=1 / S)
    def skeleton(self):
        w, neck = self.look["wide"], self.look["neck"]
        self.bone("hips", "", s_(0, 0.13, 0.01)); self.bone("chest", "hips", s_(0, 0.22, 0)); self.bone("neck", "chest", s_(0, 0.265, 0))
        for i, at in enumerate(neck[:-1]): self.bone("neck%d" % (i + 1), "neck%d" % i if i else "neck", s_(*at))
        self.bone("head", "neck%d" % (len(neck) - 1), s_(*neck[-1])); self.bone("jaw", "head", s_(*neck[-1]) + s_(0, -0.032, -0.03)); self.bone("hat", "head", s_(*neck[-1]) + s_(0, 0.10, 0.02))
        for i, at in enumerate(((0, 0.11, 0.09), (0, 0.10, 0.16), (0, 0.15, 0.21))): self.bone("tail%d" % (i + 1), "tail%d" % i if i else "hips", s_(*at))
        for s in (-1, 1):
            for i, y in enumerate((0.249, 0.144, 0.039)): self.bone("arm%d_%d" % (s, i + 1), "arm%d_%d" % (s, i) if i else "chest", s_(0.09 * s * w, y, -0.036))

for which, look in enumerate(LOOKS):
    w = Cousin(which, look); wide, H = look["wide"], A(*look["neck"][-1]); long_ = which == 1
    HAT, TRIM, SCRAP, HORN = w.cloth((stripes if long_ else spotted)(look["hat"][1], look["hat"][0], 0.040) if long_ else spotted(look["hat"][0], look["hat"][1], 0.040)), w.cloth(felt(*CREAM_)), w.cloth(gingham("fbf0d8", look["scrap"], 0.020)), w.cloth(wool("efe0be"))
    neck = [(*H, 0.052)] + [(*p, 0.056 if long_ else 0.062) for p in look["neck"][:-1][::-1]] + [(0, 0.265, 0.0, 0.078), (0, 0.215, 0.002, 0.098), (0, 0.135, 0.010, 0.122), (0, 0.075, 0.010, 0.105), (0, 0.045, 0.010, 0.070)]
    sock = w.sock = Chain([(*s_(*r[:3]), r[3] * S) for r in neck], flat=wide if wide < 1 else 1.0, many=160)
    cloth = lambda P, N: np.where(np.abs(np.arctan2(P[:, 0], -(P[:, 2] - 0.012 * S))) < 0.95, w.belly, w.skin)
    chain_ = ["hips", "chest", "neck"] + ["neck%d" % (i + 1) for i in range(len(look["neck"]) - 1)]
    lo = np.min([A(*r[:3]) - r[3] for r in neck], 0) * S - 0.03; hi = np.max([A(*r[:3]) + r[3] for r in neck], 0) * S + 0.03
    w.body = w.part(sock, lo, hi, 3600, w.run(*chain_, tip=s_(*H)), cloth, voxel=0.0046, soft=0.030, lumps=0.0013)
    y = np.linspace(0.07, 0.24, 50) * S; at = lambda y, a: lay(sock, np.stack([0 * y, y, 0 * y + 0.012 * S], 1), np.tile([np.sin(a), 0, -np.cos(a)], (len(y), 1)), far=0.4)
    for a in (-0.95, 0.95, np.pi): w.seam(w.body, at(y, a), slant=0.0)
    if long_:
        for h in (0.40, 0.53): a = np.linspace(-np.pi, np.pi, 90, endpoint=False); c, d = sock.ray(0 * a + np.interp(-h * S, -sock.c[:, 1], sock.length), a); w.seam(w.body, lay(sock, c, d, far=0.2), closed=True, slant=0.0)
    w.patch(w.body, s_(0.05, 0.155, 0.03), (0.85, 0.05, 0.50), box(0.086, 0.080), SCRAP, turn=0.2, depth=0.14)
    w.tail(rows=[(*s_(*p), r * S) for p, r in (((0, 0.130, 0.055), 0.070), ((0, 0.105, 0.135), 0.052), ((0, 0.130, 0.200), 0.034), ((0, 0.185, 0.228), 0.018), ((0, 0.215, 0.230), 0.008))])
    for s in (-1, 1):
        f = s_(0.078 * s * wide, 0.034, -0.050); shape = lambda P, f=f: smax(smin(ball(f, s_(0.056, 0.036, 0.080))(P), ball(f + s_(0, 0.028, 0.040), s_(0.050, 0.050, 0.050))(P), 0.03), 0.003 - P[:, 1], 0.010)
        w.part(shape, f - 0.17, f + 0.17, 1100, [(w.id("hips"), f, f + 0.001)], w.skin, voxel=0.0044)
        for k in (-0.45, 0, 0.45): c = f + s_(np.sin(k) * 0.058, -0.012, -np.cos(k) * 0.076); w.lump("hips", c, 0.021, w.CLAW, 170, shape=lambda P, c=c: smax(ball(c, 0.021)(P), 0.002 - P[:, 1], 0.006))
        x = 0.09 * s * wide; arm = Chain([(*s_(x * 0.88, 0.258, -0.030), 0.050), (*s_(x, 0.215, -0.034), 0.050), (*s_(x, 0.144, -0.036), 0.044), (*s_(x, 0.075, -0.036), 0.044), (*s_(x, 0.030, -0.036), 0.056), (*s_(x, 0.018, -0.036), 0.050)], many=60)
        thumb = ball(s_(x - 0.030 * s, 0.045, -0.050), s_(0.013, 0.018, 0.013)); g = lambda P, arm=arm, thumb=thumb: smin(arm(P), thumb(P), 0.02); low = s_(0, 0.058, 0)[1]
        p = w.part(g, s_(x - 0.07, -0.03, -0.10), s_(x + 0.07, 0.31, 0.03), 1100, w.run("arm%d_1" % s, "arm%d_2" % s, "arm%d_3" % s, tip=s_(x, 0.0, -0.036)), lambda P, N, low=low: np.where(P[:, 1] < low, TRIM, w.skin), voxel=0.0042, soft=0.018)
        a = np.linspace(-np.pi, np.pi, 50, endpoint=False); w.seam(p, lay(arm, np.tile(s_(x, 0.058, -0.036), (50, 1)), np.stack([np.cos(a), 0 * a, np.sin(a)], 1), far=0.12), closed=True, slant=0.0, length=0.0110, gap=0.0145, thick=0.0018)
        w.button(s_(x + 0.030 * s, 0.236, -0.056), (0.8 * s, 0.25, -0.55), 0.0245, "arm%d_1" % s, w.WOOD, "e23a5c")

    c = s_(*H) + s_(0, 0.022, 0.004); k = (1.06, 0.92, 1.0)[which]; skull = s_(0.104, 0.092, 0.096) * k; nose = s_(0.080, 0.046, 0.086 if long_ else 0.070) * k; eye = 0.0465
    w.face(eyes=(0.047 * S * k, c[1] + 0.046 * S * k, c[2] - 0.056 * S * k, eye * S * k), skull=skull, nose=nose, at=(c[0], c[1], c[2]), out=(0.104 if long_ else 0.086) * S * k, drop=0.032 * S * k, smile=1.2) if which != 2 else None
    if which == 2:  # Her head leans out to one side, so shape it straight and slide it over.
        shift = A(c[0], 0, 0); straight, part_ = c - shift, w.part
        def moved(shape, low, high, tris, skin, fabric, **more):
            F_ = (lambda P, N: fabric(P - shift, N)) if callable(fabric) else fabric; p = part_(lambda P: shape(P - shift), A(*low) + shift, A(*high) + shift, tris, skin, F_, **more); return p
        w.part = moved; seam_, patch_ = w.seam, w.patch; w.seam = lambda part, line, **m: seam_(part, line + shift, **m); w.patch = lambda part, inside, *a, **m: (setattr(w, "seam", seam_), patch_(part, A(*inside) + shift, *a, **m), setattr(w, "seam", lambda part, line, **m2: seam_(part, line + shift, **m2)))
        w.face(eyes=(0.047 * S, c[1] + 0.046 * S, c[2] - 0.056 * S, eye * S), skull=skull, nose=nose, at=tuple(straight), out=0.086 * S, drop=0.032 * S, smile=1.2); w.part, w.seam, w.patch = part_, seam_, patch_
    # A party hat buckled over under the weight of its pompom.
    b, tall, side = s_(*H) + (s_(0, 0.084, 0.004) if long_ else s_(0, 0.086, 0.022)), look["tall"] * S, -np.sign(look["lean"]); lean = A(np.sin(-look["lean"]), 1, 0.10); tip = b + lean * tall + A(look["curl"] * S * side, -0.02, 0)
    cone = Chain([(*b, 0.066 * S), (*(b + lean * tall * 0.44), 0.046 * S), (*(b + lean * tall * 0.80 + A(0.012 * side * S, 0, 0)), 0.026 * S), (*tip, 0.012 * S)], many=60); hat = lambda P: smax(cone(P), (b - P) @ unit(lean), 0.010)
    h = w.part(hat, np.minimum(b, tip) - 0.13, np.maximum(b, tip) + 0.13, 1600, [(w.id("hat"), b, tip)], HAT, voxel=0.0042); h.wrap = (lambda P: np.stack([P[:, 1], P[:, 1]], 1)) if long_ else (lambda P: np.stack([np.arctan2(P[:, 0] - b[0], b[2] - P[:, 2]) * 0.065, P[:, 1]], 1))
    x_, y_, _ = (g[0] for g in frame(unit(lean)[None])); w.cord("hat", [(*(b + (x_ * np.cos(a) + y_ * np.sin(a)) * 0.066 * S), 0.0165) for a in np.linspace(0, 2 * np.pi, 21)], TRIM, 800, lumps=0.002); w.lump("hat", tip, 0.050, TRIM, 500, lumps=0.005)
    if which == 0:  # A scalloped frill and three blunt horns.
        FR, IN = w.cloth(felt("b83a56", "95293f", "de7f94")), w.cloth(cotton("f9e3b6", "c84462", "3d9c9b", "e7a532")); o = s_(*H) + s_(0, 0.035, 0.052); B = np.stack([A(1, 0, 0), unit(A(0, 1, 0.42)), unit(A(0, -0.42, 1))], 1)
        def frill(P): v = (P - o) @ B; a = np.arctan2(v[:, 0], v[:, 1]); r = np.hypot(v[:, 0], v[:, 1]); out = 0.158 * S * (1 + 0.05 * np.abs(np.cos(a * 4.5)) - 0.12 * np.clip(-np.cos(a), 0, 1)); z = v[:, 2] + 0.35 * r * r; return smin(np.maximum(np.abs(z) - 0.0135, (r - out) * 0.95), np.hypot(r - out, z) - 0.0160, 0.003)
        f = w.part(frill, o - 0.31, o + 0.31, 2800, [(w.id("head"), o, o + 0.001)], lambda P, N: np.where((np.hypot(*((P - o) @ B)[:, :2].T) < 0.122 * S) & (N[:, 2] < 0), IN, FR), voxel=0.0048)
        a = np.linspace(-np.pi, np.pi, 180, endpoint=False); w.seam(f, lay(frill, np.stack([np.sin(a) * 0.122 * S, np.cos(a) * 0.122 * S, 0 * a - 0.0135], 1) @ B.T + o, np.tile(-B[:, 2], (180, 1)), far=0.05), closed=True, slant=0.0)
        for s in (-1, 1): h_ = s_(*H); w.cord("head", [(*(h_ + s_(0.074 * s, 0.092, -0.022)), 0.030), (*(h_ + s_(0.098 * s, 0.126, -0.040)), 0.023), (*(h_ + s_(0.112 * s, 0.160, -0.046)), 0.009)], HORN, 340)
        w.cord("head", [(*(s_(*H) + s_(0, 0.024, -0.150)), 0.022), (*(s_(*H) + s_(0, 0.050, -0.166)), 0.016), (*(s_(*H) + s_(0, 0.068, -0.170)), 0.007)], HORN, 240)
    if which == 2:
        RIM, MID = w.cloth(felt("d9623a", "bd4a28", "f0916a")), w.cloth(felt("ea9a36", "d07f20", "f8c878"))
        for at_, tall_, deg in (((0.006, 0.292, 0.040), 0.128, 12), ((0.012, 0.236, 0.088), 0.122, 20), ((0.010, 0.160, 0.118), 0.100, 26)): r = np.radians(deg); up = unit(A(np.sin(r), np.cos(r) * (0.9 if at_[1] > 0.2 else 0.45), 0.75)); w.plate("chest", s_(*at_) - up * 0.02, up, (1, 0, 0), tall_ * S, tall_ * 0.80 * S, RIM, MID)
    print("eyes / S:", A(w.eye[:3]) / S + A(c[0] / S if which == 2 else 0, 0, 0), w.eye[3] / S)
    if __name__ == "__main__": w.finish()
