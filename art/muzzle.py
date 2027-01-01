"""Faces for long or big muzzles, drawn from the character's own mouth.

estela_face.py lofts Estela's mouth. Stretched over a raptor or a T. rex it bulges and pinches, so here the head is
any soft shape, the mouth is a line you read off the side view, and the lower jaw swings on a hinge behind its corner.
The mesh has Estela's loops, so FaceRig, round_mouth.py and the paint work on it unchanged.

All measures are in pixels of the head's own drawing: back, down, across, with the middle of an eye at (104, 459)."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial import cKDTree
from estela_face import rings, smooth
from workshop import Solid, mesh_normals, plain

COUNT = 112
A = lambda *a: np.array(a, float)


def head_of_balls(balls, eye, rim=5.0, cup=(-0.9, -0.1, 0.45), soft=5.0):
    """A head as balls of stuffing run together. Each: (ahead of her eyes, below them, to the side, half its length, height, width, how softly it joins)."""
    way = A(*cup); way /= np.linalg.norm(way); (ex, ey, es), r = eye; at = A(ex, ey, es)
    def ball(Q, c, e): q = (Q - c) / e; k = np.linalg.norm(q, axis=1); return k * (k - 1) / np.maximum(np.linalg.norm(q / e, axis=1), 1e-6)
    def smin(a, b, k): m = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b + (a - b) * m - k * m * (1 - m)
    def form(P):
        Q = P * A(1, 1, 0) + np.abs(P) * A(0, 0, 1); d = None
        for a, down, s, l, t, w, k in balls: f = ball(Q, A(ex - a, ey + down, s), A(l, t, w)); d = f if d is None else smin(d, f, k)
        e = Q - at; far = np.linalg.norm(e, axis=1); d = smin(d, np.maximum(far - r - rim, e @ way - 2.5), soft); return -smin(-d, -(r + 1.5 - far), 3)
    return form


def slope(form, P, h=0.4):
    g = np.column_stack([form(P + o) - form(P - o) for o in np.eye(3) * h]); return g / np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]


def onto(form, P, turns=8, most=9.0):
    for _ in range(turns):
        d = form(P); g = np.column_stack([form(P + o) - form(P - o) for o in np.eye(3) * 0.4]) / 0.8; P = P - np.clip(d, -most, most)[:, None] * g / np.maximum((g * g).sum(1), 0.3)[:, None]
    return P


def muzzle_face(w, form, K, q, px, eye, line, wool, cream, mouth, pink, nape, nostril, hinge, swing=0.5, cream_at=None, lip=1.0, tilt=0.0, blush_at=None, gap=3.6, lift=0.0, hub=None, droop=15.0):
    """line: her mouth seen from the side, (back, down) from the middle of her lips to the corner. nape: where the face ends, inside her neck.
    nostril: (back, down, across, size). hinge: (back, down) her jaw turns round. swing: how far it opens, in radians. cream_at(P): where her
    lower cloth is, positive inside, in pixels. lip: how plump. tilt: how far her snout lifts as she laughs. gap: depth of the dark lining."""
    (ex, ey, es), er = eye; line = np.array(line, float); size = np.hypot(*(line[-1] - line[0])) / 90 * 0.5 + 0.5
    # ------------------------------------------------ the seam between her lips
    way = PchipInterpolator(line[:, 0], line[:, 1]); end = line[-1, 0]
    x = np.linspace(line[0, 0] - 30, line[0, 0] + 30, 400); on = form(np.stack([x, way(np.clip(x, line[0, 0], end)), 0 * x], 1)); start = x[np.argmax(on < 0)]
    x = start + (end - start) * np.linspace(0, 1, 260) ** 2; y = way(np.clip(x, line[0, 0], end)); side = np.zeros(len(x))
    low, high = 0 * x, 0 * x + 130
    for _ in range(30): half = (low + high) / 2; inside = form(np.stack([x, y, half], 1)) < 0; low, high = np.where(inside, half, low), np.where(inside, high, half)
    S = np.stack([x, y, low], 1); S[0, 2] = 0; far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(S, axis=0), axis=1))]); far /= far[-1]
    seam = lambda p: np.stack([np.interp(p, far, S[:, k]) for k in range(3)], 1)
    row = np.sort(np.r_[np.linspace(0, 21, 64), (np.linspace(0, 21, 64)[12:30] + np.linspace(0, 21, 64)[13:31]) * 0.5]); r, th = np.meshgrid(row, np.arange(COUNT) * 2 * np.pi / COUNT, indexing="ij")
    u, c = np.sin(th[0]), np.cos(th[0]); c = np.where(np.abs(c) < 1e-9, 0, c); sign = np.where(np.sign(np.round(u, 9)) < 0, -1.0, 1.0); p = np.arccos(np.clip(np.abs(c), 0, 1)) / (np.pi / 2); top = c > 0
    mirror = np.stack([0 * sign + 1, 0 * sign + 1, sign], 1); s0 = seam(p); along = seam(np.minimum(p + 0.01, 1)) - seam(np.maximum(p - 0.01, 0)); along[p < 0.01] = (0, 0, 1); along /= np.linalg.norm(along, axis=1)[:, None]
    n0 = slope(form, np.maximum(s0, [-99, 0, 0.01])); n0[p < 0.01, 2] = 0; n0 /= np.linalg.norm(n0, axis=1)[:, None]
    up = np.cross(n0, along); up *= np.where(up[:, 1] > 0, -1, 1)[:, None]; up -= n0 * (up * n0).sum(1)[:, None]; up /= np.linalg.norm(up, axis=1)[:, None]
    turn = smooth(p, 0.86, 1.0) * np.pi / 2; away = up * (np.cos(turn) * np.where(top, 1, -1))[:, None] + along * np.sin(turn)[:, None]
    # ------------------------------------------------ rings: lining, lips, then out over her head to the nape
    R, T = r.shape; P = np.zeros((R, T, 3)); edge = 8.4; table = A(*[0, 2, 3.0, 4.2, 5.2, 5.8, 6.6, 7.5, edge]); k_ = lip * size
    fat = np.where(top, 1.0, 1.15) * (1 - 0.6 * smooth(p, 0.75, 1.0)); N_ = A(*nape, 0); back = np.minimum(end + 10, hinge[0]); throat = np.stack([S[0, 0] + 0.86 * (end - S[0, 0]) + 0.10 * (s0[:, 0] - S[0, 0]), s0[:, 1], 0.30 * s0[:, 2]], 1)
    for i, ring in enumerate(row):
        if ring <= edge:
            a = np.interp(ring, table, A(0, 0.05, 0.1, 0.2, 0.35, 1.0, 2.8, 5.4, 8.6)) * size; deep = np.interp(ring, table, A(16, 15, 12, 7, 3.0, 0.4, -0.9, -0.5, 0)) * k_
            outer = s0 + away * a[()] - n0 * (deep * np.where(ring > 5.2, fat, 1))[:, None]; inner = throat + (s0 - throat) * np.interp(ring, [0, 1.2, 2.4, 3.6], [0.0, 0.45, 0.80, 0.95]); inner[:, 1] += np.where(top, -4, 6) * size * np.interp(ring, [0, 1.2, 2.6, 4.2], [0.2, 1.0, 0.9, 0.0]) * np.minimum(1, (1 - p) * 4)  # A hollow mouth, so her tongue has somewhere to lie.
            inner[:, 2] *= np.interp(ring, [0, 1], [0, 1])
            P[i] = np.where(ring < 4.2, 1, 0) * (inner * (1 - smooth(ring, 3.0, 4.2)) + outer * smooth(ring, 3.0, 4.2)) + np.where(ring < 4.2, 0, 1) * outer
    hub = A(ex + 34, ey + 18, 0) if hub is None else A(*hub, 0); pole = (N_ - hub) / np.linalg.norm(N_ - hub); rise = np.cross(A(0, 0, 1.0), pole); rise *= -np.sign(rise[1]); i8 = np.searchsorted(row, edge, side="right"); lip_ = P[i8 - 1]
    first = (lip_ - hub) / np.linalg.norm(lip_ - hub, axis=1)[:, None]; girdle = rise * c[:, None] + A(0, 0, 1.0) * np.abs(u)[:, None]
    path = [lip_]; t = np.arange(4, 230, 2.0)  # One path per column, over her head to the nape, then loops evenly along it.
    for f in np.linspace(0, 1, 70)[1:]:
        d = (1 - f) ** 2 * first + 2 * f * (1 - f) * 1.3 * girdle + f * f * pole; d /= np.linalg.norm(d, axis=1)[:, None]
        inside = form((hub + d[:, None] * t[None, :, None]).reshape(-1, 3)).reshape(T, -1) < 0; out = t[inside.shape[1] - 1 - np.argmax(inside[:, ::-1], 1)]; path.append(hub + d * out[:, None])
    path = np.stack(path); far_ = np.concatenate([np.zeros((1, T)), np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=2), 0)]); far_ /= far_[-1]; f = (row[i8:] - edge) / (21 - edge)
    for j in range(T): P[i8:, j] = np.stack([np.interp(f, far_[:, j], path[:, j, k]) for k in range(3)], 1)
    P[i8:] = onto(form, P[i8:].reshape(-1, 3), 6).reshape(-1, T, 3)
    P[..., 2] = np.maximum(P[..., 2], 0) * 1.0; P = (P * mirror).reshape(-1, 3)
    amount = np.zeros((R, T)); amount[i8:R - 2] = 1; amount = amount.ravel(); free = amount > 0
    for turn_ in range(26):
        G = P.reshape(R, T, 3); near = (np.roll(G, 1, 1) + np.roll(G, -1, 1)) / 4 + (np.concatenate([G[:1], G[:-1]]) + np.concatenate([G[1:], G[-1:]])) / 4; M = P + 0.7 * amount[:, None] * (near.reshape(-1, 3) - P)
        M[free] = onto(form, M[free], 2 if turn_ < 20 else 6); P = M
    P = (P.reshape(R, T, 3) + P.reshape(R, T, 3)[:, (-np.arange(T)) % T] * A(1, 1, -1)).reshape(-1, 3) / 2
    r = r.ravel(); cc = np.tile(c, R); uu = np.tile(u, R); pp = np.tile(p, R); ss = np.tile(sign, R); up_ = cc > 0; out = np.zeros_like(P); out[free] = slope(form, P[free]); outward = np.tile(n0 * mirror, (R, 1)); fade = smooth(r, 7, 9.5)[:, None]; out = outward * (1 - fade) + out * fade
    # Her nostrils, pushed in with a soft rim.
    nx, ny, ns, nr = nostril; spot = onto(form, A([nx, ny, ns]), 12)[0]; dist = np.linalg.norm(P * A(1, 1, 0) + np.abs(P) * A(0, 0, 1) - spot, axis=1) / nr; pit = np.where(up_ & (r > 8), dist, 9.0)
    P = P - out * ((nr * 0.9) * np.exp(-pit ** 2) - nr * 0.22 * np.exp(-((pit - 1.35) / 0.5) ** 2))[:, None]

    world = lambda P: np.column_stack(q(P[:, 0], P[:, 1], P[:, 2])); v = world(P); head = w.id("head")
    face = Solid(v, rings(R, COUNT), head, wool)
    if (face.n[:, 0] * out[:, 2]).sum() < 0: face.t = face.t[:, ::-1]; face.n = mesh_normals(face.v, face.t)
    w.parts.append(face); face.face = lambda Q: np.ones(len(Q), bool); face.pattern = np.column_stack([r, cc, pit]); face.lit = 0.28
    def shades(P, round_=False):
        if cream_at is None: return np.full(len(P), -9.0)
        k = cream_at(P); return np.where((r < (8.0 if round_ else 9.0)) & ((pp < 0.97) | round_), np.where(up_, np.minimum(k, -3), np.maximum(k, 3)), k)
    shade = shades(P)
    def paint(pattern, pose=face, lining=gap):
        ring, _, hollow = pattern.T; mine = shade if pose is face else shades(np.stack(px(pose.v - [2, 0, 0]), 1), True); border = smooth(mine, -1.6, 1.6); jaw = border > 0.5; ratio = w.cloths[cream]["base"] / w.cloths[wool]["base"]
        tint = 1 + border[:, None] * (ratio - 1); tint[jaw] /= ratio; tint[ring < lining + 0.05] = 1; tint *= (1 - 0.93 * smooth(hollow, 1.15, 0.35))[:, None]; pose.tint = tint
        return np.where(ring < lining, mouth, np.where(jaw, cream, wool))
    face.paint = paint
    def forehead(lateral, vertical):
        from trimesh import Trimesh
        m = Trimesh(v, face.t, process=False); vertical = np.array(vertical, float)
        for _ in range(60):
            o = np.column_stack(q(0 * vertical - 80, vertical, lateral)); at, ids, _ = m.ray.intersects_location(o, np.tile([0, 0, 1.0], (len(o), 1)), multiple_hits=False); gone = np.setdiff1d(np.arange(len(o)), ids)
            if not len(gone): return at[np.argsort(ids)]
            vertical[gone] += 1.5
        raise ValueError("No forehead there")

    # ------------------------------------------------ feelings
    Z = lambda dx=0, dy=0, ds=0: np.column_stack(np.broadcast_arrays(dx, dy, ds, r)[:3]).astype(float)
    def rest_on(move):  # Slides over her head instead of through it.
        M = P + move; m = (r > row[i8] - 1e-6) & (r < 20) & (np.linalg.norm(move, axis=1) > 0.05) & (pit > 2); M[m] = onto(form, M[m], 5); e = M.reshape(R, T, 3)[i8]; fix = np.tile(onto(form, e, 5) - e, (R, 1)) * (np.linalg.norm(move.reshape(R, T, 3)[i8], axis=1) > 0.05).repeat(1)[None, :, None].repeat(R, 0).reshape(-1, 1); return M + fix * (smooth(r, 1, 4) * (r <= row[i8] - 1e-6))[:, None] - P
    g = size; lips = smooth(r, 0.5, 4.2) * smooth(r, 13.8, 8.2); lips2 = smooth(r, 0.5, 4.2) * smooth(r, 16.5, 8.5); corner = np.exp(-((1 - pp) / 0.24) ** 2); wide_ = np.exp(-((1 - pp) / 0.42) ** 2); tip = 1 - smooth(pp, 0.1, 0.8)
    cheek_at = onto(form, A([S[-1, 0] + 2, S[-1, 1] - 15 * g, S[-1, 2]]), 8)[0]; pad = np.exp(-(np.linalg.norm(P * A(1, 1, 0) + np.abs(P) * A(0, 0, 1) - cheek_at, axis=1) / (19 * g)) ** 2) * (r > 7.5)
    targets = {"lip_up": Z(0, -9 * g * lips * up_ * (1 - pp ** 5) * smooth(r, 3.6, 5.2)) + out * (1.5 * g * lips * up_)[:, None], "lip_down": Z(0, 8 * g * lips * ~up_ * (1 - pp ** 5) * smooth(r, 3.6, 5.2)) + out * (1.5 * g * lips * ~up_)[:, None],
               "press": Z(0, 2.0 * g * lips * np.where(up_, 1, -1) * np.exp(-((r - 7) / 1.3) ** 2)) - out * (2.2 * g * np.exp(-((r - 6.4) / 1.3) ** 2))[:, None], "bite": Z(7 * g * lips * ~up_ * tip, -3 * g * lips * ~up_ * tip),
               "wide": rest_on(Z(5 * g * lips * corner, -2 * g * lips * corner)), "small": Z(0, lips * tip * np.where(up_, -3, 6) * g), "puff": out * (11 * g * np.exp(-(np.linalg.norm(P * A(1, 1, 0) + np.abs(P) * A(0, 0, 1) - cheek_at - A(-8, 12, 0) * g, axis=1) / (24 * g)) ** 2) * (r > 8.5))[:, None],
               "chin": Z(0, -4 * g * lips * ~up_ * tip) + out * (4 * g * np.exp(-((r - 7.4) / 1.6) ** 2) * ~up_ * tip)[:, None], "wave": Z(0, 4.6 * g * lips * np.sin(pp * ss * 2.6 * np.pi + 0.5) * smooth(pp, 1.0, 0.8))}
    def sides(name, move):
        for end_, sg in (("l", -1), ("r", 1)): targets[name + "_" + end_] = move * smooth(sg * P[:, 2], -7, 7)[:, None]
    sides("smile", rest_on(Z(6 * g * lips2 * corner, (-12 * corner + 2.5 * tip) * g * lips2)) + out * (4 * g * pad)[:, None])
    sides("frown", rest_on(Z(-5 * g * lips2 * corner, (droop * smooth(pp, 0.35, 1.0) - (22 - droop) * 0.8 * (1 - smooth(pp, 0.0, 0.75))) * g * lips2)))
    sides("cheek", out * (6 * g * pad)[:, None] + Z(0, -6 * g * pad))
    zs, zt = es / 40, er / 24.5; across = np.abs(P[:, 2]) / zs; down_ = (P[:, 1] - ey) / zt; front_ = (r > 11) * smooth(P[:, 0], ex + 34, ex + 8)
    dome = np.exp(-((down_ + 12) / 15) ** 2 - (across / 26) ** 2) * front_; targets["furrow"] = out * (dome * (4 - 7 * np.exp(-((across - 8) / 4.8) ** 2)) * zt)[:, None]; targets["raise"] = Z(0, -4 * dome * zt); targets["scrunch"] = out * (5 * g * pad)[:, None] + Z(0, -9 * g * pad)
    # The jaw: everything under the seam turns round a hinge behind her corner.
    low = smooth(r, 0.0, 3.2) * smooth(r, 17.0, 10.0) * np.where(up_, 0, smooth(-cc, -0.001, 0.06)) * smooth(P[:, 0], hinge[0] + 8, hinge[0] - 10); H = np.array(q(hinge[0], hinge[1]), float); w.bones[w.id("jaw")][2] = H
    face.j[:, 1] = w.id("jaw"); face.w[:, 0], face.w[:, 1] = 1 - low, low; w.swing = swing
    targets["jaw"] = Z(0, 0) ; pry = smooth(r, 0.0, 4) * smooth(r, 15, 9) * up_ * smooth(pp, 1.0, 0.7); targets["jaw"] += Z(0, -tilt * np.maximum(hinge[0] - P[:, 0], 0) * pry)
    targets["jaw"] += Z(0, 0, -4 * g * ss * lips * corner * smooth(r, 9, 6))  # The corners fold in.
    flip = lambda d: np.column_stack([d[:, 2], -d[:, 1], d[:, 0]]) * K
    face.targets = {k: flip(d) for k, d in targets.items()}
    # ------------------------------------------------ her tongue lies in her jaw and comes up with it
    a, b = np.meshgrid(np.linspace(-1.55, 1.55, 24), np.arange(48) * (2 * np.pi / 48), indexing="ij"); a, b = a.ravel(), b.ravel(); tx, ty, tz = np.sin(a), np.cos(a) * np.cos(b), np.cos(a) * np.sin(b)
    long = 0.36 * (end - S[0, 0]); cx = S[0, 0] + 0.56 * (end - S[0, 0]); half = np.interp(cx - 0.4 * long, S[:, 0], S[:, 2]) * 0.56
    def tongue(rise): X = cx + long * tz; W = half * (0.72 + 0.28 * smooth(X, cx - long, cx)); return world(np.stack([X, way(np.clip(X, line[0, 0], end)) + 9 * g - 3.6 * g * ty * (1 + rise) - rise * (7.5 * g + lift) + 2.0 * g * np.exp(-(tx / 0.13) ** 2) * (ty > 0) * rise, W * tx], 1))
    tip_ = Solid(tongue(0), rings(24, 48), w.id("jaw"), pink)
    if np.mean(tip_.n[:, 0] * tx) < 0: tip_.t = tip_.t[:, ::-1]; tip_.n = mesh_normals(tip_.v, tip_.t)
    tip_.lit = 0.60; crease = w.cloth(plain("a24a54")); tip_.pattern = np.column_stack([tx, ty, tz]); tip_.paint = lambda a: np.where((np.abs(a[:, 0]) < 0.047) & (a[:, 1] > -0.18) & (a[:, 2] < 0.50), crease, pink); tip_.face = face.face
    tip_.targets = {"jaw": tongue(1) - tip_.v, "small": 0.3 * (tongue(1) - tip_.v)}; w.parts.append(tip_)
    rolled = Solid(face.v + [2, 0, 0], face.t, head, wool); rolled.pattern = face.pattern; rolled.paint = lambda pattern: paint(pattern, rolled, 4.62); rolled.lit = 0.52; face.second_pose = rolled
    nearest = cKDTree(v)
    bx, by, bs, br = (cheek_at[0] - 6, cheek_at[1] + 2, cheek_at[2], 20 * g) if blush_at is None else blush_at
    def blush(Q):
        ax, dn, ac = px(Q); rose = np.exp(-((ax - bx) ** 2 + (dn - by) ** 2 + (np.abs(ac) - bs) ** 2) / br ** 2); ring = r[nearest.query(Q)[1]]
        folds = np.exp(-(((dn - ey) / zt + 10) / 14) ** 2 - ((np.abs(ac) / zs - 8) / 3.9) ** 2) * smooth(ax, ex + 24, ex); return np.column_stack([rose, folds, smooth(ring, 14.5, 12.5), 0 * rose + 1])
    face.seam = lambda p: world(seam(np.asarray(p, float))); face.seam_out = lambda p: flip(slope(form, np.maximum(seam(np.asarray(p, float)), [-99, 0, 0.01]))) / K
    return (lambda P_, N_, J: {n: np.zeros_like(P_) for n in (*face.targets, "blink_l", "blink_r")}), blush, forehead


def small_teeth(w, face, upper, lower, cloth, taper=0.25, up=2.0, in_=3.5, low_in=5.0):
    """Little round pegs with air between them, hanging from inside her own lip. upper, lower: (share of the way to the corner, width, height) each, in meters."""
    K = w.K; w.bone("teeth", "head", face.seam([0.3])[0] * A(0, 1, 1)); w.bone("teeth_low", "jaw", face.seam([0.3])[0] * A(0, 1, 1))
    for rows, bone, down, deep in ((upper, "teeth", True, in_), (lower, "teeth_low", False, low_in)):
        for p, wide, tall in rows:
            at, n = face.seam([p])[0], face.seam_out([p])[0]
            for s in (-1, 1): w.tooth((at - n * deep * K + A(0, up * K * (1 if down else -1.6), 0)) * A(s, 1, 1), n * A(s, 1, 1), wide * w.luck.uniform(0.94, 1.06), tall * w.luck.uniform(0.92, 1.08), bone, cloth, down, taper)
