"""Estela's quince gown, after her round 1 outfit: gold and rose ruffles that open
like curtains round her front legs, felt flowers, sequins, bows on her plates,
a stuffed gold crown and one slipper. Nobody knows where the other one is.
Run after art/estela.py: python art/estela_dress.py"""
from tailor import *
import estela as girl

q, K = girl.q, girl.K
ROSE, GOLD, PINK, NET, METAL, GEM, PEACH = hexa("d97f92"), hexa("e39c38"), hexa("e58ca0"), hexa("ee9fb2"), hexa("eab03a"), hexa("e0668a"), hexa("f0a184")


def waistline(k):
    """Climbs from her shoulders, over her sides, to the top of her tail."""
    return girl.at_x(interp(k, (0, 0.40, 0.80, 1.57, 2.4, np.pi), (640, 560, 580, 850, 1080, 1232))), interp(k, (0, 0.40, 0.80, 1.57, 2.4, np.pi), (0.2, 1.25, 1.62, 1.95, 2.30, np.pi))
def begin(piece, bell=True):
    """Every piece is its own model, so that the dress-up room can mix them."""
    t = Wrap(girl.w, "estela_dress_" + piece, {}, girl.body, girl.sock); t.net = 0.050
    t.cut(waistline, q(985, 1243)[2], opening=(0.24, 0.62))
    t.shape = (lambda b: 0.53 + 0.06 * b, lambda b: 0.56 + 0.10 * b) if bell else (lambda b: 0.385 + 0.03 * b, lambda b: 0.47 + 0.05 * b)
    t.S = t.drape(0, *t.shape, None); return t
def spot(t, i): return dict(zip("jw", skin_weights(t.top[i:i + 1], girl.body.skin, girl.body.soft)))
def near(t, side, angle): return np.argmin(np.abs(np.linspace(-np.pi, np.pi, 361) - side * angle))

def skirt(piece, bell):
    t = begin(piece, bell)
    def fancy(tier, P, N, j, w, here):
        t.scatter(P, N, j, w, here, METAL, lambda at, n, **on: t.flower(at, n, 0.021, PINK if t.luck.random() < 0.6 else PEACH, METAL, **on))
    t.skirt(0, *t.shape, hem=None, tiers=3, scallop=(15 if bell else 11, 0.055), satin=[ROSE, GOLD, GOLD], trim=PINK, cord="satin", step=0.0105, tulle=NET, fancy=fancy, lining=ROSE)
    a = np.linspace(-np.pi, np.pi, 361)
    for side in (-1, 1):  # The rolled sash.
        k = np.flatnonzero((np.abs(a) > 0.40) & (np.sign(a) == side)); line, n = t.top[k], t.ways[k]; j, w = skin_weights(line, girl.body.skin, girl.body.soft)
        for off, r in ((0.0, 0.017), (0.022, 0.012)): t.cord(line + n * 0.010 + A(0, -off, 0), r, ROSE, around=10, kind="satin", j=j, w=w)
        for m in (1.0, 1.5, 2.0, 2.6): i = near(t, side, m); t.flower(t.top[i] + t.ways[i] * 0.026, t.ways[i], 0.022, PINK, METAL, **spot(t, i))
    for i, (base, up, face, tall) in enumerate(girl.PLATES):
        if tall > 0.11:
            for side in ((1,) if i < 6 else (-1, 1)): t.bowtie(base + up * tall * 0.60 + unit(face - up * (face @ up)) * side * (0.034 if i == 6 else 0.023), up, face * side, 0.024 + 0.08 * tall, PINK, "plate%d" % i, tails=0.8)
    # One satin slipper, on her front right foot.
    foot = A(*q(534, 1200, 192)); shoe = ball(foot + A(0, -0.004, -0.004), (0.102, 0.070, 0.118))
    def slipper(P): return smax(smax(smax(shoe(P), -ball(foot + A(0, 0.060, 0.030), (0.093, 0.086, 0.094))(P), 0.008), P[:, 1] - foot[1] - 0.034, 0.010), 0.0015 - P[:, 1], 0.010)
    t.blob("satin", slipper, foot - 0.14, foot + 0.14, 0.0045, ROSE * A(1.0, 0.92, 0.95), "leg_fr")
    t.flower(foot + A(0.050, 0.034, -0.098), (0.35, 0.75, -0.6), 0.026, PEACH, METAL, petals=6, **t.on("leg_fr"))
    t.finish()

def streamer(t, side, i, long, size):
    on = spot(t, i); c, n = t.top[i] + t.ways[i] * 0.030, unit(t.ways[i] + A(0, 0.1, -0.5)); v = np.linspace(0, 1, 16); x = unit(np.cross(A(0, 1, 0), n)); rows = []
    for e in np.linspace(-1, 1, 4):
        r = c + x * (e * (0.012 + 0.018 * v) * size)[:, None] - A(0, long, 0) * v[:, None] + n * (0.034 * np.sin(v * 2.4) + 0.030 * v + 0.006 * np.sin(v * 9))[:, None] + x * (side * 0.05 * v)[:, None]; r[-1, 1] -= abs(e) * 0.020; rows.append(r)
    t.sheet("satin", np.stack(rows), PINK, False, away=c - n, gloss=1.0, j=np.tile(on["j"], (64, 1)), w=np.tile(on["w"], (64, 1))); return c, n, on

def bow(style):
    t = begin("bow%d" % style)
    if style == 0:  # As drawn: a felt flower and a streamer on each shoulder, and a bow over her tail.
        for side in (-1, 1): c, n, on = streamer(t, side, near(t, side, 0.52), 0.30, 1.0); t.flower(c + n * 0.012, n, 0.068, PEACH, METAL, petals=8, **on)
        t.bow(girl.at_x(1236), PINK, lift=0.060)
    elif style == 1:  # A bow on each shoulder.
        for side in (-1, 1): i = near(t, side, 0.56); n = unit(t.ways[i] + A(side * 0.6, 0.2, -0.3)); t.bowtie(t.top[i] + t.ways[i] * 0.045, A(0, 1, 0) - n * n[1], n, 0.115, PINK, "chest", tails=1.3)
    else:  # Two long streamers down each side.
        for side in (-1, 1):
            for m, long in ((1.15, 0.42), (1.45, 0.50)): c, n, on = streamer(t, side, near(t, side, m), long, 1.3)
            t.flower(c + n * 0.012, n, 0.050, PINK, METAL, petals=6, **on)
    t.finish()

def crown(style):
    t = begin("crown%d" % style); c = A(*q(300, 462))
    if style == 0: t.crown(c, 0.062, 0.100, METAL, [GEM, PINK], "head", tilt=-0.10)
    elif style == 1:  # A ring of felt flowers.
        a = np.linspace(-np.pi, np.pi, 9, endpoint=False); ring = lambda r, y: np.stack([np.sin(a) * r, y + 0 * a, -np.cos(a) * r], 1) + c
        many = np.linspace(-np.pi, np.pi, 40, endpoint=False); t.cord(np.stack([np.sin(many) * 0.074, 0 * many + 0.010, -np.cos(many) * 0.074], 1) + c, 0.010, hexa("6f8f4e"), True, kind="satin", **t.all_on("head", 40))
        for i, p in enumerate(ring(0.084, 0.020)): t.flower(p, unit(p - c + A(0, 0.02, 0)), 0.036, (PINK, PEACH, hexa("fff0d2"))[i % 3], METAL, petals=6, **t.on("head"))
    else: t.crown(c + A(0.045, 0.004, 0), 0.044, 0.105, METAL, [GEM, PINK], "head", tilt=-0.10, points=6)  # A little one, worn to the side.
    t.finish()

skirt("bell", True); skirt("slim", False)
for i in range(3): bow(i); crown(i)
