"""The big pieces a quinceañera is built from. Every one comes in four colorways."""
from bits import *
from make import bow
from furniture import star_pinata

PROPS = {}
def prop(f): PROPS[f.__name__.strip("_")] = f; return f


@prop
def dance_floor(w):
    a_, b_, dark = (w.dye(c) for c in ("a", "b", "dark")); pale, milk = w.dye("pale", SHORT), w.dye("fff8e6", SHORT); I = np.eye(3, dtype=F)
    solid(w, block(2.90, 0.012, 2.90, 0.005), (0, 0.007, 0), (1.45, 0.006, 1.45), dark, 200, 0.014, 0.0)
    tile = lambda P: smax(np.maximum(np.abs(P[:, 0]), np.abs(P[:, 2])) - 0.2335, np.abs(P[:, 1]) - 0.0045 - 0.0075 * np.sqrt(np.clip((1 - (P[:, 0] / 0.235) ** 2) * (1 - (P[:, 2] / 0.235) ** 2), 0, 1)), 0.006); t = w.part(tile, (-0.24, -0.015, -0.24), (0.24, 0.015, 0.24), milk, 320, 0.006, 0.0008)
    t.copies = [(I, A((i % 6 - 2.5) * 0.47, 0.0155, (i // 6 - 2.5) * 0.47), pale if (i + i // 6) % 2 else milk, 1.0) for i in range(36)]
    hem = w.part(at(block(2.94, 0.024, 0.075, 0.010), (0, 0, 0)), (-1.48, -0.02, -0.045), (1.48, 0.02, 0.045), b_, 260, 0.007, 0.0006); hem.copies = [(turn(y=90 * s), turn(y=90 * s) @ A(0, 0.0145, 1.437), b_, 1.0) for s in range(4)]
    for s in range(4):
        B = turn(y=90 * s)
        for i in range(44): c = B @ A((i - 21.5) * 0.066, 0.0265, 1.437); d = B @ A(0.008, 0, 0.019); w.cord(A(c - d, c + A(0, 0.004, 0), c + d), 0.0042, w.dye(MILK, THREAD), (0, 1, 0), 4)
    flat = lambda P: P[:, 1] - 0.0265; circle = lambda r: np.stack([np.cos(RING) * r, np.sin(RING) * r], 1).astype(F)
    under = w.patch(flat, circle(0.640), (0, 0.4, 0), (0, 1, 0), a_, up=(0, 0, -1), tris=420, voxel=0.0075, thick=0.0035, gap=0.056, length=0.040)
    w.patch(lambda P: P[:, 1] - 0.0295, circle(0.560), (0, 0.4, 0), (0, 1, 0), milk, up=(0, 0, -1), tris=320, voxel=0.0075, thick=0.003, gap=0.056, length=0.034, style="run", color="e8b04a")
    star_patch(w, lambda P: P[:, 1] - 0.032, (0, 0.4, 0), (0, 1, 0), 0.48, w.dye(GOLD), up=(0, 0, -1), tris=520, voxel=0.0065, thick=0.004, gap=0.050, length=0.040)


def dressed(w, edge, along, reach, top_y, freq, swag):
    """Her dress, worn by a table: net at the hem, satin to the floor and a gold tier caught up in swags."""
    span = (0.010, top_y); skirt(w, edge, along, 0.010, 0.25, 0.062, 0.013, freq, w.dye("pale", SHORT), 2000, reach, (freq * 2, 0.012), 0.005, 0.0068, span=span)
    skirt(w, edge, along, 0.085, top_y, 0.062, 0.013, freq, w.dye("a", SATIN), 2600, reach, None, 0.0055, 0.0068, out=0.016, span=span)
    return skirt(w, edge, along, 0.195, top_y + 0.004, 0.062, 0.013, freq, w.dye("b", SATIN), 2800, reach, (swag, 0.105), 0.0065, 0.0062, out=0.033, span=span, beads=(0.040, 0.0095, w.dye("fff4dc", POLISHED)))


@prop
def guest_table(w):
    a_, b_, milk, pale, brass = w.dye("a"), w.dye("b"), w.dye(MILK), w.dye("pale"), w.dye(GOLD, POLISHED); ang = lambda P: np.arctan2(P[:, 2], P[:, 0])
    dressed(w, lambda P: np.hypot(P[:, 0], P[:, 2]) - 0.376, ang, (0.51, 0.51), 0.470, 18, 6)
    top_f = lambda P: smax(np.hypot(P[:, 0], P[:, 2]) - 0.425, np.abs(P[:, 1] - 0.474) - 0.0265, 0.030); top = w.part(top_f, (-0.44, 0.44, -0.44), (0.44, 0.505, 0.44), milk, 1500, 0.0065, 0.0010)
    w.sew(top, w.drop(top_f, ring(0.7, 0.476), inward()), True, gap=0.046, length=0.044, thick=0.0056, color="d63a5e")
    for i in range(6):  # Blossoms where the swags are caught up.
        t = 2 * np.pi * i / 6 + np.pi / 6 * 0; d = A(np.cos(t), 0, np.sin(t)); flower(w, d * 0.440 + A(0, 0.425, 0), d, 0.056, pale if i % 2 else a_, brass, 5, tris=220)
    plate = lambda P: smax(np.hypot(P[:, 0], P[:, 2]) - 0.084 - 0.003 * np.cos(ang(P) * 9), np.abs(P[:, 1] - 0.010 * np.clip(np.hypot(P[:, 0], P[:, 2]) / 0.084, 0, 1) ** 3) - 0.0045, 0.005)
    p = w.part(plate, (-0.09, -0.01, -0.09), (0.09, 0.02, 0.09), pale, 300, 0.0042, 0.0004); p.copies = []; b = w.part(egg(0.050, 0.026, 0.050), (-0.055, -0.03, -0.055), (0.055, 0.03, 0.055), w.dye("e9a45c"), 260, 0.004, 0.0012); b.copies = []
    for i in range(4): t = np.pi / 2 * i; c = A(np.sin(t) * 0.262, 0.506, np.cos(t) * 0.262); p.copies.append((turn(y=40 * i), c, (pale, b_)[i % 2], 1.0)); b.copies.append((turn(y=70 * i), c + A(0, 0.018, 0), w.dye((MILK, "f4a3ad", "e9a45c", "ffd98a")[i]), 1.0))
    w.part(at(turned([(0, 0.030), (0.03, 0.046), (0.07, 0.030), (0.085, 0.034)], 0.006), (0, 0.498, 0)), (-0.06, 0.49, -0.06), (0.06, 0.59, 0.06), w.dye("dark"), 260, 0.0042)
    for i in range(5): t = 2 * np.pi * i / 5; d = A(np.cos(t) * 0.5, 1, np.sin(t) * 0.5) if i else A(0, 1, 0); c = A(0, 0.585, 0) + A(np.cos(t), 0, np.sin(t)) * (0.030 if i else 0) + A(0, 0 if i else 0.018, 0); flower(w, c, d, 0.034, (a_, b_, pale)[i % 3], brass, 5, tris=120, button=False)


@prop
def party_chair(w):
    a_, b_, milk, pale, white, brass = w.dye("a"), w.dye("b"), w.dye(MILK), w.dye("pale"), w.dye("fbeccb", WOOD), w.dye(GOLD, POLISHED)
    for x in (-0.17, 0.17):
        for z in (-0.17, 0.17): leg(w, x, z, 0.32, 0.036, white)
        rod(w, (x * 1.06, 0.32, -0.195), (x * 1.10, 0.825, -0.205), 0.027, white, 240, 0.023); solid(w, egg(0.034, 0.034, 0.034), (x * 1.10, 0.838, -0.205), 0.036, brass, 200, 0.0035, 0.0)
    w.part(at(drum(0.240, 0.050, 0.020), (0, 0.338, 0)), (-0.25, 0.305, -0.25), (0.25, 0.37, 0.25), white, 620, 0.006, 0.0003)
    ang = lambda P: np.arctan2(P[:, 2], P[:, 0]); seat_f = lambda P: egg(0.236, 0.074, 0.232)(P - A(0, 0.392, 0.01)) + 0.004 * np.cos(ang(P) * 14) * np.clip(np.hypot(P[:, 0], P[:, 2]) / 0.2, 0, 1) ** 2; seat = w.part(seat_f, (-0.26, 0.31, -0.25), (0.26, 0.48, 0.27), a_, 1700, 0.0058)
    w.sew(seat, w.drop(seat_f, ring(0.4, 0.390) + A(0, 0, 0.01), inward()), True, gap=0.042, length=0.046, thick=0.0060)
    w.button(w.drop(seat_f, A((0, 0.7, 0.01)), (0, -1, 0))[0] + A(0, 0.003, 0), (0, 1, 0), 0.030, brass)
    back_f = at(egg(0.198, 0.150, 0.058), (0, 0.640, -0.190)); back = w.part(back_f, (-0.21, 0.48, -0.26), (0.21, 0.80, -0.12), a_, 1300, 0.0055); rim = np.stack([np.cos(RING) * 0.155, np.sin(RING) * 0.112], 1).astype(F)
    w.sew(back, face_line(w, back, rim, (0, 0.640, 0.2)), True, gap=0.038, length=0.036, thick=0.0050); flower(w, (0, 0.640, -0.136), (0, 0, 1), 0.078, pale, brass, 6, tris=420)
    w.part(tube([(-0.19, 0.765, -0.205, 0.024), (-0.1, 0.800, -0.205, 0.028), (0, 0.812, -0.205, 0.030), (0.1, 0.800, -0.205, 0.028), (0.19, 0.765, -0.205, 0.024)], 16), (-0.23, 0.73, -0.245), (0.23, 0.85, -0.165), white, 360, 0.0055, 0.0003)
    bow(w, (0, 0.640, -0.262), (0, 0, -1), 0.235, w.dye("b", SATIN), w.dye("b", SATIN))


@prop
def feast_table(w):
    a_, b_, milk, pale, brass = w.dye("a"), w.dye("b"), w.dye(MILK), w.dye("pale"), w.dye(GOLD, POLISHED); h = A(0.890, 0.328); r = 0.07
    def edge(P): q = np.abs(P[:, [0, 2]]) - h + r; return np.hypot(np.maximum(q[:, 0], 0), np.maximum(q[:, 1], 0)) + np.minimum(q.max(1), 0) - r
    along = lambda P: np.where(np.abs(P[:, 2]) - h[1] > np.abs(P[:, 0]) - h[0], P[:, 0], np.sign(P[:, 0]) * (h[0] + h[1] - np.abs(P[:, 2])))
    dressed(w, edge, along, (1.02, 0.46), 0.495, 36, 2 * np.pi / 0.5233)
    top_f = at(block(1.92, 0.052, 0.800, 0.024), (0, 0.512, 0)); top = w.part(top_f, (-0.98, 0.475, -0.42), (0.98, 0.55, 0.42), milk, 1300, 0.0075, 0.0010); t = w.around(top_f, (0, 0.514, 0), (0, 1, 0), from_=(0, 0, 1), many=500)
    w.sew(top, t, True, gap=0.050, length=0.044, thick=0.0056, color="d63a5e")
    runner = w.part(lambda P: smax(smax(top_f(P) - 0.005, -top_f(P) - 0.006, 0.004), np.abs(P[:, 2]) - 0.150, 0.006), (-0.985, 0.475, -0.16), (0.985, 0.553, 0.16), b_, 620, 0.007, 0.0006)
    for s in (-1, 1): w.sew(runner, A(*[(x, 0.543, 0.132 * s) for x in np.linspace(-0.92, 0.92, 110)]), False, "run", gap=0.056, length=0.036, thick=0.0048)
    for i in range(7): w.patch(runner, blossom(0.056, 5), ((i - 3) * 0.250, 0.9, 0), (0, 1, 0), a_ if i % 2 else milk, turned_=i * 23, up=(0, 0, -1), thick=0.005, tris=170, gap=0.024, length=0.020)
    for s in (1, -1):
        for x in (-0.523, 0, 0.523): flower(w, (x, 0.430, 0.388 * s), (0, 0, s), 0.072, pale if x else a_, brass, 5, tris=240)


@prop
def flower_column(w):
    milk, brass = w.dye("fbeccb"), w.dye(GOLD); ang = lambda P: np.arctan2(P[:, 2], P[:, 0])
    body = turned([(0, 0.200), (0.05, 0.200), (0.075, 0.165), (0.10, 0.125), (0.14, 0.095), (0.66, 0.090), (0.70, 0.120), (0.74, 0.170), (0.785, 0.172)], 0.012); post = w.part(lambda P: body(P) + 0.006 * np.cos(ang(P) * 10) * ((P[:, 1] > 0.12) & (P[:, 1] < 0.68)), (-0.22, -0.005, -0.22), (0.22, 0.80, 0.22), milk, 2300, 0.0065, 0.0006)
    for y in (0.026, 0.760): w.sew(post, w.drop(post.f, ring(0.4, y), inward()), True, gap=0.046, length=0.036, thick=0.0046, color="e8b04a")
    fronds = w.part(slab(spline(A((0, 0), (0.045, 0.06), (0.050, 0.12), (0, 0.20), (-0.050, 0.12), (-0.045, 0.06), (0, 0)), 26)[:-1], 0.010, 0.004, 0.006), (-0.06, -0.01, -0.02), (0.06, 0.21, 0.02), w.dye(LEAF), 130, 0.0045); fronds.copies = [(turn(y=i * 40) @ turn(x=72 + 14 * (i % 2)), A(np.sin(np.radians(i * 40)) * 0.10, 0.815, np.cos(np.radians(i * 40)) * 0.10), w.dye((LEAF, PEA)[i % 2]), 1.0) for i in range(9)]
    solid(w, egg(0.20, 0.18, 0.20), (0, 0.945, 0), 0.21, w.dye(LEAF), 300, 0.009); colors = [w.dye(c) for c in ("a", "b", "pale", "ffe9b8")]; kinds = [bloom(w, (0, 0, 0), (0, 0, 1), 0.100, colors[k], None, 620) for k in range(2)]
    for p, _ in kinds: p.copies = []
    hearts = w.part(egg(0.020, 0.020, 0.016), (-0.024, -0.024, -0.02), (0.024, 0.024, 0.02), brass, 70, 0.0035, 0.0); hearts.copies = []
    for i in range(24):
        y = 1 - (i + 0.5) / 24 * 1.5; r = np.sqrt(max(1 - y * y, 0)); t = i * 2.39996; d = A(np.cos(t) * r, y, np.sin(t) * r); c = A(0, 0.945, 0) + d * A(0.195, 0.185, 0.195); B = aim(d, (0, 0, 1) if abs(d[1]) > 0.9 else (0, 1, 0)) @ turn(z=i * 50); kinds[i % 2][0].copies.append((B, c, colors[i % 3], 0.86 + 0.2 * ((i * 7) % 5) / 4)); hearts.copies.append((B, c + d * 0.055, brass, 1.0))
    bow(w, (0, 0.640, 0.115), (0, 0.1, 1), 0.185, w.dye("b", SATIN), w.dye("b", SATIN))


@prop
def pinata_star(w): star_pinata(w, -0.62, ("a", "b", "dark", "pale"), 0.44)


@prop
def pinata_dino(w):
    """A very round relative who has no idea what a piñata is for."""
    a_, b_, dark, pale = (w.dye(c) for c in ("a", "b", "dark", "pale")); hang(w, (0, 0, 0), 0.40); c = A(0, -0.62, 0)
    body = lambda P: join(0.07, egg(0.305, 0.205, 0.190), at(egg(0.125, 0.105, 0.100), (-0.375, 0.120, 0)), tube([(-0.26, 0.02, 0, 0.11), (-0.35, 0.10, 0, 0.085)], 6), tube([(0.24, -0.01, 0, 0.11), (0.37, 0.03, 0, 0.065), (0.49, 0.11, 0, 0.022)], 10))(P - c)
    def fringed(P): q = P - c; y = q[:, 1] + 0.008 * np.sin(q[:, 0] * 70 + np.sign(q[:, 2]) * 0.5); return body(P) + 0.008 * (((y + 0.4) / 0.058) % 1.0) * 0.9 - 0.006
    for k in (0, 1):  # Rows of curled fringe in two colors.
        w.part(lambda P, k=k: smax(fringed(P), (0.5 - np.abs(((P[:, 1] - c[1] + 0.008 * np.sin((P[:, 0]) * 70 + np.sign(P[:, 2]) * 0.5) + 0.4) / 0.058 + k) % 2.0 - 0.5)) * -0.058, 0.002), c + A(-0.52, -0.23, -0.21), c + A(0.53, 0.26, 0.21), (a_, pale)[k], 2200, 0.0062, 0.0008)
    for i in range(5):
        x = (i - 2) * 0.108; h = 0.115 - 0.020 * abs(i - 2); s = spline(A((-0.045, -0.03), (-0.055, 0.02), (-0.02, h * 0.8), (0.0, h), (0.02, h * 0.8), (0.055, 0.02), (0.045, -0.03)), 30); p = solid(w, slab(s, 0.022, 0.009, 0.010), c + A(x, 0.185 - 0.010 * (i - 2) ** 2, 0), (0.06, 0.13, 0.025), b_, 300, 0.005, basis=turn(z=-(i - 2) * 9)); B = turn(z=-(i - 2) * 9); o = c + A(x, 0.185 - 0.010 * (i - 2) ** 2, 0)
        for f in (1, -1): w.sew(p, w.drop(p.f, o + np.c_[s[3:-3] * 0.78, np.full(len(s) - 6, 0.2 * f)].astype(F) @ B.T, (0, 0, -f)), False, gap=0.026, length=0.020, thick=0.0030)
    for x in (-1, 1):
        for z in (-1, 1): solid(w, lambda P: smax(np.hypot(P[:, 0], P[:, 2]) - 0.050 - 0.008 * (P[:, 1] < -0.035), np.abs(P[:, 1]) - 0.075, 0.018), c + A(0.165 * x, -0.215, 0.095 * z), (0.06, 0.08, 0.06), dark, 300, 0.0052)
    for z in (-1, 1):
        n = A(-0.35, 0.12, z); e = c + A(-0.400, 0.165, 0.082 * z); solid(w, egg(0.040, 0.040, 0.026), e, 0.044, w.dye("fffaf0", POLISHED), 260, 0.0035, 0.0, aim(n)); solid(w, egg(0.020, 0.021, 0.010), e + aim(n) @ A(0, -0.004, 0.022), 0.022, w.dye("20151f", POLISHED), 120, 0.0025, 0.0, aim(n)); w.cord(A(*[c + A(-0.455 + 0.05 * k, 0.085 - 0.018 * np.sin(k * np.pi), (0.055 + 0.040 * k) * z) for k in np.linspace(0, 1, 7)]), 0.0036, w.dye("dark", THREAD), (0, 1, 0), 5)
        solid(w, egg(0.022, 0.014, 0.008), c + A(-0.365, 0.115, 0.099 * z), 0.024, w.dye("ff9979"), 90, 0.0035, 0.0)


@prop
def pinata_heart(w):
    hang(w, (0, 0, 0), 0.46); c = A(0, -0.61, 0); s = heart_shape(0.285); under = None
    for i, d in enumerate(("a", "pale", "b")):
        k = (1.0, 0.70, 0.40)[i]; z = 0.205 + 0.052 * i; B = np.eye(3, dtype=F); m = s * k + A(0, -0.012 * i); p = w.part(at(slab(m, z, 0.030 - 0.008 * i, 0.034 - 0.010 * i), c), c - A(0.31 * k + 0.02, 0.31 * k + 0.05, 0.19), c + A(0.31 * k + 0.02, 0.28 * k + 0.05, 0.19), w.dye(d), (2400, 1200, 620)[i], 0.0065)
        for f in (1, -1): w.sew(p, w.drop(p.f, c + np.c_[m * (0.88 if i == 0 else 0.84), np.full(len(m), 0.4 * f)].astype(F), (0, 0, -f)), True, gap=(0.046, 0.036, 0.028)[i], length=(0.044, 0.032, 0.022)[i], thick=(0.0058, 0.0044, 0.0034)[i])
    for f in (1, -1): w.button(w.drop(p.f, (c + A(0, 0, 0.4 * f))[None], (0, 0, -f))[0], (0, 0, f), 0.034, w.dye(MILK, POLISHED))
    for x in range(-3, 4): e = c + A(x * 0.016, -0.300 + abs(x) * 0.010, 0); w.cord(spline([e, e + A(x * 0.008, -0.06, 0), e + A(x * 0.016, -0.13 - 0.02 * (x % 2), 0)], 5), A(0.007, 0.0085, 0.009, 0.0085, 0.006), w.dye(("b", "pale", "a")[x % 3], THREAD), (0, 0, 1), 5)


@prop
def paper_lanterns(w):
    for i in range(3):
        x = (i - 1) * 0.5; long = (0.24, 0.36, 0.20)[i]; hang(w, (x, 0, 0), long); c = A(x, -long - 0.155, 0); dye = ("a", "b", "pale")[i]; ang = lambda P, c=c: np.arctan2(P[:, 2] - c[2], P[:, 0] - c[0])
        ball = w.part(lambda P, c=c: egg(0.185, 0.150, 0.185)(P - c) + 0.0055 * np.abs(np.cos(ang(P) * 7)) ** 3, c - A(0.20, 0.16, 0.20), c + A(0.20, 0.16, 0.20), w.dye(dye), 1900, 0.0058)
        for k in range(14): t = np.pi / 7 * (k + 0.5) - np.pi / 14; p = np.linspace(-1.25, 1.25, 14); line = c + np.stack([np.cos(t) * np.cos(p) * 0.19, np.sin(p) * 0.152, np.sin(t) * np.cos(p) * 0.19], 1).astype(F); w.cord(settle(ball.f, line, 3), 0.0030, w.dye("f6e6bd", THREAD), (0.1, 0.2, 1), 4)
        for s in (-1, 1): cap = solid(w, drum(0.064, 0.034, 0.012), c + A(0, 0.150 * s, 0), (0.07, 0.02, 0.07), w.dye(GOLD), 260, 0.0045); w.sew(cap, c + ring(0.064, 0.150 * s), True, gap=0.030, length=0.022, thick=0.0032)
        tassel(w, c - A(0, 0.160, 0), 0.125, 0.019, w.dye("dark", THREAD), w.dye(GOLD))
