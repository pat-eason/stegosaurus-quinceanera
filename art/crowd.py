"""The background crowd: six light dinosaurs with the family's round heads,
full muzzles, toes and stuffed clothes. Plain shapes, colored in crowd.gdshader.
python art/crowd.py   writes models/crowd/crowd.glb and wool.png
Each vertex color holds: how much cream, how open to the light, how much blush."""
import json, os, struct
from concurrent.futures import ProcessPoolExecutor
from kit import *

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = HERE + "/../models/crowd/"
def A(*v): return np.array(v, F)
# neck: from the chest up. head: its size. Muzzle: middle and radii, in heads. These match CrowdPuppet.SHAPES.
SHAPES = dict(
    longneck=dict(neck=[(0, .66, .02), (0, .84, .03), (0, 1.02, -.02)], wide=1.00, head=.128, snout=((0, -.10, -.80), (.66, .46, .66)), thick=.070),
    horned=dict(neck=[(0, .62, .0), (0, .70, -.03)], wide=1.14, head=.172, snout=((0, -.12, -.78), (.66, .46, .58)), thick=.085),
    duckbill=dict(neck=[(0, .66, .01), (0, .80, -.03)], wide=.97, head=.146, snout=((0, -.14, -.86), (.84, .36, .68)), thick=.072),
    rex=dict(neck=[(0, .66, .0), (0, .77, -.04)], wide=1.06, head=.182, snout=((0, -.10, -.84), (.74, .52, .68)), thick=.090),
    plated=dict(neck=[(0, .60, -.02), (0, .68, -.07)], wide=1.14, head=.158, snout=((0, -.10, -.80), (.64, .46, .62)), thick=.085),
    raptor=dict(neck=[(0, .62, .01), (0, .76, -.02)], wide=.88, head=.144, snout=((0, -.10, -.88), (.52, .42, .76)), thick=.062))
CUTS = ((.180, .184, .190, .150), (.190, .212, .206, .150), (.160, .150, .215, .262), (.184, .204, .226, .190))  # Shoulders, middle, hips and hem of each outfit.


def head_of(s):
    c, r = s["snout"]; c, r = A(*c), A(*r)
    def form(Q):  # In heads, from the top of the neck.
        P = Q * A(0, 1, 1) + np.abs(Q) * A(1, 0, 0)
        d = smin(ball((0, .46, .06), (1.0, .94, .94))(P), ball(c, r)(P), .34)
        d = smin(d, ball((.56, -.08, -.46), (.42, .38, .40))(P), .26)          # Cheeks.
        d = smin(d, ball(c + A(0, -.26, .16), r * A(.86, .70, .84))(P), .16)    # Chin.
        eye = P - A(.43, .47, -.86); d = smin(d, np.linalg.norm(eye, axis=1) - .43, .16)
        d = smax(d, .395 - np.linalg.norm(eye - A(0, 0, -.12), axis=1), .05)     # Sockets.
        nose = P - (c + A(.20, r[1] * .58, -r[2] * .80)); return smax(d, .055 - np.linalg.norm(nose, axis=1), .05)
    lips = lambda Q: Q[:, 1] - (c[1] - .17 + .62 * np.minimum(np.abs(Q[:, 0]), .75) ** 2)  # A smile, seen from the front.
    return form, lips, c, r


def one(job):
    name, part = job; s = SHAPES[name]; at, k = A(*s["neck"][-1]), s["head"]; form, lips, c, r = head_of(s); paint = None
    if part in ("head", "jaw"):
        H = lambda P: form((P - at) / k) * k; L = lambda P: lips((P - at) / k) * k; hinge = at[2] - .42 * k
        mouth = lambda P: smax(smax(np.abs(L(P)) - .020 * k, (P[:, 2] - hinge), .02 * k), 0 * P[:, 0] - 9, .01)
        below = lambda P: np.maximum(L(P), P[:, 2] - hinge)
        f = (lambda P: smax(H(P), -below(P), .05 * k)) if part == "head" else (lambda P: smax(H(P) + .010 * k, below(P) + .012 * k, .07 * k))
        low, high = at + k * A(-1.25, -1.15, -1.85), at + k * A(1.25, 1.55, 1.2); count, vox = (1040, k * .030) if part == "head" else (230, k * .030)
        if part == "jaw": low, high = at + k * A(-.95, -1.1, -1.8), at + k * A(.95, .45, -.35)
        def paint(P, N):
            Q = (P - at) / k; cream = np.clip(1.1 - np.linalg.norm((Q - c - A(0, -.06, .05)) / (r * A(1.02, 1.0, 1.02)), axis=1), 0, .2) / .2
            side = np.abs(Q) * A(1, 0, 0) + Q * A(0, 1, 1); return np.maximum(cream * .55, Q[:, 1] < -.42), np.exp(-(np.linalg.norm(side - A(.74, .00, -.74), axis=1) / .30) ** 4)
    elif part.startswith("body"):
        o = int(part[-1]); cut = CUTS[o]; W = s["wide"]; neck = [A(*q) for q in s["neck"]]; t = s["thick"]
        trunk = [(*(at + A(0, .02, .02)), t * .95)] + [(*q, t * 1.02) for q in neck[-2::-1]]; cord = Chain([(q[0], q[1], q[2], q[3]) for q in trunk] + [(0, .48, .0, t * 1.35), (0, .40, .0, t * 1.2)], many=60)
        def f(P):
            y = P[:, 1]; a = np.arctan2(P[:, 0], -P[:, 2]); g = lambda v: np.interp(y, (.06, .09, .16, .24, .34, .44, .52, .575, .61), v)
            R = g((cut[3] * .93, cut[3] * 1.0, cut[2] * (1.07 if o == 2 else .97), cut[2] * (.88 if o == 2 else 1.0), cut[1], cut[1] * .5 + cut[0] * .5, cut[0] * .86, cut[0] * .58, cut[0] * .22))
            if o == 2: R = R * (1 + .050 * np.clip((.33 - y) / .22, 0, 1) * np.cos(a * 11)) + .014 * np.exp(-((y - .105) / .02) ** 2)
            if o == 3: R = R * (1 + .022 * np.clip((.30 - y) / .2, 0, 1) * np.cos(a * 9))
            top, hem = ((.56, .21), (.56, .21), (.56, .07), (.52, .36))[o]; R = R + .010 * np.clip((y - hem) / .012, -.1, 1) * np.clip((top - y) / .012, 0, 1)
            deep = .90; rr = np.hypot(P[:, 0] / W, P[:, 2] / deep); d = smax((rr - R) * .82, .075 - y if o != 2 else .068 - y, .03); d = smax(d, y - .60, .02)
            return smin(d, cord(P), .05)
        low, high, count, vox = A(-.34 * W - .02, .04, -.34), A(.34 * W + .02, at[1] + .09, .34), (880 if o == 2 else 700), .010
        def paint(P, N): a = np.arctan2(P[:, 0], -P[:, 2]); return np.clip((.62 - np.abs(a)) / .10, 0, 1), 0 * a
    elif part == "arm":
        short = .74 if name == "rex" else 1.0; a, b = A(.158 * s["wide"], .525, -.02), A(.226 * s["wide"], .525 - .118 * short, -.045); h = b + (b - a) * .62
        arm = Chain([(*a, .056), (*b, .050), (*h, .046)], many=40); palm = ball(h + A(0, -.010, -.004), (.056, .055, .054)); thumb = ball(h + A(-.034, .008, -.036), (.022, .026, .022)); f = lambda P: smin(smin(arm(P), palm(P), .03), thumb(P), .012)
        low, high, count, vox = np.minimum(a, h) - .08, np.maximum(a, h) + .08, 210, .007
    elif part == "sleeve":
        a = A(.158 * s["wide"], .515, -.022); f = lambda P: ball(a, (.078, .062, .074))(P) * (1 + 0 * P[:, 0]); low, high, count, vox = a - .1, a + .1, 110, .008
    elif part == "foot":
        x = .098 * s["wide"]; leg = Chain([(x, .15, -.005, .070), (x, .06, -.015, .070)], many=20); shoe = ball((x, .042, -.050), (.078, .056, .112)); f = lambda P: smax(smin(leg(P), shoe(P), .03), .002 - P[:, 1], .012); low, high, count, vox = A(x - .1, -.01, -.18), A(x + .1, .24, .09), 190, .007
    elif part == "nails":
        x = .098 * s["wide"]; f = lambda P: np.min([ball((x + .038 * i, .026, -.146 + .012 * abs(i)), (.0200, .0210, .0230))(P) for i in (-1, 0, 1)], 0); low, high, count, vox = A(x - .08, -.01, -.19), A(x + .08, .07, -.09), 96, .005
    elif part == "tail":
        line = Chain([(0, .20, .08, .110), (0, .14, .22, .072), (0, .13, .33, .045), (0, .17, .41, .020)], many=50); f = line; low, high, count, vox = A(-.13, .0, -.05), A(.13, .33, .45), 150, .009
        def paint(P, N): return np.clip(-N[:, 1] * 3 - 1.4, 0, 1), 0 * P[:, 0]
    elif part == "lid":  # A soft hood over the right eye. The left one is its mirror.
        e = at + k * A(.43, .47, -.90); R = k * .435; f = lambda P: smax(np.linalg.norm(P - e, axis=1) - R, -((P - e) @ unit(A(.14, .93, .26))) + .07 * k, .05 * k); low, high, count, vox = e - R * 1.1, e + R * 1.1, 120, k * .035
    elif part == "frill":
        q = at + k * A(0, .62, .46); n = unit(A(0, .30, -1)); x, y, _ = (v[0] for v in frame(n[None]))
        def f(P): V = P - q; u, v, w = V @ x, V @ y, V @ n; a = np.arctan2(u, v); rr = np.hypot(u, v); R = k * (1.66 + .17 * np.abs(np.cos(a * 4.5)) ** .7); return smax((rr - R) * .9, np.abs(w + .22 * k * (rr / R / k * k) ** 2) - .030, .026)
        low, high, count, vox = q - k * 2.0, q + k * 2.0, 420, .009
        def paint(P, N): V = P - q; u, v = V @ x, V @ y; return np.clip((np.hypot(u, v) / k - 1.34) / .05, 0, 1), 0 * u
    v, n, t = sculpt(f, low, high, vox, count); cream, blush = paint(v, n) if paint else (0 * v[:, 0], 0 * v[:, 0])
    return name, part, v, n, t, np.stack([cream * 1.0, 1 + 0 * cream, blush], 1)


def light(parts):
    """Darkens creases, with everything that touches in place."""
    for o in range(4):
        on = [p for p in parts if not p[1].startswith("body") or p[1] == "body%d" % o]; V, T, k = [], [], 0
        for _, part, v, n, t, c in on:
            for m in (1, -1) if part in ("arm", "sleeve", "foot", "nails", "lid") else (1,): V.append(v * A(m, 1, 1)); T.append((t if m > 0 else t[:, ::-1]) + k); k += len(v)
        V, T = np.concatenate(V), np.concatenate(T)
        for p in on:
            if p[1] == "body%d" % o or o == 0: p[5][:, 1] = shade(p[2], p[3], V, T, rays=64, far=.16)


def write(path, parts):
    blob, views, accs, meshes = bytearray(), [], [], []
    def put(a, kind, code, target):
        a = np.ascontiguousarray(a); blob.extend(b"\0" * (-len(blob) % 4)); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=a.nbytes, target=target)); blob.extend(a.tobytes())
        acc = dict(bufferView=len(views) - 1, componentType=code, count=len(a), type=kind)
        if kind == "VEC3": acc.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        accs.append(acc); return len(accs) - 1
    for name, part, v, n, t, c in parts:
        col = np.concatenate([np.clip(c, 0, 1), np.ones((len(c), 1))], 1).astype("f4")
        meshes.append(dict(name=name + "_" + part, primitives=[dict(attributes=dict(POSITION=put(v.astype("f4"), "VEC3", 5126, 34962), NORMAL=put(n.astype("f4"), "VEC3", 5126, 34962), COLOR_0=put(col, "VEC4", 5126, 34962)), indices=put(t.reshape(-1).astype("u4"), "SCALAR", 5125, 34963))]))
    nodes = [dict(name=m["name"], mesh=i) for i, m in enumerate(meshes)]; text = json.dumps(dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes, accessors=accs, bufferViews=views, buffers=[dict(byteLength=len(blob))]), separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4); blob.extend(b"\0" * (-len(blob) % 4))
    with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


if __name__ == "__main__":
    jobs = [(n, p) for n in SHAPES for p in ["head", "jaw", "body0", "body1", "body2", "body3", "arm", "sleeve", "foot", "nails", "tail", "lid"] + (["frill"] if n == "horned" else [])]
    with ProcessPoolExecutor(4) as pool: parts = list(pool.map(one, jobs))
    for n in SHAPES: light([p for p in parts if p[0] == n])
    write(OUT + "crowd.glb", parts)
    for n in SHAPES: print(n, {p[1]: len(p[4]) for p in parts if p[0] == n})
    # The family's scanned wool, gray, and wrapped so that it repeats.
    im = np.asarray(Image.open(HERE + "/swatches/felt.jpg").convert("L").resize((1024, 1024), Image.LANCZOS)).astype(float); from scipy.ndimage import gaussian_filter
    im = im / gaussian_filter(im, 60, mode="wrap"); m = 128; w = np.linspace(0, 1, m)
    a = im[:896, :896].copy(); a[:m] = a[:m] * w[:, None] + im[896:, :896] * (1 - w[:, None]); b = im[:896, 896:] .copy(); b[:m] = b[:m] * w[:, None] + im[896:, 896:] * (1 - w[:, None]); a[:, :m] = a[:, :m] * w + b * (1 - w)
    a = (a - a.mean()) / a.std(); Image.fromarray(np.clip(128 + a * 44, 0, 255).astype("u1")).resize((512, 512), Image.LANCZOS).save(OUT + "wool.png")
