"""python tools/check_face.py <face.npz>: does a face hold up? Looks for everything that has gone wrong before. Takes seconds.
Make the npz with FACE=face.npz python art/<name>.py 1024. tools/make_character.py <name> face does both."""
import sys, numpy as np
d = np.load(sys.argv[1]); K = float(d["K"]); MANY = 112; ring, c = d["ring"], d["c"]; bad = []
def pose(**now):
    got = []
    for n in ("face", "tongue"):
        v = d[n + "_v"].copy()
        for k, a in now.items():
            for kk in (k, k + "_l", k + "_r"):
                if n + ":" + kk in d: v = v + a * d[n + ":" + kk]
        w = d["jaw"] if n == "face" else 0 * v[:, 0]; a = 0.18 * now.get("jaw", 0); p = v - d["pivot"]; y, z = p[:, 1].copy(), p[:, 2].copy()
        p[:, 1] = y * (1 - w + w * np.cos(a)) + z * w * np.sin(a); p[:, 2] = z * (1 - w + w * np.cos(a)) - y * w * np.sin(a); got.append(p + d["pivot"])
    return got
def seen(got, turn, tip, N=260):
    """How much of the tongue and the mouth's lining can be seen from there, as a share of the head."""
    a, b = np.radians(turn), np.radians(tip); R = np.array([[1, 0, 0], [0, np.cos(b), np.sin(b)], [0, -np.sin(b), np.cos(b)]]) @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    middle = d["eyes"].mean(0) + [0, -38 * K, -20 * K]; S = N / (230 * K); Z, I = np.full((N, N), 1e9), np.zeros((N, N), int)
    for v, n in zip(got, ("face", "tongue")):
        T = ((v - middle) @ R.T)[d[n + "_t"]]; kind = np.full(len(T), 2) if n == "tongue" else np.where(ring[d["face_t"]].mean(1) < 3.6, 2, 1)
        for i in range(8):
            for j in range(8 - i):
                Q = T[:, 0] * i / 7 + T[:, 1] * j / 7 + T[:, 2] * (1 - (i + j) / 7); x, y = (N / 2 - Q[:, 0] * S).astype(int), (N / 2 - Q[:, 1] * S).astype(int)
                ok = np.flatnonzero((x >= 0) & (x < N) & (y >= 0) & (y < N)); ok = ok[np.argsort(-Q[ok, 2])]; ok = ok[Q[ok, 2] < Z[y[ok], x[ok]]]; Z[y[ok], x[ok]] = Q[ok, 2]; I[y[ok], x[ok]] = kind[ok]
    return (I == 2).sum() / max((I > 0).sum(), 1)
for n in ("face_v", "tongue_v"):
    if not np.isfinite(d[n]).all(): bad.append("the face has broken points")
for k in d.files:
    if ":" in k and not np.isfinite(d[k]).all(): bad.append("the %s shape is broken" % k.split(":")[1])
shut = dict(rest=dict(smile=0.5, cheek=0.15), press=dict(smile=0.5, press=1), frown=dict(frown=0.9), happy=dict(smile=0.9, cheek=0.55))
for name, now in shut.items():  # Closed mouths are closed, and nothing comes through the chin.
    got = pose(**now); most, where = max((seen(got, t, p), (t, p)) for t, p in ((0, 0), (40, 0), (25, -40), (80, -20), (25, 35)))
    if most > 0.012: bad.append("with a closed mouth (%s), the inside of the mouth shows: %.1f%% of the head, turned %d, tipped %d" % (name, most * 100, *where))
rows = len(ring) // MANY; r0 = ring.reshape(rows, MANY)[:, 0]; lip = int(np.argmin(np.abs(r0 - 5.2)))
def hole(v): e = v.reshape(rows, MANY, 3)[lip] / K; return np.ptp(e[:, 0]), np.ptp(e[:, 1])
(ow, oh), (uw, uh), (sw, _) = (hole(pose(**p)[0]) for p in (dict(round_o=1, jaw=0.5), dict(pucker=1, jaw=0.24), dict(smile=0.5)))
for name, w, h in (("oh", ow, oh), ("oo", uw, uh)):
    if not 0.62 < w / h < 1.5: bad.append("the %s isn't round: %.0f across and %.0f high" % (name, w, h))
if uw > ow * 0.9: bad.append("oo isn't smaller than oh")
if ow > sw * 0.75: bad.append("lips hardly gather for oh: %.0f across, %.0f in a smile" % (ow, sw))
t = d["face_t"]; out = (ring[t].min(1) > 6) & (ring[t].max(1) < 13)
turn = lambda v: np.cross(v[t[out, 1]] - v[t[out, 0]], v[t[out, 2]] - v[t[out, 0]]); smile, open_ = (pose(**p)[0] for p in (dict(smile=0.5), dict(smile=0.5, jaw=0.72, lip_up=0.2)))
n0 = turn(smile)
for name, now in dict(oh=dict(round_o=1, jaw=0.5), oo=dict(pucker=1, jaw=0.24), ah=dict(smile=0.5, jaw=0.72, lip_up=0.2)).items():
    n1 = turn(pose(**now)[0]); flip = ((n0 * n1).sum(1) < -0.2 * np.linalg.norm(n0, axis=1) * np.linalg.norm(n1, axis=1)).mean()
    if flip > 0.14: bad.append("the lips fold over themselves in %s (%.0f%% of them)" % (name, flip * 100))
print("oh %.0f x %.0f, oo %.0f x %.0f, smile %.0f across" % (ow, oh, uw, uh, sw)); print("\n".join("PROBLEM " + b for b in bad) or "The face holds up."); sys.exit(bool(bad))
