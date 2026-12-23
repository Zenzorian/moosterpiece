"""Build the editable dairy cow, its deformation skeleton and Godot mesh stream.
Loose volumes are fused into a sculpt, then a quad cage with edge loops along the
body, limbs, eyes and nostrils is wrapped round it. Only the cage goes to the game.
Blender --background --factory-startup --python-exit-code 1 -P Source/herd.py
Coordinates in metres. +X points towards the muzzle. The ground is at Z = 0.
"""
import bpy, os, struct, math, random
from mathutils import Vector as V, noise, Matrix
from math import sin, cos, pi, exp
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
random.seed(211)
rand=random.uniform
def rgb(h):
    return V([int(h[i:i+2],16)/255 for i in (0,2,4)])
def sat(x):return max(0,min(1,x))
def ease(x):
    t=sat(x)
    return t*t*(3-2*t)
def mix(a,b,t):return rgb(a).lerp(rgb(b),sat(t))
def fall(p,c,r):
    return exp(-sum(((x-y)/v)**2 for x,y,v in zip(p,c,r)))
def vert(x,y,z):return V((x,y,z))
X,Y,Z=vert(1,0,0),vert(0,1,0),vert(0,0,1)
def set_active(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
def modify(obj,kind,**kw):
    set_active(obj)
    m=obj.modifiers.new(kind,kind)
    for k,v in kw.items():setattr(m,k,v)
    bpy.ops.object.modifier_apply(modifier=m.name)
def geometry(name,vs,fs,sub=0):
    m=bpy.data.meshes.new(name)
    m.from_pydata(vs,[],fs);m.update()
    obj=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(obj)
    if sub:modify(obj,'SUBSURF',levels=sub)
    return obj
def cap(ring):
    # Close an even ring with a strip of quads.
    n=len(ring)
    return [(ring[k],ring[k+1],ring[n-k-2],ring[(n-k-1)]) for k in range(n//2-1)]
def rings(name,rows,sub=1,closed=False,caps=True):
    n=len(rows[0])
    fs=[]
    for i in range(len(rows) if closed else len(rows)-1):
        a=i*n;b=((i+1)%len(rows))*n
        for j in range(n):
            k=(j+1)%n
            fs.append((a+j,a+k,b+k,b+j))
    vs=[v for row in rows for v in row]
    if not closed and caps:
        fs+=[tuple(reversed(f)) for f in cap(list(range(n)))]+cap(list(range(len(vs)-n,len(vs))))
    return geometry(name,vs,fs,sub)
def loft(rows,axis=0,sub=2,n=16):
    a,b=[(Y,Z),(Z,X),(X,Y)][axis]
    return rings('Sculpt',[[vert(x,y,z)+a*(r*cos(2*pi*j/n))+b*(s*sin(2*pi*j/n)) for j in range(n)] for x,y,z,r,s in rows],sub)
def slab(rows,n=24,p=2.4):
    # Sections hung between the top line and the underline, half widths listed from top to bottom.
    out=[]
    for top,low,wide in rows:
        a,b=vert(top[0],0,top[1]),vert(low[0],0,low[1]);ring=[]
        for j in range(n):
            t=2*pi*(j+.5)/n;h=(1-cos(t))/2;k=h*(len(wide)-1);i=min(int(k),len(wide)-2)
            w=wide[i]+(wide[i+1]-wide[i])*(k-i)
            ring.append(a.lerp(b,h)+Y*math.copysign(w*(1-abs(2*h-1)**p)**(1/p),sin(t)))
        out.append(ring)
    return rings('Sculpt',out,1)
def carve(o,marks):
    # Push the surface along its normal: positive marks are bones and muscles, negative ones hollows.
    move=[]
    for v in o.data.vertices:
        q=vert(v.co.x,abs(v.co.y),v.co.z)
        move.append(v.normal*sum(a*fall(q,c,r) for a,c,r in marks))
    for v,d in zip(o.data.vertices,move):v.co+=d
    o.data.update()
def egg(p,s,rot=(0,0,0),n=16):
    from mathutils import Euler
    mat=Euler(rot).to_matrix()
    rows=[]
    for j in range(n//2+1):
        t=pi*(j+.015)/(n//2+.03)-pi*.5
        rows.append([V(p)+mat@vert(s[0]*cos(t)*cos(i*2*pi/n),s[1]*cos(t)*sin(i*2*pi/n),s[2]*sin(t)) for i in range(n)])
    return rings('Sculpt',rows,0)
def tube(pts,radii,n=8,sub=1,closed=False):
    rows=[]
    pts=list(map(V,pts));u=None
    for i,p in enumerate(pts):
        prev=pts[i-1] if i or closed else pts[0]
        nex=pts[(i+1)%len(pts)] if closed or i+1<len(pts) else pts[-1]
        t=(nex-prev).normalized()
        if u is None:u=t.orthogonal()
        u=(u-t*u.dot(t)).normalized();v=t.cross(u)
        r=radii[i] if isinstance(radii,list) else radii
        rows.append([p+(u*cos(j*2*pi/n)+v*sin(j*2*pi/n))*r for j in range(n)])
    return rings('Line',rows,sub,closed)
def merge(objects):
    set_active(objects[0])
    for obj in objects:obj.select_set(True)
    bpy.ops.object.join()
    return bpy.context.object
def union(obs,voxel,iters):
    o=merge(obs);o.data.remesh_voxel_size=voxel
    bpy.ops.object.voxel_remesh()
    modify(o,'SMOOTH',factor=.82,iterations=iters)
    return o

import bmesh
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
def smooth(pts,radii,n):
    # Catmull-Rom resampling, so a tube gets exactly n rings.
    p=[V((*q,r)) for q,r in zip(pts,radii)]
    p=[p[0]*2-p[1]]+p+[p[-1]*2-p[-2]]
    out=[]
    for k in range(n):
        f=k/(n-1)*(len(pts)-1);i=min(int(f),len(pts)-2);t=f-i
        a,b,c,d=p[i:i+4]
        out.append((b*2+(c-a)*t+(a*2-b*5+c*4-d)*t*t+(b*3-a-c*3+d)*t*t*t)*.5)
    return [q.xyz for q in out],[max(.0002,q.w) for q in out]
def ribbon(pts,widths,across):
    # A flat strip of quads for lashes, whiskers and stray hairs.
    a=V(across).normalized()
    vs=[V(p)+a*w*s for p,w in zip(pts,widths) for s in (-1,1)]
    return geometry('Strip',vs,[(2*k,2*k+1,2*k+3,2*k+2) for k in range(len(pts)-1)])
def ball(p,s,rot=(0,0,0)):
    # A cube with every face split in four and pushed out to an ellipsoid.
    from mathutils import Euler
    mat=Euler(rot).to_matrix();ix={};vs=[];fs=[]
    for a in range(3):
        for side in (-1,1):
            g=[]
            for u in (-1,0,1):
                for v in (-1,0,1):
                    q=[0,0,0];q[a]=side;q[(a+1)%3]=u;q[(a+2)%3]=v
                    if tuple(q) not in ix:
                        ix[tuple(q)]=len(vs);d=V(q).normalized()
                        vs.append(V(p)+mat@vert(d.x*s[0],d.y*s[1],d.z*s[2]))
                    g.append(ix[tuple(q)])
            for r in (0,1):
                for c in (0,1):
                    f=(g[3*r+c],g[3*r+c+1],g[3*r+c+4],g[3*r+c+3])
                    fs.append(tuple(reversed(f)) if side>0 else f)
    return geometry('Ball',vs,[tuple(reversed(f)) for f in fs])

bones=[]
def joint(name,parent,p):
    bones.append((name,parent,V(p)))
joint('Barrel',None,(0,0,1.03))
joint('Ribs','Barrel',(-.08,0,1.06))
joint('Neck','Barrel',(.70,0,1.12))
joint('Head','Neck',(1.075,0,1.38))
joint('Jaw','Head',(1.172,0,1.246))
joint('Bell','Neck',(1.020,0,.833))
joint('Tail','Barrel',(-.888,0,1.414))
joint('Switch','Tail',(-1.014,0,.859))
sides=[(-1,'R'),(1,'L')]
# A limb hangs from its elbow or stifle. scripts/herd.gd carries that joint round the shoulder blade or the hip,
# so the skin over the upper arm and the thigh only needs to fade between the limb and the trunk.
LIMBS={'Fore':[(.505,.80),(.570,.50),(.545,.166)],'Hind':[(-.58,.80),(-.788,.545),(-.742,.166)]}
for s,side in sides:
    joint('Ear'+side,'Head',(1.116,.153*s,1.478))
    joint('Eye'+side,'Head',(1.317,.169*s,1.385))
    for limb,at in LIMBS.items():
        name=limb+side
        for part,parent,(x,z) in zip(('','Shin','Foot'),('Barrel',name,name+'Shin'),at):joint(name+part,parent,(x,.229*s,z))
ids={n:i for i,(n,par,p) in enumerate(bones)}
def skin(p):
    x,y,z=p;side='L' if y>0 else 'R';w=abs(y)
    # Along the neck: the withers and the brisket stay with the trunk, everything under the collar with the neck.
    neck=ease(((x-.58)*.96+(z-1.1)*.27+.10)/.52)
    # The throat gives over a longer way than the poll.
    drop=min(max(0,1.38-z),.28)
    head=ease(.5+(x-1.075+.35*drop)/(.16+.40*drop))*ease((z-.92)/.12)
    if x>0:
        limb='Fore'
        own=ease((1.24-z)/.46)*ease((x-.14)/.24)*(1-ease((x-.67)/.25))*ease((w-.01)/.16)
        shin=ease((.60-z)/.20)
    else:
        limb='Hind'
        # The front edge of the thigh leans back towards the hock.
        low=min(max(0,.80-z),.15)
        own=ease((1.14-1.0*max(0,-.70-x)-z)/.36)*(1-ease((x+.56+.35*low)/(.40-.9*low)))*ease((w-.01)/.15)
        # Skin next to the udder stays with it.
        own*=1-.6*ease((z-.58)/.16)*(1-ease(depth(bag,vert(x,w,z))[0]/.10))
        shin=ease((.08-(x+.788)*.28-(z-.545)*.96)/.16)
    foot=ease((.226-z)/.12);limb+=side
    ribs=ease((.58-abs(x+.05))/.42)*ease((z-.52)/.21)
    trunk=(1-neck)*(1-own)
    return {'Barrel':trunk*(1-ribs),'Ribs':trunk*ribs,'Neck':neck*(1-head),'Head':neck*head,
        limb:(1-neck)*own*(1-shin),limb+'Shin':(1-neck)*own*shin*(1-foot),limb+'Foot':(1-neck)*own*shin*foot}
def tail_skin(p):
    t=ease((1.07-p.z)/.37)
    return {'Tail':1-t,'Switch':t}
def preview(p):
    x,y,z=p
    r=noise.noise_vector(p*3.1)[0]*.086+noise.noise_vector(p*9)[1]*.038
    d=min(((x+.64)**2+(.84*(z-1.20))**2)**.5-.39,((x-.395)**2+(z-1.37)**2)**.5-.375,((x-.01)**2+(z-.88)**2)**.5-.115,.77-x)
    if x>1.09:d=.061+.012*sin(x*37)-abs(y)
    if z<.63:d=.66-z
    return mix('fff1d9','a04e2d',ease(.5-(d+r)*38))
# ---- The sculpt ----
# Proportions follow photographs of Holstein and Fleckvieh cows: a level back, sharp withers,
# broad hooks, a deep barrel that is lowest before the udder and a loose dewlap.
body=[slab([((-.95,1.36),(-.93,1.17),[.04,.06,.06,.05,.03]),((-.915,1.41),(-.895,1.03),[.07,.12,.125,.10,.06]),
    ((-.85,1.455),(-.84,.86),[.10,.185,.205,.16,.10]),((-.70,1.50),(-.70,.71),[.13,.24,.27,.24,.18]),
    ((-.55,1.515),(-.55,.665),[.17,.275,.29,.27,.2]),((-.42,1.515),(-.42,.635),[.20,.30,.335,.325,.22]),
    ((-.25,1.50),(-.25,.615),[.15,.28,.365,.365,.24]),((-.05,1.497),(-.05,.62),[.14,.275,.38,.37,.24]),
    ((.15,1.503),(.15,.645),[.13,.265,.355,.34,.22]),((.35,1.518),(.35,.68),[.10,.23,.30,.285,.19]),
    ((.50,1.53),(.50,.69),[.075,.19,.255,.25,.18]),((.62,1.515),(.62,.69),[.07,.17,.235,.24,.17]),
    ((.73,1.49),(.75,.71),[.065,.14,.195,.205,.13]),((.80,1.482),(.87,.79),[.06,.115,.15,.145,.07]),
    ((.90,1.486),(.97,.90),[.06,.10,.125,.115,.05]),((1.0,1.503),(1.06,.99),[.065,.095,.115,.105,.05]),
    ((1.09,1.53),(1.14,1.065),[.075,.1,.115,.105,.06])])]
# The dewlap is a thin fold from the throat to the brisket.
body.append(slab([((.60,.90),(.60,.668),[.05,.06,.06]),((.72,.95),(.735,.655),[.045,.055,.055]),((.80,1.0),(.835,.70),[.035,.04,.045]),
    ((.88,1.05),(.915,.80),[.03,.03,.032]),((.97,1.10),(1.0,.905),[.03,.027,.027]),((1.08,1.15),(1.10,1.0),[.03,.027,.027])],16))
for s,side in sides:
    y=.229*s
    # Hind limb: pastern, fetlock, cannon, hock, gaskin and a flat thigh with an upright rear edge.
    body.append(loft([(-.70,y,.058,.06,.055),(-.716,y,.12,.057,.052),(-.742,y,.166,.066,.059),(-.748,y,.215,.053,.046),
        (-.755,y,.32,.049,.042),(-.765,y,.42,.058,.047),(-.784,y,.48,.077,.055),(-.80,y,.535,.089,.058),(-.782,y,.595,.087,.058),
        (-.75,y,.655,.108,.07),(-.715,y,.725,.155,.09),(-.69,y,.80,.202,.112),(-.685,y*.97,.90,.236,.128),(-.70,y*.95,1.05,.243,.132),
        (-.70,y*.93,1.2,.23,.12),(-.665,y*.9,1.34,.13,.08),(-.65,y*.85,1.42,.07,.05)],2))
    body.append(egg((-.835,y,.566),(.05,.035,.05)))
    # Pin bones stand out either side of the tail head, the inner thighs close up below them.
    body.append(egg((-.915,.150*s,1.335),(.062,.052,.062),n=20))
    body.append(egg((-.83,.12*s,1.13),(.085,.085,.19),n=20))
    # Fore limb: a round knee under a muscular forearm.
    body.append(loft([(.572,y,.06,.06,.055),(.558,y,.12,.057,.052),(.545,y,.166,.066,.059),(.549,y,.215,.051,.045),
        (.552,y,.31,.047,.041),(.556,y,.40,.052,.045),(.567,y,.452,.068,.059),(.572,y,.50,.073,.064),(.566,y,.55,.067,.059),
        (.558,y,.62,.079,.067),(.547,y,.70,.107,.083),(.532,y*.98,.78,.138,.098),(.535,y*.95,.88,.165,.11),(.585,y*.9,1.0,.165,.105),
        (.59,y*.82,1.12,.14,.09),(.555,y*.68,1.28,.11,.07),(.515,y*.5,1.44,.08,.05)],2))
# The last vertebrae make a ridge that runs into the tail.
body.append(loft([(-.68,0,1.462,.03,.03),(-.78,0,1.462,.05,.037),(-.86,0,1.452,.056,.042),(-.925,0,1.436,.05,.041),(-.955,0,1.422,.035,.03)],0,2))
torso=union(body,.010,4)
carve(torso,[(.036,(-.435,.285,1.45),(.075,.08,.06)),(-.046,(-.27,.25,1.37),(.115,.13,.095)),(-.030,(-.885,.090,1.44),(.07,.032,.05)),(-.034,(-.90,0,1.12),(.10,.024,.21)),(-.012,(-.855,.31,1.08),(.028,.1,.2)),(.014,(-.90,.24,1.02),(.05,.07,.16)),
    (-.026,(-.69,.2,1.43),(.14,.08,.06)),(.02,(-.70,.27,1.17),(.1,.1,.1)),(-.03,(-.44,.34,1.0),(.05,.15,.2)),
    (.02,(.73,.2,1.03),(.07,.08,.09)),(.02,(.55,.2,1.3),(.06,.1,.17)),(-.026,(.375,.28,1.1),(.05,.15,.26)),
    (-.02,(.81,.14,1.2),(.07,.08,.2)),(.012,(.46,.28,.86),(.1,.1,.08)),(-.012,(.94,.12,1.16),(.12,.06,.05)),
    (.01,(-.05,.03,.64),(.3,.1,.05))])
RAYS=[vert(cos(k*2.39996)*(1-h*h)**.5,sin(k*2.39996)*(1-h*h)**.5,h) for k in range(96) for h in [1-(2*k+1)/96]]
def open_sky(p,surface=None):
    # Ambient light that reaches a point of the finished sculpt past the legs, belly and udder.
    at,normal,_,_=(surface or flesh).find_nearest(p);at=at+normal*.012;lit=all_=0
    for d in RAYS:
        w=normal.dot(d)
        if w>.08:
            all_+=w
            if not flesh.ray_cast(at,d,.7)[0] and not bag.ray_cast(at,d,.7)[0]:lit+=w
    return lit/all_
def hide(p):
    x,y,z=p;q=vert(x,abs(y),z)
    shadow=.56+.44*open_sky(p)-.08*fall(q,(-.27,.25,1.36),(.10,.12,.08))-.07*fall(q,(-.44,.34,1.0),(.035,.15,.2))
    shadow*=.84+.16*ease(z/.46)
    # The tail shades the bare skin of the cleft below it.
    bare=ease((-.80-x)/.07)*exp(-(y/.045)**2)*ease((1.40-z)/.05)*ease((z-.84)/.1)
    shadow*=(1-.34*bare)*(1-.26*fall(q,(-.90,.088,1.42),(.07,.03,.055)))
    return mix('b9a49e','fffdf7',sat((z-.15)/1.245+.32*abs(y))).lerp(rgb('d9a898'),.7*bare)*(shadow*(.988+.035*noise.noise_vector(p*5)[1]))
# Sculpt the udder: four quarters on a common root, a deep groove between the halves and a softer one across them.
forms=[egg((-.51,0,.72),(.26,.15,.21),n=26)]
for s,side in sides:
    forms+=[egg((-.400,s*.106,.588),(.128,.104,.146),(0,.12,0),n=22),egg((-.612,s*.112,.590),(.128,.110,.150),(0,-.08,0),n=22),
        egg((-.507,s*.092,.632),(.215,.074,.146),n=22),egg((-.748,s*.068,.735),(.078,.076,.205),(0,-.20,0),n=20),
        egg((-.49,s*.105,.745),(.225,.084,.15),n=20)]
mammary=union(forms,.006,4)
def blush(p):
    # Pink skin that pales and takes on the coat where the udder grows out of the belly.
    x,y,z=p;q=vert(x,abs(y),z)
    c=mix('dc9c8e','efc0ac',ease((z-.37)/.09)).lerp(rgb('f7d6c4'),ease((z-.50)/.14))
    c=c*(1-.20*exp(-(y/.020)**2)*ease((z-.40)/.05)-.26*exp(-((x+.507)/.026)**2)*ease((.70-z)/.12))
    c=c*(.62+.38*open_sky(p,surface=bag))
    return c.lerp(hide(p),furred(q))
# The head is a straight wedge: a flat forehead, a level jaw, deep cheeks. The square muzzle is apart from
# the narrower lower jaw, so the upper lip hangs over the mouth.
def lips(x,y):return 1.092-.007*ease(abs(y)/.075)
head=union([slab([((1.09,1.535),(1.11,1.09),[.075,.1,.112,.105,.05]),((1.15,1.562),(1.165,1.072),[.095,.116,.125,.12,.055]),
    ((1.215,1.535),(1.22,1.06),[.105,.125,.126,.115,.05]),((1.28,1.477),(1.28,1.055),[.1,.12,.114,.096,.045]),
    ((1.34,1.418),(1.335,1.056),[.075,.1,.098,.082,.042]),((1.40,1.36),(1.39,1.06),[.055,.08,.085,.073,.042]),
    ((1.45,1.314),(1.435,1.061),[.045,.066,.074,.068,.04])],24,2.6),
  slab([((1.41,1.35),(1.40,1.090),[.05,.074,.080,.077,.055]),((1.47,1.298),(1.46,1.083),[.05,.073,.080,.080,.062]),
    ((1.52,1.258),(1.51,1.079),[.055,.080,.089,.091,.075]),((1.565,1.231),(1.555,1.077),[.062,.088,.097,.099,.083]),
    ((1.598,1.212),(1.592,1.077),[.062,.086,.095,.096,.084]),((1.620,1.195),(1.616,1.080),[.054,.076,.082,.084,.074]),
    ((1.632,1.176),(1.629,1.090),[.040,.060,.066,.066,.056])],24,3),
  slab([((1.40,1.125),(1.39,1.058),[.06,.07,.042]),((1.47,1.11),(1.46,1.055),[.062,.066,.044]),((1.53,1.098),(1.52,1.046),[.062,.063,.046]),
    ((1.57,1.090),(1.555,1.040),[.058,.059,.042]),((1.592,1.085),(1.580,1.045),[.047,.047,.034]),((1.604,1.08),(1.596,1.057),[.032,.032,.024])],16,2.6)]+
    [egg((1.272,.098*s,1.396),(.062,.034,.045),(0,.5,-s*.5),20) for s,_ in sides]+
    [egg((1.258,.106*s,1.424),(.062,.028,.02),(0,.45,-s*.45),20) for s,_ in sides]+
    [egg((1.598,.066*s,1.160),(.037,.027,.036),n=20) for s,_ in sides]+
    [egg((1.225,.070*s,1.2),(.105,.05,.095),(0,.35,0),20) for s,_ in sides],.0055,4)
carve(head,[(-.014,(1.345,.11,1.335),(.05,.05,.032)),(.011,(1.35,.10,1.262),(.09,.05,.015)),(-.008,(1.42,.09,1.20),(.05,.05,.035)),
    (-.006,(1.21,.03,1.52),(.05,.03,.04)),(-.009,(1.17,.13,1.30),(.03,.05,.09)),(-.013,(1.195,.125,1.455),(.035,.05,.03)),
    (-.006,(1.545,.05,1.235),(.03,.022,.02)),(.005,(1.50,.03,1.285),(.08,.018,.05)),(-.006,(1.475,.08,1.135),(.02,.04,.03)),
    (.007,(1.31,.08,1.075),(.10,.05,.018)),(-.007,(1.33,.11,1.12),(.07,.05,.02))])
def cheek(p):
    x,y,z=p;q=vert(x,abs(y),z)
    value=1-.34*fall(q,(1.276,.125,1.385),(.05,.06,.034))-.2*fall(q,(1.12,.12,1.46),(.06,.06,.05))
    value-=.16*fall(q,(1.35,.1,1.335),(.05,.05,.03))+.13*fall(q,(1.17,.13,1.28),(.03,.06,.1))
    # Dark round the nostrils and in the corner of the mouth.
    value-=.30*fall(q,(1.612,.062,1.156),(.03,.030,.022))+.75*ease((x-1.44)/.02)*exp(-((z-lips(x,y))/.004)**2)
    value-=.16*fall(q,(1.45,.08,1.09),(.03,.03,.02))
    return mix('cdb5a8','fffaf0',(z-1.02)*4)*value
sculpt=union([torso,head],.0065,1)
def surface(o):return BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
flesh,bag=surface(sculpt),surface(mammary)

def face_out(o):
    bm=bmesh.new();bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(o.data);bm.free()
    return o
# ---- The cage: quads only, built for y >= 0 and mirrored ----
HALF=20 # quads from the spine to the belly
HOLE=(12,17) # columns taken by a leg
class Cage:
    def __init__(self,tree):self.v,self.f,self.fixed,self.tree=[],[],set(),tree
    def add(self,p):
        self.v.append(V(p));return len(self.v)-1
    def quad(self,*k,slot=0):self.f.append([list(k),slot])
    def mid(self,k):return abs(self.v[k].y)<1e-6
    def relax(self,rounds,step=.5,low=-1):
        near=[set() for _ in self.v]
        for q,_ in self.f:
            for k in range(4):near[q[k]].add(q[k-1]);near[q[k-1]].add(q[k])
        for _ in range(rounds):
            new=list(self.v)
            for k,p in enumerate(self.v):
                if k in self.fixed or not near[k]:continue
                mid=self.mid(k);sum_=V((0,0,0));w=0
                for j in near[k]:
                    twice=2 if mid and not self.mid(j) else 1
                    sum_+=self.v[j]*twice;w+=twice
                q=p.lerp(sum_/w,step)
                if mid:q.y=0
                at=self.tree.find_nearest(q)[0]
                if mid:at.y=0
                new[k]=at if at.z>low else q
                if not mid:new[k].y=max(new[k].y,.004)
            self.v=new
    def loops(self,centre,levels,slots,right,up,size=1):
        # Swap the block of quads round the nearest vertex for concentric loops of 8*size.
        # The last level is a pole, 'cap' closes the loop with a strip and None leaves it open.
        c=V(centre);inner=[k for k in range(len(self.v)) if not self.mid(k)]
        hub=min(inner,key=lambda k:(self.v[k]-c).length);block={hub}
        for _ in range(size):
            cells=[f for f in self.f if block&set(f[0])]
            block={k for q,_ in cells for k in q}
        assert len(cells)==4*size*size
        edges={(q[i-1],q[i]) for q,_ in cells for i in range(4)}
        step={a:b for a,b in edges if (b,a) not in edges}
        count=8*size;ring=[next(iter(step))]
        while len(ring)<count:ring.append(step[ring[-1]])
        assert step[ring[-1]]==ring[0] and not any(map(self.mid,ring))
        angle=lambda k:math.atan2((self.v[k]-c).dot(up),(self.v[k]-c).dot(right))
        turn=sum(math.remainder(angle(ring[(k+1)%count])-angle(ring[k]),2*pi) for k in range(count))
        d=2*pi/count*(1 if turn>0 else -1)
        base=math.atan2(sum(sin(angle(k)-i*d) for i,k in enumerate(ring)),sum(cos(angle(k)-i*d) for i,k in enumerate(ring)))
        self.f=[f for f in self.f if not any(f is g for g in cells)]
        for n,level in enumerate(levels[:-1]):
            new=[level(cos(base+i*d),sin(base+i*d)) for i in range(count)]
            if n==0:
                for k,p in zip(ring,new):self.v[k]=p
            else:
                ids_=[self.add(p) for p in new]
                for i in range(count):self.quad(ring[i],ring[(i+1)%count],ids_[(i+1)%count],ids_[i],slot=slots[n-1])
                ring=ids_
            self.fixed.update(ring)
        if levels[-1]=='cap':
            for f in cap(ring):self.quad(*f,slot=slots[-1])
        elif levels[-1]:
            self.v[hub]=V(levels[-1]);self.fixed.add(hub)
            for i in range(0,count,2):self.quad(hub,ring[i],ring[(i+1)%count],ring[(i+2)%count],slot=slots[-1])
    def mirror(self,name):
        used=sorted({k for q,_ in self.f for k in q});new={k:i for i,k in enumerate(used)}
        self.v=[self.v[k] for k in used];self.f=[[[new[k] for k in q],slot] for q,slot in self.f]
        n=len(self.v);other={};vs=list(self.v)
        for k in range(n):
            if self.mid(k):other[k]=k
            else:
                other[k]=len(vs);vs.append(vert(self.v[k].x,-self.v[k].y,self.v[k].z))
        fs=[tuple(q) for q,_ in self.f]+[tuple(other[k] for k in reversed(q)) for q,_ in self.f]
        o=geometry(name,vs,fs)
        for f,(_,slot) in zip(o.data.polygons,self.f*2):f.material_index=slot
        return face_out(o)
def table(rows,x):
    k=min(max(1,sum(r[0]<x for r in rows)),len(rows)-1)
    a,b=rows[k-1:k+1];t=sat((x-a[0])/(b[0]-a[0]))
    return [i+(j-i)*t for i,j in zip(a[1:],b[1:])]
def oval(a,b,t):return 1/((cos(t)/a)**2+(sin(t)/b)**2)**.5
cage=Cage(flesh)
def cast(c,d,guess,lo=.75,hi=1.25):
    far=flesh.ray_cast(c,d,guess*hi)[3]
    return c+d*max(guess*lo,far if far else guess)
# Along the spine: x, height of the axis, half width, half height, tilt of the ring in degrees.
SPINE=[(-.90,1.21,.2,.25,0),(-.83,1.167,.24,.318,0),(-.70,1.137,.27,.37,0),(-.55,1.12,.29,.395,0),(-.42,1.1,.33,.41,0),(-.25,1.078,.365,.42,0),
       (-.05,1.07,.38,.428,0),(.15,1.077,.355,.426,0),(.35,1.1,.3,.42,0),(.50,1.11,.26,.42,2),(.62,1.1,.24,.415,8),(.72,1.1,.2,.41,15),
       (.80,1.13,.165,.38,22),(.91,1.19,.13,.32,27),(1.03,1.265,.115,.26,20),(1.1,1.3,.115,.235,4),(1.18,1.302,.125,.235,-12),(1.28,1.255,.125,.2,-20),
       (1.38,1.205,.09,.155,-22),(1.46,1.18,.078,.12,-22),(1.54,1.142,.096,.098,-22),(1.58,1.13,.092,.082,-22)]
HIND=[-.90,-.818,-.734,-.648,-.56,-.47]
FORE=[.40,.478,.556,.634,.712]
STATIONS=HIND+[-.395,-.32,-.245,-.17,-.095,-.02,.055,.13,.205,.275,.34]+FORE+[.765,.815,.862,.908,.954,1.,1.045,
          1.088,1.126,1.160,1.192,1.222,1.252,1.282,1.312,1.341,1.369,1.395,1.420,1.443,1.465,1.487,1.508,1.529,1.549,1.57]
MOUTH=13 # column of the crease between the lips
grid=[]
for x in STATIONS:
    z,wide,high,tilt=table(SPINE,x);tilt*=pi/180
    up=vert(-sin(tilt),0,cos(tilt));row=[]
    for j in range(HALF+1):
        t=pi*j/HALF
        if x>1.36:
            # Shift the columns so that one of them follows the mouth.
            to=pi/2+math.atan2(z-lips(x,.08),.085)
            t+=((to*j/MOUTH if j<MOUTH else to+(pi-to)*(j-MOUTH)/(HALF-MOUTH))-t)*ease((x-1.36)/.07)
        d=up*cos(t)+Y*sin(t)
        if j in (0,HALF):d.y=0
        p=cast(vert(x,0,z),d,oval(high,wide,t))
        if j in (0,HALF):p.y=0
        row.append(cage.add(p))
    grid.append(row)
legs=[(0,len(HIND)-1),(STATIONS.index(FORE[0]),STATIONS.index(FORE[-1]))]
for i in range(len(grid)-1):
    for j in range(HALF):
        if any(a<=i<b for a,b in legs) and HOLE[0]<=j<HOLE[1]:continue
        cage.quad(grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j+1])
def close(row,direction,slot,hole=0):
    # Rump and nose: a square grid instead of a pole.
    m=HALF//4;g={}
    for c in range(m+1):g[0,c]=row[c];g[2*m,c]=row[HALF-c]
    for r in range(2*m+1):g[r,m]=row[m+r]
    at=lambda r,c:cage.v[g[r,c]]
    for r in range(1,2*m):
        for c in range(m):
            u=c/m;t=r/(2*m)
            p=at(0,0).lerp(at(2*m,0),t).lerp(at(r,m),u)+at(0,c).lerp(at(2*m,c),t)-at(0,0).lerp(at(0,m),u).lerp(at(2*m,0).lerp(at(2*m,m),u),t)
            hit=flesh.ray_cast(p,direction,.3)[0]
            p=hit or p
            if c==0:p.y=0
            g[r,c]=cage.add(p)
    for r in range(2*m):
        for c in range(m):
            if r<hole and c<hole:continue
            q=[g[r,c],g[r,c+1],g[r+1,c+1],g[r+1,c]]
            cage.quad(*(q if row is grid[0] else reversed(q)),slot=slot)
    return g
g=close(grid[0],-X,0,2)
# The tail grows out of the rump: x, z, half width, half thickness.
TAIL=[(-.938,1.436,.050,.040),(-.958,1.421,.045,.037),(-.971,1.392,.040,.035),(-.977,1.352,.037,.033),(-.981,1.285,.033,.030),(-.985,1.20,.030,.028),
      (-.989,1.09,.027,.0255),(-.995,.98,.025,.0235),(-1.003,.87,.023,.022),(-1.012,.76,.021,.0205),(-1.023,.66,.019,.019),(-1.034,.57,.017,.017)]
rim=[g[0,0],g[0,1],g[0,2],g[1,2],g[2,2],g[2,1],g[2,0]]
for i,(x,z,wide,thick) in enumerate(TAIL):
    a,b=TAIL[max(i-1,0)],TAIL[min(i+1,len(TAIL)-1)]
    along=vert(b[0]-a[0],0,b[1]-a[1]).normalized();back=vert(along.z,0,-along.x)
    if back.x>0 or i==0 and back.z<0:back=-back
    row=[]
    for k in range(7):
        t=pi*k/6;q=vert(x,0,z)+back*thick*cos(t)+Y*wide*sin(t)
        if k in (0,6):q.y=0
        row.append(cage.add(q))
    for k in range(6):cage.quad(rim[k],rim[k+1],row[k+1],row[k])
    cage.fixed.update(row);rim=row
g=close(grid[-1],vert(.9,0,-.43),0)
def lip(o,d,z,dig=0):
    # A point of the lips: straight out from the middle of the mouth at a given height above the crease.
    for _ in range(2):q=V((*(o+d*(cast(vert(*o,z(0)),vert(*d,0),.1,.3,2)-vert(*o,z(0))).length).xy,0));h=z(q)
    q=cast(vert(*o,h),vert(*d,0),.1,.3,2)-vert(*d,0)*dig
    return q
for j,lift,dig in ((MOUTH-1,.010,0),(MOUTH,0,.006),(MOUTH+1,-.011,0)):
    at=lambda q:(lips(q.x,q.y) if q else 1.088)+lift
    for i,x in enumerate(STATIONS):
        if x<1.44:continue
        k=grid[i][j];fade=ease((x-1.43)/.03)
        cage.v[k]=cage.v[k].lerp(lip(V((cage.v[k].x,0)),V((0,1)),at,dig*fade),fade);cage.fixed.add(k)
    end=cage.v[grid[-1][j]];turn_=math.atan2(end.y,end.x-1.52)
    for c in range(HALF//4):
        k=g[j-HALF//4,c];a=turn_*c/(HALF//4)
        cage.v[k]=lip(V((1.52,0)),V((cos(a),sin(a))),at,dig);cage.fixed.add(k)
        if c==0:cage.v[k].y=0
# Limbs: height, axis x, half depth, half width. Three loops sit on every knee, hock and fetlock.
LIMB=[[(.09,-.71,.055,.05),(.16,-.74,.064,.056),(.25,-.75,.05,.044),(.36,-.758,.05,.043),(.45,-.775,.066,.05),(.53,-.80,.088,.057),(.60,-.78,.088,.06),(.68,-.735,.125,.078),(.8,-.69,.2,.112)],
      [(.09,.565,.058,.052),(.17,.545,.066,.058),(.25,.55,.049,.043),(.36,.554,.049,.043),(.45,.567,.067,.058),(.50,.572,.072,.063),(.56,.565,.067,.059),(.68,.55,.098,.078),(.8,.532,.14,.1)]]
LOOPS=[[.755,.695,.645,.60,.56,.52,.48,.435,.375,.31,.245,.20,.165,.13,.10],[.76,.70,.65,.605,.565,.525,.485,.44,.375,.31,.245,.20,.165,.13,.10]]
for (a,b),limb,loops in zip(legs,LIMB,LOOPS):
    j0,j1=HOLE
    rim=[grid[i][j0] for i in range(b,a,-1)]+[grid[a][j] for j in range(j0,j1)]+[grid[i][j1] for i in range(a,b)]+[grid[b][j] for j in range(j1,j0,-1)]
    n=len(rim)
    for z in loops:
        x,deep,wide=table(limb,z);row=[]
        for k in range(n):
            t=pi/2-(b-a)*pi/n+2*pi*k/n
            row.append(cage.add(cast(vert(x,.229,z),vert(cos(t),sin(t),0),oval(deep,wide,t),.5,1.3)))
        for k in range(n):cage.quad(rim[(k+1)%n],rim[k],row[k],row[(k+1)%n])
        if z<.62:cage.fixed.update(row)
        rim=row
    for f in cap(rim):cage.quad(*f)
cage.relax(40)
def on_flesh(p):return flesh.find_nearest(p)[0]
eye=on_flesh((1.274,.14,1.385));eye.z=1.385;out=vert(.42,.907,0);side_=vert(.907,-.42,0)
ellipse=lambda c,r,u,a,b,d=V((0,0,0)):(lambda k,h:on_flesh(c+r*a*k+u*b*h)+d)
# The eyeball is a sphere set BACK behind the skin; the lids lie on it and roll in at the edge.
BALL,BACK=.030,.0205
def on_ball(u,h,lift):return max(BALL**2-u*u-h*h,0)**.5-BACK+lift
def lid(a,b,lift):
    def at(k,h):
        u=a*k*(1.12 if k>0 else 1);v=b*h*(1-.3*k*k)*(1.08 if h>0 else .92)
        return eye+side_*u+Z*(v-.12*u)+out*on_ball(u,v,lift)
    return at
def socket(k,h):return on_flesh(eye+side_*.041*k+Z*(.029*h-.005*k))+out*(.003+.004*max(h,0))
cage.loops(eye,[ellipse(eye,side_,Z,.064,.050),ellipse(eye,side_,Z,.051,.0385),socket,lid(.031,.0205,.0080),lid(.0268,.0138,.0050),lid(.0288,.0165,-.006),None],
           [0,0,0,0,2],side_,Z,2)
print('EYE',[round(q,4) for q in (eye-out*BACK).xzy])
nose=on_flesh((1.625,.060,1.158));print('NOSTRIL',[round(q,4) for q in nose.xzy]);wing=vert(-.52,.72,.42).normalized();deep=vert(-.88,-.35,-.12)
rise=wing.cross(deep).normalized();rise=rise if rise.z>0 else -rise
def nostril(a,b,d=0,puff=0):
    # A comma: round towards the middle of the nose, narrow where it curls round the wing.
    def at(k,h):
        q=nose+wing*(a*k)+rise*(b*h*(1-.32*k)-.16*a*k*k)
        return (on_flesh(q) if d<.01 else on_flesh(nose+(q-nose)*.8))+deep*d-deep*puff
    return at
cage.loops(nose,[nostril(.045,.034),nostril(.036,.0255,0,.004),nostril(.029,.0185,0,.0035),nostril(.0245,.0145,.007),nostril(.021,.012,.024),'cap'],[0,0,0,1,1],wing,rise,2)
cage.relax(6,.3)
hide_skin=cage.mirror('Skin')

def depth(tree,p):
    # Signed distance to a sculpt, negative inside, and the way out of it.
    # The faces of the cage are too large to tell the side by, so ask the dense sculpt behind it.
    at,normal,_,d=tree.find_nearest(p);by,out,_,_=flesh.find_nearest(p) if tree is coatside else (at,normal,0,0)
    if (p-by).dot(out)<0:d=-d
    return d,((p-at)/d if abs(d)>1e-5 else normal)
coatside=surface(hide_skin)
def hung(p):
    # 1 where the udder grows out of the belly or the rump, 0 where it only leans on the thighs.
    return max(ease((p.x+.56)/.10),ease((-.71-p.x)/.04)*ease((p.z-.72)/.06))
def furred(p):return ease((.036-depth(coatside,p)[0])/.03)*ease((p.z-.50)/.08)*hung(p)
class Blend:
    # The udder with a fillet towards the belly. Against the thighs it just goes on under the skin.
    def find_nearest(self,p):
        m=hung(p);k=.012+.075*m
        for _ in range(12):
            (a,ga),(b,gb)=depth(coatside,p),depth(bag,p);a+=.06*(1-m)
            h=max(k-abs(a-b),0)/k;w=.5+.5*max(-1,min(1,(b-a)/k))
            p=p-(ga*w+gb*(1-w)).normalized()*(min(a,b)-h*h*k/4)
        return p,
blend=Blend()
teat=Cage(blend)
LONG,WIDE=26,10
centre=vert(-.507,0,.62);rows=[]
def bowl(a,b):
    # Square to disc, disc to the udder below the line where it meets the hide. The columns are closer near the groove.
    b=b**1.15;u,v=a*(1-b*b/2)**.5,b*(1-a*a/2)**.5
    r=(u*u+v*v)**.5 or 1;top=.9
    at=lambda t:bag.ray_cast(centre,vert(u/r*sin(t),v/r*sin(t),-cos(t)),.6)[0]
    while top<2.6 and depth(coatside,at(top))[0]>0:top+=.01
    p=blend.find_nearest(at((u*u+v*v)**.5*top))[0]
    if b==0:p.y=0
    return teat.add(p)
for i in range(LONG+1):rows.append([bowl(2*i/LONG-1,j/WIDE) for j in range(WIDE+1)])
for i in range(LONG):
    for j in range(WIDE):teat.quad(rows[i][j],rows[i+1][j],rows[i+1][j+1],rows[i][j+1])
edge=[(0,j) for j in range(WIDE)]+[(i,WIDE) for i in range(LONG)]+[(LONG,j) for j in range(WIDE,-1,-1)]
inner=[rows[min(max(i,1),LONG-1)][min(j,WIDE-1)] for i,j in edge];rim=[rows[i][j] for i,j in edge]
# Three more loops run out over the belly, the last one dives under the hide.
for lap in range(3):
    run=[]
    for a,b in zip(inner,rim):
        q=teat.v[b];run.append(blend.find_nearest(q+(q-teat.v[a]).normalized()*(.014+.017*ease((q.x+.48)/.1)+.012*ease((-.7-q.x)/.05)))[0])
    for _ in range(6):
        run=[run[0]]+[blend.find_nearest(p.lerp((a+b)/2,.6*min(1,(.045/(a-b).length)**2)))[0] for a,p,b in zip(run,run[1:],run[2:])]+[run[-1]]
    if lap==2:
        run=[(p-out*(d+.005),d) for p in run for d,out in [depth(coatside,p)]];off=max(d for _,d in run);run=[p for p,_ in run]
    for p in (run[0],run[-1]):p.y=0
    new=[teat.add(p) for p in run]
    for k in range(len(edge)-1):teat.quad(rim[k],rim[k+1],new[k+1],new[k])
    inner,rim=rim,new
teat.fixed.update(rim);print('RIM off the hide, max',off)
teat.relax(24)
for x in (-.597,-.417):
    c=vert(x,.106,.45)
    level=lambda r,z,x=x:(lambda k,h:vert(x+r*k,.106+r*h,z))
    foot=lambda k,h,x=x:blend.find_nearest(vert(x+.052*k,.106+.050*h,.46))[0]
    teat.loops(c,[foot,level(.034,.4455),level(.0268,.433),level(.0245,.413),level(.0238,.391),level(.0208,.3725),level(.0125,.3625),vert(x,.106,.3602)],[0]*7,X,Y,2)
teat.relax(8,.3)
udder_skin=teat.mirror('Udder')
def settle(v):
    # The rim shades like the hide it lies on, so the seam does not show.
    at,_,f,_=coatside.find_nearest(v.co);face=hide_skin.data.polygons[f].vertices;at_=[hide_skin.data.vertices[k] for k in face]
    n=sum((q.normal*w for q,w in zip(at_,poly_3d_calc([q.co for q in at_],at))),V((0,0,0))).normalized()
    return v.normal.lerp(n,hung(v.co)*ease((.022-abs(depth(coatside,v.co)[0]))/.018)).normalized()
for f in udder_skin.data.polygons:f.use_smooth=True
udder_skin.data.normals_split_custom_set_from_vertices([settle(v) for v in udder_skin.data.vertices])
for o in (sculpt,mammary):bpy.data.objects.remove(o)

# ---- Painting and binding ----
# 0 hide, 1 leather, 2 brass, 3 eyes, 4 muzzle, 5 matte, 6 catchlight, 7 forelock, 8 horn, 9 mane, 10 ear, 11 number
pieces=[]
def finish(o,name,color,bone='Barrel',mode=5,sharp=None):
    # color and mode may be lists: one entry per material slot of the faces.
    if len(o.data.edges)==2*len(o.data.polygons):face_out(o) # closed quads: mirrored parts come inside out
    o.name=name;mesh=o.data
    colors,modes=[k if isinstance(k,list) else [k] for k in (color,mode)]
    pigment=mesh.color_attributes.new(name='Gouache',type='BYTE_COLOR',domain='CORNER')
    render=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='CORNER')
    attr=mesh.attributes.new(name='Surface',type='INT',domain='FACE')
    for f in mesh.polygons:
        c,mode=[k[min(f.material_index,len(k)-1)] for k in (colors,modes)]
        attr.data[f.index].value=mode;f.use_smooth=True
        for i in f.loop_indices:
            p=mesh.vertices[mesh.loops[i].vertex_index].co
            tint=rgb(c) if isinstance(c,str) else c(p)
            painted=tint if mode!=0 else V([a*b for a,b in zip(tint,preview(p))])
            pigment.data[i].color_srgb=(*painted,1)
            render.data[i].color_srgb=(*tint,1)
        f.material_index=0
    if sharp:mesh.set_sharp_from_angle(angle=sharp*pi/180)
    for v in mesh.vertices:
        for nm,k in (bone(v.co) if callable(bone) else {bone:1}).items():
            if k>=.002:(o.vertex_groups.get(nm) or o.vertex_groups.new(name=nm)).add([v.index],k,'REPLACE')
    pieces.append(o)
    return o
def coat(p):
    return hide(p).lerp(cheek(p),ease((p.x-1.)/.16)).lerp(rgb('f1e6da'),tail_part(p))
def lidded(p):
    # How far a point of the skin follows the blink of the eye.
    d=vert(p.x,abs(p.y),p.z)-eye;u=d.dot(side_)
    return 1-ease(((u/.034)**2+((d.z+.12*u)/.0215)**2)**.5/.85-1.25) if d.length<.07 else 0
def tail_part(p,start=-.932,width=.022):return ease((start-p.x)/width) if abs(p.y)<.06 else 0
def flesh_skin(p):
    t=tail_part(p,-.908,.066)
    if t:
        w={k:v*t for k,v in tail_skin(p).items()};w['Barrel']=1-t
        return w
    w=skin(p);h=w['Head'];k=lidded(p)
    if k:return {'Head':1-k,'EyeL' if p.y>0 else 'EyeR':k}
    # The lips part along the mouth, the cheek behind them stretches.
    j=ease((p.x-1.15)/.14)*ease((lips(p.x,p.y)-.001-p.z)/(.022+.10*(1-ease((p.x-1.22)/.2))))
    if h and j:w['Head']=h*(1-j);w['Jaw']=h*j
    return w
finish(hide_skin,'Continuous hide',[coat,lambda p:mix('8d5a55','150d0e',(vert(p.x,abs(p.y),p.z)-nose).dot(deep)/.017),'2a1917'],flesh_skin,[0,4,5])
def udder_bones(p):
    # The rim follows the hide, which the hind legs pull along; the bag itself hangs from the barrel.
    t=max(hung(p),ease((p.z-.62)/.08))*ease((.075-abs(depth(coatside,vert(p.x,abs(p.y),p.z))[0]))/.06)
    w={k:v*t for k,v in skin(p).items()};w['Barrel']+=1-t
    return w
finish(udder_skin,'Udder',blush,udder_bones,4)
# Fitted horn-coloured hoof walls and dewclaws.
for s,side in sides:
    for back,x in [(True,-.703),(False,.567)]:
        foot=('Hind' if back else 'Fore')+side+'Foot'
        for sign in [-1,1]:
            y=.229*s+.036*sign
            hoof=loft([(x+.036,y,.003,.098,.033),(x+.029,y,.02,.105,.036),(x+.012,y,.068,.088,.036),
                       (x-.002,y,.1,.071,.034),(x-.008,y,.112,.062,.026)],2,0,10)
            for v in hoof.data.vertices:v.co.x=x+(v.co.x-x)*.86;v.co.y=y+(v.co.y-y)*.92
            finish(hoof,'Cloven hoof',lambda p:mix('322425','897062',p.z*7.6),foot,8,sharp=62)
            finish(tube([(x-.064,y*.985,.184),(x-.078,y,.152),(x-.074,y,.120)],[.009,.019,.008],6,0),'Dewclaw','644339',foot)
low=surface(hide_skin)
def seat(p,lift=0):
    # The nearest point of the finished skin, lifted along its normal.
    at,normal,_,_=low.find_nearest(V(p));return at+normal*lift
for s,side in sides:
    rng=random.Random(895)
    for j in range(9):
        at=seat((rng.uniform(1.5,1.59),.12*s,rng.choice([rng.uniform(1.10,1.15),rng.uniform(1.05,1.075)])))
        d=vert(.35,s*.75,rng.uniform(-.9,.1))*rng.uniform(.02,.036)
        finish(ribbon([at,at+d*.6,at+d-Z*.004],[.0007,.0005,.0001],Z),'Whisker','d8c4ae','Head')
    # The shader draws the iris and the level pupil on the eyeball.
    eye_='Eye'+side
    anchor=vert(eye.x,eye.y*s,eye.z);outward=vert(out.x,s*out.y,0);tangent=vert(side_.x,s*side_.y,0)
    def E(u,h,d):return anchor+tangent*u+Z*(h-.12*u)+outward*d
    # Cut flat under the lower lid, or the ball shows through the thin skin there.
    dome=rings('Eye',[[anchor-outward*BACK+(outward*cos(a)+tangent*cos(t)*sin(a)+Z*max(sin(t)*sin(a),-.56))*BALL for t in [k*pi/6+pi/12 for k in range(12)]] for a in (1.25,.95,.62,.28)],0)
    finish(dome,'Eye','4a2c1a',eye_,3)
    hexagon=[E(.007+.0034*cos(k*pi/3),.0068+.0028*sin(k*pi/3),on_ball(.007,.0068,.0012)) for k in range(6)]
    finish(geometry('Glint',hexagon,cap(list(range(6)))),'Cloud glint','f4f3ee',eye_,6)
    for k in range(7):
        u=-.023+k*.0075;h=.0168*(1-.3*(u/.0265)**2);d=on_ball(u,h,.0065)
        finish(ribbon([E(u,h,d),E(u*1.12,h-.0005,d+.010),E(u*1.3,h-.006,d+.017)],[.0016,.0010,.0002],tangent),'Lashes','3a2820',eye_)
    # Horns leave the poll sideways, then turn up and forward to a dark tip.
    horn=[(1.150,.030,1.505,.036),(1.136,.085,1.535,.037),(1.124,.150,1.553,.032),(1.138,.212,1.578,.027),
          (1.168,.244,1.615,.021),(1.202,.256,1.658,.013),(1.226,.252,1.694,.002)]
    pts,r=smooth([(x,y*s,z) for x,y,z,_ in horn],[q[3] for q in horn],11)
    finish(tube(pts,r,10,0),'Horn',lambda p:mix('8f7d66','e9dfc6',ease((abs(p.y)-.10)/.06)).lerp(rgb('2b2523'),ease((p.z-1.605)/.055)),'Head',8)
    # Broad ears hang level under the horns with the hollow turned forward.
    ear='Ear'+side
    leaf=lambda t:table([(0,.36),(.14,.70),(.30,.95),(.48,1.04),(.66,.97),(.82,.76),(.93,.47),(1,.17)],t)[0]
    def earshape(t,v,inner):
        broad=leaf(t)
        return vert(1.108-.034*t+.048*broad*v*v-.016*broad+(.003 if inner else 0),s*(.066+.238*t),1.472+.010*sin(pi*t)-.022*t+.073*v*broad)
    rows=[]
    for k in range(9):
        t=[0,.13,.27,.42,.57,.71,.84,.94,1][k]
        rows.append([earshape(t,sin(a),False)+X*.011*(cos(a)-1) for a in [(j+.5)*pi/6-pi/2 for j in range(12)]])
    if s>0:rows.reverse()
    def lining(p):
        # Dark in the hollow, the colour of the coat towards the rim and the tip.
        t=sat((abs(p.y)-.066)/.238);v=(p.z-1.472-.010*sin(pi*t)+.022*t)/(.073*leaf(t))
        return mix('4a322d','f2e8e0',max(ease((abs(v)-.3)/.65),ease((t-.62)/.36)))
    pinna=rings('Pinna',rows,0)
    for f in pinna.data.polygons:
        if f.index<96:
            row,col=divmod(f.index,12);row=7-row if s>0 else row
            f.material_index=int(col<5)
    finish(pinna,'Ear',['f2e8e0',lining],ear,10)
    rng=random.Random(41)
    for k in range(11):
        t=rng.uniform(.10,.62);v=rng.choice([-1,-1,1])*rng.uniform(.70,.92);far=rng.uniform(.16,.30)
        a,b,c=earshape(t,v,True),earshape(t+far*.55,v*.62,True)+X*.012,earshape(min(t+far,.95),v*.30,True)+X*.010
        finish(ribbon([a,b,c],[.0045,.0032,.0003],Z),'Ear hair',rng.choice(['f2e8e0','e3d3c4','cdb6a4']),ear,10)
    if s<0:
        center=earshape(.62,-.5,False)
        finish(ball(center+X*.010,(.011,.011,.011)),'Tag pin','d9a02f',ear,2)
        pts=[(-.010,0),(.010,0),(.011,-.02),(.034,-.036),(.033,-.08),(-.033,-.08),(-.034,-.036),(-.011,-.02)]
        plate=[[center+vert(.006+ofs,b,a) for b,a in pts] for ofs in (-.003,.003)]
        finish(rings('Ear tag',plate,0),'Ear tag','f0b02c',ear,sharp=40)
        # The number is set by each cow's material.
        finish(geometry('Mark',[center+vert(.0098,b,a) for b,a in [(-.028,-.075),(.028,-.075),(.028,-.038),(-.028,-.038)]],[(0,1,2,3)]),'Number','ffba38',ear,11)
# Curly locks fall from the poll over the forehead.
for j in range(19):
    x=1.128+.062*((j*.618)%1);y=rand(-.062,.062);out_=1 if y>0 else -1
    pts=[];at=V((x,y,1.7))
    for k in range(5):
        pts.append(seat((at.x,at.y,1.70-(at.x-1.12)*.9),[-.004,.010,.009,.008,.0015][k]))
        at+=vert(.021+.004*sin(j),out_*.007+.006*sin(j*1.7+k*1.9),0)
    finish(tube(pts,[.009,.0125,.0115,.0085,.001],5,0),'Poll tuft',random.choice(['f3e6cf','fbf1dd','e6d3b6']),'Head',7)
# The switch lags a little behind the root of the tail.
for i in range(8):
    angle=i*2*pi/8;v=vert(cos(angle),sin(angle),0)
    end=rand(.272,.437)
    pts,r=smooth([vert(-1.029,0,.668),vert(-1.037,0,.573)+v*.018,vert(-1.052,0,.459)+v*.036,
            vert(-1.063,.024,end+.047)+v*.029,vert(-1.023,.044,end)+v*.045],[.012,.030,.037,.022,.001],7)
    finish(tube(pts,r,6,0),'Switch',random.choice(['deab69','eccf9d','f6dca6']),'Switch',9)
def girth(t):
    # The strap lies on the neck and hangs clear of the dewlap under the weight of the bell.
    d=vert(-.297*sin(t),cos(t),.955*sin(t));c=vert(.915,0,1.19)
    lie=max(low.ray_cast(c+vert(dx,0,dx*.37),d,1)[3] or 0 for dx in (-.05,0,.05))+.012
    return lie,max(lie,((cos(t)/.15)**2+(sin(t)/.3435)**2)**-.5 if sin(t)<0 else 0)
# The way round the neck from the lowest point on, without a kink where the strap leaves the skin.
TURN=240
lies,way=map(list,zip(*[girth(2*pi*k/TURN-pi/2) for k in range(TURN)]))
for i in range(24):way=[max(l,(way[k-1]+2*way[k]+way[(k+1)%TURN])/4) for k,l in enumerate(lies)]
def around(t):
    f=(t+pi/2)/(2*pi)*TURN%TURN;k=int(f);r=way[k]+(way[(k+1)%TURN]-way[k])*(f-k)
    return r*cos(t),r*sin(t)
def band(t,dx=0,r=0):
    # r goes straight out of the strap.
    (y,h),(y0,h0),(y1,h1)=around(t),around(t-.04),around(t+.04);k=r/math.hypot(y1-y0,h1-h0)
    y+=(h1-h0)*k;h-=(y1-y0)*k
    return vert(.915+dx-.297*h,y,1.19+dx*.37+.955*h)
# More rows where the strap bends more, above all under the throat.
STRAP=44
bends=[]
for k in range(TURN):
    a,b,c=[V(around(2*pi*(k+i)/TURN-pi/2)) for i in (0,1,2)]
    bends.append(((b-a).length,(b-a).angle(c-b)))
total=[sum(e) for e in zip(*bends)]
turns=[];gone=0
for k,(run,bend) in enumerate(bends):
    step=(run/total[0]+bend/total[1])/2*STRAP
    while len(turns)<STRAP and gone+step>=len(turns):turns.append(2*pi*(k+(len(turns)-gone)/step)/TURN-pi/2)
    gone+=step
# Leather strap; the two narrow outer strips are the welts.
section=[(-.052,0),(-.047,.013),(-.036,.0145),(.036,.0145),(.047,.013),(.052,0),(.047,-.005),(-.047,-.005)]
strap=rings('Leather',[[band(t,dx,r) for dx,r in section] for t in turns],0,True)
for f in strap.data.polygons:f.material_index=int(f.index%8 in (1,3))
finish(strap,'Leather collar',['fffaed','efb674'],skin,[1,5],sharp=38)
for s,side in sides:
    for t in [-.81,-.32,.18,.66]:
        m=t if s>0 else pi-t
        a,b=band(m,0,.012),band(m,0,.023)
        finish(tube([a,a.lerp(b,.7),b],[.0125,.0105,.005],6,0),'Brass studs','f0b445','Neck',2)
    finish(tube([band(a if s>0 else pi-a,x,.019) for a,x in [(-.13,-.06),(-.17,-.06),(-.17,.055),(-.13,.06),(.10,.06),(.12,.06),(.12,-.06),(.09,-.06)]],.0075,4,0,True),'Buckle','d99542','Neck',2)
# A loop under the strap holds the ring, and the bell hangs on the ring by its own loop. The ring turns in the first one, at the joint Bell.
under=band(-pi/2,0,.0145);at=under.x
def hung(y,z):return vert(at,y,under.z-z)
finish(tube([hung(*p) for p in [(.024,-.008),(.021,.013),(.009,.024),(-.009,.024),(-.021,.013),(-.024,-.008)]],.007,6,0),'Keeper','ffecd8','Neck',1)
finish(tube([hung(0,.041+.030*sin(t))+X*.027*cos(t) for t in [2*pi*k/14 for k in range(14)]],.006,5,0,True),'Bell ring','cb8643','Bell',2)
finish(tube([hung(*p) for p in [(.017,.092),(.015,.070),(.006,.059),(-.006,.059),(-.015,.070),(-.017,.092)]],.006,5,0),'Bell loop','cb8643','Bell',2)
assert (hung(0,.020)-next(p for n,q,p in bones if n=='Bell')).length<.004,hung(0,.020)
bell=loft([(at,0,under.z-.085-h,r,r*.85) for h,r in [(.110,.083),(.104,.089),(.096,.087),(.074,.07),(.029,.062),(.008,.047),(0,.02)]],2,0,14)
for f in bell.data.polygons:f.material_index=int(f.index<28)
finish(bell,'Cowbell',[lambda p:mix('99501b','ffc55a',(p.z-under.z+.198)/.083),'ffd77d'],'Bell',2,sharp=65)
finish(ball(hung(0,.205),(.021,.025,.031)),'Clapper','914929','Bell',2)
from collections import Counter
share=Counter()
for o in pieces:
    assert all(len(f.vertices)==4 for f in o.data.polygons),o.name
    share[o.name.split('.')[0]]+=len(o.data.polygons)
print('QUADS',sum(share.values()),share.most_common(40),flush=True)

cow=merge(pieces)
cow.name='Hazel | dairy herd'
m=cow.data
m.name='Dairy cow'
m.color_attributes.active_color_index=m.color_attributes.find('Gouache')
mat=bpy.data.materials.new('Chestnut and cream | gouache')
mat.use_nodes=True
nodes=mat.node_tree.nodes
attr=nodes.new('ShaderNodeVertexColor');attr.layer_name='Gouache';attr.location=(-350,320)
mat.node_tree.links.new(attr.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
m.materials.append(mat)
m.calc_loop_triangles()
def xyz(p):return (p.x,p.z,p.y)
# The game needs a separate vertex wherever the colour, the surface kind or a sharp edge splits one.
paint=m.color_attributes['Pigment'].data
surface_=m.attributes['Surface'].data
index={};corners=[];of=[0]*len(m.loops)
for f in m.polygons:
    for i in f.loop_indices:
        n=m.corner_normals[i].vector
        key=(m.loops[i].vertex_index,surface_[f.index].value,tuple(round(sat(k)*255) for k in paint[i].color_srgb[:3]),tuple(round(k*200) for k in n))
        if key not in index:index[key]=len(corners);corners.append((key,n.copy()))
        of[i]=index[key]
print('COW',len(corners),len(m.loop_triangles),len(bones),flush=True)
assert len(m.loop_triangles)<=15000
with open(root+'/Source/Heifer.bin','wb') as fp:
    def put(fmt,*values):fp.write(struct.pack('<'+fmt,*values))
    put('i',len(bones))
    for nm,parent,p in bones:
        put('B',len(nm));fp.write(nm.encode('ascii'))
        put('i3f',ids.get(parent,-1),*xyz(p))
    put('ii',len(corners),len(m.loop_triangles))
    for (k,kind,c,_),n in corners:
        v=m.vertices[k]
        influences=[(ids[cow.vertex_groups[g.group].name],g.weight) for g in v.groups if g.weight>0]
        influences.sort(key=lambda pair:-pair[1])
        assert 0<len(influences)<=4
        total=sum(w for i,w in influences)
        influences.extend([(0,0)]*(4-len(influences)))
        put('6f4B4B4f',*xyz(v.co),*xyz(n),*c,kind,*[i for i,w in influences],*[w/total for i,w in influences])
    # Godot's front faces are clockwise, Blender's are not.
    for t in m.loop_triangles:put('3i',*[of[i] for i in reversed(t.loops)])
rig=bpy.data.armatures.new('Dairy skeleton')
arm=bpy.data.objects.new('Hazel | rig',rig)
bpy.context.collection.objects.link(arm)
set_active(arm)
bpy.ops.object.mode_set(mode='EDIT')
for nm,parent,p in bones:
    b=rig.edit_bones.new(nm);b.head=p
    child=next((q for key,par,q in bones if par==nm and (key.endswith(('Shin','Foot')) or key in ['Switch','Head'])),None)
    b.tail=child if child is not None else p+X*.107
    if parent:b.parent=rig.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
cow.parent=arm
cow.modifiers.new('Skin','ARMATURE').object=arm
arm.hide_set(True)
set_active(cow)
cow.select_set(False)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        a=area.spaces.active;a.overlay.show_overlays=False;a.shading.color_type='VERTEX'
        rv=a.region_3d;rv.view_location=vert(.21,0,.875);rv.view_distance=3.52
        rv.view_rotation=vert(-.54,1,-.183).to_track_quat('-Z','Y')
bpy.ops.wm.save_as_mainfile(filepath=root+'/Source/Heifer.blend')
