"""python tools/shapes.py <sketch.npz> <out.png>: a character's bare shapes in seconds: her four sides, then her head from four.
Make the npz with SKETCH=sketch.npz python art/<name>.py 1024. tools/make_character.py <name> shapes does both."""
import sys, numpy as np
from PIL import Image
d = np.load(sys.argv[1]); v, t, c = d["v"], d["t"], d["c"]; N = 480
low, high = v.min(0), v.max(0); tall = high[1] - low[1]; body = (low + high) / 2, max(tall, high[2] - low[2], high[0] - low[0]) * 1.08
top = v[v[:, 1] > high[1] - tall * 0.45]; face = d["eye"] if "eye" in d else np.array([0, high[1] - tall * 0.18, top[:, 2].min() * 0.5]); head = face * [0, 1, 1], float(d["head"]) if "head" in d else tall * 0.42
def view(az, middle, wide):
    S = N / wide; a = np.radians(az); R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); P = (v - middle) @ R.T; T = P[t]; n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    n *= np.where(n[:, 2] > 0, -1, 1)[:, None]; light = .35 + .65 * np.clip(n @ np.array([-.3, .6, -.746]), 0, 1); C = np.maximum(c[t].mean(1), 0) ** .4545 * 255 * light[:, None]; Z, I = np.full((N, N), 1e9), np.full((N, N, 3), 235.0)
    size = np.abs(T - T.mean(1, keepdims=True)).max((1, 2)) * S
    for some, k in ((size < 1.2, 2), ((size >= 1.2) & (size < 5), 7), (size >= 5, 24)):
        for i in range(k + 1):
            for j in range(k + 1 - i):
                b = (i / k, j / k, 1 - (i + j) / k); Q = T[some, 0] * b[0] + T[some, 1] * b[1] + T[some, 2] * b[2]; x, y = (N / 2 - Q[:, 0] * S).astype(int), (N / 2 - Q[:, 1] * S).astype(int)
                ok = (x >= 0) & (x < N) & (y >= 0) & (y < N); o = np.argsort(-Q[ok, 2]); x, y, z, s = x[ok][o], y[ok][o], Q[ok, 2][o], C[some][ok][o]; m = z < Z[y, x]; Z[y[m], x[m]] = z[m]; I[y[m], x[m]] = s[m]
    return I
rows = [np.concatenate([view(a, *what) for a in (78, 0, 180, 32)], 1) for what in (body, head)]
Image.fromarray(np.concatenate(rows).clip(0, 255).astype("uint8")).save(sys.argv[2])
