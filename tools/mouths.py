"""python tools/mouths.py <face.npz> <out.png> [turn] [tip]: every mouth shape and the steps between them, drawn plainly in seconds.
Make the npz with FACE=face.npz python art/<name>.py."""
import sys, numpy as np
from PIL import Image
d = np.load(sys.argv[1]); N = 300; K = float(d["K"]); S = N / (230 * K); turn = np.radians(float(sys.argv[3]) if len(sys.argv) > 3 else 0)
middle = d["eyes"].mean(0) + [0, -38 * K, -20 * K]; R = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]]); tip = np.radians(float(sys.argv[4]) if len(sys.argv) > 4 else 0); R = np.array([[1, 0, 0], [0, np.cos(tip), np.sin(tip)], [0, -np.sin(tip), np.cos(tip)]]) @ R
def pose(**now):
    got = []
    for n in ("face", "tongue"):
        v = d[n + "_v"].copy()
        for k, a in now.items():
            for kk in (k, k + "_l", k + "_r"):
                if n + ":" + kk in d: v = v + a * d[n + ":" + kk]
        w = d["jaw"] if n == "face" else np.zeros(len(v)); a = 0.18 * now.get("jaw", 0); p = v - d["pivot"]; y, z = p[:, 1].copy(), p[:, 2].copy()
        p[:, 1] = y * (1 - w + w * np.cos(a)) + z * w * np.sin(a); p[:, 2] = z * (1 - w + w * np.cos(a)) - y * w * np.sin(a); got.append((p + d["pivot"], d[n + "_t"], n))
    I = np.full((N, N, 3), 235.0); Z = np.full((N, N), 1e9)
    for v, t, n in got:
        P = (v - middle) @ R.T; T = P[t]; m = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); m /= np.linalg.norm(m, axis=1)[:, None] + 1e-12; seen = m[:, 2] < 0
        sh = 0.30 + 0.70 * np.clip(m @ (np.array([-.35, .55, -.76])), 0, 1); col = np.tile([225., 120, 130], (len(t), 1)) if n == "tongue" else np.where((d["ring"][t].mean(1) < 4.4)[:, None], [105., 35, 45], np.where((d["c"][t].mean(1) < 0)[:, None] & (d["ring"][t].mean(1) < 13)[:, None], [225., 210, 175], [130., 165, 130]))
        col = np.where(seen[:, None], col * sh[:, None], [250., 0, 250])
        for i in range(10):
            for j in range(10 - i):
                b = (i / 9, j / 9, 1 - (i + j) / 9); Q = T[:, 0] * b[0] + T[:, 1] * b[1] + T[:, 2] * b[2]
                x = (N / 2 - Q[:, 0] * S).astype(int); y = (N / 2 - Q[:, 1] * S).astype(int); ok = (x >= 0) & (x < N) & (y >= 0) & (y < N); o = np.flatnonzero(ok)[np.argsort(-Q[ok, 2])]; o = o[Q[o, 2] < Z[y[o], x[o]]]; Z[y[o], x[o]] = Q[o, 2]; I[y[o], x[o]] = col[o]
    return I
smile = dict(smile=0.5, cheek=0.15)
def mix(a, b, k): return {n: a.get(n, 0) * (1 - k) + b.get(n, 0) * k for n in {*a, *b}}
A_, O_, U_, M_, E_ = dict(smile, jaw=0.72, lip_up=0.2), dict(round_o=1, jaw=0.5), dict(pucker=1, jaw=0.24), dict(smile, press=1), dict(smile, wide=0.85, jaw=0.26, lip_up=0.25, lip_down=0.3)
rows = [[pose(**s) for s in (smile, A_, O_, U_, M_)], [pose(**mix(A_, O_, k)) for k in (0.17, 0.33, 0.5, 0.67, 0.83)], [pose(**mix(M_, U_, k)) for k in (0.25, 0.5, 0.75)] + [pose(**mix(E_, O_, k)) for k in (0.35, 0.7)]]
Image.fromarray(np.concatenate([np.concatenate(r, 1) for r in rows]).clip(0, 255).astype("uint8")).save(sys.argv[2])
