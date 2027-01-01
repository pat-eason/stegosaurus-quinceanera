"""Everything small that the player picks from the box. All of it comes in four colorways."""
from bits import *
from make import bow, marigold

PROPS = {}
def prop(f): PROPS[f.__name__.strip("_")] = f; return f
I = np.eye(3, dtype=F)
INK, PINK, AMBER = "3a2030", "f4568f", "ffb321"
def dyes(w): return [w.dye(c) for c in ("a", "b", "dark", "pale")]
def pearl(w): return w.dye("fff4dc", POLISHED)
def brass(w): return w.dye(GOLD, POLISHED)


def many(w, f, half, dye, spots, tris, voxel, lumps=0.0006):
    """One piece made once and used in many places: (basis, place, dye, size)."""
    h = np.broadcast_to(A(half).ravel(), 3) * 1.08 + 0.004; p = w.part(f, -h, h, dye, tris, voxel, lumps); p.copies = spots; return p


def leaves(w, spots, long=0.14, wide=0.036, tris=150):
    """Cupped leaves that point along their own +Y."""
    s = spline(A((0, 0), (wide * 0.8, long * 0.22), (wide, long * 0.50), (wide * 0.6, long * 0.80), (0, long), (-wide * 0.6, long * 0.80), (-wide, long * 0.50), (-wide * 0.8, long * 0.22), (0, 0)), 34)[:-1]; flat = slab(s, 0.009, 0.004, 0.003)
    p = w.part(lambda P: flat(P - np.c_[0 * P[:, 0], 0 * P[:, 0], 4.0 * P[:, 0] ** 2 - 1.6 * P[:, 1] ** 2 - 0.006 * np.exp(-(P[:, 0] / 0.005) ** 2)]) * 0.8, (-wide - 0.01, -0.01, -1.7 * long ** 2 - 0.012), (wide + 0.01, long + 0.01, 0.02), w.dye(LEAF), tris, 0.0042, 0.0005); p.copies = spots


def blooms(w, heads, heart=GOLD, rows=None, tris=560):
    """Felt flowers of two kinds: (place, way, dye, radius). Open ones have a heart, roses are rolled."""
    R0 = 0.1; open_ = ((1.0, 0.06, 6), (0.68, 0.24, 5), (0.38, 0.40, 4)); rose_ = ((1.0, 0.10, 5), (0.80, 0.26, 5), (0.58, 0.44, 4), (0.34, 0.60, 3)); hearts = []
    for k, rows in enumerate((open_, rose_)):
        mine = [h for i, h in enumerate(heads) if i % 2 == k]
        if not mine: continue
        p, _ = bloom(w, (0, 0, 0), (0, 0, 1), R0, mine[0][2], None, tris, rows); p.copies = []
        for i, (c, way, d, r) in enumerate(mine):
            B = aim(way, (0, 0, 1) if abs(unit(A(*way))[1]) > 0.9 else (0, 1, 0)) @ turn(z=i * 47); p.copies.append((B, A(*c), d, r / R0))
            if k == 0: hearts.append((B, A(*c) + B[:, 2] * r * 0.50, w.dye(heart), r / R0))
    many(w, egg(0.021, 0.021, 0.017), 0.022, w.dye(heart), hearts, 70, 0.0038, 0.0)


def candle(w, c, h, r, dye, band):
    c = A(*c); body = solid(w, lambda P: smax(drum(r, h, 0.010)(P) + 0.0025 * np.sin(P[:, 1] * 60 + 3 * np.arctan2(P[:, 2], P[:, 0])), -egg(r * 0.72, 0.016, r * 0.72)(P - A(0, h / 2 + 0.004, 0)), 0.008), c + A(0, h / 2, 0), (r, h / 2, r), dye, 620, 0.0055)
    def drip(P): q = P - c; t = np.arctan2(q[:, 2], q[:, 0]); low = h - 0.024 - 0.030 * np.maximum(np.sin(t * 3 + h * 40), 0) ** 2 - 0.016 * np.maximum(np.sin(t * 7 + 1), 0) ** 2; return smax(smax(np.abs(np.hypot(q[:, 0], q[:, 2]) - r * 0.90) - r * 0.145, low - q[:, 1], 0.008), q[:, 1] - h - 0.006, 0.010)
    w.part(drip, c + A(-r * 1.15, h - 0.085, -r * 1.15), c + A(r * 1.15, h + 0.015, r * 1.15), w.dye(MILK), 620, 0.0048, 0.0004)
    hoop_ = solid(w, drum(r * 1.05, 0.026, 0.007), c + A(0, h * 0.24, 0), (r * 1.06, 0.014, r * 1.06), band, 260, 0.005); w.sew(hoop_, c + ring(r * 1.05, h * 0.24), True, "run", gap=0.030, length=0.019, thick=0.0034)
    w.cord(c + A((0, h - 0.008, 0), (0.002, h + 0.014, 0), (0.006, h + 0.030, 0)), 0.0042, w.dye(INK, THREAD), (0, 0, 1), 5)
    w.part(at(turned([(0, 0.008), (0.016, 0.022), (0.034, 0.021), (0.058, 0.010), (0.078, 0.003)], 0.004), c + A(0.004, h + 0.018, 0)), c + A(-0.028, h + 0.01, -0.028), c + A(0.036, h + 0.105, 0.028), w.dye("ffd060", GLOW), 220, 0.0042, 0.0)


def letters(w, c, B, s, dye, thick=0.016):
    """XV, stuffed."""
    c = A(*c); bar = block(0.022 * s, 0.118 * s, thick * s, 0.007 * s)
    spots = [(-0.046, 34), (-0.046, -34), (0.029, 20), (0.065, -20)]
    f = lambda P: np.minimum.reduce([bar(((P - c) @ B - A(x * s, 0, 0)) @ turn(z=t)) for x, t in spots]); h = np.abs(B) @ A(0.10 * s, 0.066 * s, thick * s) + 0.004; return w.part(f, c - h, c + h, dye, 900, 0.0042 * max(1, s * 0.8), 0.0005)


def stego(w, c, B, s, body, plates, ink):
    """A stuffed silhouette of somebody small, looking left."""
    c = A(*c); legs = [at(egg(0.019, 0.032, 0.016), (x, -0.040, 0)) for x in (-0.043, 0.040)]; f = join(0.014, at(egg(0.084, 0.054, 0.022), (0.004, 0, 0)), at(egg(0.044, 0.036, 0.023), (-0.086, -0.006, 0.003)), tube([(0.05, -0.004, 0, 0.030), (0.10, -0.016, 0, 0.016), (0.150, -0.030, 0, 0.005)], 10), *legs)
    g = lambda P: f((P - c) @ B / s) * s; h = np.abs(B) @ A(0.160, 0.080, 0.026) * s + 0.004; p = w.part(g, c - h, c + h, body, 900, 0.0040 * s ** 0.6, 0.0006)
    spade = spline(A((-0.014, -0.012), (-0.019, 0.006), (0, 0.034), (0.019, 0.006), (0.014, -0.012)), 24); q = w.part(slab(spade * s, 0.010 * s, 0.004 * s, 0.003 * s), (-0.026 * s, -0.02 * s, -0.012 * s), (0.026 * s, 0.042 * s, 0.012 * s), plates, 120, 0.0040 * s ** 0.6, 0.0004)
    q.copies = [(B @ turn(z=-(i - 2) * 16), c + B @ A((i - 2) * 0.030 * s + 0.004 * s, (0.050 - 0.0042 * (i - 2) ** 2) * s, -0.002 * s), plates, (0.72, 0.95, 1.12, 0.95, 0.7)[i]) for i in range(5)]
    solid(w, egg(0.0062 * s, 0.0078 * s, 0.005 * s), c + B @ A(-0.100, 0.004, 0.0235) * s, 0.008 * s, ink, 70, 0.0016 * s, 0.0, B); w.cord(c + A(*[(x, -0.020 - 0.006 * np.cos((x + 0.108) * 110), 0.0262 - abs(x + 0.100) * 0.14) for x in np.linspace(-0.122, -0.094, 5)]) @ B.T * s, 0.0016 * s + 0.0006, ink, B[:, 2], 4)
    solid(w, egg(0.008 * s, 0.005 * s, 0.003 * s), c + B @ A(-0.088, -0.010, 0.0250) * s, 0.009 * s, w.dye("ff8c88"), 50, 0.0018 * s, 0.0, B); return p


def cushion(w, c, turned_, dye, corner, size=(0.66, 0.165, 0.56), yarn="fff2cd"):
    c, R = A(*c), turn(y=turned_); f = at(pillow(*size), c, R); h = np.abs(R) @ A(*size) * 0.56 + 0.01; p = w.part(f, c - h, c + h, dye, 1500, 0.0075)
    e = dense(round_rect(size[0] * 1.3, size[2] * 1.3, 90, 5), 0.02); line = c + np.c_[e[:, 0], 0 * e[:, 0], e[:, 1]].astype(F) @ R.T; w.sew(p, w.drop(f, line, unit(c - line)), True, gap=0.044, length=0.050, thick=0.0062, color=yarn)
    for s in (-1, 1):
        for t in (-1, 1): q = c + R @ A(size[0] * 0.455 * s, 0, size[2] * 0.455 * t); solid(w, lambda P: egg(0.030, 0.027, 0.030)(P) + 0.003 * np.sin(P[:, 0] * 300) * np.sin(P[:, 2] * 300), q, 0.034, corner, 200, 0.0042)
    return p


# ----------------------------------------------------------------- on the floor

@prop
def rug_round(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); flat = lambda y: (lambda P: P[:, 1] - y); up = dict(up=(0, 0, -1))
    edge = w.part(at(slab(blossom(0.80, 18, 0.06, 180), 0.010, 0.004, 0.003), (0, 0.006, 0), turn(x=-90)), (-0.82, -0.004, -0.82), (0.82, 0.018, 0.82), dark, 900, 0.010, 0.0)
    w.patch(flat(0.0105), ring_of_(0.70), (0, 0.4, 0), (0, 1, 0), a_, tris=520, voxel=0.009, thick=0.004, gap=0.052, length=0.044, **up)
    w.sew(edge, A(*[(np.cos(t) * 0.655, 0.0155, np.sin(t) * 0.655) for t in RING]), True, "run", gap=0.060, length=0.040, thick=0.0056)
    petal = spline(A((0, -0.15), (0.072, -0.02), (0.058, 0.10), (0, 0.15), (-0.058, 0.10), (-0.072, -0.02), (0, -0.15)), 30)[:-1]
    for i in range(12): t = np.radians(30 * i); w.patch(flat(0.0145), petal, (np.sin(t) * 0.455, 0.4, np.cos(t) * 0.455), (0, 1, 0), b_ if i % 2 else milk, turned_=180 + 30 * i, tris=150, voxel=0.006, thick=0.003, gap=0.040, length=0.028, color=MILK if i % 2 else "e8b04a", **up)
    many(w, egg(0.026, 0.004, 0.055), 0.056, dark, [(turn(y=30 * i), A(np.sin(np.radians(30 * i)) * 0.455, 0.0185, np.cos(np.radians(30 * i)) * 0.455), dark, 1.0) for i in range(12)], 50, 0.006, 0.0)
    w.patch(flat(0.0145), blossom(0.285, 6, 0.24), (0, 0.4, 0), (0, 1, 0), pale, tris=300, voxel=0.007, thick=0.003, gap=0.044, length=0.034, **up); w.patch(flat(0.0175), blossom(0.175, 6, 0.24), (0, 0.4, 0), (0, 1, 0), b_, turned_=30, tris=260, voxel=0.006, thick=0.003, gap=0.038, length=0.028, **up); w.part(at(egg(0.062, 0.007, 0.062), (0, 0.022, 0)), (-0.07, 0.01, -0.07), (0.07, 0.035, 0.07), dark, 120, 0.005, 0.0)
def ring_of_(r): return np.stack([np.cos(RING) * r, np.sin(RING) * r], 1).astype(F)


@prop
def rug_long(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); flat = lambda y: (lambda P: P[:, 1] - y); up = dict(up=(0, 0, -1))
    base = solid(w, block(1.94, 0.014, 0.89, 0.006), (0, 0.008, 0), (0.97, 0.007, 0.445), a_, 420, 0.011, 0.0)
    for s in (-1, 1):
        for i, d in enumerate((b_, dark, pale)): solid(w, block(0.058, 0.008, 0.888, 0.0035), (s * (0.905 - 0.076 * i), 0.0155, 0), (0.029, 0.004, 0.444), d, 90, 0.007, 0.0)
        w.sew(base, A(*[(x, 0.0155, 0.405 * s) for x in np.linspace(-0.70, 0.70, 90)]), False, "run", gap=0.060, length=0.040, thick=0.0056)
        for i in range(26): z = (i - 12.5) * 0.034; w.cord(A((0.962 * s, 0.010, z), (1.02 * s, 0.013, z + 0.005 * np.sin(i * 3)), (1.092 * s, 0.006, z + 0.012 * np.sin(i * 5))), A(0.0095, 0.011, 0.0075), w.dye(MILK, THREAD), (0, 1, 0), 4)
        for x in range(-10, 11): w.cord(A((x * 0.064 - 0.02, 0.0155, 0.345 * s - 0.018), (x * 0.064, 0.0195, 0.345 * s + 0.014), (x * 0.064 + 0.02, 0.0155, 0.345 * s - 0.018)), 0.0046, w.dye("b", THREAD), (0, 1, 0), 4)
    for i in range(5):
        x = (i - 2) * 0.290
        for r, y, d in ((0.150, 0.0150, b_), (0.094, 0.0175, dark), (0.046, 0.0200, milk)): w.patch(flat(y), dense(A((0, r), (r, 0), (0, -r), (-r, 0)), 0.02), (x, 0.4, 0), (0, 1, 0), d, tris=110, voxel=0.006, thick=0.003, gap=0.036, length=0.028, sew=r > 0.05, **up)


@prop
def cactus(w):
    a_, b_, dark, pale = dyes(w); green = w.dye(LEAF); pot_f = turned([(0.002, 0.128), (0.05, 0.140), (0.15, 0.163), (0.245, 0.184)], 0.022); pot = w.part(pot_f, (-0.2, -0.004, -0.2), (0.2, 0.26, 0.2), a_, 1300, 0.0055)
    rim_f = lambda P: smax(at(drum(0.200, 0.082, 0.024), (0, 0.252, 0))(P), -at(drum(0.158, 0.10, 0.02), (0, 0.300, 0))(P), 0.016); rim = w.part(rim_f, (-0.22, 0.20, -0.22), (0.22, 0.31, 0.22), b_, 1300, 0.0055); w.sew(rim, w.drop(rim_f, ring(0.4, 0.224), inward()), True, gap=0.036, length=0.034, over=pot, thick=0.0044); w.part(at(egg(0.172, 0.04, 0.172), (0, 0.262, 0)), (-0.18, 0.2, -0.18), (0.18, 0.31, 0.18), w.dye("7a4630"), 300, 0.008, 0.005); flower(w, (0, 0.125, 0.160), (0, -0.1, 1), 0.070, pale, brass(w), 6, tris=420)
    ang = lambda P: np.arctan2(P[:, 2], P[:, 0])
    trunk_ = lambda P: egg(0.138, 0.285, 0.130)(P - A(0, 0.488, 0)) + 0.0075 * np.cos(ang(P) * 10); arms = [tube([(0.09 * s, 0.415 + 0.03 * (s > 0), 0, 0.050), (0.175 * s, 0.415 + 0.03 * (s > 0), 0, 0.052), (0.205 * s, 0.50, 0, 0.052), (0.215 * s, 0.555 + 0.075 * (s > 0), 0, 0.046)], 16) for s in (-1, 1)]
    body = w.part(join(0.03, trunk_, *arms), (-0.29, 0.20, -0.16), (0.29, 0.79, 0.16), green, 3200, 0.0062)
    for i in range(22):  # Prickles are little crosses of thread.
        t, y = i * 2.4, 0.33 + 0.019 * i; d = A(np.cos(t), 0, np.sin(t))
        if d[2] > 0.55 and y > 0.50: continue
        q = w.drop(body.f, A(0, y, 0) + d * 0.5, -d)[0]
        for k in (-1, 1): e = A(-d[2], 0, d[0]) * 0.009 * k + A(0, 0.011, 0); w.cord(A(q - e, q + d * 0.005, q + e), 0.0028, w.dye("fff2cd", THREAD), d, 4)
    for s in (-1, 1):
        e = w.drop(body.f, A((0.056 * s, 0.560, 0.5)), (0, 0, -1))[0]; solid(w, egg(0.0195, 0.025, 0.012), e, 0.026, w.dye(INK, POLISHED), 180, 0.003, 0.0); solid(w, egg(0.006, 0.0065, 0.004), e + A(-0.005, 0.009, 0.011), 0.007, pearl(w), 50, 0.0018, 0.0); q = w.drop(body.f, A((0.088 * s, 0.522, 0.5)), (0, 0, -1))[0]; solid(w, egg(0.020, 0.013, 0.007), q, 0.021, w.dye("ff8c88"), 90, 0.0034, 0.0)
    w.cord(A(*[w.drop(body.f, A((x, 0.522 - 0.012 * np.cos(x * 70), 0.5)), (0, 0, -1))[0] + A(0, 0, 0.002) for x in np.linspace(-0.022, 0.022, 7)]), 0.0036, w.dye(INK, THREAD), (0, 0, 1), 5)
    R = turn(z=-13); c = A(0.008, 0.728, 0); hat = solid(w, turned([(0, 0.108), (0.05, 0.084), (0.13, 0.038), (0.195, 0.006)], 0.010), c, (0.12, 0.20, 0.12), a_, 620, 0.0055, basis=R); w.part(lambda P: np.hypot(np.hypot(*((P - c) @ R)[:, [0, 2]].T) - 0.104, ((P - c) @ R)[:, 1] - 0.006) - 0.017, c - A(0.15, 0.06, 0.15), c + A(0.15, 0.06, 0.15), b_, 560, 0.0055); solid(w, lambda P: egg(0.032, 0.032, 0.032)(P) + 0.004 * np.sin(P[:, 0] * 260) * np.sin(P[:, 1] * 260), c + R @ A(0, 0.200, 0), 0.036, b_, 320, 0.004)
    for y, t in ((0.06, 0.4), (0.10, 1.9), (0.065, 2.8), (0.13, 1.1), (0.055, 1.5)): d = R @ unit(A(np.cos(t), 0.45, np.sin(t))); q = w.drop(hat.f, c + R @ A(np.cos(t) * 0.3, y + 0.13, np.sin(t) * 0.3), -d)[0]; solid(w, egg(0.012, 0.012, 0.006), q, 0.013, pale, 60, 0.003, 0.0, aim(d))
    bow(w, w.drop(body.f, A((0, 0.418, 0.5)), (0, 0, -1))[0] + A(0, 0, 0.012), (0, 0, 1), 0.078, b_, dark)


@prop
def balloons(w):
    kinds = [w.dye(c, POLISHED) for c in ("a", "b", "pale", "dark", "a")]; places = [A(*p) for p in ((-0.243, 0.990, -0.070), (0.222, 1.070, -0.090), (0.004, 1.235, -0.050), (-0.101, 0.848, 0.112), (0.108, 0.902, 0.145))]; f = lambda P: smin(egg(0.170, 0.190, 0.165)(P - A(0, 0.022, 0)), tube([(0, -0.10, 0, 0.100), (0, -0.165, 0, 0.055), (0, -0.212, 0, 0.014)], 8)(P), 0.03)
    spots = [(turn(z=i * 7 - 13), c, kinds[i], 1.0) for i, c in enumerate(places)]; p = w.part(f, (-0.19, -0.23, -0.18), (0.19, 0.23, 0.18), kinds[0], 1100, 0.0085, 0.0); p.copies = spots; many(w, turned([(-0.235, 0.026), (-0.222, 0.018), (-0.205, 0.014)], 0.005), (0.03, 0.24, 0.03), kinds[0], spots, 110, 0.0048, 0.0)
    for R, c, d, _ in spots: foot = c + R @ A(0, -0.222, 0); w.cord(spline([foot, foot * A(0.6, 0.62, 0.6) + A(0.02, 0.03, 0), A(0, 0.10, 0)], 12), 0.0036, w.dye(MILK, THREAD), (0, 0, 1), 4)
    bag_ = lambda P: turned([(0, 0.100), (0.03, 0.118), (0.07, 0.095), (0.105, 0.036), (0.135, 0.050)], 0.014)(P) + 0.006 * np.sin(np.arctan2(P[:, 2], P[:, 0]) * 9) * np.clip(P[:, 1] / 0.1, 0, 1); b = w.part(bag_, (-0.13, -0.005, -0.13), (0.13, 0.15, 0.13), w.dye("dark"), 900, 0.0052); w.sew(b, w.drop(bag_, ring(0.3, 0.030), inward()), True, "run", gap=0.036, length=0.023, thick=0.0040); bow(w, (0, 0.108, 0.046), (0, 0.2, 1), 0.100, w.dye("b"), w.dye("a"))


@prop
def candle_stand(w):
    a_, b_, dark, pale = dyes(w); w.part(turned([(0, 0.155), (0.035, 0.158), (0.07, 0.110), (0.105, 0.062), (0.13, 0.085), (0.16, 0.085), (0.185, 0.046), (0.28, 0.040)], 0.014), (-0.18, -0.005, -0.18), (0.18, 0.30, 0.18), w.dye("dark", WOOD), 900, 0.0065, 0.0)
    ball = solid(w, egg(0.104, 0.118, 0.104), (0, 0.370, 0), (0.105, 0.12, 0.105), b_, 1000, 0.006); 
    for t in range(0, 180, 30): w.sew(ball, w.around(ball.f, (0, 0.37, 0), (np.cos(np.radians(t)), 0, np.sin(np.radians(t))), from_=(0, 1, 0), many=100), True, "run", gap=0.036, length=0.024, thick=0.0040)
    w.part(turned([(0.46, 0.040), (0.60, 0.044), (0.645, 0.085), (0.665, 0.150)], 0.012), (-0.17, 0.45, -0.17), (0.17, 0.69, 0.17), w.dye("dark", WOOD), 500, 0.0065, 0.0); dish = solid(w, lambda P: smax(drum(0.184, 0.056, 0.018)(P), -drum(0.150, 0.03, 0.012)(P - A(0, 0.030, 0)), 0.01), (0, 0.685, 0), (0.186, 0.03, 0.186), a_, 1100, 0.006); w.sew(dish, w.drop(dish.f, ring(0.4, 0.684), inward()), True, gap=0.040, length=0.040, thick=0.0050)
    candle(w, (0, 0.694, 0), 0.290, 0.092, pale, b_); bow(w, (0, 0.735, 0.104), (0, 0.1, 1), 0.110, a_, w.dye(MILK))


def present(w, c, turned_, s, box_, ribbon, dot):
    c, R = A(*c), turn(y=turned_); f = at(block(0.52 * s, 0.40 * s, 0.45 * s, 0.028 * s, 0.012 * s), c + A(0, 0.202 * s, 0), R); h = np.abs(R) @ A(0.28, 0, 0.25) * s + 0.006; box = w.part(f, c - A(h[0], 0.005, h[2]), c + A(h[0], 0.42 * s, h[2]), box_, 900, 0.0062); g = at(block(0.57 * s, 0.095 * s, 0.50 * s, 0.028 * s, 0.006 * s), c + A(0, 0.425 * s, 0), R); h = np.abs(R) @ A(0.31, 0, 0.275) * s + 0.006; lid = w.part(g, c + A(-h[0], 0.36 * s, -h[2]), c + A(h[0], 0.50 * s, h[2]), box_, 800, 0.0062)
    w.sew(lid, w.around(g, c + A(0, 0.405 * s, 0), (0, 1, 0), from_=(1, 0, 0), many=200), True, gap=0.036, length=0.030, thick=0.0042, over=box)
    for axis in (0, 2):
        for under, lo, hi, n in ((box, 0, 0.385, 420), (lid, 0.37, 0.50, 420)): u = under.f; w.part(lambda P, u=u, axis=axis, lo=lo, hi=hi: smax(smax(u(P) - 0.007, -u(P) - 0.005, 0.003), np.maximum(np.abs(((P - c) @ R)[:, axis]) - 0.046 * s, 0.006 - P[:, 1] + c[1]), 0.007), under.low - 0.010, under.high + 0.010, ribbon, n, 0.0058, 0.0005)
    spots = []
    for face in (0, 2):
        for s2 in (-1, 1):
            for u, y in ((-0.165, 0.10), (-0.125, 0.25), (0.13, 0.09), (0.17, 0.235), (0.11, 0.31)): way = A(0, 0, 0); way[face] = s2; q = A(0, y * s, 0); q[2 - face] = u * s * (1 if face == 2 else 0.86); q[face] = 0.5 * s2; way = R @ way; spots.append((aim(way), w.drop(f, c + R @ q, -way)[0], dot, 1.0))
    many(w, egg(0.018 * s + 0.004, 0.018 * s + 0.004, 0.006), 0.022, dot, spots, 50, 0.0042, 0.0); bow(w, c + A(0, 0.520 * s, 0.01), R @ A(0, 0.35, 1), 0.27 * s, ribbon, w.dye(MILK))


@prop
def gift_pile(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); present(w, (-0.117, 0, -0.062), -13, 0.73, dark, b_, milk); present(w, (-0.155, 0.350, -0.052), 4, 0.52, b_, a_, milk); present(w, (0.204, 0, 0.108), 21, 0.58, a_, pale, milk)


@prop
def lantern_stand(w):
    oak, rope = w.dye("9a5634", WOOD), w.dye(MILK, THREAD); w.part(turned([(0, 0.185), (0.03, 0.190), (0.06, 0.135), (0.10, 0.085), (0.125, 0.060)], 0.016), (-0.21, -0.005, -0.21), (0.21, 0.14, 0.21), w.dye("dark"), 700, 0.007); w.sew(w.parts[0], w.drop(w.parts[0].f, ring(0.4, 0.024), inward()), True, gap=0.044, length=0.036, thick=0.0048)
    rod(w, (0, 0.05, 0), (-0.055, 1.36, 0), 0.028, oak, 320, 0.022); rod(w, (-0.375, 1.335, 0), (0.375, 1.425, 0), 0.021, oak, 260); w.cord(A(*[(-0.053 + np.cos(t) * 0.034 + 0.0, 1.345 + (t / 30) * 0.06, np.sin(t) * 0.034) for t in np.linspace(0, 30, 60)]), 0.0065, rope, (0, 1, 0), 5)
    for s in (-1, 1): solid(w, egg(0.030, 0.030, 0.030), (0.385 * s, 1.380 + 0.045 * s, 0), 0.032, brass(w), 160, 0.004, 0.0)
    for i in range(3):
        x = 0.274 * (i - 1); y = (0.975, 0.800, 1.130)[i]; c = A(x, y, 0.030); ang = lambda P, c=c: np.arctan2(P[:, 2] - c[2], P[:, 0] - c[0]); top = 1.380 + 0.06 * x / 0.375 * 0.75; w.cord(A((x, top + 0.02, 0.0), (x, top - 0.03, 0.028), (x, y + 0.155, 0.030)), 0.0055, rope, (0, 0, 1), 5)
        ball = w.part(lambda P, c=c: egg(0.140, 0.165, 0.136)(P - c) + 0.0060 * np.abs(np.cos((P[:, 1] - c[1]) * np.pi / 0.058)) ** 3, c - A(0.155, 0.175, 0.15), c + A(0.155, 0.175, 0.15), w.dye(("a", "b", "pale")[i]), 1500, 0.0062)
        for k in range(-2, 3): yy = k * 0.058; r = 0.1365 * np.sqrt(max(0, 1 - (yy / 0.165) ** 2)); w.cord(c + ring(r, yy)[::4], 0.0045, w.dye("dark", THREAD), (0, 1, 0), 5)
        for s in (-1, 1): solid(w, drum(0.050, 0.030, 0.010), c + A(0, 0.160 * s, 0), (0.05, 0.016, 0.05), w.dye(GOLD), 220, 0.0045)
        tassel(w, c - A(0, 0.168, 0), 0.115, 0.018, w.dye("b" if i != 1 else "a", THREAD), w.dye(GOLD), 6)


@prop
def guitar(w):
    a_, b_, dark, pale = dyes(w); oak = w.dye("9a5634", WOOD); gold = w.dye("e9a45c", WOOD)
    for e in ((0.176, 0.012, 0.129), (-0.176, 0.012, 0.129), (0, 0.010, -0.210)): rod(w, (0, 0.472, -0.118), e, 0.017, oak, 160)
    o, B = A(-0.042, 0.04, 0.055), turn(x=-12) @ turn(z=-8); half = A((0, 0.0), (0.110, 0.006), (0.185, 0.070), (0.200, 0.170), (0.160, 0.255), (0.118, 0.315), (0.132, 0.385), (0.140, 0.440), (0.100, 0.500), (0.0, 0.512)); s = spline(np.concatenate([half, half[-2:0:-1] * A(-1, 1), half[:1]]), 90)[:-1]; body = w.part(at(slab(s, 0.105, 0.016, 0.010), o, B), o + A(-0.30, -0.06, -0.25), o + A(0.30, 0.55, 0.16), a_, 2400, 0.0062)
    put = lambda p: o + A(*p) @ B.T; out = B[:, 2]
    for k in (1, -1): line = o + np.c_[s * 0.90 + A(0, 0.024), np.full(len(s), 0.3 * k)].astype(F) @ B.T; w.sew(body, w.drop(body.f, line, -out * k), True, gap=0.044, length=0.040, thick=0.0052)
    top = w.drop(body.f, put((0, 0.325, 0.4)), -out)[0]; h = float((top - o) @ out)
    solid(w, lambda P: np.hypot(np.hypot(P[:, 0], P[:, 1]) - 0.070, P[:, 2]) - 0.013, put((0, 0.325, h)), (0.09, 0.09, 0.09), b_, 420, 0.005, basis=B); solid(w, egg(0.064, 0.064, 0.010), put((0, 0.325, h)), 0.066, w.dye("2c1a26"), 160, 0.006, 0.0, B)
    solid(w, block(0.062, 0.48, 0.042, 0.014), put((0, 0.640, h - 0.020)), (0.24, 0.26, 0.24), oak, 320, 0.006, 0.0, B); solid(w, block(0.118, 0.165, 0.048, 0.020, 0.004), put((0, 0.890, h - 0.030)), (0.11, 0.11, 0.07), b_, 420, 0.0055, basis=B); solid(w, block(0.150, 0.032, 0.026, 0.010), put((0, 0.135, h + 0.008)), (0.09, 0.05, 0.05), oak, 160, 0.005, 0.0, B)
    for i in range(7): solid(w, block(0.064, 0.006, 0.006, 0.0025), put((0, 0.46 + i * 0.05, h + 0.003)), (0.036, 0.016, 0.012), brass(w), 30, 0.003, 0.0, B)
    for i in range(4): x = (i - 1.5); w.cord(A(put((x * 0.018, 0.132, h + 0.022)), put((x * 0.016, 0.5, h + 0.013)), put((x * 0.013, 0.84, h + 0.002))), 0.0026, w.dye("fff6dc", SATIN), out, 4)
    for s2 in (-1, 1):
        for i in range(3): q = put((0.074 * s2, 0.845 + i * 0.045, h - 0.030)); solid(w, egg(0.017, 0.013, 0.013), q, 0.018, pearl(w), 90, 0.0032, 0.0, B)
        flower(w, w.drop(body.f, put((0.120 * s2, 0.160, 0.4)), -out)[0], out, 0.050, b_, brass(w), 5, tris=300)


@prop
def plush_dino(w):
    a_, b_, dark, pale = dyes(w); body_f = join(0.045, at(egg(0.262, 0.280, 0.225), (0, 0.290, -0.035)), *[tube([(0.17 * s, 0.13, 0.05, 0.120), (0.245 * s, 0.128, 0.18, 0.122), (0.270 * s, 0.125, 0.265, 0.108)], 12) for s in (-1, 1)], *[tube([(0.19 * s, 0.43, 0.02, 0.080), (0.275 * s, 0.335, 0.09, 0.082), (0.255 * s, 0.255, 0.165, 0.074)], 12) for s in (-1, 1)]); body = w.part(body_f, (-0.41, -0.005, -0.29), (0.41, 0.60, 0.40), a_, 4200, 0.0085)
    w.patch(body, oval(0.33, 0.36), (0, 0.265, 0.6), (0, 0, 1), pale, tris=620, voxel=0.006, gap=0.036, length=0.034, thick=0.010)
    for s in (-1, 1): w.patch(body, oval(0.135, 0.145), (0.272 * s, 0.128, 0.7), (0.06 * s, 0, 1), b_, tris=260, gap=0.030, length=0.026, thick=0.009)
    for z in (-0.5,): w.sew(body, w.drop(body_f, A(*[(0, y, z) for y in np.linspace(0.10, 0.45, 40)]), (0, 0, 1)), False, gap=0.040, length=0.040, thick=0.0050)
    bow(w, (0, 0.395, 0.215), (0, 0.15, 1), 0.120, b_, dark)
    c, B = A(0, 0.600, 0.020), turn(y=9) @ turn(x=8) @ turn(z=-4); put = lambda x, y, z: c + B @ A(x, y, z); out = B[:, 2]
    frill = solid(w, slab(blossom(0.325, 10, 0.12, 120), 0.050, 0.020, 0.010), put(0, 0.035, -0.085), (0.34, 0.34, 0.10), dark, 1500, 0.0075, basis=B); e = blossom(0.285, 10, 0.12, 120)
    w.sew(frill, w.drop(frill.f, put(0, 0.035, 0.5) + np.c_[e, 0 * e[:, 0]].astype(F) @ B.T, -out), True, gap=0.046, length=0.040, thick=0.0056)
    head_f = lambda P: join(0.05, egg(0.240, 0.215, 0.190), at(egg(0.148, 0.100, 0.105), (0, -0.070, 0.165)))((P - c) @ B); head = w.part(head_f, c - A(0.28, 0.25, 0.24), c + A(0.28, 0.25, 0.31), a_, 2800, 0.0072)
    muzzle = w.part(lambda P: smax(smax(head_f(P) - 0.006, -head_f(P) - 0.006, 0.004), 0.155 + 0.3 * ((P - c) @ B)[:, 1] + 0.8 * ((P - c) @ B)[:, 0] ** 2 - ((P - c) @ B)[:, 2] + 0.02, 0.008), c - A(0.22, 0.22, 0.10), c + A(0.22, 0.14, 0.31), pale, 900, 0.006)
    for s in (-1, 1):
        e = w.drop(head_f, put(0.125 * s, 0.035, 0.5), -out)[0]; n = unit(out + B[:, 0] * 0.45 * s); E = aim(n); solid(w, egg(0.036, 0.043, 0.020), e, 0.044, w.dye(INK, POLISHED), 320, 0.004, 0.0, E); solid(w, egg(0.011, 0.012, 0.006), e + E @ A(-0.010, 0.016, 0.017), 0.013, pearl(w), 70, 0.0024, 0.0, E); q = w.drop(head_f, put(0.175 * s, -0.030, 0.5), -out)[0]; solid(w, egg(0.030, 0.020, 0.008), q, 0.031, w.dye("ff8c88"), 100, 0.0042, 0.0, aim(unit(out + B[:, 0] * 0.7 * s)))
        q = w.drop(muzzle.f, put(0.045 * s, -0.045, 0.6), -out)[0]; solid(w, egg(0.011, 0.014, 0.006), q, 0.015, dark, 60, 0.003, 0.0, B)
        horn = upright(B @ A(0.30 * s, 1, 0.45)); solid(w, turned([(0, 0.046), (0.05, 0.040), (0.12, 0.022), (0.165, 0.006)], 0.010), put(0.105 * s, 0.135, 0.110), 0.175, w.dye(MILK), 420, 0.0055, basis=horn)
    solid(w, turned([(0, 0.032), (0.04, 0.022), (0.085, 0.005)], 0.008), put(0, 0.030, 0.205), 0.09, w.dye(MILK), 260, 0.0045, basis=upright(B @ A(0, 0.8, 0.7))); m = np.linspace(-0.055, 0.055, 9); w.cord(w.drop(muzzle.f, A(*[put(x, -0.098 - 0.016 * np.cos(x * 28), 0.6) for x in m]), -out) + out * 0.003, 0.0044, w.dye(INK, THREAD), out, 5)


@prop
def petal_path(w):
    colors = dyes(w); f = lambda P: smax(egg(0.042, 0.5, 0.027)(P * A(1, 0, 1)), np.abs(P[:, 1] - 2.4 * P[:, 0] ** 2 - 3.0 * P[:, 2] ** 2) - 0.0028, 0.003) * 0.8
    many(w, f, (0.044, 0.012, 0.030), colors[0], [(turn(y=i * 137) @ turn(z=(i * 53) % 9 - 4), A(i * 0.0278 - 0.665, 0.006 + 0.003 * (i % 3 == 0), 0.136 * np.sin(i * 0.19) + 0.095 * np.sin(i * 4.4)), colors[i % 4], 0.85 + 0.3 * ((i * 7) % 5) / 4) for i in range(49)], 90, 0.0042, 0.0)


@prop
def flower_arch(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); t = np.linspace(0, np.pi, 15); path = np.concatenate([A((-0.855, 0.10, 0), (-0.855, 0.5, 0), (-0.855, 0.9, 0)), np.stack([-0.855 * np.cos(t), 1.245 + 0.508 * np.sin(t), 0 * t], 1).astype(F), A((0.855, 0.9, 0), (0.855, 0.5, 0), (0.855, 0.10, 0))])
    for k in (0, 1): u = spline(path, 150); a = np.linspace(0, 60, 150) + np.pi * k; n = np.gradient(u, axis=0); n = np.stack([unit(x) for x in n]); side = np.stack([-n[:, 1], n[:, 0], 0 * a], 1); w.cord(u + side * np.cos(a)[:, None] * 0.020 + np.outer(np.sin(a), A(0, 0, 1)) * 0.020, 0.024, w.dye((LEAF, "6b9a52")[k], THREAD), (0, 0, 1), 6)
    for s in (-1, 1):
        pot = w.part(at(turned([(0, 0.170), (0.04, 0.172), (0.14, 0.140), (0.185, 0.130), (0.20, 0.145), (0.235, 0.145)], 0.016), (0.84 * s, 0, 0)), (0.84 * s - 0.19, -0.005, -0.19), (0.84 * s + 0.19, 0.25, 0.19), dark, 700, 0.007); w.sew(pot, w.drop(pot.f, A(0.84 * s, 0, 0) + ring(0.4, 0.035), inward()), True, gap=0.044, length=0.036, thick=0.0050); bow(w, (0.84 * s, 0.165, 0.146), (0, 0, 1), 0.120, b_, a_)
    line = resample(path[1:-1], 0.172, False); heads, green = [], []; cols = (b_, a_, pale, milk)
    for i, c in enumerate(line):
        out = A(0.25 * np.sin(i * 2.1), 0.15 * np.cos(i * 1.7), 1); heads.append((c + A(0, 0, 0.040), out, cols[(i * 3 + i // 4) % 4], 0.108 if i % 2 else 0.094))
        for k in (-1, 1): d = unit(line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]); side = A(-d[1], d[0], 0) * k; v = unit(side + d * 0.5 + A(0, 0, 0.35)); green.append((np.stack([np.cross(v, A(0, 0, 1)) / np.linalg.norm(np.cross(v, A(0, 0, 1))), v, np.cross(np.cross(v, A(0, 0, 1)) / np.linalg.norm(np.cross(v, A(0, 0, 1))), v)], 1).astype(F), c + side * 0.01 + d * 0.085 * k, w.dye((LEAF, PEA)[(i + (k > 0)) % 2]), 1.05))
    small = [(c + A(0.055 * (-1) ** i, 0.086, 0.045), A(0.3 * (-1) ** i, 0, 1), cols[(i + 1) % 4], 0.052) for i, c in enumerate(line[:-1]) if i % 2 == 0]
    blooms(w, heads + small, tris=520); leaves(w, green, 0.15, 0.040, 130)


@prop
def cushion_pile(w):
    a_, b_, dark, pale = dyes(w); cushion(w, (-0.029, 0.080, 0), 12, dark, pale); cushion(w, (0, 0.222, 0), -16, b_, pale, yarn="d63a5e"); top = cushion(w, (0.029, 0.364, 0), 5, a_, pale)
    flat = lambda P: top.f(P); petal = spline(A((0, 0.035), (0.036, 0.09), (0.028, 0.15), (0, 0.175), (-0.028, 0.15), (-0.036, 0.09), (0, 0.035)), 26)[:-1]
    for i in range(8): w.patch(top, petal, (0.029, 0.8, 0), (0, 1, 0), b_ if i % 2 else pale, turned_=45 * i, up=(0, 0, -1), tris=110, sew=False, thick=0.006)
    w.button(w.drop(top.f, A((0.029, 0.8, 0)), (0, -1, 0))[0] + A(0, 0.004, 0), (0, 1, 0), 0.040, brass(w))


# ------------------------------------------------------------------ on a table

def bunch(w, R, c, s, y):
    """Seven flowers around one, with leaves between."""
    a_, b_, dark, pale = dyes(w); cols = [a_, b_, w.dye(PINK), w.dye(AMBER), pale, a_, b_, w.dye(PINK)]; c = A(*c); heads, green = [], []
    for i in range(8):
        t = 2 * np.pi * i / 7; q = A(np.sin(t) * 0.165, y + 0.135 + 0.039 * (i % 3), np.cos(t) * 0.165) if i < 7 else A(0, y + 0.270, 0); way = unit(A(np.sin(t) * 0.85, 0.75, np.cos(t) * 0.85)) if i < 7 else A(0, 1, 0.1); heads.append((c + R @ q * s, R @ way, cols[i], (0.098 if i % 2 else 0.090) * s)); w.cord(A(c + R @ A(0, y - 0.03, 0) * s, c + R @ (q * A(0.6, 0.5, 0.6) + A(0, y * 0.5 - 0.0, 0)) * s, c + R @ (q - way * 0.03) * s), 0.0085 * s, w.dye(LEAF, THREAD), R[:, 2], 5)
    for i in range(11): t = 360 * (i + 0.5) / 11; B = R @ turn(y=t) @ turn(x=(68, 48, 58)[i % 3]); green.append((B, c + R @ A(np.sin(np.radians(t)) * 0.075, y + 0.035 + 0.02 * (i % 3), np.cos(np.radians(t)) * 0.075) * s, w.dye((LEAF, PEA)[i % 2]), 1.15 * s + 0.1))
    blooms(w, heads, tris=640); leaves(w, green, 0.165, 0.042)


@prop
def vase(w):
    a_, b_, dark, pale = dyes(w); s = 0.77; f = turned([(0, 0.088), (0.035, 0.110), (0.110, 0.141), (0.170, 0.105), (0.205, 0.086), (0.236, 0.108)], 0.012); body = w.part(f, (-0.16, -0.005, -0.16), (0.16, 0.25, 0.16), dark, 1500, 0.0055); w.sew(body, w.drop(f, ring(0.4, 0.110), inward()), True, "run", gap=0.038, length=0.025, thick=0.0042)
    w.part(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 2]) - 0.100, P[:, 1] - 0.232) - 0.014, (-0.13, 0.21, -0.13), (0.13, 0.255, 0.13), b_, 560, 0.005)
    for k in range(6): t = 2 * np.pi * k / 6 + 0.3; d = A(np.cos(t), 0, np.sin(t)); solid(w, egg(0.014, 0.014, 0.006), w.drop(f, d * 0.4 + A(0, 0.062, 0), -d)[0], 0.015, pale, 60, 0.0034, 0.0, aim(d))
    bow(w, (0, 0.178, 0.104), (0, 0, 1), 0.085, a_, b_); bunch(w, turn(y=-9), (0, 0, 0), s, 0.285)


@prop
def bouquet(w):
    a_, b_, dark, pale = dyes(w); R = turn(y=39) @ turn(x=-38); c = A(0.075, 0.070, 0.095); s = 0.72
    def wrap(P): q = (P - c) @ R / s; r, t = np.hypot(q[:, 0], q[:, 2]), np.arctan2(q[:, 2], q[:, 0]); y = np.clip(q[:, 1], -0.02, 0.33); wall = 0.040 + 0.60 * np.clip(y - 0.03, 0, 1) ** 1.15; return smax(np.abs(r - wall - 0.012 * np.cos(t * 7) * y / 0.28) * 0.8 - 0.0085, np.maximum(0.0 - q[:, 1], q[:, 1] - 0.265 - 0.022 * np.cos(t * 7)), 0.008) * s
    h = np.abs(R) @ A(0.25, 0.32, 0.25) * s; cone = w.part(wrap, c - h * A(1, 0.75, 1), c + h * A(1.1, 1.1, 1.1), pale, 1700, 0.0062, 0.0006); w.cord(c + np.stack([np.cos(RING[::4]) * 0.050, 0 * RING[::4] + 0.055, np.sin(RING[::4]) * 0.050], 1).astype(F) @ R.T * 1.0, 0.009, w.dye("b", THREAD), R[:, 1], 6)
    bow(w, c + R @ A(0, 0.075, 0.066), R @ A(0, 0.25, 1), 0.095, a_, b_)
    for i in range(7): t = i * 0.9; e = A(np.cos(t) * 0.018, 0, np.sin(t) * 0.018); w.cord(A(c + R @ (e + A(0, 0.05, 0)), c + R @ (e * 1.2 + A(0, -0.02, 0)), c + R @ (e * 1.9 + A(0, -0.085, 0))), 0.0070, w.dye(LEAF, THREAD), R[:, 2], 5)
    bunch(w, R, c, s, 0.150)


@prop
def cake_tower(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye("fff5e0"); plate = solid(w, lambda P: smax(drum(0.240, 0.030, 0.012)(P) + 0.004 * np.cos(np.arctan2(P[:, 2], P[:, 0]) * 20), P[:, 1] - 0.02, 0.01), (0, 0.016, 0), (0.25, 0.018, 0.25), dark, 620, 0.007); w.sew(plate, w.drop(plate.f, ring(0.224, 0.3), (0, -1, 0)), True, gap=0.040, length=0.030, thick=0.0042)
    for i in range(3):  # Each tier is a piece of its own, so they can be stacked.
        r, y = 0.204 - i * 0.050, 0.030 + i * 0.146; w.piece(f"tier{i}", (0, y, 0)); tier = solid(w, drum(r, 0.144, 0.016), (0, y + 0.072, 0), (r, 0.073, r), (a_, pale, a_)[i], 760, 0.0065)
        def icing(P, r=r, y=y): t = np.arctan2(P[:, 2], P[:, 0]); R_ = np.hypot(P[:, 0], P[:, 2]); low = y + 0.120 - 0.040 * np.abs(np.cos(t * (5 - i) + i)) ** 1.5; return smax(smax(R_ - r - 0.013, P[:, 1] - y - 0.160, 0.018), low - P[:, 1], 0.010)
        w.part(icing, (-r - 0.03, y + 0.06, -r - 0.03), (r + 0.03, y + 0.17, r + 0.03), milk, 1300, 0.0062, 0.0004); n = int(2 * np.pi * (r + 0.006) / 0.030); pearls = [(I, A(np.cos(t) * (r + 0.006), y + 0.012, np.sin(t) * (r + 0.006)), b_, 1.0) for t in np.arange(n) * 2 * np.pi / n]
        w.sew(tier, w.drop(tier.f, ring(0.4, y + 0.050), inward()), True, "run", gap=0.040, length=0.026, thick=0.0044)
        for k in range(3 - i): t = 1.15 + 1.1 * i + k * 2 * np.pi / (3 - i); d = A(np.cos(t), 0, np.sin(t)); flower(w, d * (r + 0.014) + A(0, y + 0.112, 0), d + A(0, 0.25, 0), 0.050, b_, w.dye("dark", POLISHED), 5, tris=260)
        many(w, egg(0.0165, 0.0155, 0.0165), 0.017, b_, pearls, 50, 0.0042, 0.0)
    w.piece("topper", (0, 0.468, 0))
    for x in (-0.028, 0.034): w.cord(A((x * 1.2, 0.45, 0), (x * 1.2, 0.49, 0), (x * 1.2, 0.515, 0)), 0.0050, w.dye(GOLD, SATIN), (0, 0, 1), 5)
    letters(w, (0, 0.540, 0), I, 1.05, w.dye("dark"), 0.024)


@prop
def cupcakes(w): sweets(w, True)
@prop
def pan_dulce(w): sweets(w, False)


def sweets(w, cakes):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); r_ = lambda P: np.hypot(P[:, 0], P[:, 2]); t_ = lambda P: np.arctan2(P[:, 2], P[:, 0]); f = lambda P: smax(r_(P) - 0.240 - 0.006 * np.cos(t_(P) * 12), np.abs(P[:, 1] - 0.014 - 0.034 * np.clip((r_(P) - 0.15) / 0.09, 0, 1) ** 1.5) - 0.010, 0.010) * 0.9; plate = w.part(f, (-0.255, -0.003, -0.255), (0.255, 0.07, 0.255), a_, 1100, 0.0065); w.sew(plate, w.drop(f, ring(0.220, 0.3), (0, -1, 0)), True, "run", gap=0.042, length=0.028, thick=0.0046)
    brown = w.dye("a9613a"); cols = [pale, milk, a_, b_, brown]; spots = []
    if cakes:
        w.part(turned([(0.01, 0.050), (0.03, 0.030), (0.10, 0.020), (0.13, 0.030), (0.16, 0.020), (0.212, 0.026)], 0.008), (-0.06, 0, -0.06), (0.06, 0.225, 0.06), dark, 320, 0.005); top = solid(w, drum(0.158, 0.022, 0.010), (0, 0.222, 0), (0.16, 0.012, 0.16), b_, 620, 0.006); w.sew(top, ring(0.157, 0.222), True, gap=0.034, length=0.026, thick=0.0038)
        for i in range(8): n, r, y = (5, 0.158, 0.026) if i < 5 else (3, 0.082, 0.234); t = 2 * np.pi * i / n; spots.append((turn(y=i * 68), A(np.sin(t) * r, y, np.cos(t) * r), cols[i % 5], 1.0))
        cup = lambda P: smax(r_(P) - 0.044 - 0.25 * P[:, 1] - 0.0030 * np.cos(t_(P) * 16), np.abs(P[:, 1] - 0.034) - 0.034, 0.006); many(w, lambda P: cup(P), (0.07, 0.075, 0.07), dark, [(B, c, dark, s) for B, c, d, s in spots], 420, 0.0046, 0.0)
        def swirl(P): y = P[:, 1] - 0.066; k = np.clip(y / 0.085, 0, 1); R = 0.066 * (1 - k ** 1.5) + 0.004; return smax(r_(P) - R - 0.0065 * np.sin(y * 210 - t_(P) * 1.0), np.maximum(-y - 0.004, y - 0.086), 0.010) * 0.75
        many(w, swirl, (0.078, 0.158, 0.078), pale, spots, 640, 0.0044, 0.0004); many(w, egg(0.018, 0.018, 0.018), 0.019, w.dye(ROSE, POLISHED), [(I, c + A(0, 0.160, 0), w.dye(ROSE, POLISHED), 1.0) for B, c, d, s in spots], 110, 0.0036, 0.0)
    else:
        for i in range(5): t = 2 * np.pi * i / 5; spots.append((turn(y=i * 68), A(np.sin(t) * 0.140, 0.026, np.cos(t) * 0.140), cols[i], 1.0))
        bun = w.dye("d98a45"); dome = egg(0.094, 0.090, 0.094); many(w, lambda P: smax(dome(P), -P[:, 1], 0.020), (0.096, 0.094, 0.096), bun, [(B, c, bun, s) for B, c, d, s in spots], 420, 0.0055)
        def shell(P):  # Sugar paste, scored like a seashell.
            q = P - A(-0.062, 0, 0); t = np.arctan2(q[:, 2], q[:, 0]); groove = np.minimum(np.abs(((t * 5.2 + 0.5) % 1.0) - 0.5) * 2, 1); return smax(smax(dome(P) - 0.0085 + 0.0075 * np.exp(-(groove / 0.22) ** 2), -dome(P) - 0.006, 0.004), 0.030 - P[:, 1] + 0.004 * np.sin(np.arctan2(P[:, 2], P[:, 0]) * 14), 0.008)
        many(w, shell, (0.106, 0.106, 0.106), pale, spots, 1100, 0.0045, 0.0003)


@prop
def candles(w):
    a_, b_, dark, pale = dyes(w)
    for i, (x, z) in enumerate(((-0.088, -0.066), (0.084, -0.048), (0.005, 0.083))): candle(w, (x, 0, z), 0.273 - i * 0.059, 0.077, (a_, pale, dark)[i], b_)


def photo(w, c, B, s, frame, kind):
    """A felt frame with somebody in it. s is its width in meters over a third."""
    a_, b_, dark, pale = dyes(w); c = A(*c); put = lambda x, y, z: c + B @ A(x, y, z) * s; f = at(block(0.329 * s, 0.347 * s, 0.032 * s, 0.012 * s, 0.003 * s), c, B); h = np.abs(B) @ A(0.175, 0.185, 0.03) * s + 0.006; card = w.part(f, c - h, c + h, frame, 620 if s > 0.8 else 320, 0.0062 * max(s, 0.75)); w.patch(card, round_rect(0.262 * s, 0.262 * s, 40, 9), put(0, 0.008, 0.3), B[:, 2], w.dye("fff5e0", SHORT), up=B[:, 1], tris=160, gap=0.030, length=0.022, thick=0.004)
    e = dense(round_rect(0.300 * s, 0.318 * s, 60, 12), 0.01); 
    if kind == 1: flower(w, put(0, 0.012, 0.028), B[:, 2], 0.098 * s, a_, brass(w), 6, up=B[:, 1], tris=320)
    elif kind == 3: letters(w, put(0, 0.012, 0.030), B, 1.15 * s, dark, 0.014)
    else: stego(w, put(0.002, 0.006, 0.036), B @ turn(z=9 - kind * 6), 0.98 * s, w.dye("7f9a4e" if kind == 0 else "dark"), w.dye("e8703a" if kind == 0 else PINK), w.dye(INK, POLISHED))
    return card, put


@prop
def photo_frame(w):
    a_, b_, dark, pale = dyes(w); B = turn(x=-16); rod(w, (0, 0.228, -0.045), (0, 0.010, -0.150), 0.014, w.dye("9a5634", WOOD)); card, put = photo(w, (0, 0.177, 0.026), B, 1.0, a_, 0); e = dense(round_rect(0.425, 0.445, 60, 8), 0.01); line = put(0, 0, 0) + np.c_[e, 0 * e[:, 0]].astype(F) @ B.T; w.sew(card, w.drop(card.f, line, unit(put(0, 0, 0) - line)), True, gap=0.034, length=0.034, thick=0.0046)
    bow(w, put(-0.088, 0.062, 0.066), B[:, 2], 0.034, b_, dark); flower(w, put(0.132, -0.118, 0.024), B[:, 2], 0.066, b_, w.dye("dark", POLISHED), 6, up=B[:, 1], tris=420)


@prop
def tiara_cushion(w):
    a_, b_, dark, pale = dyes(w); gold = w.dye(GOLD, SATIN); cushion(w, (0, 0.062, 0), 0, a_, b_, (0.47, 0.125, 0.40)); y0 = 0.104; r = 0.132; w.part(lambda P: smax(np.abs(np.hypot(P[:, 0], P[:, 2]) - r) - 0.0085, np.abs(P[:, 1] - y0 - 0.018) - 0.018, 0.007), (-0.15, y0 - 0.01, -0.15), (0.15, y0 + 0.045, 0.15), brass(w), 900, 0.0048, 0.0); gems, tips = [], []
    for i in range(9):
        t = 2 * np.pi * i / 9; h = 0.150 if i == 0 else (0.118 if i in (1, 8) else 0.098); d = A(np.sin(t), 0, np.cos(t)); side = A(d[2], 0, -d[0]); top = d * r * 1.02 + A(0, y0 + 0.032 + h, 0)
        for s in (-1, 1): w.cord(A(d * r + side * 0.046 * s + A(0, y0 + 0.030, 0), d * r * 1.03 + side * 0.026 * s + A(0, y0 + 0.035 + h * 0.5, 0), top), 0.0068, gold, d, 6)
        tips.append((I, top + A(0, 0.008, 0), pearl(w), 1.25 if i == 0 else 1.0)); gems.append((aim(d), d * (r + 0.006) + A(0, y0 + 0.030 + h * 0.36, 0), w.dye("dark" if i % 2 else "a", POLISHED), 1.5 if i == 0 else 1.0)); gems.append((aim(d), d * (r + 0.008) + side * 0.046 + A(0, y0 + 0.018, 0), pearl(w), 0.55))
    many(w, egg(0.013, 0.013, 0.013), 0.014, pearl(w), tips, 80, 0.003, 0.0); many(w, egg(0.014, 0.018, 0.009), 0.019, w.dye("a", POLISHED), gems, 90, 0.003, 0.0)


@prop
def heels_box(w):
    a_, b_, dark, pale = dyes(w); tray = w.part(lambda P: smax(at(block(0.515, 0.110, 0.372, 0.018, 0.004), (0, 0.056, 0))(P), -at(block(0.470, 0.12, 0.328, 0.014), (0, 0.088, 0))(P), 0.008), (-0.27, -0.005, -0.20), (0.27, 0.12, 0.20), a_, 1300, 0.0062); g = at(block(0.515, 0.110, 0.372, 0.018, 0.004), (0, 0.056, 0)); w.sew(tray, w.around(g, (0, 0.094, 0), (0, 1, 0), from_=(0, 0, 1), many=240), True, gap=0.036, length=0.030, thick=0.0042)
    w.part(lambda P: smax(np.maximum(np.abs(P[:, 0]) - 0.232, np.abs(P[:, 2]) - 0.160), np.abs(P[:, 1] - 0.046 - 0.010 * np.sin(P[:, 0] * 38 + P[:, 2] * 17) * np.cos(P[:, 2] * 41 - P[:, 0] * 11)) - 0.006, 0.006) * 0.8, (-0.24, 0.02, -0.17), (0.24, 0.07, 0.17), w.dye("fff5e0", SHORT), 620, 0.0065)
    side = A((-0.176, 0.238), (-0.150, 0.222), (-0.112, 0.150), (-0.02, 0.083), (0.064, 0.054), (0.110, 0.078), (0.168, 0.062), (0.203, 0.030), (0.185, 0.006), (0.055, 0.004), (-0.030, 0.050), (-0.074, 0.098), (-0.125, 0.108), (-0.143, 0.004), (-0.169, 0.004), (-0.174, 0.120), (-0.195, 0.170)); pink = w.dye("ff7fae", SATIN); sole = outline(side)
    def shoe(P): q = P; wide = np.interp(q[:, 0], (-0.19, -0.13, -0.05, 0.08, 0.15, 0.20), (0.028, 0.032, 0.030, 0.050, 0.050, 0.026)) * np.where((q[:, 0] < -0.10) & (q[:, 1] < 0.095), 0.55, 1); return smin(smax(sole(q[:, :2]), np.abs(q[:, 2]) - wide, 0.022), at(egg(0.078, 0.042, 0.048), (0.122, 0.042, 0))(q), 0.016) * 0.85
    R = turn(y=-7); s = 0.97; places = (A(0.008, 0.050, -0.078), A(0.020, 0.050, 0.078)); many(w, shoe, (0.215, 0.25, 0.06), pink, [(R, c, pink, s) for c in places], 1700, 0.0048, 0.0004)
    for c in places:
        line = A(*[(x, y + 0.006, 0) for x, y in ((-0.146, 0.218), (-0.110, 0.158), (-0.02, 0.090), (0.055, 0.066))]); 
        for e in (-0.012, 0.012): w.cord(c + (line + A(0, 0, e)) @ R.T * s, 0.0032, w.dye("pale", THREAD), (0, 1, 0), 4)
        bow(w, c + R @ A(0.120, 0.090, 0) * s, R @ A(0.35, 1, 0.5), 0.046, b_, w.dye(MILK))
    bow(w, (0, 0.066, 0.196), (0, 0, 1), 0.080, b_, w.dye(MILK))


@prop
def teacups(w):
    a_, b_, dark, pale = dyes(w); r_ = lambda P: np.hypot(P[:, 0], P[:, 2])
    for i in (0, 1):
        c = A((i * 2 - 1) * 0.134, 0, i * 0.049 - 0.026); d = (pale, a_)[i]; s = i * 2 - 1; saucer = w.part(at(lambda P: smax(r_(P) - 0.126 - 0.003 * np.cos(np.arctan2(P[:, 2], P[:, 0]) * 10), np.abs(P[:, 1] - 0.010 - 0.016 * np.clip(r_(P) / 0.126, 0, 1) ** 2.5) - 0.0075, 0.007) * 0.9, c), c - A(0.135, 0.003, 0.135), c + A(0.135, 0.04, 0.135), b_, 620, 0.0052); w.sew(saucer, w.drop(saucer.f, c + ring(0.110, 0.3), (0, -1, 0)), True, "run", gap=0.034, length=0.022, thick=0.0038)
        wall = lambda y: np.interp(y, (0.014, 0.03, 0.07, 0.11, 0.155), (0.046, 0.062, 0.082, 0.091, 0.096)); cup = lambda P: smax(smax(r_(P) - wall(P[:, 1]), np.maximum(0.014 - P[:, 1], P[:, 1] - 0.152), 0.010), -smax(r_(P) - wall(P[:, 1]) + 0.013, 0.03 - P[:, 1], 0.01), 0.006) * 0.9; body = w.part(at(cup, c), c + A(-0.105, 0.01, -0.105), c + A(0.105, 0.165, 0.105), d, 1100, 0.005)
        t = np.linspace(0, 2 * np.pi, 31); w.cord(c + np.stack([np.cos(t) * 0.089, 0 * t + 0.153, np.sin(t) * 0.089], 1).astype(F), 0.0095, w.dye("b", THREAD), (0, 1, 0), 6); w.part(at(tube([(0.078 * s, 0.122, 0, 0.013), (0.120 * s, 0.126, 0, 0.013), (0.132 * s, 0.088, 0, 0.013), (0.108 * s, 0.058, 0, 0.012), (0.070 * s, 0.056, 0, 0.012)], 20), c), c + A(min(0.06 * s, 0.15 * s), 0.035, -0.02), c + A(max(0.06 * s, 0.15 * s), 0.15, 0.02), d, 420, 0.0045)
        solid(w, drum(0.080, 0.010, 0.004), c + A(0, 0.136, 0), (0.081, 0.006, 0.081), w.dye("a8623a", SHORT), 160, 0.0055, 0.0); sw = np.linspace(0, 11, 34); w.cord(c + np.stack([np.cos(sw) * 0.0045 * sw, 0 * sw + 0.143, np.sin(sw) * 0.0045 * sw], 1).astype(F), 0.0042, w.dye("fff2cd", THREAD), (0, 1, 0), 4); flower(w, c + A(0, 0.088, 0.086), (0, -0.15, 1), 0.038, dark if i == 0 else w.dye(MILK), brass(w), 5, tris=220)


@prop
def doily(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); yarn = w.dye(MILK, THREAD); up = dict(up=(0, 0, -1)); disc = solid(w, drum(0.186, 0.006, 0.002), (0, 0.0035, 0), (0.188, 0.004, 0.188), milk, 260, 0.005, 0.0)
    for i in range(16): t = 2 * np.pi * i / 16; d = A(np.cos(t), 0, np.sin(t)); side = A(-d[2], 0, d[0]); a = np.linspace(-np.pi * 0.96, np.pi * 0.96, 15); w.cord(d * 0.182 + A(0, 0.004, 0) + np.outer(0.032 + 0.032 * np.cos(a), d).astype(F) + np.outer(0.034 * np.sin(a), side).astype(F), 0.0042, yarn, (0, 1, 0), 4)
    for r, n in ((0.176, 24), (0.095, 14)): t = np.linspace(0, 2 * np.pi, n * 6 + 1); w.cord(np.stack([np.cos(t) * (r + 0.007 * np.abs(np.sin(t * n / 2))), 0 * t + 0.0075, np.sin(t) * (r + 0.007 * np.abs(np.sin(t * n / 2)))], 1).astype(F), 0.0030, w.dye("dark" if r > 0.1 else "b", THREAD), (0, 1, 0), 4)
    w.patch(lambda P: P[:, 1] - 0.0065, ring_of_(0.145), (0, 0.4, 0), (0, 1, 0), pale, tris=200, voxel=0.005, thick=0.0015, gap=0.028, length=0.018, **up); w.patch(lambda P: P[:, 1] - 0.0080, blossom(0.085, 6), (0, 0.4, 0), (0, 1, 0), milk, tris=180, voxel=0.004, thick=0.0015, gap=0.024, length=0.016, color=GOLD, **up); solid(w, egg(0.022, 0.003, 0.022), (0, 0.0105, 0), 0.023, b_, 60, 0.0035, 0.0)


def jar(w, glass, fill):
    """A stuffed jar with a cloth tied over the lid."""
    a_, b_, dark, pale = dyes(w); solid(w, drum(0.142, 0.036, 0.014), (0, 0.019, 0), (0.144, 0.019, 0.144), dark, 420, 0.006); body_f = turned([(0.02, 0.118), (0.05, 0.136), (0.25, 0.136), (0.30, 0.112), (0.33, 0.104)], 0.016); body = w.part(body_f, (-0.15, 0.01, -0.15), (0.15, 0.345, 0.15), glass, 1500, 0.006)
    fill(body_f); t_ = lambda P: np.arctan2(P[:, 2], P[:, 0]); r_ = lambda P: np.hypot(P[:, 0], P[:, 2])
    skirt_ = lambda P: smax(np.abs(r_(P) - np.interp(P[:, 1], (0.270, 0.318, 0.36), (0.160, 0.116, 0.120)) - 0.008 * np.sin(t_(P) * 13) * np.clip((0.33 - P[:, 1]) / 0.05, 0, 1)) - 0.0065, np.maximum(0.272 + 0.006 * np.cos(t_(P) * 13) - P[:, 1], P[:, 1] - 0.345), 0.006) * 0.75; w.part(skirt_, (-0.185, 0.255, -0.185), (0.185, 0.355, 0.185), a_, 1500, 0.0056)
    top_f = at(drum(0.124, 0.048, 0.020), (0, 0.360, 0)); top = w.part(top_f, (-0.135, 0.33, -0.135), (0.135, 0.395, 0.135), b_, 760, 0.0055); w.sew(top, w.drop(top_f, ring(0.4, 0.360), inward()), True, gap=0.034, length=0.032, thick=0.0042); w.cord(ring(0.121, 0.322)[::3], 0.0070, w.dye("pale", THREAD), (0, 1, 0), 6); knob = solid(w, egg(0.046, 0.034, 0.046), (0, 0.397, 0), 0.047, a_, 320, 0.0045); w.button((0, 0.430, 0), (0, 1, 0), 0.018, brass(w)); bow(w, (0, 0.318, 0.134), (0, 0.1, 1), 0.078, pale, dark)


@prop
def jar_lights(w):
    def fill(f):
        luck = w.luck; glow = w.dye("ffd060", GLOW); spots, wings = [], []
        for i in range(24): t = i * 2.39996; y = 0.052 + 0.200 * (i + 0.5) / 24; d = A(np.cos(t), 0, np.sin(t)); q = w.drop(f, d * 0.4 + A(0, y, 0), -d)[0]; spots.append((aim(d), q + d * 0.002, glow, (0.8, 1.15, 0.95)[i % 3])); wings += [(aim(d) @ turn(z=s * 40), q + d * 0.006 + aim(d) @ A(0.014 * s, 0.013, 0), w.dye("dff3f2", SATIN), 1.0) for s in (-1, 1) if i % 3 == 1]
        many(w, egg(0.0165, 0.0165, 0.011), 0.017, glow, spots, 90, 0.0034, 0.0); many(w, egg(0.008, 0.015, 0.003), 0.016, w.dye("dff3f2", SATIN), wings, 36, 0.0028, 0.0)
        for k in range(3): a = np.linspace(-0.5, 0.9, 9) + k * 2.1; w.cord(np.stack([np.cos(a) * 0.137, 0.10 + 0.06 * k + 0.02 * np.sin(a * 5), np.sin(a) * 0.137], 1).astype(F), 0.0024, w.dye("7f9fc0", THREAD), (0, 1, 0), 4)
    jar(w, w.dye("3d5a86"), fill)


@prop
def candy_jar(w):
    def fill(f):
        cols = [w.dye(c, POLISHED) for c in ("a", "b", MILK, PINK, "pale")]; spots, twists = [], []
        for i in range(44): t = i * 2.39996; y = 0.050 + 0.0049 * i; d = A(np.cos(t), 0, np.sin(t)); q = w.drop(f, d * 0.4 + A(0, y, 0), -d)[0]; B = aim(d) @ turn(z=i * 37); spots.append((B, q - d * 0.006, cols[i % 5], (1.0, 0.9, 1.08)[i % 3])); twists += [(B @ turn(z=90 * s), q + B @ A(0.033 * s, 0, 0.008), cols[i % 5], 1.0) for s in (-1, 1) if i % 4 == 0]
        many(w, lambda P: egg(0.029, 0.026, 0.025)(P) + 0.0022 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 3 + np.hypot(P[:, 0], P[:, 1]) * 140), 0.031, cols[0], spots, 130, 0.0042, 0.0); many(w, turned([(-0.010, 0.004), (0.010, 0.013)], 0.002), 0.016, cols[0], twists, 50, 0.003, 0.0)
    jar(w, w.dye("pale"), fill)


def doll(w, c, R, s, dancing):
    """A small dinosaur in a big dress."""
    a_, b_, dark, pale = dyes(w); skin, belly = w.dye("9dbb5c"), w.dye("d3e39a"); c = A(*c); put = lambda x, y, z: c + R @ A(x, y, z) * s; loc = lambda f: (lambda P: f((P - c) @ R / s) * s); t_ = lambda P: np.arctan2(P[:, 2], P[:, 0]); r_ = lambda P: np.hypot(P[:, 0], P[:, 2])
    def box(lo, hi): q = A(*[c + R @ A(x, y, z) * s for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]); return q.min(0) - 0.003, q.max(0) + 0.003
    for (top, bot, r0, r1, n), d in (((0.100, 0.012, 0.090, 0.158, 11), pale), ((0.145, 0.060, 0.070, 0.134, 11), b_), ((0.185, 0.105, 0.052, 0.104, 9), a_)):
        def tier(P, top=top, bot=bot, r0=r0, r1=r1, n=n): k = np.clip((top - P[:, 1]) / (top - bot), 0, 1); return smax(r_(P) - r0 - (r1 - r0) * k ** 0.75 - 0.008 * k * np.sin(t_(P) * n + top * 40), np.maximum(bot + 0.006 * np.cos(t_(P) * n) - P[:, 1], P[:, 1] - top), 0.012) * 0.8
        w.part(loc(tier), *box((-r1 - 0.015, bot - 0.01, -r1 - 0.015), (r1 + 0.015, top + 0.01, r1 + 0.015)), d, 900, 0.0058 * s)
    w.part(loc(at(egg(0.062, 0.062, 0.054), (0, 0.190, 0))), *box((-0.07, 0.12, -0.06), (0.07, 0.26, 0.06)), a_, 420, 0.005 * s)
    for side in (-1, 1): up = dancing and side == 1; line = [(0.045 * side, 0.215, 0, 0.022), (0.090 * side, 0.235 if up else 0.190, 0.01, 0.023), (0.118 * side, 0.290 if up else 0.150, 0.02, 0.025)]; w.part(loc(tube(line, 10)), *box((min(0.02 * side, 0.15 * side), 0.12, -0.03), (max(0.02 * side, 0.15 * side), 0.32, 0.05)), skin, 260, 0.005 * s); w.part(loc(at(egg(0.036, 0.018, 0.046), (0.050 * side, 0.018, 0.120))), *box((0.05 * side - 0.04, 0, 0.07), (0.05 * side + 0.04, 0.04, 0.17)), skin, 160, 0.005 * s)
    h, H = A(0, 0.315, 0), turn(y=0) @ turn(z=5) @ turn(x=4); hp = lambda x, y, z: put(*(h + H @ A(x, y, z))); head = loc(lambda P: join(0.03, egg(0.112, 0.104, 0.096), at(egg(0.078, 0.052, 0.064), (0, -0.030, 0.082)))((P - h) @ H)); out = R @ H @ A(0, 0, 1)
    hd = w.part(head, *box((-0.13, 0.20, -0.11), (0.13, 0.43, 0.16)), skin, 1700, 0.0052 * s); mz = w.part(lambda P: smax(smax(head(P) - 0.004 * s, -head(P) - 0.005 * s, 0.003), (0.064 * s + 0.35 * (((P - c) @ R / s - h) @ H)[:, 1] * s - (((P - c) @ R / s - h) @ H)[:, 2] * s) + 0.02 * s, 0.006), *box((-0.11, 0.22, 0.0), (0.11, 0.38, 0.16)), belly, 500, 0.0048 * s)
    for side in (-1, 1):
        e = w.drop(head, hp(0.056 * side, 0.018, 0.4), -out)[0]; E = aim(unit(out + R @ A(0.45 * side, 0, 0))); solid(w, egg(0.017 * s, 0.022 * s, 0.009 * s), e, 0.023 * s, w.dye(INK, POLISHED), 200, 0.0026 * s, 0.0, E); solid(w, egg(0.0055 * s, 0.006 * s, 0.003 * s), e + E @ A(-0.005, 0.008, 0.0085) * s, 0.006 * s, pearl(w), 50, 0.0015 * s, 0.0, E); q = w.drop(head, hp(0.082 * side, -0.012, 0.4), -out)[0]; solid(w, egg(0.015 * s, 0.010 * s, 0.004 * s), q, 0.016 * s, w.dye("ff8c88"), 70, 0.0028 * s, 0.0, aim(unit(out + R @ A(0.8 * side, 0, 0)))); q = w.drop(mz.f, hp(0.020 * side, -0.014, 0.4), -out)[0]; solid(w, egg(0.0045 * s, 0.006 * s, 0.003 * s), q, 0.007 * s, w.dye(LEAF), 36, 0.0018 * s, 0.0)
    m = np.linspace(-0.030, 0.030, 7); w.cord(w.drop(mz.f, A(*[hp(x, -0.046 - 0.008 * np.cos(x * 50), 0.4) for x in m]), -out) + out * 0.0015, 0.0026 * s, w.dye(INK, THREAD), out, 4)
    spade = spline(A((-0.014, -0.012), (-0.020, 0.008), (0, 0.040), (0.020, 0.008), (0.014, -0.012)), 24) * s; plates = many(w, slab(spade, 0.011 * s, 0.004 * s, 0.003 * s), (0.026 * s, 0.045 * s, 0.014 * s), b_, [(R @ H @ turn(x=-t) @ turn(y=90), hp(0, np.cos(np.radians(t)) * 0.100, -np.sin(np.radians(t)) * 0.092), b_, k) for t, k in ((22, 0.95), (55, 1.1), (88, 1.1), (121, 0.9))], 130, 0.0036 * s, 0.0004); return hp, R @ H


@prop
def music_box(w):
    a_, b_, dark, pale = dyes(w); base_f = turned([(0, 0.160), (0.02, 0.172), (0.10, 0.168), (0.125, 0.172)], 0.014); base = w.part(base_f, (-0.19, -0.005, -0.19), (0.19, 0.13, 0.19), dark, 1200, 0.0062); w.sew(base, w.drop(base_f, ring(0.4, 0.030), inward()), True, "run", gap=0.040, length=0.026, thick=0.0044); top_f = at(drum(0.182, 0.032, 0.014), (0, 0.128, 0)); top = w.part(top_f, (-0.195, 0.105, -0.195), (0.195, 0.152, 0.195), b_, 760, 0.006); w.sew(top, w.drop(top_f, ring(0.4, 0.128), inward()), True, gap=0.036, length=0.032, thick=0.0042)
    for k in range(8): t = 2 * np.pi * k / 8 + 0.39; d = A(np.cos(t), 0, np.sin(t)); q = w.drop(base_f, d * 0.4 + A(0, 0.074, 0), -d)[0]; w.part(at(slab(heart_shape(0.020, 30), 0.010, 0.003), q, aim(d)), q - 0.026, q + 0.026, (a_, pale)[k % 2], 110, 0.0036, 0.0)
    for r, dye in ((0.150, "dark"), (0.135, "a")): w.cord(ring(r, 0.1445)[::3], 0.0034, w.dye(dye, THREAD), (0, 1, 0), 4)
    rod(w, (0.165, 0.065, -0.02), (0.205, 0.065, -0.02), 0.008, brass(w), 60); rod(w, (0.205, 0.065, -0.02), (0.205, 0.095, -0.02), 0.007, brass(w), 60); solid(w, egg(0.014, 0.014, 0.014), (0.205, 0.104, -0.02), 0.015, w.dye("a", POLISHED), 80, 0.003, 0.0)
    R = turn(y=-21) @ turn(z=-7); hp, H = doll(w, (0, 0.140, 0), R, 0.70, True); bow(w, hp(-0.055, 0.086, 0.048), H @ A(-0.3, 0.5, 1), 0.044, b_, dark)


@prop
def last_doll(w):
    R = turn(y=9); hp, H = doll(w, (0, 0, 0), R, 1.0, False); c = hp(0, 0.090, 0.018); gold = brass(w); w.part(lambda P: smax(np.abs(np.hypot(*((P - c) @ H)[:, [0, 2]].T) - 0.050) - 0.005, np.abs(((P - c) @ H)[:, 1] - 0.010) - 0.010, 0.004), c - 0.065, c + 0.065, gold, 420, 0.0036, 0.0)
    many(w, turned([(0, 0.016), (0.02, 0.011), (0.040, 0.003)], 0.003), 0.042, gold, [(H @ turn(y=60 * i), c + H @ A(np.sin(np.radians(60 * i)) * 0.050, 0.014, np.cos(np.radians(60 * i)) * 0.050), gold, 1.25 if i == 0 else 0.95) for i in range(6)], 70, 0.003, 0.0); many(w, egg(0.0065, 0.0065, 0.0065), 0.007, pearl(w), [(I, c + H @ A(np.sin(np.radians(60 * i)) * 0.050, 0.066 if i == 0 else 0.054, np.cos(np.radians(60 * i)) * 0.050), pearl(w), 1.0) for i in range(6)], 40, 0.002, 0.0); bow(w, A(0, 0.150, 0) + R @ A(0, 0, 0.098), R @ A(0, 0.3, 1), 0.046, w.dye("dark"), w.dye(MILK))


@prop
def punch_cups(w):
    a_, b_, dark, pale = dyes(w); red = w.dye("e2375a", POLISHED); lime = w.dye("a8cf5a", POLISHED); r_ = lambda P: np.hypot(P[:, 0], P[:, 2]); wall = lambda y: 0.040 + 0.030 * y / 0.115; cup = lambda P: smax(smax(r_(P) - wall(P[:, 1]), np.maximum(-P[:, 1], P[:, 1] - 0.113), 0.008), -smax(r_(P) - wall(P[:, 1]) + 0.010, 0.014 - P[:, 1], 0.008), 0.005) * 0.95; places = []
    for i in range(10): t = 2 * np.pi * i / 3; places.append(A(np.sin(t) * 0.165, 0, np.cos(t) * 0.165) if i < 3 else -A(np.sin(t) * 0.0825, 0, np.cos(t) * 0.0825) if i < 6 else A(np.sin(t) * 0.0825, 0.1155, np.cos(t) * 0.0825) if i < 9 else A(0, 0.231, 0))
    many(w, cup, (0.074, 0.118, 0.074), a_, [(turn(y=i * 50), c, (pale, a_)[i % 2], 1.0) for i, c in enumerate(places)], 520, 0.0050, 0.0004); rim = lambda P: np.hypot(r_(P) - 0.0665, P[:, 1]) - 0.0068; many(w, rim, (0.076, 0.009, 0.076), b_, [(I, c + A(0, 0.112, 0), b_, 1.0) for c in places], 300, 0.0040, 0.0); many(w, drum(0.060, 0.008, 0.003), (0.061, 0.005, 0.061), red, [(I, c + A(0, 0.100, 0), red, 1.0) for c in places], 90, 0.0048, 0.0); many(w, lambda P: smax(drum(0.024, 0.008, 0.003)(P), -P[:, 2] - 0.002, 0.003), (0.025, 0.006, 0.025), lime, [(turn(y=i * 77) @ turn(x=-60), c + A(np.sin(i * 2.0) * 0.040, 0.116, np.cos(i * 2.0) * 0.040), lime, 1.0) for i, c in enumerate(places)], 60, 0.0030, 0.0)
    for c, i in zip(places, range(10)):
        if i in (0, 1, 2, 9): t = np.pi / 2 - 0.25; d = A(np.cos(t), 0, np.sin(t)); star_patch(w, at(cup, c), c + d * 0.3 + A(0, 0.058, 0), d, 0.024, w.dye(MILK), tris=90, gap=0.014, length=0.010, thick=0.004)


# ----------------------------------------------------------------- on the wall

def swag(wide, top, drop_, z=0.022): return lambda t: A((t - 0.5) * wide, top - drop_ * t * (1 - t), z)


@prop
def marigold_garland(w):
    line = swag(1.78, 0.080, 0.66); w.cord(A(*[line(t) for t in np.linspace(0, 1, 50)]), 0.0080, w.dye(LEAF, THREAD), (0, 0, 1)); cols = [w.dye(c, SHORT) for c in (AMBER, "ff8a3c", "a", "ffd257", "b")]; green = []; n = 15
    for k in range(2):
        f = marigold(k * 2.3); r = 0.066; p = w.part(lambda P, f=f: f(P / r) * r, A(-1.2, -0.30, -1.2) * r, A(1.2, 1.1, 1.2) * r, cols[0], 900, 0.0038, 0.0005); p.copies = []
        for i in range(k, n, 2): c = line((i + 0.5) / n); p.copies.append((upright((0.12 * np.sin(i * 2), 0.1 * np.cos(i), 1), i * 67), c + A(0, 0.006 * (-1) ** i, 0), cols[i % 5], 1.0 if i % 2 else 0.90))
    for i in range(n + 1): c = line(i / n); green += [(turn(z=s * (62 + 12 * (i % 3))) @ turn(x=10), c + A(0, 0, 0.004), w.dye((LEAF, PEA)[i % 2]), 0.72) for s in (-1, 1)]
    leaves(w, green, 0.13, 0.034, 90)
    for s in (0, 1): tassel(w, line(s), 0.16, 0.020, w.dye("b", THREAD), w.dye("dark"))


@prop
def xv_medallion(w):
    a_, b_, dark, pale = dyes(w); back = w.part(at(slab(blossom(0.330, 16, 0.10, 160), 0.022, 0.008, 0.008), (0, 0, 0.014)), (-0.345, -0.345, -0.005), (0.345, 0.345, 0.045), a_, 1900, 0.0072); petals = [(np.cos(t), np.sin(t)) for t in np.arange(16) * 2 * np.pi / 16]
    for x, y in petals: w.cord(w.drop(back.f, A(*[(x * r, y * r, 0.3) for r in (0.245, 0.27, 0.295)]), (0, 0, -1)) + A((0, 0, -0.002), (0, 0, 0.004), (0, 0, -0.002)), 0.0046, w.dye(MILK, THREAD), (0, 0, 1), 5)
    ring_ = w.patch(back, ring_of_(0.236), (0, 0, 0.5), (0, 0, 1), dark, tris=520, voxel=0.006, thick=0.010, gap=0.036, length=0.034); inner = w.patch(ring_, ring_of_(0.196), (0, 0, 0.5), (0, 0, 1), b_, tris=420, voxel=0.006, thick=0.010, gap=0.034, length=0.028); z = float(w.drop(inner.f, A((0, 0, 0.5)), (0, 0, -1))[0][2]); letters(w, (0, 0.006, z + 0.008), I, 1.72, dark)
    for s in (-1, 1): flower(w, (0.0, 0.150 * s, z), (0, 0, 1), 0.030, w.dye(MILK), w.dye("a", POLISHED), 5, tris=160)


@prop
def flower_hoop(w):
    a_, b_, dark, pale = dyes(w); oak = w.dye("d9a05c", WOOD); w.part(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 1] - 0.01) - 0.310, P[:, 2] - 0.022) - 0.019, (-0.34, -0.33, -0.002), (0.34, 0.35, 0.046), oak, 1300, 0.0072, 0.0)
    heads, green = [], []
    for i in range(9): t = -np.pi / 2 + (i - 4) * 0.36; d = A(np.cos(t), np.sin(t), 0); heads.append((d * 0.312 + A(0, 0.01, 0.030), (d[0] * 0.25, d[1] * 0.25, 1), (a_, pale, b_, w.dye(MILK))[i % 4], 0.088 if i % 2 else 0.078)); green += [(turn(z=np.degrees(t) - 90 + (0 if k > 0 else 180)) @ turn(x=8), d * (0.312 + (0.040 if k > 0 else -0.004)) + A(0, 0.01, 0.014), w.dye((LEAF, PEA)[(i + (k > 0)) % 2]), 0.80) for k in (-1, 1)]
    for s in (-1, 1): t = -np.pi / 2 + s * 1.85; heads.append((A(np.cos(t) * 0.312, np.sin(t) * 0.312 + 0.01, 0.034), (0, 0, 1), (b_, a_)[s > 0], 0.052)); green.append((turn(z=np.degrees(t) - 90 + 90 * s), A(np.cos(t) * 0.312, np.sin(t) * 0.312 + 0.01, 0.018), w.dye(PEA), 0.9))
    blooms(w, heads, tris=560); leaves(w, green, 0.13, 0.036, 120); bow(w, (0, 0.318, 0.046), (0, 0, 1), 0.120, a_, b_)


@prop
def photo_string(w):
    a_, b_, dark, pale = dyes(w); line = swag(1.38, 0.178, 0.62, 0.016); w.cord(A(*[line(t) for t in np.linspace(0, 1, 40)]), 0.0068, w.dye(MILK, THREAD), (0, 0, 1)); oak = w.dye("c98a4e", WOOD)
    for i in range(4):
        c = line((i + 0.5) / 4); tilt = (-14, -5, 5, 14)[i] + (3, -4, 4, -3)[i]; B = turn(z=tilt); card, put = photo(w, c + B @ A(0, -0.112, 0.006), B, 0.64, (a_, b_, pale, dark)[i], i); w.sew(card, face_line(w, card, dense(round_rect(0.190, 0.202, 50, 10), 0.01), put(0, 0, 0.4), B[:, 2], B[:, 1]), True, "run", gap=0.030, length=0.018, thick=0.0030)
        for s in (-1, 1): solid(w, block(0.011, 0.062, 0.016, 0.004), c + B @ A(0.0065 * s, -0.008, 0.024), (0.035, 0.040, 0.012), oak, 70, 0.0036, 0.0, B @ turn(z=2.5 * s))
        solid(w, egg(0.011, 0.005, 0.004), c + B @ A(0, -0.006, 0.033), 0.012, brass(w), 40, 0.0024, 0.0, B)


@prop
def fairy_lights(w):
    line = swag(1.78, 0.150, 0.66, 0.020); cord_ = w.dye("dark", THREAD)
    for k in (0, 1): t = np.linspace(0, 1, 90); w.cord(A(*[line(x) for x in t]) + np.stack([0 * t, np.sin(t * 90 + np.pi * k) * 0.005, np.cos(t * 90 + np.pi * k) * 0.005], 1).astype(F), 0.0052, cord_, (0, 0, 1), 4)
    glows = [w.dye(c, GLOW) for c in ("ffd060", "ffb04a", "ffe08a")]; cols = dyes(w); caps, bulbs = [], []
    for i in range(15): c = line((i + 0.5) / 15); B = turn(z=(-1) ** i * 6); caps.append((B, c + A(0, -0.024, 0.002), cols[i % 4], 1.0)); bulbs.append((B, c + B @ A(0, -0.078, 0.002), glows[i % 3], 1.0))
    many(w, turned([(-0.030, 0.026), (-0.010, 0.024), (0.014, 0.016), (0.024, 0.008)], 0.006), 0.032, cols[0], caps, 150, 0.0038); many(w, lambda P: smin(egg(0.030, 0.034, 0.030)(P), egg(0.014, 0.026, 0.014)(P - A(0, -0.026, 0)), 0.012), (0.032, 0.056, 0.032), glows[0], bulbs, 220, 0.0040, 0.0)
    for s in (0, 1): bow(w, line(s) + A(0.02 * (1 - 2 * s), 0, 0.012), (0, 0, 1), 0.060, cols[0], cols[1])


@prop
def ribbon_swag(w):
    a_, b_, dark, pale = dyes(w); mid = lambda x: 0.090 - 0.68 * (0.25 - (x / 1.78) ** 2)
    def ribbon(P): x, y = P[:, 0], P[:, 1] - mid(P[:, 0]); narrow = 1 - 0.62 * np.exp(-((np.abs(x) - 0.0) / 0.07) ** 2) - 0.62 * np.exp(-((np.abs(x) - 0.86) / 0.07) ** 2); h = 0.066 * narrow; return smax(np.maximum(np.abs(y + 0.012 * (1 - narrow)) - h, np.abs(x) - 0.885), np.abs(P[:, 2] - 0.022 - 0.0085 * np.sin(y / np.maximum(h, 0.01) * 5.5)) - 0.0060, 0.005) * 0.7
    p = w.part(ribbon, (-0.90, -0.17, -0.001), (0.90, 0.17, 0.045), w.dye("pale", SATIN), 2600, 0.0062, 0.0004)
    for lo, hi in ((-0.80, -0.07), (0.07, 0.80)):
        for e in (-0.80, 0.80): x = np.linspace(lo, hi, 60); n = 1 - 0.62 * np.exp(-(x / 0.07) ** 2) - 0.62 * np.exp(-((np.abs(x) - 0.86) / 0.07) ** 2); w.sew(p, w.drop(ribbon, np.stack([x, mid(x) + 0.066 * n * e, 0 * x + 0.3], 1).astype(F), (0, 0, -1)), False, "run", gap=0.042, length=0.028, thick=0.0042, color="d63a5e")
    for x in (-0.84, 0, 0.84): bow(w, (x, mid(x) - 0.004, 0.046), (0, 0, 1), 0.135 if x else 0.160, a_, b_); flower(w, (x, mid(x) - 0.004, 0.078 if x else 0.084), (0, 0, 1), 0.034, w.dye(MILK), brass(w), 5, tris=160)


@prop
def paper_fans(w):
    a_, b_, dark, pale = dyes(w)
    for x, y, z, r, d, n in ((-0.238, 0.050, 0.014, 0.305, a_, 22), (0.225, 0.109, 0.020, 0.262, b_, 20), (0.050, -0.145, 0.046, 0.210, pale, 18)):
        c = A(x, y, z)
        def fan(P, c=c, r=r, n=n): q = P - c; R, t = np.hypot(q[:, 0], q[:, 1]), np.arctan2(q[:, 1], q[:, 0]); k = np.clip(R / r, 0, 1); wave = np.arcsin(np.sin(t * n) * 0.98) / 1.4; return smax(np.abs(q[:, 2] - 0.012 * k * wave) * 0.72 - 0.0060, R - r - 0.006 * np.cos(t * n), 0.005)
        p = w.part(fan, c - A(r + 0.015, r + 0.015, 0.024), c + A(r + 0.015, r + 0.015, 0.024), d, int(3800 * (r / 0.3) ** 1.2), 0.0055, 0.0003); w.sew(p, w.drop(fan, c + np.stack([np.cos(RING) * r * 0.80, np.sin(RING) * r * 0.80, 0 * RING + 0.3], 1).astype(F), (0, 0, -1)), True, "run", gap=0.052, length=0.030, thick=0.0050)
        e = c + A(0, 0, 0.014); flower(w, e, (0, 0, 1), r * 0.30, dark, brass(w), 8, tris=420)


@prop
def sun_mirror(w):
    a_, b_, dark, pale = dyes(w); 
    for n, r, k, d, z in ((16, 0.390, 0.70, a_, 0.010), (16, 0.330, 0.78, b_, 0.022)):
        s = star(r, n, k); s = s @ turn(z=0 if d is a_ else 360 / 32)[:2, :2].T; w.part(at(slab(dense(s, 0.02), 0.014, 0.007, 0.006), (0, 0, z)), (-0.40, -0.40, -0.004), (0.40, 0.40, 0.045), d, 1100, 0.0075)
    for i in range(16): t = 2 * np.pi * i / 16 + np.pi / 2; q = A(np.cos(t), np.sin(t), 0); w.cord(A(q * 0.318 + A(0, 0, 0.022), q * 0.337 + A(0, 0, 0.026), q * 0.356 + A(0, 0, 0.021)), 0.0042, w.dye(MILK, THREAD), (0, 0, 1), 5)
    frame = w.part(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 1]) - 0.212, (P[:, 2] - 0.034) * 1.1) - 0.027, (-0.25, -0.25, 0), (0.25, 0.25, 0.066), dark, 1300, 0.0062); w.sew(frame, w.drop(frame.f, np.stack([np.cos(RING) * 0.212, np.sin(RING) * 0.212, 0 * RING + 0.3], 1).astype(F), (0, 0, -1)), True, gap=0.040, length=0.042, thick=0.0052); solid(w, lambda P: smax(np.hypot(P[:, 0], P[:, 1]) - 0.200, np.abs(P[:, 2]) - 0.008, 0.003), (0, 0, 0.036), (0.2, 0.2, 0.01), w.dye("bfe3ea", POLISHED), 260, 0.0075, 0.0)
    for x, l in ((-0.070, 0.085), (-0.018, 0.045)): w.cord(A(*[(x + k * l * 0.55, 0.045 + k * l, 0.0455) for k in np.linspace(-1, 1, 6)]), A(0.3, 1, 1, 1, 1, 0.3) * 0.0095, w.dye("f6fcfb", SATIN), (0, 0, 1))


@prop
def dino_banner(w):
    a_, b_, dark, pale = dyes(w); oak = w.dye("9a5634", WOOD); rod(w, (-0.385, 0.325, 0.026), (0.385, 0.325, 0.026), 0.017, oak, 200)
    for s in (-1, 1): solid(w, egg(0.030, 0.030, 0.026), (0.385 * s, 0.325, 0.027), 0.031, brass(w), 160, 0.004, 0.0); w.cord(A((0.34 * s, 0.335, 0.020), (0.17 * s, 0.37, 0.012), (0, 0.395, 0.010)), 0.0060, w.dye(MILK, THREAD), (0, 0, 1), 5); tassel(w, (0.372 * s, 0.305, 0.030), 0.16, 0.020, w.dye("b", THREAD), w.dye(GOLD))
    low = lambda x: -0.300 - 0.030 * np.abs(np.cos(x * np.pi / 0.14)) ** 0.7
    def sheet(P, grow=0.0): return smax(smax(np.abs(P[:, 0]) - 0.335 - grow, np.maximum(P[:, 1] - 0.318, low(P[:, 0]) - grow - P[:, 1]), 0.010), np.abs(P[:, 2] - 0.014 - 0.006 * np.sin(P[:, 0] * 14) * np.clip((0.3 - P[:, 1]) * 2, 0, 1)) - 0.0065, 0.005)
    w.part(lambda P: sheet(P + A(0, 0, 0.007), 0.022), (-0.37, -0.37, -0.006), (0.37, 0.33, 0.035), dark, 900, 0.0075); cloth = w.part(lambda P: sheet(P), (-0.35, -0.345, 0), (0.35, 0.33, 0.035), a_, 1500, 0.0072); x = np.linspace(-0.31, 0.31, 80); w.sew(cloth, w.drop(cloth.f, np.stack([x, low(x) + 0.030, 0 * x + 0.3], 1).astype(F), (0, 0, -1)), False, "run", gap=0.040, length=0.026, thick=0.0048)
    for s in (-1, 1): w.sew(cloth, w.drop(cloth.f, A(*[(0.312 * s, y, 0.3) for y in np.linspace(-0.27, 0.29, 60)]), (0, 0, -1)), False, "run", gap=0.040, length=0.026, thick=0.0048)
    stego(w, (-0.010, 0.010, 0.034), I, 2.05, w.dye("e9dfae"), b_, w.dye(INK, POLISHED))
    for p, r in (((-0.235, 0.215), 0.052), ((0.235, 0.215), 0.052)): flower(w, w.drop(cloth.f, A((*p, 0.3)), (0, 0, -1))[0], (0, 0, 1), r, pale, brass(w), 6, tris=260)
    for p in ((0, 0.235), (-0.11, -0.215), (0.11, -0.215)): star_patch(w, cloth, (*p, 0.3), (0, 0, 1), 0.040, w.dye(GOLD), tris=150, gap=0.020, length=0.016)


@prop
def wall_quilt(w):
    a_, b_, dark, pale = dyes(w); milk = w.dye(MILK); cols = (a_, b_, pale); back = w.part(at(block(1.10, 0.84, 0.020, 0.008), (0, 0, 0.012)), (-0.56, -0.43, -0.002), (0.56, 0.43, 0.026), dark, 320, 0.0095)
    square = lambda P: smax(np.maximum(np.abs(P[:, 0]) - 0.1275, np.abs(P[:, 1]) - 0.1295), np.abs(P[:, 2]) - 0.006 - 0.014 * np.sqrt(np.clip((1 - (P[:, 0] / 0.128) ** 2) * (1 - (P[:, 1] / 0.130) ** 2), 0, 1)), 0.008) * 0.9
    places = [A(0.257 * (i % 4 - 1.5), 0.261 * (1 - i // 4), 0.022) for i in range(12)]; many(w, square, (0.13, 0.132, 0.022), a_, [(I, c, cols[i % 3], 1.0) for i, c in enumerate(places)], 420, 0.0062, 0.0008)
    for i, c in enumerate(places):
        if i % 3 == 1: g = at(square, c); w.patch(g, dense(A((0, 0.080), (0.080, 0), (0, -0.080), (-0.080, 0)), 0.012), c + A(0, 0, 0.3), (0, 0, 1), dark, tris=180, gap=0.030, length=0.026, thick=0.007); w.part(at(slab(heart_shape(0.036, 36), 0.012, 0.004), c + A(0, 0, 0.026)), c - 0.05, c + 0.05, milk, 160, 0.0042, 0.0)
        else: flower(w, c + A(0, 0, 0.018), (0, 0, 1), 0.088, milk, w.dye("dark", POLISHED), 6, tris=300, thread="e8b04a")
    for k in range(1, 4): x = (k - 2) * 0.257; w.sew(back, A(*[(x, y, 0.024) for y in np.linspace(-0.385, 0.385, 60)]), False, gap=0.044, length=0.036, thick=0.0050)
    for k in (-0.5, 0.5): w.sew(back, A(*[(x, k * 0.261, 0.024) for x in np.linspace(-0.51, 0.51, 80)]), False, gap=0.044, length=0.036, thick=0.0050)
    e = dense(round_rect(1.066, 0.806, 120, 24), 0.02); w.sew(back, np.c_[e, np.full(len(e), 0.0225)].astype(F), True, "run", gap=0.050, length=0.032, thick=0.0050)
