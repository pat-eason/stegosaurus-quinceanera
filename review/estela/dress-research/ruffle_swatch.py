"""Ruffle swatches for Blender cloth (written and run on Blender 5.2.6 as the bpy module; needs scipy).
Run: python ruffle_swatch.py 0..3      Import: from ruffle_swatch import curve, psi, swatch
WARNING: swatch() starts from an empty scene (reset()), so never call it in a file with unsaved work.
"""
import bpy, numpy as np, math, sys, json, time
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def cloth(v,F,pin,frames,rest=None,**k):
    me=bpy.data.meshes.new('c');me.from_pydata(v,[],F);o=bpy.data.objects.new('c',me)
    bpy.context.scene.collection.objects.link(o)
    g=o.vertex_groups.new(name='pin');g.add(pin,1.0,'REPLACE')
    if rest is not None:
        o.shape_key_add(name='Basis');r=o.shape_key_add(name='rest')
        for i,p in enumerate(rest): r.data[i].co=p
        r.value=0
    m=o.modifiers.new('Cloth','CLOTH');s=m.settings
    s.vertex_group_mass='pin'
    if rest is not None: s.rest_shape_key=o.data.shape_keys.key_blocks['rest']
    cs=m.collision_settings; cs.use_collision=k.pop('coll',False); cs.use_self_collision=k.pop('selfc',False)
    d=k.pop('dist',0.003); cs.distance_min=d; cs.self_distance_min=d
    for a,b in k.items(): setattr(s,a,b)
    m.point_cache.frame_end=frames
    sc=bpy.context.scene; sc.frame_end=frames
    for f in range(1,frames+1): sc.frame_set(f)
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    n=len(e.data.vertices);a=np.empty(n*3);e.data.vertices.foreach_get('co',a)
    return a.reshape(-1,3)

from scipy.special import j0
from scipy.optimize import brentq
# Fold curve: tangent angle psi(s)=psi_max*sin(2*pi*s); fullness = 1/J0(psi_max). Pitch is jittered so folds are uneven.
def psi(r): return brentq(lambda x:j0(x)-1/r,0,2.40)
def curve(ratio,N,per,jit,seed=1):
    rng=np.random.default_rng(seed);w=1+rng.uniform(-jit,jit,N);w/=w.sum();pm=psi(ratio)
    X=[0.];Y=[0.];S=[0.];s=(np.arange(per)+.5)/per;a=pm*np.sin(2*np.pi*s)
    for q in w:
        dl=ratio*q/per
        X+=list(X[-1]+np.cumsum(np.cos(a))*dl);Y+=list(Y[-1]+np.cumsum(np.sin(a))*dl);S+=list(S[-1]+dl*np.arange(1,per+1))
    return np.array(X),np.array(Y),np.array(S)
def swatch(ratio,N,m,b,h=.5,slope=50,arc=math.pi/4,fr=50,per=20,jit=.25,selfc=True,save=None,top=.35,q=6):
    reset();sl=math.radians(slope)
    bpy.ops.mesh.primitive_cone_add(vertices=96,radius1=.97+2*h*math.cos(sl),radius2=.97,depth=2*h*math.sin(sl),end_fill_type='NOTHING',location=(0,0,-h*math.sin(sl)))
    c=bpy.context.object;c.modifiers.new('Col','COLLISION');c.collision.thickness_outer=.01
    X,Y,S=curve(ratio,N,per,jit);n=len(X);W=ratio*arc;ny=14
    def f(i,d):
        dep=top+(1-top)*d            # shallow at the gathered seam, full depth at the hem
        t=X[i]*arc;R=1.01+(Y[i]*arc)*dep+d*h*math.cos(sl)
        return (R*math.cos(t),R*math.sin(t),-d*h*math.sin(sl)+.02)
    v=[f(i,j/(ny-1)) for j in range(ny) for i in range(n)]
    F=[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(ny-1) for i in range(n-1)]
    rest=[(S[i]*arc,-(j/(ny-1))*h,0) for j in range(ny) for i in range(n)]
    p=cloth(v,F,list(range(n)),fr,rest=rest,coll=True,selfc=selfc,dist=.004,mass=m,bending_stiffness=b,bending_stiffness_max=b,quality=q,air_damping=1)
    if save:np.savez(save,p=p,F=np.array(F))
    P=p.reshape(ny,n,3)[-1];R=np.hypot(P[:,0],P[:,1]);return dict(hem=float(R.mean()),depth=float(np.percentile(R,95)-np.percentile(R,5)),drop=float(-P[:,2].mean()),max=float(np.abs(p).max()))
if __name__=='__main__':
    g=int(sys.argv[1]);t=time.time()
    k=[dict(ratio=2.5,N=7,m=.05,b=5),dict(ratio=3,N=8,m=.03,b=5),dict(ratio=2,N=5,m=.15,b=.5),dict(ratio=1.6,N=5,m=.1,b=5)][g]
    print(k,swatch(save=f'o{g}.npz',**k),round(time.time()-t),flush=True)
