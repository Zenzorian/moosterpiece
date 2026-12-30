# The roots of the whiskers off the pads of the lips: thin spikes are opened away, the pads evened out. -- in.npz out.npz voxel
import sys;sys.path.insert(0,__import__('os').path.dirname(__file__))
from cam import *
import openvdb as vdb
a=sys.argv[sys.argv.index('--')+1:];d=np.load(a[0]);V,Q=d['v'],d['q'].astype(np.int64);st=float(a[2]);T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]])
def step(x):x=np.clip(x,0,1);return x*x*(3-2*x)
g=vdb.FloatGrid.createLevelSetFromPolygons((V/st).astype(np.float32),triangles=T.astype(np.uint32),halfWidth=6.);lo=(np.array([-90,225,45])/st).astype(int);hi=(np.array([90,340,215])/st).astype(int);D=np.zeros(hi-lo+1,np.float32);g.copyToArray(D,ijk=tuple(int(q) for q in lo))
def ball(D,r,f):
    o=D.copy()
    for i in range(-r,r+1):
        for j in range(-r,r+1):
            for k in range(-r,r+1):
                if 0<i*i+j*j+k*k<=r*r+1:o=f(o,np.roll(D,(i,j,k),(0,1,2)))
    return o
def soft(D,s):
    r=int(3*s+.5);k=np.exp(-.5*(np.arange(-r,r+1)/s)**2);k/=k.sum()
    for ax in range(3):D=sum(np.roll(D,j-r,ax)*k[j] for j in range(2*r+1))
    return D
O=ball(ball(D,4,np.maximum),4,np.minimum);S=soft(O,2.4);x,y,z=[(np.arange(lo[i],hi[i]+1)*st) for i in range(3)];X,Y,Z=np.meshgrid(np.abs(x),y,z,indexing='ij')
el=lambda c,r:np.sqrt(((X-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2)
pads=step((1.35-el((34,300,88),(30,40,24)))/.45)*step((X-7)/8) # the pads and the corners of the mouth, not the nose and the parting
brow=step((1.4-el((22,285,174),(9,60,11)))/.6) # and the two pits of the whiskers over the eyes
w=np.maximum(pads,brow).astype(np.float32);D2=D*(1-w)+S*w;g.copyFromArray(D2.astype(np.float32),ijk=tuple(int(q) for q in lo));P,q=g.convertToQuads(0.);P=P*st;q=q.astype(np.int64)
if (P[q[:,0]]*np.cross(P[q[:,1]],P[q[:,2]])).sum()<0:q=q[:,::-1]
lab=np.arange(len(P));e=np.concatenate([q[:,[0,1]],q[:,[1,2]],q[:,[2,3]],q[:,[3,0]]])
while 1:
    m=np.minimum(lab[e[:,0]],lab[e[:,1]]);n=lab.copy();np.minimum.at(n,e[:,0],m);np.minimum.at(n,e[:,1],m);n=n[n];n=n[n]
    if (n==lab).all():break
    lab=n
u,c=np.unique(lab,return_counts=True);k=lab==u[c.argmax()];new=np.cumsum(k)-1;q=new[q[k[q[:,0]]]];P=P[k];np.savez(a[1],v=P.astype(np.float32),q=q);print('SEE clean verts',len(P),'dropped',len(k)-len(P))
