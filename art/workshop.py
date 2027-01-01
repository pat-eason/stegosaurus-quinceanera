"""The sewing table: collects a puppet's parts, seams, patches, buttons and
feathers, then paints and bakes them into models/<name>/."""
import os, sys, time
from kit import *

A = lambda *v: np.array(v, F)
edge = lambda d, soft: np.clip(0.5 - d / soft, 0, 1)
mix = lambda a, b, k: a + (np.asarray(b) - a) * np.asarray(k)[:, None]
wave = lambda a: 1 + 0 * a


def felt(base, deep, strand, dot=None):
    return dict(kind="felt", base=hexa(base), deep=hexa(deep), strand=hexa(strand), dot=None if dot is None else hexa(dot))
def cotton(ground, *tints): return dict(kind="floral", ground=hexa(ground), tints=[hexa(t) for t in tints])
def gingham(ground, check, size=0.0115): return dict(kind="gingham", ground=hexa(ground), check=hexa(check), size=size)
def spotted(ground, dot, size=0.0140): return dict(kind="spotted", ground=hexa(ground), dot=hexa(dot), size=size)
def stripes(ground, dot, size=0.030, along=0): return dict(kind="stripes", ground=hexa(ground), dot=hexa(dot), size=size, along=along)
def wool(tone): return dict(kind="wool", base=hexa(tone))
def wood(tone): return dict(kind="wood", base=hexa(tone))
def plain(tone, strand=None): return dict(kind="plain", base=hexa(tone), strand=hexa(strand or tone))


def box(w, h, round_=5):
    """Outlines are drawn as distance from the middle by angle."""
    return lambda a: (np.abs(np.cos(a) / (w / 2)) ** round_ + np.abs(np.sin(a) / (h / 2)) ** round_) ** (-1 / round_)
def oval(w, h): return box(w, h, 2)
def cloud(w, h):
    """Five puffs on a flat bottom."""
    puffs = [(-0.31, -0.10, 0.19), (0.31, -0.12, 0.19), (-0.13, 0.10, 0.20), (0.11, 0.17, 0.21), (0.02, -0.12, 0.23)]
    def f(a):
        c, s = np.cos(a), np.sin(a); far = 0 * a
        for x, y, r in puffs:
            on, off = x * c + y * s, x * s - y * c; far = np.maximum(far, np.where(np.abs(off) < r, on + np.sqrt(np.maximum(r * r - off * off, 0)), 0))
        return far * np.sqrt((w * c) ** 2 + (h * 1.25 * s) ** 2)
    return f


def snoutish(z, half, top, bottom, narrow, power=2.4):
    """A muzzle from tip to back: half widths, tops and bottoms at each z."""
    zs = A(*z)
    def f(P):
        ww, t, b = (interp(P[:, 2], zs, A(*k)) for k in (half, top, bottom))
        cap = np.sqrt(np.maximum(1 - (1 - np.clip((P[:, 2] - zs[0]) / 0.070, 0, 1)) ** 2, 0)) * 0.97 + 0.03
        c, h = (t + b) / 2, np.maximum((t - b) / 2, 1e-3); ww, h = ww * (0.35 + 0.65 * cap), h * (0.40 + 0.60 * cap)
        y = (P[:, 1] - c) / h; ww = ww * (1 - narrow * np.clip(y * 0.5 + 0.5, 0, 1.2))
        d = ((np.abs(P[:, 0] / ww) ** power + np.abs(y) ** power) ** (1 / power) - 1) * np.minimum(ww, h)
        past = np.maximum(np.maximum(zs[0] - P[:, 2], P[:, 2] - zs[-1]), 0)
        return np.where(past > 0, np.hypot(np.maximum(d, 0), past), np.maximum(d, zs[0] - P[:, 2]))
    return f


def muzzle(height, back, tip):
    """Rays for sewing or planting teeth round a lip, from one corner to the other."""
    z, fan = np.linspace(back, tip, 40), np.linspace(0, np.pi, 30)[1:-1]
    row = np.stack([z * 0, height(z), z], 1)
    return (np.concatenate([row, np.tile([[0, height(tip), tip]], (28, 1)), row[::-1]]),
            np.concatenate([np.tile([[-1.0, 0, 0]], (40, 1)), np.stack([-np.cos(fan), fan * 0, -np.sin(fan)], 1), np.tile([[1.0, 0, 0]], (40, 1))]))


def slab(at, up, face, outline, rim, thick, cup=0.0):
    """A stuffed plate with a rolled edge. outline: (across, up) corners. Returns
    the shape, its distance from the edge, and the crease inside the roll. cup bends its sides
    back from its face like a petal, in meters per square meter."""
    c, up = A(*at), unit(A(*up)); n = unit(A(*face) - up * (A(*face) @ up)); B = np.stack([np.cross(up, n), up, n], 1)
    o = np.asarray(outline, F); nxt = np.roll(o, -1, 0); e = nxt - o; round_ = rim * 1.6
    def flat(q):
        d, inside = np.full(len(q), 1e9), np.zeros(len(q), bool)
        for a, b, s in zip(o, nxt, e):
            k = np.clip((q - a) @ s / (s @ s), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - k[:, None] * s, axis=1))
            hit = (a[1] > q[:, 1]) != (b[1] > q[:, 1])
            inside ^= hit & (q[:, 0] < s[0] * (q[:, 1] - a[1]) / (s[1] if s[1] else 1e-9) + a[0])
        return np.where(inside, -d, d) - round_
    def edge_(P): return flat(((P - c) @ B)[:, :2])
    def f(P):
        q = (P - c) @ B; d = flat(q[:, :2]); q[:, 2] += cup * q[:, 0] ** 2; q[:, 2] /= np.sqrt(1 + (2 * cup * q[:, 0]) ** 2); h = np.abs(q[:, 2])
        fill = thick * (0.42 + 0.58 * (1 - np.exp(np.minimum(d + rim, 0) / 0.030)))
        return smin(np.maximum(h - fill, d + rim) * 0.9, np.hypot(d + rim, q[:, 2]) - rim, 0.0015)
    mid = A(0, o[:, 1].mean()); creases = []; a = np.linspace(0, 2 * np.pi, 140, endpoint=False); way = np.stack([np.cos(a), np.sin(a)], 1)
    lo, hi = np.zeros(140), np.full(140, 1.0)
    for _ in range(24):
        m = (lo + hi) / 2; k = flat(mid + way * m[:, None]) < -2.0 * rim; lo, hi = np.where(k, m, lo), np.where(k, hi, m)
    for side in (-1, 1): line = mid + way * lo[:, None]; creases.append(np.concatenate([line, side * thick * 0.5 - cup * line[:, :1] ** 2], 1) @ B.T + c)
    return f, edge_, creases


class Part:
    def __init__(self, shape, box, tris, skin, fabric, voxel, soft, folds, lumps):
        self.shape, self.box, self.tris, self.skin, self.fabric = shape, box, tris, skin, fabric
        self.voxel, self.soft, self.folds, self.lumps = voxel, soft, folds, lumps
        self.seams, self.patches, self.tree, self.local = [], [], None, None
        self.focus, self.face, self.jaw = None, None, None  # A finely meshed place, what belongs to the face, and how much each place follows the jaw.
        self.lit = 0.0  # The least light a part gets, for lids that are tucked away.
        self.wrap = None  # Lays printed cloth flat: places to meters across and down.

    def ready(self):
        if self.seams:
            self.tree = cKDTree(np.concatenate([s["line"] for s in self.seams]))
            self.puff = np.concatenate([np.full(len(s["line"]), s["puff"]) for s in self.seams])
            self.dent = np.concatenate([np.full(len(s["line"]), s["dent"]) for s in self.seams])

    def relief(self, P):
        h = self.lumps * noise(P, 26, 3) + self.lumps * 0.5 * noise(P, 70, 4)
        if self.tree is not None:
            d, i = self.tree.query(P, workers=-1, distance_upper_bound=0.03)
            i = np.minimum(i, len(self.puff) - 1); d = np.minimum(d, 0.03)
            h = h - self.dent[i] * np.exp(-(d / 0.0022) ** 2) + self.puff[i] * np.exp(-((d - 0.0070) / 0.0060) ** 2)
        for p in self.patches:  # A patch sits on top of the cloth.
            h = h + 0.0010 * np.clip(-p["inside"](P)[0] / 0.0015, 0, 1)
        return h if self.folds is None else h + self.folds(P)

    def __call__(self, P):
        d = self.shape(P)
        near = np.abs(d) < 0.016
        if near.any():
            d = d.copy(); d[near] -= self.relief(P[near])
        return d

    def fabrics(self, P, N):
        f = self.fabric(P, N) if callable(self.fabric) else np.full(len(P), self.fabric)
        for p in self.patches:
            d, u, v, up = p["inside"](P)
            f = np.where((d < 0) & (N @ p["n"] > 0.0), p["fabric"], f)
        return f


class Solid:
    seams, tree, patches, face, jaw, lit = (), None, (), None, None, 0.0
    def __init__(self, v, t, bone, fabric, local=None):
        self.v, self.t, self.n = v, t, mesh_normals(v, t)
        self.j, self.w = pack_weights(np.ones((len(v), 1)), np.array([bone])); self.fabric, self.local = fabric, local
    def fabrics(self, P, N): return np.full(len(P), self.fabric)


class Workshop:
    def __init__(self, name, size=None, grow=1.0):
        self.name, self.began, self.grow = name, time.time(), grow
        self.size = size or (int(sys.argv[1]) if len(sys.argv) > 1 else 2048)
        self.out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "models", name)
        os.makedirs(self.out, exist_ok=True)
        self.bones, self.parts, self.cloths, self.thread = [], [], [], Thread()
        self.plumes = {k: [] for k in "v n t u u2 c j".split()}; self.plume_count = 0
        self.luck = np.random.default_rng(31)

    def say(self, *a): print("%5.0fs" % (time.time() - self.began), *a, flush=True)

    # ------------------------------------------------ bones
    def bone(self, name, parent, at): self.bones.append([name, self.id(parent) if parent else -1, A(*at)])
    def id(self, name): return next(i for i, b in enumerate(self.bones) if b[0] == name)
    def at(self, name): return self.bones[self.id(name)][2]
    def run(self, *names, tip=None):
        """Skin along a chain of bones, the last one reaching for tip."""
        ends = [self.at(n) for n in names] + [A(*tip) if tip is not None else self.at(names[-1]) + A(0, 0.001, 0)]
        return [(self.id(n), ends[i], ends[i + 1]) for i, n in enumerate(names)]

    # ------------------------------------------------ cloth
    def cloth(self, fabric): self.cloths.append(fabric); return len(self.cloths) - 1

    def part(self, shape, low, high, tris, skin, fabric, voxel=0.0036, soft=0.022, folds=None, lumps=0.0011):
        low, high = A(*low), A(*high)
        p = Part(shape, (np.minimum(low, high), np.maximum(low, high)), tris, skin, fabric, voxel, soft, folds, lumps)
        self.parts.append(p); return p

    def seam(self, part, line, closed=False, puff=0.0020, dent=0.0024, sew=True, gap=0.0185, length=0.0185, thick=0.0026, **more):
        part.seams.append(dict(line=resample(line, 0.0012, closed)[0], raw=line, closed=closed, puff=puff, dent=dent,
                               sewing=dict(gap=gap, length=length, thick=thick, **more) if sew else None))

    def patch(self, part, inside, normal, outline, fabric, turn=0.0, sew=True, depth=0.07, **more):
        """Sews a scrap on. inside: a point within the shape, behind the middle of the patch."""
        n = unit(A(*normal)); c = A(*inside)
        x, y, _ = (k[0] for k in frame(n[None]))
        x, y = x * np.cos(turn) + y * np.sin(turn), y * np.cos(turn) - x * np.sin(turn)
        def within(P):
            v = P - c; u, w, up = v @ x, v @ y, v @ n
            d = np.hypot(u, w) - outline(np.arctan2(w, u))
            return np.where((up > 0) & (up < depth * 3), d, 1.0), u, w, up
        a = np.linspace(0, 2 * np.pi, 160, endpoint=False); r = outline(a)
        flat = c + x * (np.cos(a) * r)[:, None] + y * (np.sin(a) * r)[:, None]
        line = lay(part.shape, flat, np.tile(n, (160, 1)), far=depth * 3, many=90)
        part.patches.append(dict(inside=within, fabric=fabric, n=n, x=x, y=y, c=c))
        self.seam(part, line, closed=True, puff=0.0006, dent=0.0016, sew=sew, **{**dict(gap=0.0150, length=0.0125, thick=0.0019, slant=0.05), **more})

    def button(self, c, n, r, bone, fabric, yarn):
        v, t = lathe([(0, 0.05), (0.30, 0.05), (0.62, 0.055), (0.72, 0.10), (0.80, 0.17), (0.88, 0.19), (0.95, 0.165), (1.0, 0.09), (1.0, -0.04), (0.93, -0.12)], 32)
        z = unit(A(*n)); x, y, _ = (k[0] for k in frame(z[None])); m = np.stack([x, y, z], 1); c = A(*c)
        self.parts.append(Solid((v * r) @ m.T + c, t, self.id(bone), fabric, (m, c, r)))
        for k in (0.785, -0.785):  # An X of yarn through the holes.
            u = np.linspace(-1, 1, 6)
            line = np.stack([u * np.cos(k) * 0.27, u * np.sin(k) * 0.27, 0.05 + 0.10 * (1 - u ** 4) + (0.03 if k > 0 else 0)], 1) * r @ m.T + c
            self.yarn(line, np.full(6, r * 0.075), hexa(yarn), bone, z)

    def yarn(self, line, girth, color, key, up=(0, 1, 0), around=7):
        T = self.thread
        tan = unit(np.gradient(line, axis=0)); side = unit(np.cross(np.broadcast_to(up, tan.shape), tan)); top = np.cross(tan, side)
        a = np.linspace(0, 2 * np.pi, around, endpoint=False); m = len(line)
        dirs = side[:, None] * np.cos(a)[None, :, None] + top[:, None] * np.sin(a)[None, :, None]
        T.v.append((line[:, None] + dirs * np.asarray(girth)[:, None, None]).reshape(-1, 3)); T.n.append(dirs.reshape(-1, 3)); T.c.append(np.tile(color, (m * around, 1)))
        for q in range(m - 1):
            for j in range(around):
                o, i = T.count + q * around, (j + 1) % around
                T.t += [[o + j, o + i, o + around + j], [o + i, o + around + i, o + around + j]]
        T.count += m * around; T.key += [key] * (m * around)

    def tooth(self, c, out, w, h, bone, fabric, down=True, taper=0.0):
        """A soft round peg. Its root sits at c, inside the lip."""
        rows, around, v = 11, 14, []
        for k in np.linspace(0, 1, rows):
            k = np.sin(k * np.pi / 2); g = 0.97 if k < 0.5 else np.sqrt(max(1 - ((k - 0.5) / 0.52) ** 2, 0.0))  # Straight, then a round end.
            g *= 1 - taper * k
            a = np.linspace(0, 2 * np.pi, around, endpoint=False)
            v.append(np.stack([np.cos(a) * w / 2 * g, np.full(around, -k * h), np.sin(a) * w * 0.42 * g], 1))
        v = np.concatenate(v + [A([0, -h * 1.01, 0])])
        t = []
        for i in range(rows - 1):
            for j in range(around):
                k, o = (j + 1) % around, i * around
                t += [[o + j, o + around + j, o + k], [o + k, o + around + j, o + around + k]]
        t = np.array(t + [[(rows - 1) * around + j, rows * around, (rows - 1) * around + (j + 1) % around] for j in range(around)])
        z = unit(A(out[0], 0, out[2])); x = np.cross(A(0, 1, 0), z); s = 1 if down else -1
        v = v @ np.stack([x, A(0, 1, 0) * s, z * s], 1).T + c
        if ((v - v.mean(0)) * mesh_normals(v, t)).sum() < 0: t = t[:, ::-1]
        self.parts.append(Solid(v, t, self.id(bone), fabric)); self.parts[-1].lit = 0.85  # Shade is baked with the mouth shut, which would leave teeth gray.

    def teeth(self, shape, c, d, sizes, inset, bone, fabric, down, spread=1.1, far=0.2):
        """Two mirrored rows along a lip, from the middle outward."""
        line = lay(shape, c, d, far=far, many=120) if shape else c  # Or give the line itself.
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); mid = run[-1] / 2
        on = lambda k: A(*[interp(k, run, line[:, q]) for q in range(3)])
        for side in (-1, 1):
            u = 0.0
            for w, h in sizes:
                k = mid + side * (u + w * spread / 2); u += w * spread
                p = on(k); n = unit(np.cross(A(0, 1, 0), on(k + 0.002) - on(k - 0.002)))
                if n @ (p - line.mean(0)) < 0: n = -n
                self.tooth(p - n * inset, n, w * self.luck.uniform(0.95, 1.05), h * self.luck.uniform(0.94, 1.07), bone, fabric, down)

    # ------------------------------------------------ feathers
    def feather(self, bone, root, up, face, long, wide, hue, tip=None, bend=0.25, cup=0.15, twist=0.0, notches=0, thick=0.0058, stiff=1.0, sweep=None):
        """Cut from two layers of felt, with a stitched vein. Grows along up. sweep: where its tip is carried off to, in meters, like a plume in the wind."""
        fl = self.luck; up = unit(A(*up)); face = A(*face); face = unit(face - up * (face @ up)); side = np.cross(up, face)
        side, face = side * np.cos(twist) + face * np.sin(twist), face * np.cos(twist) - side * np.sin(twist)
        ts = np.concatenate([np.linspace(0, 0.90, 14), [0.94, 0.965, 0.985, 0.995, 1.0]]); cuts = [np.sort(fl.uniform(0.35, 0.88, notches)) for _ in range(2)]
        ts = np.unique(np.concatenate([ts] + [np.concatenate([c - 0.004, c + 0.010]) for c in cuts])).clip(0, 1)
        w = wide / 2 * (0.16 + 0.84 * np.sin(np.pi * ts ** 0.92) ** 0.72) * np.sqrt(np.clip(1 - (np.clip(ts - 0.86, 0, 1) / 0.142) ** 2, 0, 1))
        def reach(k):
            r = np.ones(len(ts))
            for c in cuts[k]:
                past = ts - c; r -= np.where((past > 0) & (past < 0.10), 0.24 * (1 - past / 0.10), 0)
            return r
        cols = A(-1, -0.86, -0.45, 0, 0.45, 0.86, 1); m, r = len(cols), len(ts)
        L, R = w * reach(0), w * reach(1); sheets = []
        for layer in (1, -1):
            pts = []
            for c in cols:
                x = np.where(c < 0, L, R) * c
                full = thick * (1 - abs(c) ** 4) * (0.35 + 0.65 * np.sin(np.pi * np.clip(ts, 0.05, 0.95)))
                out = layer * full - (0.0012 if c == 0 and layer > 0 else 0)
                t = ts * long + np.abs(x) * 0.12; g = bend * ts
                pts.append(A(*root) + up * (t * np.cos(g * 0.7))[:, None] + face * (out - cup * np.abs(x) - t * np.sin(g) * 0.7)[:, None] + side * x[:, None] + (0 if sweep is None else A(*sweep) * (ts ** 2)[:, None]))
            sheets.append(np.stack(pts, 1))
        for layer, v in zip((1, -1), sheets):
            t = []
            for i in range(r - 1):
                for j in range(m - 1):
                    o = i * m + j; t += [[o, o + 1, o + m], [o + 1, o + m + 1, o + m]]
            v = v.reshape(-1, 3); t = np.array(t); n = mesh_normals(v, t)
            if (n @ face).mean() * layer < 0: t, n = t[:, ::-1], -n
            g = np.repeat(ts, m)[:, None]; tone = np.clip(hue * fl.uniform(0.90, 1.10, 3), 0, 1)
            c = tone + ((hue if tip is None else tip) - tone) * np.clip((g - 0.35) * 1.4, 0, 1)
            c = c * (0.66 + 0.40 * np.clip(g * 3, 0, 1))
            q = self.plumes; q["v"].append(v); q["n"].append(n); q["t"].append(t + self.plume_count)
            q["u"].append(np.stack([np.tile(cols, r) * 0.5 + 0.5, g[:, 0]], 1)); q["u2"].append(np.tile([fl.uniform(), long / stiff], (len(v), 1)))
            q["c"].append(np.concatenate([c, np.ones((len(v), 1))], 1)); q["j"].append(np.full(len(v), self.id(bone))); self.plume_count += len(v)

    # ------------------------------------------------ finishing
    def weigh(self, p, P):
        j, w = skin_weights(P, p.skin, p.soft)
        if p.jaw is None: return j, w
        k = p.jaw(P); w[:, 3] = 0; w *= ((1 - k) / np.maximum(w.sum(1), 1e-9))[:, None]; j[:, 3], w[:, 3] = self.id("jaw"), k; return j, w

    def shy(self, many):
        """What an awake face with its mouth shut keeps out of sight: 1 lids and tears, 2 teeth."""
        o = [np.full(len(p.v), {"lid": 1, "und": 1, "tea": 1}.get(k[:3], 0) if k[:5] != "teeth" else 2) for p in self.parts for k in [self.bones[int(np.bincount(np.ravel(p.j), np.ravel(p.w)).argmax())][0]]]
        return np.concatenate(o + [np.zeros(many - sum(map(len, o)), int)])

    def clay(self, at, many):
        """Every feeling her face can pull, for tools/likeness.py."""
        out = {}
        for p, o in zip(self.parts, at):
            for name, d in getattr(p, "targets", {}).items():
                if not name.startswith("blink"): out.setdefault("m:" + name, np.zeros((many, 3), np.float32))[o:o + len(p.v)] = d
        return out

    def finish(self, shut=None, morphs=None, blush=None):
        """shut: a jaw bone and the turn that closes it, when she is sculpted with her mouth open."""
        say, parts, thread, SIZE = self.say, self.parts, self.thread, self.size
        for p in parts:
            if isinstance(p, Solid): continue
            p.ready(); p.v, p.n, p.t = sculpt(p, *p.box, p.voxel * (1.4 if os.environ.get("SKETCH") and min(np.ptp(np.asarray(p.box), 0)) > 0.12 else 1), p.tris, p.focus)
            p.j, p.w = self.weigh(p, p.v)
            for sm in p.seams:
                if sm["sewing"]: thread.sew(p, sm["raw"], p, closed=sm["closed"], **sm["sewing"])
        say("sculpted")
        if os.environ.get("SKETCH"):  # Stop at the shapes, for a quick look.
            hue = np.array([np.asarray(c.get("base", c.get("ground"))) for c in self.cloths])
            def tint(p):
                if not hasattr(p, "pattern"): return hue[p.fabrics(p.v, p.n)]
                k = hue[p.paint(p.pattern)]; return k * getattr(p, "tint", 1)
            at = np.cumsum([0] + [len(p.v) for p in parts]); TV, TN, TT, TC, TK = thread.mesh(); v = np.concatenate([p.v for p in parts] + [TV])
            F_ = self.plumes; extra = len(F_["v"]) > 0; FV, FN, FT, FC = (np.concatenate(F_[k]) for k in "vntc") if extra else (np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 4)))
            jaws = np.concatenate([p.jaw(p.v) if p.jaw else np.where((p.j == self.id("jaw")) | (p.j == (self.id("teeth_low") if any(b[0] == "teeth_low" for b in self.bones) else -1)), p.w, 0).sum(1) for p in parts] + [np.zeros(len(TV) + len(FV))]) if any(b[0] == "jaw" for b in self.bones) else np.zeros(len(v) + len(FV))
            np.savez(os.environ["SKETCH"], v=np.concatenate([v, FV]), n=np.concatenate([p.n for p in parts] + [TN, FN]), t=np.concatenate([p.t + o for p, o in zip(parts, at)] + [TT + at[-1], FT + len(v)]), c=np.concatenate([tint(p) for p in parts] + [TC, FC[:, :3]]), k=jaws, n0=len(parts[0].v), shy=self.shy(len(v) + len(FV)), **self.clay(at, len(v) + len(FV)),
                     **(dict(eye=np.mean(self.eyes, 0), head=230 * self.K, eyes=np.array(self.eyes), eye_size=self.eye_size, pivot=self.at("jaw"), swing=getattr(self, "swing", 0.18)) if hasattr(self, "K") else {}))
            say({i: len(p.t) for i, p in enumerate(parts)}); return
        # Bake an optional second pose into the same atlas. Its triangles
        # correspond one for one to the original part and are never exported.
        posed = [i for i,p in enumerate(parts) if hasattr(p, "second_pose")]
        if posed:
            real = len(parts)
            parts = parts + [parts[i].second_pose for i in posed]
        count = 0; V, N, T, J, W, ID = [], [], [], [], [], []
        for i, p in enumerate(parts):
            V.append(p.v); N.append(p.n); T.append(p.t + count); J.append(p.j); W.append(p.w); ID.append(np.full(len(p.v), i)); count += len(p.v)
        V, N, T, J, W, ID = (np.concatenate(k) for k in (V, N, T, J, W, ID))
        offsets = np.cumsum([0] + [len(p.v) for p in parts])
        keep, T, UV = unwrap(V, N, T, SIZE)
        V, N, J, W, ID = V[keep], N[keep], J[keep], W[keep], ID[keep]
        TAN, HAND = tangents(V, N, UV, T)
        tri, bary = rasterize(UV, T, SIZE)
        if posed:
            # A sliver of lip can be thinner than a texel. Give uncovered
            # corners their own dye before padding from neighbouring charts.
            for corner in range(3):
                vertices = T[:,corner]
                x, y = np.clip((UV[vertices]*SIZE).astype(int), 0, SIZE-1).T
                missing = (tri[y,x] < 0) & np.isin(ID[vertices], posed + list(range(real,len(parts))))
                tri[y[missing],x[missing]] = np.flatnonzero(missing)
                bary[y[missing],x[missing],corner] = 1
        mask = tri >= 0
        f = T[tri[mask]]; b = bary[mask][:, :, None]
        P, Nm, Tm = (b * V[f]).sum(1), unit((b * N[f]).sum(1)), (b * TAN[f]).sum(1)
        hand, who = HAND[f[:, 0]], ID[f[:, 0]]
        Ns, kind, near = Nm.copy(), np.zeros(len(P), int), np.full(len(P), 0.03)
        flat = np.zeros((len(P), 2))
        for i, p in enumerate(parts):
            w = np.flatnonzero(who == i)
            if not len(w): continue
            if isinstance(p, Part):
                P[w] = settle(p, P[w], 2); Ns[w] = unit(gradient(p, P[w], 0.0006))
                if p.tree is not None: near[w] = np.minimum(p.tree.query(P[w], workers=-1, distance_upper_bound=0.03)[0], 0.03)
                if p.wrap: flat[w] = p.wrap(P[w])
                for q in p.patches:
                    d, u, v, _ = q["inside"](P[w]); k = d < 0.004; flat[w[k]] = np.stack([u[k], v[k]], 1)
            if hasattr(p, "pattern"):
                # Interpolate pattern coordinates on a hand-modelled surface, even
                # where two layers of cloth touch (e.g. a closed mouth).
                corners = keep[f[w]] - offsets[i]
                kind[w] = p.paint((p.pattern[corners] * b[w]).sum(1))
            else:
                kind[w] = p.fabrics(P[w], Nm[w])
        say("texels", len(P))
        color, rough, fuzz, lift = np.zeros((len(P), 3)), np.full(len(P), 0.95), np.ones(len(P)), np.zeros(len(P)); stand = np.zeros(len(P))
        tx, ty, _ = frame(Ns); e = 0.0004
        ends = cKDTree(np.concatenate(thread.ends)) if thread.ends else None
        slope = np.zeros((len(P), 2))
        for k, cloth in enumerate(self.cloths):
            w = np.flatnonzero(kind == k)
            if not len(w): continue
            print_ = Print(cloth, P[w], Nm[w], 5 + k)
            for part in np.array_split(np.arange(len(w)), len(w) // 300000 + 1):
                i = w[part]
                color[i], h0 = print_(P[i], Nm[i], flat[i]); stand[i] = getattr(print_, "curl", 0)
                pinch = lambda Q: 0 if ends is None or cloth["kind"] == "wood" else -0.0011 * np.exp(-(np.minimum(ends.query(Q, workers=-1, distance_upper_bound=0.012)[0], 0.012) / 0.0032) ** 2)
                h0 = h0 + pinch(P[i])
                for a, way in ((0, tx), (1, ty)):
                    Q = P[i] + way[i] * e
                    slope[i, a] = (print_(Q, Nm[i], flat[i], True) + pinch(Q) - h0) / e
            rough[w] = {"wood": 0.36, "floral": 0.88, "gingham": 0.88, "spotted": 0.88, "stripes": 0.88}.get(cloth["kind"], 0.96)
            fuzz[w] = {"wood": 0.0, "floral": 0.3, "gingham": 0.3, "spotted": 0.3, "stripes": 0.3, "wool": 0.45}.get(cloth["kind"], 1.0)
            if any("loops" in c for c in self.cloths): fuzz[w] = np.minimum(fuzz[w], 0.75) + 0.25 * stand[w]  # Above 0.75 a loop stands up. See fuzz.gdshader.
        for i, p in enumerate(parts):
            if hasattr(p, "tint"):
                color[who == i] *= p.tint
        for i, p in enumerate(parts):  # Buttons: a pressed rim, grain and four holes.
            if p.local is None: continue
            w = np.flatnonzero(who == i); m, c, r = p.local; q = (P[w] - c) @ m / r; R = np.hypot(q[:, 0], q[:, 1])
            tone = self.cloths[p.fabric]["base"] * (1 + 0.10 * np.sin(q[:, 0] * 26 + 5 * noise(q * 0.5, 3, i)) + 0.10 * noise(q, 9, i))[:, None]
            tone = tone * (1 - 0.30 * np.exp(-((R - 0.66) / 0.05) ** 2))[:, None]
            hole = np.min([np.hypot(q[:, 0] - x * 0.20, q[:, 1] - y * 0.20) for x in (-1, 1) for y in (-1, 1)], 0)
            k = edge(hole - 0.105, 0.05) * (R < 0.5)
            color[w] = mix(tone, hexa("241a14"), k); rough[w] = 0.36 + 0.5 * k; slope[w] = 0
        Nf = unit(Ns - tx * slope[:, :1] - ty * slope[:, 1:])
        say("painted")
        TV, TN, TT, TC, TK = thread.mesh()
        allv, allt = np.concatenate([V, TV]), np.concatenate([T, TT + len(V)])
        some = np.random.default_rng(5).choice(len(P), max(len(P) // 4, 1), replace=False)  # Shade changes slowly, so measure a quarter and blend.
        d_, i_ = cKDTree(P[some]).query(P, k=4, workers=-1); d_ = 1 / (d_ + 1e-4); open_ = (shade(P[some], unit(Nm * 0.5 + Ns)[some], allv, allt, rays=56)[i_] * d_).sum(1) / d_.sum(1)
        open_ = np.maximum(open_, np.array([p.lit for p in parts])[who])
        felted = np.isin(kind, [i for i, c in enumerate(self.cloths) if c["kind"] in ("felt", "scan", "plain", "floral", "gingham", "spotted", "stripes")])
        wear = np.exp(-((near - 0.0062) / 0.0028) ** 2) * np.clip(0.35 + 0.8 * noise(P, 120, 80), 0, 1) * felted
        color = mix(color, color * 1.25 + 0.02, wear * 0.35) * (1 - 0.40 * felted * np.exp(-(near / 0.0021) ** 2))[:, None]
        bt = np.cross(Nm, Tm) * hand[:, None]
        tn = unit(np.stack([(Nf * unit(Tm)).sum(1), (Nf * bt).sum(1), np.maximum((Nf * Nm).sum(1), 0.15)], 1))
        def sheet(name, values, blank, srgb=False):
            img = np.zeros((SIZE, SIZE, 3)); img[:] = blank; img[mask] = values
            save("%s/%s_%s.png" % (self.out, self.name, name), spill(img, mask), srgb)
        sheet("color", color, 0, True); sheet("normal", tn * 0.5 + 0.5, (0.5, 0.5, 1)); sheet("orm", np.stack([open_, rough, fuzz], 1), (1, 1, 0))
        say("textures saved")
        TJ, TW, owners = np.zeros((len(TV), 4), np.uint16), np.zeros((len(TV), 4), np.float32), {}
        for i, k in enumerate(TK): owners.setdefault(k, []).append(i)
        for k, i in owners.items():
            if isinstance(k, str): TJ[i, 0], TW[i, 0] = self.id(k), 1
            else: TJ[i], TW[i] = self.weigh(k, TV[i])
        dim = shade(TV + TN * 0.001, TN, allv, allt, rays=24, far=0.05)
        TCOL = np.concatenate([TC * (0.45 + 0.55 * dim)[:, None], np.ones((len(TV), 1))], 1)
        part_of = {id(p): i for i, p in enumerate(parts)}; TID = np.array([-1 if isinstance(k, str) else part_of[id(k)] for k in TK])
        flagged = lambda P, own: np.array(sum((np.where(own == i, p.face(P), False).astype(int) for i, p in enumerate(parts) if p.face), np.zeros(len(P), int)), bool)
        extra = {}
        if posed:
            # A chart boundary in either pose needs a split in the game
            # mesh. Pair indices by triangle corner, retaining bind weights.
            starts = np.cumsum([0] + [len(p.t) for p in parts])
            T, alt = T[:starts[real]], T[starts[real]:]
            second = T.copy()
            for j,i in enumerate(posed):
                pick = slice(starts[i], starts[i+1])
                size = len(parts[i].t)
                assert np.array_equal(keep[T[pick]]-offsets[i], parts[i].t)
                assert np.array_equal(keep[alt[:size]]-offsets[real+j], parts[i].t)
                second[pick] = alt[:size]
                alt = alt[size:]
            pairs, remap = np.unique(np.stack([T.ravel(), second.ravel()],1), axis=0, return_inverse=True)
            T = remap.reshape(T.shape)
            extra["uv2"] = UV[pairs[:,1]]
            V, N, J, W, ID, TAN, HAND, UV, keep = (a[pairs[:,0]] for a in (V,N,J,W,ID,TAN,HAND,UV,keep))
            parts = parts[:real]
        VF, TF = flagged(V, ID), flagged(TV, TID); face_color = blush(V) if blush else None
        if blush and face_color.ndim == 1:
            red = face_color
            face_color = np.stack([red, red * 0, red * 0, red * 0 + 1], 1)
        if shut:
            jaw, a = self.id(shut[0]), shut[1]; c, s_ = np.cos(a), np.sin(a); R = np.array([[1, 0, 0], [0, c, -s_], [0, s_, c]]); h = self.at(shut[0])
            for P_, dirs, j_, w_ in ((V, (N, TAN), J, W), (TV, (TN,), TJ, TW)):
                k = np.where(j_ == jaw, w_, 0).sum(1)[:, None]; P_ += k * ((P_ - h) @ R.T + h - P_)
                for D in dirs: D[:] = unit(D + k * (D @ R.T - D))
        def shapes(P_, N_, j_, w_, own, tris, source):
            """Pushes and turned normals for each face shape, on whatever follows the jaw."""
            jaw = self.id(shut[0] if shut else "jaw"); live = np.isin(own, [i for i, p in enumerate(parts) if p.jaw]); k = np.where(j_ == jaw, w_, 0).sum(1)
            _, weld = np.unique(np.round(P_ * 1e5).astype(np.int64), axis=0, return_inverse=True); weld = weld.ravel(); first = np.zeros(weld.max() + 1, int); first[weld] = np.arange(len(weld)); base = mesh_normals(P_[first], weld[tris])[weld]
            out = {}
            for name, d in morphs(P_, N_, k).items():
                d = d * live[:, None]
                if source is not None:
                    for i, p in enumerate(parts):
                        if hasattr(p, "targets") and name in p.targets:
                            selected = own == i
                            d[selected] = p.targets[name][source[selected] - offsets[i]]
                m = mesh_normals((P_ + d)[first], weld[tris])[weld]; m = unit(N_ + m - base) - N_; out[name] = (d, m)
            return out
        def pieces(name, tris, face, source=None, **arrays):
            """Splits a surface into the face, which has shapes, and the rest."""
            on = face[tris].any(1); own = arrays.pop("own"); done = []
            for mesh, pick in (("Body", tris[~on]), ("Face", tris[on])):
                if not len(pick): continue
                keep = np.unique(pick); back = np.zeros(len(face), int); back[keep] = np.arange(len(keep)); part = {k: v[keep] for k, v in arrays.items()}
                if mesh == "Body":
                    part.pop("uv2", None)
                if mesh == "Face" and morphs: part["morphs"] = shapes(part["v"], part["n"], part["j"], part["w"], own[keep], back[pick], source[keep] if source is not None else None)
                done.append(dict(name=name, mesh=mesh, t=back[pick], **part))
            return done
        surfaces = pieces("cloth", T, VF, source=keep, own=ID, v=V, n=N, uv=UV, j=J, w=W, tan=np.concatenate([TAN, HAND[:, None]], 1), **extra, **({"c": face_color} if blush else {}))
        surfaces += pieces("thread", TT, TF, own=TID, v=TV, n=TN, j=TJ, w=TW, c=TCOL)
        surfaces.sort(key=lambda s: s["mesh"])
        if self.plume_count:
            q = {k: np.concatenate(v) for k, v in self.plumes.items()}
            j, w = np.zeros((len(q["v"]), 4), np.uint16), np.zeros((len(q["v"]), 4), np.float32); j[:, 0], w[:, 0] = q["j"], 1
            surfaces.append(dict(name="feathers", v=q["v"], n=q["n"], t=q["t"], uv=q["u"], uv2=q["u2"], j=j, w=w, c=q["c"], both=True))
        write_glb("%s/%s.glb" % (self.out, self.name), self.bones, surfaces, self.grow)
        say("done:", {s["name"]: len(s["t"]) for s in surfaces}, "triangles")


interp = np.interp


class Print:
    """One kind of cloth. Gives color and raised height wherever it is asked."""

    def __init__(self, cloth, P, N, seed):
        self.c, self.seed, k = cloth, seed, cloth["kind"]
        self.spots = None
        self.curls = None
        self.laid = None if k != "scan" else cloth["swatch"].lay(P, N, cloth["gap"], seed)
        self.loops = [self.lay_loops(P, N, *layer, seed + 60 + i) for i, layer in enumerate(cloth.get("loops", ()))]
        if k in ("felt", "plain", "wool"): self.lay_curls(P, N, {"felt": 260, "plain": 60, "wool": 90}[k])
        if k == "floral": self.scatter(P, N, 0.0185)
        elif k == "felt" and cloth["dot"] is not None: self.scatter(P, N, 0.040)

    def lay_curls(self, P, N, dense, long=0.034, step=0.0011):
        """Loose wool pressed into the surface: single curled hairs. dense is meters of hair per square meter."""
        luck = np.random.default_rng(self.seed + 50); pool = luck.choice(len(P), min(len(P), 250000), replace=False); tree = cKDTree(P[pool])
        near = np.median(tree.query(P[pool[:4000]], k=2)[0][:, 1]); area = len(pool) * (near / 0.5) ** 2 * 0.80  # From how close random points lie.
        many, steps = max(int(area * dense / long), 8), int(long / step); i = luck.choice(len(P), many); p, n = P[i], N[i]; x, y, _ = frame(n)
        a = luck.uniform(0, 2 * np.pi, many); way = x * np.cos(a)[:, None] + y * np.sin(a)[:, None]; bend = luck.normal(0, 1, many) * 75; drift = luck.normal(0, 1, many) * 55; tone = luck.uniform(0.45, 1.0, many); pts, tones = [], []
        for k in range(steps):
            t = k / (steps - 1); pts.append(p); tones.append(tone * np.minimum(1, 6 * np.minimum(t, 1 - t) + 0.25))
            turn = (bend + drift * np.sin(t * 7 + a)) * step; n = N[pool[tree.query(p, workers=-1)[1]]]
            way = unit(way + np.cross(n, way) * turn[:, None]); way = unit(way - n * (way * n).sum(1, keepdims=True)); p = p + way * step
            if k % 4 == 3: q = P[pool[tree.query(p, workers=-1)[1]]]; p = p - n * ((p - q) * n).sum(1, keepdims=True)
        self.curls, self.tones = cKDTree(np.concatenate(pts)), np.concatenate(tones)

    def lay_loops(self, P, N, dense, tight, thick, seed, long=0.042, step=0.0007):
        """Springy hairs lying on top in loops and swirls. dense is meters of hair per square meter, tight the usual loop's radius."""
        luck = np.random.default_rng(seed); pool = luck.choice(len(P), min(len(P), 250000), replace=False); tree = cKDTree(P[pool])
        even = np.unique(np.floor(P[pool] / 0.005).astype(np.int64), axis=0, return_index=True)[1]; area = len(even) * 0.005 ** 2 * 0.67  # One point per small cube, so dense charts get no extra hair.
        many, steps = max(int(area * dense / long), 8), int(long / step); i = pool[luck.choice(even, many)]; p, n = P[i], N[i]; x, y, _ = frame(n)
        a = luck.uniform(0, 2 * np.pi, many); way = x * np.cos(a)[:, None] + y * np.sin(a)[:, None]
        bend, sway, beat, start = luck.normal(0, 0.38, many) / tight, luck.uniform(0.6, 1.5, many) / tight, luck.uniform(0.8, 2.6, many), luck.uniform(0, 6.283, many)
        tone = luck.beta(4.0, 2.0, many); end = luck.uniform(0.35, 1.0, many); pts, ways, tones = [], [], []
        for k in range(steps):
            t = k / (steps - 1); on = t < end; pts.append(p[on]); ways.append(way[on]); tones.append((tone * np.clip(8 * np.minimum(t, end - t) + 0.15, 0, 1))[on])
            turn = (bend + sway * np.sin(t * 6.283 * beat + start)) * step; at = pool[tree.query(p, workers=-1)[1]]; n = N[at]
            way = unit(way + np.cross(n, way) * turn[:, None]); way = unit(way - n * (way * n).sum(1, keepdims=True)); p = p + way * step
            if k % 4 == 3: p = p - n * ((p - P[at]) * n).sum(1, keepdims=True)
        return cKDTree(np.concatenate(pts)), np.concatenate(ways), np.concatenate(tones), thick

    def looped(self, P):
        """How much of a loop lies here, and how deep the shade beside it is, for each layer."""
        out = []
        for tree, ways, tones, thick in self.loops:
            best, shade = np.zeros(len(P)), np.zeros(len(P)); ds, js = tree.query(P, k=3, workers=-1, distance_upper_bound=thick * 4)
            for d, j in zip(ds.T, js.T):
                ok = j < len(tones); v = P[ok] - tree.data[j[ok]]; w = ways[j[ok]]; off = np.sqrt(np.maximum((v * v).sum(1) - (v * w).sum(1) ** 2, 0)) / thick
                best[ok] = np.maximum(best[ok], np.exp(-(off / 0.62) ** 2) * tones[j[ok]]); shade[ok] = np.maximum(shade[ok], np.exp(-((off - 1.5) / 0.9) ** 2) * tones[j[ok]])
            out.append((best, shade * (1 - best)))
        return out

    def scatter(self, P, N, gap):
        luck = np.random.default_rng(self.seed)
        pool = luck.choice(len(P), min(len(P), 60000), replace=False); tree = cKDTree(P[pool])
        left, pick = np.ones(len(pool), bool), []
        for k in range(len(pool)):
            if left[k]: pick.append(pool[k]); left[tree.query_ball_point(P[pool[k]], gap * luck.uniform(0.86, 1.25))] = False
        self.spots, self.sn = P[pick], N[pick]; m = len(pick); self.tree = cKDTree(self.spots)
        self.kind = np.ones(m, int); big = []
        for i in range(m):  # Big flowers keep apart. Sprigs and buds fill the gaps.
            if all(np.linalg.norm(self.spots[i] - self.spots[j]) > gap * 1.85 for j in big): big.append(i); self.kind[i] = 0
        self.kind[self.kind == 1] = luck.choice([1, 1, 2, 2, 3], (self.kind == 1).sum())
        self.spin, self.hue, self.big = luck.uniform(0, 6.28, m), luck.integers(0, 99, m), luck.uniform(0.88, 1.15, m)
        self.sx, self.sy, _ = frame(self.sn)

    def near(self, P, N, k):
        k = min(k, len(self.spots)); i = self.tree.query(P, k=k, workers=-1)[1].reshape(len(P), k)
        v = P[:, None] - self.spots[i]
        return i, (v * self.sx[i]).sum(2), (v * self.sy[i]).sum(2), (self.sn[i] * N[:, None]).sum(2)

    def strands(self, P):
        """Loose curled fibers felted into the surface: 0 to 1, and the shade beside them."""
        d, i = self.curls.query(P, workers=-1, distance_upper_bound=0.006); tone = np.append(self.tones, 0)[i]; d = np.minimum(d, 0.006)
        return np.exp(-(d / 0.00066) ** 2) * tone, np.exp(-((d - 0.0018) / 0.0010) ** 2) * tone

    def fluff(self, P):
        """Fine softer hairs under them, seen as a mottle."""
        warp = np.stack([noise(P, 42, 90 + a) for a in range(3)], 1) * 0.013
        one = np.exp(-(noise(P + warp, 78, 93) / 0.050) ** 2) * np.clip(0.55 + 1.5 * noise(P, 34, 94), 0, 1)
        two = np.exp(-(noise(P - warp * 1.3, 104, 95) / 0.062) ** 2) * np.clip(0.45 + 1.5 * noise(P, 38, 96), 0, 1)
        three = np.exp(-(noise(P + warp[:, ::-1] * 1.6, 88, 97) / 0.052) ** 2) * np.clip(0.4 + 1.5 * noise(P, 30, 98), 0, 1)
        return np.maximum(np.maximum(one, two), three * 0.8)

    def __call__(self, P, N, flat, only_height=False):
        c, k = self.c, self.c["kind"]; soft = 0.0011
        if k == "wood":
            return np.zeros(len(P)) if only_height else (np.tile(c["base"], (len(P), 1)), np.zeros(len(P)))
        if k == "scan":
            w = c["swatch"]
            h = 0.0011 * w(P, N, self.laid, True)
            loops = self.looped(P)
            for (curl, dip), high in zip(loops, (0.00025, 0.00060)): h = h + high * curl - 0.25 * high * dip
            if only_height: return h
            C = 1 + (w(P, N, self.laid) - 1) * c["mottle"]; C = c["base"] * np.clip(C, 0.05, 3) * (1 + 0.10 * fbm(P, 7, 40, 3))[:, None]
            if "warm" in c: C = C * mix(np.ones((len(P), 1)) * c["cool"], c["warm"], np.clip(0.5 + 1.1 * fbm(P, 24, 44, 3), 0, 1))
            self.curl = np.zeros(len(P))
            for (curl, dip), much in zip(loops, (0.60, 0.88)): C = mix(C * (1 - 0.34 * dip)[:, None], c["strand"] * (0.90 + 0.25 * noise(P, 22, 45))[:, None], curl * much); self.curl = np.maximum(self.curl, curl * (much > 0.5))
            return C, h
        cotton_ = k in ("floral", "gingham", "spotted", "stripes")
        h = (0.00020 * noise(P, 700, 70) + 0.00026 * noise(P, 330, 71) + 0.00032 * noise(P, 150, 72)) * (0.4 if cotton_ else 1.0)
        s = None
        if k in ("felt", "plain"): s, dip = self.strands(P); h += 0.00055 * s - 0.00012 * dip
        if k == "wool":
            s = np.abs(noise(P * A(1, 0.45, 1) + 0.004 * noise(P, 90, 65)[:, None], 220, 62)); s = np.clip(s * 2.2, 0, 1); web, dip = self.strands(P); h += 0.0005 * s + 0.0006 * web
        if k == "felt" and self.spots is not None:
            i, x, y, face = self.near(P, N, 3)
            d = np.where(face > 0.2, np.hypot(x, y * 1.15) - 0.0088 * self.big[i], 1).min(1) + noise(P, 260, 31) * 0.0011
            h += 0.0005 * edge(d, 0.0016)
        if only_height: return h
        one = np.ones((len(P), 1))
        if k == "felt":
            C = mix(one * c["base"], c["deep"], np.clip(0.45 + 0.60 * fbm(P, 30, 40, 4), 0, 1) * 0.75)
            C = C * (1 + 0.16 * noise(P, 420, 41) + 0.14 * noise(P, 900, 42))[:, None]
            C = mix(C, c["strand"], self.fluff(P) * 0.22); C = C * (1 - 0.20 * dip)[:, None]; C = mix(C, c["strand"], s * 0.46)
            if self.spots is not None: C = mix(C, c["dot"], edge(d, soft) * 0.95)
        elif k == "plain":
            C = mix(one * c["base"] * (1 + 0.14 * fbm(P, 60, 60, 4) + 0.08 * noise(P, 700, 61))[:, None], c["strand"], s * 0.40)
        elif k == "wool":
            C = one * c["base"] * (1 + 0.08 * fbm(P, 110, 60, 4) + 0.05 * noise(P, 800, 61))[:, None] * (0.90 + 0.14 * s)[:, None]; C = C * (1 - 0.10 * dip + 0.10 * web)[:, None]
        elif k == "gingham":
            u = lambda q: edge(np.abs(((q / c["size"]) % 1) - 0.5) - 0.25, 0.10)
            C = mix(one * c["ground"], c["check"], (u(flat[:, 0]) + u(flat[:, 1])) * 0.46)
        elif k == "stripes":
            C = mix(one * c["ground"], c["dot"], edge(np.abs((flat[:, c["along"]] / c["size"]) % 1 - 0.5) - 0.25, 0.05))
        elif k == "spotted":
            q = flat / c["size"]; q = q + np.stack([0.5 * (np.floor(q[:, 1]) % 2), q[:, 1] * 0], 1)
            C = mix(one * c["ground"], c["dot"], edge(np.linalg.norm(q % 1 - 0.5, axis=1) - 0.25, 0.08))
        else:
            C = one * c["ground"]; tint = np.array(c["tints"])
            i, x, y, face = self.near(P, N, 5)
            for n in range(i.shape[1] - 1, -1, -1):
                m = i[:, n]; X, Y = x[:, n] / self.big[m], y[:, n] / self.big[m]; ok = face[:, n] > 0.1
                r, a, sp = np.hypot(X, Y), np.arctan2(Y, X) + self.spin[m], self.spin[m]
                big, bud, leaf, dab = (self.kind[m] == q for q in range(4))
                for turn in (0.4, 2.6, 4.5):  # Leaves peek out from behind.
                    ca, sa = np.cos(turn - sp), np.sin(turn - sp); lx, ly = X - ca * 0.0115, Y - sa * 0.0115
                    C = mix(C, hexa("7cab4a"), edge(np.hypot(lx * ca + ly * sa, (ly * ca - lx * sa) * 2.0) - 0.0052, soft) * (big & ok))
                T = tint[self.hue[m] % len(tint)] * (1.10 - 0.45 * np.clip(1 - np.abs(np.cos(a * 4)), 0, 1) ** 3)[:, None]
                C = mix(C, T, edge(r - 0.0072 - 0.0036 * np.sqrt(np.abs(np.cos(a * 4))), soft) * (big & ok))
                C = mix(C, hexa("f7dc55"), edge(r - 0.0034, soft) * (big & ok))
                C = mix(C, tint[(self.hue[m] + 1) % len(tint)], edge(r - (0.0040 + 0.0020 * np.abs(np.cos(a * 2.5))), soft) * (bud & ok)); C = mix(C, hexa("f9e27a"), edge(r - 0.0016, soft) * (bud & ok))
                q, e = X * np.cos(sp) + Y * np.sin(sp), -X * np.sin(sp) + Y * np.cos(sp)
                for o in (-1, 1): C = mix(C, hexa("8dbb55"), edge(np.hypot(q * 0.75, e * 1.9 - o * 0.0052 + o * np.abs(q) * 0.5) - 0.0032, soft) * (leaf & ok))
                C = mix(C, tint[self.hue[m] % len(tint)], edge(r - 0.0024, soft) * (dab & ok))
        if cotton_: C = C * (0.97 + 0.05 * noise(P, 700, 51))[:, None]
        return C, h
