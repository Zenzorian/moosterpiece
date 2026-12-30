# Shape from the normals of all views: every vertex takes the normal the views see on it, then moves so that the surface has it.
# -- in.npz out.npz voxel rounds power rim
import sys,time;sys.path.insert(0,__import__('os').path.dirname(__file__))
from cam import *
import openvdb as vdb
a=sys.argv[sys.argv.index('--')+1:];src,dst,s,rounds,power,mu=a[0],a[1],float(a[2]),int(a[3]),float(a[4]),float(a[5]);t0=time.time()
v=np.load(G+'views.npz');M=v['mask'];A=v['ang'];FR=[f.astype(np.float32) for f in frames(A)];SD=np.load(G+'sd.npy',mmap_mode='r');NN=np.load(G+'normals.npy',mmap_mode='r')
def blur(q,r):
    for ax in (0,1):q=sum(np.roll(q,d,ax) for d in range(-r,r+1))
    return q
def remesh(V,Q,s,grow=0.):
    T=np.concatenate([Q[:,[0,1,2]],Q[:,[0,2,3]]]) if Q.shape[1]==4 else Q
    g=vdb.FloatGrid.createLevelSetFromPolygons((V/s).astype(np.float32),triangles=T.astype(np.uint32),halfWidth=3.);p,q=g.convertToQuads(grow);return p.astype(np.float32)*s,q.astype(np.int64)[:,::-1] if flipped else q.astype(np.int64)
def normals(V,Q):
    n=np.cross(V[Q[:,2]]-V[Q[:,0]],V[Q[:,3]]-V[Q[:,1]]);o=np.stack([sum(np.bincount(Q[:,k],n[:,c],len(V)) for k in range(4)) for c in range(3)],1);l=np.linalg.norm(o,axis=1);return (o/np.maximum(l,1e-9)[:,None]).astype(np.float32)
def edges(Q):
    e=np.concatenate([Q[:,[0,1]],Q[:,[1,2]],Q[:,[2,3]],Q[:,[3,0]]]);e.sort(1);k=np.unique(e[:,0]*(2**31)+e[:,1]);return k>>31,k&(2**31-1)
def smooth(x,I,J,n,k): # average with the neighbours k times
    c=np.bincount(I,minlength=n)+np.bincount(J,minlength=n)
    for _ in range(k):
        x=np.stack([(np.bincount(I,x[J,q],n)+np.bincount(J,x[I,q],n))/np.maximum(c,1) for q in range(x.shape[1])],1)*.6+x*.4
    return x.astype(np.float32)
flipped=False
d=np.load(src);V,Q=d['v'],d['q'].astype(np.int64)
def volume(V,Q):return (np.einsum('ij,ij->i',V[Q[:,0]],np.cross(V[Q[:,1]],V[Q[:,2]]))+np.einsum('ij,ij->i',V[Q[:,0]],np.cross(V[Q[:,2]],V[Q[:,3]]))).sum()/6
V,Q=remesh(V,Q,s)
if volume(V,Q)<0:flipped=True;Q=Q[:,::-1]
r=max(0,int(round(s/2.2)));IM=[]
for i in range(60):
    n=np.array(NN[i],np.float32)
    if r:n=blur(n,r);l=np.linalg.norm(n,axis=-1,keepdims=True);n=np.where(np.array(M[i])[...,None],n/np.maximum(l,1e-6),0)
    IM.append(n.astype(np.float16))
def look(V,n,p,ref=None): # ref: the normals found before, views that disagree with them (whiskers in front) count less
    T=np.zeros((len(V),3),np.float32);W=np.zeros(len(V),np.float32);rimw=np.zeros(len(V),np.float32);rimt=np.zeros(len(V),np.float32);out=np.zeros(len(V),np.float32);res=[];cell=max(2.,1.6*s);seen=[]
    for i,F in enumerate(FR):
        x,y,z=project(V,F,np.float32(F_));to=F[2]*F_-V;to/=np.linalg.norm(to,axis=1)[:,None];c=(n*to).sum(1)
        cx=(x/cell).astype(np.int32)+8;cy=(y/cell).astype(np.int32)+8;w=int(883/cell)+24;h=int(687/cell)+24;ok=(cx>=0)&(cx<w)&(cy>=0)&(cy<h);k=np.where(ok,cy*w+cx,0);Z=np.full(w*h,-1e9,np.float32);f=ok&(c>0);np.maximum.at(Z,k[f],z[f])
        vis=ok&(c>.12)&(z>Z[k]-1.8*s-1.5-cell*np.sqrt(np.maximum(1-c*c,0))/np.maximum(c,.2))
        q,inside=bilinear(IM[i].astype(np.float32),x,y);sd,_=bilinear(np.asarray(SD[i]),x,y);l=np.linalg.norm(q,axis=1);g=vis&inside&(l>.8)&(sd>.6);w_=np.where(g,c**p*np.clip(q[:,2],.05,1),0);qw=q@F
        if ref is not None:w_=w_*np.maximum((ref*qw).sum(1),.05)**6
        T+=w_[:,None]*qw;W+=w_
        o=inside&(sd<-.3);out=np.where(o,np.minimum(out,sd),out);seen.append((x,y,z,to,sd,inside,ok&(z>Z[k]-3*s-3))) if mu and s>=2 else 0
        if mu and s<2:g=inside&(z>Z[k]-3*s-3)&(np.abs(c)<.3)&(sd>-.5)&(sd<4)&(q[:,2]<.35*np.maximum(l,.01));rimw+=g;rimt+=np.where(g,sd,0)
    N=T/np.maximum(np.linalg.norm(T,axis=1),1e-9)[:,None];good=W>1e-3;N=np.where(good[:,None],N,n);conf=np.where(good,np.linalg.norm(T,axis=1)/np.maximum(W,1e-9),0)
    for x,y,z,to,sd,inside,near in seen: # true outline points: the seen normal itself is square to the view
        c=(N*to).sum(1);c2=(n*to).sum(1);g=inside&near&(np.abs(c)<.09)&(np.abs(c2)<.45)&(np.abs(sd)<min(9,2*s+2))&good;rimw+=g;rimt+=np.where(g,sd,0)
    return N,conf,good,rimw,rimt/np.maximum(rimw,1),out
if s>=4:
    I,J=edges(Q);V=smooth(V,I,J,len(V),12)
for it in range(rounds):
    if it and it%2==0:V,Q=remesh(V,Q,s)
    n=normals(V,Q);I,J=edges(Q);nv=len(V);N,conf,good,rw,rt,out=look(V,n,power if it or s<2 else min(power,3),N if it%2 and s<2 else None)
    ang=np.degrees(np.arccos(np.clip((N*n).sum(1),-1,1)));print('SEE round',it,'verts',nv,'seen %.3f'%good.mean(),'off degrees',np.percentile(ang[good],[25,50,75,90]).round(1),'agree %.3f'%np.median(conf[good]),'outside px',np.percentile(-out,[50,90,99]).round(2),'rim',int((rw>0).sum()),np.abs(rt[rw>0]).mean().round(2) if (rw>0).any() else '',round(time.time()-t0,1),flush=True)
    d0=smooth(n,I,J,nv,2);d0/=np.maximum(np.linalg.norm(d0,axis=1),1e-6)[:,None]
    Ne=N[I]+N[J];Ne/=np.maximum(np.linalg.norm(Ne,axis=1),1e-6)[:,None];we=np.minimum(conf[I],conf[J])**2+.02;L=np.linalg.norm(V[J]-V[I],axis=1);we/=np.maximum(L,.2*s)
    ai=np.maximum((Ne*d0[I]).sum(1),.15);aj=np.maximum((Ne*d0[J]).sum(1),.15);c=((V[J]-V[I])*Ne).sum(1)
    eps=np.float32(2e-3/s);wr=np.where(rw>0,mu*np.minimum(rw,3)/3,0)+0;wo=np.where(out<-.3,.5,0);tgt=wr*rt+wo*out;dia=np.bincount(I,we*ai*ai,nv)+np.bincount(J,we*aj*aj,nv)+eps+wr+wo
    def Ax(x):e=we*(aj*x[J]-ai*x[I]);return np.bincount(J,e*aj,nv)-np.bincount(I,e*ai,nv)+(eps+wr+wo)*x
    b=np.bincount(I,we*c*ai,nv)-np.bincount(J,we*c*aj,nv)+tgt;x=np.zeros(nv);rr=b.copy();z=rr/dia;p=z.copy();g0=g1=(rr*z).sum()
    for k in range(260):
        q=Ax(p);al=g1/(p*q).sum();x+=al*p;rr-=al*q;z=rr/dia;g2=(rr*z).sum()
        if g2<1e-7*g0:break
        p=z+g2/g1*p;g1=g2
    lim=6*s;V=(V+d0*np.clip(x,-lim,lim)[:,None]).astype(np.float32);print('SEE   moved px',np.percentile(np.abs(x),[50,90,99]).round(2),'cg',k,round(time.time()-t0,1),flush=True)
if s>=2:V,Q=remesh(V,Q,s)
n=normals(V,Q);N,conf,good,rw,rt,out=look(V,n,power);ang=np.degrees(np.arccos(np.clip((N*n).sum(1),-1,1)));print('SEE end verts',len(V),'off degrees',np.percentile(ang[good],[25,50,75,90]).round(1),'agree %.3f'%np.median(conf[good]),round(time.time()-t0,1))
np.savez(dst,v=V,q=Q)
