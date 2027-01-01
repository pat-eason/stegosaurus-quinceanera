"""Is it the same character? Lays the clay over her drawings at the same size and angle and measures the difference.

python tools/likeness.py <name> <sketch.npz> <out.png> [view ...]
Make the npz with SKETCH=sketch.npz python art/<name>.py 1024. The views are in art/likeness.json, in pixels of a drawing 1900 wide:
  drawing, box [left, top, right, bottom], turn and tilt of the camera in degrees, eyes [[her left], [her right]] in the picture,
  size: pixels to a meter, or 0 to take it from eye, her eye's radius in the picture. skip: colors that don't count, such as feathers.
Each view prints how much of the two outlines overlaps. Below 0.93 it isn't her yet."""
import json, os, sys
import numpy as np, numba as nb
from PIL import Image
from scipy import ndimage as nd
HOME = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ART = os.environ.get("CONCEPT_ART", "/mnt/project-files/concept-art"); JAW = 0.18

@nb.njit(cache=True)
def draw(P, N, C, T, img, zb, who):
    H, W = zb.shape
    for t in range(len(T)):
        a, b, c = T[t]; x0, y0, z0 = P[a]; x1, y1, z1 = P[b]; x2, y2, z2 = P[c]; d = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(d) < 1e-9: continue
        for y in range(max(0, int(min(y0, y1, y2))), min(H - 1, int(max(y0, y1, y2)) + 1) + 1):
            for x in range(max(0, int(min(x0, x1, x2))), min(W - 1, int(max(x0, x1, x2)) + 1) + 1):
                u = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / d; v = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / d; w = 1 - u - v
                if u < -1e-4 or v < -1e-4 or w < -1e-4: continue
                z = w * z0 + u * z1 + v * z2
                if z <= zb[y, x]: continue
                zb[y, x] = z; who[y, x] = T[t][0]; n0 = w * N[a, 0] + u * N[b, 0] + v * N[c, 0]; n1 = w * N[a, 1] + u * N[b, 1] + v * N[c, 1]; n2 = w * N[a, 2] + u * N[b, 2] + v * N[c, 2]
                m = (n0 * n0 + n1 * n1 + n2 * n2) ** 0.5 + 1e-9; n0 /= m; n1 /= m; n2 /= m
                if n2 < 0: n0, n1, n2 = -n0, -n1, -n2
                light = 0.42 + 0.60 * max(0.0, -0.35 * n0 - 0.62 * n1 + 0.70 * n2)
                for k in range(3): img[y, x, k] = (w * C[a, k] + u * C[b, k] + v * C[c, k]) * light

def ball(c, r, tone, n=36):
    a, b = np.meshgrid(np.linspace(0, np.pi, n), np.linspace(0, 2 * np.pi, 2 * n), indexing="ij"); u = np.stack([np.sin(a) * np.cos(b), np.cos(a), np.sin(a) * np.sin(b)], -1).reshape(-1, 3); i = np.arange((n - 1) * 2 * n - 1); i = i[i % (2 * n) != 2 * n - 1]
    return c + u * r, u, np.concatenate([np.stack([i, i + 1, i + 2 * n], 1), np.stack([i + 1, i + 2 * n + 1, i + 2 * n], 1)]), np.tile(np.array(tone, float), (len(u), 1))

def clay(d, hold={}, pupil=0.42, gaze=None, hide=()):
    """Her shapes with a feeling on. Returns points, normals, triangles and colors."""
    v = d["v"].astype(float).copy(); n, t, c = d["n"].astype(float), d["t"], np.clip(d["c"], 0, None) ** 0.4545
    for k, much in hold.items():
        for key in ([k] if "m:" + k in d else [k + "_l", k + "_r"]):
            if "m:" + key in d: v += much * d["m:" + key]
    if "shy" in d: s = d["shy"][t[:, 0]]; t = t[~((s == 1) | ((s == 2) & (hold.get("jaw", 0) + hold.get("lip_up", 0) < 0.1)))]
    if hold.get("jaw"):
        a = float(d.get("swing", JAW)) * hold["jaw"] * d["k"]; p = v - d["pivot"]; co, si = np.cos(a), np.sin(a); v = np.stack([p[:, 0], p[:, 1] * co + p[:, 2] * si, p[:, 2] * co - p[:, 1] * si], 1) + d["pivot"]
    if hold:
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v)
        for k in range(3): np.add.at(n, t[:, k], f)
    V, N, T, C = [v], [n], [t], [c]; o = len(v)
    for e in d["eyes"]:
        way = np.array([0, 0, -1.0]) if gaze is None else gaze; way = way / np.linalg.norm(way); r = float(d["eye_size"])
        for b in (ball(e, r, (0.97, 0.97, 0.95)), ball(e + way * r * 0.66, r * pupil * 1.1, (0.03, 0.03, 0.03), 20)): V.append(b[0]); N.append(b[1]); T.append(b[2] + o); C.append(b[3]); o += len(b[0])
    return np.concatenate(V), np.concatenate(N), np.concatenate(T).astype(np.int64), np.concatenate(C)

def camera(turn, tilt):
    a, p = np.radians(turn), np.radians(tilt); right = np.array([-np.cos(a), 0, np.sin(a)]); near = np.array([-np.sin(a), 0, -np.cos(a)]); up = np.array([0, 1.0, 0])
    return np.stack([right, -(up * np.cos(p) - near * np.sin(p)), near * np.cos(p) + up * np.sin(p)])

def render(m, R, size, middle, at, box, zoom=1.0):
    """middle lands on at, in the drawing's pixels."""
    V, N, T, C = m; W, H = int((box[2] - box[0]) * zoom), int((box[3] - box[1]) * zoom); P = (V - middle) @ R.T * size; P[:, 0] = (P[:, 0] + at[0] - box[0]) * zoom; P[:, 1] = (P[:, 1] + at[1] - box[1]) * zoom
    img = np.full((H, W, 3), (0.945, 0.91, 0.87)); zb = np.full((H, W), -1e9); who = np.full((H, W), -1, np.int64); draw(P, N @ R.T, C, T, img, zb, who); return (np.clip(img, 0, 1) * 255).astype(np.uint8), who

def drawn(im, skip=()):
    """Where she is in her drawing: everything that isn't paper, without the floor's shadow or whatever to skip."""
    a = np.asarray(im).astype(float); hsv = np.asarray(im.convert("HSV")).astype(float); paper = np.median(np.concatenate([a[:6].reshape(-1, 3), a[:, :4].reshape(-1, 3)]), 0)
    m = (np.abs(a - paper).sum(2) > 42); m = nd.binary_fill_holes(nd.binary_opening(m, iterations=2))
    for low, high, full in skip: m &= ~((hsv[..., 0] * 360 / 255 >= low) & (hsv[..., 0] * 360 / 255 <= high) & (hsv[..., 1] > full))
    m = nd.binary_opening(m, iterations=3); lab, n = nd.label(m)
    return nd.binary_fill_holes(lab == 1 + np.argmax(nd.sum(m, lab, range(1, n + 1)))) if n else m

def edge(m, w=2): return m ^ nd.binary_erosion(m, iterations=w)

if __name__ == "__main__":
    name, npz, out, *only = sys.argv[1:]; d = dict(np.load(npz)); views = json.load(open(os.environ.get("LIKENESS") or os.path.join(HOME, "art", "likeness.json")))[name]; rows, bad = [], []
    for key, w in views.items():
        if only and key not in only: continue
        im = Image.open(os.path.join(ART, w["drawing"])).convert("RGB"); im = im.resize((1900, round(im.height * 1900 / im.width)), 3).crop(w["box"]); art = np.asarray(im)
        size = w.get("size") or w["eye"] / float(d["eye_size"]); middle = d["eyes"].mean(0); at = np.mean(w["eyes"], 0); z = 460 / art.shape[0]; keep = np.ones(len(d["v"]), bool)
        R = camera(w["turn"], w["tilt"]); m = clay(d, w.get("hold", {})); img, who = render(m, R, size, middle, at, w["box"], 1.0)
        mask = who >= 0; feather = np.zeros_like(mask)
        if w.get("skip"):
            hsv = np.asarray(Image.fromarray((np.clip(m[3], 0, 1) * 255).astype(np.uint8)[None]).convert("HSV"))[0].astype(float); h = hsv[:, 0] * 360 / 255; f = np.zeros(len(h), bool)
            for low, high, full in w["skip"]: f |= (h >= low) & (h <= high) & (hsv[:, 1] > full)
            plain = (m[0], m[1], m[2][~f[m[2][:, 0]]], m[3]); mask = render(plain, R, size, middle, at, w["box"])[1] >= 0
        a = drawn(im, w.get("skip", ())); low = int(w.get("until", w["box"][3]) - w["box"][1]); a[low:] = mask[low:] = False
        over = (a & mask).sum() / max((a | mask).sum(), 1); print("%-8s %.3f%s" % (key, over, "" if over >= 0.93 else "  not her yet")); bad += [key] if over < 0.93 else []
        lay = (art * 0.45 + 255 * 0.55).astype(np.uint8); lay[edge(a)] = (20, 20, 20); lay[edge(mask)] = (230, 30, 40)
        for s in (-1, 1):
            e = (d["eyes"][0 if s < 0 else 1] - middle) @ R.T * size + [*at, 0]; yy, xx = np.ogrid[:art.shape[0], :art.shape[1]]; r = np.hypot(xx - e[0] + w["box"][0], yy - e[1] + w["box"][1]); lay[np.abs(r - size * float(d["eye_size"])) < 1] = (230, 30, 40)
        row = [Image.fromarray(k) for k in (art, img, lay)]; rows.append([k.resize((round(k.width * z), 460), 3) for k in row])
    W = max(sum(k.width for k in r) for r in rows); o = Image.new("RGB", (W, 460 * len(rows)), "white")
    for y, r in enumerate(rows):
        x = 0
        for k in r: o.paste(k, (x, y * 460)); x += k.width
    o.save(out)
