"""The hall's own furniture, and what the party brings in."""
from bits import *

PROPS = {}
def prop(f): PROPS[f.__name__.strip("_")] = f; return f


@prop
def door(w):
    jade, mint, deep, rose, gold = w.dye(JADE), w.dye(MINT), w.dye("20656a"), w.dye(ROSE), w.dye(GOLD, POLISHED)
    # A felt banner with its shapes cut right through.
    def banner(P, x):
        q = P - A(x, 1.262, 0.128); e = np.abs(q[:, 0]) - 0.238; low = -0.205 - 0.040 * np.abs(np.cos(q[:, 0] * np.pi / 0.095)) ** 0.7; d = smax(np.maximum(e, q[:, 1] - 0.235), low - q[:, 1], 0.01)
        for k in (-2, -1, 0, 1, 2): d = smax(d, 0.021 - (np.abs(q[:, 0] - k * 0.088) + np.abs(q[:, 1] - 0.188)) * 0.72, 0.008); d = smax(d, 0.014 - np.hypot(q[:, 0] - k * 0.095 - 0.0475 * 0, q[:, 1] + 0.185), 0.006)
        return smax(d, np.abs(q[:, 2]) - 0.007, 0.006)
    for s in (-1, 1):
        w.piece("left" if s < 0 else "right", (0.75 * s, 0, 0)); x = 0.375 * s
        leaf = solid(w, block(0.738, 1.69, 0.088, 0.028, 0.006), (x, 0.85, 0.046), (0.37, 0.85, 0.05), jade, 2200, 0.008)
        w.sew(leaf, face_line(w, leaf, dense(round_rect(0.690, 1.640, 90, 14), 0.02), (x, 0.85, 0.4)), True, gap=0.058, length=0.046, thick=0.0062)
        for y in (1.262, 0.412):
            p = w.patch(leaf, round_rect(0.600, 0.700, 60, 9), (x, y, 0.4), (0, 0, 1), mint, thick=0.014, tris=520, voxel=0.007, sew=False)
            q = w.patch(p, round_rect(0.525, 0.625, 60, 9), (x, y, 0.4), (0, 0, 1), deep, thick=0.010, tris=520, voxel=0.007, gap=0.048, length=0.036)
        w.part(lambda P, x=x: banner(P, x), (x - 0.25, 1.00, 0.11), (x + 0.25, 1.51, 0.145), rose, 2400, 0.0042, 0.0006)
        w.cord(A(*[(x + t, 1.495 - 0.010 * np.cos(t * 6), 0.142) for t in np.linspace(-0.245, 0.245, 12)]), 0.006, w.dye(MILK, THREAD), (0, 0, 1))
        flower(w, (x, 1.262, 0.137), (0, 0, 1), 0.118, w.dye(GOLD), w.dye(JADE, POLISHED), 8)
        flower(w, (x, 0.412, 0.118), (0, 0, 1), 0.185, rose, gold, 6)
        for k in (-1, 1): w.patch(q, oval(0.055, 0.15), (x + 0.16 * k, 0.215, 0.4), (0, 0, 1), w.dye(PEA), turned_=-52 * k, thick=0.010, tris=160, gap=0.026, length=0.018)
        solid(w, egg(0.056, 0.056, 0.042), (0.075 * s, 0.860, 0.128), 0.058, gold, 460, 0.004, 0.0); w.part(at(lambda P: np.hypot(np.hypot(P[:, 0], P[:, 1]) - 0.052, P[:, 2]) - 0.011, (0.075 * s, 0.860, 0.096)), (0.075 * s - 0.07, 0.79, 0.08), (0.075 * s + 0.07, 0.93, 0.112), w.dye(ROSE), 300, 0.004, 0.0004)


@prop
def window(w):
    wood, milk, rose, pink = w.dye("a9613a", WOOD), w.dye(MILK), w.dye(ROSE), w.dye("f0667a")
    frame_ = slab(arch(0.720, 0.62, 30), 0.092, 0.022); hole = outline(arch(0.625, 0.56, 30) + A(0, 0.06))
    frame = w.part(lambda P: smax(frame_(P - A(0, 0, 0.046)), -hole(P[:, :2]), 0.03), (-0.75, -0.01, -0.005), (0.75, 1.36, 0.10), wood, 2400, 0.008, 0.0005)
    w.part(at(slab(arch(0.655, 0.62, 30), 0.02, 0.004), (0, 0.03, 0.028)), (-0.68, 0.02, 0.01), (0.68, 1.33, 0.045), w.dye("9adfe6", SATIN), 200, 0.009, 0.0)
    for c, h in (((0, 0.66, 0.062), (0.050, 1.24, 0.040)), ((0, 0.62, 0.062), (1.27, 0.050, 0.038))): p = solid(w, block(*h, 0.015), c, A(*h) / 2, milk, 420, 0.005, 0.0008)
    for s in (-1, 1): w.cord(A(*[(0.3 * s + t, 1.02 - 0.5 * t * s, 0.041) for t in np.linspace(-0.09, 0.09, 6)]), 0.008, w.dye("dcf6f4", SATIN), (0, 0, 1))
    line = dense(arch(0.672, 0.62, 30)[1:-1], 0.02, False); w.sew(frame, w.drop(frame.f, np.c_[line, np.full(len(line), 0.3)].astype(F), (0, 0, -1)), False, gap=0.062, length=0.050, thick=0.0062)
    sill = solid(w, block(1.5, 0.105, 0.200, 0.028), (0, 0.056, 0.100), (0.75, 0.055, 0.1), wood, 620, 0.008, 0.0005)
    # Curtains: fat pleats gathered at a tie and flaring below it.
    for s in (-1, 1):
        for i in range(6):
            k = i / 5; top = A((0.02 + 0.62 * k) * s, 0.0, 0.135 + 0.018 * (i % 2)); top[1] = 0.645 + np.sqrt(max(0.69 ** 2 - top[0] ** 2, 0.0)) * 0.96; tie = A(s * (0.560 + 0.050 * k), 0.500, 0.150 + 0.012 * (i % 2)); hem = A(s * (0.475 + 0.190 * k), 0.135, 0.152 + 0.016 * (i % 2)); mid = top * 0.5 + tie * 0.5 + A(-0.07 * s * (1 - k), -0.085 * (1 - k), 0.012)
            rows = [(*top, 0.060), (*mid, 0.054), (*tie, 0.032), (*(tie * 0.45 + hem * 0.55), 0.042), (*hem, 0.050)]; f = tube(rows, 18); cut = lambda P, f=f: smax(smax(f(P * A(1, 1, 1)), 0.118 - P[:, 1] + 0.008 * np.sin(P[:, 0] * 60), 0.012), np.where(P[:, 1] > 0.62, np.hypot(P[:, 0], P[:, 1] - 0.62), np.abs(P[:, 0])) - 0.728, 0.012)
            lo = np.minimum.reduce([top, mid, tie, hem]) - 0.075; hi = np.maximum.reduce([top, mid, tie, hem]) + 0.075; lo[2] = 0.055; w.part(cut, lo, hi, pink if i % 2 else rose, 620, 0.0065, 0.0014)
        band = solid(w, lambda P: smax(egg(0.088, 0.048, 0.062)(P), np.abs(P[:, 1]) - 0.026, 0.012), (0.585 * s, 0.498, 0.155), (0.09, 0.03, 0.065), w.dye(GOLD), 420, 0.0045); w.button((0.585 * s, 0.498, 0.220), (0, 0, 1), 0.030, w.dye(MILK, POLISHED))
        for j in range(5): x = s * (0.475 + 0.0475 * j); w.cord(A((x - 0.014, 0.150, 0.205), (x - 0.007, 0.152, 0.212), (x + 0.007, 0.152, 0.212), (x + 0.014, 0.150, 0.205)), 0.0036, w.dye("f6e6bd", THREAD), (0, 0, 1), 5)
    w.sew(sill, A(*[(x, 0.056, 0.2) for x in np.linspace(-0.70, 0.70, 60)]), False, "run", gap=0.070, length=0.046, thick=0.0056)


@prop
def jukebox(w):
    wine, jade, gold, milk = w.dye(WINE), w.dye(JADE), w.dye(GOLD), w.dye(MILK)
    body = w.part(at(slab(arch(0.352, 0.94, 30), 0.41, 0.032, 0.008), (0, 0.004, -0.02)), (-0.38, -0.005, -0.25), (0.38, 1.32, 0.21), wine, 3000, 0.007)
    for z, way in ((0.4, -1), (-0.4, 1)):
        line = dense(arch(0.325, 0.94, 30)[1:-1] + A(0, 0.0), 0.02, False); w.sew(body, w.drop(body.f, np.c_[line, np.full(len(line), z)].astype(F), (0, 0, way)), False, gap=0.046, length=0.044, thick=0.0058)
    # A roll of lit felt runs up one side, over the top and down the other.
    path = lambda r: [(x, y, 0.200, 0.026) for x, y in dense(np.maximum(arch(r, 0.93, 20), A(-9, 0.045)), 0.14, False)]
    w.part(tube(path(0.278), 40), (-0.32, -0.03, 0.165), (0.32, 1.25, 0.235), w.dye("ffc247", GLOW), 1500, 0.006, 0.0)
    for k, (x, y) in enumerate(dense(arch(0.278, 0.93, 20), 0.215, False)[1:-1]):
        t = np.arctan2(max(y - 0.93, 0), x) if y > 0.93 else (0 if x > 0 else np.pi); B = turn(z=np.degrees(t)); solid(w, lambda P: smax(np.hypot(P[:, 0], P[:, 2]) - 0.035, np.abs(P[:, 1]) - 0.016, 0.012), (x, y, 0.200), 0.037, w.dye(ROSE), 200, 0.004, 0.0006, B)
    face = w.part(at(slab(arch(0.243, 0.915, 30), 0.020, 0.008), (0, 0.035, 0.192)), (-0.26, 0.02, 0.17), (0.26, 1.22, 0.215), jade, 900, 0.006, 0.0008)
    # The record, under a button.
    c = (0, 0.935, 0.212); solid(w, lambda P: smax(np.hypot(P[:, 0], P[:, 1]) - 0.198, np.abs(P[:, 2]) - 0.010, 0.006) + 0.0012 * np.sin(np.hypot(P[:, 0], P[:, 1]) * 420) * (np.hypot(P[:, 0], P[:, 1]) > 0.09), c, (0.2, 0.2, 0.014), w.dye("3a2038", SATIN), 900, 0.004, 0.0)
    lab = solid(w, lambda P: smax(np.hypot(P[:, 0], P[:, 1]) - 0.082, np.abs(P[:, 2]) - 0.010, 0.006), (0, 0.935, 0.222), (0.085, 0.085, 0.012), w.dye(ROSE), 260, 0.004, 0.0006); w.sew(lab, np.stack([0.068 * np.cos(RING), 0.935 + 0.068 * np.sin(RING), 0 * RING + 0.233], 1).astype(F), True, gap=0.027, length=0.020, thick=0.0030); w.button((0, 0.935, 0.236), (0, 0, 1), 0.032, w.dye(GOLD, POLISHED))
    # Keys on a padded shelf.
    shelf = solid(w, block(0.52, 0.115, 0.095, 0.034, 0.006), (0, 0.690, 0.222), (0.26, 0.06, 0.05), w.dye(ROSE), 800, 0.005); w.sew(shelf, face_line(w, shelf, dense(round_rect(0.485, 0.082, 60, 8), 0.01), (0, 0.690, 0.5)), True, gap=0.034, length=0.022, thick=0.0034)
    for i in range(7): solid(w, block(0.042, 0.052, 0.030, 0.010), ((i - 3) * 0.060, 0.690, 0.275), (0.021, 0.026, 0.015), w.dye((MILK, "ffe0a0", MINT)[i % 3], POLISHED), 110, 0.0035, 0.0)
    # Turned dowels over the speaker, and a star to hold them.
    w.part(at(slab(arch(0.178, 0.34, 20), 0.012, 0.005), (0, 0.095, 0.206)), (-0.19, 0.08, 0.19), (0.19, 0.63, 0.22), w.dye("4a2842"), 260, 0.005, 0.0008)
    for i in range(5): x = (i - 2) * 0.070; rod(w, (x, 0.115, 0.224), (x, 0.575 - 0.045 * (i - 2) ** 2, 0.224), 0.013, w.dye(HONEY, WOOD))
    st = solid(w, slab(star(0.110), 0.022, 0.008, 0.016), (0, 0.335, 0.247), (0.11, 0.11, 0.03), gold, 420, 0.0045); w.button((0, 0.332, 0.272), (0, 0, 1), 0.024, w.dye(ROSE, POLISHED))
    for s in (-1, 1): flower(w, (0.3535 * s, 0.52, -0.02), (s, 0, 0), 0.085, w.dye(MINT), w.dye(GOLD, POLISHED), 6, tris=360)


@prop
def cabinet(w):
    jade, mint, oak, rose, gold = w.dye(JADE), w.dye(MINT), w.dye("a9613a", WOOD), w.dye(ROSE), w.dye(GOLD, POLISHED)
    for x in (-0.54, 0.54):
        for z in (-0.13, 0.13): leg(w, x, z, 0.15, 0.040, oak)
    body = solid(w, block(1.27, 0.62, 0.385, 0.038, 0.008), (0, 0.440, 0), (0.64, 0.32, 0.2), jade, 2400, 0.008)
    for s in (-1, 1): w.sew(body, w.drop(body.f, A(*[(0.612 * s, y, 0.4) for y in np.linspace(0.18, 0.70, 30)]), (0, 0, -1)), False, gap=0.048, length=0.044, thick=0.0058)
    w.sew(body, A(*[(x, 0.168, 0.19) for x in np.linspace(-0.58, 0.58, 50)]), False, "run", gap=0.060, length=0.040, thick=0.0054)
    top = solid(w, block(1.35, 0.075, 0.445, 0.026), (0, 0.7825, 0), (0.675, 0.04, 0.223), oak, 900, 0.007, 0.0005)
    runner = w.part(lambda P: smax(smax(top.f(P) - 0.006, -top.f(P) - 0.006, 0.004), np.abs(P[:, 0]) - 0.30 + 0.0, 0.006), (-0.31, 0.70, -0.24), (0.31, 0.832, 0.24), w.dye(MILK), 700, 0.0055, 0.0006)
    for s in (-1, 1): w.sew(runner, A(*[(0.285 * s, 0.825, z) for z in np.linspace(-0.20, 0.20, 30)]), False, gap=0.032, length=0.026, thick=0.0038, color=ROSE)
    for s in (-1, 1):
        c = (0.300 * s, 0.455); p = w.patch(body, round_rect(0.545, 0.475, 60, 9), (*c, 0.5), (0, 0, 1), mint, thick=0.016, tris=640, voxel=0.006, sew=False)
        w.sew(p, face_line(w, p, dense(round_rect(0.515, 0.445, 60, 9), 0.01), (*c, 0.5)), True, gap=0.045, length=0.038, thick=0.0054, over=body)
        z = w.drop(p.f, A((*c, 0.5)), (0, 0, -1))[0, 2]; flower(w, (0.315 * s, 0.46, z), (0, 0, 1), 0.150, rose, gold, 6, tris=640)
        for k in (-1, 1): w.patch(p, oval(0.05, 0.13), (0.315 * s + 0.155 * k, 0.325, 0.5), (0, 0, 1), w.dye(LEAF), turned_=-48 * k, thick=0.009, tris=150, gap=0.026, length=0.018, color=PEA)
        solid(w, egg(0.030, 0.030, 0.026), (0.068 * s, 0.47, 0.232), 0.032, gold, 260, 0.003, 0.0)


@prop
def lamp(w):
    oak, brass, jade, gold, rose, wine = w.dye(OAK, WOOD), w.dye("e0a23a", POLISHED), w.dye(JADE), w.dye("ffc04a"), w.dye(ROSE, THREAD), w.dye(WINE, THREAD)
    foot = w.part(turned([(0, 0.196), (0.03, 0.200), (0.052, 0.175), (0.066, 0.120), (0.085, 0.070), (0.11, 0.040)], 0.012), (-0.22, -0.005, -0.22), (0.22, 0.12, 0.22), oak, 620, 0.006, 0.0005)
    w.part(turned([(0.10, 0.030), (0.30, 0.022), (0.34, 0.040), (0.38, 0.022), (0.72, 0.022), (0.76, 0.038), (0.80, 0.022), (1.10, 0.020)], 0.006), (-0.05, 0.09, -0.05), (0.05, 1.11, 0.05), brass, 700, 0.005, 0.0)
    for y in (0.150, 0.925): p = solid(w, egg(0.070, 0.082, 0.070), (0, y, 0), 0.085, jade, 420, 0.005); w.sew(p, p and ring(0.070, y), True, gap=0.030, length=0.030, thick=0.0036)
    shade_ = turned([(1.055, 0.243), (1.10, 0.238), (1.22, 0.196), (1.32, 0.158), (1.392, 0.130)], 0.012); hollow = turned([(0.9, 0.250), (1.055, 0.226), (1.10, 0.220), (1.22, 0.178), (1.345, 0.130)], 0.01)
    shade_f = lambda P: smax(shade_(P) + 0.0035 * np.cos(np.arctan2(P[:, 2], P[:, 0]) * 12), -hollow(P), 0.008); shade = w.part(shade_f, (-0.26, 1.04, -0.26), (0.26, 1.41, 0.26), gold, 2800, 0.0055)
    w.part(at(egg(0.060, 0.075, 0.060), (0, 1.165, 0)), (-0.07, 1.08, -0.07), (0.07, 1.25, 0.07), w.dye("ffe7a8", GLOW), 200, 0.007, 0.0)
    for y, r, c in ((1.083, 0.30, ROSE), (1.372, 0.22, ROSE)): w.sew(shade, w.drop(shade_f, ring(r, y), inward()), True, gap=0.036, length=0.042, thick=0.0054, color=c)
    for i in range(6):
        a = np.pi / 3 * i + 0.26; d = A(np.sin(a), 0, np.cos(a)); p = w.drop(shade_f, (d * 0.4 + A(0, 1.225, 0))[None], -d)[0]; flower(w, p, d + A(0, 0.36, 0), 0.054, w.dye(MILK if i % 2 else MINT), w.dye(ROSE, POLISHED), 5, tris=240)
    # The fringe is plied yarn, every strand its own length.
    for i in range(44):
        a = 2 * np.pi * i / 44; d = A(np.sin(a), 0, np.cos(a)); l = 0.085 + 0.018 * np.sin(i * 2.1); w.cord(spline([d * 0.234 + A(0, 1.068, 0), d * 0.240 + A(0, 1.068 - l * 0.5, 0), d * (0.236 + 0.006 * np.sin(i * 3.3)) + A(0, 1.068 - l, 0)], 6), A(0.010, 0.0115, 0.012, 0.0125, 0.012, 0.0085), rose if i % 2 else wine, d, 6, open_=A(0.6, 0.8, 1, 1, 1, 1))
    solid(w, egg(0.042, 0.044, 0.042), (0, 1.408, 0), 0.046, jade, 300, 0.004); w.cord(ring(0.050, 1.390)[::8].tolist() + [ring(0.050, 1.390)[0].tolist()], 0.008, w.dye(ROSE, THREAD))


@prop
def speaker(w):
    """Two cabinets with one big paper eye each."""
    plum, mint, dark, gold = w.dye("5b3a72"), w.dye(MINT), w.dye("33203f"), w.dye(GOLD, POLISHED)
    for i, yaw in enumerate((6, -6)):
        y = 0.305 + i * 0.600; B = turn(y=yaw); c = A(0, y, 0); box = solid(w, block(0.610, 0.590, 0.440, 0.050, 0.012), c, (0.36, 0.31, 0.27), plum, 2000, 0.007, basis=B)
        w.sew(box, face_line(w, box, dense(round_rect(0.545, 0.525, 70, 9), 0.01), c + B[:, 2] * 0.5, B[:, 2]), True, gap=0.046, length=0.042, thick=0.0058)
        q = lambda P, c=c, B=B: (P - c) @ B
        def cone(P, q=q): v = q(P); r = np.hypot(v[:, 0], v[:, 1]); z = v[:, 2] - 0.232; roll = np.hypot(r - 0.178, z - 0.004) - 0.032; dish = np.maximum(r - 0.165, np.abs(z + 0.006 + 0.05 * (0.165 - r)) - 0.012); return smin(roll, dish, 0.016)
        p = w.part(cone, c + B[:, 2] * 0.225 - A(0.225, 0.225, 0.075), c + B[:, 2] * 0.225 + A(0.225, 0.225, 0.075), mint, 1500, 0.005); circle = np.stack([np.cos(RING), np.sin(RING)], 1).astype(F)
        w.sew(p, face_line(w, p, circle * 0.196, c + B[:, 2] * 0.5, B[:, 2]), True, gap=0.046, length=0.038, thick=0.0050, over=box)
        w.sew(p, face_line(w, p, circle * 0.120, c + B[:, 2] * 0.5, B[:, 2]), True, "run", gap=0.040, length=0.026, thick=0.0036, color=JADE)
        solid(w, egg(0.078, 0.078, 0.046), c + B[:, 2] * 0.236, 0.08, dark, 420, 0.0045, basis=B)
        for x in (-1, 1): w.button(w.drop(box.f, (c + B @ A(0.245 * x, 0.235, 0.5))[None], -B[:, 2])[0] + B[:, 2] * 0.004, B[:, 2], 0.022, gold)
    w.patch(box, blossom(0.06, 5), A(0.10, 1.6, 0.02), (0, 1, 0), w.dye(ROSE), up=(0, 0, -1), tris=200)


@prop
def stool(w):
    oak, a_, dark, pale = w.dye("a9613a", WOOD), w.dye("a"), w.dye("dark"), w.dye("pale")
    for i in range(4):
        t = np.pi / 4 + i * np.pi / 2; d = A(np.sin(t), 0, np.cos(t)); rod(w, d * 0.218 + A(0, 0.022, 0), d * 0.150 + A(0, 0.34, 0), 0.026, oak, 260, 0.032)
    for i in range(4): t = np.pi / 4 + i * np.pi / 2; u = t + np.pi / 2; rod(w, A(np.sin(t), 0, np.cos(t)) * 0.190 + A(0, 0.13 + 0.03 * (i % 2), 0), A(np.sin(u), 0, np.cos(u)) * 0.190 + A(0, 0.13 + 0.03 * (i % 2), 0), 0.014, oak, 80)
    seat_f = lambda P: smax(drum(0.262, 0.125, 0.050)(P - A(0, 0.3685, 0)) + 0.0035 * np.cos(np.arctan2(P[:, 2], P[:, 0]) * 16) * (np.hypot(P[:, 0], P[:, 2]) > 0.2), 0.302 - P[:, 1], 0.01); seat = w.part(seat_f, (-0.28, 0.29, -0.28), (0.28, 0.445, 0.28), a_, 2200, 0.006)
    w.sew(seat, w.drop(seat_f, ring(0.4, 0.335), inward()), True, gap=0.046, length=0.050, thick=0.0062)
    top = w.patch(seat, oval(0.36, 0.36, 48), (0, 0.8, 0), (0, 1, 0), pale, up=(0, 0, -1), tris=420, thick=0.005, gap=0.036, length=0.030)
    w.button((0, 0.4365, 0), (0, 1, 0), 0.050, w.dye("b", POLISHED))


@prop
def side_table(w):
    oak, a_, b_, dark, pale = w.dye("a9613a", WOOD), w.dye("a"), w.dye("b"), w.dye("dark"), w.dye("pale")
    w.part(turned([(0, 0.335), (0.03, 0.340), (0.055, 0.290), (0.085, 0.150), (0.13, 0.075), (0.18, 0.052), (0.25, 0.070), (0.31, 0.105), (0.37, 0.070), (0.43, 0.048), (0.50, 0.070), (0.56, 0.200), (0.585, 0.300)], 0.01), (-0.36, -0.005, -0.36), (0.36, 0.60, 0.36), oak, 2000, 0.007, 0.0005)
    solid(w, hoop(0.088, 0.019), (0, 0.222, 0), (0.11, 0.02, 0.11), pale, 420, 0.005, 0.0006)
    top_f = at(drum(0.398, 0.066, 0.028), (0, 0.602, 0)); top = w.part(top_f, (-0.42, 0.56, -0.42), (0.42, 0.645, 0.42), a_, 1900, 0.0065)
    w.sew(top, w.drop(top_f, ring(0.6, 0.600), inward()), True, gap=0.050, length=0.050, thick=0.0060)
    # A sun in the middle, ray by ray.
    for i in range(12): t = 2 * np.pi * i / 12; w.patch(top, oval(0.062, 0.150, 24), (0.245 * np.sin(t), 0.9, 0.245 * np.cos(t)), (0, 1, 0), b_ if i % 2 else pale, turned_=-np.degrees(-t), up=(0, 0, 1), tris=110, thick=0.005, gap=0.030, length=0.018, style="run")
    p = w.patch(top, oval(0.27, 0.27, 40), (0, 0.9, 0), (0, 1, 0), dark, up=(0, 0, 1), tris=300, thick=0.005, gap=0.032, length=0.026)


@prop
def papel_picado(w):
    """Felt flags with their shapes cut right through, pegged to plied yarn."""
    wide, n, drop_ = 1.8, 7, 0.710; y0 = 0.178 - 0.0045
    yarn = lambda t: A((t - 0.5) * wide, y0 - drop_ * t * (1 - t), 0.030); w.cord(A(*[yarn(t) for t in np.linspace(0, 1, 60)]), 0.0075, w.dye(MILK, THREAD), (0, 0, 1))
    def flag(P, hearts):
        x, y = P[:, 0], P[:, 1]; low = -0.176 - 0.016 * np.abs(np.cos(x * np.pi / 0.0425)) ** 0.7; d = smax(np.maximum(np.abs(x) - 0.108, y - 0.004), low - y, 0.006); m = np.abs(x)
        if hearts: q = np.stack([m, y + 0.100], 1); h = np.minimum(np.hypot(q[:, 0] - 0.0185, q[:, 1] - 0.012) - 0.0235, np.maximum((q[:, 0] + q[:, 1] * -0.95 - 0.0425) * 0.72, q[:, 1] - 0.012)); hole = np.maximum(h, -np.minimum(np.abs(h + 0.0), 9) * 0 - 0.03); d = smax(d, -hole, 0.004)
        else:
            a = np.arctan2(y + 0.095, x); r = np.hypot(x, y + 0.095); hole = np.maximum(r - 0.018 - 0.027 * np.abs(np.cos(a * 3)) ** 0.8, 0.011 - r); d = smax(d, -hole * 0.8, 0.004)
        for cx in (0.040, 0.080): d = smax(d, 0.0115 - (np.abs(m - cx) + np.abs(y + 0.032)) * 0.72, 0.003); d = smax(d, 0.0085 - np.hypot(m - cx, y + 0.150), 0.003)
        for cy in (-0.075, -0.115): d = smax(d, 0.0125 - np.hypot((m - 0.079) * 1.5, y - cy), 0.003)
        d = smax(d, 0.0085 - np.hypot(x, y + 0.155), 0.003)
        return smax(d, np.abs(P[:, 2] - 0.010 * np.sin(x * 22 + 0.6) * np.clip(-y / 0.18, 0, 1)) * 0.96 - 0.0042, 0.004)
    colors = [w.dye(c) for c in ("a", "b", "dark")]
    for k in (0, 1):
        p = w.part(lambda P, k=k: flag(P, k == 0), (-0.115, -0.20, -0.02), (0.115, 0.01, 0.02), colors[k], 1500, 0.0026, 0.0004); p.copies = []
        for i in range(k, n, 2):
            m = (i + 0.5) / n; a, b = yarn(i / n), yarn((i + 1) / n); tilt = np.degrees(np.arctan2(b[1] - a[1], b[0] - a[0])); c = (a + b) / 2; B = turn(z=tilt); p.copies.append((B, c + A(0, 0.002, 0.004), colors[i % 3], 1.0))
            for x in np.linspace(-0.088, 0.088, 6): q = c + B @ A(x, -0.002, 0.006); w.cord(A(q + B @ A(-0.004, -0.013, 0.0), q + B @ A(-0.002, -0.003, 0.0075), q + B @ A(0.003, 0.009, 0.0035), q + B @ A(0.004, 0.013, -0.006)), 0.0029, w.dye("fff2cd", THREAD), (0, 0, 1), 5)
    for s in (0, 1): tassel(w, yarn(s) + A(0.012 * (1 - 2 * s), 0, 0), 0.10, 0.020, w.dye("b", THREAD), w.dye("dark"))
