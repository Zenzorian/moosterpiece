# The volume all 60 outlines agree on.
import sys,time;sys.path.insert(0,__import__('os').path.dirname(__file__))
from cam import *
import openvdb as vdb
t0=time.time();v=np.load(G+'views.npz');M=v['mask'];A=v['ang'];FR=frames(A);SD=np.stack([signed(m) for m in M]);np.save(G+'sd.npy',SD);print('SEE distances',round(time.time()-t0,1))
def field(P): # how deep inside every outline
    out=np.full(len(P),10.,np.float32)
    for F,s in zip(FR,SD):
        x,y,z=project(P,F,F_);q,ok=bilinear(s,x,y);out=np.where(ok,np.minimum(out,q),out) # beyond the picture nothing is known
    return out
lo=np.array([-200.,-420.,-330.]);hi=np.array([200.,420.,330.]);step=6.;dim=np.ceil((hi-lo)/step).astype(int)
I=np.stack(np.meshgrid(*[np.arange(d) for d in dim],indexing='ij'),-1).reshape(-1,3);P=(lo+I*step).astype(np.float32);f=field(P);inside=I[f>0];print('SEE box',(lo+inside.min(0)*step),(lo+inside.max(0)*step),len(inside),round(time.time()-t0,1))
low=lo+(inside.min(0)-3)*step;top=lo+(inside.max(0)+3)*step
s2=1.5;dim2=np.round((top-low)/s2).astype(int)+1
# near the surface only: refine coarse cells whose field is within reach
I=np.stack(np.meshgrid(*[np.arange(d) for d in np.round((top-low)/step).astype(int)+1],indexing='ij'),-1).reshape(-1,3);f=field((low+I*step).astype(np.float32))
D=np.full(dim2,-10.,np.float32);k=int(step/s2);cells=np.full(dim2,False)
near=I[(f>-9.)&(f<9.)];deep=I[f>=9.]
for d in np.stack(np.meshgrid(*[np.arange(-k//2,k//2+1)]*3,indexing='ij'),-1).reshape(-1,3):
    q=deep*k+d;ok=((q>=0)&(q<dim2)).all(1);q=q[ok];D[q[:,0],q[:,1],q[:,2]]=10
for d in np.stack(np.meshgrid(*[np.arange(-k//2,k//2+1)]*3,indexing='ij'),-1).reshape(-1,3):
    q=near*k+d;ok=((q>=0)&(q<dim2)).all(1);q=q[ok];cells[q[:,0],q[:,1],q[:,2]]=True
q=np.argwhere(cells);print('SEE fine voxels',len(q),dim2,round(time.time()-t0,1))
for a in range(0,len(q),2000000):b=q[a:a+2000000];D[b[:,0],b[:,1],b[:,2]]=field((low+b*s2).astype(np.float32))
g=vdb.FloatGrid(10.);g.copyFromArray(-D);pts,quads=g.convertToQuads(0.);pts=pts*s2+low;print('SEE mesh',pts.shape,quads.shape,'box',pts.min(0).round(),pts.max(0).round(),round(time.time()-t0,1))
np.savez(G+'hull.npz',v=pts.astype(np.float32),q=quads)
