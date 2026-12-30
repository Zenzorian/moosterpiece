# How close the sculpt is to the reference: outlines and normals in all 60 views. -- mesh.npz
import sys;sys.path.insert(0,__import__('os').path.dirname(__file__))
from cam import *
a=sys.argv[sys.argv.index('--')+1:];d=np.load(a[0]);V,Q=d['v'],d['q'].astype(np.int64);v=np.load(G+'views.npz');M=v['mask'];A=v['ang'];NN=np.load(G+'normals.npy',mmap_mode='r');FR=frames(A)
n=np.cross(V[Q[:,2]]-V[Q[:,0]],V[Q[:,3]]-V[Q[:,1]]);C=V[Q].mean(1).astype(np.float32);l=np.linalg.norm(n,axis=1);n/=np.maximum(l,1e-9)[:,None];iou=[];off=[];lost=[];H,W=687,883
for i in range(0,60,int(a[1]) if len(a)>1 else 3):
    F=FR[i].astype(np.float32);x,y,z=project(C,F,np.float32(F_));xi=np.round(x).astype(int);yi=np.round(y).astype(int);ok=(xi>=0)&(xi<W)&(yi>=0)&(yi<H);k=np.where(ok)[0];k=k[np.argsort(z[k])];I=np.full((H,W),-1);I[yi[k],xi[k]]=k;m=I>=0
    m|=(np.roll(m,1,0)&np.roll(m,-1,0))|(np.roll(m,1,1)&np.roll(m,-1,1));t=M[i];iou.append((m&t).sum()/(m|t).sum());lost.append((t&~m).sum()/t.sum())
    g=(I>=0)&t;q=n[I[g]]@F.T;r=np.array(NN[i],np.float32)[g];s=np.linalg.norm(r,axis=1)>.5;off.append(np.degrees(np.arccos(np.clip((q[s]*r[s]).sum(1),-1,1))))
o=np.concatenate(off);print('SEE',a[0],'verts',len(V),'outline overlap mean %.3f worst %.3f'%(np.mean(iou),min(iou)),'lost %.3f'%np.mean(lost),'normals off, degrees 25/50/75%',np.percentile(o,[25,50,75]).round(1),'under 20: %.2f'%(o<20).mean())
