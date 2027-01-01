"""Renata's quince gown, after her round 1 outfit: a cream ball gown with gold
scallops and flowers, puffed sleeves, a laced back, and her candle.
Run after art/renata.py: python art/renata_dress.py"""
from tailor import *
import renata as girl

q, K, near = girl.q, girl.K, girl.near
IVORY, LACE, GOLD, RIBBON, PEARL, ROSE, FLAME, WAX = hexa("efdcbc"), hexa("f5e8d2"), hexa("cd922f"), hexa("d8a648"), hexa("f4e6d2"), hexa("e8788c"), hexa("ffc65a"), hexa("f3dcae")
LEAF = hexa("b97f28")
t = Wrap(girl.w, "renata_dress", {}, girl.body, girl.sock); skin = lambda P: dict(zip("jw", skin_weights(np.atleast_2d(P), girl.body.skin, girl.body.soft)))
waist, neck = near(276, 535), near(250, 442)
t.hoops = (neck, waist, A(*q(150, 462)), A(*q(154, 578)), A(*q(392, 392)), A(*q(440, 448)))
t.cut(lambda k: (np.full(k.shape, waist), k), q(330, 0)[2], opening=(-2, -1), fall=1.12, out=0.70)
def blossom(at, n, **on):
    t.flower(at, n, 0.040, LEAF, PEARL, **on); x, y, z = (k[0] for k in frame(n[None]))
    for side in (-1, 1):  # Two leaves.
        d = unit(x * side - y * 0.5); t.bead(at + d * 0.060, (0.028, 0.012, 0.004), LEAF * 0.86, np.stack([d, np.cross(z, d), z], 1), seg=8, kind="satin", **on)
def fancy(tier, P, N, j, w, here): t.scatter(P, N, j, w, here, PEARL, blossom, every=0.235, gap=0.052, loose=2, size=0.0070)
t.skirt(0, width=lambda b: 0.57 + 0 * b, reach=lambda b: 0.55 + 0.07 * b, hem=None, tiers=2, scallop=(11, 0.060), satin=[IVORY, LACE], trim=GOLD, step=0.0105, tulle=hexa("f3e3cc"), fancy=fancy, lining=IVORY * 1.35)

# The bodice, and a frill off her shoulders.
a = np.linspace(-np.pi, np.pi, 110, endpoint=False); top = neck + 0.030 * np.exp(-(a / 0.5) ** 2); rows = []
for k in np.linspace(0, 1, 18): rows.append(t.ring(top + (waist - top) * k, a, 0.0085)[0])
G = np.stack(rows); t.sheet("satin", G, IVORY, True, away=G.mean((0, 1)), **skin(G.reshape(-1, 3)))
t.ruff(lambda a: neck + 0.030 * np.exp(-(a / 0.5) ** 2) - 0.004, [(LACE, "satin", 0.070, -0.45, 58, 0.0), (LACE, "satin", 0.046, 0.10, 52, -0.006)], 900, 0.009); p, j, w = t.frill
t.cord(p, 0.0030, GOLD, True, j=j, w=w)
for k in (-0.75, 0.75):  # Rose panels with crossed laces, either side of her back.
    e = np.linspace(-0.11, 0.11, 6); rows = [t.ring(neck + 0.03 + (waist - neck - 0.035) * v + 0 * e, np.pi + k + e, 0.0115)[0] for v in np.linspace(0, 1, 12)]
    G = np.stack(rows); t.sheet("satin", G, ROSE, False, away=girl.sock.c[60], gloss=1.0, **skin(G.reshape(-1, 3)))
for k in (-0.75, 0.0, 0.75):
    steps = np.linspace(neck + 0.035, waist - 0.012, 6)
    for i in range(5):
        for side in (-1, 1):
            v = np.linspace(0, 1, 7); p, _ = t.ring(steps[i] + (steps[i + 1] - steps[i]) * v, np.pi + k + side * 0.15 * (1 - 2 * v), 0.0160); t.cord(p, 0.0036, GOLD, **skin(p))
    for s in steps:
        for side in (-1, 1): p, _ = t.ring(np.array([s]), np.array([np.pi + k + side * 0.15]), 0.0150); t.bead(p[0], 0.0062, GOLD, seg=8, **skin(p))
t.sash(waist - 0.010, 0.015, RIBBON); t.bow(waist - 0.012, RIBBON, lift=0.080, size=1.75)
p, n = t.ring(np.array([neck + 0.055]), np.zeros(1), 0.014); t.flower(p[0], n[0], 0.026, GOLD, PEARL, kind="gilded", **skin(p))

# A frill where her tail comes through.
t.ruff(near(536, 546), [(LACE, "satin", 0.060, 0.25, 38, 0.0), (LACE, "satin", 0.045, -0.35, 34, 0.012)], 600, 0.008); p, j, w = t.frill; t.cord(p, 0.0030, GOLD, True, j=j, w=w)

for s in (-1, 1):  # Puffed sleeves with a gold bow, and lace cuffs.
    flip = A(s, 1, 1); c = A(*q(276, 496, 127)); puff = ball(c, (0.066, 0.060, 0.064))
    def sleeve(P, s=s):
        Q = P * A(s, 1, 1); v = Q - c; a = np.arctan2(v[:, 1], v[:, 0] + 1e-9); return puff(Q) - 0.0035 * np.sin(a * 13 + v[:, 2] * 30) * np.clip(np.abs(v[:, 2]) * 30, 0, 1)
    t.blob("satin", sleeve, (c - 0.085) * flip, (c + 0.085) * flip, 0.0050, LACE, "arm%d_1" % s)
    t.bowtie((c + A(0.050, 0.004, -0.050)) * flip, (0, 1, 0.1), (0.7 * s, 0.1, -0.7), 0.026, RIBBON, "arm%d_1" % s)
    wrist, way = A(*q(218, 506, 120)), unit(A(*q(202, 506, 110)) - A(*q(230, 504, 128))); x, y, _ = (k[0] for k in frame(way[None])); k = np.linspace(0, 2 * np.pi, 90, endpoint=False); rows = []
    for v in np.linspace(0, 1, 5): rows.append((wrist - way * 0.030 * v + (x * np.cos(k)[:, None] + y * np.sin(k)[:, None]) * (0.040 + 0.020 * v + 0.004 * v * np.sin(k * 12))[:, None]) * flip)
    t.sheet("satin", np.stack(rows), LACE, True, away=(wrist - way * 0.1) * flip, **t.all_on("arm%d_2" % s, 450))

# Her candle, held in one hand, because the other one can't reach.
hand = A(*q(172, 522, 90)); k = np.linspace(0, 1, 40); on = t.all_on("arm1_2", 40)
for turn in (0, 2.09, 4.19): t.cord(hand + np.stack([np.cos(k * 14 + turn) * 0.0085, -0.030 + 0.135 * k, np.sin(k * 14 + turn) * 0.0085], 1), 0.0115, WAX, around=8, kind="satin", **on)
t.bead(hand + A(0, 0.128, 0), (0.0100, 0.0250, 0.0100), FLAME, seg=12, gloss=1.0, **t.on("arm1_2"))
t.tiara(q(222, 192), 0.082, GOLD, PEARL, "head")
t.finish()
