"""Round mouths that follow whoever is speaking.

Estela's OO and EH shapes are drawn on her own snout. Laid over a wider or flatter one they pinch
a broad smile shut and tear the lip. Here every column of the lip slides over the head's own
surface towards one round opening, so nothing folds, and a soft rolled lip goes round it."""
import os
import sys
import numpy as np
from estela_face import smooth

OPEN = dict(round_o=0.50, pucker=0.24)
COUNT = 112  # Columns round the mouth, as in estela_face.


def round_mouth(w, face, tongue, form, q, px, K, size=1.0, drop=0.0, lip=0.36, heart=(78.0, 512.0), nose=505.0, most=None):
    """Replaces round_o and pucker on a face from make_face. size: how wide they open, drop: how far down they sit, in pixels."""
    r, c = face.pattern[:, 0], face.pattern[:, 1]; rows = len(r) // COUNT
    psi = np.arctan2(np.tile(np.sin(np.arange(COUNT) * 2 * np.pi / COUNT), rows), c); top = c > 0; h = np.abs(c)
    scale = np.array([np.linalg.norm(np.subtract(q(*a), q(0, 0, 0))) for a in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]); scale /= K
    to = lambda P: np.stack(px(P), 1) * scale  # Real proportions, in the drawing's pixels: back, down, across.
    sdf = lambda Q: form(Q / scale)
    def cast(C, way, far=190):  # From inside the snout out to its surface.
        s = np.zeros(len(way)); hit = np.zeros(len(way), bool)
        for _ in range(60):
            d = sdf(C + way * s[:, None]); s += np.where(hit, 0, np.maximum(-d, 0.0) * 0.8 + 0.02); hit |= d > -0.15
            if hit.all(): break
        return np.minimum(s, far)
    # How much room there is under her nose, measured on her.
    probe = np.array([[*heart, 0.0]]) * scale; nose = nose * scale[1]; ANGLE = getattr(w, "swing", 0.18)
    down = probe + np.array([0, 1.0, 0]) * cast(probe, np.array([[0, 1.0, 0]]))[:, None]; room = down[0, 1] - nose
    pivot = w.at("jaw"); jaw = np.zeros(len(r)); jaw = face.w[:, 1]
    def unswing(points, amount):
        co = 1 - jaw + jaw * np.cos(ANGLE * amount); si = jaw * np.sin(ANGLE * amount); den = co * co + si * si
        out = points - pivot; a, b = out[:, 1:].T.copy(); out[:, 1] = (a * co - b * si) / den; out[:, 2] = (a * si + b * co) / den; return out + pivot
    def swing(points, amount):
        out = points - pivot; a, b = out[:, 1:].T.copy(); co = 1 - jaw + jaw * np.cos(ANGLE * amount); si = jaw * np.sin(ANGLE * amount)
        out[:, 1] = a * co + b * si; out[:, 2] = b * co - a * si; return out + pivot
    at = to(face.v)[face.pattern[:, 2] < face.pattern[:, 2].min() + 0.4]; spot = np.abs(at).mean(0)
    for key, share in (("round_o", 0.30), ("pucker", 0.16)):
        opening = OPEN[key]; R = np.clip(share * room, 8 if key == "pucker" else 12, 21 if key == "round_o" else 11) * size
        C = np.array([(heart[0] - 6) * scale[0], nose + 0.45 * room + drop, 0.0]); base = face.v + opening * face.targets["jaw"]; rest = to(swing(face.v, opening))
        front = cast(C[None], np.array([[-1.0, 0, 0]]))[0]; wide = np.arctan2(R, front)
        # Where each column leaves the resting head. Her nostrils stay where they are.
        last = np.where(top, 14.0 - 2.9 * h ** 2, 14.2); grid = np.arange(rows); rr = r.reshape(rows, COUNT); edge = np.zeros((COUNT, 3))
        R_ = rest.reshape(rows, COUNT, 3); L = last.reshape(rows, COUNT)[0]
        for j in range(COUNT): edge[j] = [np.interp(L[j], rr[:, j], R_[:, j, k]) for k in range(3)]
        e = edge - C; away = np.linalg.norm(e, axis=1); theta1 = np.arccos(np.clip(-e[:, 0] / away, -1, 1)); phi1 = np.arctan2(e[:, 2], -e[:, 1])
        phi0 = psi[:COUNT]; turn = (phi1 - phi0 + np.pi) % (2 * np.pi) - np.pi; turn[[0, COUNT // 2]] = 0
        theta1, turn = np.tile(theta1, rows), np.tile(turn, rows)
        k = np.clip((r - 6.0) / (last - 6.0), 0, 1); gone = k ** 1.15
        # Inside the lip the hole keeps its size, then widens into the cheek.
        inner = np.interp(r, [0, 1, 1.8, 3, 4.2, 5.2, 6.0], [0.02, 1.0, 1.75, 1.45, 1.04, 0.93, 1.0]) * wide
        theta = np.where(r < 6, inner, wide + (theta1 - wide) * gone); phi = psi + turn * smooth(r, 7.5, 13) * 1.0
        way = np.stack([-np.cos(theta), -np.sin(theta) * np.cos(phi), np.sin(theta) * np.sin(phi)], 1)
        plump = R * lip
        out = np.interp(r, [0, 1, 1.8, 3, 4.2, 5.2, 6.0, 6.8, 7.6, 8.5, 9.6, 11, 14], [-3.3 * R, -3.3 * R, -3.0 * R, -2.2 * R, -0.75 * R, 0.25 * plump, 0.95 * plump, 1.05 * plump, 0.45 * plump, -0.10 * plump, 0, 0, 0])
        ray = cast(C, way); tube = C + way * (ray + out)[:, None]
        tube[:, 1] += 5 * opening / 0.5 * np.clip(-c, 0, 1) * smooth(r, 7, 9) * smooth(r, 14, 11)  # The chin gives way a little.
        # Her nostrils stay put while the lip slides past under them.
        on = tube[np.argmin(np.linalg.norm(tube * [1, 1, 1] - spot, axis=1) + np.where(top & (r > 7), 0, 99))]  # Right on a vertex, or the dark slips between them.
        spot_ = np.abs(on)
        pit = np.sqrt(((np.abs(tube[:, 2]) - spot_[2]) / (7.5 * scale[2])) ** 2 + ((tube[:, 0] - spot_[0]) / (14 * scale[0])) ** 2 + ((tube[:, 1] - spot_[1]) / (8 * scale[1])) ** 2)
        relief = (8.5 * np.exp(-pit ** 2) - 2 * np.exp(-((pit - 1.23) / 0.54) ** 2)) * top; tube += relief[:, None] * np.array([0.84, 0.55, 0])
        world = np.column_stack(q(*(tube / scale).T))
        amount = smooth(r, last + 0.6, last - 1.6)
        posed = base + (unswing(world, opening) - base) * amount[:, None]; face.targets[key] = posed - base
        # Her tongue rests on the floor of the opening. For OO it keeps well back.
        tx, ty, tz = tongue.pattern.T; long, deep = 0.9 * R, (0.35 if key == "round_o" else 1.6) * R
        sill = tube[(np.abs(r - 5.2) < 0.5) & (c < -0.9), 0].mean()
        lies = np.stack([sill + deep + long * (1 + tz), C[1] + 0.66 * R - 0.40 * R * ty, 0.76 * R * tx], 1)
        goal = np.column_stack(q(*(lies / scale).T))
        if tongue.j[0, 0] == w.id("jaw"): a = goal - pivot; co, si = np.cos(ANGLE * opening), np.sin(ANGLE * opening); goal = np.stack([a[:, 0], a[:, 1] * co - a[:, 2] * si, a[:, 1] * si + a[:, 2] * co], 1) + pivot
        tongue.targets[key] = goal - tongue.v - opening * tongue.targets["jaw"]
        if key == "round_o":
            shown = swing(posed, opening); rolled = face.second_pose; rolled.v = shown + [2, 0, 0]; rolled.pattern = np.column_stack([r, c, np.where(amount > 0.5, 0.8 * pit, face.pattern[:, 2])])
            # How many rings of lip make an even band round the hole, for lipstick.
            band = np.clip(0.33 * R / front / np.maximum(theta1[:COUNT] - wide, 0.05), 0, 0.9) ** (1 / 1.15); order = np.argsort(c[:COUNT]); rolled.band = c[:COUNT][order], (6 + band * (L - 6))[order]
            from workshop import mesh_normals
            rolled.n = mesh_normals(rolled.v, rolled.t)
    return face


def show_face(w, K):
    """FACE=file.npz python art/<name>.py: just the face and its shapes, to look at with tools/mouths.py."""
    face, tongue = [p for p in w.parts if hasattr(p, "pattern")][:2]; out = {}
    for n, p in (("face", face), ("tongue", tongue)):
        out.update({n + "_v": p.v, n + "_t": p.t, **{n + ":" + k: d for k, d in p.targets.items()}})
    np.savez(os.environ["FACE"], ring=face.pattern[:, 0], c=face.pattern[:, 1], jaw=face.w[:, 1], pivot=w.at("jaw"), eyes=w.eyes, K=K, **out); sys.exit()


def keep_inside(face, tongue, form, q, px):
    """Lifts the tongue and the lining out of a shallow chin they would poke through with the mouth shut. Open, the tongue lies as it did."""
    r, c = face.pattern[:, 0], face.pattern[:, 1]
    for part, share in ((face, smooth(r, 4.0, 3.2) * smooth(c, 0.15, -0.05)), (tongue, np.ones(len(tongue.v)))):
        P = np.stack(px(part.v), 1); low = P.copy(); up = np.zeros(len(P))
        for _ in range(45): up += np.where((form(low) > -5) & (low[:, 1] > 506), 1.0, 0.0); low[:, 1] = P[:, 1] - up
        new = np.column_stack(q(P[:, 0], P[:, 1] - up * share, P[:, 2])); part.targets["jaw"] = part.targets["jaw"] + (part.v - new if part is tongue else 0); part.v = new
        from workshop import mesh_normals
        part.n = mesh_normals(part.v, part.t)
    # Where a feeling lifts her chin, such as a frown, the tongue goes up with it.
    under = (c < -0.8) & (r > 7) & (r < 17); order = np.argsort(face.v[under, 2]); z = face.v[under, 2][order]
    for key, d in face.targets.items():
        if key in tongue.targets or key in ("round_o", "pucker"): continue
        lift = np.interp(tongue.v[:, 2], z, np.convolve(np.pad(d[under, 1][order], 12, mode="edge"), np.ones(25) / 25, "valid")).clip(0)
        if lift.max() > 1e-4: tongue.targets[key] = np.column_stack([0 * lift, lift * 1.15, 0 * lift])
    # A narrow snout pinches in as it frowns, so the lining behind the corners draws in too.
    pair = [k for k in ("frown_l", "frown_r") if k in face.targets]
    if pair:
        inner = smooth(r, 4.4, 3.4); now = np.stack(px(face.v + sum(face.targets[k] for k in pair)), 1); k_ = np.ones(len(now))
        for _ in range(30): k_ = np.where((form(now * np.stack([0 * k_ + 1, 0 * k_ + 1, k_], 1)) > -7) & (r < 4.4), k_ - 0.025, k_)
        x = (face.v + sum(face.targets[k] for k in pair))[:, 0]; pull = x * (k_ - 1) * inner
        for k in pair: mine = (face.v[:, 0] < 0) if (np.abs(face.targets[k][face.v[:, 0] < 0]).sum() > np.abs(face.targets[k][face.v[:, 0] > 0]).sum()) else (face.v[:, 0] >= 0); face.targets[k] = face.targets[k] + np.column_stack([pull * mine, 0 * pull, 0 * pull])
