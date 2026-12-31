"""Cuts dresses from sheets of satin, tulle and ribbon, on a puppet that stands
as she will when she wears it, then hands them back in her resting shape."""
from workshop import *


def turn_x(a): return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
smooth = lambda x, a, b: (lambda k: k * k * (3 - 2 * k))(np.clip((x - a) / (b - a), 0, 1))


class Tailor:
    def __init__(self, girl, name, stance, body, sock):
        self.girl, self.name, self.stance, self.body, self.sock = girl, name, stance, body, sock
        self.out = {k: [] for k in ("satin", "tulle", "gilded")}
        self.luck = np.random.default_rng(12)
        self.bones = list(girl.bones); self.turns, self.places = [], []
        for n, parent, at in self.bones:
            R = turn_x(stance.get(n, 0.0))
            if parent < 0: self.turns.append(R); self.places.append(at)
            else:
                self.turns.append(self.turns[parent] @ R); self.places.append(self.places[parent] + self.turns[parent] @ (at - self.bones[parent][2]))
        self.heart = A(0, 0.25, 0.12); self.hip = girl.id("hips"); self.began = time.time()
        # Flaring bones in the skirt, so that it swings.
        self.flares = {}
        for n, at in (("skirt_f", (0, 0.50, -0.14)), ("skirt_l", (-0.16, 0.50, 0.05)), ("skirt_r", (0.16, 0.50, 0.05)), ("skirt_b", (0, 0.42, 0.24)), ("train", (0, 0.10, 0.50))):
            self.flares[n] = len(self.bones); self.bones.append([n, self.hip if n != "train" else self.flares["skirt_b"], self.unpose(np.array([at], F))[0]])

    def pose(self, P, J, W):
        out = np.zeros_like(P)
        for i in range(len(self.turns)):
            w = np.where(J == i, W, 0).sum(1)
            if w.any(): out += w[:, None] * ((P - self.bones[i][2]) @ self.turns[i].T + self.places[i])
        return out
    def unpose(self, P): return (P - self.places[self.hip]) @ self.turns[self.hip] + self.bones[self.hip][2]

    hoops = None
    # How the ruffles fall. Each dress can set its own.
    fold, puff, tuck, net, curl, drops, open_flank, loop, ends = 0.95, 0.030, 0.020, 0.0, 0.010, None, 0.0, 0.030, (0.41, 0.07)
    def ring(self, s, a, off=0.0):
        """A hoop round the body, in her resting shape: places and outward ways."""
        s = np.broadcast_to(np.asarray(s, F), a.shape)
        if self.hoops and s.max() < self.hoops[1] + 0.12:  # Tilted hoops, for a body whose back runs into her tail.
            v = ((s - self.hoops[0]) / (self.hoops[1] - self.hoops[0]))[:, None]; f = self.hoops[2] * (1 - v) + self.hoops[3] * v; b = self.hoops[4] * (1 - v) + self.hoops[5] * v
            c, d = (f + b) / 2, unit(A(1.0, 0, 0)[None] * np.sin(a)[:, None] + unit(f - b) * np.cos(a)[:, None])
        else: c, d = self.sock.ray(s, a)
        p = lay(self.sock, c, d, far=0.45, many=140)
        n = unit(gradient(self.sock, p)); return p + n * off, n

    def add(self, kind, v, n, t, uv, color, j=None, w=None, gloss=0.0):
        color = np.broadcast_to(color, v.shape)
        if j is None: j, w = skin_weights(v, self.body.skin, self.body.soft)
        self.out[kind].append(dict(v=v, n=n, t=t, uv=uv, c=np.concatenate([color, np.ones((len(v), 1))], 1), j=j, w=w, uv2=np.stack([np.broadcast_to(gloss, len(v)), np.ones(len(v))], 1).astype(F)))

    @staticmethod
    def grid(rows, cols, closed):
        t = []; m = cols if closed else cols - 1
        i, j = np.meshgrid(np.arange(rows - 1), np.arange(m), indexing="ij"); i, j = i.ravel(), j.ravel(); k = (j + 1) % cols
        a, b, c, d = i * cols + j, i * cols + k, (i + 1) * cols + j, (i + 1) * cols + k
        return np.concatenate([np.stack([a, c, b], 1), np.stack([b, c, d], 1)])

    def sheet(self, kind, pts, color, closed, away=None, uv=None, **more):
        """pts: rows by columns by 3."""
        r, m = pts.shape[:2]; v = pts.reshape(-1, 3); t = self.grid(r, m, closed); n = mesh_normals(v, t)
        if away is not None and ((v - away) * n).sum(1).mean() < 0: t, n = t[:, ::-1], -n
        if uv is None:
            across = np.concatenate([np.zeros((r, 1)), np.cumsum(np.linalg.norm(np.diff(pts, axis=1), axis=2), axis=1)], 1); down = np.linspace(0, 1, r)[:, None] + 0 * across
            uv = np.stack([across, down], -1).reshape(-1, 2)
        self.add(kind, v, n, t, uv, color, **more); return n.reshape(r, m, 3)

    def cord(self, line, girth, color, closed=False, around=6, kind="gilded", **more):
        if closed: line = np.vstack([line, line[:1]])
        tan = unit(np.gradient(line, axis=0))
        if closed: tan[0] = tan[-1] = unit(tan[0] + tan[-1])
        x, y, _ = frame(tan, (0.13, 0.97, 0.2)); a = np.linspace(0, 2 * np.pi, around, endpoint=False)
        d = x[:, None] * np.cos(a)[None, :, None] + y[:, None] * np.sin(a)[None, :, None]; m = len(line)
        g = np.broadcast_to(girth, m)[:, None, None]; v = (line[:, None] + d * g).reshape(-1, 3)
        t = self.grid(m, around, True); n = d.reshape(-1, 3)
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        if (f * n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        if "j" in more: more = dict(more, j=np.repeat(more["j"], around, 0) if len(more["j"]) == m else np.repeat(np.vstack([more["j"], more["j"][:1]]), around, 0), w=np.repeat(more["w"], around, 0) if len(more["w"]) == m else np.repeat(np.vstack([more["w"], more["w"][:1]]), around, 0))
        self.add(kind, v, n, t, np.zeros((len(v), 2)), color, **more)

    def bead(self, at, radii, color, basis=None, seg=8, kind="gilded", **more):
        import trimesh
        u, k = np.meshgrid(np.linspace(0, np.pi, seg // 2 + 2), np.linspace(0, 2 * np.pi, seg, endpoint=False), indexing="ij")
        d = np.stack([np.sin(u) * np.cos(k), np.sin(u) * np.sin(k), np.cos(u)], -1).reshape(-1, 3); r = np.broadcast_to(np.asarray(radii, F), 3)
        b = np.eye(3) if basis is None else basis; t = self.grid(seg // 2 + 2, seg, True)
        v, n = d * r @ b.T + at, unit(d / r) @ b.T
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        if (f * n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        if "j" in more: more = dict(more, j=np.tile(more["j"], (len(v), 1)), w=np.tile(more["w"], (len(v), 1)))
        self.add(kind, v, n, t, np.zeros((len(v), 2)), color, **more)

    def on(self, bone): return dict(j=np.array([[self.girl.id(bone), 0, 0, 0]], np.uint16), w=np.array([[1, 0, 0, 0]], np.float32))
    def all_on(self, bone, many): return {k: np.tile(v, (many, 1)) for k, v in self.on(bone).items()}

    # ------------------------------------------------ pieces
    def bodice(self, top, low, dip, color):
        a = np.linspace(-np.pi, np.pi, 96, endpoint=False); start = top + dip(a); rows = []
        for k in np.linspace(0, 1, 20):
            p, n = self.ring(start + (low - start) * k, a, 0.0085); dart = np.minimum.reduce([np.abs(np.abs(a) - q) for q in (0.75, 1.9)])
            pull = 0.0018 * np.sin(a * 9 + k * 7) * k ** 2 - 0.0040 * np.exp(-(dart / 0.065) ** 2) - 0.004 * k ** 3 * np.sin(a) ** 2
            rows.append(p + n * pull[:, None])
        self.neckline = (a, start, rows[0]); self.sheet("satin", np.stack(rows), color, True, away=self.sock.c[len(self.sock.c) // 3])

    def collar(self, tall, color, trim):
        a, start, base = self.neckline
        a2 = np.linspace(-np.pi, np.pi, 220); p, n = self.ring(np.interp(a2, np.append(a, np.pi), np.append(start, start[0])), a2, 0.009)
        s = np.interp(a2, np.append(a, np.pi), np.append(start, start[0])); up = -np.stack([np.interp(s, self.sock.length, self.sock.t[:, k]) for k in range(3)], 1)
        h = tall(a2)[:, None]; rows = []
        for k in np.linspace(0, 1, 8): 
            o, r = 0.95 * k ** 0.85, 0.62 * k - 0.15 * k * k; q = (0.44 * k * (1 - smooth(np.abs(a2), 0.60, 0.95)))[:, None]  # The front corners fold down.
            rows.append(p + n * h * (o * np.cos(q) + r * np.sin(q)) + up * h * (r * np.cos(q) - o * np.sin(q)) + n * 0.002)
        j, w = skin_weights(p, self.body.skin, self.body.soft); grid = np.stack(rows)
        self.sheet("satin", grid, color, False, away=p.mean(0), j=np.tile(j, (8, 1)), w=np.tile(w, (8, 1)))
        self.cord(grid[-1], 0.0030, trim, j=j, w=w)
        self.cord(grid[0] + n * 0.001, 0.0026, trim, j=j, w=w)
        for i in range(4, 220, 5):
            if abs(a2[i]) < 1.6: self.bead(grid[1, i] * 0.4 + grid[2, i] * 0.6 + (n[i] * 0.2 - up[i]) * 0.004, 0.0027, trim, seg=6, j=j[i:i + 1], w=w[i:i + 1])

    def brooch(self, size, gold, stone):
        a, start, base = self.neckline; i = int(np.argmin(np.abs(a))); p, n = self.ring(start[i:i + 1], a[i:i + 1], 0.013)
        x, y, z = (k[0] for k in frame(n)); m = np.stack([x, y, z], 1); j, w = skin_weights(p, self.body.skin, self.body.soft)
        k = np.linspace(0, 2 * np.pi, 32, endpoint=False); loop = p + (x * np.cos(k)[:, None] * 0.62 + y * np.sin(k)[:, None] * 0.82) * size * 0.72
        self.bead(p[0], (size * 0.45, size * 0.60, size * 0.30), stone, m, seg=16, j=j, w=w, gloss=1.0)
        self.cord(loop, size * 0.12, gold, True, j=np.tile(j, (32, 1)), w=np.tile(w, (32, 1)))
        for q in k[::4]: self.bead(p[0] + (x * np.cos(q) * 0.62 + y * np.sin(q) * 0.82) * size * 0.90, size * 0.13, gold, seg=6, j=j, w=w)

    def sash(self, s, half, color):
        a = np.linspace(-np.pi, np.pi, 96, endpoint=False); rows = []
        for k in np.linspace(-1, 1, 7):
            p, n = self.ring(np.full(96, s + k * half), a, 0.0195 + 0.0022 * (1 - k * k)); rows.append(p + n * (0.0025 * np.sin(k * 5 + a * 3))[:, None])
        self.sheet("satin", np.stack(rows), color, True, away=np.stack(rows).mean((0, 1)), gloss=1.0)

    def drape(self, s, width, reach, hem, spread=0.73):
        """The hidden cone the ruffles hang on, as a function of angle and drop."""
        a = np.linspace(-np.pi, np.pi, 361); p, n = self.ring(np.full(361, s), a, 0.006)
        j, w = skin_weights(p, self.body.skin, self.body.soft); self.top = self.pose(p, j, w); mid = self.top.mean(0)
        side = np.sign(self.top[270, 0])
        def S(phi, k):
            b = (1 - np.cos(phi)) / 2; W = np.stack([np.interp(phi, a, self.top[:, q]) for q in range(3)], -1)
            sn, cs = np.sin(phi), np.cos(phi)
            H = np.stack([side * np.sign(sn) * np.abs(sn) ** 0.80 * width(b), hem(b), mid[2] - cs * reach(b)], -1)
            k = np.maximum(k, 0); fall = k ** (1.25 - spread * smooth(b, 0.3, 1.0)); out = k ** 0.80
            P = np.stack([W[..., 0] + (H[..., 0] - W[..., 0]) * out, W[..., 1] + (H[..., 1] - W[..., 1]) * fall, W[..., 2] + (H[..., 2] - W[..., 2]) * out], -1)
            return P
        return S

    def flare(self, P, phi, k):
        """Skirt bones by direction, stronger toward the hem."""
        f, b = np.clip(np.cos(phi), 0, 1), np.clip(-np.cos(phi), 0, 1); side = np.sin(phi) * np.sign(self.top[270, 0])
        far = smooth(P[:, 2], 0.30, 0.62) * b; g = np.stack([np.full(len(P), 0.0), f * k, np.clip(-side, 0, 1) * k, np.clip(side, 0, 1) * k, b * k * (1 - far), b * k * far], 1)
        g[:, 0] = np.maximum(1 - k, 0.02)
        return pack_weights(g / g.sum(1, keepdims=True), np.array([self.hip] + [self.flares[n] for n in ("skirt_f", "skirt_l", "skirt_r", "skirt_b", "train")]))

    def skirt(self, s, width, reach, hem, tiers, satin, trim, tulle, fancy=None, lining=None, step=0.0078, cord="gilded", scallop=None):
        """satin: one color, or one for each tier. fancy(tier, places, ways, joints, weights, open) decorates each.
        scallop: how many and how deep, for flat scalloped tiers with a net flounce under each."""
        self.S = S = self.drape(s, width, reach, hem); satins = satin if isinstance(satin, list) else [satin] * tiers; satin = satins[0] if lining is None else lining
        ring_ = np.linspace(-np.pi, np.pi, 721); long = np.array([np.linalg.norm(np.diff(S(np.full(60, q), np.linspace(0, 1, 60)), axis=0), axis=1).sum() for q in ring_]).clip(0.002)
        def ruffle(kind, d0, d1, fold, amount, color, off, step, rows, first=False, edge_cord=None, cut=None):
            """Hangs between two distances below the waist, and stops where the hem does."""
            D = lambda q: np.interp(q, ring_, long)
            L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(S(ring_, np.clip(d1 / long, 0, 1.08)), axis=0), axis=1))])
            m = int(L[-1] / step); phi = np.interp(np.linspace(0, L[-1], m, endpoint=False), L, ring_); run = np.interp(phi, ring_, L); full = run / L[-1] * 2 * np.pi
            waves = max(5, round(L[-1] / fold)); lu = self.luck.uniform(0, 6.28, 5)
            th = waves * full + 0.8 * np.sin(full * 5 + lu[0]) + 0.5 * np.sin(full * 9 + lu[1]); swell = 1 + 0.30 * np.sin(full * 7 + lu[2]) + 0.15 * np.sin(full * 13 + lu[3])
            here = np.clip((D(phi) - d0) / (d1 - d0), 0, 1) * (np.interp(phi, ring_, self.hang) if scallop else 1); here = here * here * (3 - 2 * here); b = (1 - np.cos(phi)) / 2; out = []
            for v in np.linspace(0, 1, rows):
                k = np.clip((d0 + (d1 - d0 + (0.008 * np.sin(full * 23) * (not scallop) + (0 if first else self.net) * smooth(np.sin(full * 7), -0.4, 0.8) if kind == "tulle" else 0) - (cut[1] * (1 - np.abs(np.sin(full * cut[0] / 2))) if cut else 0)) * v) / D(phi), 0, 1.06 + (0.06 * smooth(b, 0.55, 1.0) if self.net and kind == "tulle" else 0)); P = S(phi, k); e = 0.01; up_ = np.maximum(k, 0.03)
                N = unit(np.cross(S(phi + e, up_) - S(phi - e, up_), S(phi, up_ + e) - S(phi, up_ - e)))
                N = np.where(((P - self.heart) * N).sum(1, keepdims=True) < 0, -N, N)
                T = unit(S(phi + e, up_) - S(phi - e, up_)); amp = amount * swell * v ** 1.1 * here; lean = th + 0.5 * v * np.sin(full * 11 + lu[4])
                belly = ((off * (min(v * 3, 1) if first else 1) if not (scallop and kind == "tulle") else 0.012 + off * smooth(v, 0.42, 0.72)) + ((0.030 if first else self.puff) if kind == "satin" else 0.018) * np.sin(np.pi * min(v * 0.60, 1))) * (0.25 + 0.75 * here)
                P = P + N * (belly + amp * (0.70 + (0.95 if first or kind != "satin" else self.fold) * np.sin(lean)))[:, None] - T * (amp * (0.32 if kind == "satin" else 0.46) * np.sin(2 * lean))[:, None]
                if first and kind == "satin": P = P + N * (0.030 * max(v - 0.8, 0) / 0.2 * here)[:, None] * 0.6  # A curled lip.
                P[:, 1] = np.maximum(P[:, 1], 0.004 + (0.010 if kind == "satin" else 0) + (self.curl if kind == "satin" else 0.010) * (np.sin(lean) + 1) * v)
                out.append(P)
            G = np.stack(out); j, w = [], []
            for P, v in zip(out, np.linspace(0, 1, rows)):
                q = self.flare(P, phi, np.clip((d0 + (d1 - d0) * v) / D(phi), 0, 1) ** 0.7); j.append(q[0]); w.append(q[1])
            rest = self.unpose(G.reshape(-1, 3)).reshape(G.shape); v_ = np.linspace(0, 1, rows)[:, None]
            shade_ = 0.60 + 0.40 * v_ ** 0.6 * (0.80 + 0.20 * np.sin(th))[None]
            uv = np.stack([np.tile(run, (rows, 1)), np.tile(v_ * (d1 - d0), (1, m))], -1).reshape(-1, 2)
            self.sheet(kind, rest, (color * shade_[..., None]).reshape(-1, 3), True, away=self.unpose(A([[0, 0.45, 0.15]]))[0], uv=uv, j=np.concatenate(j), w=np.concatenate(w), gloss=0.0 if kind == "satin" else np.repeat(np.linspace(0, 1, rows), m))
            if fancy is not None and kind == "satin": fancy(self.tier, rest, unit(np.cross(np.gradient(rest, axis=1), np.gradient(rest, axis=0))), j, w, here)
            if edge_cord is not None: self.cord(rest[-1], np.append(0.0042 * np.clip(here * 4 - 0.4, 0, 1), 0.0042 * np.clip(here[0] * 4 - 0.4, 0, 1)), edge_cord, True, around=5, kind=cord, j=j[-1], w=w[-1])
        a = np.linspace(-np.pi, np.pi, 160, endpoint=False); rows = np.linspace(0, 0.975 if scallop else 0.92, 22)  # A plain lining closes it.
        far = lambda k: k * (1 - self.open_flank * np.exp(-(((1 - np.cos(a)) / 2 - 0.5) / 0.14) ** 2)); G = np.stack([S(a, far(k)) for k in rows]); G[..., 1] = np.maximum(G[..., 1], 0.008)
        q = [self.flare(P, a, far(k) ** 0.7) for P, k in zip(G, rows)]
        self.sheet("satin", self.unpose(G.reshape(-1, 3)).reshape(G.shape), satin * 0.62, True, away=self.unpose(A([[0, 0.45, 0.15]]))[0], j=np.concatenate([i[0] for i in q]), w=np.concatenate([i[1] for i in q]), gloss=0.6)
        drops = np.cumsum([0.0] + list(np.linspace(0.8, 1.2, tiers))); drops = (drops / drops[-1] if self.drops is None else A(*self.drops)) * long.max()
        self.hang = np.clip(long / (0.45 * long.max()), 0, 1)
        if scallop: long[:] = long.max()  # Tiers hang evenly all the way round.
        for i in range(tiers):
            d0, d1 = drops[i], drops[i + 1]; self.tier = i
            if scallop:
                ruffle("satin", max(d0 - 0.02, 0.0), d0 + (d1 - d0) * 0.74, 0.210, 0.011, satins[i], 0.030, step, 14, i == 0, trim, (scallop[0] + 2 * i, scallop[1]))
                ruffle("tulle", d0 + (d1 - d0) * 0.25, d1 + (0.05 if i < tiers - 1 else 0.03), 0.095, 0.017, tulle, 0.062, step, 13, False, trim if i == tiers - 1 else None); continue
            ruffle("satin", max(d0 - self.tuck, 0.0), d1 + (0.035 if i else 0.012), 0.150 if i else 0.180, 0.036 + 0.002 * i, satins[i], 0.016, step, 11, i == 0, trim)
            ruffle("tulle", d0 + 0.03, d1 + (0.070 if i else 0.050), 0.085, 0.015 + 0.002 * i, tulle, 0.006, step * 1.1, 6, i == 0)

    def bow(self, s, color, lift=0.080, size=1.0):
        p, n = self.ring(np.array([s]), np.array([np.pi]), 0.030); j, w = skin_weights(p, self.body.skin, self.body.soft)
        n, c = n[0], p[0]; x = A(1, 0, 0); up = unit(np.cross(x, n)); up = up if up[2] < 0 else -up
        for side in (-1, 1):
            rows = []; u = np.linspace(0, 1, 26)
            for k in np.linspace(-1, 1, 8):
                wide = 0.012 + self.loop * np.sin(np.pi * u) ** 0.8
                rows.append(c + x * (side * size * 0.120 * np.sin(np.pi * u) ** 0.85)[:, None] + n * (0.010 + 0.040 * np.sin(2 * np.pi * u) + 0.012 * np.sin(np.pi * u) + 0.003 * np.cos(k * 6 + u * 4))[:, None] + up * (k * wide * size - 0.008 * np.sin(np.pi * u))[:, None])
            G = np.stack(rows); self.sheet("satin", G, color, False, away=c, j=np.tile(j, (208, 1)), w=np.tile(w, (208, 1)), gloss=1.0)
            # The loose end trails over the ruffles.
            k = np.linspace(0.0, self.ends[0] + self.ends[1] * side, 30); phi = np.pi - side * (0.10 + 0.85 * k); mid = self.S(phi, k); e = 0.02
            N = unit(np.cross(self.S(phi + e, k) - self.S(phi - e, k), self.S(phi, k + e) - self.S(phi, np.maximum(k - e, 0)))); N = np.where(N[:, 1:2] < 0, -N, N)
            T = unit(np.cross(N, np.gradient(mid, axis=0))); up_by = 0.03 + (lift - 0.03) * smooth(np.arange(30), 0, 7) + 0.008 * np.sin(k * 26); rows, js, ws = [], [], []
            for q in np.linspace(-1, 1, 7):
                tip = np.zeros(30); wide = (0.013 + 0.024 * smooth(k, 0, 0.35)) * size
                line = mid + N * (up_by + 0.004 * np.cos(q * 3))[:, None] + T * (q * wide)[:, None]; line[-1] += (line[-1] - line[-3]) * (np.abs(q) * 0.9 - 0.3); rows.append(line)
                a, b = self.flare(line, phi, k ** 0.7); js.append(a); ws.append(b)
            G = np.stack(rows); self.sheet("satin", self.unpose(G.reshape(-1, 3)).reshape(G.shape), color, False, away=self.unpose(A([[0, 0.2, 0.1]]))[0], j=np.concatenate(js), w=np.concatenate(ws), gloss=1.0)
        m = np.stack([x, up, n], 1); before = len(self.out["gilded"]); self.bead(c + n * 0.022, (0.020 * size, 0.023 * size, 0.017 * size), color, m, seg=14, j=j, w=w); knot = self.out["gilded"].pop(before); knot["uv2"][:, 0] = 1.0; self.out["satin"].append(knot)

    def tiara(self, c, r, gold, stone, bone):
        c = A(*c); a = np.linspace(-1.55, 1.55, 60)
        at_ = lambda q: c + np.stack([np.sin(q) * r, 0.012 * np.cos(q) - 0.030 * (1 - np.cos(q)), -np.cos(q) * r * 0.92], -1)
        for lift, g in ((0.0, 0.0042), (0.0085, 0.0026)): self.cord(at_(a) + A(0, lift, 0), g, gold, **self.all_on(bone, 60))
        for q, h, wd in ((0.0, 0.066, 0.021), (0.50, 0.040, 0.0165), (-0.50, 0.040, 0.0165), (0.90, 0.029, 0.013), (-0.90, 0.029, 0.013), (1.24, 0.020, 0.010), (-1.24, 0.020, 0.010)):
            base = at_(np.array([q]))[0]; tan = unit(at_(np.array([q + 0.02]))[0] - base); up = unit(A(np.sin(q) * 0.28, 1.0, -np.cos(q) * 0.28)); u = np.linspace(0, 2 * np.pi, 28, endpoint=False)
            pinch = 1 - 0.35 * np.clip(np.cos(u), 0, 1) ** 3
            loop = base + up * (0.008 + h / 2 * (1 - np.cos(u + np.pi) * -1 * -1))[:, None] * 1.0 + tan * (np.sin(u) * wd * pinch)[:, None]
            self.cord(loop, 0.0042 if q == 0 else 0.0032, gold, True, **self.all_on(bone, 28))
            m = np.stack([tan, up, np.cross(tan, up)], 1)
            if q == 0: self.bead(base + up * (0.008 + h * 0.48), (wd * 0.80, h * 0.40, 0.0085), stone, m, seg=16, gloss=1.0, **self.on(bone)); self.bead(base + up * (h + 0.014), 0.0062, gold, m, seg=8, **self.on(bone))
            else: self.bead(base + up * (0.006 + h * 0.36), (wd * 0.40,) * 2 + (0.005,), gold, m, seg=8, **self.on(bone))
        for q in np.linspace(-1.45, 1.45, 15): self.bead(at_(np.array([q]))[0] + A(0, 0.0045, 0) + A(np.sin(q), 0, -np.cos(q)) * 0.003, 0.0034, gold, seg=6, **self.on(bone))

    def star(self, at, n, size, color, kind="gilded", spin=0.0, **on):
        """A puffy five-pointed star."""
        x, y, z = (k[0] for k in frame(unit(A(*n))[None])); a = spin + np.arange(10) * np.pi / 5; r = size * np.where(np.arange(10) % 2 == 0, 1.0, 0.50)
        rim = at + x * (np.sin(a) * r)[:, None] + y * (np.cos(a) * r)[:, None]; v = np.concatenate([rim, [at + z * size * 0.34], [at - z * size * 0.10]]); t = [q for i in range(10) for q in ((i, 10, (i + 1) % 10), (i, (i + 1) % 10, 11))]
        t = np.array(t); v = v[t].reshape(-1, 3); t = np.arange(len(v)).reshape(-1, 3); m = unit(np.cross(v[1::3] - v[0::3], v[2::3] - v[0::3])); away = v.reshape(-1, 3, 3).mean(1) - at
        flip = (m * (away + z * 1e-4)).sum(1) < 0; t[flip] = t[flip][:, ::-1]; m[flip] *= -1; m = unit(np.repeat(m, 3, 0) + 0.7 * unit(v - at + z * size * 0.3))
        if "j" in on: on = dict(on, j=np.tile(on["j"], (len(v), 1)), w=np.tile(on["w"], (len(v), 1)))
        self.add(kind, v, m, t, np.zeros((len(v), 2)), color, **on)

    def blob(self, kind, f, low, high, grain, color, bone, gloss=0.0):
        """Sculpts a solid piece, such as a shoe. color: from places and outward ways."""
        from skimage.measure import marching_cubes
        low, high = np.minimum(low, high), np.maximum(low, high); many = np.ceil((high - low) / grain).astype(int) + 1
        X = np.stack(np.meshgrid(*[np.arange(k) for k in many], indexing="ij"), -1).reshape(-1, 3) * grain + low
        v, t, _, _ = marching_cubes(f(X).reshape(many), 0.0, spacing=(grain,) * 3); v = v + low; n = unit(gradient(f, v))
        if (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        self.add(kind, v, n, t, np.stack([v[:, 0], v[:, 1] + v[:, 2]], 1), color(v, n) if callable(color) else color, gloss=gloss, **self.all_on(bone, len(v)))

    def ruff(self, s, layers, many=340, wave=0.024):
        """A gathered frill round her. layers: color, kind, length, lift, folds, offset."""
        a = np.linspace(-np.pi, np.pi, many, endpoint=False); s = np.broadcast_to(s(a) if callable(s) else s, many)
        for tint, kind, long, lift, folds, off in layers:
            p, n = self.ring(s + off, a, 0.004); up = -np.stack([np.interp(s, self.sock.length, self.sock.t[:, k]) for k in range(3)], 1); rows = []; j, w = skin_weights(p, self.body.skin, self.body.soft)
            for v in np.linspace(0, 1, 8): rows.append(p + n * (long * v * (0.86 + 0.14 * np.cos(a * folds)))[:, None] + up * (long * lift * v * v + wave * np.sin(a * folds + 1.2 * np.sin(a * 5)) * v ** 0.8)[:, None])
            self.sheet(kind, np.stack(rows), tint, True, away=p.mean(0) - up.mean(0) * 0.2, j=np.tile(j, (8, 1)), w=np.tile(w, (8, 1)), gloss=0.0 if kind == "satin" else np.repeat(np.linspace(0, 1, 8), many)); self.frill = rows[-1], j, w

    def scatter(self, P, N, j, w, here, sequin, charm, every=0.165, gap=0.024, loose=3, size=0.0078):
        """Sequins along a hem, and charms above it. charm(at, way, **joints)."""
        rows, m = P.shape[:2]; far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[-1], axis=0), axis=1))]); lo = self.luck.uniform(0, 0.02)
        way = lambda r, i: N[r, i] * (1 if N[r, i] @ (P[r, i] - self.heart) > 0 else -1); on = lambda r, i: dict(j=j[r][i:i + 1], w=w[r][i:i + 1])
        for d in np.arange(lo, far[-1], gap):
            i = int(np.searchsorted(far, d)) % m
            if here[i] < 0.6: continue
            n = way(-2, i); x, y, z = (k[0] for k in frame(n[None]))
            self.bead(P[-1, i] * 0.35 + P[-2, i] * 0.65 + n * 0.004, (size, size, 0.0020), sequin * self.luck.uniform(0.85, 1.12), np.stack([x, y, unit(z + 0.35 * self.luck.normal(0, 1, 3))], 1), seg=6, j=j[-1][i:i + 1], w=w[-1][i:i + 1])
        for d in np.arange(lo + 0.07, far[-1], every) if charm else ():
            i = int(np.searchsorted(far, d + self.luck.uniform(-0.03, 0.03))) % m; r = int(rows * self.luck.uniform(0.60, 0.82))
            if here[i] < 0.9: continue
            charm(P[r, i] + way(r, i) * 0.004, way(r, i), **on(r, i))
            for _ in range(loose):
                i2, r2 = (i + self.luck.integers(6, 18)) % m, self.luck.integers(rows // 2, rows - 2)
                if here[i2] > 0.9: self.bead(P[r2, i2] + way(r2, i2) * 0.006, 0.0046, sequin, seg=6, **on(r2, i2))

    def crown(self, c, r, tall, gold, stones, bone, tilt=0.0, points=8):
        """A stuffed gold crown with a ball on every point."""
        c, m = A(*c), points * 8; a = np.linspace(-np.pi, np.pi, m, endpoint=False); T = turn_x(tilt); on = self.all_on(bone, m)
        peak = 1 + 0.45 * np.exp(-(a / 0.35) ** 2); tooth = np.abs(((a / (2 * np.pi) * points + 0.5) % 1) - 0.5) * 2
        top = tall * (0.42 + 0.58 * (1 - tooth) ** 0.8 * peak); out = lambda rr, y: (np.stack([np.sin(a) * rr, y + 0 * a, -np.cos(a) * rr], 1)) @ T.T + c
        rows = [out(r * (1 + 0.16 * k) + b, top * k) for k, b in ((0.0, 0), (0.0, 0.006), (0.5, 0.008), (1.0, 0.004), (1.0, -0.004), (0.5, -0.006), (0.0, -0.006))]
        self.sheet("gilded", np.stack(rows), gold, True, away=c + T @ A(0, tall * 0.4, 0), j=np.tile(on["j"], (7, 1)), w=np.tile(on["w"], (7, 1)))
        self.cord(out(r + 0.007, 0.004), 0.0060, gold, True, **on); self.cord(out(r + 0.010, tall * 0.34), 0.0030, gold, True, **on)
        for i in range(points):
            k = np.argmin(np.abs(a - (i / points - 0.5) * 2 * np.pi)); self.bead(rows[3][k] + T @ A(0, 0.006, 0), 0.0085, gold, seg=8, **self.on(bone))
        for i in range(points * 2):
            q = (i / points / 2 - 0.5) * 2 * np.pi; d = T @ A(np.sin(q), 0, -np.cos(q)); self.bead(c + d * (r + 0.013) + T @ A(0, tall * 0.18, 0), 0.0055, stones[i % len(stones)], seg=8, gloss=1.0, **self.on(bone))
        d = T @ A(0, 0, -1); self.bead(c + d * (r * 1.09 + 0.010) + T @ A(0, tall * 0.74, 0), (0.012, 0.016, 0.007), stones[0], np.stack([A(1, 0, 0), T @ A(0, 1, 0), -d], 1), seg=14, gloss=1.0, **self.on(bone))

    def flower(self, at, n, size, color, gold, petals=5, kind="satin", **on):
        """Felt petals round a gold bead."""
        x, y, z = (k[0] for k in frame(unit(A(*n))[None])); spin = self.luck.uniform(0, 6)
        for i in range(petals):
            a = spin + 2 * np.pi * i / petals; d = x * np.cos(a) + y * np.sin(a); B = np.stack([d, np.cross(z, d), z], 1)
            self.bead(at + d * size * 0.60 + z * size * 0.10, (size * 0.46, size * 0.36, size * 0.17), color * self.luck.uniform(0.92, 1.06), B, seg=8 if size < 0.03 else 12, kind=kind, **on)
        self.bead(at + z * size * 0.22, size * 0.24, gold, seg=8, **on)

    def bowtie(self, at, up, n, size, color, bone, tails=1.0):
        """A small ribbon bow pinned flat on something."""
        up, n = unit(A(*up)), unit(A(*n)); x = np.cross(up, n); at = A(*at); u = np.linspace(0, 1, 14)
        for side in (-1, 1):
            rows = [at + (x * side * size)[None] * (np.sin(np.pi * u) ** 0.85)[:, None] + n * (0.004 + size * 0.30 * np.sin(2 * np.pi * u) + size * 0.14 * np.sin(np.pi * u))[:, None] + up * (k * size * (0.12 + 0.38 * np.sin(np.pi * u) ** 0.8) + size * 0.16 * np.sin(np.pi * u))[:, None] for k in np.linspace(-1, 1, 4)]
            self.sheet("satin", np.stack(rows), color, False, away=at, gloss=1.0, **self.all_on(bone, 56))
            v = np.linspace(0, 1, 8); rows = []
            for k in np.linspace(-1, 1, 3):
                line = at + (x * side)[None] * (size * (0.10 + 0.62 * v ** 1.3) + k * size * (0.10 + 0.13 * v))[:, None] - up * (v * size * 1.45 * tails)[:, None] + n * (0.006 + size * 0.10 * np.sin(v * 5 + side))[:, None]
                line[-1] -= up * size * (abs(k) * 0.26 - 0.13); rows.append(line)
            self.sheet("satin", np.stack(rows), color, False, away=at - n, gloss=1.0, **self.all_on(bone, 24))
        self.bead(at + n * size * 0.16, (size * 0.17, size * 0.20, size * 0.15), color, np.stack([x, up, n], 1), seg=8, kind="satin", gloss=1.0, **self.on(bone))

    def finish(self):
        join = {}
        for kind, pieces in self.out.items():
            if not pieces: continue
            count, T = 0, []
            for p in pieces: T.append(p["t"] + count); count += len(p["v"])
            join[kind] = {k: np.concatenate([p[k] for p in pieces]) for k in ("v", "n", "uv", "uv2", "c", "j", "w")}; join[kind]["t"] = np.concatenate(T)
        solid = [join[k] for k in ("satin", "gilded") if k in join]; V = np.concatenate([s["v"] for s in solid]); T = np.concatenate([s["t"] + sum(len(o["v"]) for o in solid[:i]) for i, s in enumerate(solid)])
        for kind, s in join.items():
            P, N = s["v"], s["n"]
            both = [shade(P + n * 0.001, n, V, T, rays=20, far=0.09) for n in (N, -N)]
            s["uv2"][:, 1] = both[0]; s["c"][:, 3] = both[1]; s["name"], s["both"] = kind, kind != "gilded"
        out = os.path.join(self.girl.out, self.name + ".glb"); write_glb(out, self.bones, list(join.values()), self.girl.grow)
        print(self.name, {k: len(s["t"]) for k, s in join.items()}, "%.0fs" % (time.time() - self.began))


class Wrap(Tailor):
    """For a girl on four legs: a skirt that opens like curtains round her front legs.
    line: from 0 at her chest to pi over her back, where along her body the waist runs, and how far round."""
    def cut(self, line, mid, opening=(0.36, 0.78), fall=1.12, out=0.74): self.line, self.mid, self.opening, self.fall, self.out_by = line, mid, opening, fall, out; self.heart = A(0, 0.35, mid)

    def drape(self, s, width, reach, hem, spread=0.0):
        a = np.linspace(-np.pi, np.pi, 361); along, turn = self.line(np.abs(a)); c, d = self.sock.ray(along, np.sign(a + 1e-9) * turn)
        self.top = lay(self.sock, c, d, far=0.5, many=100) if self.hoops is None else self.ring(along, a)[0]; self.ways = unit(gradient(self.sock, self.top)); self.top += self.ways * 0.010; side = np.sign(self.top[270, 0])
        def S(phi, k):
            b = (1 - np.cos(phi)) / 2; W = np.stack([np.interp(phi, a, self.top[:, i]) for i in range(3)], -1); sn, cs = np.sin(phi), np.cos(phi)
            H = np.stack([side * np.sign(sn) * np.abs(sn) ** 0.80 * width(b), 0 * phi + 0.012, self.mid - cs * reach(b)], -1); H = W + (H - W) * smooth(np.abs(phi), *self.opening)[..., None]
            k = np.maximum(k, 0); out = k ** self.out_by
            return np.stack([W[..., 0] + (H[..., 0] - W[..., 0]) * out, W[..., 1] + (H[..., 1] - W[..., 1]) * k ** self.fall, W[..., 2] + (H[..., 2] - W[..., 2]) * out], -1)
        return S
