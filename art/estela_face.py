"""Estela's face, lofted from the lining of the mouth out to the nape.
Measurements are in the pixel space of the side drawing, as in estela.py.
"""
import numpy as np
from scipy.ndimage import gaussian_filter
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


EYE_AT = (104, 459, 40); EYE_SIZE = 24.5  # Along, down, side, in the drawing's pixels.


def head_form(P):
    """The head as the expressions sheet draws it: soft balls of stuffing run together. Negative inside."""
    Q = P*np.array([1, 1, 0]) + np.abs(P)*np.array([0, 0, 1])
    def ball(c, e):
        q = (Q-np.array(c, float))/np.array(e, float)
        k = np.linalg.norm(q, axis=1)
        return k*(k-1)/np.maximum(np.linalg.norm(q/np.array(e, float), axis=1), 1e-6)
    def join(a, b, k):
        m = np.clip(.5+.5*(b-a)/k, 0, 1)
        return b + (a-b)*m - k*m*(1-m)
    crown = ball((146, 462, 0), (57, 76, 74))
    snout = ball((63, 501, 0), (52, 39, 59))
    jaw = ball((82, 523, 0), (60, 44, 63))
    cheek = ball((110, 503, 54), (36, 31, 31))
    bridge = ball((92, 474, 0), (33, 34, 19))
    d = join(crown, join(snout, bridge, 12), 20)
    d = join(d, jaw, 9)
    d = join(d, cheek, 16)
    # A felt cup holds each eye from behind, with its rim highest above.
    e = Q-np.array(EYE_AT, float)
    far = np.linalg.norm(e, axis=1)
    way = np.array([-.66, .36, .66]); way /= np.linalg.norm(way)
    cup = np.maximum(far-(EYE_SIZE+9.5), e@way-2.5)
    d = join(d, cup, 7)
    hollow = EYE_SIZE+2-np.linalg.norm(e-np.array([0, -1.4, 0]), axis=1)
    d = -join(-d, -hollow, 3)
    return d


def settle(x, y, side, amount, count):
    """Pulls the face's loops onto the head form and spreads them evenly over it."""
    P = np.column_stack([x, y, side])
    start = P.copy()
    move = amount > 1e-3
    def pull(P):
        for _ in range(7):
            A = P[move]; d = head_form(A); g = np.column_stack([head_form(A+o)-d for o in np.eye(3)*.25])/.25
            P[move] = A - np.clip(d, -12, 12)[:, None]*g/np.maximum((g*g).sum(1), .25)[:, None]
        return P
    P = pull(P)
    for _ in range(14):
        G = P.reshape(-1, count, 3)
        near = (np.roll(G, 1, 1)+np.roll(G, -1, 1))/4 + (np.concatenate([G[:1], G[:-1]])+np.concatenate([G[1:], G[-1:]]))/4
        P = pull(P + .5*amount[:, None]*(near.reshape(-1, 3)-P))
    return (start + amount[:, None]*(P-start)).T


def make_face(w, K, q, px, green, cream, mouth, pink, thread=None):
    # Each row describes a closed loop. Top, bottom, height at the corner,
    # distance back at top, bottom and corner, half span. The turn at 5 is
    # doubled back very slightly into itself to keep the lips sealed.
    guides = np.array([
        [524, 525, 524,  88,  88,  89,  1],
        [508, 541, 522,  86,  87,  96, 27],
        [515, 545, 521,  67,  68,  99, 40],
        [526, 539, 520,  50,  50, 101, 45],
        [533, 534, 519,  40,  40, 103, 47],
        [535, 531, 519,  33,  33, 102, 49],
        [532, 535, 518,  27,  32,  98, 51],
        [529, 543, 517,  23,  31,  91, 55],
        [521, 551, 515,  18,  33,  84, 61],
        [507, 558, 513,  18,  40,  81, 69],
        [489, 563, 511,  24,  53,  86, 76],
        [473, 566, 509,  34,  70,  95, 80],
        [460, 567, 507,  49,  90, 105, 82],
        [449, 568, 505,  66, 102, 116, 82],
        [438, 568, 503,  82, 112, 126, 80],
        [416, 568, 501,  96, 123, 135, 82],
        [395, 566, 498, 114, 134, 146, 86],
        [380, 563, 496, 138, 144, 157, 86],
        [392, 558, 496, 164, 153, 166, 78],
        [420, 552, 500, 183, 161, 174, 62],
        [466, 542, 506, 194, 168, 181, 40],
        [514, 516, 515, 186, 173, 180,  1],
    ], float)
    count = 112
    # Twice the radial resolution over the turn from lining to cheek.
    regular = np.linspace(0, len(guides)-1, 64)
    row = np.sort(np.r_[regular, (regular[12:30]+regular[13:31])*.5])
    r, theta = np.meshgrid(row, np.arange(count)*(2*np.pi/count), indexing="ij")
    r, theta = r.ravel(), theta.ravel()
    u, c = np.sin(theta), np.cos(theta)
    t, h = np.abs(u), np.abs(c)
    top = c > 0
    up, down, corner, nose, chin, edge, width = CubicSpline(np.arange(len(guides)), guides)(r).T
    side = (width-3*np.exp(-((r-6)/2.0)**2))*u
    # The two lips meet on a shallow arc. Keep the seam at the back of
    # the roll. Its ends turn into the dimples well inside the cheeks.
    y = corner + (np.where(top, up, down)-corner)*h**(1.8-.8*smooth(r,5,8)-.25*smooth(r,11.5,14)*smooth(r,19.5,17.5)*top)
    center = np.where(top, nose, chin)
    x = center + (edge-center)*t**2.15
    # Sweep the upper loops over the bulb, back into the crease beside it,
    # then forward over the pad below the eye. The lower loops turn under
    # the same pad to make the chin.
    bulb = np.exp(-((r-9.4)/2.54)**2)*top
    valley = np.exp(-((t-.79)/.17)**2)
    x += 17*valley*bulb*h
    y += 10*t**3*bulb*h
    y -= 13*np.exp(-((r-10)/2.15)**2)*t**10*h*top
    x -= 7*np.exp(-((r-10)/2.4)**2)*h*t**4*~top
    y += 6*np.exp(-((r-10)/2.4)**2)*t**4*h*~top
    # Wrap the cheek around the end of the smile, leaving a soft dimple.
    pad = np.exp(-((r-9.5)/2.2)**2)*t**7
    x -= 3*pad
    y -= 3*pad
    y += 6*pad*smooth(-c, -.1, .48)
    x += 1.5*np.exp(-((r-6.2)/1.25)**2)*t**7
    y += 2*bulb*t*t*h
    # The centre of the snout projects past the cheeks. Bring its sides
    # in under the nostrils, then sweep the crease round the smile.
    furrow = np.exp(-((t-.80)/.125)**2-((r-9.6)/2.5)**2)*top*h
    side -= 8*furrow*u
    y -= 10*furrow
    x -= 8*bulb*np.sin(np.pi*t)**2
    x += 15*np.exp(-((r-8.1)/4.8)**2)*t**4
    x += 9*np.exp(-((r-6.7)/2.4)**2)*t**3
    # A cushion leaves the smile in a hollow instead of a sharp point.
    plump = np.exp(-((r-9.6)/1.85)**2)*t**6
    x -= 7*plump
    y += 5*plump
    y -= 5*np.exp(-((r-8.4)/1.85)**2)*t**3
    x -= 4*np.exp(-((r-8)/1.8)**2)*h*~top
    y += 3*np.exp(-((r-10.8)/2.2)**2)*h*~top
    # Relax the two directions of the mesh around the turned corners.
    def soften(field):
        coarse = field.reshape(-1,count)[np.searchsorted(row, regular)]
        blurred = gaussian_filter(coarse, (2.6,1.9), mode=("nearest","wrap"))
        blurred = CubicSpline(regular, blurred)(row)
        return field + smooth(t,.38,.9)*smooth(r,4.8,8.5)*(blurred.ravel()-field)
    side, x, y = map(soften, (side,x,y))
    # Roll the cream edge just below the lip.
    roll = np.exp(-((r-7.45)/1.4)**2)*h*~top
    x -= 7*roll*t**1.4
    y -= 3.5*roll
    y -= 3*np.exp(-((r-7)/2.3)**2)*t**5
    x -= 4*np.exp(-((r-10.2)/2.0)**2)*t**9
    # The smile ends under the cheek. Carry its outer edge back towards
    # the hinge so that it doesn't mask the opening in profile.
    wrap = np.exp(-((r-8.7)/3.1)**2)*t**5
    x += 15*wrap
    y += 4*wrap
    # Round the rim on the cheek side of the crease.
    x -= 5*np.exp(-((r-9.1)/1.55)**2)*t**8
    # Pull the lining inside the dimple as the cheeks rise.
    side -= 6*smooth(r,0,3)*smooth(r,5.6,3)*u*t**5
    # Grow a pair of round cheek pads outside the smile. Keep the
    # snout narrow and tuck the very ends of the seam behind the pads.
    roundness = np.exp(-((r-12.1)/3.0)**2)*t**1.5*smooth(r,6,9)
    side += 6*roundness*u*(1+.55*c)
    x -= 10*np.exp(-((r-10.8)/2.1)**2)*t**6
    y -= roundness*c*np.where(top,21,10)
    y += 2.8*np.exp(-((r-9)/2.3)**2)*t**6*smooth(r,6,9)
    # Puff the cheeks out above and below the corner, so they never end in a point.
    side *= 1 + .10*np.exp(-((t-.84)/.13)**2)*smooth(r,7.5,10)*smooth(r,16,13)
    # The bridge rises between the globes. The dome behind them stays broad.
    shelf = np.exp(-((r-12.7)/2.1)**2)*top*smooth(r,16,13)
    x += 16*shelf*np.sin(np.pi*t)**2
    y += 8*shelf*np.sin(np.pi*t)**2
    # Recess the sockets behind the eyes, keeping the centre of the
    # bridge on the rising line from the nose.
    socket = np.exp(-((np.abs(side)-45)/28)**2-((y-458)/26)**2)
    x += 20*socket*top*smooth(r,10,13)*smooth(r,17,15)
    # Keep the cheek full underneath the temples.
    temple = smooth(r,10,14)*smooth(r,20,17)*top
    y += 6*temple*np.exp(-((x-139)/22)**2)*h
    # Cut a notch for each globe, open to the front and to the side, so that
    # the whole round eye shows from both. Felt comes up to its edge.
    off = np.abs(side)
    rim_ = smooth(r,10,12)*smooth(r,18.5,17)*top
    beside = np.maximum(off-(35+60*smooth(np.hypot(x-117,(y-459)*.96),20,48)),0)
    side -= .92*rim_*beside*np.sign(side)
    ahead = np.maximum(125-99*smooth(np.hypot((off-46)*.9,y-459),19,58)-x,0)
    x += .92*rim_*ahead*smooth(off,20,34)
    # Ease the edge of the notch into a soft fold around the eye.
    near = np.sqrt((x-117)**2+(y-459)**2+(np.abs(side)-38.5)**2)
    fold_ = rim_*np.exp(-((near-36)/17)**2)
    x, y, side = (v+fold_*(gaussian_filter(v.reshape(-1,count),(2.2,2.2),mode=("nearest","wrap")).ravel()-v) for v in (x,y,side))
    # Take the cheek back towards the hinge. The jaw turns up inside
    # the pad, leaving the dark lining visible in profile.
    x += 23*np.exp(-((r-9.5)/3.25)**2)*t**4
    x += 10*np.exp(-((r-6.8)/2.5)**2)*h*t**2
    # Carry the round of the nose down to the lip. Build the volume
    # above the closed seam so that opening the jaw leaves it intact.
    cushion = np.exp(-((r-9.8)/1.9)**2)*h*top
    y -= 4*cushion
    x -= 1.5*cushion*smooth(r,8,10)
    # Carry one even arc across the closed seam. Apply the same bend
    # to both lips through the contact patch, then turn the corners up
    # beneath the cheek pads.
    span = np.abs(side)
    turn = smooth(r,2,5)*smooth(r,12,9)
    smile_arc = -4 + 8*smooth(span,22,48) - 10*smooth(span,47,72)
    y += turn*smile_arc
    # Bring the lower roll out to meet the nose. Sweep the chin back
    # underneath it, tapering the cream towards either end.
    lower_roll = h*~top*np.exp(-((r-7.1)/1.12)**2)
    contact = np.exp(-((r-5.7)/.93)**2)*h**2
    gather = smooth(r,2,5)*smooth(r,11,8)
    bow = np.exp(-((r-8.4)/1.6)**2)*h*~top
    rim = 3*lower_roll + 5*contact + 19*gather*t**2
    x -= rim
    y -= 2*lower_roll
    x += 2*bow
    y += 1.5*bow
    side += 6*gather*u*h**2
    dimple = np.exp(-((r-10.1)/1.65)**2)*t**8
    x -= 13*dimple
    y += 5*dimple
    x += 4*np.exp(-((r-9.1)/1.6)**2)*top*np.sin(np.pi*t)**2
    # Carry the pad round the tucked corner instead of letting the
    # cream run out across the full width of the jaw.
    cap = np.exp(-((r-9.5)/1.95)**2)*t**6
    x -= 8*cap
    y += 4*cap
    corner_lift = 5*smooth(x,53,101)*smooth(r,2,5)*smooth(r,10.5,8)
    y -= 3*bow*t**2 + corner_lift
    chin_pad = np.exp(-((r-10.8)/2.25)**2)*h*~top
    y -= 5*chin_pad
    side -= 5*chin_pad*u
    # Round the chin from side to side, so it is a bowl and not a slab.
    bowl = np.exp(-((r-10)/2.3)**2)*~top*np.sqrt(h)*t**2
    x += 19*bowl
    y -= 6*bowl
    # The muzzle is a big ball well out in front of the eyes.
    reach = 6*smooth(r,14,9)
    x -= reach

    # Lay the lips round the front of a ball and carry the smile up to
    # the cheeks. Both lips take the same move, so the seam stays shut.
    def seam(v): 
        line = v.reshape(-1,count)[np.argmin(np.abs(row-5.2))]
        return np.tile((line+np.roll(line[::-1],count//2+1))/2, len(row))
    ahead_, out_ = (94-seam(x))/74, np.abs(seam(side))/58
    swell = 1/np.maximum(np.hypot(ahead_, out_), .3)
    lips = smooth(r,1,4.5)*smooth(r,12,8.5)
    grown = np.abs(seam(side))*swell
    x += lips*(94-seam(x))*(1-swell)
    x -= lips*14*smooth(x,30,95)
    side += lips*np.sign(side)*(grown-np.abs(seam(side)))
    y += lips*(2-12*(np.minimum(grown,58)/58)**2.4)
    x, y, side = settle(x, y, side, smooth(r,7.3,9.6)*smooth(r,21,19.5), count)
    # Measure the dimple on the sloping bulb before pushing it in.
    # The tint follows the floor of the hollow even when it foreshortens.
    pit = np.sqrt(((np.abs(side)-23.5)/7.5)**2 + ((x-18)/12)**2 + ((y-497)/8)**2)
    relief = (8.5*np.exp(-pit**2)-2*np.exp(-((pit-1.23)/.54)**2))*top
    y += .55*relief
    x += .84*relief

    xyz = lambda x,y,s: np.column_stack(q(x,y,s))
    v = xyz(x,y,side)
    face = Solid(v, rings(len(row), count), w.id("head"), green)
    w.parts.append(face)
    face.face = lambda P: np.ones(len(P), bool)
    # Cross stitches over the dome, set into the centreline of the last loops.
    if thread is not None:
        ridge = face.v[::count]
        for i in np.searchsorted(row, regular[49:62:3]):
            normal = face.n[i*count]
            arc = np.linspace(-1, 1, 6)
            line = ridge[i] + K*(arc[:, None]*np.array([5, 0, 0]) + (1.2-3*arc**2)[:, None]*normal)
            w.yarn(line, np.full(len(arc), 1.45*K), thread, "head", up=normal, around=5)

    face.pattern = np.column_stack([r, c, pit])
    face.lit = .28

    def paint(pattern, pose=face, lining=3.6):
        ring, height, hollow = pattern.T
        # Follow the roll down and back under each cheek. The last part
        # of the turn mixes the two dyes rather than cutting across the pad.
        rim = -.16 + .58*smooth(ring, 8.2, 12)
        border = smooth(-height-rim, -.31, .27) * smooth(ring, 15.5, 14)
        if pose is not face:
            # Let the cream lip climb at the corners of a pucker. Feather
            # it up into the green pad on the way back to the cheek.
            rim = -.09 + .43*smooth(ring, 5.8, 8.2) - .18*smooth(ring, 8.2, 10.4)
            lip = smooth(-height-rim, -.49, .42)
            border += (lip-border)*smooth(ring,12.4,10.2)
        jaw = border > .5
        ratio = w.cloths[cream]["base"] / w.cloths[green]["base"]
        tint = 1 + border[:,None]*(ratio-1)
        tint[jaw] /= ratio
        tint[ring < lining+.05] = 1
        tint *= (1-.96*smooth(hollow,1.37,.24))[:,None]
        pose.tint = tint
        return np.where(ring < lining, mouth, np.where(jaw, cream, green))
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

    # Use the same edge loops for every sound.
    def move(dx=0, dy=0, ds=0):
        return K*np.column_stack(np.broadcast_arrays(ds,-dy,dx,r)[:3])

    influence = smooth(r, 0, 4)*smooth(r, 13, 7)
    lip = influence*h
    jaw = smooth(r, 0, 4)*smooth(r, 15, 7)
    cheek = np.exp(-((r-10)/2.9)**2) * t**5
    fold = np.exp(-((r-6)/3.5)**2)*t**5
    upper, lower = lip*top, lip*~top
    droop = np.exp(-((r-7)/5.0)**2)*smooth(r,0,3)*smooth(r,16,11)*t**2.4
    # Roll the chin back under the muzzle. The floor turns up gradually
    # into the throat, with the most movement just behind the lip.
    drop = smooth(r, 0, 4)*smooth(r, 15.7, 9.3)*h*~top
    # Unfold the cheek around the open jaw so the mouth is visible
    # from the side as well as from the front.
    unfold = 2*dimple + 2*cap
    opened = move(rim - 19*gather*t**2 - 2*bow + unfold + 13*jaw*h*~top + 3*wrap - 7*drop*smooth(r,6,9),
                  -turn*smile_arc + 2*lower_roll - 1.5*bow + corner_lift - 5*upper*h**2
                  + 5*chin_pad - 4*wrap + (46-5*smooth(r,6,10))*drop*(1-.25*t**4)*np.maximum(h,.05)**-.35,
                  2*influence*u + 2*gather*u*t**2 + 2*chin_pad*u)
    # Let the lining climb the sides behind the tongue.
    lining = smooth(r,0,2)*smooth(r,5.5,2.2)
    wall = smooth(r,0,1)*smooth(r,3.4,1.4)*t**3
    opened += move(-10*lining*h - (27+19*c)*wall, -7*lining*c + 10*wall,
                   8*lining*u - 19*wall*u)
    # A separate closed seam for the sad chin. The same arc runs through
    # both lips. Curve its ends down, then turn them back into the cheeks.
    def pout_curve(values):
        return CubicSpline(np.arange(3, 12), values)(np.clip(r,3,11))
    span = pout_curve([36,37,39,41,45,53,62,71,78])
    nose = pout_curve([49,32,23,17,14,12,11,18,34])
    chin = pout_curve([49,32,22,14,12,19,32,45,60])
    depth = np.where(top,nose,chin)
    depth += (pout_curve([84,78,75,73,69,68,73,82,92])-depth)*t**2.4
    level = 515 + (22-29*smooth(r,7.1,11.1))*t**2.35 + h*np.where(top,
        pout_curve([-5,0,1,0,-3,-8,-16,-30,-43]),
        pout_curve([6,0,-1,2,8,18,29,38,44]))
    # A few shallow compression folds in the pad directly under the roll.
    fold_chin = np.exp(-((r-8.15)/1.23)**2)*h**4*~top
    depth += fold_chin*(1.6*np.cos(4*(r-8.4)+t*t)+1.3*np.cos(.38*span*u))
    # The cream tucks into the dimple. Gather the chin vertically
    # below the lip, easing out under the round cheek.
    depth += 3.5*fold_chin*np.cos(span*u*.30)
    depth -= 10*t**5*np.exp(-((r-8.3)/1.62)**2)
    level += 4*t**3*~top*np.exp(-((r-8.4)/1.34)**2)
    blend = smooth(r,1.5,3.8)*smooth(r,11.9-2.8*h*top,7.3)
    # Relax the two ends into the pads. Leave the centre of the roll
    # and the nostrils alone so the seam stays closed and crisp.
    sad = move(depth-x,level-y,span*u-side)*blend[:,None]
    rounded = gaussian_filter((v+sad).reshape(-1,count,3), (3.8,3.0,0),
                              mode=("nearest","wrap","nearest")).reshape(-1,3)
    sad += (rounded-v-sad)*(smooth(t,.48,.95)*smooth(r,4,6)*smooth(r,13,10))[:,None]
    # The mood also drives the shared frown and lower lip. Absorb their
    # motion here so neither that frown nor any sound needs to change.
    frown = move(-4*fold, 48*droop-19*lip, -26*u*droop)
    pout = (sad-.92*frown-.10*move(0,5*lower))/.90
    face.targets = {"jaw":opened,
                    "lip_up":move(-upper, -5*upper), "lip_down":move(0, 5*lower),
                    "press":move(3*lip, -10*lip + 2*upper-2*lower + 8*fold),
                    "bite":move(14*lower, 2*lower-5*fold),
                    "wide":move(2*fold, -3*fold, 7*influence*u),
                    "puff":move(-6*cheek, 0, 8*u*cheek),
                    "chin":pout,
                    # A nervous wobble. Both lips ride the same wave, so they stay shut.
                    "wave":move(0, 5.5*smooth(r,2,5)*smooth(r,12,8)*np.sin(side*(1.6*np.pi/58))*smooth(np.abs(side),60,40))}
    for name, push in [("smile", move(1*fold, -3.5*fold, 1*u*fold)),
                       ("frown", frown),
                       ("cheek", move(-3*cheek, -8*cheek, 1*u*cheek))]:
        for end, sign in (("l",-1), ("r",1)):
            face.targets[name+"_"+end] = push*smooth(sign*side,-8,8)[:,None]
    # Lift the blush with the cheek without projecting the silhouette.
    pad = np.exp(-((x-100)/41)**2-((y-502)/29)**2-((np.abs(side)-78)/29)**2)
    face.targets["wave"] += move(-4*pad, -2*pad, 3*u*pad)
    dome = np.exp(-((y-449)/17)**2 - (side/30)**2)*smooth(x,125,90)
    face.targets["furrow"] = move(dome*(11*np.exp(-((np.abs(side)-8)/4.8)**2)-6), 4*dome)
    face.targets["raise"] = move(1.6*dome*np.cos(y*.36), -4*dome)
    # Push the soft cheek pad up against the lower lid when she laughs.
    lift = np.exp(-((x-92)/32)**2-((y-490)/22)**2-((np.abs(side)-59)/27)**2)
    face.targets["scrunch"] = move(-7*lift, -5*np.exp(-((r-9)/2.2)**2)*top*h - 15*lift, 3*lift*u)
    def blush(P):
        along, down, across = px(P)
        # Wrap each patch onto the front of the cheek so its inner half
        # stays visible past the snout in a three-quarter portrait.
        rose = np.exp(-((along-88)/24)**2-((down-496)/21)**2-((np.abs(across)-73)/23)**2)
        rose *= smooth(along, 47, 65)
        # The same two pinches as the furrow shape, shaded only as they close.
        folds = np.exp(-((down-449)/14)**2-((np.abs(across)-8)/3.9)**2)*smooth(along,125,90)
        # Fade from the second wool layout back to the resting one
        # where the cheeks stop gathering. Both use the same dye border.
        crease = smooth(along,156,112)*smooth(down,454,486)
        # A narrow strip on the exposed lower roll, measured at rest.
        level = down + .0058*across**2
        pout = smooth(along, 25+.010*across**2, 19+.010*across**2)
        pout *= smooth(level,529,532)*smooth(level,537,534)*smooth(abs(across),29,20)
        # The former dimples roll into the light as the lip turns down.
        # Reserve the bottom quarter of this mask for releasing their AO.
        pad = smooth(along,116,82)*smooth(level,504,527)*smooth(level,566,544)
        return np.column_stack([rose, folds, crease, 1-.25*pad-.75*pout])

    # The tongue rides up the floor of the mouth. Keep it behind the lip
    # when closed. A central valley divides the two padded halves.
    a,b = np.meshgrid(np.linspace(-1.55,1.55,24), np.arange(48)*(2*np.pi/48),indexing="ij")
    a,b = a.ravel(),b.ravel()
    tx, ty, tz = np.sin(a), np.cos(a)*np.cos(b), np.cos(a)*np.sin(b)
    def tongue(opening):
        sx = 27*tx
        along = 67+(20+opening*7)*tz + opening*2 + 3*np.exp(-(sx/3.3)**2)
        level = 536 + opening*(14-15*tz) - (4+opening*14)*ty
        level -= opening*6*np.maximum(-ty,0)**2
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
                   "bite":tuck(12,4), "round_o":tuck(8,1)*(1+.16*ty-.14*tz)[:,None],
                   "pucker":tuck(15,7)*(1+.14*ty-.10*tz)[:,None],
                   "chin":tuck(5,-3)}
    tip.targets["small"] = tuck(10, 5)
    # Leave a short central gap, with the sides meeting as for MM.
    pinch = smooth(t, .10, .47)
    gap = (1-pinch)*(3*lower-3*upper)
    face.targets["small"] = move(0, -5*lip+7*fold + (4*upper-6*lower)*pinch + gap)
    w.parts.append(tip)

    # The jaw joint carries the chin. Remove its swing from the sculpted
    # opening so driving both with the same control hits the original target.
    weight = jaw*h*~top
    face.j[:,1] = w.id("jaw")
    face.w[:,0], face.w[:,1] = 1-weight, weight
    angle = .18  # FaceRig.JAW
    pivot = w.at("jaw")
    def unswing(points, amount=1):
        co = 1-weight+weight*np.cos(angle*amount)
        si = weight*np.sin(angle*amount)
        denom = co*co + si*si
        result = points-pivot
        a, b = result[:,1:].T.copy()
        result[:,1] = (a*co-b*si)/denom
        result[:,2] = (a*si+b*co)/denom
        return result+pivot
    face.targets["jaw"] = unswing(v+opened)-v

    # For rounded speech, loft from inside the mouth over the rolled rim
    # and along the entire muzzle. The sides recede faster than the bridge
    # and chin. Join the cheek behind the smile, with no corner left over.
    stations = np.arange(2, 15)
    def profile(values):
        return CubicSpline(stations, values)(np.clip(r, 2, 14))
    for key, radius, opening in (("round_o", 18, .50), ("pucker", 11, .24)):
        gather = (18-radius)*smooth(r,11,6)
        span = profile([29,23,19,18,22,30,38,44,50,56,64,73,80])-gather
        bridge = profile([489,494,498,499,496,490,482,473,464,457,453,449,443])+gather
        chin = profile([545,540,536,535,538,544,550,556,562,567,570,570,568])-gather
        corner = profile([517,517,517,517,517,517,516,515,514,513,511,509,507])
        level = corner + h*(np.where(top,bridge,chin)-corner)
        level += (8 - 1.1*(radius/18)**2*c)*smooth(r,11,6)
        front = profile([55,31,18,11,8,9,11,16,25,37,53,72,91])-gather*.76
        underneath = profile([55,32,18,10,6,10,22,33,42,54,68,88,105])-gather*.76
        flank = profile([59,34,20,12,9,15,24,36,51,67,84,101,118])-gather*.76
        depth = np.where(top,front,underneath) + .5*reach
        depth += (flank+.5*reach-depth)*t**2
        # Ease the join between the two halves into one curved section.
        depth -= 4*t**4*np.exp(-((r-10)/2.7)**2)
        depth -= 2*np.exp(-((r-5.8)/1.6)**2)
        # Roll a lip around the aperture, then tuck the outer edge of
        # the bulb into the hollow on the inside of each cheek.
        lip_roll = np.exp(-((r-6.25)/1.1)**2)
        depth -= (1.5+2*t*t)*lip_roll
        depth += 3*smooth(r,8,6)
        depth -= 5*np.exp(-((r-8.4)/1.35)**2)*smooth(c,-.6,.2)
        curl = np.exp(-((r-6.7)/1.35)**2)
        level += 4*curl*h*~top
        level += 7*t**4*np.exp(-((r-8.6)/1.65)**2)
        depth += 6*np.exp(-((r-8.15)/1.22)**2)*smooth(-c,-.3,.85)
        groove = np.exp(-((r-10.85)/1.12)**2)*t**3
        depth += 4*groove + 9*smooth(r,13,9)
        level -= 4*groove
        tube = xyz(depth,level,u*span)
        # Preserve the nostrils and the brow shelf, blending later at the
        # sides where the former smile has the most distance to travel.
        amount = smooth(r,.4,1.9)*smooth(r,15-3*top*h,10.8-3.4*top*h)
        base = v+opening*face.targets["jaw"]
        lift = move(0, -6*top*h*np.exp(-((r-10)/2.0)**2))
        posed = base + lift + (unswing(tube,opening)-base-lift)*amount[:,None]
        face.targets[key] = posed-base
        if key == "round_o":
            # Lay a fresh set of curls over the gathered lip. Keep this
            # bake clear of the puppet so the two poses cannot cast shadows
            # on each other. Both round sounds share the same cloth.
            surface = posed + (tube-unswing(tube,opening))*amount[:,None]
            rolled = Solid(surface + [2,0,0], face.t, w.id("head"), green)
            rolled.pattern = face.pattern
            rolled.paint = lambda pattern: paint(pattern, rolled, 4.62)
            rolled.lit = .52
            face.second_pose = rolled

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
    for sign, bone, depth, start in [(1,"lid_",1.095,.23),(-1,"under_",1.075,.35)]:
        hinge = w.id(bone+name)
        def shell(profile, cloth):
            latitude = np.linspace(-1.56,1.56,33)
            a, _ = np.meshgrid(latitude, np.arange(len(profile)))
            beta, size = np.array(profile).T
            beta = beta[:,None]
            along = np.sin(a)
            vertical = np.cos(a)*np.cos(beta)*sign
            ahead = np.cos(a)*np.sin(beta)
            normal = (along[...,None]*right+vertical[...,None]*up+ahead[...,None]*forward)
            v = center+radius*(normal*size[:,None,None]).reshape(-1,3)
            n = len(latitude)
            i = np.arange(n*(len(profile)-1))
            i = i[i%n != n-1]
            t = np.vstack([np.stack([i,i+n,i+1],1),np.stack([i+1,i+n,i+n+1],1)])
            p = Solid(v,t if sign<0 else t[:,::-1],hinge,cloth)
            # Sweep the outer corners back around the sphere while open.
            # Bring them forward to meet across the full eye on a blink.
            back = 1.35*smooth(np.abs(a),.86 if sign > 0 else .43,1.55)
            # On closing, arch the seam high at centre and dip the ends.
            # The lower shell rises by the same amount under the dark yarn.
            bend = sign * (.44*along**2 - .10) * smooth(beta, start-.8, start-.05)
            shut = (along[...,None]*right + (sign*np.cos(a)*np.cos(beta+bend))[...,None]*up
                    + (np.cos(a)*np.sin(beta+bend))[...,None]*forward)
            # Let the wool follow the ball into both corners at rest.
            eased = beta + .32*along**2*smooth(beta, start-.7, start) * (sign > 0)
            open_lid = (along[...,None]*right + (sign*np.cos(a)*np.cos(eased))[...,None]*up
                        + (np.cos(a)*np.sin(eased)-back)[...,None]*forward)
            open_lid /= np.linalg.norm(open_lid,axis=2,keepdims=True)
            # Feather the thick welt back into the socket at each end.
            open_size = size[:,None,None] - smooth(abs(a),.42,1.15)[...,None] * np.maximum(size[:,None,None]-.99,0)
            offset = radius*(shut*size[:,None,None]-open_lid*open_size).reshape(-1,3)
            p.v = center+radius*(open_lid*open_size).reshape(-1,3)
            p.targets = {"blink_"+name: offset}
            p.n = mesh_normals(p.v,p.t)
            p.face = lambda P: np.ones(len(P),bool)
            p.lit = .9
            w.parts.append(p)
            return p

        profile = [(angle,depth) for angle in np.linspace(-2.15,start-.34,14)]
        profile += [(start-.24,depth+.02),(start-.16,depth+.055),(start-.08,depth+.065),(start-.03,depth+.04),
                    (start,depth-.014),(start+.015,depth-.05),(start-.01,.97)]
        if sign > 0:
            # Plush welt set back slightly from the opening.
            profile[-7:] = [(start-d, size) for d,size in (
                (.29,1.16), (.22,1.24), (.13,1.28), (.05,1.23),
                (0,1.13), (-.015,1.055), (.02,.97))]
        shell(profile,felt)
        if sign>0:
            # A line of dark yarn follows the arc of the upper lid. Tuck it
            # beneath the rim while the eyes are open.
            arc = np.linspace(0,2*np.pi,8)
            cord = shell([(start+.034+.071*np.sin(a),depth+.089+.066*np.cos(a)) for a in arc], dark)
            offset = cord.v+cord.targets["blink_"+name]-center
            cord.targets["blink_"+name] += offset*.21
            cord.v -= offset*.21
