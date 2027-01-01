"""Madrina: Estela's godmother, a triceratops in her best hat. python art/madrina.py [atlas size]"""
from guests import *

w = Relative("madrina", felt("cf7a63", "b35e49", "eeab94"), felt("f1d9b4", "dabd90", "fdeed2"), [
    ["hat", "head", (0, 1.03, 0.01)], ["feather", "hat", (-0.11, 1.10, 0.02)], ["lip-1", "head", (-0.076, 0.88, -0.204)], ["lip1", "head", (0.076, 0.88, -0.204)], ["lip", "head", (0, 0.88, -0.215)],
    ["skirt", "hips", (0, 0.40, 0.02)], ["receipt", "arm1_3", (0.21, 0.26, -0.03)], ["fingers", "arm1_3", (0.21, 0.28, 0.0)], ["photo", "arm-1_2", (-0.25, 0.44, -0.02)]], size=2048)
TEAL, PURPLE, CALICO, GOLD, HORN, LIPS, SASH, MINT = w.cloth(felt("2a7f79", "1c625e", "69b0a8")), w.cloth(felt("6d4a94", "523573", "a284c2")), w.cloth(cotton("f7cdb4", "e2557c", "f2a13c", "8f63b4")), w.cloth(wood("e8ad3a")), w.cloth(wool("efe0be")), w.cloth(plain("982342", "bd4a68")), w.cloth(stripes("f0b23f", "e2557c", 0.026, along=1)), w.cloth(felt("4fa79d", "3a857d", "93d0c8"))
w.torso(lambda P, N, a: np.where(P[:, 1] > 0.705, -1, TEAL), seams=False); w.tail(); w.hem(0.705, length=0.012, gap=0.0155, thick=0.0018)
w.bell("skirt", [(0.480, 0.200), (0.36, 0.250), (0.20, 0.292), (0.062, 0.312)], TEAL, waves=8, deep=0.020, trim=(CALICO, 0.055), tris=7000)
k = np.linspace(0, 2 * np.pi, 25)
sash = w.cord("chest", [(0.196 * np.sin(q) * 0.99, 0.565 - 0.150 * np.sin(q), 0.020 - 0.196 * np.cos(q), 0.0240) for q in k], SASH, 1800); sash.wrap = lambda P: np.stack([P[:, 1], np.arctan2(P[:, 0], -(P[:, 2] - 0.02)) * 0.2], 1)
for i in range(9):  # The rosette: the same ribbon goes on the cake board.
    a = i * 2 * np.pi / 9; w.lump("chest", (-0.106 + 0.036 * np.cos(a), 0.645 + 0.036 * np.sin(a), -0.146), (0.021, 0.021, 0.012), SASH if i % 2 else GOLD, 150)
w.button((-0.106, 0.645, -0.162), (-0.35, 0.2, -0.9), 0.023, "chest", w.WOOD, "e23a5c")
w.arms(TEAL, cuff=0.565, girth=1.04); w.legs(None, PURPLE, toes=False, ankle=0.062)

brow = lambda P, d: smin(d, smin(ball((0.066, 1.030, -0.085), (0.050, 0.030, 0.050))(P), ball((-0.066, 1.030, -0.085), (0.050, 0.030, 0.050))(P), 0.01), 0.03)
w.face(eyes=(0.070, 0.996, -0.130, 0.059), nose=(0.112, 0.068, 0.112)); w.lips(LIPS, 0.004)
def frill(P):  # A scalloped shield behind her head, calico in front.
    q = (P - A(0, 0.968, 0.036)) @ np.stack([A(1, 0, 0), unit(A(0, 1, 0.36)), unit(A(0, -0.36, 1))], 1); a = np.arctan2(q[:, 0], q[:, 1]); r = np.hypot(q[:, 0], q[:, 1] * 1.05); out = 0.212 + 0.014 * np.abs(np.cos(a * 5.5)) - 0.040 * np.clip(-np.cos(a), 0, 1)
    return smin(np.maximum(np.abs(q[:, 2] + 0.35 * r * r) - 0.0145, (r - out) * 0.95), np.hypot(r - out, q[:, 2] + 0.35 * r * r) - 0.0165, 0.003)
def shield(P, N):
    q = (P - A(0, 0.968, 0.036)) @ np.stack([A(1, 0, 0), unit(A(0, 1, 0.36)), unit(A(0, -0.36, 1))], 1); return np.where((np.hypot(q[:, 0], q[:, 1]) < 0.166) & (N[:, 2] < 0), CALICO, PURPLE)
f = w.part(frill, (-0.27, 0.72, -0.10), (0.27, 1.24, 0.20), 4200, [(w.id("head"), A(0, 0.97, 0.03), A(0, 0.98, 0.03))], shield, voxel=0.0044)
a = np.linspace(-np.pi, np.pi, 200, endpoint=False); B = np.stack([A(1, 0, 0), unit(A(0, 1, 0.36)), unit(A(0, -0.36, 1))], 1); flat = np.stack([np.sin(a) * 0.166, np.cos(a) * 0.158, 0 * a - 0.35 * 0.0276], 1) @ B.T + A(0, 0.968, 0.036)
w.seam(f, lay(frill, flat, np.tile(-B[:, 2], (200, 1)), far=0.05), closed=True, slant=0.0)
for s in (-1, 1):
    w.cord("head", [(0.108 * s, 1.030, -0.070, 0.030), (0.142 * s, 1.072, -0.108, 0.026), (0.168 * s, 1.125, -0.128, 0.018), (0.178 * s, 1.160, -0.128, 0.008)], HORN, 600); w.lump("head", (0.139 * s, 0.890, -0.045), 0.022, GOLD, 200, lumps=0.0)
w.cord("head", [(0, 0.930, -0.262, 0.022), (0, 0.962, -0.284, 0.018), (0, 0.992, -0.292, 0.008)], HORN, 400)

# A hat wide enough to need its own chair, tipped back so her face shows.
T = np.stack([unit(A(1, 0.10, 0)), unit(A(-0.10, 0.87, 0.49)), unit(np.cross(A(1, 0.10, 0), A(-0.10, 0.87, 0.49)))], 1); c = A(0, 1.040, 0.062); put = lambda x, y, z: T @ A(x, y, z) + c
def brim(P): q = (P - c) @ T; r = np.hypot(q[:, 0], q[:, 2]); a = np.arctan2(q[:, 0], q[:, 2]); h = q[:, 1] - 0.016 * np.cos(2 * a) * (r / 0.24) ** 2 - 0.010; return smin(np.maximum(np.abs(h) - 0.0085, r - 0.222), np.hypot(r - 0.222, h) - 0.0115, 0.003)
def crown(P): q = (P - c) @ T; r = np.hypot(q[:, 0], q[:, 2]); return smax(smax(r - 0.112 - 0.10 * np.clip(0.03 - q[:, 1], 0, 1), q[:, 1] - 0.112, 0.035), -q[:, 1], 0.01)
on = [(w.id("hat"), put(0, 0, 0), put(0, 0.1, 0))]; h1 = w.part(brim, c - 0.27, c + 0.27, 3000, on, PURPLE, voxel=0.0046); w.part(crown, c - 0.20, c + 0.20, 1500, on, PURPLE, voxel=0.0044)
w.seam(h1, np.stack([put(np.sin(q) * 0.204, 0.024 + 0.014 * np.cos(2 * np.arctan2(np.sin(q), np.cos(q))), np.cos(q) * 0.204) for q in a]), closed=True, slant=0.0)
band = w.cord("hat", [(*put(0.119 * np.sin(q), 0.034, 0.119 * np.cos(q)), 0.0165) for q in k], SASH, 1300); band.wrap = lambda P: np.stack([P[:, 1], np.arctan2(P[:, 0], P[:, 2] - 0.06) * 0.12], 1)
for i, (x, z, tone) in enumerate(((-0.128, -0.056, "e2557c"), (-0.150, 0.004, "eda92b"), (-0.128, 0.062, "e2694f"))):  # Felt roses.
    C = w.cloth(felt(tone, tone, "fbd9b8")); m = put(x, 0.040, z); o = unit(m - put(0, 0.030, 0))
    for j in range(6): b, d, _ = (g[0] for g in frame(o[None])); w.lump("hat", m + (b * np.cos(j * 1.047) + d * np.sin(j * 1.047)) * 0.019 + o * 0.004, 0.0155, C, 120)
    w.lump("hat", m + o * 0.014, 0.0150, C, 120)
w.feather("feather", (-0.110, 1.090, 0.030), (-0.52, 0.80, 0.30), (-0.2, 0.2, -0.9), 0.235, 0.080, hexa("3f988e"), tip=hexa("8fd6c8"), bend=0.7, twist=0.3)
if __name__ == "__main__": w.finish()
