"""Valentina's quince dress, after her round 1 outfit: a satin bodice with a gold
collar, a sash with a bow, six ruffled tiers with a train, and a tiara.
Run after art/valentina.py: python art/valentina_dress.py"""
from tailor import *
import valentina as girl

STANCE = {"hips": 0.70, "leg-1_1": -0.70, "leg1_1": -0.70, "tail1": -0.51, "tail2": -0.36, "tail3": 0.10, "neck1": -0.30, "neck2": -0.18, "head": -0.22}
t = Tailor(girl.w, "valentina_dress", STANCE, girl.body, girl.sock)
SATIN, DARK, GOLD, SASH, TULLE, RUBY = hexa("bf1450"), hexa("a81250"), hexa("e9b84c"), hexa("d9b25e"), hexa("dd5a8b"), hexa("c4104e")
waist, neck = 0.565, 0.340
t.fold, t.puff, t.tuck, t.net, t.curl, t.drops, t.open_flank, t.loop, t.ends = 1.25, 0.042, 0.035, 0.060, 0.020, (0, 0.085, 0.22, 0.39, 0.58, 0.78, 1), 0.35, 0.023, (0.32, 0.14)
t.bodice(neck, waist, lambda a: 0.103 * np.exp(-(a / 0.42) ** 2) + interp(np.abs(a), (2.0, 2.05, 2.55, np.pi), (0, -0.015, -0.015, 0.020)), SATIN)
t.collar(lambda a: interp(np.abs(a), (0.10, 0.30, 0.78, 0.98, 1.30, 1.75, 3.15), (0.0, 0.065, 0.098, 0.058, 0.092, 0.050, 0.077)), SATIN, GOLD)
t.brooch(0.030, GOLD, RUBY)
t.sash(waist - 0.012, 0.025, SASH)
t.skirt(waist,
        width=lambda b: 0.27 + 0.22 * b, reach=lambda b: 0.255 + 0.90 * b ** 2.2, hem=lambda b: interp(b, (0, 0.10, 0.30, 0.55, 1), (0.450, 0.425, 0.275, 0.016, 0.012)),
        tiers=6, satin=SATIN, trim=GOLD, tulle=TULLE)
t.bow(waist - 0.012, SASH)
t.tiara((0, 1.176, -0.196), 0.079, GOLD, RUBY, "head")
t.finish()
