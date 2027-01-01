"""Primo: Estela's cousin, a parasaur in a cap. Came prepared for the flowers. python art/primo.py [atlas size]"""
from guests import *

w = Relative("primo", felt("4fa3c4", "3a83a4", "93cfe4"), felt("f1dfb6", "d9c18e", "fdf1d4"), [["cap", "head", (0, 1.035, -0.04)]], size=2048)
SHIRT, SHORTS, BLUE, MANGO, TRIM, SHOE, STAR = w.cloth(cotton("f3ab38", "e2483f", "fbeed2", "2f9e90")), w.cloth(felt("3f5f92", "2f4a77", "7f9cc8")), w.cloth(felt("2c55b0", "1f3f8a", "6d8ede")), w.cloth(felt("f2a93a", "d98d20", "fbd083")), w.cloth(felt("ee6f48", "d2532f", "f9a98a")), w.cloth(felt("f3e6cb", "d8c6a0", "fffaf0")), w.cloth(plain("fdf2d8"))
w.torso(lambda P, N, a: np.where((P[:, 1] > 0.715) | ((np.abs(P[:, 0]) < 0.35 * np.maximum(P[:, 1] - 0.600, 0)) & (P[:, 2] < 0)), -1, np.where(P[:, 1] > 0.300, SHIRT, SHORTS)), seams=False); w.tail()
for s in (-1, 1):  # An open collar.
    o = [(0.0, -0.050), (0.026, -0.006), (0.030, 0.044), (0.0, 0.054), (-0.018, 0.0)]; c = A(0.072 * s, 0.675, 0); n = unit(A(0.42 * s, 0.45, -0.80)); at = lay(w.sock, c[None], n[None])[0]
    f, edge_, creases = slab(at, (0.42 * s, 0.86, -0.10), n, [(x * (-1 if s > 0 else 1), y) for x, y in o], 0.0055, 0.0070); p = w.part(f, at - 0.11, at + 0.11, 700, [(w.id("chest"), at, at + A(0, 0, 1))], TRIM, voxel=0.0036); w.seam(p, creases[0], closed=True, slant=0.0, length=0.0085, gap=0.0125, thick=0.0014, puff=0.0006)
w.bell("chest", [(0.420, 0.206), (0.35, 0.222), (0.270, 0.236)], SHIRT, waves=6, deep=0.006, tris=3600)
y = np.linspace(0.600, 0.430, 24); w.seam(w.body, w.around(y, 0 * y + 0.02), slant=0.0)
for h in (0.560, 0.490, 0.420): w.button(w.around([h], [-0.12])[0] - A(0, 0, 0.003 + (0.012 if h < 0.45 else 0)), (-0.12, 0.05, -1), 0.0145, "chest", STAR, "e23a5c")
w.arms(SHIRT, cuff=0.500, button=False); w.legs(SHORTS, SHOE, toes=False, ankle=0.066)
for s in (-1, 1):
    k = np.linspace(0, 2 * np.pi, 17); w.cord("arm%d_1" % s, [(0.200 * s + 0.054 * np.cos(q), 0.505, 0.054 * np.sin(q), 0.0115) for q in k], TRIM, 600)
    w.cord("foot%d" % s, [(0.108 * s + 0.055 * np.cos(q), 0.070 + 0.010 * np.sin(q), -0.085 - 0.018 * np.sin(q), 0.0075) for q in np.linspace(0.3, np.pi - 0.3, 7)], TRIM, 260)
# A long crest sweeps out from under a cap worn backwards.
def crest(P, d): return smin(d, tube_(P), 0.045)
tube_ = Chain([(0, 1.000, -0.010, 0.078), (0.010, 1.055, 0.070, 0.066), (0.020, 1.095, 0.160, 0.058), (0.028, 1.105, 0.245, 0.050), (0.030, 1.095, 0.300, 0.036)], many=60)
head = w.face(eyes=(0.069, 0.994, -0.128, 0.058), extra=crest, reach=0.10, nose=(0.118, 0.066, 0.116), tris=6200)
u = np.linspace(0.08, tube_.length[-1] - 0.02, 50); w.seam(head, lay(tube_, *tube_.ray(u, 0 * u + np.pi)), slant=0.0)
for t in (0.17, 0.225): a = np.linspace(-2.5, 2.5, 60); w.seam(head, lay(w.skull, *tube_.ray(0 * a + t, a + np.pi), far=0.14), slant=0.0, length=0.0110, gap=0.0140, thick=0.0018)
at = A(0, 1.030, -0.030); T = turn = np.stack([A(1, 0, 0), unit(A(0, 1, -0.06)), unit(A(0, 0.06, 1))], 1)
def dome(P): q = (P - at) @ T; return smax(ball((0, 0, 0), (0.139, 0.098, 0.130))(q), -0.004 - q[:, 1], 0.010)
c = w.part(dome, at - 0.17, at + 0.17, 1900, [(w.id("cap"), at, at + A(0, 0.1, 0))], BLUE, voxel=0.0042)
for q in np.arange(6) * np.pi / 3: z = np.linspace(0.10, 1.45, 34); w.seam(c, lay(dome, np.tile(at + A(0, 0.012, 0), (34, 1)), np.stack([np.sin(z) * np.sin(q), np.cos(z), np.sin(z) * np.cos(q)], 1) @ T.T, far=0.2), slant=0.0, length=0.0095, gap=0.0135, thick=0.0016)
def bill(P): q = (P - at - A(0, -0.004, -0.150)) @ T; h = q[:, 1] + 1.6 * q[:, 0] ** 2 + 0.10 * np.maximum(-q[:, 2], 0); return smax(np.abs(h) - 0.0095, ball((0, 0, 0.02), (0.122, 0.5, 0.098))(q), 0.008)
b = w.part(bill, at + A(-0.15, -0.08, -0.27), at + A(0.15, 0.05, -0.02), 1300, [(w.id("cap"), at, at + A(0, 0.1, 0))], MANGO, voxel=0.0038)
w.lump("cap", at + A(0, 0.100, -0.006), (0.018, 0.012, 0.018), MANGO, 180); w.patch(c, at + A(0, 0.030, -0.06), (0, 0.35, -0.93), oval(0.062, 0.062), STAR, depth=0.12, length=0.0080, gap=0.0120, thick=0.0014)
if __name__ == "__main__": w.finish()
