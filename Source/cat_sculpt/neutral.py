# The sculpt into a neutral pose: straight body and tail, head ahead, legs side by side on one ground, halves evened out. -- in.npz out.npz
import sys,time;sys.path.insert(0,__import__('os').path.dirname(__file__))
from cam import *
import openvdb as vdb
from mathutils.kdtree import KDTree
a=sys.argv[sys.argv.index('--')+1:];d=np.load(a[0]);V,Q=d['v'].astype(np.float64),d['q'].astype(np.int64);t0=time.time()
def step(x):x=np.clip(x,0,1);return x*x*(3-2*x)
def spin(P,ang,c): # about Z through c, an angle for each point
    x,y=P[:,0]-c[0],P[:,1]-c[1];s,k=np.sin(ang),np.cos(ang);return np.stack([c[0]+x*k-y*s,c[1]+x*s+y*k,P[:,2]],1)
BODY,SHIFT=np.radians(4.5),-3.;HEAD,ROLL,HSHIFT,MID=np.radians(-21.8),np.radians(1.8),-13.8,np.array([0.,165.,100.])
def rigid(P):P=spin(P,np.full(len(P),BODY),(0,0));P[:,0]+=SHIFT;return P
# where the head's own turn and the body's agree: the pivot in the neck
def flat(ang,c,sh):k,s=np.cos(ang),np.sin(ang);R=np.array([[k,-s],[s,k]]);return R,np.array(c)-R@np.array(c)+np.array([sh,0])
Rb,tb=flat(BODY,(0,0),SHIFT);Rh,th=flat(HEAD,MID[:2],HSHIFT);R=Rh@Rb.T;t=th-R@tb;pivot=np.linalg.solve(np.eye(2)-R,t);print('SEE pivot of the head',pivot.round(1))
V=rigid(V);y,z=V[:,1],V[:,2];w=step((.55*(y-130)+.83*(z-90)+15)/95);V=spin(V,(HEAD-BODY)*w,pivot);r=ROLL*w;x,zz=V[:,0].copy(),V[:,2]-MID[2];V[:,0]=x*np.cos(r)+zz*np.sin(r);V[:,2]=MID[2]+zz*np.cos(r)-x*np.sin(r)
# the legs: middles of their sections, measured by facts.py: height, x, y
LEG=dict(FL=[(-252,-38,163),(-236,-35,154),(-220,-33,144),(-204,-34,140),(-172,-34,133),(-140,-36,129)],FR=[(-252,65,120),(-236,65,115),(-220,57+4,104),(-204,61,104),(-172,61,105),(-140,62,108)],HL=[(-252,-62,-121),(-236,-60,-126),(-220,-56,-136),(-204,-54,-142),(-172,-51,-143),(-140,-52,-122)],HR=[(-252,60,-125),(-236,59,-129),(-220,57,-135),(-204,51,-144),(-172,47,-146),(-140,47,-127)])
C={k:rigid(np.array([(p[1],p[2],p[0]) for p in q],float)) for k,q in LEG.items()};GROUND=-261.;y,z=V[:,1].copy(),V[:,2].copy();move=np.zeros_like(V)
wide=3+32*step((z+135)/75);side=np.clip(V[:,0]/wide,-1,1)
for pair,win in (('F',step((y-45)/30)),('H',step((-35-y)/35)*step((y+212)/6))):
    l,r=C[pair+'L'],C[pair+'R'];m=(l*[-1,1,1]+r)/2;up=step((-10-z)/110) if pair=='F' else step((-30-z)/100)
    for s,q,g in ((-1,l,m*[-1,1,1]),(1,r,m)):
        h=q[:,2];dx=np.interp(z,h[2:],(g-q)[2:,0]);dy=np.interp(z,h[2:],(g-q)[2:,1]);on=np.maximum(side*s,0)*win;paw=(on>.9)&(z<-200);low=np.percentile(z[paw],.2);k=on*up;move[:,0]+=dx*k;move[:,1]+=dy*k;move[:,2]+=(GROUND-low)*on*step((-60-z)/150);print('SEE leg',pair,s,'aside',(g-q)[0].round(1),(g-q)[-1].round(1),'lowest %.1f'%low)
V=V+move
# Even the halves out: half of the way to the mirror image, only its slow part, so the hair keeps its own life.
def coarse(V,st,n):
    T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]);g=vdb.FloatGrid.createLevelSetFromPolygons((V/st).astype(np.float32),triangles=T.astype(np.uint32),halfWidth=3.);p,q=g.convertToQuads(0.);p=p.astype(float)*st
    e=np.concatenate([q[:,[0,1]],q[:,[1,2]],q[:,[2,3]],q[:,[3,0]]]).astype(int);c=np.bincount(e.ravel(),minlength=len(p))
    for _ in range(n):p=p*.5+.5*np.stack([(np.bincount(e[:,0],p[e[:,1],k],len(p))+np.bincount(e[:,1],p[e[:,0],k],len(p)))/c for k in range(3)],1)
    n_=np.cross(p[q[:,2]]-p[q[:,0]],p[q[:,3]]-p[q[:,1]]);nv=np.stack([sum(np.bincount(q[:,k],n_[:,j],len(p)) for k in range(4)) for j in range(3)],1);return p,nv/np.maximum(np.linalg.norm(nv,axis=1),1e-9)[:,None]
def spread(P,D,at,cell,sig): # a smooth field from scattered moves
    lo=P.min(0)-6*cell;dim=(np.ceil((P.max(0)-lo)/cell)+6).astype(int);f=np.zeros((*dim,4));i=np.round((P-lo)/cell).astype(int);np.add.at(f,(i[:,0],i[:,1],i[:,2]),np.concatenate([D,np.ones((len(D),1))],1))
    r=int(3*sig);k=np.exp(-.5*(np.arange(-r,r+1)/sig)**2)
    for ax in range(3):f=sum(np.roll(f,j-r,ax)*k[j] for j in range(2*r+1))
    q=(at-lo)/cell;q=np.clip(q,0,np.array(dim)-1.001);j=np.floor(q).astype(int);u=q-j;out=np.zeros((len(at),4))
    for c in np.ndindex(2,2,2):out+=f[j[:,0]+c[0],j[:,1]+c[1],j[:,2]+c[2]]*np.prod(np.where(c,u,1-u),1)[:,None]
    return out[:,:3]/np.maximum(out[:,3:],1e-9)
def even(V,st,n,sig,part=None,name=''):
    p,nv=coarse(V,st,n);k=np.arange(len(p)) if part is None else np.where(part(p))[0];kd=KDTree(len(p));m=p*[-1,1,1];mn=nv*[-1,1,1]
    for i,q in enumerate(m):kd.insert(q,i)
    kd.balance();D=np.zeros((len(k),3));good=np.zeros(len(k),bool);far=[]
    for j,i in enumerate(k):
        for co,l,dist in kd.find_n(p[i],6):
            if nv[i]@mn[l]>.5:D[j]=(m[l]-p[i])/2;good[j]=dist<60;far.append(dist);break
    f=spread(p[k][good],D[good],V,st*1.5,sig);
    if part is not None:f*=part(V,1)[:,None]
    print('SEE even',name,'apart',np.percentile(far,[50,80,95]).round(1),'moved',np.percentile(np.linalg.norm(f,axis=1),[50,95]).round(1),round(time.time()-t0,1));return V+f
for r_ in range(4):V=even(V,7.,6,2.2,name='body')
face=lambda P,soft=0:(step((.55*(P[:,1]-130)+.83*(P[:,2]-90)-80)/25) if soft else .55*(P[:,1]-130)+.83*(P[:,2]-90)>70)
for r_ in range(4):V=even(V,3.,3,2.,face,'face')
# The neck was squeezed on the right by the turn: there the mirror image of the left takes over. Everything goes through one grid, which also renews the mesh.
st=float(a[2]) if len(a)>2 else 1.;T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]);g=vdb.FloatGrid.createLevelSetFromPolygons((V/st).astype(np.float32),triangles=T.astype(np.uint32),halfWidth=5.);R=int(134/st);out=vdb.FloatGrid(5.);K0,K1=int(-270/st),int(275/st);x=np.arange(-R,R+1)*st;z=np.arange(K0,K1+1)*st
for j0 in range(int(-385/st),int(340/st),90):
    D=np.zeros((2*R+1,90,K1-K0+1),np.float32);g.copyToArray(D,ijk=(-R,j0,K0));y=(j0+np.arange(90))*st
    s_=.55*(y[:,None]-130)+.83*(z[None]-90);w=step((y[:,None]-35)/35)*step((z[None]+95)/40)*step((s_+190)/60);w=w[None]*step((x[:,None,None]+7)/14)
    if w.max()>0:D=D*(1-w)+D[::-1]*w
    out.copyFromArray(D.astype(np.float32),ijk=(-R,j0,K0))
P,q=out.convertToQuads(0.);V,Q=P*st,q.astype(np.int64)
if (V[Q[:,0]]*np.cross(V[Q[:,1]],V[Q[:,2]])).sum()<0:Q=Q[:,::-1]
np.savez(a[1],v=V.astype(np.float32),q=Q);print('SEE done',round(time.time()-t0,1),'box',V.min(0).round(),V.max(0).round())
