"""Estela's quince gown, after her round 1 outfit: one full dome round her back
and hips, open at her chest. Scalloped sheer gold lies over gathered pink net,
with felt flowers, sequins, a big satin bow at her tail, small bows on her
plates, a beaded crown and one slipper. Nobody knows where the other one is.
Run after art/estela.py: python art/estela_dress.py [pieces]"""
from couture import *
import estela as girl

q, K, w_ = girl.q, girl.K, girl.w
NET, NET_DEEP, GOLD, SHEER, ROSE, SATIN, PEACH, LIP, METAL, GEM, FELT_GOLD = (hexa(k) for k in ("efaaa6", "c07874", "e59a45", "f0ab9c", "f3a6a4", "ee9fa5", "ffbd9c", "fbb2b4", "e8b650", "d95f86", "dca53a"))


def waist(t):
    """From one shoulder, along her flank under her plates, over her tail, and back."""
    a = np.abs(t); k = (0, 0.12, 0.30, 0.52, 0.74, 0.90, 1); along = girl.at_x(np.interp(a, k, (655, 640, 585, 485, 375, 292, 248))); turn = np.interp(a, k, (np.pi, 2.55, 2.22, 2.16, 2.02, 1.82, 1.50))
    from scipy.ndimage import gaussian_filter1d
    c, d = girl.loaf.ray(along, np.sign(t + 1e-9) * turn); P = lay(girl.loaf, c, d, far=0.5, many=140); P = gaussian_filter1d(P, 7, axis=0, mode="nearest"); return P + unit(gradient(girl.loaf, P)) * 0.010
def hem(size):
    def f(t):  # Widest at her hips, and drawn in beside her front legs.
        a = np.radians(180 - 180 * np.interp(np.abs(t), (0, 0.5, 0.8, 1), (0, 0.40, 0.66, 0.795))); r = np.interp(np.abs(t), (0, 0.45, 0.70, 0.86, 1), (475, 452, 430, 395, 335)) * size
        from scipy.ndimage import gaussian_filter1d
        r, a = gaussian_filter1d(r, 9, mode="nearest"), gaussian_filter1d(a, 9, mode="nearest"); return np.stack([np.sign(t) * np.sin(a) * r * K, 0 * t + 0.008, (440 - 392 - r * np.cos(a)) * K], 1)
    return f
def start(size=1.0): return Atelier(w_, girl.body, waist, hem(size), parent=lambda t: "chest" if abs(t) > 0.75 else "hips")
def on(bone): return dict(j=np.array([w_.id(bone), 0, 0, 0], np.uint16), w=np.array([1, 0, 0, 0], np.float32))


def skirt(piece, size):
    g = start(size); wool = lambda P, s=9, k=0: 0.5 + 0.5 * fbm(P.reshape(-1, 3), s, 60 + k, 3).reshape(P.shape[:-1])
    full = lambda n: max(6, int(round(n * (0.35 + 0.65 * size))))
    # Bottom up: each layer hangs over the tucked-in top of the one below.
    plan = {"net2": g.ruffle("net2", 0.62, 0.985, 2.5, full(40), 0.000, jitter=0.42, seed=2), "net2b": g.ruffle("net2b", 0.66, 1.0, 2.3, full(37), 0.010, jitter=0.42, seed=5), "net2c": g.ruffle("net2c", 0.70, 1.0, 2.0, full(33), 0.020, jitter=0.45, seed=15),
            "gold2": g.ruffle("gold2", 0.44, 0.865, 1.65, full(17), 0.070, 15, 20, seed=3, scallops=(full(14), 0.034)),
            "net1": g.ruffle("net1", 0.24, 0.585, 2.5, full(36), 0.070, jitter=0.42, seed=7), "net1b": g.ruffle("net1b", 0.28, 0.61, 2.3, full(33), 0.078, jitter=0.42, seed=8), "net1c": g.ruffle("net1c", 0.32, 0.625, 2.0, full(30), 0.088, jitter=0.45, seed=18),
            "gold1": g.ruffle("gold1", 0.08, 0.40, 1.65, full(16), 0.102, 13, 20, seed=4, scallops=(full(13), 0.034)),
            "top": g.ruffle("top", 0.05, 0.20, 1.5, full(15), 0.104, 11, 18, seed=9, scallops=(full(12), 0.028))}
    cloth = {"net": (0.0075, 0.9), "gold": (0.016, 0.9), "top": (0.016, 0.9)}
    hung = hang({n: dict(G=p["G"], H=p["H"], mass=cloth[n.rstrip("12bc")][0], bend=cloth[n.rstrip("12bc")][1], frames=24) for n, p in plan.items()})
    tri = np.linspace(-0.955, 0.955, 120); G = np.stack([g.D(tri, v, -0.012) for v in np.linspace(0.02, 0.97, 16)]); G[..., 1] = np.maximum(G[..., 1], 0.02); V = np.repeat(np.linspace(0.02, 0.97, 16), 120); j, w = g.weigh(G, np.tile(tri, 16), V)
    g.sheet("gauze", G, NET_DEEP * 1.15, w_.at("hips"), k=V, j=j, w=w)  # A plain petticoat closes it.
    for n, p in plan.items():
        P = hung[n]; r, m = P.shape[:2]; P[..., 1] = np.maximum(P[..., 1], 0.005); j, w = g.weigh(P, p["t"], p["v"]); k = np.repeat(np.linspace(0, 1, r), m); uv = np.stack([np.tile(p["S"], (r, 1)), np.linspace(0, 1, r)[:, None] * np.linalg.norm(np.diff(P, axis=0), axis=2).sum(0)[None]], -1).reshape(-1, 2)
        if n.startswith("net"):
            outer = n[-1] in "bc"; deep = (p["out"] / p["out"].max())[None, :] * np.ones((r, 1)); tone = NET_DEEP + (NET * (1.06 if outer else 0.96) - NET_DEEP) * (0.30 + 0.70 * smooth(deep, 0.05, 0.7))[..., None] * (0.90 + 0.10 * np.linspace(0, 1, r))[:, None, None]
            g.sheet("net" if outer else "gauze", P, tone, w_.at("hips"), uv, k, j, w); continue
        thin = smooth(wool(P, 11), 0.36, 0.66) * (0.35 if n != "top" else 1.0); tone = GOLD + (SHEER - GOLD) * thin[..., None] if n != "top" else hexa("efb3a8") + (GOLD - hexa("efb3a8")) * (0.35 * (1 - thin))[..., None]
        N = g.sheet("sheer", P, tone, w_.at("hips"), uv, k, j, w); g.hem(P, N, p["t"], p["v"], j, w, LIP, METAL); J, W = j.reshape(r, m, 4), w.reshape(r, m, 4); far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[-1], axis=0), axis=1))])
        if n != "top":
            for d in np.arange(0.06, far[-1] - 0.03, 0.190):
                i = int(np.searchsorted(far, d + g.luck.uniform(-0.035, 0.035))); i = min(i, m - 1); i = max(range(max(i - 9, 0), min(i + 10, m)), key=lambda c: p["out"][c]); row = int(r * g.luck.uniform(0.70, 0.84)); g.flower(P[row, i] + N[row, i] * 0.004, N[row, i], 0.0385 * g.luck.uniform(0.9, 1.08), (ROSE if g.luck.random() < 0.72 else PEACH) * 1.02, METAL, J[row, i], W[row, i])
        for _ in range(int(far[-1] * (46 if n != "top" else 34))):  # Loose gold, thinning toward her waist.
            i, row = g.luck.integers(2, m - 2), int((r - 2) * g.luck.power(2.2)); at = P[row, i] + N[row, i] * 0.004
            if g.luck.random() < 0.34: g.sequin(at, N[row, i], 0.0078 * g.luck.uniform(0.8, 1.1), METAL, J[row, i], W[row, i], 8)
            else: g.bead(at, 0.0030 * g.luck.uniform(0.8, 1.4), METAL, J[row, i], W[row, i])
    sash(g); return g


def sash(g):
    """A soft band, wrapped and twisted, with flowers along it."""
    t = np.linspace(-1, 1, 260); c = waist(t); n = unit(gradient(girl.loaf, c)); tan = unit(np.gradient(c, axis=0)); down = np.cross(tan, n); down *= np.sign((down * [0, -1, 0]).sum(1, keepdims=True) + 1e-9); a = np.linspace(-1, 1, 15); rows = []
    for k in a: fold = 0.0042 * np.sin(k * 8 + t * 7 + 0.9 * np.sin(t * 11)) + 0.0025 * np.sin(k * 15 - t * 9); rows.append(c - down * 0.014 + down * ((k * 0.036 + 0.002) * (0.72 + 0.28 * np.cos(t * 1.4)) * (1 - 0.72 * smooth(np.abs(t), 0.90, 1)))[:, None] + n * (0.010 + 0.024 * np.sqrt(1 - 0.96 * k * k) + fold)[:, None])
    G = np.stack(rows); j, w = w_.weigh(girl.body, G.reshape(-1, 3)); tone = ROSE * 1.02 + (PEACH - ROSE) * smooth(fbm(G.reshape(-1, 3), 9, 77, 2), -0.2, 0.5)[:, None]; g.sheet("fleece", G, tone, girl.loaf.c[150], j=j, w=w)
    for k in (-0.80, -0.55, -0.30, 0.30, 0.55, 0.80):
        i = np.argmin(np.abs(t - k)); m = 7 * 260 + i; g.flower(G[7, i] + n[i] * 0.004, n[i], 0.030, ROSE * 1.05 if k != 0.55 else PEACH, METAL, j[m], w[m])
    for side in (-1, 1):  # Round the top of each front leg.
        u = np.linspace(-0.25, np.pi * 1.02, 60); c0 = A(*q(272, 690, 74 * side)); d = unit(np.stack([side * (0.95 - 0.75 * smooth(u, 1.6, 3.1)), 0.9 * np.sin(u), -np.cos(np.pi - u) * 0.9], 1)); both = lambda P: np.minimum(girl.loaf(P), girl.px_ball(272, 712, 80 * side, 41, 76, 42)(P)); line = lay(both, np.tile(c0, (60, 1)), d, far=0.3, many=120); nn = unit(gradient(both, line))
        from scipy.ndimage import gaussian_filter1d
        line = gaussian_filter1d(line, 2, axis=0, mode="nearest"); j1, w1 = w_.weigh(girl.body, line); g.tube("fleece", line + nn * 0.005, 0.0125, ROSE, 9, 0.7, nn, j1, w1)
        i = 0 if side < 0 else 259; at, nn = G[7, i] + A(0.020 * side, 0, -0.050), unit(n[i] + A(0, 0.1, -0.9)); j2, w2 = j[7 * 260 + i], w[7 * 260 + i]
        if side < 0:
            g.flower(at + nn * 0.016, nn, 0.066, PEACH * 1.04, METAL, j2, w2, 7, 16); v = np.linspace(0, 1, 26)
            for k, (long, out) in enumerate(((0.215, 0.030), (0.150, 0.060))):  # Loose satin ends.
                line = at + A(0, -0.02, 0) + A(-out - 0.01, 0, -0.018 + 0.03 * k) * v[:, None] + A(0, -long, 0) * v[:, None] + nn * (0.006 + 0.008 * np.sin(v * 6 + k))[:, None]; S = unit(np.cross(A(0, 1, 0), nn)); wd = 0.014 + 0.012 * smooth(v, 0, 0.5); R = np.stack([line + S * (c_ * wd)[:, None] + nn * (0.003 * np.cos(c_ * 2 + v * 5))[:, None] for c_ in np.linspace(-1, 1, 7)]); R[:, -1, 1] += np.linspace(-1, 1, 7) * 0.014
                g.sheet("ribbon", R, SATIN, at - nn, uv=np.stack([np.tile(v * long, (7, 1)), np.tile(np.linspace(0, 1, 7)[:, None], (1, 26))], -1).reshape(-1, 2), k=0.045, j=np.tile(j2, (182, 1)), w=np.tile(w2, (182, 1)))
        else: g.flower(at + nn * 0.010, nn, 0.054, ROSE * 1.05, METAL, j2, w2)


def slipper(g):
    b = "leg_fl"; f_ = lambda P: smax(smin(girl.px_ball(258, 846, -93, 64, 30, 53)(P), girl.px_ball(232, 853, -93, 40, 19, 44)(P), 20 * K), 0.002 - P[:, 1], 0.006); hole = girl.px_ball(282, 808, -93, 52, 30, 50)
    shoe = lambda P: smax(f_(P), -hole(P), 0.006); g.blob("ribbon", shoe, A(*q(150, 870, -160)), A(*q(345, 800, -25)), 0.0034, lambda v, n: np.where((v[:, 1] < 0.0105)[:, None], hexa("b98552"), hexa('e5a196')), **on(b), k=0.0)
    c, line = A(*q(262, 850, -93)), []  # Piping where the opening meets the shoe.
    for a in np.linspace(0, 2 * np.pi, 60):
        e = np.linspace(0.05, 1.50, 160); d = np.stack([np.cos(e) * np.cos(a), np.sin(e), np.cos(e) * np.sin(a)], 1); P = lay(f_, np.tile(c, (160, 1)), d, far=0.25, many=160); h = hole(P); line.append(P[np.argmax(h < 0)] if (h < 0).any() else P[-1])
    line = np.array(line); g.tube("ribbon", line, 0.0050, hexa('eab0a4'), 7, j=np.tile(on(b)["j"], (60, 1)), w=np.tile(on(b)["w"], (60, 1))); at = A(*q(216, 838, -93)); g.flower(at + A(0, 0.018, -0.012), A(-0.35, 0.8, -0.6), 0.040, PEACH, METAL, **on(b), seg=12)


def small_bows(g):
    for i, (base, up, face, tall, plate) in enumerate(girl.PLATES):
        if tall < 0.11: continue
        # Each plate has a different thickness. Set the back of the knot
        # into its own surface on each side of the cupped panel.
        size = interp(tall, (0.11, 0.22), (0.036, 0.050))
        normal = unit(face - up * (face @ up))
        start = base + up * tall * 0.66
        for n in (-normal, normal):
            seat = lay(plate, start[None], n[None], far=0.04, many=8)[0]
            g.bow(seat - n * size * .09, n, up, size, SATIN * 1.03,
                  **on("plate%d" % i), tails=1.15, rows=5)


def bow(piece, kind):
    g = start(); t, v = np.array([-0.235]), np.array([0.20]); at = g.D(t, v, 0.150)[0]; n = unit(A(-0.80, 0.30, 0.52)); j, w = g.weigh(at[None], t, v)
    if kind < 2:
        size = 0.172 if kind == 0 else 0.085
        def drape(line, v, side): return line + np.outer(v ** 1.3, A(-0.17, 0.05, 0.03))  # Over the skirt.
        g.bow(at + n * 0.009, n, A(0, 1, 0), size, SATIN, j[0], w[0], tails=1.55, drape=drape)
    else:
        g.flower(at + n * 0.03, n, 0.085, PEACH * 1.03, METAL, j[0], w[0], 8, 16)
        for a in (-1, 1): g.flower(at + A(0.02, -0.02, 0.10) * a + n * 0.03, n, 0.046, ROSE * 1.05, METAL, j[0], w[0], 6, 12)
    small_bows(g); slipper(g); return g


def crown(piece, kind):
    """Gold felt points round a stone, edged with beads."""
    g = start(); c = A(*q(150, 453)); r = 0.065; tip = 0.69; R = np.array([[1, 0, 0], [0, np.cos(tip), -np.sin(tip)], [0, np.sin(tip), np.cos(tip)]])
    points = (((0, 0.088, 0.026), (0.66, 0.070, 0.020), (-0.66, 0.070, 0.020), (1.22, 0.056, 0.018), (-1.22, 0.056, 0.018), (1.66, 0.042, 0.013), (-1.66, 0.042, 0.013)), ((0, 0.058, 0.040), (0.95, 0.050, 0.030), (-0.95, 0.050, 0.030)), tuple((a, 0.052, 0.016) for a in np.linspace(-1.5, 1.5, 7)))[kind]
    def flat(s, y):  # Her crown, unrolled.
        d = np.maximum(np.abs(y - 0.010) - 0.010, np.abs(s) - 1.75 * r)
        for a, h, wd in points:
            k = np.clip((y - 0.010) / (h - 0.010), 0, 1); half = wd * (np.sin(np.pi * np.clip(0.28 + 0.72 * k, 0, 1)) ** 0.85) * (1 - 0.0 * k); leaf = np.maximum(np.abs(s - a * r) - half, np.maximum(0.008 - y, y - h)) * 0.72
            hole_ = np.hypot((s - a * r) / 0.55, (y - h * 0.47) / 1.0) - h * 0.15
            d = np.minimum(d, leaf if a == 0 and kind != 1 else np.maximum(leaf, -hole_))
        return d
    # Drop the band and its beads together where the dome falls
    # away behind the brow. The centre stays clear of the arches.
    def drop(s):
        t = np.clip((np.abs(s/r) - .65) / 1.035, 0, 1)
        return K * 16 * t*t*(3-2*t)
    def shape(P):
        Q = (P - c) @ R
        s = np.arctan2(Q[:, 0], -Q[:, 2]) * r
        y = Q[:, 1] + drop(s)
        h = np.abs(np.hypot(Q[:, 0], Q[:, 2]) - r - 0.10*y) - 0.0022
        return smax(flat(s, y), h, 0.004) - 0.0026
    g.blob("fleece", shape, c - A(0.10, 0.04, 0.10), c + A(0.10, 0.115, 0.10), 0.0024, lambda v, n: FELT_GOLD * (0.94 + 0.10 * noise(v, 180, 3))[:, None], **on("head"))
    place = lambda s, y, out=0.0055: c + R @ A(np.sin(s / r) * (r + 0.10 * y + out), y-drop(s), -np.cos(s / r) * (r + 0.10 * y + out))
    for s in np.arange(-1.70 * r, 1.70 * r, 0.0098): g.bead(place(s, 0.0055), 0.0027, METAL, **on("head")); g.bead(place(s + 0.005, 0.0165), 0.0020, METAL * 1.05, **on("head"))
    for a, h, wd in points:
        for k in np.linspace(0.16, 0.97, 9):
            half = wd * np.sin(np.pi * (0.28 + 0.72 * k)) ** 0.85 - 0.003
            for s in (-1, 1): g.bead(place(a * r + s * max(half, 0), 0.010 + (h - 0.010) * k), 0.0023, METAL, **on("head"))
        g.bead(place(a * r, h + 0.004, 0.001), 0.0052, METAL, **on("head"), seg=10)
        if a == 0: z = R @ A(0, 0, -1); g.puff("sequin", place(0, h * 0.50, 0.006), (0.0115, 0.0165, 0.007), GEM, np.stack([A(1, 0, 0), R @ A(0, 1, 0), -z], 1), **on("head"), seg=18, k=1.0); [g.bead(place(np.sin(b) * 0.0150, h * 0.50 + np.cos(b) * 0.0205), 0.0024, METAL, **on("head")) for b in np.linspace(0, 2 * np.pi, 18, endpoint=False)]
    return g


PIECES = {"bell": lambda: skirt("bell", 1.0), "slim": lambda: skirt("slim", 0.74), **{"bow%d" % i: (lambda i=i: bow("", i)) for i in range(3)}, **{"crown%d" % i: (lambda i=i: crown("", i)) for i in range(3)}}
if __name__ == "__main__":
    rough = [(lambda X: (X[0], X[2]))(sculpt(p, *p.box, 0.014, 2500)) for p in w_.parts[:1]] if set(sys.argv[1:] or PIECES) & {"bell", "slim"} else []
    for name in sys.argv[1:] or PIECES: PIECES[name]().save("estela_dress_" + name, rough[0] if rough else None)
