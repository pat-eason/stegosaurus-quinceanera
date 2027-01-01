"""Estela's face, lofted from the lining of the mouth out to the nape.
Measurements are in the pixel space of the side drawing, as in estela.py.
"""
import numpy as np
from scipy.interpolate import CubicSpline
from workshop import Solid, mesh_normals, unit


def smooth(t, a, b):
    f = np.clip((t-a)/(b-a), 0, 1)
    return f*f*(3-2*f)


def rings(rows, count):
    a = np.arange(count*(rows-1))
    b = a + 1 - (a % count == count-1)*count
    return np.vstack([np.stack([a, a+count, b], 1),
                      np.stack([b, a+count, b+count], 1)])


def make_face(w, K, q, px, green, cream, mouth, pink):
    # Each row describes a closed loop. Top, bottom, height at the corner,
    # distance back at top, bottom and corner, half span. The turn at 5 is
    # doubled back very slightly into itself to keep the lips sealed.
    guides = np.array([
        [520, 521, 520, 104, 104, 104,  1],
        [509, 540, 519,  97,  97, 100, 28],
        [515, 546, 515,  72,  74,  96, 45],
        [525, 541, 514,  49,  49,  87, 53],
        [533, 535, 514,  35,  35,  83, 57],
        [535, 533, 514,  30,  30,  81, 58],
        [532, 535, 514,  25,  27,  79, 59],
        [526, 540, 513,  22,  27,  76, 61],
        [515, 546, 511,  21,  31,  72, 65],
        [501, 552, 509,  25,  42,  68, 70],
        [489, 556, 505,  36,  57,  67, 74],
        [479, 558, 501,  52,  73,  73, 77],
        [470, 558, 498,  67,  89,  85, 79],
        [459, 555, 495,  77, 103, 101, 79],
        [443, 550, 491,  80, 118, 118, 78],
        [423, 543, 486,  85, 135, 133, 76],
        [407, 534, 480,  95, 148, 146, 73],
        [397, 524, 472, 111, 157, 157, 68],
        [395, 512, 464, 128, 164, 165, 59],
        [401, 497, 459, 146, 170, 170, 45],
        [419, 478, 455, 163, 174, 174, 27],
        [450, 452, 451, 174, 175, 175,  1],
    ], float)
    count = 96
    row = np.linspace(0, len(guides)-1, 64)
    r, theta = np.meshgrid(row, np.arange(count)*(2*np.pi/count), indexing="ij")
    r, theta = r.ravel(), theta.ravel()
    u, c = np.sin(theta), np.cos(theta)
    t, h = np.abs(u), np.abs(c)
    top = c > 0
    up, down, corner, nose, chin, edge, width = CubicSpline(np.arange(len(guides)), guides)(r).T
    side = width*u
    # Parabolic smile line, easing to an elliptical section at the cheeks.
    power = 2 - smooth(r, 5, 11) - .48*smooth(r,12,16)*top
    y = corner + (np.where(top, up, down)-corner)*h**power
    center = np.where(top, nose, chin)
    x = center + (edge-center)*t**2.65
    # Narrow the bridge, leave a shelf under each globe. The sides of the
    # forehead sweep back from the eyes as the dome rises.
    x += 19*np.exp(-((r-13)/2.5)**2) * t**1.7 * h * top
    y += 12*np.exp(-((r-12)/2.5)**2) * np.sin(np.pi*t)**2 * top
    y -= 6*np.exp(-((r-10)/2)**2) * t**6
    # Pinch two little nostrils into the nap.
    nostril = np.hypot((np.abs(side)-21)/5, (y-500)/6)
    x += (6*np.exp(-nostril**2)-1.5*np.exp(-((nostril-1.25)/.6)**2))*smooth(x, 55, 32)

    xyz = lambda x,y,s: np.column_stack(q(x,y,s))
    v = xyz(x,y,side)
    face = Solid(v, rings(len(row), count), w.id("head"), green)
    w.parts.append(face)
    face.face = lambda P: np.ones(len(P), bool)
    face.pattern = np.column_stack([r, c])
    face.lit = .42

    def paint(pattern):
        ring, height = pattern.T
        jaw = (height < -.08 - .57*smooth(ring, 8, 14)) & (ring < 15)
        return np.where(ring < 3.65, mouth, np.where(jaw, cream, green))
    face.paint = paint
    def forehead(lateral, vertical):
        from trimesh import Trimesh
        mesh = Trimesh(v, face.t, process=False)
        starts = xyz(lateral*0, vertical, lateral)
        at, ids, _ = mesh.ray.intersects_location(starts, np.tile([0,0,1.],(len(starts),1)), multiple_hits=False)
        assert len(ids) == len(starts), (lateral, vertical, ids)
        return at[np.argsort(ids)]

    # Use the same edge loops for every sound. The corner of the mouth is
    # stationary when opening, but gathers towards the centre for vowels.
    def move(dx=0, dy=0, ds=0):
        return K*np.column_stack(np.broadcast_arrays(ds,-dy,dx,r)[:3])

    influence = smooth(r, 0, 4)*smooth(r, 13, 7)
    lip = influence*h
    jaw = smooth(r, 0, 4)*smooth(r, 15, 8)
    cheek = np.exp(-((r-10)/2.9)**2) * t**5
    fold = np.exp(-((r-6)/3.5)**2)*t**5
    upper, lower = lip*top, lip*~top
    opened = move(4*jaw*h*~top, -16*upper+40*jaw*h*~top)
    face.targets = {"jaw":opened,
                    "lip_up":move(-upper, -6*upper), "lip_down":move(0, 5*lower),
                    "press":move(3*lip, -8*lip + 2*upper-2*lower),
                    "bite":move(10*lower, -4*lower),
                    "wide":move(2*fold, -3*fold, 7*influence*u),
                    "pucker":move(-14*influence, 12*fold, -42*influence*u),
                    "puff":move(-6*cheek, 0, 8*u*cheek),
                    "chin":move(-4*lower, -4*lower)}
    for name, push in [("smile", move(1*fold, -9*fold, 2*u*fold)),
                       ("frown", move(-4*fold, 29*fold, -3*u*fold)),
                       ("cheek", move(-5*cheek, -7*cheek, 4*u*cheek))]:
        for end, sign in (("l",-1), ("r",1)):
            face.targets[name+"_"+end] = push*smooth(sign*side,-8,8)[:,None]
    dome = np.exp(-((y-430)/19)**2 - (side/30)**2)*smooth(x,125,90)
    face.targets["furrow"] = move(dome*(7*np.exp(-((np.abs(side)-7)/3.6)**2)-3))
    face.targets["raise"] = move(1.6*dome*np.cos(y*.36), -4*dome)
    face.targets["scrunch"] = move(0,-5*np.exp(-((r-9)/2.2)**2)*top*h)
    def blush(P):
        along, down, across = px(P)
        return np.exp(-((along-71)/19)**2-((down-498)/16)**2-((np.abs(across)-68)/16)**2)

    # The tongue rides up the floor of the mouth. Keep it behind the lip
    # when closed. A central valley divides the two padded halves.
    a,b = np.meshgrid(np.linspace(-1.55,1.55,24), np.arange(48)*(2*np.pi/48),indexing="ij")
    a,b = a.ravel(),b.ravel()
    tx, ty, tz = np.sin(a), np.cos(a)*np.cos(b), np.cos(a)*np.sin(b)
    def tongue(opening):
        sx = 28*tx
        along = 69+27*tz
        level = 537 + opening*(23-13*tz) - (5+opening*5)*ty
        level += 4*np.exp(-(sx/3.5)**2)*np.maximum(ty,0)
        return xyz(along,level,sx)
    tip = Solid(tongue(0),rings(24,48),w.id("head"),pink)
    if np.mean(tip.n[:,0]*tx)<0:
        tip.t = tip.t[:,::-1]
        tip.n = mesh_normals(tip.v,tip.t)
    tip.lit = .82
    tip.face = face.face
    tip.targets = {"jaw":tongue(1)-tip.v}
    w.parts.append(tip)
    def morphs(P,N,J):
        return {name:np.zeros_like(P) for name in face.targets}
    return morphs, blush, forehead
