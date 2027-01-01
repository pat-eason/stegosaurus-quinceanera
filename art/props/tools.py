"""Cleaning tools with a job each, and the mess left by the last party."""
from bits import *
from make import bow, handle

PROPS = {}
def prop(f): PROPS[f.__name__.strip("_")] = f; return f
I = np.eye(3, dtype=F)
def place(c): return A(*c)


@prop
def broom(w):
    handle(w, 0.224); w.piece("head", (0, 0.245, 0)); luck = w.luck; straw = [w.dye(c, THREAD) for c in ("f3b83c", "e89a2c", "ffd877", "d98a2b")]; rose = w.dye(ROSE)
    for row, (z, many) in enumerate(((-0.030, 13), (0.030, 13), (0.0, 15))):  # Fat straws that fan out and bend at the tips.
        for i in range(many):
            u = (i + 0.5) / many * 2 - 1 + luck.uniform(-0.05, 0.05); top = A(u * 0.135, 0.190, z); low = A(u * 0.232 + luck.uniform(-0.012, 0.012), 0.008 + 0.012 * luck.random() + 0.014 * u * u, z * 2.0 + luck.uniform(-0.010, 0.010)); mid = top * 0.5 + low * 0.5 + A(-u * 0.016, 0, z * 0.4)
            w.cord(spline([top, mid, low], 11), 0.0135 * luck.uniform(0.88, 1.12) * np.interp(np.linspace(0, 1, 11), (0, 0.15, 0.85, 1), (0.8, 1, 1.1, 0.75)), straw[luck.integers(4)], (0, 0, 1), 6, open_=np.linspace(0.6, 1, 11))
    cap_f = lambda P: smax(egg(0.185, 0.085, 0.072)(P - A(0, 0.195, 0)), 0.150 - P[:, 1], 0.014); cap = w.part(cap_f, (-0.20, 0.135, -0.09), (0.20, 0.30, 0.09), rose, 1200, 0.0048); w.sew(cap, w.drop(cap_f, ring(0.4, 0.172), inward()), True, gap=0.034, length=0.038, thick=0.0048)
    for z in (-1, 1): star_patch(w, cap, (0, 0.215, 0.4 * z), (0, 0, z), 0.052, w.dye(GOLD), thick=0.006, tris=200, voxel=0.003, gap=0.020, length=0.016)
    w.part(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 2]) - 0.027, P[:, 1] - 0.279) - 0.012, (-0.05, 0.26, -0.05), (0.05, 0.30, 0.05), w.dye(JADE), 260, 0.0035, 0.0005)


@prop
def duster(w):
    handle(w, 0.316); w.piece("head", (0, 0.344, 0)); luck = w.luck; dyes = [w.dye(c) for c in (MINT, "ffac89", ROSE, GOLD, MILK)]
    # Felt feathers in rows, each with a quill stitched down the middle.
    shape = spline(A((0, 0.01), (0.026, -0.04), (0.040, -0.12), (0.030, -0.185), (0, -0.215), (-0.030, -0.185), (-0.040, -0.12), (-0.026, -0.04), (0, 0.01)), 30)[:-1]
    flat = outline(shape)
    def feather(P): bend = P[:, 2] - 1.5 * np.clip(-P[:, 1], 0, 1) ** 2 * 0.8; return smax(flat(P[:, :2]), np.abs(bend) - 0.0055 - 0.0020 * np.cos(P[:, 1] * 190 + np.abs(P[:, 0]) * 110), 0.005) * 0.75
    f = w.part(feather, (-0.045, -0.225, -0.012), (0.045, 0.015, 0.075), dyes[0], 300, 0.0042, 0.0006); f.copies = []
    for many, r, y, tilt, size in ((11, 0.030, 0.270, 8, 1.20), (11, 0.052, 0.295, 20, 1.12), (10, 0.054, 0.318, 31, 0.98)):
        for i in range(many):
            t = 360 * (i + luck.uniform(-0.15, 0.15)) / many + r * 900; B = turn(y=t) @ turn(x=-tilt + luck.uniform(-5, 5)); c = turn(y=t) @ A(0, 0, r) + A(0, y, 0); f.copies.append((B, c, dyes[(i + many) % 5], size)); q = np.linspace(0.02, 0.19, 7); w.cord(c + (np.stack([0 * q, -q, 1.2 * q ** 2 + 0.0075], 1).astype(F) * size) @ B.T, 0.0026, w.dye("fff2cd", THREAD), B[:, 2], 4)
    cap_f = lambda P: smax(egg(0.072, 0.072, 0.072)(P - A(0, 0.325, 0)), 0.300 - P[:, 1], 0.012); cap = w.part(cap_f, (-0.09, 0.285, -0.09), (0.09, 0.41, 0.09), w.dye(JADE), 700, 0.004); w.sew(cap, w.drop(cap_f, ring(0.4, 0.318), inward()), True, gap=0.026, length=0.030, thick=0.0038)
    bow(w, (0, 0.340, 0.072), (0, 0.1, 1), 0.075, w.dye(ROSE, SATIN), w.dye(ROSE, SATIN))


@prop
def cloth(w):
    w.piece("head", (0, 0, 0)); mint, jade = w.dye(MINT), w.dye(JADE)
    def rag(wide, deep, y, turned_, amp):
        R = turn(y=turned_)
        def f(P): q = P @ R; h = y + amp * np.sin(q[:, 0] * 26 + q[:, 2] * 12) + amp * 0.8 * np.sin(q[:, 2] * 31 - q[:, 0] * 9) + 0.10 * np.clip(q[:, 0], 0, 1) ; return smax(smax(np.abs(q[:, 0]) - wide, np.abs(q[:, 2]) - deep, 0.04), np.abs(q[:, 1] - h) - 0.0085, 0.009) * 0.75
        return f, R
    low_, _ = rag(0.185, 0.145, 0.024, -9, 0.005); w.part(low_, (-0.23, -0.005, -0.20), (0.23, 0.065, 0.20), jade, 900, 0.0055)
    f, R = rag(0.180, 0.130, 0.048, 7, 0.009); top = w.part(f, (-0.22, 0.01, -0.18), (0.22, 0.10, 0.18), mint, 1500, 0.0052)
    edge = dense(round_rect(0.325, 0.225, 50, 8), 0.01); w.sew(top, w.drop(f, np.c_[edge[:, 0], np.full(len(edge), 0.4), edge[:, 1]].astype(F) @ R.T, (0, -1, 0)), True, gap=0.030, length=0.028, thick=0.0042)
    flower(w, w.drop(f, A((-0.07, 0.4, 0.03)), (0, -1, 0))[0], (0, 1, 0), 0.046, w.dye(ROSE), w.dye(GOLD, POLISHED), 5, tris=180, button=False)


@prop
def dustpan(w):
    jade, mint, wood = w.dye(JADE), w.dye(MINT), w.dye("c98a4e", WOOD)
    def pan(P):
        x, y, z = P[:, 0], P[:, 1], P[:, 2]; k = np.clip((0.21 - z) / 0.42, 0, 1); rim = 0.010 + 0.135 * k ** 0.7; outer = smax(smax(smax(np.abs(x) - 0.315, np.abs(z) - 0.212, 0.04), y - rim, 0.010), -y + 0.002, 0.008); inner = smax(smax(np.abs(x) - 0.283, np.maximum(-z - 0.176, z - 0.4), 0.035), 0.024 - y, 0.012); return smax(outer, -inner, 0.010)
    p = w.part(pan, (-0.33, -0.005, -0.225), (0.33, 0.165, 0.225), jade, 1900, 0.006)
    w.sew(p, A(*[(x, 0.090, -0.212) for x in np.linspace(-0.25, 0.25, 40)]), False, gap=0.04, length=0.03, thick=0.0044)
    w.sew(p, w.drop(pan, A(*[(x, 0.3, 0.175) for x in np.linspace(-0.27, 0.27, 50)]), (0, -1, 0)), False, "run", gap=0.050, length=0.032, thick=0.0046)
    flower(w, (0, 0.024, -0.02), (0, 1, 0), 0.085, mint, w.dye(GOLD, POLISHED), 6, tris=300)
    B = aim(unit(A(0, 0.30, -1))); stick = turned([(0, 0.030), (0.03, 0.034), (0.07, 0.024), (0.22, 0.031), (0.27, 0.026)], 0.008); R = np.stack([B[:, 0], B[:, 2], -B[:, 1]], 1); c = A(0, 0.095, -0.205); w.part(at(stick, c, R), c - A(0.05, 0.04, 0.29), c + A(0.05, 0.14, 0.04), wood, 420, 0.005, 0.0); e = c + B[:, 2] * 0.285; solid(w, egg(0.036, 0.036, 0.036), e, 0.04, w.dye(GOLD), 260, 0.004)
    a = np.linspace(0, 2 * np.pi * 5, 60); w.cord(c + np.stack([np.cos(a) * 0.028, 0.055 + a / (2 * np.pi) * 0.0115, np.sin(a) * 0.028], 1).astype(F) @ R.T, 0.0066, w.dye(MILK, THREAD), R[:, 1], 6, open_=0.92)


@prop
def bucket(w):
    gold, jade, rose = w.dye(GOLD), w.dye(JADE), w.dye(ROSE); wall = lambda y: 0.205 + 0.062 * y / 0.34
    def pail(P): r = np.hypot(P[:, 0], P[:, 2]); return smax(smax(r - wall(P[:, 1]), np.maximum(-P[:, 1], P[:, 1] - 0.345), 0.018), -smax(r - wall(P[:, 1]) + 0.024, 0.030 - P[:, 1], 0.02), 0.010)
    p = w.part(pail, (-0.29, -0.005, -0.29), (0.29, 0.355, 0.29), gold, 2300, 0.0065)
    w.part(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 2]) - 0.262, P[:, 1] - 0.345) - 0.019, (-0.29, 0.32, -0.29), (0.29, 0.37, 0.29), jade, 1100, 0.006)
    band = w.part(lambda P: smax(np.abs(np.hypot(P[:, 0], P[:, 2]) - wall(P[:, 1]) - 0.004) - 0.008, np.abs(P[:, 1] - 0.235) - 0.034, 0.008), (-0.28, 0.19, -0.28), (0.28, 0.28, 0.28), jade, 1000, 0.006); w.sew(band, w.drop(band.f, ring(0.5, 0.235), inward()), True, "run", gap=0.050, length=0.032, thick=0.0050)
    w.part(at(drum(0.238, 0.014, 0.005), (0, 0.285, 0)), (-0.25, 0.27, -0.25), (0.25, 0.30, 0.25), w.dye("a9e0e6", POLISHED), 300, 0.007, 0.0008)
    for x, z, r in ((-0.10, 0.06, 0.040), (-0.05, 0.11, 0.028), (0.11, -0.04, 0.034), (-0.13, -0.01, 0.024), (0.06, 0.13, 0.022)): solid(w, egg(r, r * 0.8, r), (x, 0.298, z), r * 1.1, w.dye("fbf8f0", POLISHED), 160, 0.005, 0.0)
    flower(w, (0, 0.110, 0.229), (0, -0.15, 1), 0.075, rose, w.dye(MILK, POLISHED), 6, tris=380)
    t = np.linspace(0, np.pi, 26); arc = np.stack([np.cos(t) * 0.276, 0.335 + np.sin(t) * 0.110, 0.08 * np.sin(t) + np.sin(t) * 0.14], 1).astype(F); w.cord(arc, 0.0125, w.dye(MILK, THREAD), (0, 0.5, 1), 7)
    for s in (-1, 1): w.button((0.281 * s, 0.335, 0), (s, 0, 0), 0.030, w.dye(ROSE, POLISHED))


@prop
def spray(w):
    mint, rose, milk = w.dye("86d3c6", POLISHED), w.dye(ROSE), w.dye(MILK)
    w.part(turned([(0, 0.100), (0.03, 0.110), (0.16, 0.110), (0.215, 0.085), (0.255, 0.045), (0.290, 0.040)], 0.014), (-0.12, -0.005, -0.12), (0.12, 0.30, 0.12), mint, 1100, 0.0055, 0.0006)
    band = w.part(at(drum(0.1155, 0.085, 0.010), (0, 0.092, 0)), (-0.13, 0.04, -0.13), (0.13, 0.145, 0.13), milk, 700, 0.005)
    for y in (0.062, 0.122): w.sew(band, w.drop(band.f, ring(0.4, y), inward()), True, "run", gap=0.030, length=0.019, thick=0.0034, color=ROSE)
    flower(w, (0, 0.092, 0.117), (0, 0, 1), 0.036, rose, w.dye(GOLD, POLISHED), 5, tris=220)
    solid(w, drum(0.050, 0.034, 0.010), (0, 0.290, 0), (0.055, 0.02, 0.055), w.dye(GOLD), 260, 0.004); solid(w, block(0.070, 0.066, 0.165, 0.024), (0, 0.338, 0.022), (0.036, 0.034, 0.083), rose, 560, 0.0045); solid(w, drum(0.020, 0.026, 0.006), (0, 0.342, 0.112), (0.022, 0.014, 0.022), w.dye(GOLD, POLISHED), 120, 0.0035, 0.0, turn(x=90))
    w.part(tube([(0, 0.320, 0.075, 0.016), (0, 0.285, 0.088, 0.014), (0, 0.240, 0.082, 0.013)], 10), (-0.02, 0.22, 0.055), (0.02, 0.34, 0.11), w.dye(JADE), 200, 0.004)


@prop
def vacuum_head(w):
    wine, rose, gold, jade = w.dye(WINE), w.dye(ROSE), w.dye(GOLD), w.dye(JADE)
    solid(w, block(0.50, 0.070, 0.20, 0.030), (0, 0.048, 0), (0.25, 0.036, 0.10), wine, 600, 0.006); top_f = at(egg(0.232, 0.048, 0.086), (0, 0.086, 0)); top = w.part(top_f, (-0.24, 0.03, -0.095), (0.24, 0.14, 0.095), rose, 800, 0.0055); w.sew(top, w.drop(top_f, ring(0.5, 0.092), inward()), True, gap=0.036, length=0.032, thick=0.0046)
    for i in range(23): x = (i - 11) * 0.0205; w.cord(A((x, 0.055, -0.098), (x * 1.01, 0.030, -0.112), (x * 1.03, 0.006, -0.118)), 0.0078, w.dye((GOLD, "ffd877")[i % 2], THREAD), (0, 0, -1), 5)
    d = unit(A(0, 0.82, 0.57)); B = aim(d); R = np.stack([B[:, 0], B[:, 2], -B[:, 1]], 1); c = A(0, 0.110, 0.020); w.part(at(turned([(0, 0.038), (0.05, 0.040), (0.08, 0.030), (0.47, 0.030)], 0.008), c, R), c - A(0.05, 0.03, 0.04), c + A(0.05, 0.42, 0.31), jade, 560, 0.0055, 0.0006)
    for k in (0.14, 0.24, 0.34, 0.44): t = np.linspace(0, 2 * np.pi, 20); w.cord(c + np.stack([np.cos(t) * 0.031, 0 * t + k, np.sin(t) * 0.031], 1).astype(F) @ R.T, 0.0075, w.dye(MINT, THREAD), R[:, 1], 6)


def sack(w, tied):
    dark, light, jade, gold = w.dye("54496d"), w.dye("75699a"), w.dye(JADE), w.dye(GOLD); ang = lambda P: np.arctan2(P[:, 2], P[:, 0])
    if tied: line = [(0.004, 0.16), (0.05, 0.245), (0.14, 0.285), (0.27, 0.272), (0.38, 0.195), (0.45, 0.085), (0.49, 0.045)]
    else: line = [(0.004, 0.17), (0.05, 0.225), (0.14, 0.262), (0.26, 0.266), (0.38, 0.238), (0.47, 0.208), (0.50, 0.215)]
    hull = turned(line, 0.03); top_y = line[-1][0]
    def f(P):
        k = np.clip(P[:, 1] / top_y, 0, 1); d = hull(P) + (0.010 * np.sin(ang(P) * 9 + 3 * P[:, 1]) + 0.005 * np.sin(ang(P) * 17 - 9 * P[:, 1])) * (k ** 2 * 1.1 + 0.15) + 0.008 * np.sin(P[:, 1] * 24 + 3 * np.sin(ang(P) * 2)) * (1 - k)
        return d if tied else smax(d, -smax(np.hypot(P[:, 0], P[:, 2]) - 0.180, 0.43 - P[:, 1], 0.02), 0.012)
    p = w.part(f, (-0.32, -0.005, -0.32), (0.32, 0.52, 0.32), dark, 2300, 0.0072, 0.0010)
    if tied:
        w.cord(np.stack([np.cos(RING[::3]) * 0.056, 0 * RING[::3] + 0.475, np.sin(RING[::3]) * 0.056], 1).astype(F), 0.014, w.dye(GOLD, THREAD), (0, 1, 0), 7); bow(w, (0, 0.475, 0.058), (0, 0.1, 1), 0.105, gold, gold)
        for s in (-1, 1): R = turn(z=-38 * s); c = A(0.075 * s, 0.560, 0); w.part(lambda P, c=c, R=R: smax(egg(0.060, 0.105, 0.040)((P - c) @ R) + 0.004 * np.sin(((P - c) @ R)[:, 0] * 150), 0.48 - P[:, 1], 0.01), c - A(0.13, 0.10, 0.05), c + A(0.13, 0.11, 0.05), light, 420, 0.005)
    else:
        cuff = lambda P: np.hypot((np.hypot(P[:, 0], P[:, 2]) - 0.218 - 0.010 * np.sin(ang(P) * 9 + 1.5)) * 1.0, (P[:, 1] - 0.497) * 0.72) - 0.022; c = w.part(cuff, (-0.27, 0.45, -0.27), (0.27, 0.54, 0.27), light, 1500, 0.006); w.sew(c, w.drop(cuff, ring(0.5, 0.497), inward()), True, "run", gap=0.046, length=0.030, thick=0.0050)
        w.part(at(drum(0.19, 0.01, 0.004), (0, 0.436, 0)), (-0.2, 0.42, -0.2), (0.2, 0.45, 0.2), w.dye("2c2638"), 160, 0.008)
    w.patch(p, round_rect(0.190, 0.145), (0, 0.215, 0.6), (0, 0, 1), jade, turned_=-10, tris=420, gap=0.032, length=0.032, thick=0.0046); w.button(w.drop(f, A((0, 0.215, 0.6)), (0, 0, -1))[0] + A(0, 0, 0.010), (0, 0, 1), 0.034, w.dye(GOLD, POLISHED))
    w.patch(p, star(0.062, 5, 0.5), (-0.6, 0.27, 0.15), (-1, 0.1, 0.2), w.dye(ROSE), tris=200, gap=0.026, length=0.020)


@prop
def bag(w): sack(w, False)
@prop
def tied_bag(w): sack(w, True)


@prop
def sock(w):
    gold, rose = w.dye(GOLD), w.dye(ROSE); f = lambda P: join(0.03, tube([(0, 0, -0.115, 0.046), (0, 0, 0.0, 0.050), (0.0, 0, 0.07, 0.056), (0.030, 0, 0.115, 0.058), (0.10, 0, 0.105, 0.052), (0.165, 0, 0.085, 0.045)], 26))(P * A(1, 1.75, 1) - A(0, 0.056, 0)) * 0.66
    s = w.part(f, (-0.06, -0.003, -0.17), (0.19, 0.07, 0.20), gold, 900, 0.0045)
    for z in (-0.060, -0.005, 0.050): p = w.part(lambda P, z=z: smax(smax(f(P) - 0.0035, -f(P) - 0.004, 0.003), np.abs(P[:, 2] - z) - 0.013, 0.004), (-0.065, -0.006, z - 0.02), (0.07, 0.075, z + 0.02), rose, 180, 0.004)
    w.part(lambda P: np.hypot(np.hypot(P[:, 0], (P[:, 1] - 0.032) * 1.75) - 0.040, P[:, 2] + 0.150) - 0.013, (-0.06, -0.003, -0.17), (0.06, 0.075, -0.13), rose, 260, 0.004); w.patch(s, oval(0.046, 0.040), (0.160, 0.3, 0.088), (0, 1, 0), w.dye(JADE), tris=120, gap=0.018, length=0.014)


@prop
def cup(w):
    a_, milk = w.dye("a"), w.dye(MILK); R = turn(x=84); c = A(0, 0.088, -0.10)
    def f(P): q = (P - c) @ R; r = np.hypot(q[:, 0], q[:, 2]); wall = 0.060 + 0.13 * q[:, 1]; return smax(smax(r - wall, np.maximum(-q[:, 1], q[:, 1] - 0.20), 0.010), -smax(r - wall + 0.011, 0.014 - q[:, 1], 0.008), 0.006)
    w.part(f, (-0.10, -0.01, -0.12), (0.10, 0.19, 0.12), a_, 760, 0.0052); t = np.linspace(0, 2 * np.pi, 27); w.cord(c + np.stack([np.cos(t) * 0.082, 0 * t + 0.20, np.sin(t) * 0.082], 1).astype(F) @ R.T, 0.0095, w.dye(MILK, THREAD), R[:, 1], 6)


@prop
def plate(w):
    ang = lambda P: np.arctan2(P[:, 2], P[:, 0]); r_ = lambda P: np.hypot(P[:, 0], P[:, 2]); f = lambda P: smax(r_(P) - 0.168 - 0.006 * np.cos(ang(P) * 12), np.abs(P[:, 1] - 0.014 - 0.030 * np.clip((r_(P) - 0.10) / 0.07, 0, 1) ** 1.5) - 0.0085, 0.008) * 0.9
    p = w.part(f, (-0.18, -0.003, -0.18), (0.18, 0.06, 0.18), w.dye(MILK), 800, 0.0055); w.sew(p, w.drop(f, ring(0.143, 0.3), (0, -1, 0)), True, "run", gap=0.036, length=0.023, thick=0.0040, color=ROSE)
    R = turn(y=25); c = A(0.03, 0.045, 0); w.part(lambda P: smax(slab(A((-0.055, -0.045), (0.06, -0.02), (0.055, 0.03), (-0.04, 0.045)), 0.05, 0.014, 0.012)(((P - c) @ R)[:, [0, 2, 1]]), 0.0 * P[:, 0] - 1, 0.01), c - 0.09 * A(1, 0.5, 1), c + 0.09 * A(1, 0.5, 1), w.dye("e9a45c"), 320, 0.0045); solid(w, egg(0.050, 0.014, 0.036), c + A(0, 0.026, 0), 0.055, w.dye("a"), 200, 0.0042); solid(w, egg(0.022, 0.013, 0.018), (-0.065, 0.032, 0.05), 0.025, w.dye("b"), 90, 0.004)


@prop
def napkin(w):
    def f(P): q = P - A(0, 0.056, 0); n = unit(q); return (np.linalg.norm(q * A(1, 1.15, 1), axis=1) - 0.072 - 0.013 * np.sin(n[:, 0] * 7 + n[:, 1] * 4) * np.cos(n[:, 2] * 8 - n[:, 0] * 3) - 0.010 * np.abs(np.sin(n[:, 1] * 8 + n[:, 2] * 7))) * 0.62
    p = w.part(f, (-0.10, -0.03, -0.10), (0.10, 0.145, 0.10), w.dye("fdf0e0"), 700, 0.005); t = np.linspace(0, 2 * np.pi, 90, endpoint=False); ring_ = A(0, 0.056, 0) + np.stack([np.cos(t) * 0.4, np.sin(t) * 0.16, np.sin(t) * 0.4], 1).astype(F); w.sew(p, w.drop(f, ring_, unit(A(0, 0.056, 0) - ring_)), True, "run", gap=0.034, length=0.022, thick=0.0036, color=ROSE)


@prop
def streamer(w):
    """A curl of ribbon, which is three fat yarns side by side."""
    t = np.linspace(0, 1, 66); a = t * 2 * np.pi * 4.2
    for k, d in ((-1, "b"), (0, MILK), (1, "b")): w.cord(np.stack([(t - 0.5) * 0.44 + k * 0.0150, 0.054 + np.sin(a) * 0.044, np.cos(a) * 0.066], 1).astype(F), 0.0098, w.dye(d, THREAD), (1, 0, 0), 5)
    solid(w, egg(0.020, 0.014, 0.020), (-0.22, 0.054, 0.066), 0.024, w.dye("b"), 90, 0.004)


@prop
def balloon_skin(w):
    a_ = w.dye("a", POLISHED); f = lambda P: (join(0.03, at(egg(0.120, 0.022, 0.074), (0, 0.020, 0)), at(egg(0.062, 0.022, 0.040), (0.125, 0.022, 0.03)), tube([(-0.09, 0.018, 0, 0.03), (-0.145, 0.018, 0, 0.013)], 6))(P) + 0.0035 * np.sin(P[:, 0] * 60 + P[:, 2] * 70) * np.cos(P[:, 2] * 50)) * 0.8
    w.part(f, (-0.17, -0.006, -0.09), (0.20, 0.055, 0.09), a_, 620, 0.0048); solid(w, turned([(0, 0.010), (0.012, 0.016), (0.026, 0.028)], 0.004), (-0.140, 0.020, 0), 0.032, a_, 120, 0.004, 0.0, turn(z=90)); x = np.linspace(-0.15, -0.36, 16); w.cord(np.stack([x, 0 * x + 0.008, np.sin(x * 42) * 0.03], 1).astype(F), 0.0048, w.dye(MILK, THREAD), (0, 1, 0), 5)


@prop
def carpet(w):
    """The old carpet, which was a nice one once."""
    wine, amber, teal, gold, rose, milk, grape = w.dye(WINE), w.dye("d98a2e"), w.dye("1d8280"), w.dye(GOLD), w.dye(ROSE), w.dye(MILK), w.dye("a05aca")
    mats = []
    for (x, z, y), d in (((3.00, 2.10, 0.010), wine), ((2.84, 1.94, 0.018), amber), ((2.66, 1.76, 0.024), teal)): mats.append(solid(w, block(x, 0.014, z, 0.006), (0, y, 0), (x / 2, 0.007, z / 2), d, 260, 0.014, 0.0))
    for flat, (x, z, y), c in ((mats[0], (2.92, 2.02, 0.0172), MILK), (mats[1], (2.75, 1.85, 0.0252), "fff2cd")): e = dense(round_rect(x, z, 120, 8), 0.02); w.sew(flat, np.c_[e[:, 0], np.full(len(e), y), e[:, 1]].astype(F), True, "run", gap=0.075, length=0.048, thick=0.0062, color=c)
    petals = w.part(slab(blossom(0.092, 6), 0.012, 0.005, 0.006), (-0.11, -0.11, -0.01), (0.11, 0.11, 0.01), rose, 150, 0.006, 0.0); hearts = w.part(egg(0.026, 0.026, 0.010), (-0.03, -0.03, -0.012), (0.03, 0.03, 0.012), gold, 40, 0.005, 0.0); petals.copies, hearts.copies = [], []; up = turn(x=-90)
    spots = [((i - 4) * 0.30, s * 0.72, (rose, milk)[i % 2 == 0]) for i in range(9) for s in (-1, 1)] + [(s * 1.17, (i - 1.5) * 0.36, (gold, milk)[i % 2]) for i in range(4) for s in (-1, 1)]
    for i, (x, z, d) in enumerate(spots): petals.copies.append((up @ turn(z=i * 17), A(x, 0.034, z), d, 1.0)); hearts.copies.append((up, A(x, 0.041, z), rose if d == gold else gold, 1.0))
    for r, d, y in ((0.60, gold, 0.030), (0.52, rose, 0.034), (0.36, milk, 0.038)): w.patch(lambda P, y=y: P[:, 1] - y, blossom(r, 10) if r > 0.5 else blossom(r, 8), (0, 0.4, 0), (0, 1, 0), d, up=(0, 0, -1), tris=320, voxel=0.009, thick=0.003, gap=0.056, length=0.038)
    w.patch(lambda P: P[:, 1] - 0.0415, blossom(0.23, 6), (0, 0.4, 0), (0, 1, 0), grape, up=(0, 0, -1), tris=260, voxel=0.007, thick=0.003, gap=0.044, length=0.030); w.part(at(egg(0.058, 0.010, 0.058), (0, 0.046, 0)), (-0.07, 0.03, -0.07), (0.07, 0.06, 0.07), gold, 120, 0.006, 0.0)
    for s in (-1, 1):
        for i in range(38): z = (i - 18.5) * 0.054; w.cord(A((1.485 * s, 0.010, z), (1.535 * s, 0.014, z + 0.006 * np.sin(i * 3)), (1.590 * s, 0.006, z + 0.014 * np.sin(i * 5))), A(0.010, 0.0115, 0.008), w.dye(MILK, THREAD), (0, 1, 0), 4)
