"""Papá: Estela's father, a stegosaurus in a tight plum tuxedo. python art/papa.py [atlas size]"""
from guests import *

w = Relative("papa", felt("6e8c50", "566f3e", "a9bd82"), felt("dccb9c", "c4b07c", "f5eac6"), [
    ["box", "chest", (0, 0.50, -0.27)], ["shoe", "arm1_3", (0.21, 0.27, -0.03)], ["plate0", "head", (0, 1.035, 0.010)], ["plate1", "head", (0, 0.965, 0.085)],
    ["plate2", "chest", (0, 0.70, 0.130)], ["plate3", "chest", (0, 0.54, 0.195)], ["brow1", "head", (0.070, 1.062, -0.150)], ["brow-1", "head", (-0.070, 1.062, -0.150)],
    ["brush1", "head", (0.02, 0.875, -0.290)], ["brush-1", "head", (-0.02, 0.875, -0.290)]], size=2048)
SUIT, SILK, WHITE = w.cloth(felt("54385f", "3f2849", "87688f")), w.cloth(plain("6b4675", "8a6793")), w.cloth(plain("f6ecd6", "fffaf0"))
RIM, PLATE, HAIR, GOLD, TIE, ROSE, BLACK = w.cloth(felt("d9623a", "bd4a28", "f0916a")), w.cloth(felt("ea9a36", "d07f20", "f8c878")), w.cloth(felt("43262f", "2f1920", "6f4853")), w.cloth(wood("e8ad3a")), w.cloth(spotted("eeb040", "fdf2d8", 0.021)), w.cloth(felt("e2557c", "c93e66", "f494ae")), w.cloth(plain("3b2531", "5a3d4b"))

# The shirt shows in a deep V. Everything else is jacket and trousers.
def suit(P, N, a):
    v = (np.abs(P[:, 0]) < 0.012 + 0.40 * np.maximum(P[:, 1] - 0.455, 0)) & (P[:, 2] < 0); collar = P[:, 1] > 0.755
    return np.where(collar, -1, np.where((v | (P[:, 1] > 0.728)), WHITE, SUIT))
w.torso(suit, seams=False); w.tail()
for s in (-1, 1):  # Lapels, folded over the jacket.
    o = [(-0.004, -0.128), (0.030, -0.02), (0.052, 0.050), (0.030, 0.062), (0.036, 0.100), (0.008, 0.128), (-0.022, 0.060)]
    c = A(0.058 * s, 0.598, 0); n = unit(A(0.42 * s, 0.24, -0.9)); at = lay(w.sock, c[None], n[None])[0] - n * 0.002
    f, edge_, creases = slab(at, (0.32 * s, 0.93, -0.10), n, [(x * (-1 if s > 0 else 1), y) for x, y in o], 0.0055, 0.0075)
    p = w.part(f, at - 0.16, at + 0.16, 900, [(w.id("chest"), at, at + A(0, 0, 1))], SILK, voxel=0.0036, lumps=0.0006)
    w.seam(p, creases[0], closed=True, slant=0.0, length=0.0085, gap=0.0125, thick=0.0014, puff=0.0006)
y = np.linspace(0.455, 0.215, 40); w.seam(w.body, w.around(y, 0 * y + 0.02), slant=0.0)
w.hem(0.752, length=0.012, gap=0.0155, thick=0.0018)
for h in (0.430, 0.365): w.button(w.around([h], [0.0])[0], (0, 0.05, -1), 0.0185, "chest", GOLD, "7a2f4a")
w.patch(w.body, (0.12, 0.42, 0.06), (0.75, 0.0, 0.66), box(0.080, 0.076), w.cloth(gingham("fbf0d8", "b06a9a", 0.016)), turn=0.15, depth=0.16)
w.arms(SUIT, cuff=0.365); w.legs(SUIT, BLACK, toes=False)
for s in (-1, 1):  # White cuffs, and a bow tie as wide as his face.
    k = np.linspace(0, 2 * np.pi, 17); w.cord("arm%d_3" % s, [(0.210 * s + 0.047 * np.cos(q), 0.365, 0.047 * np.sin(q), 0.0125) for q in k], WHITE, 600)
    u = np.linspace(0, 1, 6); o = [(0.006, -0.018), (0.050, -0.046), (0.098, -0.052), (0.104, 0.0), (0.098, 0.052), (0.050, 0.046), (0.006, 0.018)]
    f, edge_, creases = slab((0, 0.742, -0.158), (0, 1, 0.10), (0.18 * s, 0.05, -1), [(x * -s, y) for x, y in o], 0.010, 0.022)
    p = w.part(f, (0, 0.66, -0.24), (0.14 * s, 0.82, -0.09), 1000, [(w.id("chest"), A(0, 0.74, -0.15), A(0, 0.74, -0.16))], TIE, voxel=0.0036); p.wrap = lambda P: P[:, :2]
w.lump("chest", (0, 0.742, -0.172), (0.020, 0.026, 0.020), TIE, 260)
w.lump("chest", (-0.118, 0.640, -0.118), (0.026, 0.026, 0.018), ROSE, 260)
for i in range(5): a = i * 1.257; w.lump("chest", (-0.121 + 0.021 * np.cos(a), 0.640 + 0.021 * np.sin(a), -0.116), (0.017, 0.017, 0.011), ROSE, 140)

w.face(eyes=(0.069, 0.998, -0.128, 0.061))
for s in (-1, 1):
    w.cord("brow%d" % s, [(0.022 * s, 1.074, -0.166, 0.010), (0.060 * s, 1.080, -0.168, 0.0155), (0.104 * s, 1.066, -0.148, 0.0145), (0.128 * s, 1.048, -0.128, 0.006)], HAIR, 420)
    w.cord("brush%d" % s, [(0.000 * s, 0.876, -0.306, 0.017), (0.045 * s, 0.868, -0.306, 0.030), (0.095 * s, 0.866, -0.276, 0.028), (0.140 * s, 0.888, -0.232, 0.017), (0.152 * s, 0.914, -0.214, 0.005)], HAIR, 900, sew=False)
for i, (at, up, tall, wide) in enumerate((((0, 1.052, 0.010), (0, 1, 0.12), 0.155, 0.125), ((0, 0.985, 0.078), (0, 0.72, 0.70), 0.150, 0.125), ((0, 0.700, 0.128), (0, 0.55, 0.83), 0.165, 0.150), ((0, 0.530, 0.206), (0, 0.36, 0.93), 0.140, 0.140))):
    w.plate("plate%d" % i, A(*at) - unit(A(*up)) * 0.012, up, (0.90, 0, -0.43) if i == 0 else (1, 0, 0), tall, wide, RIM, PLATE)
if __name__ == "__main__": w.finish()
