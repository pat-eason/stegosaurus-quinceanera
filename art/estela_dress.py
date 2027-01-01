"""Estela's quince gown, after her round 1 outfit: one full dome round her back
and hips, open at her chest. Scalloped sheer gold lies over gathered pink net,
with felt flowers, sequins, a big satin bow at her tail, small bows on her
plates, a beaded crown and a lined slipper that can also sit empty on stage.
Run after art/estela.py: python art/estela_dress.py [pieces]"""
from couture import *
import couture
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
    down = curve(642, 585, 534, 497, 510, 540, 573, 590)
    # The band clears the hip patches and the top of each leg arch.
    side = curve(0, 81, 129, 135, 129, 121, 121, 117)
    return np.column_stack(q(along, down, side*np.sign(t)))


def hem(size):
    # A horseshoe seen from above. Each leading edge curls back towards
    # the elbow, so even from the front we see the underside of the train.
    keys = (0, .20, .42, .62, .76, .85, .90, .95, 1)
    side = PchipInterpolator(keys, (0, 193, 316, 331, 311, 298, 271, 244, 225))
    along = PchipInterpolator(keys, (942, 876, 674, 398, 181, 108, 152, 272, 417))
    def f(t):
        a = np.abs(t)
        free = smooth(a, .78, 1)
        scale = size + free*(1-size)
        return np.stack([np.sign(t)*side(a)*scale*K, .039+.033*smooth(a,.65,.92)+.006*np.sin(t*27)+.006*np.sin(t*51+.7),
                         (48+(along(a)-440)*size)*K], 1)
    return f


def bell_profile(waistline, edge, t, v):
    """A rounded hoop, widest below the hip. The two returns stay clear of the feet."""
    a = abs(t)
    bow = np.sin(np.pi*v)
    across = v + .189*bow + .014*np.sin(2*np.pi*v)
    back = v + .058*bow
    points = waistline + (edge-waistline)*np.stack([across, v, back],-1)
    front = smooth(a,.68,.89)
    points[...,2] += .089*front*bow
    points[...,0] += np.sign(t)*(.028*front+.018)*bow
    return points


def room(points, t, v):
    """Follow the outside of the planted feet, including the inward curl of each return."""
    x,y,z = np.moveaxis(points,-1,0)
    # Hold the armhole close at the shoulder. Lower folds turn around
    # the full stride, even where a fluttering hem is moving inwards.
    lower = smooth(y,.52,.18)
    flank = (.257 + .113*lower)*smooth(abs(t),.12,.32)
    flank *= smooth(v,.0,.12)
    x[:] = np.sign(t)*np.maximum(abs(x),flank)
    y[:] = np.maximum(y,.019+.043*smooth(abs(t),.65,.92))


def start(size=1.0):
    return Atelier(w_, girl.body, waist, hem(size), profile=bell_profile,
                   parent=lambda t: "chest" if abs(t) > .75 else "hips")


def on(bone):
    return dict(j=np.array([w_.id(bone), 0, 0, 0], np.uint16), w=np.array([1, 0, 0, 0], np.float32))


def skirt(piece, size):
    g = start(size)
    wool = lambda P, s=9, k=0: 0.5 + 0.5 * fbm(P.reshape(-1, 3), s, 60 + k, 3).reshape(P.shape[:-1])
    full = lambda n: int(round(n * (.35 + .65 * size)))
    plan = {}
    # Packed foundation, stiff tulle, then a softer veil on the outside.
    for name, start_v, end_v, fullness, folds, stand, seed in (
            ("net2",  .65, .938, 2.55, 42, .000, 2),
            ("net2b", .67, .992, 2.65, 38, .020, 5),
            ("net2c", .66, 1.00, 2.48, 36, .065, 15),
            ("net1",  .27, .545, 2.62, 37, .002, 7),
            ("net1b", .27, .595, 2.52, 34, .033, 8),
            ("net1c", .29, .614, 2.45, 32, .063, 18)):
        plan[name] = ruffle(g, start_v, end_v, fullness, full(folds), stand,
                            rows=12, per=16, jitter=.33, seed=seed, relief=.80,
                            lift=.18, sway=.011, emerge=.16)
    for name, start_v, end_v, count, stand, cut, seed in (
            ("gold2", .435, .836, 22, .059, .091, 3),
            ("gold1", .09, .414, 19, .073, .080, 4),
            ("top",   .005, .231, 18, .071, .074, 9)):
        plan[name] = ruffle(g, start_v, end_v, 2.48, full(count), stand, rows=15,
                            per=24, jitter=.26, seed=seed, scallop_depth=cut,
                            relief=.76, lift=.27, emerge=0. if name=="top" else .25)
    for p in plan.values():
        # The forward rolls and the ones under the bow are shorter.
        a = abs(p["t"])
        hoop = g.D(p["t"],p["v"])
        spread = (.68+.32*smooth(a,.17,.48))*(1-.70*smooth(a,.68,.86))
        p["G"] = hoop + (p["G"]-hoop)*spread[...,None]
    hung = hang({name:dict(G=p["G"], H=p["H"], mass=.0075 if name.startswith("net") else .016,
                           bend=1.8, frames=18) for name,p in plan.items()})
    # Line the hoop itself. This replaces the narrow inner cylinder and
    # loose side panels which used to travel with the trunk through a turn.
    t,v = np.meshgrid(np.linspace(-1,1,151), np.linspace(.018,.785,18))
    lining = g.D(t,v,-.009)
    room(lining,t,v)
    j,w = g.weigh(lining,t,v)
    g.sheet("gauze", lining, NET_DEEP*1.13, w_.at("hips"), k=v.ravel(), j=j, w=w)
    for n, p in plan.items():
        # Limit settling at the supported roots so a full flounce can't
        # collapse against the petticoat under the weight of its trim.
        delta = hung[n]-p["G"]
        sag = np.linalg.norm(delta,axis=2,keepdims=True)
        P = p["G"] + delta*(.62/np.sqrt(1+(sag/.032)**2))
        r,m = P.shape[:2]
        t,v = p["t"],p["v"]
        # Draw each rolled edge down at the fold, leaving more vertical
        # distance between tiers and less of the underskirt exposed.
        if n.startswith("gold") or n=="top":
            tip = np.linspace(0,1,r)[:,None]
            P[...,1] -= .015*tip**2
            # A hanging scallop has a round shoulder below its heading.
            # It drops down over the support, instead of flying out flat.
            turn = np.sin(np.pi*tip)**2
            P += g.N(t,v)*(.015*turn)[...,None]
            # Round the scallop across its width, drawing the troughs
            # out from under the overlapping crests.
            a = abs(t)
            envelope = (.72+.28*smooth(a,.17,.48))*(1-.70*smooth(a,.68,.86))
            rolled = (1-smooth(p["out"],0,p["out"].max()*.70))
            curl = g.N(t,v)*(.040*tip**2*rolled*envelope)[...,None]
            curl[...,1] = -.008*tip**2*(1-rolled)
            P += curl
            # Tuck each crease into its shadow through the full drop.
            P[...,1] += (.015*rolled-.006)*tip*envelope
            if n == "gold2":
                P[...,1] += .019*np.sin(np.pi*tip)*envelope
        else:
            tip = np.linspace(0,1,r)[:,None]**2
            if n.startswith("net1"):
                # Hold the first net above the deep gold folds.
                P[...,1] += tip*.019
            P[...,1] -= tip*(.012+.009*np.sin(t*75))
            # The net expands from inside the lip. The upper part sits
            # well inside the hoop to keep the mesh out of the sequins.
            P -= g.N(t,v)*(.032*(1-smooth(tip,.04,.81)))[...,None]
            if n[-1] not in "bc":
                P[...,1] -= .021*tip
        # Turn the front lobes back towards the elbow. Carry a ripple up
        # the free edge, finishing under the rosette at the shoulder.
        corner = smooth(abs(t),.75,.94)
        wave = np.sin(24*v+5*abs(t))+.43*np.sin(39*v+3*abs(t))
        curl = .027*np.sin(np.pi*v)-.016*v
        P[...,2] += corner*(curl+.024*wave)
        P[...,1] += corner*.019*np.sin(7*v)*np.sin(47*t)
        P[...,1] -= .017*corner*smooth(v,.48,.75)
        P[...,1] += .018*np.cos(88*abs(t)+.8)*corner*smooth(v,.2,.75)
        P[...,2] += corner*.018*np.sin(67*abs(t)+.3)*smooth(v,.3,.74)
        P[...,0] -= corner*np.sign(t)*(.032-.023*wave)*smooth(v,.0,.42)
        P[...,1] += corner*.011*np.cos(31*t+v*13)
        room(P,t,v)
        gather_seam(P,p["length"],3*p["folds"],g.N(t[0],v[0]))
        j,w = g.weigh(P,t,v)
        if n.startswith("net"):
            outer = n[-1] in "bc"
            net(g, P, p["out"], NET_DEEP, NET*(1.13 if outer else .97),
                w_.at("hips"), j, w, sheer=outer)
            continue
        uv = cloth_uv(P)
        k = np.repeat(np.linspace(0,1,r),m)
        thin = smooth(wool(P,11),.36,.66)
        if n == "top":
            tone = hexa("fc9e9a") + (GOLD-hexa("fc9e9a"))*(.18*(1-thin))[...,None]
        else:
            tone = GOLD+(SHEER-GOLD)*(.22*thin)[...,None]
        N = g.sheet("sheer",P,tone,w_.at("hips"),uv,k,j,w)
        couture.hem(g,P,N,j,w,LIP,METAL,small=n=="top")
        J,W = j.reshape(r,m,4),w.reshape(r,m,4)
        if n != "top":
            blossoms(g,P,N,J,W,p["out"],(ROSE,PEACH),METAL,.033,.275)
        scatter(g,P,N,J,W,METAL,24 if n=="top" else 34,.0078,.003)
    # The return is seen from the inside when she lifts her foot.
    # Close the curve behind the heels with two gathered petticoats.
    for i, (top, bottom, z) in enumerate(((.32,.045,.48),(.26,.042,.506))):
        run, relief, _ = gathers(2.45,17,14,.32,81+i)
        t = (2*run-1)*.38
        u = np.linspace(0,1,10)[:,None]
        x = (.300+.110*u)*t/.38
        y = top+(bottom-top)*u + (.008*np.sin(62*t)+.012*np.cos(38*t))*u
        back = z-.046*(t/.38)**2+.076*u - relief*(.18+.36*u)
        grid = np.stack([x,y,back],-1)
        t,v = np.broadcast_arrays(t,.40+u*.59)
        # Stitch the header to the inside of the hoop.
        anchor = g.D(t,v,-.009)
        room(anchor,t,v)
        grid += (anchor-grid)*(1-smooth(u,0,.40))[...,None]
        j,w = g.weigh(grid,t,v)
        net(g,grid,relief,NET_DEEP,NET,w_.at("hips"),j,w,sheer=bool(i))
    returns(g)
    sash(g)
    return g


def returns(g):
    """Gather the inner facing of each front edge under the shoulder flower."""
    for sign in (-1,1):
        # These flounces are seen through the armhole. Carry the upper
        # ends into the lining, and turn the free edge back round the leg.
        for start, end, material, tint in (
                (.02, .95, "gauze", NET_DEEP), (.44, .86, "sheer", GOLD),
                (.64, 1.0, "net", NET),
                (.21, .64, "net", NET), (.05, .47, "sheer", SHEER)):
            run, depth, _ = gathers(2.5,9,14,.28,11)
            u = np.linspace(0,1,12)[:,None]
            v = start+(end-start)*u
            drop = .452-.415*v
            wave = np.sin(21*v+5*run)
            radius = .210+.122*smooth(v,0,.83)+.013*wave
            x = radius + .022*smooth(run,0,.50) - .26*depth*(.4+u*.6)
            y = drop + .026*run + .009*np.sin(run*33+v*4)
            z = -.185+.58*run+.021*wave+.045*v
            z -= .022*smooth(run,.17,0)*np.sin(v*6)
            grid = np.stack([sign*x,y,z],-1)
            # Room for the knees in the folds nearest the foot.
            x = grid[...,0]
            knee = smooth(run,.22,.41)*smooth(run,.94,.74)
            flare = .040*knee*smooth(v,.07,.25)*smooth(v,.75,.45)
            x[:] = sign*(np.maximum(abs(x),.240+.081*smooth(v,.10,.62))+flare)
            grid[...,1] += (.010*np.sin(32*run)+.007*np.sin(55*run))*u
            grid[...,1] = np.maximum(grid[...,1]-.035*u,.035)
            grid[...,2] -= .032*smooth(run,.21,0)*u
            grid[...,2] -= .019*smooth(run,.32,0)*u**2
            grid[...,1] += .018*smooth(run,.27,0)*u
            # Use the columns beside the hind feet as the facing turns back.
            t,v = np.broadcast_arrays(sign*(.8-.37*run),v)
            j,w = g.weigh(grid,t,v)
            if material=="net":
                net(g,grid,depth,NET_DEEP,tint,w_.at("chest"),j,w)
            else:
                g.sheet(material,grid,tint*.92,w_.at("chest"),cloth_uv(grid),
                        np.repeat(u,len(run)),j,w)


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
    path = np.array([(232,716,0), (223,705,27), (198,683,58), (185,670,87),
                     (196,657,112), (228,626,127), (257,586,121),
                     (297,579,121), (349,542,120)])
    t = np.linspace(-1, 1, 135)
    mirrored = np.vstack([path[:0:-1]*[1,1,-1], path])
    x, y, side = CubicSpline(np.linspace(-1,1,len(mirrored)), mirrored)(t).T
    mid = np.column_stack(q(x, y, side))
    n = unit(gradient(girl.loaf, mid))
    mid += n*((.003-girl.loaf(mid))*(1-smooth(abs(t), .175, .33)))[:, None]
    tangent = unit(np.gradient(mid, axis=0))
    width = unit(np.cross(tangent, n))
    n = unit(np.cross(width, tangent))
    cloth = []
    for h in np.linspace(-1, 1, 13):
        gather = .0035*np.sin(9*h+6*t) + .002*np.sin(15*h-23*t)
        cap = np.exp(-((abs(t)-.48)/.19)**2)
        cloth.append(mid + h*(.015+.021*cap)[:,None]*width
                     + n*(.011*(1-h*h)+gather+.009*cap)[:,None])
    G = np.stack(cloth)
    # Roll the back edge over the crown of each armhole. The extra
    # depth is in the outside pleat, leaving the front of the bib low.
    a = np.linspace(-1,1,13)[:,None]
    drape = smooth(-a,-.25,1)*np.exp(-((abs(t)-.55)/.135)**2)
    G += drape[...,None]*np.stack([.040*np.sign(t),-.014+.005*np.sin(66*t),.022+0*t],1)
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
            q(245,586,-133), q(244,628,-164), q(246,674,-188),
            q(250,722,-200), q(247,749,-213)]))(v)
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
        size = interp(tall, (.15,.215), (.048,.059))
        normal = unit(face-up*(face@up))
        center = base + up*tall*.64
        # Only the outward face of each paired plate carries a bow.
        # The single centre plate is trimmed on both sides.
        for sign in ((-1,1) if i==4 else (np.sign(up[0]),)):
            n = sign*normal
            seat = lay(plate, center[None], n[None], far=.06, many=12)[0]
            def clear(points):
                # The cupped plate rises near the coral rim. Fit the
                # back of the ribbon over the wool and its stitching.
                for _ in range(3):
                    points = points + np.maximum(.0064-plate(points),0)[:,None]*n
                return points
            # Tuck a short tab under the centre, down through the nap.
            axes = np.stack(frame(n[None]),axis=2)[0]
            g.puff("ribbon",seat+n*.004,(.006,.007,.011),SATIN,
                   axes,**on("plate%d" % i),seg=8)
            couture.bow(g,seat+n*.009,n,A(0,1,0),size,hexa("ffb9bc"),
                        **on("plate%d" % i),tails=1.08,rows=11,seat=clear)


def bow(piece, kind):
    g = start()
    t, v = np.array([-.205]), np.array([.185])
    at = g.D(t,v,.061)[0]+A(-.084,.017,.037)
    n = unit(A(-.98,.135,.16))
    j,w = g.weigh(at[None], t, v)
    if kind < 2:
        size = .150 if kind==0 else .105
        def drape(line,v,side):
            # Ease the two ends out over the hoop before they fall.
            if kind:
                return line + np.outer(v**.82, A(-.15,.012,.055+.025*side))
            guides = ([
                (-.425,.412,.483), (-.486,.363,.476), (-.518,.317,.476),
                (-.578,.242,.481), (-.613,.185,.500)] if side<0 else [
                (-.395,.410,.545), (-.416,.365,.580), (-.406,.316,.624),
                (-.428,.260,.680), (-.442,.217,.712)])
            return CubicSpline([0,.17,.37,.56,.81,1], [line[0],*guides])(v)
        couture.bow(g, at,n,A(0,1,0),size,hexa("f58f94"),j[0],w[0],tails=2.05,
                    drape=drape,rows=15,loft=1.19,tilt=.050,rise=.226,flare=.197)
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
    g = start(); c = A(*q(172, 403)); r = 0.076; tip = 0.033; R = np.array([[1, 0, 0], [0, np.cos(tip), -np.sin(tip)], [0, np.sin(tip), np.cos(tip)]])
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
