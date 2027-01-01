"""Estela's face, lofted from the lining of the mouth out to the nape.
Measurements are in the pixel space of the side drawing, as in estela.py.
"""
import numpy as np
from scipy.interpolate import CubicSpline
from workshop import Solid, mesh_normals, plain


def smooth(t, a, b):
    f = np.clip((t-a)/(b-a), 0, 1)
    return f*f*(3-2*f)


def rings(rows, count):
    a = np.arange(count*(rows-1))
    b = a + 1 - (a % count == count-1)*count
    i = np.arange(1,count-1)
    fan = np.stack([i*0,i,i+1],1)
    return np.vstack([fan, fan[:,::-1]+(rows-1)*count, np.stack([a, a+count, b], 1),
                      np.stack([b, a+count, b+count], 1)])


def make_face(w, K, q, px, green, cream, mouth, pink, thread=None):
    # Each row describes a closed loop. Top, bottom, height at the corner,
    # distance back at top, bottom and corner, half span. The turn at 5 is
    # doubled back very slightly into itself to keep the lips sealed.
    guides = np.array([
        [519, 520, 520, 101, 101, 102,  1],
        [506, 544, 519,  94,  96, 108, 32],
        [513, 547, 517,  74,  76, 117, 50],
        [526, 542, 516,  51,  51, 120, 60],
        [532, 534, 515,  38,  38, 120, 63],
        [534, 532, 515,  32,  32, 119, 64],
        [532, 535, 515,  26,  31, 117, 66],
        [529, 541, 514,  22,  33, 114, 69],
        [523, 548, 513,  21,  38, 110, 73],
        [510, 555, 512,  24,  46, 107, 78],
        [496, 559, 510,  32,  56, 106, 84],
        [483, 561, 507,  46,  68, 109, 88],
        [474, 562, 504,  61,  81, 114, 89],
        [466, 563, 502,  80,  96, 120, 87],
        [454, 566, 501,  94, 109, 127, 83],
        [441, 568, 500, 105, 121, 135, 79],
        [432, 568, 499, 116, 132, 143, 74],
        [435, 566, 499, 127, 142, 150, 67],
        [448, 560, 501, 138, 151, 157, 58],
        [462, 552, 504, 150, 160, 164, 47],
        [482, 542, 509, 161, 167, 169, 30],
        [514, 516, 515, 172, 172, 172,  1],
    ], float)
    count = 112
    row = np.linspace(0, len(guides)-1, 64)
    r, theta = np.meshgrid(row, np.arange(count)*(2*np.pi/count), indexing="ij")
    r, theta = r.ravel(), theta.ravel()
    u, c = np.sin(theta), np.cos(theta)
    t, h = np.abs(u), np.abs(c)
    top = c > 0
    up, down, corner, nose, chin, edge, width = CubicSpline(np.arange(len(guides)), guides)(r).T
    width = width*.86*(1-.12*np.exp(-((r-4.5)/2.8)**2))
    side = width*u
    # Parabolic smile line, easing to an elliptical section at the cheeks.
    power = 2 - smooth(r, 5, 11) - .62*smooth(r,12,16)*top
    y = corner + (np.where(top, up, down)-corner)*h**power
    center = np.where(top, nose, chin)
    x = center + (edge-center)*t**(1.95 + .6*np.exp(-((r-8)/3.8)**2))
    # A depression under each cushion marks the corner, then a rolled hem.
    x += 3*np.exp(-((r-5)/1.4)**2)*t**8
    # A round lip turns back sooner at the side of the jaw.
    x -= 10*np.exp(-((r-5.3)/2.1)**2)*t**6
    x -= 3.5*np.exp(-((r-7.6)/1.3)**2)*h*~top
    y -= 1.6*np.exp(-((r-8.8)/.62)**2)*h*~top
    # Narrow the bridge, leave a shelf under each globe. The sides of the
    # forehead sweep back from the eyes as the dome rises.
    x += 24*np.exp(-((r-13)/2.5)**2) * t**1.7 * h * top
    y += 11*np.exp(-((r-12)/2.5)**2) * np.sin(np.pi*t)**2 * top
    y -= 6*np.exp(-((r-11)/2)**2) * t**6
    # Let the snout swell above the corners instead of flattening across them.
    y -= 6*np.exp(-((r-8.7)/1.9)**2)*h*top
    x += 14*np.exp(-((t-.82)/.11)**2-((r-8.7)/2.4)**2)*h*top
    # Leave a cradle below each eye. Keep the bridge high in the middle.
    y += 7*np.exp(-((r-11.4)/2.25)**2)*np.sin(np.pi*t)**2*top
    x -= 3*np.exp(-((r-10.6)/1.7)**2)*t**5
    # Compress the ends of the smile into the plump outer cheek.
    dimple = np.exp(-((r-5.7)/2.8)**2)*t**4
    side -= 5*dimple*u
    y += 3*dimple
    y += np.where(top, 1, -1)*1.25*np.exp(-((r-5)/.72)**2)*h
    x += 2*dimple
    # The cheeks frame the dimple on three sides.
    pad = np.exp(-((r-10.7)/1.7)**2) * t**9
    x += pad
    side += pad*u
    y -= 2*pad
    # Round the outer cushion down past the end of the smile.
    y += 10*pad*smooth(-c, -.05, .42)
    x -= 9*pad*smooth(-c, 0, .42)
    x += 5*np.exp(-((r-12.8)/1.9)**2)*top*np.sin(np.pi*t)**2
    y += 1.8*np.exp(-((r-9.6)/1.3)**2)*h*~top
    # Give the brows a shallow ledge just above the moving lids.
    ridge = np.exp(-((r-15.8)/1.5)**2) * top
    y -= 5*ridge*t**2
    x -= 14*ridge*t**2
    # Pinch two little nostrils into the nap.
    nostril = np.hypot((np.abs(side)-19)/6.2, (y-491)/7)
    y += 3*np.exp(-nostril**2)*smooth(x, 55, 32)
    x += (10*np.exp(-nostril**2)-1.5*np.exp(-((nostril-1.25)/.6)**2))*smooth(x, 55, 32)


    xyz = lambda x,y,s: np.column_stack(q(x,y,s))
    v = xyz(x,y,side)
    face = Solid(v, rings(len(row), count), w.id("head"), green)
    w.parts.append(face)
    face.face = lambda P: np.ones(len(P), bool)
    # Cross stitches over the dome, set into the centreline of the last loops.
    if thread is not None:
        ridge = face.v[::count]
        for i in range(49, 62, 3):
            normal = face.n[i*count]
            arc = np.linspace(-1, 1, 6)
            line = ridge[i] + K*(arc[:, None]*np.array([5, 0, 0]) + (1.2-3*arc**2)[:, None]*normal)
            w.yarn(line, np.full(len(arc), 1.45*K), thread, "head", up=normal, around=5)

    face.pattern = np.column_stack([r, c, side, y])
    nostril_felt = w.cloth(plain("494831"))
    face.lit = .28

    def paint(pattern):
        ring, height, lateral, level = pattern.T
        # Follow the roll down and back under each cheek. The last part
        # of the turn mixes the two dyes rather than cutting across the pad.
        rim = .19 + .52*smooth(ring, 6.8, 11.7)
        border = smooth(-height-rim, -.21, .19) * smooth(ring, 15.5, 14)
        jaw = border > .5
        ratio = w.cloths[cream]["base"] / w.cloths[green]["base"]
        tint = 1 + border[:,None]*(ratio-1)
        tint[jaw] /= ratio
        tint[ring < 3.65] = 1
        face.tint = tint
        hole = ((abs(lateral)-19)/4.6)**2+((level-492)/5.)**2
        olive = np.where((ring<11) & (hole<1), nostril_felt, green)
        return np.where(ring < 3.65, mouth, np.where(jaw, cream, olive))
    face.paint = paint
    def forehead(lateral, vertical):
        from trimesh import Trimesh
        mesh = Trimesh(v, face.t, process=False)
        vertical = np.array(vertical, float)
        for _ in range(30):  # Over the top of her head, slide down until the ray finds it.
            starts = xyz(lateral*0, vertical, lateral)
            at, ids, _ = mesh.ray.intersects_location(starts, np.tile([0,0,1.],(len(starts),1)), multiple_hits=False)
            missed = np.setdiff1d(np.arange(len(starts)), ids)
            if not len(missed):
                return at[np.argsort(ids)]
            vertical[missed] += 2
        raise ValueError("No forehead there")

    # Use the same edge loops for every sound. The corner of the mouth is
    # stationary when opening, but gathers towards the centre for vowels.
    def move(dx=0, dy=0, ds=0):
        return K*np.column_stack(np.broadcast_arrays(ds,-dy,dx,r)[:3])

    influence = smooth(r, 0, 4)*smooth(r, 13, 7)
    lip = influence*h
    jaw = smooth(r, 0, 4)*smooth(r, 15, 7)
    cheek = np.exp(-((r-10)/2.9)**2) * t**5
    fold = np.exp(-((r-6)/3.5)**2)*t**5
    upper, lower = lip*top, lip*~top
    # Roll the chin back under the muzzle. The floor turns up gradually
    # into the throat, with the most movement just behind the lip.
    drop = smooth(r, 0, 4)*smooth(r, 16, 9.5)*h*~top
    opened = move(14*jaw*h*~top, -4*upper + (36+5*smooth(r,6,10))*drop*(1-.64*t**2),
                  -8*influence*u)
    face.targets = {"jaw":opened,
                    "lip_up":move(-upper, -6*upper), "lip_down":move(0, 5*lower),
                    "press":move(3*lip, -10*lip + 2*upper-2*lower + 8*fold),
                    "bite":move(14*lower, 2*lower-5*fold),
                    "wide":move(2*fold, -3*fold, 7*influence*u),
                    "puff":move(-6*cheek, 0, 8*u*cheek),
                    "chin":move(-4*lower, -4*lower)}
    # Gather the whole lip into a forward-facing circle. The lining opens
    # out again behind the pursed lips. The outer cheek absorbs the gathers.
    for key, aperture, distance, opening in (("round_o", 17, 17, .50), ("pucker", 9, 9, .24)):
        radius = aperture + np.interp(r, [2,4,5,6,7,8,9,10,12], [5,0,0,2,7,14,24,37,62])
        depth = distance + np.interp(r, [2,3,4,5,6,7,8,9,10,12], [44,23,10,4,0,1,5,12,20,40])
        radial = xyz(depth + 3*t*t, 538-radius*c, radius*u)
        gather = smooth(r, .8, 3.8)*smooth(r,12.6,7.2)
        face.targets[key] = (radial-v-opening*opened)*gather[:,None] + move(2*cheek,2*cheek,-9*cheek*u)
    for name, push in [("smile", move(1*fold, -5*fold, 1*u*fold)),
                       ("frown", move(-4*fold, 33*fold-9*lip, -5*u*fold)),
                       ("cheek", move(-3*cheek, -8*cheek, 1*u*cheek))]:
        for end, sign in (("l",-1), ("r",1)):
            face.targets[name+"_"+end] = push*smooth(sign*side,-8,8)[:,None]
    dome = np.exp(-((y-449)/17)**2 - (side/30)**2)*smooth(x,125,90)
    face.targets["furrow"] = move(dome*(11*np.exp(-((np.abs(side)-8)/4.8)**2)-6), 4*dome)
    face.targets["raise"] = move(1.6*dome*np.cos(y*.36), -4*dome)
    face.targets["scrunch"] = move(0,-5*np.exp(-((r-9)/2.2)**2)*top*h)
    def blush(P):
        along, down, across = px(P)
        rose = np.exp(-((along-92)/19)**2-((down-498)/17)**2-((np.abs(across)-70)/16)**2)
        # The same two pinches as the furrow shape, shaded only as they close.
        folds = np.exp(-((down-449)/14)**2-((np.abs(across)-8)/3.9)**2)*smooth(along,125,90)
        return np.column_stack([rose, folds, rose*0, rose*0+1])

    # The tongue rides up the floor of the mouth. Keep it behind the lip
    # when closed. A central valley divides the two padded halves.
    a,b = np.meshgrid(np.linspace(-1.55,1.55,24), np.arange(48)*(2*np.pi/48),indexing="ij")
    a,b = a.ravel(),b.ravel()
    tx, ty, tz = np.sin(a), np.cos(a)*np.cos(b), np.cos(a)*np.sin(b)
    def tongue(opening):
        sx = 27*tx
        along = 73+17*tz + 3*np.exp(-(sx/3.3)**2)
        level = 537 + opening*(14-7*tz) - (4+opening*7)*ty
        level += 4*np.exp(-(sx/3.6)**2)*(1-tx**2)
        return xyz(along,level,sx)
    tip = Solid(tongue(0),rings(24,48),w.id("head"),pink)
    if np.mean(tip.n[:,0]*tx)<0:
        tip.t = tip.t[:,::-1]
        tip.n = mesh_normals(tip.v,tip.t)
    tip.lit = .60
    crease = w.cloth(plain("a24a54"))
    tip.pattern = np.column_stack([tx,ty,tz])
    tip.paint = lambda a: np.where((np.abs(a[:,0]) < .047) & (a[:,1] > -.18) & (a[:,2] < .50), crease, pink)
    tip.face = face.face
    def tuck(back, drop):
        return np.tile([0.,-drop*K,back*K], (len(tip.v),1))
    tip.targets = {"jaw":tongue(1)-tip.v, "press":tuck(6,-6),
                   "bite":tuck(12,4), "round_o":tuck(4,10)*(1+.55*ty-.45*tz)[:,None],
                   "pucker":tuck(5,9)*(1+.45*ty-.55*tz)[:,None],
                   "chin":tuck(5,-3)}
    tip.targets["small"] = tuck(10, 5)
    # Leave a short central gap, with the sides meeting as for MM.
    pinch = smooth(t, .10, .47)
    face.targets["small"] = move(0, -5*lip+7*fold + (4*upper-6*lower)*pinch)
    w.parts.append(tip)

    # The jaw joint carries the chin. Remove its swing from the sculpted
    # opening so driving both with the same control hits the original target.
    weight = jaw*h*~top
    face.j[:,1] = w.id("jaw")
    face.w[:,0], face.w[:,1] = 1-weight, weight
    angle = .18  # FaceRig.JAW
    pivot = w.at("jaw")
    co = 1-weight+weight*np.cos(angle)
    si = weight*np.sin(angle)
    denom = co*co + si*si
    def unswing(points):
        result = points-pivot
        a, b = result[:,1:].T.copy()
        result[:,1] = (a*co-b*si)/denom
        result[:,2] = (a*si+b*co)/denom
        return result+pivot
    face.targets["jaw"] = unswing(v+opened)-v

    def morphs(P,N,J):
        return {name:np.zeros_like(P) for name in (*face.targets, "blink_l", "blink_r")}
    return morphs, blush, forehead

def eyelids(w, center, forward, radius, name, felt, dark):
    """Latitudes of a sphere, hinged on the same axis as the eye.
    Each lip rounds back inside the globe. The upper one passes over the
    lower one, so a blink can settle without catching on the other edge.
    """
    up = np.array([0.,1.,0.])
    right = np.cross(forward, up)
    for sign, bone, depth, start in [(1,"lid_",1.12,.11),(-1,"under_",1.075,.35)]:
        hinge = w.id(bone+name)
        def shell(profile, cloth):
            latitude = np.linspace(-1.56,1.56,33)
            a, _ = np.meshgrid(latitude, np.arange(len(profile)))
            beta, size = np.array(profile).T
            along = np.sin(a)
            vertical = np.cos(a)*np.cos(beta[:,None])*sign
            ahead = np.cos(a)*np.sin(beta[:,None])
            normal = (along[...,None]*right+vertical[...,None]*up+ahead[...,None]*forward)
            v = center+radius*(normal*size[:,None,None]).reshape(-1,3)
            n = len(latitude)
            i = np.arange(n*(len(profile)-1))
            i = i[i%n != n-1]
            t = np.vstack([np.stack([i,i+n,i+1],1),np.stack([i+1,i+n,i+n+1],1)])
            p = Solid(v,t if sign<0 else t[:,::-1],hinge,cloth)
            p.face = lambda P: np.ones(len(P),bool)
            p.lit = .9
            w.parts.append(p)
            return p

        profile = [(angle,depth) for angle in np.linspace(-2.15,start-.14,16)]
        profile += [(start-.08,depth+.016),(start-.03,depth+.012),
                    (start,depth-.014),(start+.015,depth-.05),(start-.01,.97)]
        shell(profile,felt)
        if sign>0:
            # A line of dark yarn follows the arc of the upper lid. Tuck it
            # beneath the rim while the eyes are open.
            arc = np.linspace(0,2*np.pi,8)
            cord = shell([(start-.015+.061*np.sin(a),depth+.017+.060*np.cos(a)) for a in arc], dark)
            offset = cord.v-center
            cord.targets = {"blink_"+name: offset*.12}
            cord.v -= offset*.12
