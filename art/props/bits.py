"""Smaller things that many props are sewn from."""
from sewing import *

MILK, GOLD, ROSE, WINE, JADE, MINT, HONEY, DARK, LEAF, PEA = "fff2cd", "f2aa2c", "d63a5e", "89234b", "168780", "78d3ba", "d58040", "47243a", "4f8a5c", "93b968"
OAK = "8a4a2e"
RING = np.linspace(0, 2 * np.pi, 120, endpoint=False)


def ring(r, y, rz=None): return np.stack([np.cos(RING) * r, 0 * RING + y, np.sin(RING) * (r if rz is None else rz)], 1).astype(F)
def inward(): return -np.stack([np.cos(RING), 0 * RING, np.sin(RING)], 1).astype(F)


def solid(w, f, place, half, dye, tris=1500, voxel=0.006, lumps=0.0016, basis=None):
    """A part around a place. half: how far it reaches each way."""
    c, h = A(*place), np.broadcast_to(A(half).ravel(), 3) * 1.08 + 0.008; return w.part(at(f, c, basis), c - h, c + h, dye, tris, voxel, lumps)


def leg(w, x, z, h, r, dye):
    """A turned wooden foot with a bead and a taper."""
    f = at(turned([(0, r * 0.62), (h * 0.08, r * 0.72), (h * 0.45, r * 0.98), (h * 0.55, r * 0.80), (h * 0.66, r * 1.22), (h * 0.78, r * 0.95), (h, r * 1.1)], 0.008), (x, 0, z)); w.part(f, (x - r * 1.5, -0.005, z - r * 1.5), (x + r * 1.5, h + 0.005, z + r * 1.5), dye, 260, 0.005, 0.0)


def face_line(w, part, points, place, way=(0, 0, 1), up=(0, 1, 0), turned_=0.0):
    """A flat line laid onto a part from in front."""
    B = aim(way, up) @ turn(z=turned_); return w.drop(part.f, A(*place) + np.c_[points, np.zeros(len(points))].astype(F) @ B.T, -B[:, 2])


def flower(w, place, way, r, dye, heart, petals=6, up=(0, 1, 0), turned_=0.0, tris=520, thread="fff2cd", button=True):
    """Stuffed petals around a button, each with one long stitch. place is on the cloth."""
    B = aim(way, up) @ turn(z=turned_); c = A(*place); a = np.arange(petals) * 2 * np.pi / petals; wide = 1.55 / petals
    def f(P):
        q = (P - c) @ B; best = np.full(len(P), 9.0, F)
        for t in a:
            u, v = q[:, 0] * np.cos(t) + q[:, 1] * np.sin(t), -q[:, 0] * np.sin(t) + q[:, 1] * np.cos(t); best = smin(best, egg(0.43 * r, wide * r, 0.17 * r)(np.stack([u - 0.57 * r, v, q[:, 2] - 0.05 * r], 1).astype(F)), 0.05 * r)
        return best
    reach = np.abs(B) @ A(r, r, r * 0.25) + 0.004; p = w.part(f, c - reach, c + reach, dye, tris, r / 22, 0.0008)
    for t in a:
        d = B[:, 0] * np.cos(t) + B[:, 1] * np.sin(t); line = A(*[c + d * r * k + B[:, 2] * r * (0.05 + z) for k, z in ((0.44, 0.10), (0.50, 0.185), (0.64, 0.195), (0.76, 0.17), (0.82, 0.08))]); w.cord(line, 0.030 * r + 0.0006, w.dye(thread, THREAD), B[:, 2], 5)
    if button: w.button(c + B[:, 2] * r * 0.15, way, 0.25 * r, heart)
    else: solid(w, egg(0.27 * r, 0.27 * r, 0.17 * r), c + B[:, 2] * r * 0.13, 0.28 * r, heart, 160, r / 22, 0.0, B)
    return p


def star_patch(w, under, place, way, r, dye, up=(0, 1, 0), turned_=0.0, **more):
    s = star(r, 5, 0.50); s = np.concatenate([s[i] * (1 - t) + s[(i + 1) % 10] * t for i in range(10) for t in np.linspace(0, 1, 6, endpoint=False)[:, None, None]]); s = np.convolve(np.r_[s[-2:, 0], s[:, 0], s[:2, 0]], np.ones(5) / 5, "valid"), np.convolve(np.r_[s[-2:, 1], s[:, 1], s[:2, 1]], np.ones(5) / 5, "valid")
    return w.patch(under, np.stack(s, 1).astype(F), place, way, dye, turned_=turned_, up=up, **{**dict(thick=0.010, tris=320, gap=0.026, length=0.024), **more})


def arch(r, h, n=26):
    """A doorway shape standing on y = 0."""
    a = np.linspace(0, np.pi, n); return np.concatenate([A((r, 0.0)), np.stack([np.cos(a) * r, h + np.sin(a) * r], 1).astype(F), A((-r, 0.0))])


def dense(points, gap=0.012, closed=True):
    p = np.asarray(points, F); return resample(np.c_[p, np.zeros(len(p))], gap, closed)[:, :2]


def tassel(w, place, long, r, dye, tie, strands=7):
    """Yarn hanging from a knot."""
    c = A(*place); solid(w, egg(r * 0.72, r * 0.8, r * 0.72), c - A(0, r * 0.5, 0), r, tie, 90, r / 7, 0.0)
    for i in range(strands):
        t = 2 * np.pi * i / strands; d = A(np.cos(t), 0, np.sin(t)); w.cord(spline([c - A(0, r * 0.7, 0) + d * r * 0.3, c - A(0, r + long * 0.35, 0) + d * r * 0.75, c - A(0, long * w.luck.uniform(0.93, 1.05), 0) + d * r], 6), r * 0.36, dye, d, 5, open_=A(0.6, 0.8, 0.9, 1, 1, 1))


def rod(w, a, b, r, dye, tris=160, top=None):
    """A straight stick between two places."""
    a, b = A(*a), A(*b); top = r if top is None else top; w.part(tube([(*a, r), (*(a + (b - a) / 3), r + (top - r) / 3), (*(a + (b - a) * 2 / 3), r + (top - r) * 2 / 3), (*b, top)], 4), np.minimum(a, b) - max(r, top) - 0.006, np.maximum(a, b) + max(r, top) + 0.006, dye, tris, max(0.0035, r / 6), 0.0)
