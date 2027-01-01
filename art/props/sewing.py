"""Makes one stuffed prop in Blender: shapes are described as distances, meshed
fine, thinned out, and the fine one's folds and shade are baked onto the thin one.

Everything is in the game's space: meters, Y up. A prop has one mesh per moving
piece and one small texture: red and green are its folds, blue is how open it is.
The curls, prints and dyes are added by shaders/plush.gdshader, so a prop can be
dyed any color. UV2.x says which of its dyes each place has.
"""
import json, os, struct, sys, time
import bpy, openvdb
import numpy as np

F = np.float32
A = lambda *v: np.array(v, F)
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "models", "props")
# What a dye is made of. The numbers are the same ones the shader uses.
CURLY, CHECKED, THREAD, WOOD, POLISHED, GLOW, SHORT, SATIN = range(8)


def unit(v):
    v = np.asarray(v, F)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def turn(x=0, y=0, z=0):
    """Degrees around each axis, as columns."""
    x, y, z = np.radians([x, y, z]); c, s = np.cos, np.sin
    X = np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]]); Y = np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]); Z = np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]])
    return (Y @ X @ Z).astype(F)


def aim(way, up=(0, 1, 0)):
    """Columns with Z along way."""
    z = unit(A(*way)); x = np.cross(A(*up), z); x = unit(x if np.linalg.norm(x) > 1e-3 else np.cross(A(1, 0, 0.1), z)); return np.stack([x, np.cross(z, x), z], 1)


# ---------------------------------------------------------------- shapes

def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25
def smax(a, b, k): return -smin(-a, -b, k)
def join(k, *fs):
    def f(P):
        d = fs[0](P)
        for g in fs[1:]: d = smin(d, g(P), k)
        return d
    return f
def at(f, place, basis=None):
    place = A(*place); return (lambda P: f(P - place)) if basis is None else (lambda P: f((P - place) @ basis))
def egg(rx, ry, rz):
    r = A(rx, ry, rz)
    def f(P):
        q = P / r; k = np.linalg.norm(q, axis=1); return k * (k - 1) / np.maximum(np.linalg.norm(q / r, axis=1), 1e-6)
    return f
def block(w, h, d, r, puff=0.0):
    """A box with soft edges. puff fills out its faces like stuffing does."""
    b = A(w, h, d) / 2
    def f(P):
        fill = 0
        if puff:
            q = np.abs(P / b); g = np.clip(1 - q * q, 0, 1); k = q.argmax(1); fill = puff * np.sqrt(g[np.arange(len(P)), (k + 1) % 3] * g[np.arange(len(P)), (k + 2) % 3])
        v = np.abs(P) - (b - r); return np.linalg.norm(np.maximum(v, 0), axis=1) + np.minimum(v.max(1), 0) - r - fill
    return f
def pillow(w, h, d, power=3.2):
    """Stuffed cloth, thin at the seam around its middle and pointed at the corners."""
    def f(P):
        x, z = np.abs(P[:, 0]) / (w / 2), np.abs(P[:, 2]) / (d / 2); e = (x ** 5 + z ** 5 + 1e-9) ** (1 / 5); tall = h / 2 * np.maximum(1 - np.clip(e, 0, 1) ** power, 0) ** 0.55
        return np.maximum((np.abs(P[:, 1]) - tall - 0.006) * 0.62, (e - 1) * min(w, d) / 2 - 0.006)
    return f
def drum(r, h, soft, top=None):
    """Round and upright, with soft rims. top: another radius up there."""
    top = r if top is None else top
    def f(P):
        y = P[:, 1]; k = np.clip(y / h + 0.5, 0, 1); q0 = np.hypot(P[:, 0], P[:, 2]) - (r + (top - r) * k - soft); q1 = np.abs(y) - (h / 2 - soft)
        return np.hypot(np.maximum(q0, 0), np.maximum(q1, 0)) + np.minimum(np.maximum(q0, q1), 0) - soft
    return f
def turned(rows, soft=0.0):
    """Spun on a lathe: (height, radius) from the bottom up."""
    y, r = np.array(rows, F).T; u = np.linspace(y[0], y[-1], 400); from_ = np.interp(u, y, r); k = np.exp(-np.linspace(-2, 2, 15) ** 2); from_ = np.convolve(np.pad(from_, 7, mode="edge"), k / k.sum(), "valid")
    def f(P): q = np.hypot(P[:, 0], P[:, 2]) - np.interp(P[:, 1], u, from_); return smax(q * 0.85, np.maximum(y[0] - P[:, 1], P[:, 1] - y[-1]), max(soft, 0.004))
    return f
def hoop(radius, thick):
    return lambda P: np.hypot(np.hypot(P[:, 0], P[:, 2]) - radius, P[:, 1]) - thick
def spline(rows, many=60):
    p = np.asarray(rows, F); p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); t = np.linspace(0, len(rows) - 1 - 1e-5, many); i = t.astype(int); f = (t - i)[:, None].astype(F); a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    return 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3)
def tube(rows, many=24):
    """A stuffed tube along (x, y, z, radius) rows."""
    c = spline(rows, many)
    def f(P):
        best = np.full(len(P), 9.0, F)
        for a, b in zip(c[:-1], c[1:]):
            s = b[:3] - a[:3]; k = np.clip((P - a[:3]) @ s / max(s @ s, 1e-9), 0, 1); best = np.minimum(best, np.linalg.norm(P - a[:3] - k[:, None] * s, axis=1) - (a[3] + k * (b[3] - a[3])))
        return best
    return f
def outline(points):
    """Signed distance to a flat closed shape."""
    o = np.asarray(points, F); n = np.roll(o, -1, 0)
    def f(q):
        d, inside = np.full(len(q), 9.0, F), np.zeros(len(q), bool)
        for a, b in zip(o, n):
            s = b - a; k = np.clip((q - a) @ s / max(s @ s, 1e-9), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - k[:, None] * s, axis=1))
            inside ^= ((a[1] > q[:, 1]) != (b[1] > q[:, 1])) & (q[:, 0] < s[0] * (q[:, 1] - a[1]) / (s[1] if s[1] else 1e-9) + a[0])
        return np.where(inside, -d, d)
    return f
def slab(points, thick, rim, puff=0.0):
    """Cut from a flat shape in XY and stuffed along Z."""
    flat = outline(points)
    def f(P):
        d = flat(P[:, :2]); h = np.abs(P[:, 2]) - thick / 2 - puff * (1 - np.exp(np.minimum(d, 0) / 0.07)); return smax(d, h, rim * 2)
    return f
def strap(points, width, thick, taper=None):
    """A ribbon that runs along a line in XY and is wide along Z. taper: its share of the width along the way."""
    c = spline(points, 40); share = np.ones(40) if taper is None else np.interp(np.linspace(0, 1, 40), np.linspace(0, 1, len(taper)), taper)
    def f(P):
        best, wide = np.full(len(P), 9.0, F), np.zeros(len(P), F)
        for i in range(39):
            a, s = c[i], c[i + 1] - c[i]; k = np.clip((P[:, :2] - a) @ s / max(s @ s, 1e-9), 0, 1); d = np.linalg.norm(P[:, :2] - a - k[:, None] * s, axis=1); near = d < best
            best = np.where(near, d, best); wide = np.where(near, share[i] + k * (share[i + 1] - share[i]), wide)
        return smax(best - thick / 2, np.abs(P[:, 2]) - width / 2 * wide, thick)
    return f
def ring_of(f, n, radius=1.0, wave=0.0):
    """An outline drawn as distance from the middle by angle."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); r = f(a); return np.stack([np.cos(a) * r, np.sin(a) * r], 1).astype(F)
def round_rect(w, h, n=40, power=5): return ring_of(lambda a: (np.abs(np.cos(a) / (w / 2)) ** power + np.abs(np.sin(a) / (h / 2)) ** power) ** (-1 / power), n)
def oval(w, h, n=32): return round_rect(w, h, n, 2)
def blossom(r, petals=5, deep=0.20, n=60): return ring_of(lambda a: r * (1 - deep + deep * np.abs(np.cos(a * petals / 2)) ** 0.6 * 1.3), n)
def star(r, n=5, inner=0.52):
    a = np.arange(2 * n) * np.pi / n + np.pi / 2; k = np.where(np.arange(2 * n) % 2, r * inner, r); return np.stack([np.cos(a) * k, np.sin(a) * k], 1).astype(F)


_table = np.random.default_rng(4).random((32, 32, 32)).astype(F) * 2 - 1
def noise(P, scale, seed=0):
    q = P * scale + seed * 7.31; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); out = 0
    for k in range(8):
        a, b, c = k & 1, (k >> 1) & 1, k >> 2; out = out + _table[(i[:, 0] + a) % 32, (i[:, 1] + b) % 32, (i[:, 2] + c) % 32] * (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if c else 1 - f[:, 2])
    return out


def gradient(f, P, e=0.0015):
    return np.stack([f(P + o) - f(P - o) for o in np.eye(3, dtype=F) * e], 1) / (2 * e)
def settle(f, P, steps=3):
    for _ in range(steps):
        g = gradient(f, P); P = P - (f(P) / np.maximum((g * g).sum(1), 0.1)).clip(-0.02, 0.02)[:, None] * g
    return P
def nearest(P, Q):
    """How far each of P is from any of Q."""
    out = np.empty(len(P), F); qq = (Q * Q).sum(1)
    for k in range(0, len(P), 20000):
        p = P[k:k + 20000]; out[k:k + 20000] = np.sqrt(np.maximum(((p * p).sum(1)[:, None] + qq - 2 * p @ Q.T).min(1), 0))
    return out


def resample(line, gap, closed):
    line = np.asarray(line, F)
    if closed: line = np.vstack([line, line[:1]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); many = max(2, int(round(s[-1] / gap)) + (not closed)); u = np.linspace(0, s[-1], many, endpoint=not closed)
    return np.stack([np.interp(u, s, line[:, k]) for k in range(3)], 1).astype(F)


# ---------------------------------------------------------------- the prop

class Part:
    def __init__(self, f, low, high, dye, tris, voxel, lumps, joint):
        self.f, self.low, self.high, self.dye, self.tris, self.voxel, self.lumps, self.joint = f, A(*low), A(*high), dye, tris, voxel, lumps, joint
        self.lines, self.ends, self.copies, self.dimples = [], [], None, []


class Prop:
    def __init__(self, name, size=1024):
        self.name, self.size, self.began = name, size, time.time()
        self.parts, self.dyes, self.cords, self.joints, self.joint = [], [], [], {"": A(0, 0, 0)}, ""
        self.luck = np.random.default_rng(7)

    def say(self, *a): print("%5.0fs %s" % (time.time() - self.began, self.name), *a, flush=True)

    def dye(self, color, kind=CURLY):
        """color: six digits, or a, b, dark or pale from the four colorways."""
        if [color, kind] not in self.dyes: self.dyes.append([color, kind])
        return self.dyes.index([color, kind])

    def piece(self, name, pivot):
        """Parts made from here on belong to a piece that moves."""
        self.joint = name; self.joints[name] = A(*pivot)

    def part(self, f, low, high, dye, tris=1500, voxel=0.006, lumps=0.0016):
        p = Part(f, low, high, dye, tris, voxel, lumps, self.joint); self.parts.append(p); return p

    def patch(self, under, points, place, way, dye, turned_=0.0, thick=0.008, tris=300, sew=True, voxel=0.004, style="whip", up=(0, 1, 0), **more):
        """A scrap laid over another part's surface. place: in front of it, way: what it faces."""
        B = aim(way, up) @ turn(z=turned_); c = A(*place); flat = outline(points); g = under if callable(under) else under.f
        land = self.drop(g, c[None], -B[:, 2])[0]
        def f(P):
            q = (P - c) @ B; d = g(P); return smax(smax(d - thick, -d - 0.006, 0.004), np.maximum(flat(q[:, :2]), np.abs((P - land) @ B[:, 2]) - 0.09), thick * 1.3)
        line = self.drop(g, c + np.c_[points, np.zeros(len(points))].astype(F) @ B.T, -B[:, 2]); pad = 0.02
        p = self.part(f, line.min(0) - pad, line.max(0) + pad, dye, tris, voxel, 0.0008)
        if sew:
            inner = self.drop(g, c + np.c_[points * (1 - 0.007 / np.abs(points).max()), np.zeros(len(points))].astype(F) @ B.T, -B[:, 2])
            self.sew(p, inner, True, style, over=under if not callable(under) else None, **{**dict(gap=0.022, length=0.021, thick=0.0026), **more})
        return p

    def drop(self, f, start, way, far=0.5):
        """Moves points along a direction until they land on a shape."""
        P = np.atleast_2d(np.array(start, F)); way = np.broadcast_to(A(*way) if np.ndim(way) == 1 else way, P.shape)
        for _ in range(90): P = P + way * np.clip(f(P), -0.02, 0.04)[:, None] * 0.8
        return P

    def around(self, f, center, normal, low=0.0, high=360.0, many=120, from_=(0, 1, 0)):
        """Where a flat cut through a shape meets its surface. Angles turn from from_."""
        n = unit(A(*normal)); x = A(*from_); x = unit(x - n * (x @ n)); y = np.cross(n, x); a = np.radians(np.linspace(low, high, many, endpoint=high - low < 359.9)); way = (np.cos(a)[:, None] * x + np.sin(a)[:, None] * y).astype(F)
        t = np.linspace(0, 1.6, 320, dtype=F); c = A(*center); inside = np.stack([f(c + way * k) < 0 for k in t], 1); out = len(t) - 1 - np.argmax(inside[:, ::-1], 1); lo, hi = t[out], t[np.minimum(out + 1, 319)]
        for _ in range(14): mid = (lo + hi) / 2; k = f(c + way * mid[:, None]) < 0; lo, hi = np.where(k, mid, lo), np.where(k, hi, mid)
        return c + way * lo[:, None]

    def sew(self, part, line, closed=False, style="whip", gap=0.030, length=0.034, thick=0.0042, color="f6e6bd", slant=0.16, dent=0.0042, puff=0.0030, over=None, kind=THREAD):
        """Bent sausages of yarn that dive into the cloth. whip crosses the line, run follows it."""
        f = part.f; spot = resample(line, gap, closed); spot = settle(f, spot); luck = self.luck; n = unit(gradient(f, spot)); m = len(spot)
        ahead = np.roll(spot, -1, 0) - np.roll(spot, 1, 0) if closed else np.gradient(spot, axis=0); along = unit(ahead - n * (ahead * n).sum(1, keepdims=True)); across = np.cross(n, along)
        a = (slant if style == "whip" else np.pi / 2) + luck.normal(0, 0.09 if style == "whip" else 0.05, m); way = across * np.cos(a)[:, None] + along * np.sin(a)[:, None]; way = way.astype(F); long = (length * luck.uniform(0.88, 1.12, m) / 2).astype(F); fat = (thick * luck.uniform(0.9, 1.12, m)).astype(F)
        rows = []; s = np.array([-1, -0.62, 0, 0.62, 1], F)
        for k in s: rows.append(settle(f, spot + way * (k * long)[:, None], 2) + n * ((-0.9 if abs(k) == 1 else 0.55 + 0.45 * (1 - k * k)) * fat)[:, None])
        path = np.stack(rows, 1); dye = self.dye(color, kind)
        for i in range(m): self.cord(path[i], fat[i] * A(0.75, 1, 1.06, 1, 0.75), dye, n[i], 5, part.joint, 0.55 + 0.45 * np.array([0.3, 0.9, 1, 0.9, 0.3]))
        for p in (part, over) if over else (part,):
            p.lines.append((resample(line, 0.004, closed), dent, puff)); p.ends.append(np.concatenate([spot + way * long[:, None], spot - way * long[:, None]]))
        return spot

    def cord(self, line, girth, dye, up=(0, 1, 0), around=6, joint=None, open_=1.0, cap=False):
        """Yarn along a line. UV runs around it and along it in meters, for the twist."""
        line = np.asarray(line, F); n = len(line); tan = unit(np.gradient(line, axis=0)); side = np.cross(np.broadcast_to(A(*up), tan.shape), tan); weak = np.linalg.norm(side, axis=1) < 1e-3; side[weak] = np.cross(tan[weak], A(0.3, 0.2, 1)); side = unit(side)
        for i in range(1, n): side[i] = unit(side[i - 1] - tan[i] * (side[i - 1] @ tan[i]))
        top = np.cross(tan, side); a = np.linspace(0, 2 * np.pi, around + 1); dirs = side[:, None] * np.cos(a)[None, :, None] + top[:, None] * np.sin(a)[None, :, None]
        v = line[:, None] + dirs * np.broadcast_to(np.asarray(girth, F), n)[:, None, None]; s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); w = around + 1
        t = [[i * w + j, i * w + j + 1, (i + 1) * w + j] for i in range(n - 1) for j in range(around)] + [[i * w + j + 1, (i + 1) * w + j + 1, (i + 1) * w + j] for i in range(n - 1) for j in range(around)]
        v, dirs = v.reshape(-1, 3), dirs.reshape(-1, 3)
        if np.cross(v[t[0][1]] - v[t[0][0]], v[t[0][2]] - v[t[0][0]]) @ dirs[t[0][0]] < 0: t = [k[::-1] for k in t]
        uv = np.stack([np.tile(np.linspace(0, 1, w), n), np.repeat(s, w)], 1); shade = np.repeat(np.broadcast_to(np.asarray(open_, F), n), w)
        self.cords.append(dict(v=v.astype(F), n=dirs.astype(F), t=np.array(t), uv=uv.astype(F), dye=dye, open=shade, joint=self.joint if joint is None else joint))

    def button(self, place, way, r, dye, yarn="8a2b4a"):
        """A real button with a rolled rim, two holes' worth of crossed yarn, sitting in a dimple."""
        B = aim(way); c = A(*place); q = lambda P: (P - c) @ B
        def f(P):
            v = q(P); R = np.hypot(v[:, 0], v[:, 1]); z = v[:, 2]; face = r * (0.20 + 0.16 * np.exp(-((R / r - 0.80) / 0.13) ** 2)); d = smax(R - r, np.abs(z) - face, r * 0.20)
            for x, y in ((1, 1), (1, -1), (-1, 1), (-1, -1)): d = smax(d, r * 0.13 - np.hypot(v[:, 0] - x * r * 0.24, v[:, 1] - y * r * 0.24), r * 0.08)
            return d
        reach = np.abs(B) @ A(r, r, r * 0.4) * 1.15 + 0.004
        p = self.part(f, c - reach, c + reach, dye, 420, max(r / 20, 0.0016), 0.0)
        for s in (-1, 1):
            u = np.linspace(-1, 1, 5); path = c + (np.stack([u * r * 0.25, s * u * r * 0.25, r * (0.10 + 0.20 * (1 - u ** 4) + (0.05 if s > 0 else 0))], 1).astype(F)) @ B.T; self.cord(path, r * 0.085, self.dye(yarn, THREAD), B[:, 2], 5)
        return p

    # ------------------------------------------------ making it
    def mesh(self, p):
        n = np.ceil((p.high - p.low) / p.voxel).astype(int) + 1; axes = [p.low[k] + np.arange(n[k], dtype=F) * p.voxel for k in range(3)]; d = np.empty(n, F); rest = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2); step = max(1, 400000 // len(rest))
        for i in range(0, n[0], step):
            xs = axes[0][i:i + step]; P = np.concatenate([np.repeat(xs, len(rest))[:, None], np.tile(rest, (len(xs), 1))], 1); d[i:i + step] = p.f(P).reshape(len(xs), n[1], n[2])
        assert (d < 0).any(), "nothing inside part %d" % self.parts.index(p)
        for side in (d[0], d[-1], d[:, 0], d[:, -1], d[:, :, 0], d[:, :, -1]): np.maximum(side, 0.5 * p.voxel, out=side)  # Closed where a shape leaves its box.
        grid = openvdb.FloatGrid(1.0); grid.copyFromArray(np.clip(d / p.voxel, -6, 6)); v, q = grid.convertToQuads(0.0); v = v.astype(F) * p.voxel + p.low; t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]).astype(np.int64)
        v = settle(p.f, v, 1)
        vol = (v[t[:, 0]] * np.cross(v[t[:, 1]], v[t[:, 2]])).sum()
        if vol < 0: t = t[:, ::-1]
        g = unit(gradient(p.f, v)); h = p.lumps * (noise(v, 11, 1) * 1.3 + noise(v, 27, 2) * 0.6)
        if p.lines:
            for line, dent, puff in p.lines: k = nearest(v, line); h += -dent * np.exp(-(k / 0.0055) ** 2) + puff * np.exp(-((k - 0.019) / 0.013) ** 2)
            k = nearest(v, np.concatenate(p.ends)); h -= 0.0024 * np.exp(-(k / 0.0060) ** 2)
        return v + g * h[:, None], t

    def to_blender(self, name, v, t):
        me = bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set("co", np.asarray(v, F).ravel()); me.loops.add(len(t) * 3); me.loops.foreach_set("vertex_index", np.asarray(t, np.int32).ravel()); me.polygons.add(len(t)); me.polygons.foreach_set("loop_start", np.arange(0, len(t) * 3, 3, dtype=np.int32)); me.update(); me.validate(); me.shade_smooth()
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o

    def finish(self):
        bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; high, low = [], []
        for i, p in enumerate(self.parts):
            v, t = self.mesh(p); h = self.to_blender("high%d" % i, v, t); high.append(h); l = self.to_blender("low%d" % i, v, t); l.modifiers.new("thin", "DECIMATE").ratio = min(1, p.tris / max(len(t), 1))
            me = bpy.data.meshes.new_from_object(l.evaluated_get(bpy.context.evaluated_depsgraph_get())); l.modifiers.clear(); l.data = me; me.shade_smooth(); at_ = me.attributes.new("part", "INT", "FACE"); at_.data.foreach_set("value", np.full(len(me.polygons), i, np.int32)); low.append(l)
        self.say("shaped", sum(len(h.data.polygons) for h in high), "to", sum(len(l.data.polygons) for l in low))
        bpy.ops.object.select_all(action="DESELECT")
        for l in low: l.select_set(True)
        bpy.context.view_layer.objects.active = low[0]
        if len(low) > 1: bpy.ops.object.join()
        low = bpy.context.view_layer.objects.active; low.data.uv_layers.new(name="UVMap")
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=np.radians(62), island_margin=0.006, area_weight=0.3); bpy.ops.object.mode_set(mode="OBJECT")
        # Yarn shades the cloth beneath it, but isn't in the picture itself.
        yarn = None
        if self.cords:
            o = np.cumsum([0] + [len(c["v"]) for c in self.cords]); yarn = self.to_blender("yarn", np.concatenate([c["v"] for c in self.cords]), np.concatenate([c["t"] + k for c, k in zip(self.cords, o)]))
        sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 48; sc.world = bpy.data.worlds.new("w"); sc.world.light_settings.distance = 0.16; sc.render.bake.margin = 10
        img = bpy.data.images.new("bake", self.size, self.size, float_buffer=True); img.colorspace_settings.name = "Non-Color"; mat = bpy.data.materials.new("m"); mat.use_nodes = True; node = mat.node_tree.nodes.new("ShaderNodeTexImage"); node.image = img; mat.node_tree.nodes.active = node; low.data.materials.clear(); low.data.materials.append(mat)
        low.visible_shadow = low.visible_diffuse = low.visible_glossy = low.visible_transmission = False
        bpy.ops.object.select_all(action="DESELECT")
        for h in high: h.select_set(True)
        low.select_set(True); bpy.context.view_layer.objects.active = low; pics = []
        for kind in ("NORMAL", "AO"):
            bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=0.006, max_ray_distance=0.016, margin=10, use_clear=True); a = np.empty(self.size ** 2 * 4, F); img.pixels.foreach_get(a); pics.append(a.reshape(self.size, self.size, 4).copy())
        pic = pics[0]; pic[:, :, 2] = pics[1][:, :, 0]; pic[:, :, 3] = 1; empty = pics[0][:, :, :2].sum(2) < 0.02; pic[empty] = (0.5, 0.5, 1, 1)
        os.makedirs(OUT, exist_ok=True); out = bpy.data.images.new("out", self.size, self.size, alpha=False); out.colorspace_settings.name = "Non-Color"; out.pixels.foreach_set(pic.ravel()); out.filepath_raw = "%s/%s.png" % (OUT, self.name); out.file_format = "PNG"; out.save()
        if not os.path.exists(out.filepath_raw + ".import"): open(out.filepath_raw + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=true\ncompress/normal_map=2\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
        self.say("baked"); self.write(low)

    def write(self, low):
        me = low.data; me.calc_loop_triangles(); me.calc_tangents(uvmap="UVMap"); nl = len(me.loops)
        def get(src, key, n, kind=F): a = np.empty(len(src) * n, kind); src.foreach_get(key, a); return a.reshape(-1, n) if n > 1 else a
        vi = get(me.loops, "vertex_index", 1, np.int32); co = get(me.vertices, "co", 3)[vi]; no = get(me.loops, "normal", 3); ta = np.c_[get(me.loops, "tangent", 3), get(me.loops, "bitangent_sign", 1)]; uv = get(me.uv_layers[0].data, "uv", 2).copy(); uv[:, 1] = 1 - uv[:, 1]
        tri = get(me.loop_triangles, "loops", 3, np.int32); owner = get(me.attributes["part"].data, "value", 1, np.int32)[get(me.loop_triangles, "polygon_index", 1, np.int32)]; sets = {k: [] for k in self.joints}
        for i, p in enumerate(self.parts):
            t = tri[owner == i]; rows = np.c_[co, no, ta, uv].astype(F)[t.ravel()]; u, back = np.unique(rows.round(5), axis=0, return_inverse=True); t = back.reshape(-1, 3)
            for B, place, dye, big in p.copies or [(np.eye(3, dtype=F), A(0, 0, 0), p.dye, 1.0)]:
                sets[p.joint].append(dict(v=u[:, :3] @ B.T * big + place, n=u[:, 3:6] @ B.T, tan=np.c_[u[:, 6:9] @ B.T, u[:, 9]], uv=u[:, 10:12], t=t, uv2=np.tile(A(dye, 1), (len(u), 1)), c=np.ones((len(u), 4), F)))
        for c in self.cords:
            m = len(c["v"]); col = np.ones((m, 4), F); col[:, :3] = np.broadcast_to(c["open"], m)[:, None]
            sets[c["joint"]].append(dict(v=c["v"], n=c["n"], tan=np.tile(A(1, 0, 0, 1), (m, 1)), uv=c["uv"], t=c["t"], uv2=np.tile(A(c["dye"], 0), (m, 1)), c=col))
        blob, views, accs = bytearray(), [], []
        def put(a, kind, target, bounds=False):
            a = np.ascontiguousarray(a); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target)); blob.extend(a.tobytes()); acc = dict(bufferView=len(views) - 1, componentType=5126 if a.dtype == F else 5125, count=len(a) if kind != "SCALAR" else a.size, type=kind)
            if bounds: acc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
            accs.append(acc); return len(accs) - 1
        meshes, nodes, total = [], [], 0
        for name, pivot in self.joints.items():
            s = sets[name]
            if not s: continue
            o = np.cumsum([0] + [len(k["v"]) for k in s]); cat = lambda key: np.concatenate([k[key] for k in s]).astype(F); t = np.concatenate([k["t"] + b for k, b in zip(s, o)]).astype(np.uint32); total += len(t)
            at_ = dict(POSITION=put(cat("v") - pivot, "VEC3", 34962, True), NORMAL=put(unit(cat("n")), "VEC3", 34962), TANGENT=put(cat("tan"), "VEC4", 34962), TEXCOORD_0=put(cat("uv"), "VEC2", 34962), TEXCOORD_1=put(cat("uv2"), "VEC2", 34962), COLOR_0=put(cat("c"), "VEC4", 34962))
            nodes.append(dict(name=name or "whole", mesh=len(meshes), translation=pivot.tolist())); meshes.append(dict(name=name or "whole", primitives=[dict(attributes=at_, indices=put(t.ravel(), "SCALAR", 34963), material=0)]))
        doc = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, materials=[dict(name="plush")], accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(blob))]); text = json.dumps(doc).encode(); text += b" " * (-len(text) % 4)
        with open("%s/%s.glb" % (OUT, self.name), "wb") as file: file.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
        path = OUT + "/dyes.json"; book = json.load(open(path)) if os.path.exists(path) else {}; book[self.name] = self.dyes; json.dump(dict(sorted(book.items())), open(path, "w"), indent="\t"); self.say("done,", total, "triangles")
