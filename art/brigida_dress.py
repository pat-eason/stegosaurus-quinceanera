"""Brígida's quince gown, after her round 1 outfit: a night sky of navy and lilac,
a ruff, a string of lights up her neck, a moon tiara and her yellow sneakers.
Run after art/brigida.py: python art/brigida_dress.py"""
from tailor import *
import brigida as girl

q, K, high, tail_at = girl.q, girl.K, girl.high, girl.tail_at
NAVY, LILAC, VIOLET, NET, SILVER, PEARL, GLOW = hexa("35427f"), hexa("a184c8"), hexa("6a58ad"), hexa("b8a2dc"), hexa("c3c6d2"), hexa("efe3da"), hexa("ffe7b0")
YELLOW, RUBBER, INK = hexa("eba52a"), hexa("f4eddd"), hexa("2b3157")
t = Wrap(girl.w, "brigida_dress", {}, girl.body, girl.sock); skin = lambda P: dict(zip("jw", skin_weights(np.atleast_2d(P), girl.body.skin, girl.body.soft)))
low = high(1112)
def waistline(k): return interp(k, (0, 0.40, 0.80, 1.57, np.pi), (low, high(1070), high(1040), high(980), high(925))), interp(k, (0, 0.40, 0.80, 1.57, np.pi), (0.2, 0.86, 1.22, 1.75, np.pi))
t.net, t.curl = 0.050, 0.016
t.cut(waistline, q(700, 0)[2], opening=(0.42, 0.90), fall=1.25, out=0.60)
def fancy(tier, P, N, j, w, here): t.scatter(P, N, j, w, here, SILVER, lambda at, n, **on: t.star(at + n * 0.003, n, t.luck.choice([0.017, 0.024, 0.034]), SILVER, spin=t.luck.uniform(-0.3, 0.3), **on), every=0.17)
t.skirt(0, width=lambda b: 0.57 + 0.08 * b, reach=lambda b: 0.48 + 0.34 * b, hem=None, tiers=4, satin=[LILAC, NAVY, VIOLET, NAVY], trim=None, step=0.0105, tulle=NET, fancy=fancy, lining=NAVY)

# A velvet bodice over her chest, with a string of beads along its edge.
a = np.linspace(-1.02, 1.02, 40); top = lambda a: high(985) + 0.085 * np.exp(-(a / 0.42) ** 2); rows = []
for k in np.linspace(0, 1, 16): p, n = t.ring(top(a) + (tail_at(612) - top(a)) * k, a, 0.0075); rows.append(p)
G = np.stack(rows); t.sheet("satin", G, NAVY, False, away=girl.sock.c[130], **skin(G.reshape(-1, 3)))
for k in np.linspace(-1, 1, 44):
    p, n = t.ring(np.array([top(k * 1.02) - 0.004]), np.array([k * 1.02]), 0.012); t.bead(p[0], 0.0088, PEARL if int(k * 22) % 2 else SILVER, seg=8, **skin(p))
p, n = t.ring(np.array([top(0) + 0.030]), np.zeros(1), 0.016); t.star(p[0], n[0], 0.030, SILVER, **skin(p))
for _ in range(46):
    k = A(t.luck.uniform(-0.8, 0.8)); p, n = t.ring(top(k) + t.luck.uniform(0.05, 0.22, 1), k, 0.011); t.bead(p[0], 0.0036, SILVER, seg=6, **skin(p))

t.ruff(high(868), [(NAVY, "satin", 0.070, -0.50, 30, 0.0), (NET, "tulle", 0.110, -0.20, 28, 0.003), (LILAC, "satin", 0.066, 0.20, 27, -0.010), (NET, "tulle", 0.112, 0.40, 25, -0.016), (NET, "tulle", 0.090, 0.95, 23, -0.022)], 700, 0.013)
p, n = t.ring(np.array([high(880)]), np.zeros(1), 0.090); t.star(p[0], n[0], 0.052, SILVER, **skin(p))

# Lights and stars wound up her neck.
u = np.linspace(0, 1, 260); s_, turn = high(800) + (high(450) - high(800)) * u, 0.5 + u * 2 * np.pi * 3.2; p, n = t.ring(s_, turn, 0.0075); p[:, 1] -= 0.006 * np.abs(np.sin(u * 60)); on = skin(p); t.cord(p, 0.0026, SILVER, **on)
for c, i in enumerate(range(6, 256, 9)):
    one = dict(j=on["j"][i:i + 1], w=on["w"][i:i + 1]); at = p[i] + n[i] * 0.010 - A(0, 0.014, 0)
    if c % 3 == 1: t.star(at + n[i] * 0.004, n[i], 0.024, (LILAC, GLOW)[c % 2], spin=t.luck.uniform(-0.3, 0.3), gloss=0.0, **one)
    else: t.bead(at, (0.0092, 0.0115, 0.0092), GLOW if c % 3 else PEARL, seg=10, gloss=1.0 if c % 3 else 0.4, **one)

# Her bow, with a star for a knot.
t.bow(high(930), NAVY, lift=0.075, size=1.55)
p, n = t.ring(np.array([high(930)]), np.array([np.pi]), 0.080); t.star(p[0], n[0], 0.042, SILVER, **skin(p))

# A moon and four stars on a band.
c, r = A(*q(296, 168)), 0.082; b = np.linspace(-1.5, 1.5, 50); at = lambda k: c + np.stack([np.sin(k) * r, 0.045 * np.cos(k) ** 2 + 0 * k, -np.cos(k) * r * 0.55], -1); on = t.on("head")
t.cord(at(b), 0.0048, SILVER, **t.all_on("head", 50)); mid = at(A(0.0)) + A(0, 0.052, 0)
k = np.linspace(0.75, 2 * np.pi - 0.75, 40); outer = np.stack([np.cos(k) * 0.046, np.sin(k) * 0.046, 0 * k], 1); inner = np.stack([0.020 + np.cos(k) * 0.036, np.sin(k) * 0.036, 0 * k], 1); body = (outer + inner) / 2
t.cord(mid[0] + body @ turn_x(0).T, np.maximum(np.linalg.norm(outer - inner, axis=1) / 2, 0.0015), SILVER, around=8, **t.all_on("head", 40))
for k, h, size in ((0.62, 0.030, 0.024), (-0.62, 0.034, 0.026), (1.10, 0.020, 0.019), (-1.10, 0.018, 0.018)):
    p = at(A(k))[0]; tip = p + A(np.sin(k) * 0.012, h, 0); t.cord(np.linspace(p, tip, 5), 0.0026, SILVER, **t.all_on("head", 5)); t.star(tip, (np.sin(k) * 0.5, 0.1, -1), size, SILVER, spin=k * 0.3, **on)

# Yellow sneakers, front feet only. The back ones are nobody's business.
for s in (-1, 1):
    f, bone, flip = A(*q(464, 1652, 144)), "front%d_2" % s, A(s, 1, 1); m = lambda g, s=s: (lambda P: g(P * A(s, 1, 1)))
    shell = lambda P: smax(smax(smin(ball(f + A(0, 0, -0.014), (0.112, 0.074, 0.136))(P), ball(f + A(0, 0.040, 0.020), (0.099, 0.075, 0.104))(P), 0.03), P[:, 1] - 0.128, 0.008), 0.004 - P[:, 1], 0.004)
    upper = lambda P: smax(shell(P), -ball(f + A(0, 0.105, 0.022), (0.092, 0.075, 0.094))(P), 0.006)
    toe = f + A(0, -0.010, -0.120); paint = lambda P, N: np.where((np.linalg.norm((P * A(s, 1, 1) - toe) / A(0.095, 0.052, 0.062), axis=1) < 1)[:, None], RUBBER, YELLOW)
    lo, hi = f - 0.17, f + 0.17; lo[1], hi[1] = -0.008, 0.145; t.blob("satin", m(upper), lo * flip, hi * flip, 0.0050, paint, bone)
    def sole(P):
        e = (np.hypot((P[:, 0] - f[0]) / 0.119, (P[:, 2] - f[2] + 0.014) / 0.143) - 1) * 0.119; return smax(e, np.abs(P[:, 1] - 0.017) - 0.016, 0.006)
    t.blob("satin", m(sole), lo * flip, hi * flip, 0.0055, RUBBER, bone)
    k = np.linspace(0, 2 * np.pi, 60, endpoint=False); t.cord((f * A(1, 0, 1) + np.stack([np.sin(k) * 0.120, 0 * k + 0.022, -0.014 + np.cos(k) * 0.144], 1)) * flip, 0.0028, INK, True, kind="satin", **t.all_on(bone, 60))
    for z in (-0.092, -0.070, -0.048):  # Laces.
        x = np.linspace(-0.036, 0.036, 12); c = np.stack([x, 0 * x, z + 0.010 * np.sign(x) * np.abs(x / 0.036)], 1) + f * A(1, 0, 1); p = lay(shell, c + A(0, 0.05, 0), np.tile(A(0, 1.0, -0.6) / 1.166, (12, 1)), far=0.2, many=80); t.cord((p + A(0, 0.003, -0.002)) * flip, 0.0046, RUBBER, kind="satin", **t.all_on(bone, 12))
    knot = lay(shell, (f * A(1, 0, 1) + A(0, 0.05, -0.036))[None], A([[0, 1.0, -0.6]])[0] / 1.166, far=0.2, many=80)[0] + A(0, 0.006, -0.004)
    for side in (-1, 1):
        k = np.linspace(0, 2 * np.pi, 20, endpoint=False); t.cord((knot + np.stack([side * 0.026 * (1 - np.cos(k)), 0.012 * np.sin(k) + 0.004, -0.010 * (1 - np.cos(k))], 1)) * flip, 0.0040, RUBBER, True, kind="satin", **t.all_on(bone, 20))
t.finish()
