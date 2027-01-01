"""A new dinosaur from her drawings. This is the kit every character from now on starts with.

It adds to kin.py (wool, face, lips, brows, lids, trimmings) a body you read straight off a side view, in
the drawing's own pixels, and a list of what moves, which the game reads by itself. docs/new-character.md
walks through it, and art/sample.py is a whole character to copy."""
from kin import *

# Heads that already work. Each is a starting point: change numbers until tools/make_character.py <name> face
# matches the expressions sheet. In pixels of Estela's drawing: snout to the left, y down, the middle of an eye near (104, 459).
HEADS = dict(
    round=dict(crown=((146, 462, 0), (57, 76, 74)), snout=((63, 501, 0), (52, 39, 59)), jaw=((82, 523, 0), (60, 44, 63)), cheek=((110, 503, 54), (36, 31, 31)), bridge=((92, 474, 0), (33, 34, 19)), eye=((104, 459, 40.0), 24.5)),  # Estela.
    chubby=dict(crown=((166, 476, 0), (94, 76, 86)), snout=((66, 500, 0), (52, 34, 50)), jaw=((92, 516, 0), (68, 42, 64)), cheek=((122, 502, 58), (48, 38, 34)), bridge=((94, 476, 0), (36, 32, 20)), eye=((104, 459, 42.0), 27.0)),  # A cousin.
    dome=dict(crown=((150, 451, 0), (58, 70, 60)), snout=((62, 503, 0), (54, 33, 57)), jaw=((84, 521, 0), (62, 37, 60)), cheek=((114, 503, 53), (36, 36, 31)), bridge=((92, 478, 0), (34, 30, 17)), eye=((102, 456, 37.0), 29.0)),  # Brígida.
    slim=dict(crown=((136, 462, 0), (48, 57, 62)), snout=((60, 501, 0), (54, 25, 36)), jaw=((80, 515, 0), (58, 25, 45)), cheek=((112, 502, 46), (30, 29, 27)), bridge=((90, 476, 0), (38, 28, 18)), eye=((104, 459, 44.5), 26.0)),  # Valentina.
    broad=dict(crown=((141, 461, 0), (48, 47, 50)), snout=((58, 500, 0), (50, 33, 56)), jaw=((80, 519, 0), (58, 34, 57)), cheek=((112, 500, 40), (32, 34, 24)), bridge=((92, 486, 0), (28, 22, 22)), eye=((100, 457, 18.6), 17.6)),  # Renata.
)
BROW = [(13, 416), (20, 410), (27, 408), (34, 409), (41, 414), (48, 421)]  # One brow, from the middle outward: across, and height.


class Dinosaur(Kin):
    def __init__(self, name, skin, strand, belly, belly_strand="f4ead0", floor=1000, middle=500, scale=0.0012, grow=1.0, size=3072, thick=1.0):
        """skin and belly: wool colors, strand: its lighter hairs. floor and middle: where the ground and the middle of her body are in
        the side view, in pixels, looking left. scale: meters to a pixel. grow: makes everything bigger at the end.
        thick: how coarse the curls of her wool are; compare them with her sheet."""
        self.thick = thick
        self.sketch, self.acts = False, {}; self.floor, self.middle, self.scale = floor, middle, scale
        Workshop.__init__(self, name, size if len(sys.argv) < 2 else None, grow=grow)
        self.skin = self.looped(skin, strand, 0.55, (1.06, 1.02, 0.94), (0.92, 0.96, 1.03)); self.belly = self.looped(belly, belly_strand, 0.42, (1.03, 1.00, 0.95), (0.97, 0.99, 1.00))
        self.NAIL, self.HORN = self.felted("f1e2c3", 0.30), self.felted("dcc9ad", 0.35)

    # ------------------------------------------------ reading the drawing
    def at_px(self, x, y, side=0.0): return A(side * self.scale, (self.floor - y) * self.scale, (x - self.middle) * self.scale)
    def rows(self, *r): return [(*self.at_px(x, y, side), radius * self.scale) for x, y, side, radius in r]

    # ------------------------------------------------ body
    def body_of(self, outline, hips, chest, neck, head, tail, panel=(0.92, 0.95, 1.05, 1.05, 0.90, 0.72, 0.45), flat=0.97, paint=None, tris=13000, extra=None, stitches=0.0200):
        """One stuffed tube from the top of her neck to the tip of her tail.
        outline: (x, y, radius) in pixels, 8 to 14 of them. hips, chest, head: joints (x, y). neck, tail: lists of joints, one or more.
        panel: how wide the belly cloth is, from neck to tail, in radians to each side. paint(P, N, cloth): changes the cloth afterwards.
        extra: a shape to melt into the tube, such as a hump."""
        up = "hips"; self.bone("hips", "", self.at_px(*hips)); self.bone("chest", "hips", self.at_px(*chest)); up = "chest"
        necks = ["neck"] if len(neck) == 1 else ["neck%d" % (i + 1) for i in range(len(neck))]
        for n, p in zip(necks, neck): self.bone(n, up, self.at_px(*p)); up = n
        self.bone("head", up, self.at_px(*head)); up = "hips"; tails = ["tail%d" % (i + 1) for i in range(len(tail))]
        for n, p in zip(tails, tail): self.bone(n, up, self.at_px(*p)); up = n
        r = [(*self.at_px(x, y), w * self.scale) for x, y, w in outline]; tube = Chain(r, flat=flat, many=260); self.trunk = self.sock = tube
        self.shape = tube if extra is None else lambda P: smin(tube(P), extra(P), 40 * self.scale)
        L = tube.length[-1]; end = L - 0.06 * L; marks = np.linspace(0, L, len(panel)); wide = lambda s: np.interp(s, marks, panel); self.panel = wide
        def cloth(P, N):
            s, a = tube.where(P); c = np.where((np.abs(a) < wide(s)) & (s < end), self.belly, self.skin); return c if paint is None else paint(P, N, c)
        g = self.at; mid = (g("hips") + g("chest")) / 2; top, tip = A(*r[0][:3]), A(*r[-1][:3])
        skin = [(self.id("head"), g("head"), top)] + [(self.id(a), g(a), g(b)) for a, b in zip(necks, necks[1:] + ["head"])] + [(self.id("chest"), g("chest"), g(necks[0])), (self.id("chest"), g("chest"), mid), (self.id("hips"), g("hips"), mid), (self.id("hips"), g("hips"), g(tails[0]))]
        skin += [(self.id(a), g(a), g(b)) for a, b in zip(tails, tails[1:])] + [(self.id(tails[-1]), g(tails[-1]), tip)]
        q = A(*r); far = q[:, 3].max() + 0.05; self.body = self.part(self.shape, q[:, :3].min(0) - far, q[:, :3].max(0) + far, tris, skin, cloth, voxel=0.0050, soft=0.034, lumps=0.0013)
        s = np.linspace(tube.length[20], end, 320)
        for side in (-1, 1): self.seam(self.body, lay(self.shape, *tube.ray(s, side * wide(s))), slant=0.0, gap=stitches)
        s = np.linspace(tube.length[14], L * 0.985, 320); self.seam(self.body, lay(self.shape, *tube.ray(s, np.full(320, np.pi))), slant=0.0, gap=stitches); return self.body

    def on_body(self, x, y, out=(1, 0, 0)):
        """Where a ray from inside her body at (x, y) comes out, for buttons and trimmings."""
        return lay(self.shape, self.at_px(x, y)[None], unit(A(out)), far=0.5)[0]

    # ------------------------------------------------ limbs
    def legs(self, outline, foot, knee=1, front=False, toes=3, button=None, yarn="e23a5c", cloth=None, tris=5000):
        """Two legs. outline: (x, y, side, radius) from hip to ankle, in pixels. foot: (x, half length, half width) of the paw.
        knee: which row of the outline bends. front: the front pair of somebody on all fours."""
        self.on_fours = front or getattr(self, "on_fours", False); K = self.scale; cloth = self.skin if cloth is None else cloth; hip, ankle = outline[0], outline[-1]; fx, fl, fw = foot; side = ankle[2]
        for s in (-1, 1):
            names = ["arm%d_%d" % (s, i) for i in (1, 2, 3)] if front else ["leg%d" % s, "knee%d" % s, "foot%d" % s]; up = "chest" if front else "hips"
            for n, p in zip(names, (hip, outline[knee], ankle)): self.bone(n, up, self.at_px(p[0], p[1], p[2] * s)); up = n
            flip = A(s, 1, 1); tube = Chain(self.rows(*outline), belly=A(1, 0, 0), many=90); sole = self.at_px(fx, self.floor - 33, side); fan = np.linspace(-0.52, 0.52, toes) if toes > 1 else A(0.0)
            def shape(P, s=s):
                Q = P * A(s, 1, 1); d = smin(tube(Q), ball(sole, A(fw, 40, fl) * K)(Q), 30 * K)
                for a in fan: d = smin(d, ball(sole + A(np.sin(a) * fw * 0.92, -6, -np.cos(a) * fl * 0.84) * A(K, K, K), A(0.36, 0.36, 0.40) * fw * K)(Q), 10 * K)
                return smax(d, 0.004 - P[:, 1], 0.016)
            rr = max(o[3] for o in outline) + 40; xs = [o[0] for o in outline] + [fx - fl * 1.4, fx + fl]; lo = self.at_px(min(xs) - rr * 0.6, self.floor + 10, (side - fw - rr * 0.5)); hi = self.at_px(max(xs) + rr * 0.6, hip[1] - rr, side + fw + rr * 0.6)
            p = self.part(shape, lo * flip, hi * flip, tris, self.run(*names, tip=(sole + A(0, 0, -fl * K * 0.6)) * flip), cloth, voxel=0.0046, soft=0.032, lumps=0.0013)
            u = np.linspace(tube.length[-1] - 0.02, tube.length[18], 60); c1, d1 = tube.ray(u, np.full(60, 0.35)); self.seam(p, lay(shape, c1 * flip, d1 * flip, far=0.25), slant=0.0, length=0.0185, gap=0.0200)
            if button is not None: n = (s, 0.08, -0.08); self.button(lay(shape, (self.at_px(*hip[:3]) * flip)[None], unit(A(n)), far=0.3)[0], n, 0.0300, names[0], button, yarn)
            for a in fan:  # Nails, sunk into the paw.
                out = A(np.sin(a), 0, -np.cos(a)); c = sole + A(np.sin(a) * fw * 1.00, -7, -np.cos(a) * fl * 1.08) * A(K, K, K); B = np.stack([A(np.cos(a), 0, np.sin(a)), A(0, 1, 0), -out], 1); size = A(0.27, 0.29, 0.29) * fw * K
                self.part(lambda P, c=c, B=B, s=s, size=size: smax(ball((0, 0, 0), size)((P * A(s, 1, 1) - c) @ B), 0.003 - P[:, 1], 0.008), c * flip - 0.06, c * flip + 0.06, 420, [(self.id(names[2]), A(0, 0, 0), A(0, 0, 1))], self.NAIL, voxel=0.0032)

    def arms(self, outline, fingers=3, claw=0.016, button=None, yarn="e23a5c", cloth=None, tris=2400):
        """Two arms. outline: (x, y, side, radius) from shoulder to hand, at least three rows. fingers: how many claws."""
        cloth = self.skin if cloth is None else cloth; r = A(*self.rows(*outline)); mid = r[len(r) // 2][:3]; hand = r[-1]
        for s in (-1, 1):
            flip = A(s, 1, 1); names = ["arm%d_%d" % (s, i) for i in (1, 2, 3)]; up = "chest"
            for n, p in zip(names, (r[0][:3], mid, r[-2][:3] * 0.35 + hand[:3] * 0.65)): self.bone(n, up, p * flip); up = n
            tube = Chain([tuple(q) for q in r], belly=A(1, 0, 0), many=70); way = unit(hand[:3] - r[-2][:3]); x = unit(np.cross(way, A(0, 1, 0.01))); g = hand[3]
            thumb = ball(hand[:3] + A(-0.7 * g, 0.5 * g, -0.5 * g), A(0.5, 0.6, 0.5) * g); shape = lambda P, s=s: (lambda Q: smin(tube(Q), thumb(Q), 0.012))(P * A(s, 1, 1)); m = r[:, 3].max() + 0.05
            p = self.part(shape, (r[:, :3].min(0) - m) * flip, (r[:, :3].max(0) + m) * flip, tris, self.run(*names, tip=(hand[:3] + way * g * 2) * flip), cloth, voxel=0.0038, soft=0.020)
            u = np.linspace(0.04, tube.length[-1] - 0.01, 40); c, d = tube.ray(u, np.full(40, np.pi)); self.seam(p, lay(shape, c * flip, d * flip, far=0.15), slant=0.0, length=0.0150)
            for k in np.linspace(-1, 1, fingers): self.lump(names[2], (hand[:3] + x * k * g * 0.66 + way * g * (1.0 - 0.18 * abs(k))) * flip, (claw * 0.9, claw, claw * 0.95), self.NAIL, 260, voxel=0.0034, lumps=0.0006)
            if button is not None: n = (0.95 * s, 0.25, -0.15); self.button(lay(shape, (r[0][:3] * flip)[None], unit(A(n)), far=0.2)[0], n, 0.0250, names[0], button, yarn)

    # ------------------------------------------------ head
    def head_at(self, x, y, size, kind="round", brow=BROW, brow_cloth=None, pupil=0.40, teeth=None, muzzle=None, stretch=(1, 1, 1), eye=None, **more):
        """Her whole face, with every mood, sound, lid and brow. x, y: the middle between her eyes in the side view. size: meters to a
        pixel of Estela's head, about her head's height / 190. kind: one of HEADS, or a dictionary like them. teeth: (width, height) each,
        from the middle outward. muzzle: another cloth for her lower lip and chin. more: what kin_face takes (lids, girth, lips, purse, lash)."""
        h = dict(HEADS[kind] if isinstance(kind, str) else kind)
        if eye is not None: h["eye"] = eye
        keep = self.belly; self.belly = keep if muzzle is None else muzzle; self.pupil = pupil
        self.kin_face(self.at_px(x, y), size, head_of(**h), h["eye"], brow, self.felted("3a2a26", 0.4) if brow_cloth is None else brow_cloth, stretch=stretch, **more); self.belly = keep
        if teeth: self.pegs(teeth)
        k = size * A(stretch[2], stretch[1], stretch[0]); o = self.at_px(x, y); ex, ey = h["eye"][0][:2]; f = estela_face.head_form
        self.skull = lambda P: f(np.stack([(P[:, 2] - o[2]) / k[2] + ex, ey - (P[:, 1] - o[1]) / k[1], P[:, 0] / k[0]], 1)) * size * 0.8  # To sew things onto her head.

    def pegs(self, sizes, spread=1.3, inset=0.0, ring=3.7, lift=1.5):
        """Small blunt teeth rooted in the lining right behind both lips, on bones of their own, so they can't come through the lip."""
        face = next(p for p in self.parts if hasattr(p, "pattern")); many = 112; r = face.pattern[:, 0].reshape(-1, many)[:, 0]; c = face.pattern[:many, 1]
        i = int(np.argmin(np.abs(r - ring))); row = face.v.reshape(-1, many, 3)[i]; ivory = self.cloth(wool("f5e6c6"))
        self.bone("teeth", "head", self.q(84, 509)); self.bone("teeth_low", "jaw", self.q(84, 518))
        for bone, down in (("teeth", True), ("teeth_low", False)):
            line = row[c > 0.12 if down else c < -0.12]; line = line[np.argsort(line[:, 0])]; fine = np.linspace(0, 1, 90); far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); far /= far[-1]
            line = np.stack([np.interp(fine, far, line[:, k]) for k in range(3)], 1); line[:, 1] += lift * self.K * (1 if down else -1.5)
            self.teeth(None, line, None, sizes if down else [(w * 0.94, h * 0.85) for w, h in sizes], inset, bone, ivory, down, spread=spread)

    # ------------------------------------------------ what moves
    def soft(self, start, end=None, limp=0.10, spring=3.0, drag=0.28, droop=0.0, way="down"):
        """Bones from start to end swing by themselves: tails, tassels, feathers, a shawl. way: where they point: down, up, back or front."""
        self.acts.setdefault("soft", []).append(dict(start=start, end=end or start, limp=limp, spring=spring, drag=drag, droop=droop, way=way))

    def joins(self, bone, feels, turn=(0, 0, 0), move=(0, 0, 0), talk=0.0):
        """A belonging that joins in with her face: a mustache that lifts with a smile, feathers that stand up in a fright.
        feels: one of the face's shapes, such as smile, frown, raise, jaw, lid. turn, move: at full strength. talk: how much it bobs as she speaks."""
        self.acts.setdefault("joins", []).append(dict(bone=bone, feels=feels, turn=list(turn), move=list(move), talk=talk))

    def moods(self, **own):
        """Her own faces, on top of everybody's. Values are FaceRig's shapes, 0 to 1. look: (across, up)."""
        self.acts.setdefault("moods", {}).update({k: {n: list(v) if isinstance(v, tuple) else v for n, v in m.items()} for k, m in own.items()})

    def looks(self, *names):
        """The faces on her expressions sheet, in its order, so the board can put them side by side. A name, or (name, {shape: more})."""
        self.acts["looks"] = [dict(mood=n) if isinstance(n, str) else dict(mood=n[0], hold=n[1]) for n in names]
