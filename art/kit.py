"""Builds a stuffed, sewn puppet: sculpts soft shapes, unwraps them, paints and
bakes the cloth, sews real thread on, skins it to bones and writes one .glb.

Everything is in the game's space: meters, Y up, the puppet faces -Z.
"""
import json, struct
import numpy as np
from numba import njit, prange
from scipy.spatial import cKDTree
from PIL import Image

F = np.float64


def unit(v):
    v = np.asarray(v, F)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


# ---------------------------------------------------------------- noise

@njit(cache=True)
def _hash(x, y, z, seed):
    h = (x * 374761393 + y * 668265263 + z * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / 16777215.0


@njit(parallel=True, cache=True)
def _noise(P, scale, seed):
    out = np.empty(len(P))
    for i in prange(len(P)):
        x, y, z = P[i, 0] * scale, P[i, 1] * scale, P[i, 2] * scale
        a, b, c = int(np.floor(x)), int(np.floor(y)), int(np.floor(z))
        u, v, w = x - a, y - b, z - c
        u, v, w = u * u * (3 - 2 * u), v * v * (3 - 2 * v), w * w * (3 - 2 * w)
        t = 0.0
        for k in range(8):
            dx, dy, dz = k & 1, (k >> 1) & 1, k >> 2
            t += (u if dx else 1 - u) * (v if dy else 1 - v) * (w if dz else 1 - w) * _hash(a + dx, b + dy, c + dz, seed)
        out[i] = t
    return out


def noise(P, scale, seed=0):
    """Smooth lumps from -1 to 1, about 1/scale meters wide."""
    return _noise(np.ascontiguousarray(P, F), float(scale), seed) * 2 - 1


def fbm(P, scale, seed=0, octaves=3):
    total, size = 0.0, 1.0
    for o in range(octaves):
        total = total + noise(P, scale * 2 ** o, seed + o * 17) * size
        size *= 0.5
    return total / (2 - 2 ** (1 - octaves))


class Swatch:
    """A scanned square of cloth, stamped over a shape in overlapping scraps so
    that it never repeats, stretches or shows an edge."""

    def __init__(self, path, wide):
        from scipy.ndimage import gaussian_filter
        img = np.asarray(Image.open(path).convert("RGB"), F) / 255; img = np.where(img <= 0.04045, img / 12.92, ((img + 0.055) / 1.055) ** 2.4)
        # Even out the light across the scan, then keep the color as a share of the average.
        soft = np.stack([gaussian_filter(img[..., k], 260, mode="wrap") for k in range(3)], -1); self.img = (img / soft).astype(np.float32)
        lum = self.img.mean(-1); self.high = (gaussian_filter(lum, 1.2, mode="wrap") - gaussian_filter(lum, 14, mode="wrap")).astype(np.float32)
        self.wide, self.n = wide, len(img)

    def lay(self, P, N, gap, seed):
        luck = np.random.default_rng(seed); pool = luck.choice(len(P), min(len(P), 80000), replace=False); tree = cKDTree(P[pool])
        left, pick = np.ones(len(pool), bool), []
        for k in range(len(pool)):
            if left[k]: pick.append(pool[k]); left[tree.query_ball_point(P[pool[k]], gap)] = False
        c, n = P[pick], N[pick]; x, y, _ = frame(n); a = luck.uniform(0, 6.283, len(pick))[:, None]
        return dict(tree=cKDTree(c), c=c, n=n, x=x * np.cos(a) + y * np.sin(a), y=y * np.cos(a) - x * np.sin(a), at=luck.uniform(0, 1, (len(pick), 2)), gap=gap)

    def read(self, u, v, img):
        u, v = (u % 1) * self.n, (v % 1) * self.n; a, b = u.astype(int), v.astype(int); f, g = u - a, v - b; n = self.n; c, d = (a + 1) % n, (b + 1) % n; a, b = a % n, b % n
        if img.ndim > 2: f, g = f[..., None], g[..., None]
        return (img[b, a] * (1 - f) + img[b, c] * f) * (1 - g) + (img[d, a] * (1 - f) + img[d, c] * f) * g

    def __call__(self, P, N, laid, height=False):
        k = min(4, len(laid["c"])); d, i = laid["tree"].query(P, k=k, workers=-1); d, i = d.reshape(len(P), k), i.reshape(len(P), k); v = P[:, None] - laid["c"][i]
        face = (laid["n"][i] * N[:, None]).sum(2); d = d / laid["gap"] + 0.9 * (1 - face)
        d = d + 0.16 * np.stack([noise(P + 3.1 * j, 70, 7) for j in range(k)], 1) * (np.arange(k) % 2 * 2 - 1)
        w = np.exp(-(d - d.min(1, keepdims=True)) / 0.035); w /= w.sum(1, keepdims=True)
        a, b = (v * laid["x"][i]).sum(2) / self.wide + laid["at"][i, 0], (v * laid["y"][i]).sum(2) / self.wide + laid["at"][i, 1]
        return (self.read(a, b, self.high) * w).sum(1) if height else (self.read(a, b, self.img) * w[..., None]).sum(1)


# ---------------------------------------------------------------- shapes

def spline(points, many=160):
    """Catmull-Rom through rows of numbers (position, radius, anything)."""
    p = np.asarray(points, F)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, len(points) - 1 - 1e-9, many)
    i = t.astype(int); f = (t - i)[:, None]
    a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    return 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f ** 2 + (3 * b - a - 3 * c + d) * f ** 3)


@njit(parallel=True, cache=True)
def _chain(P, C, R):
    d = np.empty(len(P)); s = np.empty(len(P))
    for i in prange(len(P)):
        best, at = 1e9, 0.0
        for k in range(len(C) - 1):
            ax, ay, az = C[k]
            bx, by, bz = C[k + 1, 0] - ax, C[k + 1, 1] - ay, C[k + 1, 2] - az
            px, py, pz = P[i, 0] - ax, P[i, 1] - ay, P[i, 2] - az
            f = (px * bx + py * by + pz * bz) / max(bx * bx + by * by + bz * bz, 1e-14)
            f = min(max(f, 0.0), 1.0)
            e = np.sqrt((px - f * bx) ** 2 + (py - f * by) ** 2 + (pz - f * bz) ** 2) - (R[k] + f * (R[k + 1] - R[k]))
            if e < best:
                best, at = e, k + f
        d[i], s[i] = best, at
    return d, s


class Chain:
    """A stuffed tube along a curve. rows: x, y, z, radius. flat squeezes x."""

    def __init__(self, rows, flat=1.0, many=160, belly=None):
        rows = spline(rows, many)
        self.flat = flat
        self.c, self.r = rows[:, :3], rows[:, 3]
        self.q = np.array([1 / flat, 1, 1])
        step = np.linalg.norm(np.diff(self.c, axis=0), axis=1)
        self.length = np.concatenate([[0], np.cumsum(step)])
        self.t = unit(np.gradient(self.c, axis=0))
        side = np.array([1.0, 0, 0]) if belly is None else belly
        self.b = unit(np.cross(side, self.t))   # toward the belly, or the front
        self.x = unit(np.cross(self.t, self.b))

    def __call__(self, P):
        return _chain(np.ascontiguousarray(P * self.q), self.c * self.q, self.r)[0] * min(self.flat, 1.0)

    def where(self, P):
        """Meters along the tube, and the turn around it: 0 is the belly side."""
        s = _chain(np.ascontiguousarray(P * self.q), self.c * self.q, self.r)[1]
        i = np.clip(s.astype(int), 0, len(self.c) - 2); f = s - i
        mix = lambda a: a[i] + (a[i + 1] - a[i]) * (f[:, None] if a.ndim > 1 else f)
        v = P - mix(self.c)
        return mix(self.length), np.arctan2((v * mix(self.x)).sum(1), (v * mix(self.b)).sum(1))

    def ray(self, along, angle):
        """Points on the axis, and directions out of it, for sewing lines."""
        s = np.interp(along, self.length, np.arange(len(self.c)))
        g = lambda a: np.stack([np.interp(s, np.arange(len(a)), a[:, k]) for k in range(3)], 1)
        return g(self.c), unit(g(self.b) * np.cos(angle)[:, None] + g(self.x) * np.sin(angle)[:, None])


def ball(center, radii):
    c, r = np.asarray(center, F), np.broadcast_to(np.asarray(radii, F), 3)
    def f(P):
        q = (P - c) / r
        k = np.linalg.norm(q, axis=1)
        g = np.linalg.norm(q / r, axis=1)
        return k * (k - 1) / np.maximum(g, 1e-9)
    return f


def turned(f, basis, at):
    """Moves a shape built around the origin. Basis columns are its axes."""
    b, at = np.asarray(basis, F), np.asarray(at, F)
    return lambda P: f((P - at) @ b)


def ring(center, normal, radius, tube):
    c, n = np.asarray(center, F), unit(normal)
    def f(P):
        v = P - c; h = v @ n
        return np.hypot(np.linalg.norm(v - h[:, None] * n, axis=1) - radius, h) - tube
    return f


def disc(center, normal, radius, thick):
    """A stuffed round pad."""
    c, n = np.asarray(center, F), unit(normal)
    def f(P):
        v = P - c; h = v @ n
        q = np.stack([np.linalg.norm(v - h[:, None] * n, axis=1) - (radius - thick), np.abs(h)], 1)
        return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - thick
    return f


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


def frame(n, up=(0, 1, 0)):
    """An orthonormal basis with Z along n."""
    n = unit(n)
    x = np.cross(np.broadcast_to(np.asarray(up, F), n.shape), n)
    weak = np.linalg.norm(x, axis=-1, keepdims=True) < 1e-3
    x = unit(np.where(weak, np.cross(np.broadcast_to([1.0, 0.2, 0], n.shape), n), x))
    return x, np.cross(n, x), n


# ---------------------------------------------------------------- meshes

def gradient(f, P, e=0.0008):
    g = np.empty_like(P)
    for a in range(3):
        o = np.zeros(3); o[a] = e
        g[:, a] = (f(P + o) - f(P - o)) / (2 * e)
    return g


def settle(f, P, steps=4):
    """Slides points onto the surface."""
    for _ in range(steps):
        g = gradient(f, P)
        P = P - (f(P) / np.maximum((g * g).sum(1), 0.05))[:, None].clip(-0.01, 0.01) * g
    return P


def sculpt(f, low, high, voxel, triangles, focus=None):
    """Turns a shape into a clean, light mesh. focus: a place, a reach and how
    much finer the mesh is there, such as a face."""
    from skimage.measure import marching_cubes
    import fast_simplification
    low, high = np.asarray(low, F), np.asarray(high, F)
    n = np.ceil((high - low) / voxel).astype(int) + 1
    axes = [low[a] + np.arange(n[a]) * voxel for a in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    d = np.concatenate([f(part) for part in np.array_split(grid, max(1, len(grid) // 2000000))])
    if not d.min() < 0 < d.max(): raise ValueError(f"nothing to sculpt from {low} to {high}: {d.min():.4f} to {d.max():.4f}")
    v, t, _, _ = marching_cubes(d.reshape(n), 0.0, spacing=(voxel,) * 3)
    v = settle(f, v + low, 2)
    if len(t) > triangles:
        if focus:  # Swell that place first, so that its folds count for more.
            c, reach, gain = np.asarray(focus[0], F), focus[1], focus[2]; far = np.linspace(0, 8 * reach, 4000)
            swollen = np.concatenate([[0], np.cumsum((1 + (gain - 1) * np.exp(-(far[1:] / reach) ** 4)) * np.diff(far))])
            r = np.linalg.norm(v - c, axis=1); v = c + (v - c) * (np.interp(r, far, swollen) / np.maximum(r, 1e-9))[:, None]
        v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=triangles, agg=3)
        if focus:
            v = v.astype(F); r = np.linalg.norm(v - c, axis=1); v = c + (v - c) * (np.interp(r, swollen, far) / np.maximum(r, 1e-9))[:, None]
        v = settle(f, v.astype(F), 3)
    t = t.astype(np.int64)
    n = unit(gradient(f, v))
    face = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if (face * n[t].mean(1)).sum(1).mean() < 0:
        t = t[:, ::-1]
    return v, n, t


def mesh_normals(v, t):
    n = np.zeros_like(v)
    face = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    for k in range(3):
        np.add.at(n, t[:, k], face)
    return unit(n)


def lathe(profile, around=28):
    """Spins [radius, height] pairs around Z, from the center outward."""
    a = np.linspace(0, 2 * np.pi, around, endpoint=False)
    v = np.concatenate([np.stack([r * np.cos(a), r * np.sin(a), np.full(around, h)], 1) for r, h in profile])
    t = []
    for i in range(len(profile) - 1):
        for j in range(around):
            k = (j + 1) % around
            p, q, r, s = i * around + j, i * around + k, (i + 1) * around + j, (i + 1) * around + k
            t += [[p, r, q], [q, r, s]]
    return v, np.array(t)


def skin_weights(P, bones, softness):
    """bones: (index, start, end). Blends by how much nearer one bone is."""
    d = np.empty((len(P), len(bones)))
    for i, (_, a, b) in enumerate(bones):
        a, b = np.asarray(a, F), np.asarray(b, F)
        f = np.clip(((P - a) @ (b - a)) / max((b - a) @ (b - a), 1e-12), 0, 1)
        d[:, i] = np.linalg.norm(P - a - f[:, None] * (b - a), axis=1)
    w = np.exp(-(d - d.min(1, keepdims=True)) / softness)
    return pack_weights(w, np.array([b[0] for b in bones]))


def pack_weights(w, ids):
    k = min(4, w.shape[1])
    top = np.argsort(-w, axis=1)[:, :k]
    ww = np.take_along_axis(w, top, 1)
    ww[ww < 0.02] = 0
    ww /= ww.sum(1, keepdims=True)
    J, W = np.zeros((len(w), 4), np.uint16), np.zeros((len(w), 4), np.float32)
    J[:, :k], W[:, :k] = ids[top], ww
    J[W == 0] = 0
    return J, W


# ---------------------------------------------------------------- thread

def lay(f, start, way, far=0.4, many=60):
    """Drops points onto the outermost surface, from inside, along a direction."""
    t = np.linspace(0, far, many)
    inside = np.stack([f(start + way * d) for d in t], 1) < 0
    # The first time it leaves the shape.
    out = np.argmax(~inside, axis=1)
    lo, hi = t[np.maximum(out - 1, 0)], t[out]
    for _ in range(18):
        mid = (lo + hi) / 2
        inn = f(start + way * mid[:, None]) < 0
        lo, hi = np.where(inn, mid, lo), np.where(inn, hi, mid)
    return start + way * hi[:, None]


def resample(line, gap, closed=False):
    if closed:
        line = np.vstack([line, line[:1]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    many = max(2, int(round(s[-1] / gap)) + (0 if closed else 1))
    at = np.linspace(0, s[-1], many, endpoint=not closed)
    out = np.stack([np.interp(at, s, line[:, k]) for k in range(3)], 1)
    ahead = np.stack([np.interp((at + gap * 0.3) % s[-1] if closed else np.minimum(at + gap * 0.3, s[-1]), s, line[:, k]) for k in range(3)], 1)
    behind = np.stack([np.interp((at - gap * 0.3) % s[-1] if closed else np.maximum(at - gap * 0.3, 0), s, line[:, k]) for k in range(3)], 1)
    return out, unit(ahead - behind)


class Thread:
    """Collects stitches: short bent sausages that dive into the cloth."""

    def __init__(self, seed=5):
        self.v, self.n, self.t, self.c, self.key, self.count = [], [], [], [], [], 0
        self.luck = np.random.default_rng(seed)
        self.ends = []

    def sew(self, f, line, key, gap=0.02, length=0.022, thick=0.0026, slant=0.18, color=(0.80, 0.68, 0.42), closed=False, lift=0.55, steps=5, around=6):
        at, along = resample(line, gap, closed)
        n = unit(gradient(f, at))
        luck = self.luck
        across = unit(np.cross(n, along))
        tilt = slant + luck.normal(0, 0.10, len(at))
        way = unit(across * np.cos(tilt)[:, None] + along * np.sin(tilt)[:, None])
        size = length * luck.uniform(0.86, 1.14, len(at)) / 2
        fat = thick * luck.uniform(0.9, 1.12, len(at))
        s = np.linspace(-1, 1, steps)
        for i in range(len(at)):
            p = at[i] + way[i] * (s * size[i])[:, None]
            p = settle(f, p, 2)
            m0 = unit(gradient(f, p).mean(0)); chord = p[0] + (p[-1] - p[0]) * ((s + 1) / 2)[:, None]
            p = chord + m0 * (max(((p - chord) @ m0).max(), 0) * (1 - s * s))[:, None]  # One clean arch.
            m = np.tile(m0, (steps, 1))
            up = np.where(np.abs(s) > 0.99, -0.9, lift + 0.35 * (1 - s * s))
            p = p + m * (up * fat[i])[:, None]
            tan = unit(np.gradient(p, axis=0))
            side = unit(np.cross(m, tan)); top = np.cross(tan, side)
            a = np.linspace(0, 2 * np.pi, around, endpoint=False)
            girth = fat[i] * np.where(np.abs(s) > 0.99, 0.72, 1.0)
            dirs = side[:, None] * np.cos(a)[None, :, None] + top[:, None] * np.sin(a)[None, :, None]
            base = self.count
            self.v.append((p[:, None] + dirs * girth[:, None, None]).reshape(-1, 3))
            self.n.append(dirs.reshape(-1, 3))
            tone = np.asarray(color) * luck.uniform(0.90, 1.05)
            self.c.append(np.broadcast_to(tone, (steps * around, 3)))
            for r in range(steps - 1):
                for j in range(around):
                    k = (j + 1) % around
                    q = base + r * around
                    self.t += [[q + j, q + k, q + around + j], [q + k, q + around + k, q + around + j]]
            self.count += steps * around
            self.key += [key] * (steps * around)
        self.ends.append(np.concatenate([at + way * size[:, None], at - way * size[:, None]]))
        return at

    def mesh(self):
        return np.concatenate(self.v), np.concatenate(self.n), np.array(self.t), np.concatenate(self.c), self.key


# ---------------------------------------------------------------- baking

def tangents(v, n, uv, t):
    e1, e2 = v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]
    d1, d2 = uv[t[:, 1]] - uv[t[:, 0]], uv[t[:, 2]] - uv[t[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]
    det = np.where(np.abs(det) < 1e-14, 1e-14, det)[:, None]
    T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / det
    B = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / det
    vt, vb = np.zeros_like(v), np.zeros_like(v)
    area = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True)
    for k in range(3):
        np.add.at(vt, t[:, k], unit(T) * area); np.add.at(vb, t[:, k], unit(B) * area)
    vt = unit(vt - n * (vt * n).sum(1, keepdims=True))
    w = np.where((np.cross(n, vt) * vb).sum(1) < 0, -1.0, 1.0)
    return vt, w


@njit(cache=True)
def _raster(uv, t, size, tri, bary):
    for f in range(len(t)):
        x0, y0 = uv[t[f, 0]] * size - 0.5
        x1, y1 = uv[t[f, 1]] * size - 0.5
        x2, y2 = uv[t[f, 2]] * size - 0.5
        det = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(det) < 1e-12:
            continue
        for y in range(max(0, int(min(y0, y1, y2)) - 1), min(size - 1, int(max(y0, y1, y2)) + 2) + 1):
            for x in range(max(0, int(min(x0, x1, x2)) - 1), min(size - 1, int(max(x0, x1, x2)) + 2) + 1):
                b1 = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / det
                b2 = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / det
                b0 = 1 - b1 - b2
                e = -0.02
                if b0 >= e and b1 >= e and b2 >= e:
                    tri[y, x] = f
                    bary[y, x, 0], bary[y, x, 1], bary[y, x, 2] = b0, b1, b2


def rasterize(uv, t, size):
    tri, bary = np.full((size, size), -1, np.int64), np.zeros((size, size, 3))
    _raster(uv.astype(F), t, size, tri, bary)
    return tri, bary


def unwrap(v, n, t, size, padding=6):
    """Lays the cloth flat. A big curved chart can come out stretched on one side, which smears the wool there,
    so cut it into more pieces until every place gets a fair share of the picture."""
    import xatlas
    for cost in (6.0, 4.0, 2.5, 1.6):
        atlas = xatlas.Atlas()
        atlas.add_mesh(v.astype(np.float32), t.astype(np.uint32), n.astype(np.float32))
        chart = xatlas.ChartOptions(); chart.max_iterations = 4; chart.normal_deviation_weight = 1.2; chart.max_cost = cost
        pack = xatlas.PackOptions(); pack.resolution = size; pack.padding = padding; pack.bilinear = True; pack.rotate_charts = True
        atlas.generate(chart, pack)
        keep, t2, uv = atlas[0]
        a, b = v[t][:, 1:] - v[t][:, :1], uv[t2][:, 1:] - uv[t2][:, :1]
        area = np.linalg.norm(np.cross(a[:, 0], a[:, 1]), axis=1); flat = np.abs(b[:, 0, 0] * b[:, 1, 1] - b[:, 0, 1] * b[:, 1, 0]); share = np.sqrt(flat / np.maximum(area, 1e-12)); share /= np.median(share)
        smeared = area[share < 0.5].sum() / area.sum()
        print("  charts", atlas.chart_count, "use", round(atlas.utilization, 2), atlas.width, atlas.height, "atlases", atlas.atlas_count, "smeared", round(smeared, 4))
        if smeared < 0.002: break
    return keep.astype(np.int64), t2.astype(np.int64), uv.astype(F)


def shade(P, N, v, t, rays=48, far=0.09, seed=3):
    """How open each point is: 1 in the open, 0 in a deep crease."""
    import trimesh
    from trimesh.ray.ray_pyembree import RayMeshIntersector
    hit = RayMeshIntersector(trimesh.Trimesh(v, t, process=False))
    luck = np.random.default_rng(seed)
    x, y, z = frame(N)
    total = np.zeros(len(P))
    for _ in range(rays):
        u, a = luck.random(len(P)), luck.random(len(P)) * 2 * np.pi
        r = np.sqrt(u)
        way = x * (r * np.cos(a))[:, None] + y * (r * np.sin(a))[:, None] + z * np.sqrt(1 - u)[:, None]
        start = P + N * 0.0012
        # Only near things darken the cloth.
        far_hit = hit.intersects_first(start, way)
        near = far_hit >= 0
        if near.any():
            tri = v[t[far_hit[near]]]
            nn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
            d = ((tri[:, 0] - start[near]) * nn).sum(1) / np.where(np.abs(q := (way[near] * nn).sum(1)) < 1e-15, 1e-15, q)
            total[near] += np.clip(1 - np.abs(d) / far, 0, 1)
    return 1 - total / rays


def spill(img, mask, steps=10):
    """Bleeds the edges outward so mipmaps don't pick up the background."""
    from scipy.ndimage import distance_transform_edt
    idx = distance_transform_edt(~mask, return_distances=False, return_indices=True)
    return img[idx[0], idx[1]]


def save(path, rgb, srgb=False):
    rgb = np.clip(rgb, 0, 1)
    if srgb:
        rgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * rgb ** (1 / 2.4) - 0.055)
    Image.fromarray((rgb * 255 + 0.5).astype(np.uint8)).save(path, optimize=True)


def hexa(text):
    c = np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


# ---------------------------------------------------------------- glb

def write_glb(path, bones, surfaces, grow=1.0):
    """bones: [name, parent index, place]. surfaces: dicts of arrays."""
    blob, views, accs = bytearray(), [], []

    def put(a, kind, target=None, bounds=False):
        a = np.ascontiguousarray(a)
        while len(blob) % 4:
            blob.append(0)
        view = {"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes}
        if target:
            view["target"] = target
        views.append(view); blob.extend(a.tobytes())
        code = {np.dtype("f4"): 5126, np.dtype("u2"): 5123, np.dtype("u4"): 5125}[a.dtype]
        acc = {"bufferView": len(views) - 1, "componentType": code, "count": len(a) if kind != "SCALAR" else a.size, "type": kind}
        if bounds:
            acc["min"], acc["max"] = a.min(0).tolist(), a.max(0).tolist()
        accs.append(acc)
        return len(accs) - 1

    bones = [(n, p, np.asarray(at) * grow) for n, p, at in bones]
    meshes, mats = {}, []  # Surfaces with a "mesh" name get their own mesh, for morphs.
    for s in surfaces:
        at = {"POSITION": put((s["v"] * grow).astype("f4"), "VEC3", 34962, True), "NORMAL": put(s["n"].astype("f4"), "VEC3", 34962),
              "JOINTS_0": put(s["j"].astype("u2"), "VEC4", 34962), "WEIGHTS_0": put(s["w"].astype("f4"), "VEC4", 34962)}
        if "tan" in s: at["TANGENT"] = put(s["tan"].astype("f4"), "VEC4", 34962)
        if "uv" in s: at["TEXCOORD_0"] = put(s["uv"].astype("f4"), "VEC2", 34962)
        if "uv2" in s: at["TEXCOORD_1"] = put(s["uv2"].astype("f4"), "VEC2", 34962)
        if "c" in s: at["COLOR_0"] = put(s["c"].astype("f4"), "VEC4", 34962)
        prim = {"attributes": at, "indices": put(s["t"].astype("u4").ravel(), "SCALAR", 34963), "material": len(mats)}
        if "morphs" in s: prim["targets"] = [{"POSITION": put((d * grow).astype("f4"), "VEC3", 34962, True), "NORMAL": put(m.astype("f4"), "VEC3", 34962)} for d, m in s["morphs"].values()]
        mesh = meshes.setdefault(s.get("mesh", "Body"), {"name": s.get("mesh", "Body"), "primitives": []}); mesh["primitives"].append(prim)
        if "morphs" in s: mesh["extras"] = {"targetNames": list(s["morphs"])}; mesh["weights"] = [0.0] * len(s["morphs"])
        mats.append({"name": s["name"], "doubleSided": bool(s.get("both"))})
    nodes = []
    for name, parent, place in bones:
        nodes.append({"name": name, "translation": (np.asarray(place) - (np.asarray(bones[parent][2]) if parent >= 0 else 0)).tolist()})
    for i, (_, parent, _) in enumerate(bones):
        if parent >= 0:
            nodes[parent].setdefault("children", []).append(i)
    inverse = np.tile(np.eye(4, dtype="f4"), (len(bones), 1, 1))
    for i, b in enumerate(bones):
        inverse[i, 3, :3] = -np.asarray(b[2])
    skin = {"joints": list(range(len(bones))), "inverseBindMatrices": put(inverse.reshape(-1, 16), "MAT4")}
    first = len(nodes); nodes += [{"name": name, "mesh": i, "skin": 0} for i, name in enumerate(meshes)]
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [i for i, b in enumerate(bones) if b[1] < 0] + list(range(first, len(nodes)))}], "nodes": nodes,
           "meshes": list(meshes.values()), "materials": mats, "skins": [skin], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4); blob.extend(b"\0" * (-len(blob) % 4))
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)))
        f.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
