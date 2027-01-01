"""From repo root: .venv-art/bin/python tools/estela_proportions.py
Read kit's packed, untransformed bind meshes. No game pose, fur shell or physics.
"""
import json
import re
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from PIL import Image
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
from trimesh.creation import icosphere
from scipy.spatial.distance import pdist


def surfaces(suffix=""):
    data = Path(f"models/estela/estela{suffix}.glb").read_bytes()
    end = 20 + int.from_bytes(data[12:16], "little")
    doc = json.loads(data[20:end])
    def array(i):
        a = doc["accessors"][i]
        offset = end + 8 + doc["bufferViews"][a["bufferView"]]["byteOffset"]
        n = int(a["type"][-1]) if a["type"] != "SCALAR" else 1
        dtype = {5123:"<u2", 5125:"<u4", 5126:"<f4"}[a["componentType"]]
        return np.frombuffer(data, dtype, n*a["count"], offset).reshape(-1,n)
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            attrs = {k:array(i) for k,i in p["attributes"].items()}
            if "targets" in p:
                attrs["shapes"] = {name: array(target["POSITION"]) for name, target in
                                   zip(mesh["extras"]["targetNames"], p["targets"], strict=True)}
            attrs["bones"] = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]
            yield doc["materials"][p["material"]]["name"], attrs, array(p["indices"]).reshape(-1,3)

def pieces(v, f):
    ids = np.unique(v, axis=0, return_inverse=True)[1].ravel()
    a,b,c = ids[f].T
    graph = coo_matrix((np.ones(2*len(f)), (np.r_[a,b], np.r_[b,c])), shape=(ids.max()+1,)*2)
    label = connected_components(graph, directed=False)[1][ids]
    return sorted(np.split(np.argsort(label), np.cumsum(np.bincount(label))[:-1]), key=len, reverse=True)

def project(triangles, rays, direction, detail=False):
    scene = EmbreeScene()
    mesh = TriangleMesh(scene, np.ascontiguousarray(triangles, dtype="f"))
    return scene.run(rays, np.tile(np.float32(direction), (len(rays), 1)), output=int(detail))


def render(bare, eye, radius):
    out = Path(".jobs/astra")
    out.mkdir(parents=True, exist_ok=True)
    atlas = np.asarray(Image.open("models/estela/estela_color.png"))
    triangles, colors, normals = [], [], []
    for name, a, f in bare:
        triangles.append(a["POSITION"][f])
        if name == "cloth":
            x,y = (a["TEXCOORD_0"] * atlas.shape[0]).astype(int).T
            color = atlas[y,x,:3]
        else:
            color = 255 * a["COLOR_0"][:,:3] ** (1/2.2)
        colors.append(color[f])
        normals.append(a["NORMAL"][f])
    # The eyeballs are game nodes. Approximate the resting convergence of her pupils.
    sphere = icosphere(subdivisions=3).triangles
    for s in (-1,1):
        for offset, size, tint in [(0,1,247), (0.915,.45,26)]:
            axis = np.array([-.16*s, 0, -np.sqrt(1-.16**2)])
            ball = sphere if not offset else sphere - .8*(sphere @ axis)[...,None]*axis
            triangles.append(eye*[s,1,1] + radius*(offset*axis + size*ball))
            colors.append(np.full_like(ball, tint))
            normals.append(sphere)
    tri = np.vstack(triangles)
    normals, colors = np.vstack(normals), np.vstack(colors)
    for name,axis in [('side',(-1,0,0)), ('front',(0,0,-1)), ('back',(0,0,1))]:
        right = np.cross([0,1,0],axis)
        width = 1350 if name == 'side' else 600
        y,x = np.indices((1000,width), dtype='f')
        rays = (x.ravel()[:,None]-width/2)/750 * right + np.multiply(axis, 3.)
        rays[:,1] = (950-y.ravel())/750
        hit = project(tri, rays.astype('f'), np.negative(axis), True)
        ids = hit['primID']
        u,v = hit['u'],hit['v']
        light = .75 + normals @ (.32*np.array(axis) + [0,.45,0] - right*.25)
        rgb = colors * light[...,None]
        pixels = np.einsum('ij,ijk->ik',np.column_stack([1-u-v,u,v]),rgb[ids])
        pixels[ids < 0] = [246,239,226]
        pixels = pixels.clip(0,255)
        Image.fromarray(pixels.reshape(1000,width,3).astype('uint8')).save(out/f'{name}.png')


def measure(bare, eye, diameter):
    # Isolate connected cloth islands, welding duplicated atlas seams.
    (_,body,fb), (_,face,ff) = [p for p in bare if p[0]=='cloth']
    v, h = body['POSITION'], face['POSITION']
    torso, *parts = pieces(v,fb)
    skull = pieces(h,ff)[0]
    skin = np.vstack([v[torso],h[skull]])
    nose, tip = skin[:,2].min(), skin[:,2].max()
    floor = v[:,1].min()
    length = tip-nose
    print(f'L {length:.6f}   eye {diameter:.6f}   floor {floor:.6f}')
    def report(label, *values):
        print(label, *(f'{n/length:.4f}' for n in values))

    # Isolated side silhouettes with the origin at the floor below the nose.
    N = 1500
    step = length/N
    y,x = np.indices((N,N+1),dtype='f')
    rays = np.stack([x*0-3, floor+y*step, nose+x*step],-1).reshape(-1,3)
    def island(p,f,k):
        return p[f[np.isin(f[:,0],k)]]
    def mask(tri):
        return (project(tri,rays,(1,0,0)) >= 0).reshape(y.shape)
    trunk = mask(np.vstack([island(v,fb,torso),island(h,ff,skull)]))
    low, high = trunk.argmax(0), N-1-trunk[::-1].argmax(0)
    report("overall / back / clearance", v[:,1].max()-floor, high[500:1100].max()*step,
           low[630:810].min()*step)
    row = round((eye[1]-.75*diameter-floor)/step)
    start = trunk[row].argmax()
    chin = low[40:155].min()
    report("head L H W", (start+trunk[row,start:].argmin())*step,
           (max(high[1:360].max()*step,eye[1]+diameter/2-floor)-chin*step),
           max(np.ptp(skin[skin[:,2]<nose+.2*length,0]),2*eye[0]+diameter))
    muzzle = skin[(skin[:,2]<nose+.10*length) & (skin[:,1]>eye[1]-diameter)]
    report("muzzle / eye / spacing / body W", np.ptp(muzzle[:,0]),
           diameter,2*eye[0],np.ptp(v[torso,0]))
    # 45 degree cut starting .24 L above the floor. Follow the throat from .14 to .20 L.
    neck = np.flatnonzero(trunk.diagonal(-360))
    section = np.split(neck,np.flatnonzero(np.diff(neck)>1)+1)[0]
    report("neck W",np.ptp(section)*step*2**.5)
    print("neck angle",round(np.degrees(np.arctan2(low[210]-low[300],90)),1))
    joints = body['JOINTS_0'][np.arange(len(v)),body['WEIGHTS_0'].argmax(1)]
    # Largest island per joint excludes toes and separate tail spikes.
    groups = {}
    for k in parts:
        groups.setdefault(body["bones"][np.bincount(joints[k]).argmax()],k)
    for leg in (groups["leg_fl"],groups["leg_bl"]):
        leg_mask = mask(island(v,fb,leg))
        report("leg W H",np.ptp(np.where(leg_mask[225])[0])*step,v[leg,1].max()-floor)
    report("tail",length-step*np.where(leg_mask & trunk)[1].max())
    plates = sorted([k for name,k in groups.items() if name.startswith('plate')],key=lambda k:v[k,2].mean())
    sizes = []
    for i,k in enumerate(plates):
        p = mask(island(v,fb,k))
        contact = np.where(p[high,np.arange(N+1)])[0]
        root = round((int(contact.min())+int(contact.max()))/2)
        height = v[k,1].max()-floor-high[root]*step
        width = (p & (y>=high)).sum(1).max()*step
        report(f"plate {i+1} H W X",height,width,root*step)
        sizes.append((height,width))
    print("plates / tallest height",np.round(np.array(sizes)/max(sizes)[0],4))


def costume(d):
    def read(suffix):
        return {name:[a['POSITION'][k] for k in pieces(a['POSITION'],f)]
                for name,a,f in surfaces('_dress_'+suffix) if name not in ('sequin','ribbon','gauze')}
    skirt = read('bell')
    lower,upper,top,sash = skirt['fleece'][:4]  # Three sewn lips and waistband
    net = sorted(skirt['net'],key=lambda p:p[:,1].mean())
    cloth = np.vstack([*net, lower,upper,top,sash,*skirt['sheer']])
    print('gown widths front, side / height (eyes)',np.round(np.ptp(cloth,axis=0)[[0,2,1]]/d,4))
    z = cloth[:,2].min()+.46*np.ptp(cloth[:,2])
    def band(p):
        return p[(p[:,0]<0)&(abs(p[:,2]-z)<.02*np.ptp(cloth[:,2])),1]
    levels = [band(sash).max()] + [band(p).min() for p in
              (sash,top,upper,np.vstack(net[2:]),lower,np.vstack(net[:2]))]
    print("tier levels",np.round(levels,4),"shares",np.round(-np.diff(levels)/(levels[0]-levels[-1]),4))
    # Seven 16-segment petals on the near shoulder. Bow0 starts with the big bow.
    petals = np.vstack([p for p in skirt['fleece'] if len(p)==160])
    assert len(petals) == 7*160, "Check shoulder flower topology"
    print("flower diameter (eyes)",round(pdist(petals).max()/d,4))
    _,a,f = next(surfaces('_dress_bow0'))
    v = a['POSITION']
    loop,left,other,right,knot = sorted(pieces(v,f),key=min)[:5]
    bow = v[np.r_[loop,other,knot]]
    assert len(left) == len(right) == 182, "Check bow sheet order"
    print("bow W H total H / tail drops (eyes)",np.round([np.ptp(bow[:,2])/d,np.ptp(bow[:,1])/d,
          np.ptp(v[np.r_[loop,left,other,right,knot],1])/d,
          *[(v[knot,1].mean()-v[k,1].min())/d for k in (left,right)]],4))
    crown = np.vstack([a['POSITION'] for _,a,_ in surfaces('_dress_crown0')])
    print("crown W H (eyes)",np.round(np.ptp(crown,axis=0)[:2]/d,4))


if __name__ == '__main__':
    bare = list(surfaces())
    source = Path('scripts/estela.gd').read_text()
    args = re.search(r'add_eye\(head, Vector3\((.*?)\), ([\d.]+)',source)
    eye = np.array([float(x.split()[0]) for x in args[1].split(',')])
    radius = float(args[2])
    render(bare,eye,radius)
    measure(bare,eye,2*radius)
    costume(2*radius)
