"""Valentina's quince dress, after her round 1 outfit: a satin bodice with a gold
collar, a sash with a bow, six ruffled tiers with a train, and a tiara.
Run after art/valentina.py: python art/valentina_dress.py"""
from tailor import *
import valentina as girl

STANCE = {"hips": 0.70, "leg-1_1": -0.70, "leg1_1": -0.70, "tail1": -0.51, "tail2": -0.36, "tail3": 0.10, "neck1": -0.30, "neck2": -0.18, "head": -0.22}
t = Tailor(girl.w, "valentina_dress", STANCE, girl.body, girl.sock)
SATIN, DARK, GOLD, SASH, TULLE, RUBY = hexa("bf1450"), hexa("a81250"), hexa("e9b84c"), hexa("d9b25e"), hexa("dd5a8b"), hexa("c4104e")
waist = 0.565 ; neck = 0.340
t.bodice(neck, waist, lambda a: 0.090 * np.exp(-(a / 0.42) ** 2) - 0.015 * (np.abs(a) > 2), SATIN)
t.collar(lambda a: interp(np.abs(a), (0.10, 0.30, 0.78, 0.98, 1.30, 1.75, 3.15), (0.0, 0.065, 0.098, 0.075, 0.092, 0.050, 0.042)), SATIN, GOLD)
t.brooch(0.030, GOLD, RUBY)
t.sash(waist - 0.012, 0.022, SASH)
t.skirt(waist,
        width=lambda b: 0.27 + 0.17 * b, reach=lambda b: 0.255 + 0.74 * b ** 2.2, hem=lambda b: interp(b, (0, 0.10, 0.30, 0.55, 1), (0.450, 0.425, 0.275, 0.016, 0.012)),
        tiers=6, satin=SATIN, trim=GOLD, tulle=TULLE)
t.bow(waist - 0.012, SASH)
t.tiara((0, 1.176, -0.196), 0.079, GOLD, RUBY, "head")
t.finish()
