"""Estela's quince gown, after her round 1 outfit: one full dome round her back
and hips, open at her chest. Scalloped sheer gold lies over gathered pink net,
with felt flowers, sequins, a big satin bow at her tail, small bows on her
plates, a beaded crown and a lined slipper that can also sit empty on stage.
Run after art/estela.py: python art/estela_dress.py [pieces]"""
from couture import *
import estela as girl
from scipy.interpolate import PchipInterpolator, CubicSpline

q, K, w_ = girl.q, girl.K, girl.w
NET, NET_DEEP, GOLD, SHEER, ROSE, SATIN, PEACH, LIP, METAL, GEM, FELT_GOLD = (hexa(k) for k in ("efaaa6", "c07874", "ec9e31", "ffb690", "f3a6a4", "ee9fa5", "ffbd9c", "ffacae", "ecad34", "f25782", "dca53a"))


def waist(t):
    """The sash cups the flanks and travels UNDER the tail root."""
    a = abs(t)
    stations = (0, .10, .25, .48, .66, .80, .92, 1)
    def curve(*v):
        return PchipInterpolator(stations, v)(a)
    along = curve(636, 625, 564, 465, 393, 330, 292, 276)
    down = curve(642, 588, 552, 519, 531, 552, 578, 593)
    # The band clears the hip patches and the top of each leg arch.
    side = curve(0, 81, 129, 135, 129, 121, 121, 117)
    return np.column_stack(q(along, down, side*np.sign(t)))


def hem(size):
    # A horseshoe seen from above. Each leading edge curls back towards
    # the elbow, so even from the front we see the underside of the train.
    keys = (0, .20, .42, .62, .76, .85, .90, .95, 1)
    side = PchipInterpolator(keys, (0, 201, 331, 350, 321, 292, 247, 194, 169))
    along = PchipInterpolator(keys, (995, 923, 674, 398, 181, 94, 161, 278, 420))
    def f(t):
        a = np.abs(t)
        free = smooth(a, .78, 1)
        scale = size + free*(1-size)
        return np.stack([np.sign(t)*side(a)*scale*K, 0.013+.005*np.sin(t*27)+.004*np.sin(t*51+.7),
                         (48+(along(a)-440)*size)*K], 1)
    return f


def start(size=1.0): return Atelier(w_, girl.body, waist, hem(size), parent=lambda t: "chest" if abs(t) > 0.75 else "hips")
def on(bone): return dict(j=np.array([w_.id(bone), 0, 0, 0], np.uint16), w=np.array([1, 0, 0, 0], np.float32))


def skirt(piece, size):
    g = start(size); wool = lambda P, s=9, k=0: 0.5 + 0.5 * fbm(P.reshape(-1, 3), s, 60 + k, 3).reshape(P.shape[:-1])
    full = lambda n: max(6, int(round(n * (0.35 + 0.65 * size))))
    # Bottom up: each layer hangs over the tucked-in top of the one below.
    # Lengths are measured down the hoop. Each seam hides inside the
    # previous tier. Start the net lower than the waist to leave room
    # for both the gathered flounce and its separate gold underskirt.
    plan = {}
    for name, start_v, end_v, fullness, folds, stand, seed in (
            ("net2",  .69, .938, 2.45, 40, .000, 2),
            ("net2b", .70, .995, 2.35, 37, .013, 5),
            ("net2c", .71, 1.00, 2.45, 34, .028, 15),
            ("net1",  .31, .554, 2.50, 36, .029, 7),
            ("net1b", .33, .576, 2.30, 33, .046, 8),
            ("net1c", .34, .596, 2.28, 30, .061, 18)):
        plan[name] = g.ruffle(name, start_v, end_v, fullness, full(folds), stand,
                              rows=11, per=16, jitter=.46, seed=seed)
    plan["gold2"] = g.ruffle("gold2", .47, .84, 1.92, full(19), .062, 15, 24, jitter=.16,
                             seed=3, scallops=(full(19),.098))
    plan["gold1"] = g.ruffle("gold1", .105, .418, 1.90, full(16), .080, 13, 24, jitter=.17,
                             seed=4, scallops=(full(16),.092))
    plan["top"] = g.ruffle("top", .005, .25, 1.72, full(15), .084, 11, 24, jitter=.18,
                           seed=9, scallops=(full(15),.084))
    cloth = {"net": (0.0075, 0.9), "gold": (0.016, 0.9), "top": (0.016, 0.9)}
    hung = hang({n: dict(G=p["G"], H=p["H"], mass=cloth[n.rstrip("12bc")][0], bend=cloth[n.rstrip("12bc")][1], frames=24) for n, p in plan.items()})
    tri = np.linspace(-1, 1, 120); G = np.stack([g.D(tri, v, -0.012) for v in np.linspace(0.02, 0.78, 16)]); G[..., 1] = np.maximum(G[..., 1], 0.02); V = np.repeat(np.linspace(0.02, 0.78, 16), 120); j, w = g.weigh(G, np.tile(tri, 16), V)
    g.sheet("gauze", G, NET_DEEP * 1.15, w_.at("hips"), k=V, j=j, w=w)  # A plain petticoat closes it.
    # Turn the lining behind the forelegs and enclose the back feet.
    # Follow the inner wall of the hoop all the way around the seat.
    angle = np.linspace(-1, 1, 151)
    bottom = np.column_stack(q(802-426*angle**6, 849+7*np.cos(34*angle), 185*np.sin(angle*2)))
    top = np.column_stack(q(668-384*angle**6, 627-16*angle**4, 159*np.sin(angle*2)))
    V = np.linspace(0, 1, 14)[:,None,None]
    lining = top*(1-V)+bottom*V
    lining[...,2] += .016*np.sin(67*angle)*V[...,0]
    lining[...,0] *= 1+.05*np.sin(angle*84)
    j,w = w_.weigh(girl.body, lining.reshape(-1,3))
    g.sheet("gauze", lining, NET_DEEP, w_.at("hips"), j=j, w=w)
    # Continue the gathers on the inside of both returns. They show
    # between her legs when she lifts a foot or turns a shoulder.
    for sign in (-1,1):
        u = np.linspace(0,1,126)
        for top_v, hem_v, cloth, tint in ((.48,.99,"gauze",NET),(.32,.83,"sheer",GOLD),(.06,.65,"gauze",NET)):
            k = np.linspace(0,1,10)[:,None]
            depth = top_v + (hem_v-top_v)*k
            phase = 52*u + 1.25*np.sin(19*u) + k*.8
            edge = 6*np.sin(23*u)+3*np.cos(47*u)
            x = 276+360*u + depth*(15+103*u) + 12*np.sin(phase)
            y = 604 + (245+edge)*depth + 8*np.cos(phase)
            side = 151 + depth*(19+9*np.cos(phase)) + 6*np.sin(3*u)
            panel = np.stack(q(x,y,sign*side),-1)
            j,w = w_.weigh(girl.body,panel.reshape(-1,3))
            g.sheet(cloth,panel,tint*.88,A(sign*1,0,0),k=np.repeat(k,len(u)),j=j,w=w)
    for n, p in plan.items():
        P = hung[n]
        # Keep the net off the boards and hold the depth of each tier
        # despite the outward lift of the folds on the sloping support.
        v = p["v"]
        level = g.D(p["t"],v)[...,1]
        P[...,1] = level + (.23 if n.startswith("net") else .36)*(P[...,1]-level) + .009*np.sin(23*p["t"] + v*6)
        r, m = P.shape[:2]
        if n.startswith("net"):
            tip = np.linspace(0,1,r)[:,None]**1.6
            phase = p["S"]*10 + p["t"]*23
            P[...,1] += tip*(.012*np.cos(phase)+.008*np.sin(phase*1.67))
        P[...,1] = np.maximum(P[...,1],.006)
        # Keep a clear channel for the rear foot at full forward stride.
        # A return fold can double back much further than the hoop.
        safe = K*(115+74*smooth(v,.02,.72))*smooth(abs(p["t"]),.82,.94)
        P[...,0] = np.sign(P[...,0])*np.maximum(abs(P[...,0]),safe)
        j,w = g.weigh(P, p["t"], v)
        k = np.repeat(np.linspace(0,1,r),m)
        # Lay warp and weft out in cloth space before the final gathers.
        run = np.r_[0,np.cumsum(np.linalg.norm(np.diff(P[-3],axis=0),axis=1))]
        fall = np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=2).mean(1))]
        uv = np.stack(np.meshgrid(run,fall),-1).reshape(-1,2)
        if n.startswith("net"):
            outer = n[-1] in "bc"
            deep = smooth(p["out"]/p["out"].max(), .02, .65)
            pale = (.30+.70*deep[None,:])*(.62+.38*k.reshape(r,m))
            tone = NET_DEEP + (NET*(1.13 if outer else .97)-NET_DEEP)*pale[...,None]
            g.sheet("net" if outer else "gauze", P, tone, w_.at("hips"), uv, k, j, w)
            continue
        thin = smooth(wool(P, 11), 0.36, 0.66) * (0.22 if n != "top" else 1.0); tone = GOLD + (SHEER - GOLD) * thin[..., None] if n != "top" else hexa("fc9e9a") + (GOLD - hexa("fc9e9a")) * (0.18 * (1 - thin))[..., None]
        N = g.sheet("sheer", P, tone, w_.at("hips"), uv, k, j, w); g.hem(P, N, j, w, LIP, METAL, small=n=="top"); J, W = j.reshape(r, m, 4), w.reshape(r, m, 4); far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[-1], axis=0), axis=1))])
        if n != "top":
            previous = None
            for d in np.arange(.095,far[-1]-.03,.275):
                i = int(np.searchsorted(far,d+g.luck.uniform(-.03,.03)))
                i = max(range(max(i-8,0),min(i+9,m)),key=lambda c:p["out"][c])
                row = int(r*g.luck.uniform(.64,.79))
                center = P[row,i] + N[row,i]*.005
                if previous is not None and np.linalg.norm(center-previous)<.115:
                    continue
                previous = center
                g.flower(center,N[row,i],.033*g.luck.uniform(.89,1.09),
                         ROSE if g.luck.random()<.91 else PEACH,METAL,J[row,i],W[row,i])
        for _ in range(int(far[-1] * (34 if n != "top" else 24))):  # Loose gold, thinning toward her waist.
            i, row = g.luck.integers(2, m - 2), int((r - 2) * g.luck.power(2.2)); at = P[row, i] + N[row, i] * 0.004
            if g.luck.random() < 0.34: g.sequin(at, N[row, i], 0.0078 * g.luck.uniform(0.8, 1.1), METAL, J[row, i], W[row, i], 8)
            else: g.bead(at, 0.0030 * g.luck.uniform(0.8, 1.4), METAL, J[row, i], W[row, i])
    sash(g); return g


def sash(g):
    """A soft band, wrapped and twisted, with flowers along it."""
    t = np.linspace(-1, 1, 260); c = waist(t); n = unit(gradient(girl.loaf, c)+smooth(abs(t),.18,0)[:,None]*A(0,1,1)); tan = unit(np.gradient(c, axis=0)); down = np.cross(tan, n); down *= np.sign((down * [0, -1, 0]).sum(1, keepdims=True) + 1e-9); a = np.linspace(-1, 1, 15); rows = []
    for k in a: fold = 0.0042 * np.sin(k * 8 + t * 7 + 0.9 * np.sin(t * 11)) + 0.0025 * np.sin(k * 15 - t * 9); rows.append(c - down * 0.009 + down * ((k * 0.022 + 0.002) * (0.72 + 0.28 * np.cos(t * 1.4)) * (1 - 0.72 * smooth(np.abs(t), 0.90, 1)))[:, None] + n * (0.010 + 0.024 * np.sqrt(1 - 0.96 * k * k) + fold)[:, None])
    G = np.stack(rows); j, w = w_.weigh(girl.body, G.reshape(-1, 3)); tone = ROSE * 1.02 + (PEACH - ROSE) * smooth(fbm(G.reshape(-1, 3), 9, 77, 2), -0.2, 0.5)[:, None]; g.sheet("fleece", G, tone, girl.loaf.c[150], j=j, w=w)
    for k in (-0.80, -0.55, -0.30, 0.30, 0.55, 0.80):
        i = np.argmin(np.abs(t - k)); m = 7 * 260 + i; g.flower(G[7, i] + n[i] * 0.004, n[i], 0.030, ROSE * 1.05 if k != 0.55 else PEACH, METAL, j[m], w[m])
    shoulders(g)


def shoulders(g):
    """One gathered ribbon from the two sash ends across the bib."""
    # Control points in drawing pixels, from the middle of her chest
    # out over the seam at the top of each foreleg.
    path = np.array([(232,716,0), (223,705,27), (207,676,44), (203,646,67),
                     (212,618,88), (232,599,106), (257,586,121),
                     (297,579,121), (349,542,120)])
    t = np.linspace(-1, 1, 135)
    mirrored = np.vstack([path[:0:-1]*[1,1,-1], path])
    x, y, side = CubicSpline(np.linspace(-1,1,len(mirrored)), mirrored)(t).T
    mid = np.column_stack(q(x, y, side))
    n = unit(gradient(girl.loaf, mid))
    mid += n*((.003-girl.loaf(mid))*(1-smooth(abs(t), .24, .40)))[:, None]
    tangent = unit(np.gradient(mid, axis=0))
    width = unit(np.cross(tangent, n))
    n = unit(np.cross(width, tangent))
    cloth = []
    for h in np.linspace(-1, 1, 13):
        gather = .0035*np.sin(9*h+6*t) + .002*np.sin(15*h-23*t)
        cloth.append(mid + .018*h*width + n*(.011*(1-h*h)+gather[:,None]))
    G = np.stack(cloth)
    j,w = w_.weigh(girl.body, G.reshape(-1,3))
    g.sheet("ribbon", G, ROSE, w_.at("chest"), j=j, w=w)
    for row in (0,-1):
        g.tube("fleece", G[row], .0025, LIP, 5, n=n,
               j=j.reshape(13,-1,4)[row], w=w.reshape(13,-1,4)[row])
    for sign in (-1,1):
        normal = unit(A(.78*sign, .31, -.63))
        at = A(*q(245,586,135*sign))
        pin = on("chest")
        if sign > 0:
            g.flower(at, normal, .041, ROSE, METAL, **pin)
            continue
        # A folded satin end falls from beneath the large peach rosette.
        v = np.linspace(0,1,31)
        u = np.linspace(-1,1,11)
        center = CubicSpline([0,.19,.48,.83,1], np.array([
            q(245,586,-133), q(244,628,-155), q(247,674,-169),
            q(251,722,-181), q(245,749,-187)]))(v)
        across = unit(np.stack([.44+.36*np.sin(5*v), 0*v, -.86+.23*v],1))
        tail = np.stack([center + across*(h*(.016+.018*smooth(v,0,.32)))[:,None]
                         + normal*(.007*np.cos(h*2.6+v*4)+.003*np.sin(9*v+h))[:,None]
                         for h in u])
        tail[:,-1,1] += .019*u
        uv = np.stack(np.broadcast_arrays(v*.27, .5+.5*u[:,None]),-1)
        g.sheet("ribbon", tail, SATIN, at-normal, uv.reshape(-1,2), .066,
                **{k:np.tile(a,(len(v)*len(u),1)) for k,a in pin.items()})
        g.flower(at + normal*.012, normal, .060, PEACH*1.06, METAL, **pin, petals=7, seg=16)


def slipper(g):
    """Ballet flat built on the forefoot. Roll the satin into the
    lining so the same last also makes an empty, open slipper."""
    b = on("knee_fl")
    def skin(n):
        return {k:np.tile(value,(n,1)) for k,value in b.items()}
    a = np.linspace(0, 2*np.pi, 73)
    co, si = np.cos(a), np.sin(a)
    front = np.maximum(co,0)
    def ring(x, length, width, height, toe=0):
        # Shallow square toe, narrowed at the heel and under the arch.
        z = x-length*co-toe*front**2
        side = width*si*(1+.05*co+.04*co**2)
        return np.stack(q(z,866-np.broadcast_to(height,a.shape),side-93),1)
    base = A(*q(261,846,-93))
    def upper(rows,color):
        grid = np.stack(rows)
        g.sheet("ribbon",grid,color,base,**skin(len(a)*len(rows)))

    leather = hexa("b87846")
    upper([ring(258, .1,.1, 0), ring(258,58,44,.3,4),
           ring(258,64,48,1,4),ring(258,66,49,4,4),
           ring(258,65,49,7,4)], leather)
    mouth = 37+13*co**2 + 3*np.sin(a*2)**2
    wrinkle = .9*np.sin(27*a)*(.33+si**2)
    edge = ring(270,48,43+wrinkle,mouth)
    upper([ring(258,64,49,5,4), ring(258,67,51,7,5),
           ring(258,68,52,12,5), ring(258,68,53+wrinkle*.5,22,5),
           ring(259,67,52+wrinkle,31+2*co**2,4),
           ring(262,62,49+wrinkle,35+8*co**2,1),
           ring(266,55,46+wrinkle,mouth-3),edge], hexa("ef9796"))
    upper([edge,ring(270,44,40,mouth-2),ring(268,45,40,19),
           ring(265,48,38,9),ring(265,.1,.1,9)], hexa("c78080"))
    g.tube("ribbon",edge,.0034,hexa("f8bba9"),7,**skin(len(a)))
    # A running stitch sits just outside the piping.
    seam = ring(267,55,46+wrinkle,mouth-1)
    for i in range(0,len(a)-2,2):
        g.tube("fleece",seam[i:i+2],.00125,hexa("ffe0c2"),5,**skin(2))
    at = A(*q(212,819,-119))
    g.flower(at,unit(A(-.38,.77,-.61)),.034,PEACH,METAL,**b,seg=12)


def small_bows(g):
    for base, up, face, tall, plate, i in girl.PLATES:
        if i not in (2,3,4,5,6):
            continue
        size = interp(tall, (.15,.215), (.050,.060))
        normal = unit(face-up*(face@up))
        center = base + up*tall*.66
        # Only the outward face of each paired plate carries a bow.
        # The single centre plate is trimmed on both sides.
        for sign in ((-1,1) if i==4 else (np.sign(up[0]),)):
            n = sign*normal
            seat = lay(plate, center[None], n[None], far=.06, many=12)[0]
            g.bow(seat+n*.001, n, up, size, hexa("ffacb9"),
                  **on("plate%d" % i), tails=1.10, rows=7)


def bow(piece, kind):
    g = start()
    t, v = np.array([-.205]), np.array([.185])
    at = g.D(t,v,.061)[0]+A(-.032,.026,.011)
    n = unit(A(-.92,.26,.35))
    j,w = g.weigh(at[None], t, v)
    if kind < 2:
        size = .146 if kind==0 else .096
        def drape(line,v,side):
            # Ease the two ends out over the hoop before they fall.
            if kind:
                return line + np.outer(v**.82, A(-.15,.012,.055+.025*side))
            guides = ([
                (-.427,.419,.482), (-.493,.363,.465), (-.524,.319,.47),
                (-.591,.238,.481), (-.672,.19,.502)] if side<0 else [
                (-.354,.417,.534), (-.399,.371,.584), (-.416,.325,.626),
                (-.420,.264,.686), (-.465,.219,.729)])
            return CubicSpline([0,.17,.37,.56,.81,1], [line[0],*guides])(v)
        g.bow(at,n,A(0,1,0),size,hexa("f58f94"),j[0],w[0],tails=2.05,drape=drape,rows=13)
        # The tails follow the lower spring columns while the knot stays
        # at the sash. The two ribbons splay onto neighbouring columns.
        for ribbon, spread in zip(g.out["ribbon"][1:4:2], (-.095, .055)):
            progress = ribbon["uv"][:,0] / ribbon["uv"][:,0].max()
            ribbon["j"], ribbon["w"] = g.weigh(ribbon["v"], t+spread*progress,
                                              v+progress*(.54 if kind==0 else .30))
    else:
        g.flower(at + n * 0.03, n, 0.085, PEACH * 1.03, METAL, j[0], w[0], 8, 16)
        for a in (-1, 1): g.flower(at + A(0.02, -0.02, 0.10) * a + n * 0.03, n, 0.046, ROSE * 1.05, METAL, j[0], w[0], 6, 12)
    # A padded tie runs down from the knot to the seam between the
    # flounces. Its hidden end anchors even the alternate rosette.
    x,y,z = (axis[0] for axis in frame(n[None]))
    g.puff("ribbon",at-n*.032,(.022,.026,.060),SATIN,
           np.stack([x,y,z],1),j[0],w[0],seg=12)
    small_bows(g)
    slipper(g)
    return g


def crown(piece, kind):
    """Gold felt points round a stone, edged with beads."""
    g = start(); c = A(*q(160, 404)); r = 0.076; tip = 0.033; R = np.array([[1, 0, 0], [0, np.cos(tip), -np.sin(tip)], [0, np.sin(tip), np.cos(tip)]])
    points = (((0, 0.081, 0.028), (0.66, 0.061, 0.021), (-0.66, 0.061, 0.021), (1.22, 0.049, 0.017), (-1.22, 0.049, 0.017), (1.66, 0.042, 0.013), (-1.66, 0.042, 0.013)), ((0, 0.058, 0.040), (0.95, 0.050, 0.030), (-0.95, 0.050, 0.030)), tuple((a, 0.052, 0.016) for a in np.linspace(-1.5, 1.5, 7)))[kind]
    def flat(s, y):  # Her crown, unrolled.
        d = np.maximum(np.abs(y - 0.010) - 0.010, np.abs(s) - 1.75 * r)
        for a, h, wd in points:
            k = np.clip((y - 0.010) / (h - 0.010), 0, 1); half = wd * (np.sin(np.pi * np.clip(0.28 + 0.72 * k, 0, 1)) ** 0.85) * (1 - 0.0 * k); leaf = np.maximum(np.abs(s - a * r) - half, np.maximum(0.008 - y, y - h)) * 0.72
            hole_ = np.hypot((s - a * r) / 0.55, (y - h * 0.47) / 1.0) - h * 0.15
            d = np.minimum(d, leaf if a == 0 and kind != 1 else np.maximum(leaf, -hole_))
        return d
    # Drop the band and its beads together where the dome falls
    # away behind the brow. The centre stays clear of the arches.
    def drop(s):
        t = np.clip((np.abs(s/r) - .65) / 1.035, 0, 1)
        return K * 9 * t*t*(3-2*t)
    def shape(P):
        Q = (P - c) @ R
        s = np.arctan2(Q[:, 0], -Q[:, 2]) * r
        y = Q[:, 1] + drop(s)
        h = np.abs(np.hypot(Q[:, 0], Q[:, 2]) - r - 0.10*y) - 0.0022
        return smax(flat(s, y), h, 0.004) - 0.0026
    g.blob("fleece", shape, c - A(0.10, 0.04, 0.10), c + A(0.10, 0.115, 0.10), 0.0024, lambda v, n: FELT_GOLD * (0.94 + 0.10 * noise(v, 180, 3))[:, None], **on("head"))
    place = lambda s, y, out=0.0055: c + R @ A(np.sin(s / r) * (r + 0.10 * y + out), y-drop(s), -np.cos(s / r) * (r + 0.10 * y + out))
    for s in np.arange(-1.70 * r, 1.70 * r, 0.0098): g.bead(place(s, 0.0055), 0.0033, METAL, **on("head")); g.bead(place(s + 0.005, 0.0165), 0.0020, METAL * 1.05, **on("head"))
    for a, h, wd in points:
        for k in np.linspace(0.16, 0.97, 9):
            half = wd * np.sin(np.pi * (0.28 + 0.72 * k)) ** 0.85 - 0.003
            for s in (-1, 1): g.bead(place(a * r + s * max(half, 0), 0.010 + (h - 0.010) * k), 0.0029, METAL, **on("head"))
        g.bead(place(a * r, h + 0.004, 0.001), 0.0062, METAL, **on("head"), seg=10)
        if a == 0: z = R @ A(0, 0, -1); g.puff("sequin", place(0, h * 0.50, 0.006), (0.0135, 0.017, 0.011), GEM, np.stack([A(1, 0, 0), R @ A(0, 1, 0), -z], 1), **on("head"), seg=18, k=1.0); [g.bead(place(np.sin(b) * 0.0165, h * 0.50 + np.cos(b) * 0.021), 0.003, METAL, **on("head")) for b in np.linspace(0, 2 * np.pi, 18, endpoint=False)]
    return g


PIECES = {"bell": lambda: skirt("bell", 1.0), "slim": lambda: skirt("slim", 0.74), **{"bow%d" % i: (lambda i=i: bow("", i)) for i in range(3)}, **{"crown%d" % i: (lambda i=i: crown("", i)) for i in range(3)}}
if __name__ == "__main__":
    rough = [(lambda X: (X[0], X[2]))(sculpt(p, *p.box, 0.014, 2500)) for p in w_.parts[:1]] if set(sys.argv[1:] or PIECES) & {"bell", "slim"} else []
    for name in sys.argv[1:] or PIECES: PIECES[name]().save("estela_dress_" + name, rough[0] if rough else None)
