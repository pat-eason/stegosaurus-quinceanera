"""Cuts gowns from real gathered cloth: every ruffle starts as ribbon-candy
folds on a hidden hoop, hangs in Blender's cloth simulation, and is then hemmed,
beaded and hung on a ring of bones so that it can swing.
Fullness, weights and layers follow the project's dress research."""
import subprocess, tempfile
from workshop import *
from scipy.special import j0
from scipy.optimize import brentq

smooth = lambda x, a, b: (lambda k: k * k * (3 - 2 * k))(np.clip((x - a) / (b - a), 0, 1))


def candy(fullness, folds, per, jitter, seed):
    """Folds that tuck under themselves. Returns steps along and out, in shares of the whole, and how much cloth has run by."""
    luck = np.random.default_rng(seed); w = 1 + luck.uniform(-jitter, jitter, folds); w /= w.sum(); top = brentq(lambda x: j0(x) - 1 / fullness, 0, 2.40)
    s = (np.arange(per) + 0.5) / per; X, Y, S = [0.0], [0.0], [0.0]
    for q in w:
        # Stiffer net alternates broad rolled folds with shallower ripples.
        angle = top * (luck.uniform(.74, 1.09) if fullness > 2 else luck.uniform(.90, 1.06))
        a = angle * np.sin(2*np.pi*s); d = fullness * q / per; x = np.cumsum(np.cos(a)) * d; x *= q / x[-1]
        X += list(X[-1] + x); Y += list(Y[-1] + np.cumsum(np.sin(a)) * d); S += list(S[-1] + d * np.arange(1, per + 1))
    return np.array(X), np.array(Y), np.array(S)


HANG = r'''
import bpy, sys, numpy as np
d = np.load(sys.argv[1]); G, H = d["G"], d["H"]; Z = 2.5; rows, cols = G.shape[:2]; frames = int(d["frames"])
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def mesh(name, g):
    r, c = g.shape[:2]; me = bpy.data.meshes.new(name); v = (g[..., [0, 2, 1]] * Z).reshape(-1, 3); f = [(j * c + i, j * c + i + 1, (j + 1) * c + i + 1, (j + 1) * c + i) for j in range(r - 1) for i in range(c - 1)]
    me.from_pydata(v.tolist(), [], f); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
hoop = mesh("hoop", H); hoop.modifiers.new("hit", "COLLISION"); hoop.collision.thickness_outer = 0.01; hoop.collision.cloth_friction = 12
o = mesh("cloth", G); pin = o.vertex_groups.new(name="pin"); pin.add(list(range(cols)), 1.0, "REPLACE"); pin.add(list(range(cols, 2 * cols)), 0.5, "REPLACE")
stiff = o.vertex_groups.new(name="stiff"); stiff.add(list(range(cols * (rows - 3), cols * rows)), 1.0, "REPLACE")
m = o.modifiers.new("Cloth", "CLOTH"); s = m.settings; s.vertex_group_mass = "pin"; s.mass = float(d["mass"]); s.quality = 6; s.air_damping = 1
s.tension_stiffness = s.compression_stiffness = 15; s.shear_stiffness = 5; s.bending_stiffness = float(d["bend"]); s.vertex_group_bending = "stiff"; s.bending_stiffness_max = float(d["bend"]) * 4
c = m.collision_settings; c.use_collision = True; c.distance_min = 0.006; c.use_self_collision = True; c.self_distance_min = 0.005
m.point_cache.frame_end = frames; sc.frame_end = frames
for f in range(1, frames + 1): sc.frame_set(f)
e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); a = np.empty(rows * cols * 3); e.data.vertices.foreach_get("co", a)
np.save(sys.argv[2], a.reshape(rows, cols, 3)[..., [0, 2, 1]] / Z)
'''


def hang(jobs, at_once=1):
    """Simulates many ruffles side by side. jobs: name to dict(G, H, mass, bend, frames)."""
    folder = tempfile.mkdtemp(); code = os.path.join(folder, "hang.py"); open(code, "w").write(HANG); out, left, live = {}, list(jobs), {}
    while left or live:
        while left and len(live) < at_once:
            n = left.pop(0); np.savez("%s/%s.npz" % (folder, n), **jobs[n]); live[n] = subprocess.Popen([sys.executable, code, "%s/%s.npz" % (folder, n), "%s/%s.npy" % (folder, n)], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        for n, p in list(live.items()):
            if p.poll() is None: continue
            del live[n]; path = "%s/%s.npy" % (folder, n)
            if p.returncode or not os.path.exists(path): print("  could not hang", n, p.stderr.read()[-400:]); out[n] = jobs[n]["G"]; continue
            P = np.load(path); G = jobs[n]["G"]; far = np.linalg.norm(P - G, axis=2); print("  hung", n, "moved %.3f, at most %.3f" % (far.mean(), far.max()), flush=True); out[n] = P if np.isfinite(P).all() and far.max() < 0.6 else G
        time.sleep(0.05)
    return out


class Atelier:
    """One gown. waist(t) and hem(t) run from -1 at one front edge over her tail to 1 at the other."""
    KINDS = ("gauze", "net", "sheer", "ribbon", "fleece", "sequin")

    def __init__(self, girl, body, waist, hem, columns=11, parent=lambda t: "hips"):
        self.girl, self.body = girl, body; self.out = {k: [] for k in self.KINDS}; self.luck = np.random.default_rng(12); self.bones = list(girl.bones); self.began = time.time()
        self.t = np.linspace(-1, 1, 401); self.W, self.H = waist(self.t), hem(self.t); self.columns = np.linspace(-1, 1, columns); self.up_, self.low_ = [], []
        for i, t in enumerate(self.columns):
            self.up_.append(len(self.bones)); self.bones.append(["skirt_a%d" % i, girl.id(parent(t)), self.D(np.array([t]), 0.04)[0]])
            self.low_.append(len(self.bones)); self.bones.append(["skirt_b%d" % i, self.up_[-1], self.D(np.array([t]), 0.52)[0]])
        self.tip = [self.D(np.array([t]), 1.0)[0] for t in self.columns]

    def D(self, t, v, off=0.0):
        """The hidden hoop: t round her, v from waist to hem."""
        g = lambda a: np.stack([np.interp(t, self.t, a[:, k]) for k in range(3)], -1); W, H = g(self.W), g(self.H); v = np.broadcast_to(np.asarray(v, F), np.shape(t))[..., None]; o = np.maximum(v, 0) ** .86; f = np.maximum(v, 0) ** 1.05
        P = W + (H - W) * np.concatenate([o, f, o], -1)
        # Pull the front gathers back behind the shoulder flower.
        edge = smooth(np.abs(t), .68, .89)
        P[...,2] += .107*edge*np.sin(np.pi*v[...,0])
        P[...,0] += .028*np.sign(t)*edge*np.sin(np.pi*v[...,0])
        return P if np.isscalar(off) and off == 0 else P + self.N(t, v[..., 0]) * np.broadcast_to(off, np.shape(t))[..., None]
    def N(self, t, v):
        e = 0.004; v = np.clip(v, 0.03, 1.2); a = self.D(np.clip(t + e, -1, 1), v) - self.D(np.clip(t - e, -1, 1), v); b = self.D(t, v + e) - self.D(t, v - e); n = unit(np.cross(a, b)); return -n  # Follow the turn under each shoulder, including the return.
    def around(self, v):
        P = self.D(self.t, v); return np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])

    def weigh(self, P, t, v):
        """Blends the two nearest columns, and from her waist to the upper and the lower joint."""
        t, v = np.ravel(t), np.ravel(v); x = (np.clip(t, -1, 1) + 1) / 2 * (len(self.columns) - 1); i = np.clip(x.astype(int), 0, len(self.columns) - 2); f = x - i; f = f * f * (3 - 2 * f)
        a, b = smooth(v, 0.0, 0.30), smooth(v, 0.34, 0.86); J, W = self.girl.weigh(self.body, P.reshape(-1, 3)); up_, low = np.array(self.up_), np.array(self.low_)
        ids = np.stack([J[:, 0], up_[i], up_[i + 1], low[i], low[i + 1]], 1); w = np.stack([1 - a, a * (1 - b) * (1 - f), a * (1 - b) * f, a * b * (1 - f), a * b * f], 1)
        k = np.argsort(-w, 1)[:, :4]; w = np.take_along_axis(w, k, 1); j = np.take_along_axis(ids, k, 1); w /= w.sum(1, keepdims=True); j[w == 0] = 0; return j.astype(np.uint16), w.astype(np.float32)

    # ------------------------------------------------ pieces of mesh
    def add(self, kind, v, n, t, color, uv=None, k=0.0, j=None, w=None):
        m = len(v); color = np.broadcast_to(np.asarray(color, F), (m, 3)); self.out[kind].append(dict(v=v, n=n, t=t, uv=np.zeros((m, 2)) if uv is None else uv, c=np.concatenate([color, np.ones((m, 1))], 1), uv2=np.stack([np.broadcast_to(k, m), np.ones(m)], 1).astype(F), j=j, w=w))
    @staticmethod
    def quads(r, c, closed=False):
        i, j = np.meshgrid(np.arange(r - 1), np.arange(c if closed else c - 1), indexing="ij"); i, j = i.ravel(), j.ravel(); k = (j + 1) % c; a, b, d, e = i * c + j, i * c + k, (i + 1) * c + j, (i + 1) * c + k; return np.concatenate([np.stack([a, d, b], 1), np.stack([b, d, e], 1)])
    def sheet(self, kind, G, color, away, uv=None, k=0.0, j=None, w=None):
        r, c = G.shape[:2]; v = G.reshape(-1, 3); t = self.quads(r, c); n = mesh_normals(v, t)
        if ((v - away) * n).sum() < 0: t, n = t[:, ::-1], -n
        if uv is None: uv = np.stack([np.concatenate([np.zeros((r, 1)), np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2), 1)], 1), np.concatenate([np.zeros((1, c)), np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2), 0)], 0)], -1).reshape(-1, 2)
        color = np.asarray(color, F); self.add(kind, v, n, t, color.reshape(-1, 3) if color.ndim > 1 else color, uv, k, j, w); return n.reshape(r, c, 3)
    def tube(self, kind, line, girth, color, around=7, flat=1.0, n=None, j=None, w=None):
        tan = unit(np.gradient(line, axis=0)); n = frame(tan)[1] if n is None else unit(n - tan * (n * tan).sum(1, keepdims=True)); x = np.cross(tan, n); a = np.linspace(0, 2 * np.pi, around, endpoint=False); d = x[:, None] * np.cos(a)[None, :, None] + n[:, None] * np.sin(a)[None, :, None] * flat
        m = len(line); v = (line[:, None] + d * np.broadcast_to(girth, m)[:, None, None]).reshape(-1, 3); t = self.quads(m, around, True); o = unit(d).reshape(-1, 3); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        if (f * o[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); uv = np.stack([np.repeat(run, around), np.tile(a * np.mean(girth), m)], 1)
        color = np.asarray(color, F); self.add(kind, v, o, t, np.repeat(color, around, 0) if color.ndim > 1 else color, uv, 0.0, np.repeat(j, around, 0), np.repeat(w, around, 0))
    def puff(self, kind, at, radii, color, basis, j, w, seg=10, k=0.0):
        """A squashed ball."""
        u, a = np.meshgrid(np.linspace(0, np.pi, seg // 2 + 2), np.linspace(0, 2 * np.pi, seg, endpoint=False), indexing="ij"); d = np.stack([np.sin(u) * np.cos(a), np.sin(u) * np.sin(a), np.cos(u)], -1).reshape(-1, 3); r = np.broadcast_to(np.asarray(radii, F), 3)
        v, n, t = d * r @ basis.T + at, unit(d / r) @ basis.T, self.quads(seg // 2 + 2, seg, True); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        if (f * n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        self.add(kind, v, n, t, color, d[:, :2] * r[:2], k, np.tile(j, (len(v), 1)), np.tile(w, (len(v), 1)))
    def sequin(self, at, n, r, color, j, w, seg=10):
        """A cupped gold disc with a hole, tipped its own way, and a bead to hold it."""
        n = unit(n + self.luck.normal(0, 0.15, 3)); x, y, z = (k[0] for k in frame(n[None])); a = np.linspace(0, 2 * np.pi, seg, endpoint=False); rim = x * np.cos(a)[:, None] + y * np.sin(a)[:, None]; G = np.stack([at + rim * r * q + z * r * h for q, h in ((0.16, 0.10), (0.62, 0.06), (1.0, 0.24))]); v = G.reshape(-1, 3); t = self.quads(3, seg, True)
        N = unit(np.concatenate([z + rim * 0.0, z - rim * 0.10, z - rim * 0.35])); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
        if (f * N[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        self.add("sequin", v, N, t, color * self.luck.uniform(0.85, 1.12), None, 0.0, np.tile(j, (len(v), 1)), np.tile(w, (len(v), 1)))
    def bead(self, at, r, color, j, w, seg=6, k=0.0): self.puff("sequin", at, r, color, np.eye(3), j, w, seg, k)
    def flower(self, at, n, r, color, gold, j, w, petals=6, seg=10):
        """Padded felt petals, fixed only in the middle, round a gold bead."""
        x, y, z = (k[0] for k in frame(unit(n)[None])); spin = self.luck.uniform(0, 6)
        for i in range(petals):
            a = spin + 2 * np.pi * i / petals + self.luck.normal(0, 0.05); d = unit(x * np.cos(a) + y * np.sin(a) + z * self.luck.uniform(0.08, 0.26)); s = unit(np.cross(z, d)); B = np.stack([d, s, np.cross(d, s)], 1)
            self.puff("fleece", at + d * r * 0.60 + z * r * 0.16, (r * 0.44, r * 0.33, r * 0.17), color * self.luck.uniform(0.93, 1.06), B, j, w, seg)
        for q in range(7): a = q * 2 * np.pi / 7; self.bead(at + (x * np.cos(a) + y * np.sin(a)) * r * 0.20 + z * r * 0.27, r * 0.060, gold, j, w, 5)
        self.puff("sequin", at + z * r * 0.28, (r * 0.17, r * 0.17, r * 0.15), gold, np.stack([x, y, z], 1), j, w, 10)

    # ------------------------------------------------ ruffles
    def ruffle(self, name, v0, v1, fullness, folds, off, rows=13, per=18, jitter=0.25, seed=1, scallops=None, flare=1.0, ends=0.0):
        """Plans a ruffle between two heights. scallops: how many, and how deep."""
        X, Y, S = candy(fullness, folds, per, jitter, seed); run = self.around((v0 + v1) / 2); t = np.interp(ends + X * (1 - 2 * ends), run / run[-1], self.t); m = len(X); G, V = [], []
        cut = np.zeros(m)
        if scallops:
            # Each lobe is cut on the bias between two inward folds.
            # Use fabric distance around the turn so the high points stay
            # sharp and the bottoms round after the cloth is gathered.
            phase = np.arange(m)*scallops[0]/(m-1)
            u = phase % 1
            cut = scallops[1]*(1-np.sqrt(4*u*(1-u)))
        for k in np.linspace(0, 1, rows):
            v = v0 + (v1 - cut - v0) * k; long = np.interp(v, np.linspace(0, 1.1, 23), [self.around(q)[-1] for q in np.linspace(0, 1.1, 23)]); deep = 0.30 + 0.70 * smooth(k, 0, 0.75) * flare
            tuck = smooth(np.abs(t), 0.73, .93)  # Both front edges turn under.
            G.append(self.D(t, v) + self.N(t, v) * (((off * smooth(k, -.06, .75) + 0.004) + (Y - Y.min() * 0.5) * long * deep) * (1 - tuck) + 0.003 * tuck)[:, None]); V.append(v + 0 * X)
        G = np.stack(G)
        if name.startswith("net"):
            # A gathered cut edge is free to twist and fan. Offset entire
            # folds together so adjacent threads never reverse direction.
            k = np.linspace(0,1,rows)[:,None]
            phase = seed*1.73 + X*2*np.pi
            sway = .024*np.sin(13*phase+k*1.6) + .012*np.sin(6*phase-k)
            fall = .011*np.sin(11*phase+k*2) + .008*np.cos(24*phase-k)
            tangent = unit(self.D(np.clip(t+.005,-1,1),v1)-self.D(np.clip(t-.005,-1,1),v1))
            G += tangent[None]*(sway*k**1.6)[...,None]
            G[...,1] += fall*k
        G[..., 1] = np.maximum(G[..., 1], 0.007); q = np.linspace(-1, 1, 90); bend = smooth(np.abs(q), 0.73, .93)[:, None]; H = np.stack([self.D(q, v) + self.N(q, np.full(90, v)) * ((off * smooth((v - v0) / (v1 - v0), -.06, .75)) * (1 - bend) - 0.010 ) for v in np.linspace(max(v0 - 0.03, 0.02), min(v1 + 0.05, 1.04), 16)])
        return dict(G=G, H=H, t=np.tile(t, (rows, 1)), v=np.stack(V), S=S * run[-1], out=Y - Y.min())
    def hem(self, P, N, j, w, felt, gold, small=False):
        """Couch the cord on the cut edge. Backstitch cupped sequins
        on the row above it at uniform spacing in cloth arc length."""
        rows, m = P.shape[:2]
        J, W = j.reshape(rows,m,4), w.reshape(rows,m,4)
        edge = P[-1]
        far = np.r_[0, np.cumsum(np.linalg.norm(np.diff(edge,axis=0),axis=1))]
        def interpolate(points, at):
            return np.column_stack([np.interp(at, far, col) for col in points.T])

        cord = .0046 if small else .0073
        at = np.linspace(0,far[-1],int(far[-1]/.0055)+2)
        line, n = interpolate(edge,at), unit(interpolate(N[-1],at))
        i = np.clip(np.searchsorted(far,at),0,m-1)
        stitches = .5-.5*np.cos(2*np.pi*at/.019)
        self.tube("fleece", line, cord*(.86+.30*stitches),
                  felt*(.91+.19*stitches[:,None]), 6, .92, n, J[-1,i], W[-1,i])

        radius = .0074 if small else .0101
        at = np.arange(radius, far[-1]-.6*radius, radius*1.60)
        i = np.searchsorted(far,at)
        n = unit(interpolate(N[-1],at))
        up = unit(interpolate(P[-3]-edge,at))
        # The leading edge laps over its neighbour, with a small wobble
        # where the cord bends. The centre hole stays above the seam.
        centers = interpolate(edge,at) + up*(radius+.52*cord) + n*.004
        tilt = unit(n + .27*unit(np.gradient(centers,axis=0)))
        for k,col in enumerate(i):
            self.sequin(centers[k], tilt[k], radius, gold, J[-1,col], W[-1,col], 9)
            if small and k%3==0:
                self.bead(centers[k]+n[k]*.003, .0027, gold, J[-1,col], W[-1,col], 5)

    # ------------------------------------------------ ribbon
    def bow(self, at, n, up, size, color, j, w, tails=1., rows=9, drape=None):
        """Turn a satin strip through an open loop at each end. The cross
        section flattens only where it is tucked into the gathered knot."""
        n = unit(n)
        up = unit(up-n*(up@n))
        x = np.cross(up,n)

        def ribbon(grid, run, width):
            r, m = grid.shape[:2]
            uv = np.stack(np.meshgrid(run,np.linspace(0,1,r)),-1).reshape(-1,2)
            self.sheet("ribbon", grid, color, at-n, uv, size*width,
                       np.tile(j,(r*m,1)), np.tile(w,(r*m,1)))

        u = np.linspace(0,1,32)
        q = np.linspace(-1,1,rows)[:,None]
        bulge = np.maximum(np.sin(np.pi*u),0)**.74
        for side in (-1,1):
            # Pleats fan out from the knot. A rounded turn with a dark
            # underside catches a longer highlight along the grain.
            reach = .045 + .94*bulge + .035*q*bulge**2
            width = .13 + .265*bulge
            lift = .20*bulge + q*width + .04*side*bulge
            curl = (.21 + .27*np.cos(np.pi*u)*(.43+bulge)
                    + .09*(1-q*q)*bulge + .045*np.cos(q*6.5)*(1-bulge))
            G = at + size*(x*(side*reach)[...,None] + up*lift[...,None] + n*curl[...,None])
            if rows > 9 and side < 0:
                # Lift the forward loop over the higher flounce.
                G += size*bulge[None,:,None]*(.16*up+.10*n)
            ribbon(G, u*size*2.2, .66)
            v = np.linspace(0,1,26)
            fall = tails*size*(1-.06*side)
            run = v*fall
            line = (at + x*(size*side*(.08+.54*v**.84))[:,None] - up*run[:,None]
                    + n*(size*(.095+.07*np.sin(v*4+side)))[:,None])
            if drape is not None:
                line = drape(line,v,side)
            tangent = unit(np.gradient(line,axis=0))
            across = unit(np.cross(tangent,n))
            out = np.cross(across,tangent)
            width = size*(.119+(.197 if rows>9 else .139)*smooth(v,0,.36))
            R = np.stack([line + across*(h*width)[:,None] +
                          out*(size*.050*np.cos(h*2.3+v*5+side))[:,None]
                          for h in np.linspace(-1,1,7)])
            R[:,-1] += tangent[-1]*(np.linspace(-1,1,7)*side*.64*width[-1])[:,None]
            ribbon(R, run, .50)

        # All the way around the knot, including the underside.
        a = np.linspace(-np.pi,np.pi,21)
        G = np.stack([at + size*(x*(h*.15) + up*(np.sin(a)*(.19+.025*h*h))[:,None]
                       + n*(.17+.235*np.cos(a)+.016*np.sin(6*h+a))[:,None])
                      for h in np.linspace(-1,1,9)])
        ribbon(G, a*size*.2, .30)

    def blob(self, kind, f, low, high, grain, color, j, w, k=0.0):
        from skimage.measure import marching_cubes
        low, high = np.minimum(low, high), np.maximum(low, high); many = np.ceil((high - low) / grain).astype(int) + 1; X = np.stack(np.meshgrid(*[np.arange(i) for i in many], indexing="ij"), -1).reshape(-1, 3) * grain + low
        v, t, _, _ = marching_cubes(f(X).reshape(many), 0.0, spacing=(grain,) * 3); v = v + low; n = unit(gradient(f, v))
        if (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * n[t[:, 0]]).sum() < 0: t = t[:, ::-1]
        self.add(kind, v, n, t, color(v, n) if callable(color) else color, np.stack([v[:, 0] + v[:, 2], v[:, 1]], 1), k, np.tile(j, (len(v), 1)), np.tile(w, (len(v), 1)))

    def save(self, name, extra=None):
        """extra: the girl's own mesh, which shades the gown."""
        join = {}
        for kind, pieces in self.out.items():
            if not pieces: continue
            at = np.cumsum([0] + [len(p["v"]) for p in pieces]); join[kind] = {k: np.concatenate([p[k] for p in pieces]) for k in ("v", "n", "uv", "uv2", "c", "j", "w")}; join[kind]["t"] = np.concatenate([p["t"] + o for p, o in zip(pieces, at)])
        solid = [(s["v"], s["t"]) for k, s in join.items() if k != "net"] + ([extra] if extra else []); at = np.cumsum([0] + [len(v) for v, _ in solid]); V, T = np.concatenate([v for v, _ in solid]), np.concatenate([t + o for (_, t), o in zip(solid, at)])
        for kind, s in join.items(): s["uv2"][:, 1], s["c"][:, 3] = (shade(s["v"] + n * 0.0015, n, V, T, rays=36, far=0.11) for n in (s["n"], -s["n"])); s["name"], s["both"] = kind, True
        write_glb(os.path.join(self.girl.out, name + ".glb"), self.bones, list(join.values()), self.girl.grow); np.savez(os.path.join(tempfile.gettempdir(), "gown_%s.npz" % name), **{k + "_" + q: s[q] for k, s in join.items() for q in ("v", "n", "t", "c", "uv", "uv2")})
        print(name, {k: len(s["t"]) for k, s in join.items()}, "%.0fs" % (time.time() - self.began), flush=True)
