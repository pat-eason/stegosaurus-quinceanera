"""Estela's quince gown, after her round 1 outfit: gold and rose ruffles that open
like curtains round her front legs, felt flowers, sequins, bows on her plates,
a stuffed gold crown and one slipper. Nobody knows where the other one is.
Run after art/estela.py: python art/estela_dress.py"""
from tailor import *
import estela as girl

q, K = girl.q, girl.K
ROSE, GOLD, PINK, NET, METAL, GEM, PEACH = hexa("d97f92"), hexa("dda536"), hexa("e58ca0"), hexa("ee9fb2"), hexa("eab03a"), hexa("e0668a"), hexa("f0a184")


t = Wrap(girl.w, "estela_dress", {}, girl.body, girl.sock)
def waistline(k):
    """Climbs from her shoulders, over her sides, to the top of her tail."""
    return girl.at_x(interp(k, (0, 0.40, 0.80, 1.57, 2.4, np.pi), (640, 560, 580, 850, 1080, 1232))), interp(k, (0, 0.40, 0.80, 1.57, 2.4, np.pi), (0.2, 1.25, 1.62, 1.95, 2.30, np.pi))
t.net = 0.050
t.cut(waistline, q(985, 1243)[2], opening=(0.24, 0.62))
def fancy(tier, P, N, j, w, here):
    t.scatter(P, N, j, w, here, METAL, None if tier in (2, 4) else lambda at, n, **on: t.flower(at, n, 0.021, PINK if t.luck.random() < 0.6 else PEACH, METAL, **on))
t.skirt(0, width=lambda b: 0.53 + 0.06 * b, reach=lambda b: 0.56 + 0.10 * b, hem=None, tiers=5, satin=[ROSE, GOLD, ROSE, GOLD, ROSE], trim=PINK, cord="satin", step=0.0105, tulle=NET, fancy=fancy, lining=ROSE)

# The rolled sash, with a flower and a streamer on each shoulder.
a = np.linspace(-np.pi, np.pi, 361); keep = np.abs(a) > 0.40
for side in (-1, 1):
    k = np.flatnonzero(keep & (np.sign(a) == side)); line, n = t.top[k], t.ways[k]; j, w = skin_weights(line, girl.body.skin, girl.body.soft)
    for off, r in ((0.0, 0.017), (0.022, 0.012)): t.cord(line + n * 0.010 + A(0, -off, 0), r, ROSE, around=10, kind="satin", j=j, w=w)
    i = k[np.argmin(np.abs(np.abs(a[k]) - 0.52))]; on = dict(zip("jw", skin_weights(t.top[i:i + 1], girl.body.skin, girl.body.soft)))
    c, n = t.top[i] + t.ways[i] * 0.030, unit(t.ways[i] + A(0, 0.1, -0.5)); v = np.linspace(0, 1, 16); x = unit(np.cross(A(0, 1, 0), n)); rows = []
    for e in np.linspace(-1, 1, 4):
        r = c + x * (e * (0.012 + 0.018 * v))[:, None] - A(0, 0.30, 0) * v[:, None] + n * (0.034 * np.sin(v * 2.4) + 0.030 * v + 0.006 * np.sin(v * 9))[:, None] + x * (side * 0.05 * v)[:, None]; r[-1, 1] -= abs(e) * 0.020; rows.append(r)
    t.sheet("satin", np.stack(rows), PINK, False, away=c - n, gloss=1.0, j=np.tile(on["j"], (64, 1)), w=np.tile(on["w"], (64, 1)))
    t.flower(c + n * 0.012, n, 0.060, PEACH, METAL, petals=8, **on)
    for m in (1.0, 1.5, 2.0, 2.6):
        i = k[np.argmin(np.abs(np.abs(a[k]) - m))]; t.flower(t.top[i] + t.ways[i] * 0.026, t.ways[i], 0.022, PINK, METAL, **dict(zip("jw", skin_weights(t.top[i:i + 1], girl.body.skin, girl.body.soft))))
t.bow(girl.at_x(1236), PINK, lift=0.060)
for i, (base, up, face, tall) in enumerate(girl.PLATES):
    if tall > 0.11:
        for side in ((1,) if i < 6 else (-1, 1)): t.bowtie(base + up * tall * 0.60 + unit(face - up * (face @ up)) * side * (0.034 if i == 6 else 0.023), up, face * side, 0.024 + 0.08 * tall, PINK, "plate%d" % i, tails=0.8)
t.crown(q(318, 478), 0.054, 0.088, METAL, [GEM, PINK], "head", tilt=-0.10)

# One satin slipper, on her front right foot.
foot = A(*q(534, 1200, 192)); shoe = ball(foot + A(0, -0.004, -0.004), (0.102, 0.070, 0.118))
def slipper(P): return smax(smax(smax(shoe(P), -ball(foot + A(0, 0.060, 0.030), (0.093, 0.086, 0.094))(P), 0.008), P[:, 1] - foot[1] - 0.034, 0.010), 0.0015 - P[:, 1], 0.010)
t.blob("satin", slipper, foot - 0.14, foot + 0.14, 0.0045, ROSE * A(1.0, 0.92, 0.95), "leg_fr")
t.flower(foot + A(0.050, 0.034, -0.098), (0.35, 0.75, -0.6), 0.026, PEACH, METAL, petals=6, **t.on("leg_fr"))
t.finish()
