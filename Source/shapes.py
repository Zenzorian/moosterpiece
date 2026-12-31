# The shapes of Source/rooms.py: boards, turned things, tubes, cloth that falls by itself, people of soft bodies in clothes, and the light
# that is baked into their corners. All places are those of Godot in metres: x to the right, y up, z towards the eyes.
import bpy,os
import numpy as np
import openvdb
from math import *
from mathutils import Vector as V, Matrix as M, kdtree
from mathutils.noise import noise as grain

def rgb(h):return tuple(int(h[i:i+2],16)/255 for i in (0,2,4)) if isinstance(h,str) else tuple(h)
def mix(a,b,k):return tuple(x+(y-x)*k for x,y in zip(rgb(a),rgb(b)))
def tone(c,k):return tuple(min(1.,max(0.,x*k)) for x in rgb(c))
rng=np.random.default_rng(7)
def shy(k):return 1+rng.uniform(-k,k)

# The strokes of the brush lie along x, y or z of the room, or anywhere. Metal has weaker ones, a lamp shines by itself.
ANY,X,Y,Z,METAL,GLOW=0,1,2,3,4,5

class Part:
    def __init__(self,name,pivot,parent):
        self.name,self.pivot,self.parent=name,V(pivot),parent
        self.vs,self.faces,self.tints,self.kinds,self.smooth=[],[],[],[],[]
        # Out of doors the farm lights it. A picture has places on its image instead of colours.
        self.out,self.uvs=False,None
PARTS={}
now=None
# The next shapes belong to this part. It turns round its pivot, and with its parent.
def part(name,pivot=(0,0,0),parent=None):
    global now
    if name not in PARTS:PARTS[name]=Part(name,pivot,parent)
    now=PARTS[name]
    return now

def current():return now
def back_to(p):
    global now
    now=p

# A picture from its lower left corner along u and v, spot is its part of the image: x, y, width, height from the upper left corner.
def picture(name,o,u,v,spot=(0,0,1,1),out=False,cell=.12,bend=None):
    old=current()
    p=part(name)
    p.out=out
    if p.uvs is None:p.uvs=[]
    o,u,v=V(o),V(u),V(v)
    n,m=max(1,ceil(u.length/cell)),max(1,ceil(v.length/cell))
    q=lambda i,j:(bend or (lambda a,b:o+u*a+v*b))(i/n,j/m)
    add([q(i,j) for j in range(m+1) for i in range(n+1)],[[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i] for j in range(m) for i in range(n)],[(.8,.75,.62)]*(n*m),smooth=True)
    for j in range(m):
        for i in range(n):p.uvs+=[(spot[0]+spot[2]*a/n,spot[1]+spot[3]*(1-b/m)) for a,b in ((i,j),(i+1,j),(i+1,j+1),(i,j+1))]
    back_to(old)

# Rotated as in Godot: about y, x and z, in degrees.
def turn(rot):
    x,y,z=(radians(a) for a in rot)
    return M.Rotation(y,3,'Y')@M.Rotation(x,3,'X')@M.Rotation(z,3,'Z')

# What stands in a frame of its own: everything made inside of it is moved by it.
PLACE=[(M.Identity(3),V((0,0,0)))]
class at:
    def __init__(self,p,yaw=0.,k=1.):self.new=(M.Rotation(yaw,3,'Y')*k,V(p))
    def __enter__(self):
        r,o=PLACE[-1]
        PLACE.append((r@self.new[0],r@self.new[1]+o))
    def __exit__(self,*_):PLACE.pop()
def moved(p):
    r,o=PLACE[-1]
    return r@V(p)+o

def add(vs,faces,tints,kind=ANY,smooth=False):
    first=len(now.vs)
    r,o=PLACE[-1]
    now.vs+=[r@V(p)+o for p in vs]
    for f,c in zip(faces,tints):
        now.faces.append([first+i for i in f])
        now.tints.append(c if isinstance(c[0],(tuple,list,np.ndarray)) else [c]*len(f))
        now.kinds.append(kind)
        now.smooth.append(smooth)

# A flat piece from a corner along u and v, in cells, so that the baked light has where to change.
def sheet(o,u,v,color,cell=.16,kind=ANY,flip=False):
    o,u,v=V(o),V(u),V(v)
    n,m=max(1,ceil(u.length/cell)),max(1,ceil(v.length/cell))
    vs=[o+u*i/n+v*j/m for j in range(m+1) for i in range(n+1)]
    f=[[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i] for j in range(m) for i in range(n)]
    c=rgb(color)
    add(vs,[q[::-1] for q in f] if flip else f,[c]*len(f),kind)

# A board with its edges taken off, they are a little lighter. No two are quite the same. Leave out the sides nobody sees: 'xyzXYZ', the
# capital is the far one.
def box(p,size,color,rot=(0,0,0),bevel=.006,cell=.3,kind=None,without='',even=False):
    r,p=turn(rot),V(p)
    s=V(size)/2
    b=min(bevel,min(s)*.45)
    c=rgb(color) if even else tone(color,shy(.035))
    if kind is None:kind=ANY if max(size)<.12 else 1+max(range(3),key=lambda i:abs((r@V([size[j] if i==j else 0 for j in range(3)])).length)) if rot==(0,0,0) else ANY
    e=[V((1,0,0)),V((0,1,0)),V((0,0,1))]
    for k in range(3):
        i,j=(k+1)%3,(k+2)%3
        for way,sign in (('xyz'[k],-1),('XYZ'[k],1)):
            if way in without:continue
            u,v=e[i]*2*(s[i]-b),e[j]*2*(s[j]-b)
            o=e[k]*sign*s[k]-u/2-v/2
            sheet(p+r@o,r@u,r@v,c,cell,kind,sign<0)
    # The edges, then the corners.
    light=tone(c,1.12)
    for k in range(3):
        i,j=(k+1)%3,(k+2)%3
        for a in (-1,1):
            for d in (-1,1):
                n,run=max(1,ceil(2*(s[k]-b)/cell)),2*(s[k]-b)
                q=[]
                for t in range(n+1):
                    z=e[k]*(-(s[k]-b)+run*t/n)
                    q+=[p+r@(z+e[i]*a*s[i]+e[j]*d*(s[j]-b)),p+r@(z+e[i]*a*(s[i]-b)+e[j]*d*s[j])]
                f=[[2*t,2*t+1,2*t+3,2*t+2] for t in range(n)]
                add(q,[x[::-1] if a*d>0 else x for x in f],[light]*n,kind)
    for a in (-1,1):
        for d in (-1,1):
            for g in (-1,1):
                q=[p+r@V((a*s[0],d*(s[1]-b),g*(s[2]-b))),p+r@V((a*(s[0]-b),d*s[1],g*(s[2]-b))),p+r@V((a*(s[0]-b),d*(s[1]-b),g*s[2]))]
                add(q,[[0,1,2] if a*d*g>0 else [2,1,0]],[light],kind)

# A surface through rings of the same number of points.
def skin(rings,colors,kind=ANY,smooth=True,close=True,caps=(True,True)):
    n=len(rings[0])
    vs=[p for r in rings for p in r]
    f,t=[],[]
    for i in range(len(rings)-1):
        for j in range(n if close else n-1):
            k=(j+1)%n
            f.append([i*n+j,i*n+k,(i+1)*n+k,(i+1)*n+j])
            t.append(colors[i])
    if caps[0]:f.append(list(range(n))[::-1]);t.append(colors[0])
    if caps[1]:f.append([(len(rings)-1)*n+j for j in range(n)]);t.append(colors[-1])
    add(vs,f,t,kind,smooth)

# Turned on the lathe: steps of (height, radius, colour from here on).
def lathe(p,steps,n=18,rot=(0,0,0),kind=ANY,caps=(True,True)):
    r,p=turn(rot),V(p)
    skin([[p+r@V((cos(-a)*w,y,sin(-a)*w)) for a in (j*tau/n for j in range(n))] for y,w,_ in steps],[rgb(c) for _,_,c in steps],kind,caps=caps)

# Bent through the points, thick as r, one number or one for each point.
def tube(points,r,color,n=8,kind=ANY,soft=0,caps=(True,True),flat=1.):
    p=[V(q) for q in points]
    w=list(r) if isinstance(r,(list,tuple)) else [r]*len(p)
    for _ in range(soft):
        # Catmull-Rom, halfway between each two.
        q,u=[],[]
        for i in range(len(p)-1):
            a,b=p[max(i-1,0)],p[min(i+2,len(p)-1)]
            q+=[p[i],(p[i]+p[i+1])*.5625-(a+b)*.0625]
            u+=[w[i],(w[i]+w[i+1])/2]
        p,w=q+[p[-1]],u+[w[-1]]
    rings=[]
    side=None
    for i in range(len(p)):
        t=(p[min(i+1,len(p)-1)]-p[max(i-1,0)]).normalized()
        if side is None:side=(V((0,1,0)) if abs(t.y)<.9 else V((1,0,0))).cross(t).normalized()
        side=(side-t*side.dot(t)).normalized()
        up=t.cross(side)
        rings.append([p[i]+(side*cos(a)+up*sin(a)*flat)*w[i] for a in (j*tau/n for j in range(n))])
    c=rgb(color)
    skin(rings,[c]*len(rings),kind,caps=caps)

def stick(a,b,r,color,r2=None,n=8,kind=ANY):tube([a,b],[r,r if r2 is None else r2],color,n,kind)

# A surface given by a function of u and v, 0..1, that returns a place and a colour. With both sides it has a thickness.
def web(f,n,m,kind=ANY,thick=0.,flip=False):
    q=[[f(i/n,j/m) for i in range(n+1)] for j in range(m+1)]
    vs=[V(q[j][i][0]) for j in range(m+1) for i in range(n+1)]
    cs=[rgb(q[j][i][1]) for j in range(m+1) for i in range(n+1)]
    fs=[[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i] for j in range(m) for i in range(n)]
    solid(vs,fs,cs,kind,thick,flip)

def solid(vs,fs,cs,kind=ANY,thick=0.,flip=False):
    if flip:fs=[f[::-1] for f in fs]
    add(vs,fs,[[cs[i] for i in f] for f in fs],kind,True)
    if not thick:return
    n=[V((0,0,0)) for _ in vs]
    for f in fs:
        w=(vs[f[1]]-vs[f[0]]).cross(vs[f[2]]-vs[f[0]])
        for i in f:n[i]+=w
    back=[p-w.normalized()*thick for p,w in zip(vs,n)]
    add(back,[f[::-1] for f in fs],[[tone(cs[i],.94) for i in f[::-1]] for f in fs],kind,True)

# Cloth falls on boxes (middle, size) and on the floor and comes to rest. pin says which of its places are held.
def drape(origin,u,v,cells,color,solids,frames=70,pin=None,stiff=8.,thick=.004,floor=0.,kind=ANY):
    n,m=cells
    o,u,v=V(origin),V(u),V(v)
    vs=[o+u*i/n+v*j/m+V((0,.004*grain(V((i*.31,j*.27,1.)))*12,0)) for j in range(m+1) for i in range(n+1)]
    fs=[[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i] for j in range(m) for i in range(n)]
    to=lambda p:(p.x,-p.z,p.y)
    me=bpy.data.meshes.new('cloth')
    me.from_pydata([to(p) for p in vs],[],fs)
    ob=bpy.data.objects.new('cloth',me)
    bpy.context.scene.collection.objects.link(ob)
    made=[ob]
    if pin:
        g=ob.vertex_groups.new(name='pin')
        g.add([j*(n+1)+i for j in range(m+1) for i in range(n+1) if pin(i/n,j/m)],1.,'REPLACE')
    mid=o+(u+v)/2
    for c,s in solids+[((mid.x,floor-.05,mid.z),(8,.1,8))]:
        bpy.ops.mesh.primitive_cube_add(size=1.,location=to(V(c)))
        b=bpy.context.object
        b.scale=(s[0],s[2],s[1])
        b.modifiers.new('c','COLLISION')
        b.collision.thickness_outer=.008
        b.collision.cloth_friction=25.
        made.append(b)
    k=ob.modifiers.new('cloth','CLOTH')
    k.settings.quality=6
    k.settings.mass=.25
    k.settings.tension_stiffness=k.settings.compression_stiffness=k.settings.shear_stiffness=20.
    k.settings.bending_stiffness=stiff
    k.settings.air_damping=2.
    k.collision_settings.collision_quality=3
    k.collision_settings.distance_min=.008
    k.collision_settings.use_self_collision=True
    k.collision_settings.self_distance_min=.006
    if pin:k.settings.vertex_group_mass='pin'
    k.point_cache.frame_end=frames
    scene=bpy.context.scene
    for f in range(1,frames+1):scene.frame_set(f)
    done=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    vs=[V((p.co.x,p.co.z,-p.co.y)) for p in done.vertices]
    for b in made:bpy.data.objects.remove(b)
    # The creases are darker, the ridges lighter.
    near=[[] for _ in vs]
    for f in fs:
        for i in range(4):near[f[i]].append(f[i-1]);near[f[i-1]].append(f[i])
    up=[V((0,0,0)) for _ in vs]
    for f in fs:
        w=(vs[f[1]]-vs[f[0]]).cross(vs[f[2]]-vs[f[0]])
        for i in f:up[i]+=w
    way=1 if sum(w.y for w in up)>0 else -1
    cs=[]
    for i,p in enumerate(vs):
        hump=(p-sum((vs[k] for k in near[i]),V((0,0,0)))/len(near[i])).dot(up[i].normalized())*way
        c=color((i%(n+1))/n,(i//(n+1))/m) if callable(color) else color
        cs.append(tone(c,1.+max(-.16,min(.10,hump*22.))))
    solid(vs,fs,cs,kind,thick,way<0)

# Soft bodies. A prim is a function of the places that gives the distance to its surface.
def cap(a,b,r,r2=None):
    a,b=np.array(a,float),np.array(b,float)
    r2=r if r2 is None else r2
    def f(p):
        d=b-a
        t=np.clip(((p-a)@d)/max(d@d,1e-9),0,1)
        return np.linalg.norm(p-a-t[:,None]*d,axis=1)-(r+(r2-r)*t)
    f.span=(np.minimum(a,b)-max(r,r2),np.maximum(a,b)+max(r,r2))
    return f
def egg(c,r,rot=(0,0,0)):
    c,r=np.array(c,float),np.array(r,float)
    m=np.array(turn(rot))
    def f(p):
        q=(p-c)@m
        k=np.linalg.norm(q/r,axis=1)
        return k*(k-1)/np.maximum(np.linalg.norm(q/(r*r),axis=1),1e-6)
    f.span=(c-r.max(),c+r.max())
    return f
def ring(c,wide,r,rot=(0,0,0),flat=1.):
    c=np.array(c,float)
    m=np.array(turn(rot))
    def f(p):
        q=(p-c)@m
        return np.hypot(np.hypot(q[:,0],q[:,2]/flat)-wide,q[:,1])-r
    f.span=(c-wide-r,c+wide+r)
    return f
# Creases as cloth has them, where the body bends: strength, how fine, and how they lie.
def creases(p,fine=26.,way=(1.,.35,1.)):
    q=p*np.array(way)*fine
    q=q+.9*np.sin(q[:,[1,2,0]]*.55+1.3)
    g=np.sin(q[:,0])*np.cos(q[:,1])+np.sin(q[:,1])*np.cos(q[:,2])+np.sin(q[:,2])*np.cos(q[:,0])
    return 1.-np.minimum(np.abs(g)*1.4,1.)

# One body of the prims melted together over k. paint gives a colour for the places and the number of the nearest prim, bump is added to the
# distance, cut takes away what is above zero. target is about how many triangles stay.
def body(prims,paint,k=.04,h=.011,bump=None,cut=None,target=1500,kind=ANY):
    lo=np.min([f.span[0] for f in prims],axis=0)-.03
    hi=np.max([f.span[1] for f in prims],axis=0)+.03
    n=np.ceil((hi-lo)/h).astype(int)+1
    g=np.stack(np.meshgrid(*[lo[i]+h*np.arange(n[i]) for i in range(3)],indexing='ij'),-1).reshape(-1,3)
    def field(p):
        d=None
        for f in prims:
            e=f(p)
            if d is None:d=e;continue
            w=np.clip(.5+.5*(d-e)/k,0,1)
            d=d+(e-d)*w-k*w*(1-w)
        if bump is not None:d=d+bump(p)
        if cut is not None:d=np.maximum(d,cut(p))
        return d
    d=field(g).reshape(n).astype(np.float32)
    grid=openvdb.FloatGrid(1.)
    grid.copyFromArray(d)
    ps,qs=grid.convertToQuads(0.)
    ps=ps*h+lo
    me=bpy.data.meshes.new('body')
    me.from_pydata([tuple(p) for p in ps],[],[tuple(int(i) for i in q) for q in qs])
    ob=bpy.data.objects.new('body',me)
    bpy.context.scene.collection.objects.link(ob)
    s=ob.modifiers.new('s','SMOOTH')
    s.factor,s.iterations=.5,2
    x=ob.modifiers.new('d','DECIMATE')
    x.ratio=min(1.,target/max(1,len(qs)*2))
    done=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    vs=np.array([p.co for p in done.vertices])
    fs=[list(p.vertices) for p in done.polygons]
    bpy.data.objects.remove(ob)
    which=np.argmin([f(vs) for f in prims],axis=0)
    cs=paint(vs,which)
    # Away from the inside.
    q=np.array([vs[f[:3]] for f in fs])
    nn=np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    m=q.mean(1)
    size=np.linalg.norm(nn,axis=1,keepdims=True)+1e-12
    out=(field(m+nn/size*.004)-field(m-nn/size*.004)>0).mean()>.5
    add([V(p) for p in vs],fs if out else [f[::-1] for f in fs],[[tuple(cs[i]) for i in (f if out else f[::-1])] for f in fs],kind,True)

# The same colour for all, darker in the creases and lighter towards the light.
def dyed(color,color2=None,crease=None,dark=.24):
    a=np.array(rgb(color))
    def f(p,which):
        c=np.repeat(a[None],len(p),0)
        if color2 is not None:
            for i,x in color2.items():c[which==i]=rgb(x)
        if crease is not None:c=c*(1.-dark*crease(p))[:,None]
        return np.clip(c,0,1)
    return f

# --- into Blender, the light and the file ---
def build(p):
    to=lambda q:(q.x,-q.z,q.y)
    # Blender wants no two faces on the same corners, as a leaf with two sides has them.
    seen=set()
    for i,f in enumerate(p.faces):
        if frozenset(f) in seen:
            p.faces[i]=list(range(len(p.vs),len(p.vs)+len(f)))
            p.vs+=[p.vs[k] for k in f]
        seen.add(frozenset(f))
    me=bpy.data.meshes.new(p.name)
    me.from_pydata([to(q-p.pivot) for q in p.vs],[],p.faces)
    ob=bpy.data.objects.new(p.name,me)
    bpy.context.scene.collection.objects.link(ob)
    me.polygons.foreach_set('use_smooth',p.smooth)
    me.set_sharp_from_angle(angle=radians(48))
    c=me.color_attributes.new(name='Paint',type='FLOAT_COLOR',domain='CORNER')
    c.data.foreach_set('color',[x for t in p.tints for q in t for x in (*q,1.)])
    ob.location=to(p.pivot-(PARTS[p.parent].pivot if p.parent else V((0,0,0))))
    if p.parent:ob.parent=bpy.data.objects[p.parent]
    return ob

def paint_material():
    m=bpy.data.materials.new('Paint')
    m.use_nodes=True
    t=m.node_tree
    t.nodes.clear()
    a,g,d,o=(t.nodes.new(k) for k in ('ShaderNodeVertexColor','ShaderNodeGamma','ShaderNodeBsdfDiffuse','ShaderNodeOutputMaterial'))
    a.layer_name='Paint'
    g.inputs[1].default_value=2.2
    for x,y in ((a.outputs[0],g.inputs[0]),(g.outputs[0],d.inputs[0]),(d.outputs[0],o.inputs[0])):t.links.new(x,y)
    return m

# What falls on the corners. lamps: ('sun',towards it,colour,power), ('spot'|'point',place,colour,power,look at,degrees), in the units of
# Godot, only their second bounce is taken: the game gives the first with its shadows. sky is the light of the air outside, linear.
def bake(objects,sky,lamps=(),spp=48,bounce=1.):
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    cy=scene.cycles
    cy.samples,cy.use_denoising,cy.max_bounces,cy.diffuse_bounces,cy.use_adaptive_sampling=spp,False,5,5,False
    cy.sample_clamp_indirect=6.
    mat=paint_material()
    for o in objects:
        o.data.materials.clear()
        o.data.materials.append(mat)
    bpy.context.view_layer.update()
    points,normals,index=[],[],{}
    for o in objects:
        me,w=o.data,o.matrix_world
        co=[w@v.co for v in me.vertices]
        ids=[0]*len(me.loops)
        done={}
        for f in me.polygons:
            mid=w@f.center
            for l in f.loop_indices:
                v=me.loops[l].vertex_index
                n=me.corner_normals[l].vector
                key=(v,round(n.x,1),round(n.y,1),round(n.z,1))
                if key not in done:
                    done[key]=len(points)
                    points.append(co[v].lerp(mid,.08)+n*.004)
                    normals.append(n.copy())
                ids[l]=done[key]
        index[o.name]=np.array(ids)
    p,n=np.array(points),np.array(normals)
    a=np.cross(n,np.where(np.abs(n[:,2:])<.9,[[0,0,1.]],[[1.,0,0]]))
    a/=np.linalg.norm(a,axis=1,keepdims=True)
    b=np.cross(n,a)
    q=np.stack([p+a*.001,p-a*.0005+b*.00087,p-a*.0005-b*.00087],1).reshape(-1,3)
    me=bpy.data.meshes.new('probe')
    me.from_pydata(q.tolist(),[],np.arange(len(q)).reshape(-1,3).tolist())
    probe=bpy.data.objects.new('probe',me)
    scene.collection.objects.link(probe)
    # White: what is black gets no light at all.
    me.materials.append(bpy.data.materials.new('White'))
    me.color_attributes.new(name='Light',type='FLOAT_COLOR',domain='CORNER')
    me.color_attributes.active_color_index=0
    for k in ('camera','diffuse','glossy','transmission','shadow','volume_scatter'):setattr(probe,'visible_'+k,False)
    bpy.ops.object.select_all(action='DESELECT')
    probe.select_set(True)
    bpy.context.view_layer.objects.active=probe
    scene.render.bake.target='VERTEX_COLORS'
    world=bpy.data.worlds.new('air')
    scene.world=world
    world.use_nodes=True
    air=next(k for k in world.node_tree.nodes if k.type=='BACKGROUND')
    def run(passes):
        bpy.ops.object.bake(type='DIFFUSE',pass_filter=passes,use_clear=True)
        v=np.zeros(len(me.loops)*4)
        me.color_attributes['Light'].data.foreach_get('color',v)
        return v.reshape(-1,3,4)[:,:,:3].mean(1)
    air.inputs[0].default_value=(*sky,1.)
    air.inputs[1].default_value=1.
    light=run({'DIRECT','INDIRECT'}) if max(sky)>0 else np.zeros((len(p),3))
    if lamps:
        air.inputs[1].default_value=0.
        made=[]
        for l in lamps:
            d=bpy.data.lights.new('lamp',l[0].upper())
            o=bpy.data.objects.new('lamp',d)
            scene.collection.objects.link(o)
            made.append(o)
            c=[x**2.2 for x in rgb(l[2])]
            d.color=c
            if l[0]=='sun':
                d.energy,d.angle=l[3]*pi,.02
                o.rotation_euler=V((l[1][0],-l[1][2],l[1][1])).to_track_quat('Z','Y').to_euler()
            else:
                o.location=(l[1][0],-l[1][2],l[1][1])
                d.energy=l[3]*4*pi*pi
                d.shadow_soft_size=.03
                if l[0]=='spot':
                    look=V(l[4])-V(l[1])
                    o.rotation_euler=V((look.x,-look.z,look.y)).to_track_quat('-Z','Y').to_euler()
                    d.spot_size,d.spot_blend=radians(l[5]*2),.4
        light+=run({'INDIRECT'})*bounce
        for o in made:bpy.data.objects.remove(o)
    bpy.data.objects.remove(probe)
    # What the few rays of one corner miss its neighbours on the same wall have seen.
    tree=kdtree.KDTree(len(p))
    for i,c in enumerate(p):tree.insert(c,i)
    tree.balance()
    calm=np.empty_like(light)
    for i,c in enumerate(p):
        near=[(j,d) for _,j,d in tree.find_n(c,22) if d<.6 and n[j]@n[i]>.9]
        # Without those that saw something else: the sky past the edge of a wall, or the dark under a thing.
        c=light[[j for j,_ in near]]
        bright=c.mean(1)
        usual=np.sort(bright)[int(len(bright)*.68)]
        w=np.exp([-(d/.28)**2 for _,d in near])*((bright>usual*.5)&(bright<usual*1.6)|(bright==usual))
        calm[i]=w@c/w.sum() if w.sum() else c.mean(0)
    light=calm
    print('light',light.mean(0).round(3),light.max().round(2),len(light),'corners')
    assert light.max()>0
    return {o.name:light[index[o.name]] for o in objects}

# Under the open sky: how much of it each corner sees, as a shade in the colour itself. The farm lights it then like all of its things.
def shade(objects,spp=48,deep=.5,ground=True):
    base=None
    if ground:
        me=bpy.data.meshes.new('ground')
        me.from_pydata([(-9,-9,0),(9,-9,0),(9,9,0),(-9,9,0)],[],[(0,1,2,3)])
        base=bpy.data.objects.new('ground',me)
        bpy.context.scene.collection.objects.link(base)
        c=me.color_attributes.new(name='Paint',type='FLOAT_COLOR',domain='CORNER')
        c.data.foreach_set('color',[.62,.62,.5,1.]*4)
    seen=bake(objects+([base] if base else []),(1.,1.,1.),spp=spp)
    if base:bpy.data.objects.remove(base)
    for o in objects:
        v=np.clip(seen[o.name].mean(1),0,1)
        c=o.data.color_attributes['Paint'].data
        raw=np.zeros(len(c)*4)
        c.foreach_get('color',raw)
        raw=raw.reshape(-1,4)
        raw[:,:3]*=(1-deep+deep*v**.7)[:,None]
        c.foreach_set('color',raw.ravel())

# UV and UV2 carry the baked light and the kind of the strokes, see shaders/studio.gdshader. For the farm UV2 is the kind of paint alone.
def export(path,light=None):
    root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    bpy.ops.object.select_all(action='DESELECT')
    total=0
    for p in PARTS.values():
        o=bpy.data.objects[p.name]
        me=o.data
        o.select_set(True)
        total+=sum(len(f.vertices)-2 for f in me.polygons)
        raw=np.zeros(len(me.loops)*4)
        me.color_attributes['Paint'].data.foreach_get('color',raw)
        kinds=np.repeat(np.array(p.kinds,float),[len(f) for f in p.faces])
        l=light[p.name] if light and p.name in light else np.zeros((len(kinds),3))
        me.materials.clear()
        while me.color_attributes:me.color_attributes.remove(me.color_attributes[0])
        me.color_attributes.new(name='Colour',type='FLOAT_COLOR',domain='CORNER').data.foreach_set('color',raw)
        me.color_attributes.active_color_index=0
        # glTF turns the second one over.
        lit=light is not None and p.name in light
        if p.uvs is not None:
            # Its image, and the light in the place of the colour, half as bright: a colour ends at one.
            if lit:
                raw=np.concatenate([np.clip(l*.5,0,1)**(1/2.2),np.ones((len(l),1))],1)
                me.color_attributes['Colour'].data.foreach_set('color',raw.ravel())
            else:me.color_attributes['Colour'].data.foreach_set('color',np.ones(len(kinds)*4))
            one=np.array(p.uvs)
            me.uv_layers.new(name='Light').data.foreach_set('uv',np.stack([one[:,0],1-one[:,1]],1).ravel())
        elif lit:
            me.uv_layers.new(name='Light').data.foreach_set('uv',np.stack([l[:,0],1-l[:,1]],1).ravel())
            me.uv_layers.new(name='Kind').data.foreach_set('uv',np.stack([l[:,2],1-kinds],1).ravel())
        else:
            me.uv_layers.new(name='Light').data.foreach_set('uv',np.zeros(len(kinds)*2))
            me.uv_layers.new(name='Kind').data.foreach_set('uv',np.stack([np.where(kinds==METAL,4.,np.where(kinds==GLOW,5.,0.)),np.ones(len(kinds))],1).ravel())
    bpy.ops.export_scene.gltf(filepath=root+'/'+path,use_selection=True,export_materials='NONE',export_vertex_color='NAME',export_vertex_color_name='Colour',export_all_vertex_colors=False,export_animations=False,export_yup=True)
    print('%-28s %6d triangles, %d parts, %.1f MB'%(path,total,len(PARTS),os.path.getsize(root+'/'+path)/1e6),flush=True)

def begin():
    PARTS.clear()
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    for m in list(bpy.data.meshes):bpy.data.meshes.remove(m)
