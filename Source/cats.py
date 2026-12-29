"""Build the grey cat: a stocky British tom with a little Maine Coon in him, his skeleton, his painted fur and his collar.
The body is one formula, a smooth union of ellipsoids and rods. A cage of quads is laid on it with loops along the body, the legs,
round the eyes and along the mouth, and it takes its normals from the formula, so it looks rounder than it is.
Blender --background --factory-startup --python-exit-code 1 -P Source/cats.py
Centimetres here, metres in the files. The cat looks along +Y, X is his right, the ground is Z=0.
"""
import bpy, bmesh, os, random, math
import numpy as np
from math import sin, cos, pi, radians, atan2
from mathutils import Vector as V, Matrix
root=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
random.seed(77)
LIMIT=6000
def ease(x):
    t=max(0,min(1,x));return t*t*(3-2*t)
def pick(o):
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
    return o
def mesh(name,vs,fs):
    m=bpy.data.meshes.new(name);m.from_pydata([V(v) for v in vs],[],fs);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o)
    return o
def turn(axis,degrees):return Matrix.Rotation(radians(degrees),3,axis)

# ---- The joints ----
# He stands as a live cat does: long bones after tomcats (Vet. Sci. 2024, 11, 522), joints half open, the spine close under the back,
# the hip almost under the root of the tail and the knee level with the belly,
# the elbow level with the breast bone, the hock a quarter of the way up. tests/cats.gd measures it.
HEAD=V((0,23.4,36.8)) # middle of the skull; the face is measured from here
FORE=[(4.0,10.5,30.8),(4.7,15.4,24.2),(4.7,6.4,16.4),(4.0,7.5,5.0),(3.9,9.4,1.3)] # shoulder blade, shoulder, elbow, wrist, ball of the paw
HIND=[(4.0,-13.0,27.5),(5.2,-6.0,16.7),(4.6,-17.1,8.4),(4.4,-15.6,2.0),(4.4,-13.0,1.2)] # hip, knee, hock, heel of the paw, ball
PAWS=((3.9,9.4),(4.4,-13.0));TOE=.9 # where the paws stand and how broad they are
TAIL=[(0,-16.0,27.0),(0,-20.6,25.4),(0,-25.2,22.8),(0,-29.9,20.4),(0,-35.2,19.7),(0,-40.2,18.5),(0,-45.2,18.5)]
SPINE=[('Hips',-12.4,27.2),('Loin',-6.7,27.7),('Spine',-2.6,27.8),('Ribs',.9,27.4),('Chest',6.2,26.8),('Neck',12.0,27.6),('Nape',14.2,29.8),('Head',18.6,34.1)]
bones=[(n,SPINE[k-1][0] if k else None,(0,y,z),(0,*(SPINE[k+1][1:] if k<len(SPINE)-1 else (29,37.8)))) for k,(n,y,z) in enumerate(SPINE)]
bones+=[('Tail%d'%(k+1),'Tail%d'%k if k else 'Hips',TAIL[k],TAIL[k+1]) for k in range(6)]
for s,side in ((-1,'L'),(1,'R')):
    at=lambda p:(p[0]*s,p[1],p[2])
    for limb,names,parent in ((FORE,('Shoulder','Arm','Forearm','Hand'),'Chest'),(HIND,('Thigh','Shin','Hock','Foot'),'Hips')):
        for k,name in enumerate(names):bones.append((name+side,names[k-1]+side if k else parent,at(limb[k]),at(limb[k+1])))

# ---- The forms ----
# Each comes with the width of the fillet that joins it to the forms before it. Only the right half is listed, the left mirrors it.
FORMS=[];MARKS=[]
def ball(c,r,k=2.,t=Matrix.Identity(3)):FORMS.append(('ball',np.array(c,float),np.array(r,float),np.array(t),k))
def rod(pts,radii,first,k=.4):
    for i in range(len(pts)-1):FORMS.append(('rod',np.array(pts[i],float),np.array(pts[i+1],float),radii[i:i+2],k if i else first))
def shape(p):
    # Signed distance to the body, negative inside.
    p=np.array(p,float).reshape(-1,3).copy();p[:,0]=abs(p[:,0]);d=np.full(len(p),99.)
    for kind,a,b,c,k in FORMS:
        if kind=='ball':
            q=(p-a)@c;e=np.linalg.norm(q/b,axis=1);g=np.linalg.norm(q/(b*b),axis=1);f=np.where(g>1e-6,e*(e-1)/np.maximum(g,1e-6),-b.min())
        else:
            l=b-a;t=np.clip((p-a)@l/(l@l),0,1);f=np.linalg.norm(p-a-t[:,None]*l,axis=1)-(c[0]+(c[1]-c[0])*t)
        h=np.maximum(k-abs(d-f),0)/k;d=np.minimum(d,f)-h*h*k*.25
    for depth,c,r in MARKS:d=d-depth*np.exp(-(((p-c)/r)**2).sum(1))
    return d
def slope(p,h=.05):
    p=np.array(p,float).reshape(-1,3);g=np.zeros_like(p)
    for e in np.array([(1,-1,-1),(-1,-1,1),(-1,1,-1),(1,1,1)],float):g+=e*shape(p+e*h)[:,None]
    return g/np.maximum(np.linalg.norm(g,axis=1),1e-9)[:,None]
def settle(p,rounds=6):
    # Moves points along the slope onto the surface.
    p=np.array(p,float).reshape(-1,3)
    for _ in range(rounds):p=p-slope(p)*(shape(p)*.9)[:,None]
    return p
# The trunk: rump, a round belly with a small pouch, ribs, breast, and the blades of the shoulders a little over the back.
ball((0,-11.2,25.4),(7.4,6.3,6.9));ball((0,-1.4,23.5),(9.3,9.6,8.3),4);ball((0,6,23.4),(8.5,9.2,8.6),4);ball((0,11.9,24.3),(7.3,6.3,7.4),4);ball((0,-.4,17.9),(5.2,5.6,2.9),4)
ball((0,-12.4,26.2),(4.6,4.2,3.6),3);ball((0,-6.6,26.6),(5.8,5.6,5.0),4);ball((0,5.2,26.7),(5.4,9.8,4.1),4);ball((0,8.8,27.5),(4.6,6.2,4.2),4)
# The neck goes forward out of the shoulders and is thinner than the head.
ball((0,13.0,28.0),(7.2,5.8,6.8),4,turn('X',44));ball((0,17.0,32.0),(5.8,4.9,5.4),3,turn('X',46))
ball((0,14.8,26.0),(5.5,3.7,5.6),3,turn('X',12))
rod(TAIL,(2.75,2.3,2.2,2.25,2.2,1.95,1.35),2.3)
ball((3.9,11.8,26.6),(2.7,3.4,5.6),3,turn('X',28))
ARM=len(FORMS);ball((5.0,10.4,20.8),(3.3,4.2,5.4),2.4,turn('X',-38))
rod([(4.8,10.2,19.6),(4.75,7.9,15.6),(4.5,7.3,11.0),(4.05,7.6,5.4),(3.95,8.6,2.7)],(3.5,2.95,2.4,1.85,1.85),2.6);ball((5.4,5.6,15.4),(1.6,2.2,3.2),2.2,turn('X',-14));ARM=range(ARM,len(FORMS))
# The thigh: the muscle in front of the bone, the knee, and the muscles behind it, which run from the seat down to the calf. Without them the
# rump stands out behind the legs like a wedge.
ball((5.3,-9.4,21.2),(4.1,5.0,7.2),1.8,turn('X',30));ball((5.4,-6.6,16.4),(2.9,2.7,3.6),1.6,turn('X',30))
rod([(4.3,-13.7,22.6),(4.9,-12.6,16.8),(4.8,-13.8,12.4)],(3.2,2.8,1.9),3,2)
rod([(5.2,-7.0,15.9),(4.95,-11.3,12.4),(4.6,-16.4,8.7),(4.5,-16.3,5.4),(4.4,-15.1,2.7)],(2.7,2.3,1.6,1.55,1.7),1.6);ball((4.6,-17.9,8.7),(1.0,1.0,1.4),1)
for x,y in PAWS:
    y-=.4;ball((x,y-.2,1.8),(2.45*TOE,3.0,1.8),1.4)
    for dx,dy in ((-1.65,1.45),(-.58,2.3),(.58,2.3),(1.65,1.45)):ball((x+dx*TOE,y+dy,1.25),(.82*TOE,1.4,1.25),.5)
    for dx in (-1.12,0,1.12):MARKS.append((-.20,np.array((x+dx*TOE,y+3.1,1.5)),np.array((.15,1.4,1.3))))
# The head: a round skull, heavy cheeks, a short broad muzzle over a firm chin.
S=1.2
H=lambda x,y,z:HEAD+V((x,y,z))*S
def lump(c,r,k=1.6,t=Matrix.Identity(3)):ball(H(*c),[q*S for q in r],k,t)
lump((0,0,.1),(4.95,5.5,4.95),2);lump((0,2.2,1.7),(4.3,3.0,2.6),2.5);lump((3.3,.8,-1.75),(3.45,4.1,3.3),2.5,turn('Z',14));lump((2.3,-1.0,2.6),(2.4,2.6,2.0),2.5)
lump((0,2.6,-2.9),(3.0,3.3,1.9),2.5);lump((0,4.75,-.75),(1.4,2.7,1.45),1.5,turn('X',-26));lump((2.45,3.8,2.0),(1.9,1.35,.8),1.2,turn('Y',10))
lump((2.4,3.7,-1.5),(1.7,1.7,1.3),1.8);lump((0,5.2,-3.85),(1.6,1.65,1.1),1.3);lump((1.35,5.65,-2.45),(1.7,1.75,1.35),.8);lump((0,6.0,-1.9),(.95,.95,.8),.9)
# The scruff: one muscle from the shoulders to the back of the skull. Without it the top line breaks at the withers, at the collar and behind the ears.
rod([(0,12.8,29.5),(0,18.6,35.8)],(4.4,4.3),3)
for depth,c,r in ((-.12,(0,7.4,-2.5),(.3,1.2,.8)),(-.14,(1.5,6.0,-3.3),(1.6,1.6,.35)),(-.35,(1.5,4.8,.3),(.65,1.2,.8)),(-.25,(0,4.8,1.5),(1.1,1.1,.8)),(-.22,(3.3,4.6,-2.5),(.7,1.5,1.3))):
    MARKS.append((depth,np.array(H(*c)),np.array(r)*S))
MARKS+=[(-.45,np.array((4.8,1.9,17.0)),np.array((2.6,1.6,4)))]

# He is modelled short with a large head, that is easier to lay the cage on. At the end his back is pulled out between the legs
# and the head shrinks to its true size.
LONG,SMALL,AHEAD=6,.10,.4
NAPE=32.4 # the height where the neck passes into the head
def stretch(p):
    p=np.array(p,float).reshape(-1,3).copy();t=np.clip((5-p[:,1])/13,0,1);way=1+LONG*6*t*(1-t)/13;pull=LONG*t*t*(3-2*t)
    w=np.clip((p[:,1]-14+(p[:,2]-NAPE)*.35)/7,0,1);w=w*w*(3-2*w);c=np.array((0,18.5,33.4));p+=(c-p)*(SMALL*w)[:,None];p[:,1]+=AHEAD*w-pull
    return p,way
def crest(y):
    z=np.arange(43,30,-.02);return stretch((0,y,z[np.argmax(shape(np.c_[0*z,0*z+y,z])<0)]))[0][0]
# The back is level, from the withers the neck climbs in one soft bend and runs into the skull behind the ears. A step at the withers, at the
# collar or behind the ears looks like a hump; a live cat in profile bends 14 degrees in 2 cm at most.
way_=np.array([crest(y) for y in np.arange(-6,28,.5)]);tilt=np.degrees(np.arctan(np.diff(np.interp(np.arange(-8,24,2),way_[:,1],way_[:,2]))/2))
assert abs(np.diff(tilt)).max()<13,('the top line breaks',tilt.round())
# ---- The cage: quads, built for X >= 0 and mirrored ----
HALF=16 # quads from the spine to the belly
M=HALF//4
def among(forms,f,*a):
    # The same with a part of the forms.
    global FORMS;whole=FORMS;FORMS=forms;out=f(*a);FORMS=whole;return out
def cast(c,d,far=16):
    # From points inside straight out to the surface.
    c=np.array(c,float).reshape(-1,3);d=np.array(d,float).reshape(-1,3);d=d/np.linalg.norm(d,axis=1)[:,None];t=np.zeros(len(d))
    for _ in range(30):t=np.minimum(t+np.maximum(-shape(c+d*t[:,None]),0)*.9,far)
    return [V(p) for p in c+d*t[:,None]]
class Cage:
    def __init__(self):self.v,self.f,self.fixed=[],[],set()
    def add(self,p):self.v.append(V(p));return len(self.v)-1
    def quad(self,*k):self.f.append(list(k))
    def mid(self,k):return abs(self.v[k].x)<1e-4
    def relax(self,rounds,step=.5,only=lambda p:True):
        near=[set() for _ in self.v]
        for q in self.f:
            for k in range(len(q)):near[q[k]].add(q[k-1]);near[q[k-1]].add(q[k])
        free=[k for k in range(len(self.v)) if k not in self.fixed and near[k] and only(self.v[k])]
        for _ in range(rounds):
            new=[]
            for k in free:
                mid=self.mid(k);w=0;total=V((0,0,0))
                for j in near[k]:
                    twice=2 if mid and not self.mid(j) else 1;total+=self.v[j]*twice;w+=twice
                q=self.v[k].lerp(total/w,step)
                if mid:q.x=0
                new.append(q)
            for k,on in zip(free,settle(new,2)):self.v[k]=V((0 if self.mid(k) else max(on[0],.03),on[1],on[2]))
    def unfold(self,rounds=40):
        # In a deep crease the way to the surface is not clear and faces turn over: even out their corners until none is left.
        # A face is judged by its corners, its middle may lie inside the crease.
        near=[set() for _ in self.v]
        for q in self.f:
            for k in range(len(q)):near[q[k]].add(q[k-1]);near[q[k-1]].add(q[k])
        for n in range(rounds+1):
            c=[sum((self.v[k] for k in q),V((0,0,0)))/len(q) for q in self.f]
            at=slope(self.v)
            d=[(self.v[q[2]]-self.v[q[0]]).cross(self.v[q[-1]]-self.v[q[1]]).normalized().dot(V(at[q].mean(0)).normalized()) for q in self.f];way=-1 if sorted(d)[len(d)//2]<0 else 1
            bad=[k for k in range(len(d)) if d[k]*way<.35 and c[k].y<24]
            if not bad or n==rounds:break
            loose={k for f in bad for k in self.f[f]};loose=sorted(loose|{j for k in loose for j in near[k]});old=[p.copy() for p in self.v];new=[]
            for k in loose:
                total=V((0,0,0));w=0
                for j in near[k]:
                    twice=2 if self.mid(k) and not self.mid(j) else 1;total+=old[j]*twice;w+=twice
                new.append(old[k].lerp(total/w,.6))
            for k,p,on in zip(loose,new,settle(new,2)):
                p=p.lerp(V(on),.35);self.v[k]=V((0 if self.mid(k) else max(p.x,.03),p.y,p.z))
        print('UNFOLD rounds',n,'left',len(bad),[tuple(round(q,1) for q in c[k]) for k in bad][:8],flush=True)
    def loops(self,centre,levels,right,up):
        # Swap the 4 x 4 quads round the nearest vertex for concentric loops of 16, as in herd.py. The last loop stays open.
        c=V(centre)
        for hub in sorted((k for k in range(len(self.v)) if not self.mid(k)),key=lambda k:(self.v[k]-c).length):
            block={hub}
            for _ in range(2):
                cells=[f for f in self.f if block&set(f)];block={k for q in cells for k in q}
            if len(cells)==16 and len(block)==25 and not any(map(self.mid,block)):break
        print('EYE HUB off',round((self.v[hub]-c).length,2))
        edges={(q[i-1],q[i]) for q in cells for i in range(4)};step={a:b for a,b in edges if (b,a) not in edges};ring=[next(iter(step))]
        while len(ring)<16:ring.append(step[ring[-1]])
        angle=lambda k:atan2((self.v[k]-c).dot(up),(self.v[k]-c).dot(right))
        way=sum(math.remainder(angle(ring[(k+1)%16])-angle(ring[k]),2*pi) for k in range(16));d=2*pi/16*(1 if way>0 else -1)
        base=atan2(sum(sin(angle(k)-i*d) for i,k in enumerate(ring)),sum(cos(angle(k)-i*d) for i,k in enumerate(ring)))
        self.f=[f for f in self.f if not any(f is g for g in cells)];out=[]
        for n,level in enumerate(levels):
            new=[level(cos(base+i*d),sin(base+i*d)) for i in range(16)]
            if n==0:
                for k,p in zip(ring,new):self.v[k]=V(p)
            else:
                ids=[self.add(p) for p in new]
                for i in range(16):self.quad(ring[i],ring[(i+1)%16],ids[(i+1)%16],ids[i])
                ring=ids;self.fixed.update(ring)
            out.append(ring)
        return out
cage=Cage()
def arc(c,up,n):
    # Half a ring from the back round the right side to the belly.
    row=cast([c]*(n+1),[up*cos(pi*j/n)+V((sin(pi*j/n),0,0)) for j in range(n+1)]);row[0].x=row[n].x=0
    return [cage.add(p) for p in row]
# Stations along the body: Y and Z of the axis and how far the ring leans back, degrees.
AXIS=[(-15.2,25.8,0),(-12.6,25.3,0),(-9.6,24.6,0),(-6.8,23.8,0),(-4.2,23.3,0),(-1.9,23.2,0),(.4,23.3,0),(2.6,23.5,0),(4.6,23.7,2),(6.9,23.9,6),(9.2,24.2,12),(11.4,25.2,22),(13.2,26.8,34),
    (15.0,29.0,45),(16.8,31.3,49),(18.4,33.3,45),(20.0,34.8,37),(21.6,35.7,28),(22.9,36.2,20),(24.1,36.4,13),(25.2,36.4,7),(26.2,36.2,3),(27.1,35.9,0),(27.9,35.5,-2),(28.6,35.0,-3),(29.2,34.6,-3)]
HINDAT,FOREAT,HOLE=(0,4),(8,12),(8,12) # rows and columns taken by a leg
grid=[arc((0,y,z),V((0,-sin(radians(a)),cos(radians(a)))),HALF) for y,z,a in AXIS]
for i in range(len(grid)-1):
    for j in range(HALF):
        if not (HOLE[0]<=j<HOLE[1] and any(a<=i<b for a,b in (HINDAT,FOREAT))):cage.quad(grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j+1])
def close(row,front,hole=0):
    # Rump and muzzle: a square grid instead of a pole.
    g={}
    for c in range(M+1):g[0,c]=row[c];g[2*M,c]=row[HALF-c]
    for r in range(2*M+1):g[r,M]=row[M+r]
    at=lambda r,c:cage.v[g[r,c]]
    for r in range(1,2*M):
        for c in range(M):
            u=c/M;t=r/(2*M)
            p=at(0,0).lerp(at(2*M,0),t).lerp(at(r,M),u)+at(0,c).lerp(at(2*M,c),t)-at(0,0).lerp(at(0,M),u).lerp(at(2*M,0).lerp(at(2*M,M),u),t)
            p=cast(p-V((0,.6*front,0)),(0,front,0))[0]
            if c==0:p.x=0
            g[r,c]=cage.add(p)
    for r in range(2*M):
        for c in range(M):
            if r<hole and c<hole:continue
            q=[g[r,c],g[r,c+1],g[r+1,c+1],g[r+1,c]];cage.quad(*(q if front<0 else q[::-1]))
    return g
g=close(grid[0],-1,2)
# The tail: half a ring of seven points grows out of the hole in the rump.
rim=[g[0,0],g[0,1],g[0,2],g[1,2],g[2,2],g[2,1],g[2,0]];line=[V(p) for p in TAIL];STEPS=13
for i in range(STEPS):
    f=.5+(len(line)-1.52)*i/(STEPS-1);k=min(int(f),len(line)-2);c=line[k].lerp(line[k+1],f-k)
    tangent=lambda k:(line[min(k+1,len(line)-1)]-line[max(k-1,0)]).normalized()
    along=tangent(k).lerp(tangent(k+1),f-k).normalized();row=arc(c,V((0,along.z,-along.y)),6)
    for j in range(6):cage.quad(rim[j],rim[j+1],row[j+1],row[j])
    if i:cage.fixed.update(row)
    rim=row
tip=[cage.add(p) for p in cast([line[-1]]*3,[(0,-.8,.6),(0,-1,.05),(0,-.8,-.5)])]
for p in tip:cage.v[p].x=0
cage.fixed.update(tip)
cage.quad(rim[0],rim[1],rim[2],tip[0]);cage.quad(tip[0],rim[2],rim[3],tip[1]);cage.quad(tip[1],rim[3],rim[4],tip[2]);cage.quad(tip[2],rim[4],rim[5],rim[6])
muzzle=close(grid[-1],1)
# Legs: loops down to the paw, closer at the joints, and a 4 x 4 sole. Height, X, Y, lean back in degrees and down towards the belly.
LEGROW={} # which row of its leg a point of the cage is in, 0 is the edge where the leg leaves the body, .5 the bottom of the armpit
LEGS=[(HINDAT,[(19.0,5.2,-10.2,-5,31),(16.8,5.2,-9.5,-14,22),(14.8,5.1,-9.8,-24,12),(13.0,4.95,-11.1,-34),(11.2,4.8,-13.5,-36),(9.4,4.6,-15.9,-18),(7.4,4.5,-16.6,4),(5.4,4.45,-16.2,8),(3.7,4.4,-15.2,-6),(2.6,4.4,-14.0,-8),(1.5,4.4,-13.3,0),(.6,4.4,-13.2,0)]),
    (FOREAT,[(18.6,4.8,8.9,0,46),(17.6,4.8,8.3,0,38),(16.6,4.75,7.7,0,30),(14.8,4.7,7.2,0,12),(12.8,4.6,7.1,0),(10.4,4.5,7.2,0),(8.2,4.3,7.3,0),(6.5,4.15,7.5,0),(5.1,4.05,7.7,0),(3.8,4.0,8.2,0),(2.6,3.9,9.0,0),(1.5,3.9,9.4,0),(.6,3.9,9.4,0)])]
for (a,b),levels in LEGS:
    j0,j1=HOLE
    hind=(a,b)==HINDAT;rim=[grid[i][j0] for i in range(b,a,-1)]+[grid[a][j] for j in range(j0,j1)]+[grid[i][j1] for i in range(a,b)]+[grid[b][j] for j in range(j1,j0,-1)]
    for n,(z,x,y,lean,*roll) in enumerate(levels):
        # The ring starts in front on the outer side and goes back.
        t=[pi/4-2*pi*k/16 for k in range(16)];l=radians(lean);o=math.tan(radians(roll[0] if roll else 0))
        row=[cage.add(p) for p in cast([(x,y,z)]*16,[(cos(q),sin(q)*cos(l),sin(q)*sin(l)+cos(q)*o) for q in t],9)]
        for k in row:cage.v[k].x=max(cage.v[k].x,.5)
        n=n if hind else max(n-1,n/2);LEGROW.update(dict.fromkeys(row,n))
        for k in range(16):cage.quad(rim[(k+1)%16],rim[k],row[k],row[(k+1)%16])
        if n>1:cage.fixed.update(row)
        rim=row
    cell={}
    for k in range(5):cell[0,k]=rim[k];cell[k,4]=rim[4+k];cell[4,4-k]=rim[8+k];cell[4-k,0]=rim[(12+k)%16]
    for r in range(1,4):
        for c in range(1,4):
            p=(cage.v[cell[0,c]].lerp(cage.v[cell[4,c]],r/4)+cage.v[cell[r,0]].lerp(cage.v[cell[r,4]],c/4))/2
            cell[r,c]=cage.add((p.x,p.y,0));cage.fixed.add(cell[r,c]);LEGROW[cell[r,c]]=len(levels)-(not hind)
    for r in range(4):
        for c in range(4):cage.quad(cell[r,c],cell[r+1,c],cell[r+1,c+1],cell[r,c+1])
cage.relax(24,only=lambda p:p.y<24)
cage.unfold()
# The armpit. The elbow lies against the ribs, and skin joined there drags half of the belly along when the leg swings forward. So behind the arm
# the leg leaves the body higher, between the elbow and the shoulder, and the ribs run on beneath it. DEPTH says how far each column of the leg goes with this.
DEPTH=(0,.1,.3,.5,.75,1,1,1,.8,.45,.15,0,0,0,0,0);RIBS=[f for k,f in enumerate(FORMS) if k not in ARM];LIMB=[FORMS[k] for k in ARM]
PIT=[[k for k,n in LEGROW.items() if n==row and cage.v[k].y>0] for row in (0,.5,1,2,3)]
onto=lambda forms,p:V(among(forms,settle,p)[0])
def behind(p,a=V(FORE[1]),b=V(FORE[2])):d=(b-a).normalized();return (p-a).dot(V((0,d.z,-d.y)))
edge_=[cage.v[k].copy() for k,t in zip(PIT[0],DEPTH) if t>.7];heart=onto(RIBS,(5,7,15.8))
for k,p in enumerate(cage.v):
    far=min((p-q).length for q in edge_)
    if k not in LEGROW and far<4.5:cage.v[k]=p.lerp(onto(RIBS,p),(1-ease(far/4.5))*max(ease((behind(p)-1)/2.5),ease(4.5-p.x)*ease((16-p.y)/3)));cage.v[k].x*=p.x>1e-4
d=(V(FORE[1])-V(FORE[2])).normalized();c=V(FORE[2])+d*3.4;upper=[c+(p-c)*.95 for p in among(LIMB,cast,[c]*16,[V((cos(q),0,0))+V((0,d.z,-d.y))*sin(q) for q in (pi/4-2*pi*k/16 for k in range(16))])]
for *ring,t,high in zip(*PIT,DEPTH,upper):
    if not t:continue
    # The edge goes along the ribs up to the arm, then half way, then round the arm alone. Columns that go only a part of the way stay on the skin.
    rim=cage.v[ring[0]]
    for _ in range(40):
        rim=onto(RIBS,rim)
        if among(LIMB,shape,rim)[0]<0:break
        rim=rim+(heart-rim).normalized()*.2
    low=rim.lerp(high,.5);low-=V(among(RIBS,slope,low)[0])*.3
    for k,q in zip(ring,(rim,low,high)):cage.v[k]=onto(FORMS,cage.v[k].lerp(q,t)).lerp(q,ease((t-.6)/.4))
    for k in ring[3:]:cage.v[k]=cage.v[k].lerp(onto(LIMB,cage.v[k]),t)
near={}
for q in cage.f:
    for i in range(4):near.setdefault(q[i],set()).update((q[i-1],q[i-3]))
for _ in range(3):
    for k,q in {k:sum((cage.v[i] for i in near[k]),V())/len(near[k]) for row in PIT[:3] for k,t in zip(row,DEPTH) if t}.items():cage.v[k]=cage.v[k].lerp(q,.5)
cage.relax(3,.4,lambda p:p.y>22)
# The mouth: one column of the cage follows the lips, high in the middle, low under the pads.
LIPS=HEAD.z-3.15*S
def lips(x):return LIPS+.12-.42*math.exp(-((abs(x)-1.35)/.75)**2)+.25*ease((abs(x)-2.0)/1.2)
way=[grid[i][11] for i in range(len(grid)-4,len(grid))]+[muzzle[7,c] for c in (3,2,1,0)]
for lift,line_ in ((0,way),(.45,[k-1 for k in way[:4]]+[muzzle[6,c] for c in (3,2,1,0)])):
    for n,k in enumerate(line_):
        p=cage.v[k];a=radians(46+44*n/(len(line_)-1));d=(cos(a),sin(a),0) if n<len(line_)-1 else (0,1,0)
        for _ in range(3):p=cast((0,25.6,lips(p.x)+lift),d)[0]
        if n==len(line_)-1:p.x=0
        cage.v[k]=p;cage.fixed.add(k)
# Two more rows under the lip round the chin off; they run out at the corners of the mouth.
under=[k+1 for k in way[:4]]+[muzzle[8,c] for c in (3,2,1,0)];strip=[]
for n in range(len(way)-1):
    ends={way[n],way[n+1],under[n],under[n+1]};q=next(f for f in cage.f if set(f)==ends);strip.append((q,q[(q.index(way[n])+1)%4]==way[n+1]));cage.f=[f for f in cage.f if f is not q]
rows=[]
for drop in (.75,1.45):
    row=[None]
    for n in range(1,len(way)):
        a=radians(46+44*n/(len(way)-1));p=cast((0,25.6,cage.v[way[n]].z-drop),(cos(a),sin(a),0) if n<len(way)-1 else (0,1,0))[0]
        if n==len(way)-1:p.x=0
        row.append(cage.add(p))
    rows.append(row)
for n,(q,on) in enumerate(strip):
    a,b=way[n],way[n+1];c,d=under[n],under[n+1];u,w=rows
    for f in ([[a,b,u[1]],[a,u[1],w[1],c],[c,w[1],d]] if n==0 else [[a,b,u[n+1],u[n]],[u[n],u[n+1],w[n+1],w[n]],[w[n],w[n+1],d,c]]):cage.f.append(f if on else f[::-1])
cage.relax(4,.4,lambda p:p.y>23)
# The eyes: a ball set back behind the skin, the edge of the lids lies on it and rolls in.
# The opening is an almond: the upper lid is flatter than the lower one, the outer corner is higher, the inner one runs down to the nose.
BALL,BACK=1.62,1.34
eye=cast((2.95,24,HEAD.z+.75*S),(0,1,0))[0];out=V(slope(eye)[0]);out=(out+V((.10,.25,.05))).normalized();aside=V((0,0,1)).cross(out).normalized()*-1
aside=aside if aside.x>0 else -aside;aside=(aside+V((0,0,.20))).normalized();rise=out.cross(aside);rise=(rise if rise.z>0 else -rise).normalized();middle=eye-out*BACK
def on_ball(u,h,lift):return middle+aside*u+rise*h+out*(max((BALL+lift)**2-u*u-h*h,.05)**.5)
def socket(a,b,lift=0):return lambda k,h:V(settle(eye+aside*a*k+rise*b*h)[0])+out*lift
def almond(k,h):return 1.38*k,(.70 if h>0 else .98)*h*(.80+.20*abs(h))-.27*max(-k,0)**3+.10*max(k,0)**2
def lid(size,lift):return lambda k,h:on_ball(*(size*q for q in almond(k,h)),lift)
sockets=cage.loops(eye,[socket(2.30,1.80),socket(1.74,1.27,.04),lid(1.06,.13),lid(1.,.02),lid(1.05,-.35)],aside,rise)
cage.fixed.update(sockets[0]);cage.fixed.update(sockets[1]);cage.relax(6,.4,lambda p:p.y>23)
def mirrored(c):
    used=sorted({k for q in c.f for k in q});new={k:i for i,k in enumerate(used)};vs=[c.v[k] for k in used];other={}
    for k in used:
        if c.mid(k):other[k]=new[k]
        else:other[k]=len(vs);vs.append(V((-c.v[k].x,c.v[k].y,c.v[k].z)))
    return vs,[[new[k] for k in q] for q in c.f]+[[other[k] for k in q[::-1]] for q in c.f],new,other
vs,fs,rightward,leftward=mirrored(cage)
# Cut the skin open along the lips and hang a mouth behind them.
seam=[rightward[k] for k in way]+[leftward[k] for k in way[-2::-1]];double={}
for k in seam[1:-1]:double[k]=len(vs);vs.append(vs[k].copy())
for q in fs:
    if any(k in double for k in q):
        c=sum((vs[k] for k in q),V((0,0,0)))/len(q);at_=[vs[k] for k in q if k in double]
        if c.z<sum(p.z for p in at_)/len(at_)-.02:q[:]=[double.get(k,k) for k in q]
# A quad bent in a crease is cut along the flatter diagonal: whole, its halves would lie over each other in the texture.
def bend(a,b,c,d):return (vs[b]-vs[a]).cross(vs[c]-vs[a]).angle((vs[c]-vs[a]).cross(vs[d]-vs[a]),pi)
halves={}
for i,q in [(i,q) for i,q in enumerate(fs) if len(q)==4 and max(bend(*q),bend(*q[1:],q[0]))>radians(50)]:
    halves[i]=len(fs);halves[len(fs)]=i
    a,b,c,d=q if bend(*q)<bend(*q[1:],q[0]) else q[1:]+q[:1];q[:]=[a,b,c];fs.append([a,c,d])
SKIN=len(fs);jaw_=[double.get(k,k) for k in seam];deep=[[],[]]
# The lining has its own edge along the lips, so that it gets its own place in the texture.
edge_=[[],[]]
for row,own_ in ((edge_[0],seam),(edge_[1],jaw_)):
    for k in own_:row.append(len(vs));vs.append(vs[k].copy())
for k in seam:
    p=vs[k]
    for row,h in zip(deep,(.55,-.5)):row.append(len(vs));vs.append(V((p.x*.62,p.y-5.6+.10*p.x*p.x,LIPS+h)))
for i in range(len(seam)-1):fs+=[q[::-1] for q in ([edge_[0][i+1],edge_[0][i],deep[0][i],deep[0][i+1]],[edge_[1][i],edge_[1][i+1],deep[1][i+1],deep[1][i]],[deep[0][i+1],deep[0][i],deep[1][i],deep[1][i+1]])]
cat=mesh('Cat',vs,[q[::-1] for q in fs])
rims={k for ring in sockets[2:]+[PIT[1]]+[[k for k,t in zip(row,DEPTH) if t] for row in (PIT[0],PIT[2])] for r in ring for k in (rightward[r],leftward[r])}
at_=[f for f in cat.data.polygons if f.index<SKIN and not set(f.vertices)&rims];n=slope([v.co for v in cat.data.vertices]);area=lambda f:f.normal*f.area
folded=[f.center for f in at_ if (area(f)+(area(cat.data.polygons[halves[f.index]]) if f.index in halves else V())).dot(V(n[list(f.vertices)].mean(0)))<0]
print('FOLDED',len(folded),[tuple(round(q,1) for q in p) for p in folded][:12],flush=True);assert not folded
def shade(o):
    # The skin takes the normals of the formula, but the rims of lids and lips and all inside keep their own.
    for f in o.data.polygons:f.use_smooth=True
    own=rims|{k for row in deep for k in row}
    n=slope([v.co for v in o.data.vertices]);o.data.normals_split_custom_set_from_vertices([v.normal if v.index in own else V(n[v.index]) for v in o.data.vertices])
shade(cat)
pieces=[]
def piece(name,vs,fs,bone):
    o=mesh(name,vs,fs);b=bmesh.new();b.from_mesh(o.data);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o.data);b.free()
    for f in o.data.polygons:f.use_smooth=True
    if bone:o.vertex_groups.new(name=bone).add(list(range(len(vs))),1,'REPLACE')
    pieces.append(o);return o
def tube(rows,start=True,end=True):
    n=len(rows[0]);fs=[[i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j] for i in range(len(rows)-1) for j in range(n)]
    for on,at in ((start,0),(end,len(rows)*n-n)):
        if on:fs+=[[at+k,at+k+1,at+n-k-2,at+n-k-1] for k in range(n//2-1)]
    return [p for r in rows for p in r],fs
EARAT,EARUP,EARTO,EARLONG=(3.75,-.5,2.75),(.36,-.05,.93),(.56,.83,.04),6.3
earwide=lambda t:2.75*np.maximum(1-np.maximum(t,0)**1.7,0)**.62+.02
# The nose leather: a soft triangle on the end of the muzzle.
rows=[];TIP=HEAD.z-1.92*S
for i in range(5):
    t=i/4;h=.66-1.45*t;w=.92*(1-t)**.75+.16
    row=cast([(w*u*.6,24,TIP+h) for u in (-1,-.55,0,.55,1)],[(w*u*.4,5.5,0) for u in (-1,-.55,0,.55,1)])
    rows.append([p+V((0,(.24*(1-abs(u)**2.5)*(.05+.95*sin(pi*min(1,.8*t+.1)))+.09),0)) for p,u in zip(row,(-1,-.55,0,.55,1))])
piece('Nose',[p for r in rows for p in r],[[5*i+j,5*i+j+1,5*i+j+6,5*i+j+5] for i in range(4) for j in range(4)],'Head')
for s,side in ((-1,'L'),(1,'R')):
    f=lambda p:V((p.x*s,p.y,p.z))
    dome=[[f(middle+(out*cos(a)+(aside*cos(2*pi*j/12)+rise*sin(2*pi*j/12))*sin(a))*BALL) for j in range(12)] for a in (1.25,.95,.62,.28)]
    piece('Eye'+side,*tube(dome,False,True),'Head')
    # The ears are funnels with round tips, set wide apart, open to the front and to the side.
    foot=H(*EARAT);up=V(EARUP).normalized();face_=V(EARTO);face_=(face_-up*face_.dot(up)).normalized();across=face_.cross(up).normalized();across=across if across.x>0 else -across
    def leaf(t,a,inner):
        w=earwide(t);bow=(2.3*(1-t)**.9+.12)*(1-a*a)
        return f(foot+up*(EARLONG*t-.9*max(a,0)*max(1-t,0)**2)+across*(w*a+.30*t)-face_*(bow+(.0 if inner else .24*(1-a*a*.9)*(1-.5*t))))
    A=(-1,-.62,0,.62,1);rows=[[leaf(t,a,True) for a in A]+[leaf(t,a,False) for a in (.62,0,-.62)] for t in (-.08,.18,.42,.62,.79,.92,.985)]
    # Both sheets of the ear are cut along the same diagonals, or they would come through each other.
    vs_,fs_=tube(rows,False,True);cut=[]
    for q in fs_[:48]:cut+=[[q[0],q[1],q[2]],[q[0],q[2],q[3]]] if q[0]%8<4 else [[q[0],q[1],q[3]],[q[1],q[2],q[3]]]
    piece('Ear'+side,vs_,cut+fs_[48:],'Ear'+side)
    piece('Fang'+side,[f(V((.88+dx,29.7+dy,LIPS+.35))) for dx,dy in ((-.13,-.1),(.13,-.1),(0,.13))]+[f(V((.90,29.8,LIPS-.65)))],[[0,1,3],[1,2,3],[2,0,3]],'Head')
rows=[[V((w*cos(2*pi*k/6),y,LIPS-.12+h*sin(2*pi*k/6))) for k in range(6)] for y,w,h in ((25.4,.9,.34),(27.2,1.05,.32),(28.8,1.0,.24),(29.8,.74,.16),(30.2,.36,.08))]
piece('Tongue',*tube(rows),'Tongue')
# The collar: a blue strap round the neck, a ring and a bone with the name.
CENTRE,ALONG=V((0,16.9,32.0)),V((0,.71,.704));DOWN=V((0,.704,-.71));rows=[]
for k in range(28):
    a=2*pi*k/28;d=DOWN*cos(a)+V((sin(a),0,0));edge=[cast(CENTRE+ALONG*w,d)[0] for w in (-.62,.62)]
    lift=lambda w,h:edge[0].lerp(edge[1],.5+w/1.24)+d*h
    rows.append([lift(-.55,-.15),lift(-.46,.15),lift(.46,.15),lift(.55,-.15)])
piece('Collar',[p for r in rows for p in r],[[4*k+j,4*k+j+1,(4*k+5+j)%112,(4*k+4+j)%112] for k in range(28) for j in range(3)],None)
at=(rows[0][1]+rows[0][2])/2+V((0,.10,-.15));RING=at+V((0,.05,-.30))
rows=[]
for k in range(8):
    a=2*pi*k/8;d=V((0,cos(a)*.5+0,sin(a)));rows.append([RING+d*.42+(d*cos(b)+V((1,0,0))*sin(b))*.085 for b in (0,2*pi/3,4*pi/3)])
piece('Ring',[p for r in rows for p in r],[[3*k+j,3*k+(j+1)%3,(3*k+3+(j+1)%3)%24,(3*k+3+j)%24] for k in range(8) for j in range(3)],'Tag')
TAG=RING+V((0,.10,-1.28));edge=[]
for cx,cz,a0,a1 in ((1.62,.42,-40,130),(-1.62,.42,50,220),(-1.62,-.42,140,310),(1.62,-.42,230,400)):
    for k in range(5):a=radians(a0+(a1-a0)*k/4);edge.append((cx+.62*cos(a),cz+.60*sin(a)))
n=len(edge);grow=lambda f,y:[TAG+V((x*f,y,z*f)) for x,z in edge]
front,side=[],[];ring_=[*grow(.955,.13),*grow(1,.06),*grow(1,-.09)]
piece('Tag',ring_+[TAG+V((0,.13,0)),TAG+V((0,-.09,0))],[[r*n+k,r*n+(k+1)%n,(r+1)*n+(k+1)%n,(r+1)*n+k] for r in (0,1) for k in range(n)]+[[k,(k+1)%n,3*n] for k in range(n)]+[[2*n+(k+1)%n,2*n+k,3*n+1] for k in range(n)],'Tag')

# ---- The skeleton and the skin's weights ----
bones+=[('Jaw','Head',(0,22.4,LIPS+.3),(0,28.4,LIPS-1.4)),('Tongue','Jaw',(0,25.4,LIPS-.12),(0,30.2,LIPS-.12)),('Tag','Nape',RING+V((0,0,.4)),RING+V((0,0,-1.6)))]
for s_,side in ((-1,'L'),(1,'R')):
    f=lambda p:V((p.x*s_,p.y,p.z));bones+=[('Ear'+side,'Head',f(H(*EARAT)),f(H(*EARAT)+V(EARUP)*4)),('Lid'+side,'Head',f(middle),f(middle+aside*1.2))]
# Helpers without a joint of their own, cat_moves.py turns them. The half bones take half of the turn of a thigh or an arm, so the skin over the
# hip and the shoulder bends in two steps and does not cave in. The belly is pushed out when the back folds over it.
for side in 'LR':
    for n in ('Thigh','Arm'):
        a,b=next((p,q) for m,_,p,q in bones if m==n+side);bones.append(('Half'+n+side,'Hips' if n=='Thigh' else 'Shoulder'+side,a,b))
bones.append(('Belly','Spine',(0,-4,19.5),(0,-4,14.5)))
rig=bpy.data.armatures.new('Cat rig');arm=bpy.data.objects.new('Rig',rig);bpy.context.collection.objects.link(arm)
pick(arm);bpy.ops.object.mode_set(mode='EDIT')
for name,parent,a,b in bones:
    e=rig.edit_bones.new(name);e.head=a;e.tail=b;e.use_deform=not name.startswith(('Jaw','Tongue','Tag','Ear','Lid','Half','Belly'))
    if parent:e.parent=rig.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
own=[n.vector.copy() for n in cat.data.vertex_normals];pick(cat);arm.select_set(True);bpy.context.view_layer.objects.active=arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
assert all(v.groups for v in cat.data.vertices),sum(not v.groups for v in cat.data.vertices)
W=[{cat.vertex_groups[g.group].name:g.weight for g in v.groups} for v in cat.data.vertices]
def toward(k,bone,t):
    for n in W[k]:W[k][n]*=1-t
    W[k][bone]=W[k].get(bone,0)+t
# Blender's weights only say how a leg shares its skin among its own bones. A leg moves the skin near it, measured on the finished
# long cat; all the rest belongs to the back, cut across its line, so the sides follow the spine and not a knee.
joints={n:(V(stretch(p)[0][0]),V(stretch(q)[0][0])) for n,_,p,q in bones};BACK=[n for n,_,_ in SPINE]
line=[joints[n][0] for n in BACK]+[joints['Head'][1]]
def off(p,a,b):return (p-a-(b-a)*max(0,min(1,(p-a).dot(b-a)/(b-a).length_squared))).length
# How wide the passage at each joint is, cm: soft in the back, short on both sides of the collar, which sits on Nape alone.
SOFT=dict(Loin=2.8,Spine=3,Ribs=3,Chest=3.2,Neck=2.6,Nape=1.5,Head=1.5)
ACROSS={n:(line[k+1]-line[k-1]).normalized() for k,n in enumerate(BACK) if k};ACROSS['Neck']=V((0,.80,.60));ACROSS['Nape']=ACROSS['Head']=V(ALONG)
def trunk(p):
    w=[1]+[ease(.5+(p-joints[n][0]).dot(ACROSS[n])/(2*SOFT[n])) for n in BACK[1:]]+[0]
    for k in range(1,len(w)):w[k]=min(w[k],w[k-1])
    return {n:w[k]-w[k+1] for k,n in enumerate(BACK) if w[k]>w[k+1]}
# A leg grows out of the body as an own round form: its skin turns with its bones from the first row down, the seat behind it goes along, and
# the flank before the thigh and the breast before the arm stay with the back. So a leg that swings forward slides over the side and does not
# drag it into a hollow. Numbers are centimetres on the finished cat, u runs along the bone from joint to joint.
legrow={side[k]:n for side in (rightward,leftward) for k,n in LEGROW.items()}
pit={side[k]:t for side in (rightward,leftward) for row in PIT[:3] for k,t in zip(row,DEPTH)}
def swing(p,side):
    # How much of the skin beside a leg goes with the thigh, with the upper arm and with the shoulder blade.
    along=lambda n:((p-joints[n][0]).dot(joints[n][1]-joints[n][0])/(joints[n][1]-joints[n][0]).length_squared,off(p,*joints[n]));x=abs(p.x)
    a,b=joints['Thigh'+side];d=(b-a).normalized();u,_=along('Thigh'+side);ahead=(p-a).dot(V((0,-d.z,d.y)))
    thigh=ease((u+.15)/.7)*(1-ease((ahead+.8)/3))*ease((x-.4)/2.6)*ease((ahead+13)/4)
    u,far=along('Arm'+side);arm_=ease((u-.45)/.6)*(1-ease((far-2.4)/2.6))*ease((x-4)/2.5)*(1-ease((behind(p)-1)/2.5))
    return thigh,arm_,.95*(1-ease((along('Shoulder'+side)[1]-2.5)/5))*ease((x-1)/3)*ease((p.z-21)/6)
def bent(p,upper,lower):
    # Above a joint the skin turns with one bone, below with the other; behind a knee it has more way to do it.
    a,b=joints[upper];c=joints[lower][1];u,w=(a-b).normalized(),(c-b).normalized()
    return ease(.5+(p-b).dot((w-u).normalized())/(2*(2.5+.12*max(0,(p-b).dot((u+w).normalized())))))
for k,v in enumerate(cat.data.vertices):
    p=V(stretch(v.co)[0][0]);side='R' if p.x>0 else 'L';hind=p.y<0;row=legrow.get(k);chain=[n+side for n in (('Thigh','Shin','Hock','Foot') if hind else ('Arm','Forearm','Hand'))]
    if row and row>3:own_={n:W[k].get(n,0) for n in chain};total=sum(own_.values());W[k]={n:g/total for n,g in own_.items() if g};continue
    thigh,arm_,blade=swing(p,side);neck=1-ease(((p-joints['Neck'][0]).dot(ACROSS['Neck'])+2)/3);much=thigh if hind else arm_*neck;t=0
    if row is not None:
        t=pit.get(k,0);much=max(much,{0:.5,1:.9}.get(row,1)) if hind else max(much*(1-.7*t),.5 if row else .45-.25*t) if row<1 else max(much,.85) if row==1 else 1;t=0
    if hind or row and row>.5:t=bent(p,*chain[:2])*(1 if row else .5)
    own_={n:g for n,g in W[k].items() if n[:4]=='Tail'};rest=1-sum(own_.values())
    own_[chain[0]]=rest*much*(1-t);own_[chain[1]]=rest*much*t;own_['Shoulder'+side]=rest*(1-much)*blade*neck
    for n,g in trunk(p).items():own_[n]=rest*(1-much)*(1-blade*neck)*g
    W[k]=own_
# Evened out along the skin, so that no edge between a leg and the body is sharp; the neck keeps its clean cuts.
nearby=[set() for _ in W]
for e in cat.data.edges:nearby[e.vertices[0]].add(e.vertices[1]);nearby[e.vertices[1]].add(e.vertices[0])
calm=[v.co.y<12.5 or v.co.z<24 for v in cat.data.vertices]
def even(W,rounds):
    for _ in range(rounds):W=[w if not calm[k] or not nearby[k] else {n:.5*w.get(n,0)+.5*sum(W[i].get(n,0) for i in nearby[k])/len(nearby[k]) for n in set(w).union(*(W[i] for i in nearby[k]))} for k,w in enumerate(W)]
    return W
keep_={k:dict(W[k]) for k,n in legrow.items() if n>2}
for _ in range(6):
    W=even(W,1)
    for k,w in keep_.items():W[k]=dict(w)
for w,v in zip(W,cat.data.vertices):
    p=V(stretch(v.co)[0][0]);back=[n for n in w if n in BACK]
    t=.95*ease(1.5*(1-V((p.x/11,(p.y+5)/12,0)).length))*ease((23.5-p.z)/7)
    if t:
        w['Belly']=sum(w[n] for n in back)*t
        for n in back:w[n]*=1-t
    for side in 'LR':
        for n,base in (('Thigh',back+['Belly']),('Arm',back+['Shoulder'+side])):
            much=w.get(n+side,0);still=sum(w.get(m,0) for m in base);both=much+still
            if much<.004 or still<.004:continue
            share=min(1,much/both*(1.6 if n=='Arm' else 1));w[n+side]=both*max(0,2*share-1);w['Half'+n+side]=both*(1-abs(2*share-1))
            for m in base:
                if m in w:w[m]*=max(0,1-2*share)*both/still
W=even(W,2)
twin={a:b for row,own_ in zip(edge_,(seam,jaw_)) for a,b in zip(row,own_)};inside={k for row in deep for k in row};below=set(double.values())
# How far a point goes with the jaw: all of the chin, nothing at the corners of the mouth.
corner=max(abs(vs[seam[0]].x),1);jawed=lambda p:ease((p.y-22.8)/3.4)*max(0,1-(p.x/corner)**2)
for k,v in enumerate(cat.data.vertices):
    p=v.co
    if k in inside:
        t=0 if k in deep[0] else jawed(vs[jaw_[deep[1].index(k)]]);W[k]={'Head':1-t,'Jaw':t}
    elif k in below:t=jawed(p);W[k]={'Head':1-t,'Jaw':t}
    elif k in seam:W[k]={'Head':1}
    elif p.y>21 and p.z<lips(p.x):
        # The chin goes with the jaw, the cheeks behind the corner of the mouth stretch.
        toward(k,'Jaw',jawed(p)*ease((lips(p.x)-p.z+.4)/.5))
for a,b in twin.items():W[a]=dict(W[b])
for ring,part in zip(sockets[1:],(.5,1,1,1)):
    for c,r in enumerate(ring):
        h=(cage.v[r]-middle).dot(rise);t=part*ease((h-.05)/.45)
        for k,side in ((rightward[r],'R'),(leftward[r],'L')):W[k]={'Head':1-t,'Lid'+side:t}
def bind(o,weights):
    o.vertex_groups.clear()
    for k,w in enumerate(weights):
        best=sorted(w.items(),key=lambda e:-e[1])[:4];total=sum(e[1] for e in best)
        for n,g in best:
            if g/total>.004:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([k],g/total,'REPLACE')
bind(cat,W)
for o in pieces:
    # The strap does not stretch: all of it hangs on one bone, and so does the skin under it.
    if o.name=='Collar':bind(o,[{'Nape':1}]*len(o.data.vertices))
exec(compile(open(root+'/Source/cat_coat.py').read(),'cat_coat.py','exec'))
