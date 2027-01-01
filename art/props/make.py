"""The props themselves. Run one or more by name:
blender -b --python-exit-code 1 -P art/props/make.py -- armchair vacuum"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sewing import *

MILK, GOLD, ROSE, WINE, JADE, MINT, HONEY, DARK, LEAF, PEA = "fff2cd", "f2aa2c", "d63a5e", "89234b", "168780", "78d3ba", "d58040", "47243a", "4f8a5c", "93b968"
OAK = "8a4a2e"
PROPS = {}
def prop(f): PROPS[f.__name__.strip("_")] = f; return f


def leg(w, x, z, h, r, dye):
    """A turned wooden foot with a bead and a taper."""
    f = at(turned([(0, r * 0.62), (h * 0.08, r * 0.72), (h * 0.45, r * 0.98), (h * 0.55, r * 0.80), (h * 0.66, r * 1.22), (h * 0.78, r * 0.95), (h, r * 1.1)], 0.008), (x, 0, z)); w.part(f, (x - r * 1.5, -0.005, z - r * 1.5), (x + r * 1.5, h + 0.005, z + r * 1.5), dye, 260, 0.005, 0.0)


@prop
def armchair(w):
    rose, wine, coral, wood = w.dye(ROSE), w.dye(WINE), w.dye("ef6f6c"), w.dye(OAK, WOOD)
    for x in (-0.33, 0.33):
        for z in (-0.29, 0.30): leg(w, x, z, 0.15, 0.040, wood)
    base = w.part(at(block(0.70, 0.20, 0.70, 0.05, 0.010), (0, 0.205, 0.0)), (-0.5, 0.07, -0.42), (0.5, 0.35, 0.44), wine, 1500)
    w.sew(base, w.around(base.f, (0, 0.145, 0.01), (0, 1, 0), from_=(0, 0, 1)), True, "run", gap=0.054, length=0.038, thick=0.0056)
    # The back is a loaf with rounded shoulders, leaning away.
    tilt = turn(x=-10); shape = np.concatenate([A((-0.40, -0.30), (-0.415, 0.0)), A(*[(-0.415 + 0.20 * (1 - np.cos(a)), 0.16 + 0.19 * np.sin(a)) for a in np.linspace(0, np.pi / 2, 9)]), A((0, 0.385)), A(*[(0.415 - 0.20 * (1 - np.cos(a)), 0.16 + 0.19 * np.sin(a)) for a in np.linspace(np.pi / 2, 0, 9)]), A((0.415, 0.0), (0.40, -0.30))])
    back_ = at(slab(shape, 0.13, 0.035, 0.040), (0, 0.555, -0.265), tilt); dent = [(x, y) for x, y in ((-0.17, 0.12), (0.0, 0.17), (0.17, 0.12), (-0.09, 0.0), (0.09, 0.0))]
    spots = [A(0, 0.555, -0.265) + tilt @ A(x, y, 0.10) for x, y in dent]
    def back_f(P):
        d = back_(P)
        for c in spots: d = d + 0.030 * np.exp(-((P - c) ** 2).sum(1) / 0.045 ** 2)
        return d
    back = w.part(back_f, (-0.47, 0.20, -0.47), (0.47, 0.98, -0.06), rose, 3600)
    for face in (1, -1):
        inner = shape * 0.955 + A(0, 0.004); line = A(0, 0.555, -0.265) + np.c_[inner, np.full(len(inner), 0.3 * face)].astype(F) @ tilt.T; line = w.drop(back_f, line, -face * tilt[:, 2]); w.sew(back, line[1:-1], False, gap=0.041, length=0.052, thick=0.0066)
    for c in spots: n = tilt[:, 2]; p = w.drop(back_f, (c + n * 0.3)[None], -n)[0]; w.button(p + n * 0.006, n, 0.027, w.dye(GOLD, POLISHED))
    # Arms roll forward over the front, each closed with a round face.
    for s in (-1, 1):
        x = 0.375 * s; roll = lambda P, x=x: smax(np.hypot((P[:, 0] - x) / 1.0, P[:, 1] - 0.505) - 0.108, np.abs(P[:, 2] - 0.045) - 0.345, 0.05); wall = at(block(0.155, 0.40, 0.66, 0.045, 0.008), (x, 0.315, 0.035)); arm_f = join(0.05, roll, wall)
        arm = w.part(arm_f, (x - 0.14, 0.09, -0.33), (x + 0.14, 0.64, 0.42), rose, 2600)
        face = np.concatenate([A(*[(0.096 * np.cos(a), 0.190 + 0.096 * np.sin(a)) for a in np.linspace(-0.62, np.pi + 0.62, 26)]), A((-0.064, 0.06), (-0.064, -0.18), (0.064, -0.18), (0.064, 0.06))])
        pad = w.patch(arm, face, (x, 0.315, 0.60), (0, 0, 1), coral, thick=0.012, tris=520, sew=False)
        w.sew(pad, w.drop(pad.f, np.c_[face * 0.90 + A(0, 0.006) + A(x, 0.315), np.full(len(face), 0.6)].astype(F), (0, 0, -1)), True, gap=0.036, length=0.042, thick=0.0058, over=arm)
        top = A(*[(x + 0.05 * s, 0.9, z) for z in np.linspace(-0.20, 0.33, 24)]); w.sew(arm, w.drop(arm_f, top, (0, -1, 0)), False, "run", gap=0.054, length=0.038, thick=0.0056)
    # A fat cushion with a corded edge. Things stand on it, so its top is nearly flat.
    seat_f = at(block(0.575, 0.150, 0.60, 0.062, 0.010), (0, 0.350, 0.085)); seat = w.part(seat_f, (-0.33, 0.25, -0.26), (0.33, 0.45, 0.43), coral, 1700)
    w.sew(seat, w.around(seat_f, (0, 0.395, 0.085), (0, 1, 0), from_=(0, 0, 1)), True, gap=0.041, length=0.044, thick=0.0062)
    w.patch(back, round_rect(0.165, 0.15), A(0, 0.555, -0.265) + tilt @ A(-0.265, 0.215, 0.3), tilt[:, 2], w.dye("f0a24e"), turned_=9, tris=360, style="whip", gap=0.030, length=0.032, thick=0.0046)
    w.patch(base, round_rect(0.17, 0.12), (0.13, 0.20, 0.6), (0, 0, 1), w.dye(MINT, CHECKED), turned_=-7, tris=260, gap=0.029, length=0.030, thick=0.0044)


def eye(w, c, way, r, lid, cup, look=(0.0, 0.0), droop=0.25, slope=0.0):
    """A glossy ball in a felt cup, with a sleepy felt lid."""
    B = aim(way); c = A(*c); w.part(at(egg(r, r, r * 0.86), c, B), c - r * 1.1, c + r * 1.1, w.dye("fffaf0", POLISHED), 420, r / 16, 0.0)
    p = c + B @ A(look[0] * r, look[1] * r, r * 0.66); w.part(at(egg(r * 0.44, r * 0.47, r * 0.24), p, B), p - r * 0.55, p + r * 0.55, w.dye("20151f", POLISHED), 180, r / 24, 0.0)
    g = p + B @ A(-r * 0.15, r * 0.17, r * 0.22); w.part(at(egg(r * 0.11, r * 0.11, r * 0.05), g, B), g - r * 0.16, g + r * 0.16, w.dye("fffaf0", POLISHED), 60, r / 50, 0.0)
    def hood(P):
        q = (P - c) @ B; d = np.linalg.norm(q / A(1, 1, 0.9), axis=1) - r * 1.13; return smax(smax(d, -(d + r * 0.17), r * 0.1), (droop * r - q[:, 1]) * 0.9 + q[:, 2] * 0.22 - slope * q[:, 0], r * 0.14)
    w.part(hood, c - r * 1.4, c + r * 1.4, lid, 420, r / 16, 0.0008)
    def rim(P): q = (P - c) @ B; return np.hypot(np.hypot(q[:, 0], q[:, 1]) - r * 0.98, q[:, 2] + r * 0.20) - r * 0.17
    w.part(rim, c - r * 1.4, c + r * 1.4, cup, 460, r / 14, 0.0008)


def bow(w, c, way, size, dye, knot, tails=True, twist=0.0):
    """Two stuffed loops, two tails and a knot with a crease. It faces along way."""
    B = aim(way) @ turn(z=twist); c = A(*c); k = size
    loop = A((0.03, 0.0), (0.30, 0.24), (0.66, 0.33), (0.93, 0.17), (0.95, -0.05), (0.70, -0.19), (0.34, -0.12), (0.03, -0.02)) * k
    for s in (-1, 1):
        f = strap(loop * A(s, 1), 0.54 * k, 0.085 * k, (0.36, 0.66, 0.95, 1.0, 1.0, 0.95, 0.66, 0.34)); low, high = np.minimum(loop * A(s, 1), 0).min(0) - 0.09 * k, np.maximum(loop * A(s, 1), 0).max(0) + 0.09 * k; box = A(*[B @ A(x, y, z) + c for x in (low[0], high[0]) for y in (low[1], high[1]) for z in (-0.31 * k, 0.31 * k)])
        p = w.part(at(f, c, B), box.min(0), box.max(0), dye, 900, 0.026 * k, 0.0010)
        for e in (0.205, -0.205):
            line = c + np.c_[spline(loop[1:7] * A(s, 1) * 1.02, 40), np.full(40, e * k)].astype(F) @ B.T; w.sew(p, settle(p.f, line, 4), False, "run", gap=0.125 * k, length=0.085 * k, thick=0.014 * k, dent=0.002, puff=0.0008)
        if tails:
            t = A((0.02, -0.04), (0.16, -0.30), (0.34, -0.60), (0.38, -0.92)) * k * A(s, 1); flat = np.concatenate([A((0.05, 0), (0.16, -0.30), (0.20, -0.62), (0.22, -0.94), (0.37, -0.82), (0.53, -0.90)), A((0.44, -0.56), (0.33, -0.26), (0.12, 0.02))]) * k * A(s, 1)
            g = at(slab(flat, 0.045 * k, 0.012 * k), c + B @ A(0, 0, -0.05 * k), B @ turn(x=-8)); box = A(*[B @ A(x, y, z) + c for x in (0, 0.58 * k * s) for y in (-1.02 * k, 0.08 * k) for z in (-0.16 * k, 0.16 * k)]); w.part(g, box.min(0) - 0.01, box.max(0) + 0.01, dye, 360, 0.018 * k, 0.0012)
    def knot_(P): q = (P - c) @ B; return egg(0.15 * k, 0.18 * k, 0.20 * k)(q) + 0.012 * k * np.exp(-((q[:, 0] - 0.05 * k) / (0.018 * k)) ** 2) + 0.010 * k * np.exp(-((q[:, 0] + 0.045 * k) / (0.018 * k)) ** 2)
    w.part(knot_, c - 0.24 * k, c + 0.24 * k, knot, 420, 0.014 * k, 0.0008)


@prop
def vacuum(w):
    """A small round animal with a long nose, more or less. It looks along -Z."""
    rose, milk, wine, mint, jade, dark = w.dye(ROSE), w.dye(MILK), w.dye(WINE), w.dye(MINT), w.dye(JADE), w.dye("5a3550")
    body_f = lambda P: smin(egg(0.232, 0.200, 0.285)(P - A(0, 0.245, 0)), egg(0.19, 0.155, 0.17)(P - A(0, 0.285, -0.13)), 0.09); body = w.part(body_f, (-0.27, 0.02, -0.36), (0.27, 0.49, 0.32), rose, 3800, 0.005)
    tummy = lambda P: smax(smax(body_f(P) - 0.006, -body_f(P) - 0.006, 0.004), P[:, 1] - 0.175 - 0.02 * np.cos(P[:, 2] * 9), 0.006); belly = w.part(tummy, (-0.27, 0.02, -0.36), (0.27, 0.22, 0.32), milk, 1100, 0.005)
    a = np.linspace(0, 2 * np.pi, 140, endpoint=False); ring = np.stack([np.cos(a) * 0.5, 0.175 + 0.02 * np.cos(np.sin(a) * 0.27 * 9), np.sin(a) * 0.5], 1).astype(F); w.sew(body, w.drop(body_f, ring, -np.stack([np.cos(a), 0 * a, np.sin(a)], 1).astype(F)), True, gap=0.031, length=0.040, thick=0.0044, over=belly)
    w.sew(body, w.around(body_f, (0, 0.25, 0), (1, 0, 0), -62, 78, from_=(0, 1, 0))[::-1], False, "whip", gap=0.031, length=0.034, color=WINE)
    for s in (-1, 1):
        eye(w, (0.098 * s, 0.385, -0.205), (0.16 * s, 0.10, -1), 0.074, rose, wine, (0.14 * s, 0.03), 0.74 + 0.05 * s, -0.17 * s)
        w.patch(body, oval(0.085, 0.060), (0.175 * s, 0.275, -0.6), (0.35 * s, 0, -1), w.dye("ff9979"), sew=False, thick=0.005, tris=140)
        # Floppy ears, mint inside.
        E = aim((0.75 * s, 0.12, -0.50)) @ turn(z=-26 * s); c = A(0.212 * s, 0.335, 0.0); drop_ = A((0.0, 0.055), (0.045, 0.05), (0.075, 0.0), (0.082, -0.065), (0.055, -0.125), (0.0, -0.150), (-0.055, -0.125), (-0.078, -0.065), (-0.068, 0.0), (-0.045, 0.05)); shape = spline(np.vstack([drop_, drop_[:1]]), 48)[:-1]
        f = lambda P, c=c, E=E: slab(shape, 0.016, 0.007, 0.006)(((P - c) @ E) + np.c_[0 * P[:, 0], 0 * P[:, 0], 1.6 * ((P - c) @ E)[:, 0] ** 2]); ear = w.part(f, c - 0.18, c + 0.18, rose, 700, 0.005)
        w.patch(ear, shape * 0.74 + A(0, -0.010), c + E[:, 2] * 0.15, E[:, 2], mint, thick=0.006, tris=240, up=E[:, 1])
        # Stuffed wheels with a button for a hub.
        wheel = lambda P, s=s: smax(np.hypot(P[:, 1] - 0.092, P[:, 2] - 0.125) - 0.092, np.abs(P[:, 0] - 0.213 * s) - 0.034, 0.045); tire = w.part(wheel, (0.213 * s - 0.05, -0.005, 0.02), (0.213 * s + 0.05, 0.195, 0.23), dark, 900, 0.005)
        w.sew(tire, w.drop(wheel, np.stack([0 * a + 0.4 * s, 0.092 + 0.068 * np.cos(a), 0.125 + 0.068 * np.sin(a)], 1).astype(F), (-s, 0, 0)), True, gap=0.029, length=0.026, thick=0.0034); w.button((0.248 * s, 0.092, 0.125), (s, 0, 0), 0.036, w.dye(GOLD, POLISHED))
    front = lambda P: egg(0.050, 0.050, 0.055)(P - A(0, 0.055, -0.19)); w.part(front, (-0.06, -0.005, -0.25), (0.06, 0.12, -0.13), dark, 300, 0.005)
    # The nose: a ribbed hose with a soft cuff, and a dark way in.
    for k in range(4): z = -0.285 - k * 0.026; r = 0.060 - k * 0.003; w.part(lambda P, z=z, r=r: np.hypot(np.hypot(P[:, 0], P[:, 1] - 0.232) - r * 0.62, P[:, 2] - z) - r * 0.40, (-0.1, 0.13, z - 0.03), (0.1, 0.33, z + 0.03), jade if k % 2 else mint, 420, 0.004, 0.0006)
    cuff = lambda P: smax(np.hypot(P[:, 0], P[:, 1] - 0.232) - 0.068, np.abs(P[:, 2] + 0.392) - 0.022, 0.018); hole = lambda P: smax(cuff(P), 0.041 - np.hypot(P[:, 0], P[:, 1] - 0.232) - np.maximum(P[:, 2] + 0.40, 0), 0.012); lip = w.part(hole, (-0.08, 0.15, -0.43), (0.08, 0.32, -0.355), mint, 700, 0.0035, 0.0006)
    w.part(lambda P: smax(np.hypot(P[:, 0], P[:, 1] - 0.232) - 0.048, np.abs(P[:, 2] + 0.385) - 0.010, 0.004), (-0.06, 0.17, -0.40), (0.06, 0.29, -0.37), w.dye("2c1a26", SHORT), 80, 0.004, 0.0)
    w.sew(lip, np.stack([0.0665 * np.cos(a), 0.232 + 0.0665 * np.sin(a), 0 * a - 0.392], 1).astype(F), True, "whip", gap=0.026, length=0.026, thick=0.0032)
    w.patch(body, cloudy(0.15, 0.12), (0.085, 0.8, 0.10), (0.3, 1, 0.12), w.dye(MINT, CHECKED), turned_=20, tris=320, up=(0, 0, -1), thick=0.006); w.button(w.drop(body_f, A((-0.10, 0.8, 0.10)), (0, -1, 0))[0] + A(-0.003, 0.006, 0), (-0.35, 1, 0.1), 0.034, w.dye(GOLD, POLISHED))
    bow(w, (0, 0.375, 0.262), (0, 0.45, 1), 0.215, w.dye(GOLD), w.dye("e08a22"))
def cloudy(w_, h): return blossom(1, 6, 0.10) * A(w_ / 2, h / 2)


def handle(w, h):
    """A turned stick that leans to one side, wrapped in yarn where a hand goes."""
    wood, d = w.dye("c98a4e", WOOD), A(0.21, 1, 0.144); foot = A(0, h, 0); R = aim(d, (0, 0, 1)); R = np.stack([R[:, 0], R[:, 2], -R[:, 1]], 1); long = np.linalg.norm(d); stick = at(turned([(0, 0.022), (0.03, 0.034), (0.055, 0.022), (0.20, 0.0255), (0.44 - h * 0.2, 0.021), ((0.72 - h) * long, 0.018), ((0.79 - h) * long, 0.018)], 0.006), foot, R); top = foot + d * (0.80 - h)
    w.part(stick, np.minimum(foot, top) - 0.05, np.maximum(foot, top) + 0.05, wood, 520, 0.005, 0.0)
    for k, (c, n) in enumerate(((w.dye(JADE, THREAD), 9), (w.dye(MILK, THREAD), 3), (w.dye(JADE, THREAD), 3))):  # Wound yarn, turn by turn.
        start = (0.685, 0.795, 0.832)[k]; a = np.linspace(0, 2 * np.pi * n, n * 11); up = (start - h) * long + a / (2 * np.pi) * 0.0122; w.cord(foot + np.stack([np.cos(a) * 0.0250, up, np.sin(a) * 0.0250], 1).astype(F) @ R.T, 0.0070, c, R[:, 1], 6, open_=0.92)
    w.part(at(turned([((0.655 - h) * long, 0.018), ((0.885 - h) * long, 0.018)], 0.004), foot, R), foot - 0.06, foot + d * (0.9 - h) + 0.06, wood, 120, 0.006, 0.0); c = foot + d * (0.905 - h); w.part(at(egg(0.038, 0.036, 0.038), c), c - 0.045, c + 0.045, w.dye(GOLD), 420, 0.0035, 0.0012); a = np.linspace(0, 2 * np.pi, 40, endpoint=False); w.sew(w.parts[-1], c + np.stack([np.cos(a) * 0.037, 0 * a, np.sin(a) * 0.037], 1).astype(F) @ R.T, True, gap=0.022, length=0.020, thick=0.0026)
    return foot, R


@prop
def mop(w):
    handle(w, 0.20); w.piece("head", (0, 0.20, 0)); rose = w.dye(ROSE)
    yarns = [w.dye(c, THREAD) for c in ("fbf1da", "ead2ae", "fffaf0", "dcb98f")]; luck = w.luck
    # Rope after rope, hung from under the cap. The outer ones splay, the last ones lie over the top.
    for layer, (many, out, r0, drop_) in enumerate(((11, 0.055, 0.035, 0.175), (15, 0.115, 0.060, 0.170), (19, 0.175, 0.082, 0.155))):
        for i in range(many):
            a = 2 * np.pi * (i + 0.5 * layer + luck.uniform(-0.18, 0.18)) / many; way = A(np.sin(a) * 1.28, 0, np.cos(a) * 0.95); o, low = out * luck.uniform(0.85, 1.12), drop_ * luck.uniform(0.93, 1.05); side = A(way[2], 0, -way[0]) * luck.uniform(-0.03, 0.03)
            line = spline([A(0, 0.214, 0) + way * r0 * 0.6, A(0, 0.190, 0) + way * (r0 + 0.012), A(0, 0.20 - low * 0.50, 0) + way * (r0 + (o - r0) * 0.55 + 0.02) + side, A(0, 0.20 - low * 0.86, 0) + way * o - side * 0.4, A(0, 0.2045 - low - 0.014, 0) + way * (o + 0.022) + side], 13)
            w.cord(line, 0.0165 * luck.uniform(0.9, 1.12) * np.interp(np.linspace(0, 1, 13), (0, 0.1, 0.9, 1), (0.7, 1, 1.06, 0.72)), yarns[luck.integers(4)], way, 7, open_=np.interp(np.linspace(0, 1, 13), (0, 0.25, 1), (0.45, 0.72 + 0.1 * layer, 0.86 + 0.07 * layer)))
    cap_f = lambda P: smax(egg(0.148, 0.082, 0.108)(P - A(0, 0.200, 0)), 0.172 - P[:, 1], 0.014); cap = w.part(cap_f, (-0.17, 0.155, -0.13), (0.17, 0.30, 0.13), rose, 1300, 0.0042)
    a = np.linspace(0, 2 * np.pi, 100, endpoint=False); ring = np.stack([np.cos(a) * 0.4, 0 * a + 0.196, np.sin(a) * 0.4], 1).astype(F); w.sew(cap, w.drop(cap_f, ring, -np.stack([np.cos(a), 0 * a, np.sin(a)], 1).astype(F)), True, gap=0.030, length=0.036, thick=0.0042)
    w.part(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 2]) - 0.027, P[:, 1] - 0.281) - 0.012, (-0.05, 0.26, -0.05), (0.05, 0.30, 0.05), w.dye(JADE), 260, 0.0035, 0.0005)
    w.patch(cap, oval(0.088, 0.080), (-0.018, 0.365, 0.5), (0, 0.35, 1), w.dye(GOLD), tris=260, gap=0.021, length=0.020, thick=0.0034, voxel=0.0035); w.button(w.drop(cap_f, A((-0.018, 0.365, 0.5)), -unit(A(0, 0.35, 1)))[0] + A(0, 0.004, 0.010), (0, 0.40, 1), 0.020, w.dye(ROSE, POLISHED), yarn="fff2cd")


def marigold(seed):
    """A pompom of ruffles, each frill a little smaller and steeper than the one beneath."""
    rows = ((1.00, -0.12, 0.10, 11), (0.86, 0.08, 0.24, 10), (0.68, 0.27, 0.36, 8), (0.46, 0.44, 0.50, 6), (0.24, 0.57, 0.6, 4))
    def f(P):
        R, a = np.hypot(P[:, 0], P[:, 2]), np.arctan2(P[:, 2], P[:, 0]); d = egg(0.62, 0.50, 0.62)(P - A(0, 0.02, 0))
        for i, (r, y, lift, n) in enumerate(rows):
            petal = np.abs(np.cos(a * n / 2 + i * 1.1 + seed)); rim = r * (0.86 + 0.17 * petal ** 0.5); h = y + lift * (R / r) ** 2 * 0.40 - 0.10 * (1 - petal) * (R / r) ** 2 * r ** 0.5; leaf = smax(np.abs(P[:, 1] - h) * 0.8 - 0.072, R - rim, 0.13); d = smin(d, leaf, 0.02)
        return d
    return f


@prop
def marigold_pot(w):
    a_, b_, pale = w.dye("a"), w.dye("b"), w.dye("pale"); stem, leaf_, pea = w.dye(LEAF, THREAD), w.dye(LEAF), w.dye(PEA)
    pot_f = at(turned([(0.002, 0.128), (0.05, 0.140), (0.15, 0.163), (0.245, 0.184)], 0.022), (0, 0, 0)); pot = w.part(pot_f, (-0.2, -0.004, -0.2), (0.2, 0.26, 0.2), a_, 1500, 0.0048)
    rim_f = lambda P: smax(at(drum(0.204, 0.082, 0.024), (0, 0.252, 0))(P), -at(drum(0.158, 0.10, 0.02), (0, 0.300, 0))(P), 0.016); rim = w.part(rim_f, (-0.22, 0.20, -0.22), (0.22, 0.31, 0.22), b_, 1500, 0.0048)
    a = np.linspace(0, 2 * np.pi, 120, endpoint=False); out = np.stack([np.cos(a), 0 * a, np.sin(a)], 1).astype(F)
    w.sew(rim, w.drop(rim_f, out * 0.4 + A(0, 0.222, 0), -out), True, gap=0.033, length=0.034, over=pot); w.sew(rim, w.drop(rim_f, out * 0.181 + A(0, 0.5, 0), (0, -1, 0)), True, gap=0.033, length=0.030, thick=0.0038); w.sew(pot, w.drop(pot_f, out * 0.4 + A(0, 0.030, 0), -out), True, "run", gap=0.042, length=0.028)
    w.part(at(egg(0.172, 0.05, 0.172), (0, 0.262, 0)), (-0.18, 0.2, -0.18), (0.18, 0.32, 0.18), w.dye("7a4630"), 420, 0.007, 0.007)
    # An appliqué flower and two leaves on the front.
    for s in (-1, 1): w.patch(pot, oval(0.085, 0.040), (0.072 * s, 0.100, 0.5), (0, -0.1, 1), leaf_, turned_=28 * s, tris=160, thick=0.006, gap=0.020, length=0.014, color=PEA)
    w.patch(pot, blossom(0.064, 6), (0, 0.128, 0.5), (0, -0.1, 1), pale, tris=420, thick=0.010, gap=0.020, length=0.017, color="fff6db"); w.button((0, 0.128, 0.176), (0, -0.14, 1), 0.021, w.dye(GOLD, POLISHED))
    heads = [(np.sin(t) * 0.182 * k, y, np.cos(t) * 0.182 * k) for t, y, k in ((0.35, 0.435, 1.05), (1.25, 0.49, 1.0), (2.15, 0.445, 1.02), (3.1, 0.50, 1.0), (4.05, 0.445, 1.02), (4.95, 0.485, 1.0), (5.72, 0.42, 1.1))] + [(0.0, 0.575, 0.0), (0.055, 0.535, 0.13), (-0.09, 0.535, 0.075)]
    colors = [w.dye(c, SHORT) for c in ("ffc345", "fb8d3c", "b", "ffc345", "fb8d3c", "ffc345", "a", "ffc345", "fb8d3c", "b")]
    for k in range(2):  # Two heads are made, and each is used several times.
        f = marigold(k * 2.3); r = 0.098; p = w.part(lambda P, f=f: f(P / r) * r, A(-1.2, -0.45, -1.2) * r, A(1.2, 1.1, 1.2) * r, colors[k], 1500, 0.0032, 0.0008); p.copies = []
        for i, h in enumerate(heads):
            if i % 2 == k: way = unit(A(h[0], 0.17, h[2])) if i != 7 else A(0, 1, 0.12); B = aim(way, (0, 0, 1)) ; B = np.stack([B[:, 0], B[:, 2], -B[:, 1]], 1) @ turn(y=i * 67); p.copies.append((B, A(*h), colors[i], (1.0, 0.86, 0.95, 0.9, 1.0, 0.88, 0.95, 1.08, 0.84, 0.8)[i]))
    for h in heads: h = A(*h); w.cord(spline([h * A(0.25, 0, 0.25) + A(0, 0.25, 0), h * A(0.5, 0.5, 0.5) + A(0, 0.14, 0), h - unit(h * A(1, 0, 1) + A(0, 0.05, 0)) * 0.03], 6), 0.011, stem, (1, 0, 0), 6, open_=0.6)
    # Leaves are cupped felt with a sewn vein.
    shape = spline(A((0, -0.005), (0.030, 0.03), (0.044, 0.075), (0.032, 0.125), (0.0, 0.165), (-0.032, 0.125), (-0.044, 0.075), (-0.030, 0.03), (0, -0.005)), 40)[:-1]; flat = slab(shape, 0.008, 0.004, 0.003); cup = lambda P: flat(P - np.c_[0 * P[:, 0], 0 * P[:, 0], 5.0 * P[:, 0] ** 2 - 2.6 * P[:, 1] ** 2 - 0.006 * np.exp(-(P[:, 0] / 0.005) ** 2)]) * 0.8
    p = w.part(cup, (-0.055, -0.015, -0.10), (0.055, 0.18, 0.025), leaf_, 260, 0.0032, 0.0006); p.copies = []
    for i in range(13): t = 2 * np.pi * (i + 0.3) / 13; B = turn(y=np.degrees(t), x=(62, 38, 50)[i % 3]); p.copies.append((B, A(np.sin(t) * 0.10, 0.285 + 0.035 * (i % 3), np.cos(t) * 0.10), (leaf_, pea)[i % 2], 1.0 + 0.14 * (i % 3)))


@prop
def gift_big(w):
    a_, b_, milk = w.dye("a"), w.dye("b"), w.dye(MILK); wide, deep = 0.52, 0.45
    box_f = at(block(wide, 0.40, deep, 0.030, 0.014), (0, 0.202, 0)); box = w.part(box_f, (-0.3, -0.005, -0.27), (0.3, 0.42, 0.27), a_, 2200, 0.0055)
    lid_f = at(block(wide + 0.05, 0.095, deep + 0.05, 0.030, 0.008), (0, 0.425, 0)); lid = w.part(lid_f, (-0.32, 0.36, -0.29), (0.32, 0.50, 0.29), a_, 1800, 0.0055)
    for x in (-1, 1):  # Whipped up every corner.
        for z in (-1, 1): y = np.linspace(0.05, 0.35, 20); way = A(-x, 0, -z * 0.95); line = np.stack([0 * y + x * 0.5, y, 0 * y + z * 0.465], 1).astype(F); w.sew(box, w.drop(box_f, line, unit(way)), False, gap=0.037, length=0.042, thick=0.0046)
    w.sew(lid, w.around(lid_f, (0, 0.402, 0), (0, 1, 0), from_=(1, 0, 0), many=300), True, gap=0.037, length=0.034, thick=0.0044, over=box)
    # Ribbon goes over the lid and down all four sides, sewn along both edges.
    for axis in (0, 2):
        cut = lambda P, axis=axis: np.abs(P[:, axis]) - 0.042
        for under, lo, hi, n in ((box, 0.0, 0.40, 700), (lid, 0.37, 0.50, 800)):
            g = under.f; f = lambda P, g=g, cut=cut: smax(smax(g(P) - 0.008, -g(P) - 0.006, 0.003), np.maximum(cut(P), 0.006 - P[:, 1]), 0.008); p = w.part(f, under.low - 0.012, under.high + 0.012, b_, n, 0.0048, 0.0006)
            for e in (-0.030, 0.030):
                c = A(0, 0.2 if under is box else 0.43, 0); c[axis] = e; n_ = [0, 0, 0]; n_[axis] = 1; line = w.around(f, c, n_, from_=(0, 1, 0), many=260); line = line[line[:, 1] > 0.03]
                if under is box:
                    for s in (-1, 1): half = line[line[:, 2 - axis] * s > 0.1]; half = half[(half[:, 1] < 0.37)]; w.sew(p, half[np.argsort(half[:, 1])], False, "run", gap=0.034, length=0.022, thick=0.0032, dent=0.002, puff=0.0006)
                else: k = np.argsort(np.arctan2(line[:, 1] - 0.43, line[:, 2 - axis])) ; line = line[k]; line = line[line[:, 1] > 0.405]; w.sew(p, line, False, "run", gap=0.034, length=0.022, thick=0.0032, dent=0.002, puff=0.0006)
    for s in (-1, 1):  # Felt spots, each held by a cross of thread.
        for face in (0, 2):
            for i, (u, y) in enumerate(((-0.165, 0.10), (-0.120, 0.235), (-0.19, 0.315), (0.125, 0.085), (0.185, 0.205), (0.115, 0.310))):
                way = [0, 0, 0]; way[face] = s; c = A(0, y, 0); c[face] = s * 0.5; c[2 - face] = u * (1 if face == 2 else 0.86) * s; w.patch(box, blossom(0.030, 5) if i % 2 else oval(0.052, 0.052), c, way, milk if i % 3 else b_, turned_=i * 31, tris=90, sew=False, thick=0.007); q = w.drop(box_f, c[None], -A(*way))[0] + A(*way) * 0.008
                B = aim(way) @ turn(z=45 + i * 20)
                for k in (0, 1): e = B[:, k] * 0.010; w.cord(A(q - e - A(*way) * 0.003, q + A(*way) * 0.004, q + e - A(*way) * 0.003), 0.0028, w.dye("dark", THREAD), A(*way), 5)
    bow(w, (0, 0.535, 0.02), (0, 0.35, 1), 0.275, b_, milk)


if __name__ == "__main__":
    for name in sys.argv[sys.argv.index("--") + 1:] or PROPS:
        w = Prop(name, 1024); PROPS[name](w); w.finish()
