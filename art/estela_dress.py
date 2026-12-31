"""Estela's quince gown, after her round 1 outfit: gold and rose ruffles that open
like curtains round her front legs, felt flowers, sequins, bows on her plates,
a stuffed gold crown and one slipper. Nobody knows where the other one is.
Run after art/estela.py: python art/estela_dress.py"""
from tailor import *
import estela as girl

q, K = girl.q, girl.K
ROSE, GOLD, PINK, NET, METAL, GEM, PEACH = hexa("d97f92"), hexa("e2882c"), hexa("e58ca0"), hexa("ee9fb2"), hexa("eab03a"), hexa("e0668a"), hexa("f0a184")


class Wrap(Tailor):
    def drape(self, s, width, reach, hem, spread=0.0):
        """Her waistline climbs from her shoulders, over her sides, to the top of her tail."""
        a = np.linspace(-np.pi, np.pi, 361); t = np.abs(a)
        x, up = interp(t, (0, 0.40, 0.80, 1.57, 2.4, np.pi), (640, 628, 640, 850, 1080, 1232)), interp(t, (0, 0.40, 0.80, 1.57, 2.4, np.pi), (0.2, 1.25, 1.62, 1.95, 2.30, np.pi))
        c, d = self.sock.ray(girl.at_x(x), np.sign(a + 1e-9) * up * self.hand); self.top = lay(self.sock, c, d, far=0.5, many=100) ; n = unit(gradient(self.sock, self.top)); self.top += n * 0.010; self.out_ = n
        mid = q(985, 1243)[2]; side = np.sign(self.top[270, 0])
        def S(phi, k):
            t = np.abs(phi); b = (1 - np.cos(phi)) / 2; W = np.stack([np.interp(phi, a, self.top[:, i]) for i in range(3)], -1); sn, cs = np.sin(phi), np.cos(phi)
            H = np.stack([side * np.sign(sn) * np.abs(sn) ** 0.80 * width(b), 0 * phi + 0.012, mid - cs * reach(b)], -1)
            H = W + (H - W) * smooth(t, 0.36, 0.78)[..., None]; k = np.maximum(k, 0); fall, out = k ** 1.12, k ** 0.74
            return np.stack([W[..., 0] + (H[..., 0] - W[..., 0]) * out, W[..., 1] + (H[..., 1] - W[..., 1]) * fall, W[..., 2] + (H[..., 2] - W[..., 2]) * out], -1)
        return S
    hand = 1


t = Wrap(girl.w, "estela_dress", {}, girl.body, girl.sock); t.heart = A(0, 0.35, q(985, 0)[2])
def fancy(tier, P, N, j, w, here):
    """Sequins along the scallops, and flowers scattered above them."""
    rows, m = P.shape[:2]; far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[-1], axis=0), axis=1))]); lo = t.luck.uniform(0, 0.02)
    for d in np.arange(lo, far[-1], 0.024):
        i = int(np.searchsorted(far, d)) % m
        if here[i] < 0.6: continue
        n = N[-2, i] * (1 if N[-2, i] @ (P[-2, i] - t.heart) > 0 else -1); x, y, z = (k[0] for k in frame(n[None]))
        t.bead(P[-1, i] * 0.35 + P[-2, i] * 0.65 + n * 0.004, (0.0078, 0.0078, 0.0020), METAL * t.luck.uniform(0.85, 1.12), np.stack([x, y, unit(z + 0.35 * t.luck.normal(0, 1, 3))], 1), seg=6, j=j[-1][i:i + 1], w=w[-1][i:i + 1])
    if tier % 2 == 0 and tier: return
    for d in np.arange(lo + 0.07, far[-1], 0.165):
        i = int(np.searchsorted(far, d + t.luck.uniform(-0.03, 0.03))) % m; r = int(rows * t.luck.uniform(0.62, 0.82))
        if here[i] < 0.9: continue
        n = N[r, i] * (1 if N[r, i] @ (P[r, i] - t.heart) > 0 else -1); on = dict(j=j[r][i:i + 1], w=w[r][i:i + 1])
        t.flower(P[r, i] + n * 0.004, n, 0.021, PINK if t.luck.random() < 0.6 else PEACH, METAL, **on)
        for _ in range(3):
            i2, r2 = (i + t.luck.integers(6, 18)) % m, t.luck.integers(rows // 2, rows - 2); n = N[r2, i2] * (1 if N[r2, i2] @ (P[r2, i2] - t.heart) > 0 else -1)
            if here[i2] > 0.9: t.bead(P[r2, i2] + n * 0.003, 0.0042, METAL, seg=6, j=j[r2][i2:i2 + 1], w=w[r2][i2:i2 + 1])
t.skirt(0, width=lambda b: 0.44 + 0.06 * b, reach=lambda b: 0.56 + 0.10 * b, hem=None, tiers=5, satin=[ROSE, GOLD, ROSE, GOLD, ROSE], trim=PINK, cord="satin", step=0.0105, tulle=NET, fancy=fancy, lining=ROSE)

# The rolled sash, with a flower and a streamer on each shoulder.
a = np.linspace(-np.pi, np.pi, 361); keep = np.abs(a) > 0.40
for side in (-1, 1):
    k = np.flatnonzero(keep & (np.sign(a) == side)); line, n = t.top[k], t.out_[k]; j, w = skin_weights(line, girl.body.skin, girl.body.soft)
    for off, r in ((0.0, 0.017), (0.022, 0.012)): t.cord(line + n * 0.010 + A(0, -off, 0), r, ROSE, around=10, kind="satin", j=j, w=w)
    i = k[np.argmin(np.abs(np.abs(a[k]) - 0.52))]; on = dict(zip("jw", skin_weights(t.top[i:i + 1], girl.body.skin, girl.body.soft)))
    c, n = t.top[i] + t.out_[i] * 0.030, unit(t.out_[i] + A(0, 0.1, -0.5)); v = np.linspace(0, 1, 16); x = unit(np.cross(A(0, 1, 0), n)); rows = []
    for e in np.linspace(-1, 1, 4):
        r = c + x * (e * (0.012 + 0.018 * v))[:, None] - A(0, 0.30, 0) * v[:, None] + n * (0.034 * np.sin(v * 2.4) + 0.030 * v + 0.006 * np.sin(v * 9))[:, None] + x * (side * 0.05 * v)[:, None]; r[-1, 1] -= abs(e) * 0.020; rows.append(r)
    t.sheet("satin", np.stack(rows), PINK, False, away=c - n, gloss=1.0, j=np.tile(on["j"], (64, 1)), w=np.tile(on["w"], (64, 1)))
    t.flower(c + n * 0.012, n, 0.048, PEACH, METAL, petals=8, **on)
    for m in (1.0, 1.5, 2.0, 2.6):
        i = k[np.argmin(np.abs(np.abs(a[k]) - m))]; t.flower(t.top[i] + t.out_[i] * 0.026, t.out_[i], 0.022, PINK, METAL, **dict(zip("jw", skin_weights(t.top[i:i + 1], girl.body.skin, girl.body.soft))))
t.bow(girl.at_x(1236), PINK, lift=0.060)
for i, (base, up, face, tall) in enumerate(girl.PLATES):
    if tall > 0.11:
        for side in ((1,) if i < 6 else (-1, 1)): t.bowtie(base + up * tall * 0.60 + unit(face - up * (face @ up)) * side * 0.021, up, face * side, 0.030 + 0.10 * tall, PINK, "plate%d" % i)
t.crown(q(268, 452), 0.066, 0.088, METAL, [GEM, PINK], "head", tilt=-0.10)

# One satin slipper, on her front right foot.
import skimage.measure as measure
foot = A(*q(534, 1200, 192)); shoe = ball(foot + A(0, 0.004, -0.004), (0.102, 0.074, 0.118))
def slipper(P):
    d = smax(shoe(P), -ball(foot + A(0, 0.076, 0.034), (0.092, 0.092, 0.094))(P), 0.008); return smax(d, 0.0015 - P[:, 1], 0.010)
lo = foot - 0.14; g = 0.0045; dims = (62, 62, 62); X = np.stack(np.meshgrid(*[np.arange(n) for n in dims], indexing="ij"), -1).reshape(-1, 3) * g + lo
v, f, _, _ = measure.marching_cubes(slipper(X).reshape(dims), 0.0, spacing=(g,) * 3); v = v + lo; n = unit(gradient(slipper, v))
if (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * n[f[:, 0]]).sum() < 0: f = f[:, ::-1]
t.add("satin", v, n, f, np.stack([v[:, 0], v[:, 2]], 1), ROSE * A(1.0, 0.92, 0.95), gloss=0.0, **t.all_on("leg_fr", len(v)))
t.flower(foot + A(0.055, 0.052, -0.086), (0.35, 0.75, -0.6), 0.026, PEACH, METAL, petals=6, **t.on("leg_fr"))
t.finish()
